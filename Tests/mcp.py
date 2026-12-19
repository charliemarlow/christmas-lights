#!/usr/bin/env python3
"""Exercise the shipped server through its actual pipes with an isolated profile."""
import base64
import json
import os
import pathlib
import selectors
import struct
import subprocess
import sys
import tempfile
import time

binary = str(pathlib.Path(sys.argv[1]).absolute())
count = 0


def verify(ok, message):
    global count
    assert ok, message
    count += 1


def invoke(*args):
    return json.loads(subprocess.check_output([binary, *args], env=environment))


def connection(*args):
    return subprocess.Popen([binary, "mcp", *args], stdin=subprocess.PIPE,
                            stdout=subprocess.PIPE, bufsize=0, env=environment)


def send(raw):
    stream = memoryview(raw + b"\n")
    while len(stream):
        stream = stream[server.stdin.write(stream):]


def receive():
    with selectors.DefaultSelector() as event:
        event.register(server.stdout, selectors.EVENT_READ)
        deadline = time.monotonic() + 15
        buf = bytearray()
        while b"\n" not in buf:
            if not event.select(max(0, deadline - time.monotonic())):
                raise RuntimeError("MCP server timed out")
            batch = os.read(server.stdout.fileno(), 65536)
            assert batch, "Server closed before sending a response"
            buf.extend(batch)
    assert buf.count(b"\n") == 1, "Unsolicited or malformed MCP response"
    value = json.loads(buf)
    verify(value["jsonrpc"] == "2.0", "RPC version")
    return value


def request(method, params=None, error=None):
    rid = "id-" + str(count) if count % 2 else count
    send(json.dumps(dict(jsonrpc="2.0", method=method, id=rid, params=params or {})).encode())
    value = receive()
    verify(value["id"] == rid, "ID echo")
    if error is None:
        assert "error" not in value, value.get("error")
        return value["result"]
    verify(value["error"]["code"] == error, repr(value))


def initialize(version):
    data = request("initialize", dict(protocolVersion=version, capabilities={},
                                     clientInfo=dict(name="lights-test", version="1.0")))
    verify("tools" in data["capabilities"], "Missing tools")
    verify(data["protocolVersion"] == (version if version != "0" else "2025-11-25"), "Version")
    send(b'{"jsonrpc":"2.0","method":"notifications/initialized"}')
    return {t["name"]: t for t in request("tools/list")["tools"]}


def tool(name, args=None, code=None, image=False):
    result = request("tools/call", dict(name="lights_" + name, arguments=args or {}))
    verify(result["isError"] == (code is not None), name + " status " + result["content"][0]["text"][:180])
    obj = json.loads(result["content"][0]["text"])
    if code:
        verify(obj["error"]["code"] == code, repr(obj))
    if image:
        block = result["content"][1]
        verify(block["type"] == "image" and block["mimeType"] == "image/png", "PNG block")
        data = base64.b64decode(block["data"], validate=True)
        verify(data.startswith(b"\x89PNG\r\n\x1a\n") and len(data) > 20000, "Substantial PNG")
        if name in ("filmstrip","compatibility"):
            verify(struct.unpack(">II", data[16:24]) == (1208, 532), "Filmstrip size")
        if name == "preview":
            verify(struct.unpack(">II", data[16:24]) == (800, 400), "Preview size")
    return obj


def close():
    server.stdin.close()
    verify(server.wait(timeout=5) == 0, "Clean EOF")


with tempfile.TemporaryDirectory(prefix="lights-mcp-") as root:
    environment = dict(os.environ, CHRISTMAS_LIGHTS_HOME=str(pathlib.Path(root) / "settings"))
    config = invoke("mcp", "config")["mcpServers"]["christmas-lights"]
    verify(config["args"] == ["mcp"] and os.path.samefile(binary, config["command"]), "Configuration follows the installed alias")
    write = invoke("mcp", "config", "--allow-edits")["mcpServers"]["christmas-lights"]
    verify(write["args"] == ["mcp","--allow-edits"], "Explicit edits supported by config")
    original = invoke("inspect")
    server = connection()
    try:
        send(b"{")
        verify(receive()["error"]["code"] == -32700, "Invalid JSON")
        send(b"x" * 131073)
        verify(receive()["error"]["code"] == -32600, "Input bound")
        request("tools/list", error=-32002)
        request("server/discover", error=-32602)
        key = "io.modelcontextprotocol/"
        current = {key+"protocolVersion": "2026-07-28", key+"clientCapabilities": {}}
        bad = {**current, key+"protocolVersion": "1918-12-25"}
        request("server/discover", {"_meta": bad}, error=-32022)
        described = request("server/discover", {"_meta": current})
        verify(described["supportedVersions"][0] == "2026-07-28", "Negotiation")
        verify(described["resultType"] == "complete", "Discover status")
        call = request("tools/call", {"_meta":current, "name":"lights_inspect"})
        verify(call["resultType"] == "complete" and call["structuredContent"]["revision"] == original["revision"], "Inline modern RPC")
        verify(len(request("tools/list", {"_meta":current})["tools"]) == 7, "Modern catalog")
        request("ping")
        tools = initialize("0")
        verify(len(tools) == 7 and all(t["annotations"]["readOnlyHint"] for t in tools.values()), "Read-only tools")
        request("tools/call", {"name": "lights_apply", "arguments": {}}, -32602)
        request("not-a-method", error=-32601)
        current = tool("inspect")
        verify("file" not in current and "snowHoldShift" not in current["settings"], "No private controls")
        verify(current["revision"] == original["revision"], "Revision")
        verify("bulbSize" in tool("schema")["properties"], "Setting catalog")
        verify(tool("schema", {"group": current["groups"][0]})["properties"], "Group filter")
        tool("schema", {"group": "not-a-group"}, "unknown_group")
        verify("fir-run" in [item["id"] for item in tool("packs")["packs"]], "Installed catalog")
        index = tool("album")
        latest = index["cards"][-1]["version"]
        verify(tool("album", {"page":1}, image=True)["versions"][0] == latest, "Newest first")
        for bad in (-1, 0, 1.2, True, "2", index["pages"]+1):
            tool("album", {"page":bad}, "invalid_argument")
        tool("album", {"version":latest,"page":1}, "invalid_argument")
        tool("album", {"version": latest}, image=True)
        tool("album", {"version": "../../oops"}, "unknown_release")
        dictionary = tool("packs")
        entries = {r["id"]: r["layers"] for r in dictionary["packs"]}
        verify("glass" in entries["carillon"] and "village" not in entries["carillon"], "Layer discovery")
        verify(any(r["id"]=="paper" and r["canTurnOff"] for r in dictionary["layers"]), "Layer limits")
        polar=tool("preview",{"layers":{"celestial":"borealis","village":"bell-street"},"seconds":1.8},image=True)
        verify(polar["settings"]["moon"] and polar["settings"]["aurora"] and "skyOverlay" not in polar["settings"],"Borealis without private opacity")
        tool("preview",{"settings":{"moonPhase":1.5}},"invalid_value")
        tool("preview",{"settings":{"meteorRate":56}},"invalid_value")
        tool("preview",{"settings":{"skyOverlay":0.3}},"restricted_setting")
        tool("filmstrip",{"pack":"foxglove-moon","settings":{"moonPhase":0.33}},image=True)
        local_train=tool("preview",{"layers":{"railway":"holly-line","celestial":"borealis"},"seconds":6},image=True)
        verify(local_train["settings"]["railway"] and local_train["settings"]["trainPaint"]=="#C52B39","Train layer failed")
        tool("preview",{"settings":{"trainCars":8}},"invalid_value")
        tool("preview",{"settings":{"trainSpeed":"high"}},"invalid_value")
        tool("filmstrip",{"pack":"gingerbread-local","settings":{"trainDirection":"Eastbound"}},image=True)
        mixture = {"layers": {"glass":"carillon","weather":"winter-gale","sleigh":"midnight-mail"},
                   "settings":{"snowWind":14},"seconds":6}
        mix = tool("preview",mixture,image=True)
        verify(len(mix["sources"])==3 and mix["settings"]["santa"] and mix["settings"]["branchSnow"]
               and mix["settings"]["bulbPath"] and mix["settings"]["snowWind"]==14 and "ticket" not in mix,
               "Mixed PNG from three distinct packs")
        flip = tool("filmstrip",mixture,image=True)
        verify(flip["sources"]==mix["sources"] and flip["settings"]==mix["settings"],"Film and preview use the same recipe")
        tool("preview",{"pack":"carillon",**mixture},"invalid_argument")
        tool("preview",{"layers":{}},"invalid_layers")
        tool("preview",{"layers":{"sky":"../../file"}},"invalid_source")
        tool("preview",{"layers":{"sky":"@off"}},"invalid_source")
        tool("preview",{"layers":{"village":"carillon"}},"empty_layer")
        tool("preview",{"layers":{"script":"fir-run"}},"unknown_layer")
        tool("preview", {"settings": {"showCards": False}}, "restricted_setting")
        tool("preview", {"settings": {"fireSound": True}}, "restricted_setting")
        tool("preview", {"settings": {"poker": False}}, "restricted_setting")
        tool("preview", {"settings": {"snowHoldShift": False}}, "restricted_setting")
        tool("preview", {"settings": {"noSuchSetting": True}}, "unknown_key")
        tool("preview", {"file": "/tmp/anything"}, "invalid_argument")
        tool("preview", {"seconds": True}, "invalid_argument")
        tool("preview", {"seconds": 21}, "invalid_argument")
        preview = tool("preview", {"pack": "fir-run", "settings": {"riders": 3}}, image=True)
        verify("ticket" not in preview and preview["settings"]["riders"] == 3, "Read-only preview")
        flight = tool("preview", {"pack": "north-pole", "seconds":7.5,
                                  "settings":{"santaTeam":5, "villageCount":4}}, image=True)
        verify(flight["settings"]["santaTeam"] == 5 and flight["settings"]["villageCount"] == 4,
               "Combined scene preview")
        gale=tool("preview",{"pack":"winter-gale","settings":{"branchShake":82.5},"seconds":6.5},image=True)
        verify(gale["settings"]["branchSnow"] and gale["settings"]["branchShake"]==82.5, "Custom wind release threshold")
        tool("preview",{"settings":{"branchCapacity":15}},"invalid_value")
        tool("preview",{"settings":{"snowCrystal":True}},"invalid_value")
        glass = tool("preview", {"pack":"carillon","settings":{"bulbSpacing":31.5}},image=True)
        verify(len(glass["settings"]["bulbPath"])==8 and glass["settings"]["bulbSpacing"]==31.5, "Custom glass and pitch")
        tool("preview",{"settings":{"bulbPath":[[0,0],[1,1],[2,7]]}},"invalid_value")
        tool("preview", {"settings":{"carolers": 19}}, "invalid_value")
        paper = tool("preview", {"pack":"red-visitor","seconds":4.5}, image=True)
        verify(paper["settings"]["ornaments"][0]["plugin"]=="paper/1","Cardinal plugin")
        tool("preview", {"settings":{"ornaments":[{"plugin":"paper/2"}]}}, "invalid_plugin")
        pair=tool("compatibility",{"version":"2.0","pack":"north-pole","settings":{"snowCrystal":0.85}},image=True)
        verify("santa" in pair["nonDefaultOmissions"] and "snowCrystal" in pair["nonDefaultOmissions"],"Omitted features")
        verify(all(key not in pair["omitted"] for key in ("toolCursor","poker","fireSound","showCards","toolPower","snowToolSize","eraserRadius")), "Appearance only")
        verify("ticket" not in pair and "file" not in pair,"No path or edit ticket")
        tool("compatibility",{},"invalid_argument")
        tool("compatibility",{"version":"1.6"},"unsupported_version")
        tool("compatibility",{"version":"2.0","settings":{"fireSound":True}},"restricted_setting")
        tool("compatibility",{"version":"2.0","file":"file.json"},"invalid_argument")
        strip=tool("filmstrip",{"pack":"first-wish","seconds":1.25,"duration":5},image=True)
        verify(strip["times"]==[1.25,3.75,6.25] and "ticket" not in strip, "One motion sequence")
        for d in (0, 9, True, 1.5, "3"):
            tool("filmstrip",{"duration":d},"invalid_argument")
        tool("filmstrip",{"settings":{"fireSound":True}},"restricted_setting")
        tool("filmstrip",{"file":"sample.png"},"invalid_argument")
        tool("preview",{"duration":3},"invalid_argument")
        verify(invoke("inspect") == original, "Read-only server wrote settings")
        close()
    finally:
        if server.poll() is None:
            server.kill()
            server.wait()

    server = connection("--allow-edits")
    try:
        tools = initialize("2025-06-18")
        verify(len(tools) == 9 and not tools["lights_apply"]["annotations"]["readOnlyHint"], "Explicit edit mode")
        change = dict(settings={"riders": 2}, seconds=0.2)
        stale = tool("preview", change)["ticket"]
        verify("ticket" not in tool("filmstrip",change,image=True),"Filmstrip never authorizes edits")
        tool("apply",{"ticket":stale},"preview_required")
        old = tool("preview", change)["ticket"]
        verify("ticket" not in tool("compatibility",{"version":"2.1","pack":"fir-run"},image=True),"Version pair cannot authorize edits")
        tool("apply",{"ticket":old},"preview_required")
        old = tool("preview", change)["ticket"]
        ticket = tool("preview", change)["ticket"]
        tool("apply", {"ticket": old}, "preview_required")
        invoke("set", "snowWind", "7")
        tool("apply", {"ticket": ticket}, "conflict")
        verify(invoke("get", "snowWind")["value"] == 7, "Hand edit preserved")
        plan = tool("preview", {"pack": "fir-run", "settings": {"riders": 3}}, image=True)
        applied = tool("apply", {"ticket": plan["ticket"]})
        verify(invoke("get", "riders")["value"] == 3, "Stored edit")
        tool("apply", {"ticket": plan["ticket"]}, "preview_required")
        tool("undo", {"revision": "wrong"}, "undo_unavailable")
        tool("undo", {"revision": applied["revision"]})
        restored = invoke("inspect")["settings"]
        verify(restored == {**original["settings"], "snowWind": 7}, "Exact undo")
        ready = tool("preview",mixture,image=True)
        committed = tool("apply", {"ticket":ready["ticket"]})
        verify(invoke("inspect")["settings"]=={**restored,**ready["settings"]},"Edit mode applied only the mixed preview")
        tool("undo", {"revision":committed["revision"]})
        verify(invoke("inspect")["settings"]==restored,"Exact mixed undo")
        local = pathlib.Path(root)/"ink.json"
        local.write_text(json.dumps(dict(id="raspberry",name="Sky",format=1,settings={"skyTop":"#35113C"})))
        for choice in ({"pack":"raspberry"},{"layers":{"sky":"raspberry","glass":"carillon"}}):
            invoke("pack","install",str(local))
            change_ticket = tool("preview",choice)["ticket"]
            invoke("pack","remove","raspberry")
            tool("apply",{"ticket":change_ticket},"source_changed")
            tool("apply",{"ticket":change_ticket},"preview_required")
            verify(invoke("inspect")["settings"]==restored,"Removed source prevented apply")
        plan = tool("preview", change)
        saved = tool("apply", {"ticket": plan["ticket"]})
        invoke("set", "snowWind", "9")
        tool("undo", {"revision": saved["revision"]}, "conflict")
        verify(invoke("get", "snowWind")["value"] == 9, "Undo preserved intervening change")
        close()
    finally:
        if server.poll() is None:
            server.kill()
            server.wait()
print(f"Passed {count} checks against the installed MCP server over stdio.")
