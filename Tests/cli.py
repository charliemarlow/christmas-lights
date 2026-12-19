#!/usr/bin/env python3
"""Exercise the packaged program through its real command surface. No mocks."""
from pathlib import Path
import concurrent.futures
import hashlib
import json
import os
import struct
import subprocess as sp
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
cli = Path(sys.argv[1]).absolute()
assert cli.is_file()
calls = 0


def run(*words, error=None, home=None):
    global calls
    calls += 1
    command = [str(cli)] + list(map(str, words))
    env = dict(os.environ, CHRISTMAS_LIGHTS_HOME=str(home if home is not None else fixture))
    result = sp.run(command, text=True, capture_output=True, env=env, timeout=30)
    if error:
        assert result.returncode in (2, 3), (command, result)
        doc = json.loads(result.stderr)
        assert not doc["ok"] and doc["error"]["code"] in error.split("|"), (command, doc)
        return doc
    assert result.returncode == 0, (words, result.returncode, result.stderr[:500])
    return json.loads(result.stdout)


def png(file, w=None, h=None):
    data = file.read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n" and len(data) > 2000
    if w:
        assert struct.unpack(">II", data[16:24]) == (w, h)
    return hashlib.sha256(data).hexdigest()


def put(path, obj):
    path.write_text(json.dumps(obj))
    return path


with tempfile.TemporaryDirectory(prefix="holiday-tests-") as tmp:
    root = Path(tmp)
    fixture = root / "Isolated Workshop"
    state = fixture / "settings.json"
    assert len(run("help", "--json")["commands"]) >= 20
    assert run("help", "pack", "--json")["commands"]
    run("no-such-command", error="usage")
    run("inspect", error="home", home="relative")
    schema = run("schema")
    pack_schema = run("schema", "pack")
    settings = schema["properties"]["settings"]["properties"]
    allowed = pack_schema["properties"]["settings"]["properties"]
    assert "snowHoldShift" not in allowed and "lightsPowered" not in allowed
    before = run("inspect")
    assert before["settings"] == {k: s["default"] for k, s in settings.items()}
    assert run("get", "bulbSpacing")["value"] == 37
    assert not fixture.exists()
    run("get", "bogus", error="unknown_key")
    run("set", "lightsPowered", "1", error="invalid_value")
    run("set", "snowWind", "true", error="invalid_value")
    run("set", "bulbSpacing", "-100", error="invalid_value")
    run("set", "lightsEdgeMask", "1.5", error="invalid_value")
    run("set", "snowWind", "1e999", error="invalid_json|invalid_value")
    for k, v in [("villageCount","25"),("villageScale","0"),("villageSpan","-1"),
                 ("villageWalls",'["#xxxbad"]'),("carolers","44"),("santaInterval","9"),
                 ("santaTeam","7"),("santaDirection","up"),("santaTrail","100000"),
                 ("santaDuration","3"),("santaAltitude","-1"),("footprints","2")]:
        run("set", k, v, error="invalid_value")
    run("set", "snowColor", "#ffee", error="invalid_value")
    run("set", "bulbPalette", '["ff22ff"]', error="invalid_value")
    run("set", "bulbPath", '[[0,0],[1,1],[9,4]]', error="invalid_value")
    run("set", "bulbPath", '[[true,0],[1,1],[2,4]]', error="invalid_value")
    run("set", "bulbPath", json.dumps([[0, 0]] * 65), error="invalid_value")
    run("set", "bulbSpacing=22", "bulbSpacing=77", error="duplicate_key")
    run("set", "snowfall", "true", "noSuch", "12", error="unknown_key")
    run("set", "snowfall", "true", "--dry-run")
    assert not state.exists()
    first = run("set", "snowfall=true", "snowWind", "-40", "lightsTheme", "Elicit", "--if-match", before["revision"])
    assert run("get", "snowWind")["value"] == -40
    assert first["revision"] == hashlib.sha256(state.read_bytes()).hexdigest()
    run("set", "snowWind", "1", "--if-match", before["revision"], error="conflict")
    assert run("get", "snowWind")["value"] == -40
    a = run("export")
    path = root / "export.json"
    run("export", path)
    run("export", path, error="cannot_create")
    assert run("validate", path)["format"] == 1
    assert json.loads(path.read_text()) == a
    run("reset", error="revision_required")
    run("import", path, error="revision_required")
    assert run("import", path, "--dry-run")["changed"] == []
    second = run("reset", "--if-match", first["revision"])
    assert run("inspect")["settings"] == before["settings"]
    run("import", path, "--if-match", second["revision"])
    assert run("export") == a
    run("preset", "save", "first-look")
    assert run("preset", "list")["presets"] == ["first-look"]
    assert run("preset", "show", "first-look")["settings"] == a["settings"]
    run("preset", "save", "first-look", error="cannot_create")
    run("preset", "save", "../escape", error="invalid_id")
    third = run("set", "snowWind=60")
    assert run("history")["history"]
    run("rollback", error="revision_required")
    run("rollback", "--if-match", third["revision"])
    assert run("export") == a
    run("preset", "apply", "first-look", "--if-match", run("inspect")["revision"])
    run("preset", "remove", "first-look")
    assert not run("preset", "list")["presets"]
    hand = dict(a["settings"], snowWind=-23)
    put(state, {"format": 1, "settings": hand})
    run("set", "snowWind", "2", "--if-match", first["revision"], error="conflict")
    run("set", "bulbBrightness", "1.3")
    assert run("get", "snowWind")["value"] == -23
    raw = state.read_bytes()
    for bad, why in [(b'{"format":1,"settings":{"snowWind":2,"snow\\u0057ind":3}}', "duplicate_key"),
                     (b'{"format":2,"settings":{}}', "version"),
                     (b"{", "invalid_json"), (b"[" * 100 + b"]" * 100, "depth"), (b"x" * 65537, "too_large")]:
        state.write_bytes(bad)
        run("set", "snowWind", "1", error=why)
        assert state.read_bytes() == bad
    state.write_bytes(raw)
    print("PASS revision guards, structured errors, resets, imports, presets, rollback, malformed hand edits and partial merge")

    ext = ROOT / "Examples" / "ice-ribbon.json"
    pack = json.loads(ext.read_text())
    run("pack", "validate", ext)
    run("pack", "install", ext)
    assert run("pack", "show", "ice-ribbon") == pack
    run("pack", "install", ext, error="cannot_create")
    run("pack", "remove", "candlelight", error="builtin")
    run("pack", "show", "../../bad", error="invalid_id")
    for key, value, why in [("script", "no", "unknown_field"), ("id", "../x", "invalid_id"),
                             ("format", True, "version"), ("name", "bad\nname", "invalid_note"),
                             ("settings", {"snowHoldShift":False}, "restricted_setting"),
                             ("settings", {"unknownKey":True}, "unknown_key")]:
        test = put(root / "bad-pack.json", dict(pack, **{key:value}))
        run("pack", "install", test, error=why)
    linked = root / "linked.json"
    linked.symlink_to(ext)
    run("pack", "validate", linked, error="unreadable")
    assert state.read_bytes() == raw
    default = run("inspect")["revision"]
    ids = [p["id"] for p in run("pack", "list")["packs"]]
    assert {"peppermint-sky", "polar-post", "candlelight", "ice-ribbon"}.issubset(ids)
    photos = set()
    for name in ids:
        item = run("pack", "show", name)
        assert set(item["settings"]) <= set(allowed)
        target = root / (name + ".png")
        run("preview", target, "--pack", name, "--width", 500, "--height", 240, "--scale", 1, "--at", 2)
        photos.add(png(target, 500, 240))
    assert len(photos) == len(ids) and state.read_bytes() == raw
    run("preview", target, error="cannot_create")
    run("preview", root / "no.png", "--width", "20000", error="usage")
    run("preview", root / "no.png", "--at", "nan", error="usage")
    run("pack", "apply", "ice-ribbon", "--dry-run")
    run("pack", "apply", "ice-ribbon", "--if-match", default)
    assert run("get", "bulbPath")["value"] == pack["settings"]["bulbPath"]
    run("pack", "remove", "ice-ribbon")
    assert all(p["id"] != "ice-ribbon" for p in run("pack", "list")["packs"])
    print("PASS pack lifecycle, bounded geometry, symlink rejection, custom glass and %d distinct rendered packs" % len(ids))

    run("pack","apply","north-pole")
    bundled = run("inspect")["settings"]
    assert all(bundled[k] for k in ("hearth","village","santa","forest","terrain"))
    run("pack","apply","candlelight")
    assert not any(run("inspect")["settings"][k] for k in ("hearth","village","santa","forest","terrain"))
    rev = run("inspect")["revision"]
    def racer(value):
        return sp.run([str(cli),"set","bulbSpacing",str(value),"--if-match",rev],capture_output=True,
                      env=dict(os.environ,CHRISTMAS_LIGHTS_HOME=str(fixture)), timeout=15).returncode
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        codes = list(pool.map(racer, (21, 22, 23, 24)))
    assert codes.count(0) == 1 and codes.count(3) == 3, codes
    for v in range(30, 53):
        run("set", "bulbSpacing", v)
    assert len(run("history")["history"]) == 20
    version = run("--version")["version"]
    cards = run("album", "list")["cards"]
    assert cards[-1]["version"] == version
    for entry in cards:
        target = root / (entry["version"] + ".png")
        run("album", "card", entry["version"], target)
        png(target,1360,1008)
    run("album", "card", "99", root/"no.png", error="no_card")
    print("PASS concurrent writers, 20-snapshot bound and %d rendered cards" % len(cards))
    print("PASS %d CLI subprocess checks + 4 concurrent editors • %d settings" % (calls,len(settings)))
