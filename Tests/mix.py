#!/usr/bin/env python3
"""Compile and play a recipe through the real packaged CLI."""
import hashlib
import json
import os
import pathlib
import subprocess
import sys
import tempfile

cli = pathlib.Path(sys.argv[1]).absolute()
assert cli.name == "lights" and cli.is_file()
calls = 0


def call(*args, error=None):
    global calls
    calls += 1
    p = subprocess.run([cli, *map(str, args)], env=environment, capture_output=True, text=True, timeout=45)
    if error:
        assert p.returncode in (2, 3), (args, p.stdout[:120])
        result = json.loads(p.stderr)
        assert result["error"]["code"] in error.split("|"), (args, result)
        return result
    assert p.returncode == 0, (args, p.stderr[:420])
    return json.loads(p.stdout)


with tempfile.TemporaryDirectory(prefix="lights-mix-") as temp:
    base = pathlib.Path(temp)
    home = base / "workshop"
    environment = dict(os.environ, CHRISTMAS_LIGHTS_HOME=str(home))
    assert call("help", "mix", "--json")["commands"]
    assert any(p["id"] == "mix/1" for p in call("plugin", "list")["plugins"])
    schema = call("plugin", "schema", "mix/1")
    parts = call("mix", "layers")
    layers = {p["id"]: p for p in parts["layers"]}
    assert len(layers) >= 11 and set(layers) == set(schema["properties"]["layers"]["properties"])
    keys = [key for item in layers.values() for key in item["keys"]]
    assert len(keys) == len(set(keys))
    assert set(keys) == set(schema["properties"]["settings"]["properties"])
    assert not {"toolPower", "fireSound", "snowTool", "showCards", "poker", "lightsPowered"} & set(keys)
    allowed = call("schema", "pack")["properties"]["settings"]["properties"]
    assert set(keys) == set(allowed) - {"toolPower", "snowToolSize", "eraserDelay", "eraserRadius"}
    choices = {p["id"]: p["layers"] for p in parts["sources"]}
    assert "glass" in choices["carillon"] and "village" not in choices["carillon"]
    seed = base / "template.json"
    call("plugin", "new", "mix/1", "first-medley", seed)
    call("plugin", "new", "mix/1", "first-medley", seed, error="cannot_create")
    recipe = json.loads(seed.read_bytes())
    report = call("mix", "validate", seed)
    bundled = pathlib.Path(__file__).resolve().parent.parent
    reference = json.loads((bundled/"Packs"/"sugarplum-crossing.json").read_bytes())
    original = call("mix","validate",bundled/"Examples"/"sugarplum.mix.json")
    assert original["settings"] == report["settings"] == reference["settings"]
    assert original["sources"] == report["sources"]
    assert report["pinned"] and not report["stale"]
    assert report["origins"]["riders"] == "@override" and report["origins"]["bulbPath"] == "carillon"
    assert report["settings"]["hearth"] is False
    assert report["settings"]["branchSnow"] is True and report["settings"]["santa"]
    result = base / "standalone.json"
    call("mix", "build", seed, result, "--if-match", report["planRevision"])
    call("mix", "build", seed, result, error="cannot_create")
    assert set(json.loads(result.read_bytes())) == {"id", "name", "format", "note", "settings"}
    earlier = call("inspect")
    for mode, file in (("preview", base / "a.png"), ("compiled", base / "b.png"), ("recipe", base / "c.png")):
        if mode == "preview":
            call("mix", "preview", seed, file)
        else:
            call("preview", file, "--file", seed if mode == "recipe" else result,
                 "--width", 604, "--height", 266, "--scale", 2, "--at", 6.25)
    assert len({hashlib.sha256(p.read_bytes()).digest() for p in base.glob("*.png")}) == 1
    call("filmstrip", base / "strip.png", "--file", seed, "--at", 3, "--duration", 4)
    call("film", base / "loop.png", "--file", seed, "--width", 360, "--height", 210,
         "--at", 3, "--duration", 1, "--fps", 8)
    assert b"acTL" in (base / "loop.png").read_bytes()
    assert earlier == call("inspect")
    call("pack", "install", result)
    call("pack", "apply", "first-medley")
    assert all(call("get", k)["value"] == report["settings"][k] for k in ("riders","santa","hearth","branchSnow","bulbPath"))
    state = call("inspect")
    call("rollback", "--if-match", state["revision"])
    assert call("inspect")["settings"] == earlier["settings"]
    manual = base / "custom.json"
    call("mix","new","ruby-night", manual,"glass=carillon","lights=tinsel-trees","weather=powder-day",
         "hearth=@off","sleigh=midnight-mail","--name","Ruby Night","--set","snowWind",52,"santaTeam",2)
    summary = call("mix","inspect",manual)
    assert summary["origins"]["bulbPalette"] == "tinsel-trees" and summary["origins"]["snowWind"] == "@override"
    assert "village" not in summary["settings"] and "terrain" not in summary["settings"]
    default = base/"fresh.json"
    call("mix","new","fresh",default,"lights=@default","riders=@off","paper=@off")
    fresh = call("mix","inspect",default)
    assert fresh["settings"]["lightsTheme"] == allowed["lightsTheme"]["default"]
    assert not fresh["settings"]["riders"] and not fresh["settings"]["ornaments"]
    call("mix","new","bad",base/"bad.json","village=carillon",error="empty_layer")
    call("mix","new","bad",base/"bad.json","glass=carillon","glass=fir-run",error="duplicate_key")
    call("mix","new","bad",base/"bad.json","glass=carillon","--set","fireSound","true",error="restricted_setting")
    call("mix","preview",manual,base/"bad.png","--at","nan",error="usage")
    call("mix","refresh",manual,base/"bad.json",error="revision_required")
    bad_input = [
        (dict(format="mix/20"),"version"),(dict(exec="echo command"),"unknown_field"),
        (dict(layers={"nonsense":"carillon"}),"unknown_layer"),
        (dict(layers={"glass":"https://invalid.invalid"}),"invalid_source"),
        (dict(layers={"hearth":"../file"}),"invalid_source"),
        (dict(layers={"glass":"@off"}),"invalid_source"),
        (dict(layers={}),"invalid_layers"),(dict(layers=["carillon"]),"invalid_layers"),
        (dict(layers={"sky":1}),"invalid_layers"),(dict(pins={}),"invalid_pins"),
        (dict(settings={"snowToolSize":60}),"restricted_setting"),
        (dict(settings={"eraserDelay":0}),"restricted_setting"),
        (dict(settings={"snowWind":-170}),"invalid_value"), (dict(settings={"bulbPath":[[0,0]]}),"invalid_value"),
        (dict(settings={"ornaments":[{"code":"console.log(1)"}]}),"invalid_plugin"),
        (dict(settings={"santa":1}),"invalid_value"), (dict(settings={"snowHoldShift":False}),"restricted_setting")
    ]
    broken = base/"unsafe.json"
    for values, error in bad_input:
        broken.write_text(json.dumps(dict(recipe,**values)))
        call("mix","build",broken,base/"bad.json",error=error)
        assert not (base/"bad.json").exists()
    link = base/"alias"
    link.symlink_to(seed)
    call("mix","inspect",link,error="unreadable")
    broken.write_text("["*65537)
    call("mix","inspect",broken,error="too_large")
    after = call("inspect")
    mutable = base/"mutable.json"
    mutable.write_text(json.dumps(dict(format=1,id="ink",name="Sky ink",settings={"skyTop":"#231244"})))
    call("pack","install",mutable)
    tracking = base/"source.json"
    call("mix","new","first-light",tracking,"sky=ink","glass=carillon")
    first = call("mix","inspect",tracking)
    assert first["settings"]["skyTop"]=="#231244"
    stored = home/"Packs"/"ink.json"
    stored.write_bytes(stored.read_bytes().replace(b"231244",b"123456"))
    call("mix","preview",tracking,base/"bad.png",error="source_changed")
    call("mix","build",tracking,base/"bad.json",error="source_changed")
    updated = call("mix","inspect",tracking)
    assert updated["stale"] == ["ink"] and updated["settings"]["skyTop"] == "#123456"
    refreshed = base/"pinned.json"
    call("mix","refresh",tracking,refreshed,"--if-match",first["planRevision"],error="conflict")
    assert not refreshed.exists()
    call("mix","refresh",tracking,refreshed,"--if-match",updated["planRevision"])
    new_pack = base/"copied.json"
    call("mix","build",refreshed,new_pack)
    call("pack","remove","ink")
    call("mix","build",refreshed,base/"bad.json",error="unreadable")
    call("pack","install",new_pack)
    call("preview", base/"orphan.png","--pack","first-light")
    assert call("inspect") == after
    print("PASS", calls, "mixer commands,", len(keys), "layer settings,",len(bad_input),
          "invalid recipes, byte-identical frames, animation, changed sources, refresh, install, apply and undo")
