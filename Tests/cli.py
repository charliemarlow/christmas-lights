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


def movie(file, w, h, seconds, fps):
    # Inspect actual APNG chunks independently from Image I/O. The native
    # player test separately seeks to and draws decoded frames.
    import zlib
    digest = png(file, w, h)
    data = file.read_bytes()
    pos, seq, n, duration = 8, 0, 0, 0
    payloads, sizes = [], []
    while pos < len(data):
        length, tag = struct.unpack(">I4s",data[pos:pos+8])
        payload = data[pos+8:pos+8+length]
        pos += length+12
        assert zlib.crc32(tag+payload) == struct.unpack(">I",data[pos-4:pos])[0]
        if tag == b"acTL":
            n, loops = struct.unpack(">II",payload)
            assert n == fps*seconds and loops == 0
        if tag in (b"fcTL", b"fdAT"):
            assert struct.unpack(">I",payload[:4])[0] == seq
            seq += 1
        if tag == b"fcTL":
            _,width,height,x,y,num,den,dispose,blend = struct.unpack(">IIIIIHHBB",payload)
            assert 0 < width <= w-x and 0 < height <= h-y and dispose in (0,1,2) and blend in (0,1)
            assert abs(num/(den or 100)-1/fps) < 0.0011
            duration += num/(den or 100)
            payloads.append(bytearray())
            sizes.append(height)
        if tag in (b"IDAT", b"fdAT"):
            payloads[-1].extend(payload if tag == b"IDAT" else payload[4:])
    assert tag == b"IEND" and n == len(payloads) and abs(duration-seconds)<0.002
    assert all(len(zlib.decompress(frame)) > lines for frame,lines in zip(payloads,sizes))
    assert len({hashlib.sha256(frame).digest() for frame in payloads}) >= 3
    return digest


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
    assert "film" in run("inspect")["features"] and run("help","film","--json")["commands"]
    unchanged = state.read_bytes()
    still = root/"proof.png"
    proof = run("filmstrip",still,"--pack","midnight-mail","--at",4,"--duration",6)
    assert proof["times"] == [4,7,10]
    png(still,1208,532)
    run("filmstrip",still,error="cannot_create")
    loop = root/"postcard.png"
    clip = run("film",loop,"--pack","first-wish","--at",1.5,"--duration",2,"--fps",15,
               "--width",416,"--height",216,"snowWind",18)
    assert clip["format"] == "apng" and clip["loop"] and not clip["audio"] and clip["frames"] == 30
    original = movie(loop,416,216,2,15)
    run("film",loop,error="cannot_create")
    assert png(loop) == original
    movie(ROOT/"Docs"/"midnight-mail.png",320,180,6,8)
    default = root/"default.png"
    run("film",default,"--preset","first-look")
    movie(default,480,270,3,12)
    another = root/"file.png"
    run("film",another,"--file",path,"--fps",30,"--duration",1,"--width",260,"--height",160,"--at",0)
    movie(another,260,160,1,30)
    run("filmstrip",root/"example.png","--file",ROOT/"Examples"/"ice-ribbon.json","--at",0)
    run("film",root/"not-a-film.mov",error="usage")
    invalid = root/"bad-movie.png"
    run("film",invalid,"--pack","fir-run","--preset","first-look",error="usage")
    run("film",invalid,"--fps",15,"--duration",8,"--width",1024,"--height",624,error="film_budget")
    run("film",invalid,"--fps",30,"--duration",5,error="film_budget")
    for opt,value in [("fps",5),("fps",31),("at","nan"),("at",31),("at",-0.1),("duration",0),
                      ("duration",9),("width",259),("height",625),("fps","huge"),("duration","1.1")]:
        run("film",invalid,"--"+opt,value,error="film_range|usage")
    run("filmstrip",invalid,"--duration",9,error="film_range")
    run("film",invalid,"riders",999,error="invalid_value")
    assert not invalid.exists() and unchanged == state.read_bytes()
    print("PASS silent animated PNG, CRC, frame timing, data streams, filmstrip and budgets on real CLI exports")
    plugins = run("plugin","list")["plugins"]
    glass = next(p for p in plugins if p["id"] == "glass/1")
    assert glass["setting"] == "bulbPath" and glass["permissions"] == []
    shape_schema = run("plugin","schema","glass/1")
    assert shape_schema["anyOf"][1]["maxItems"] == 64
    assert run("help","glass","--json")["commands"]
    palette = run("glass","list")["designs"]
    assert len(palette) == 10 and [g["id"] for g in palette] == glass["templates"]
    snap = state.read_bytes()
    proofs = []
    for shape in palette:
        label = shape["id"]
        outline = run("glass","inspect","--shape",label)["glass"]
        assert outline["coversOrigin"] and outline["sampledSocket"] and 3 <= outline["segments"] <= 64
        dest = root / ("proof-"+label+".png")
        doc = run("glass","proof",dest,"--shape",label)
        assert doc["glass"] == outline
        proofs.append(png(dest,1208,532))
    assert len(set(proofs)) == len(palette)
    run("glass","inspect","--file",path)
    run("glass","inspect")
    baseglass = root/"bell.json"
    run("plugin","new","glass/1","my-bell",baseglass)
    assert run("glass","inspect","--file",baseglass)["glass"]["bulbPath"] == run("glass","inspect","--pack","carillon")["glass"]["bulbPath"]
    custom = root/"custom-glass.json"
    run("glass","new","bell","holiday",custom)
    before_glass = custom.read_bytes()
    split = root/"split.json"
    moved = root/"moved.json"
    smooth = root/"smooth.json"
    shrunk = root/"shrunk.json"
    mirrored = root/"mirrored.json"
    partial = run("glass","split",custom,1,0.4,split)["glass"]
    assert partial["segments"] == 9 and len(partial["bulbPath"][1]) == 6
    shifted = run("glass","move",split,1,1,-5,1,moved)["glass"]
    assert shifted["bulbPath"][1][2:4] == [-5,1]
    assert len(run("glass","curve",moved,1,2,smooth)["glass"]["bulbPath"][1]) == 4
    left = run("glass","remove",smooth,1,shrunk)["glass"]
    right = run("glass","mirror",shrunk,mirrored)["glass"]
    assert all(a == [(-k if not i%2 else k) for i,k in enumerate(b)] for a,b in zip(left["bulbPath"],right["bulbPath"]))
    run("pack","validate",mirrored)
    run("glass","proof",root/"new-glass.png","--file",mirrored)
    run("glass","proof",dest,"--file",custom,error="cannot_create")
    bad = root/"never.json"
    for edit,why in [(("move",custom,6,0,7,1),"invalid_value"),(("split",custom,5000,.5),"invalid_split"),
                     (("split",custom,1,0),"invalid_split"),(("split",custom,1,1),"invalid_split"),
                     (("move",custom,-1,0,1,1),"invalid_point"),(("move",custom,1,-1,1,1),"invalid_point"),
                     (("move",custom,1,0,"inf",1),"usage"),(("curve",custom,0,2),"invalid_segment"),
                     (("mirror",ROOT/"Examples"/"kite.json"),"no_glass"),
                     (("new","unknown","invalid"),"no_shape"),(("new","bell","../invalid"),"invalid_id")]:
        run("glass",*edit,bad,error=why)
    assert not bad.exists()
    run("glass","mirror",custom,custom,error="cannot_create")
    run("glass","proof",root/"unused.png","--pack","carillon","--shape","heart",error="usage")
    assert before_glass == custom.read_bytes() and state.read_bytes() == snap
    print("PASS 10 distinct glass proofs, point and curve edits, finite coordinates, pack validity, collisions and input isolation")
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

    # All plugin operations use a temporary pack directory and the signed app.
    plugin_home = root / "Paper Workshop"
    def paper(*args, **kw):
        return run(*args, home=plugin_home, **kw)
    entry = paper("plugin","list")["plugins"][0]
    assert entry["id"] == "paper/1" and entry["permissions"] == []
    assert paper("plugin","schema","paper/1")["maxItems"] == 8
    assert "ornaments" in allowed
    paper("plugin","schema","paper/2",error="unknown_plugin")
    paper("plugin","new","paper/1","../lost",root/"lost.json",error="invalid_id")
    template = root / "my-kite.json"
    assert paper("plugin","new","paper/1","my-kite",template)["pack"]["id"]=="my-kite"
    paper("plugin","new","paper/1","my-kite",template,error="cannot_create")
    example = json.loads(template.read_text())
    paper("pack","validate",template)
    paper("pack","install",template)
    assert paper("pack","show","my-kite")==example
    sample = paper("plugin","sample",template,"--at","6")["poses"][0]
    assert abs(sample["x"]-0.5)<1e-8 and abs(sample["phase"]-0.5)<1e-8
    paper("plugin","sample",template,"--at","-1",error="usage")
    paper("plugin","sample",template,"--at","inf",error="usage")
    paper("plugin","sample",ext,error="no_plugin")
    assert paper("pack","apply","my-kite","--dry-run")["changed"] == ["ornaments"]
    assert not (plugin_home/"settings.json").exists()
    initial = paper("inspect")
    changed = paper("pack","apply","my-kite","--if-match",initial["revision"])
    assert paper("get","ornaments")["value"]==example["settings"]["ornaments"]
    paper("set","ornaments",'[{"plugin":"paper/1","plu\\u0067in":"paper/1"}]',error="duplicate_key")
    bad_cases = []
    one = example["settings"]["ornaments"][0]
    layer = one["layers"][0]
    for bad in [
        {"plugin":"paper/0"}, {"name":"\n"}, {"duration":3}, {"seconds":1.999},
        {"anchor":"mouse"}, {"interpolation":"function"}, {"copies":1.5},
        {"size":145}, {"size":False}, {"script":"ignored"}, {"image":"file:///ignored"},
        {"layers":[]}, {"layers":[dict(layer,fill="#FFFF")]},
        {"layers":[dict(layer,src="https://invalid.example")]},
        {"layers":[dict(layer,path=[[1,2],[0,0],[1,0]])]},
        {"layers":[dict(layer,path=[[0,0]]*33)]},
        {"layers":[dict(layer,path=[[0,0,1,1],[0,0],[1,0]])]},
        {"layers":[dict(layer,path=[[0,0],[1,1,1],[1,0]])]},
        {"layers":[layer]*13}, {"frames":[]}, {"frames":[[0,0,0,1,0,1]]},
        {"frames":[[0,0,0,1,0,1],[0,1,1,1,0,1],[1,1,1,1,0,1]]},
        {"frames":[[0,0,0,1,0,1],[1,1,1,True,0,1]]},
        {"frames":[[0,0,0,1,0,1],[1,1,1,1,1081,1]]},
        {"frames":[[0,0,0,1,0,1],[0.99,1,1,1,0,1]]}
    ]:
        bad_cases.append([dict(one,**bad)])
    bad_cases += [[one, one], [dict(one,name=str(i)) for i in range(9)],
                  [dict(one,name=str(i),copies=12) for i in range(5)],
                  [dict(one,name=str(i),layers=[dict(layer,path=[[0,0]]*32)]*7) for i in range(2)]]
    for i,bad in enumerate(bad_cases):
        f = put(root/"bad-paper.json",dict(example,id="bad-art",settings={"ornaments":bad}))
        error = paper("pack","install",f,error="invalid_plugin")
        assert error["error"]["field"]=="ornaments" and not (plugin_home/"Packs/bad-art.json").exists(), i
    assert changed["revision"]==paper("inspect")["revision"]
    # A legitimate 384-segment drawing exceeds the pretty-printed budget.
    # It should round-trip, retain a stable revision and undo successfully.
    line = [[0.05,0.95]] + [[0.123456789,0.123456789,-0.09999999,-0.1234568,0.03,0.77999]] * 31
    dense = [dict(one,layers=[dict(layer,path=line)] * 12)]
    example2 = dict(example,id="dense",settings={"ornaments":dense})
    assert len(json.dumps(example2,indent=4)) > 65536
    fill_path = put(root/"dense.json",example2)
    paper("pack","install",fill_path)
    action = paper("pack","apply","dense","--if-match",changed["revision"])
    data = (plugin_home/"settings.json").read_bytes()
    assert len(data)<=65536 and action["revision"]==hashlib.sha256(data).hexdigest()
    paper("preset","save","dense")
    assert paper("preset","show","dense")["settings"]["ornaments"]==dense
    saved = root/"large-export.json"
    paper("export",saved)
    assert len(saved.read_bytes())<=65536 and json.loads(saved.read_bytes())["settings"]["ornaments"]==dense
    paper("rollback","--if-match",action["revision"])
    assert paper("get","ornaments")["value"] == [one]
    paper("pack","remove","dense")
    # File revisions belong to a pack. Settings have a separate revision.
    persisted = plugin_home/"Packs/my-kite.json"
    original = persisted.read_bytes()
    info = paper("pack","inspect","my-kite")
    v0 = info["revision"]
    assert v0 == hashlib.sha256(original).hexdigest() and info["history"]==[] and not info["builtIn"]
    ex = root / "copy of my kite.json"
    assert paper("pack","export","my-kite",ex)["revision"] == v0
    assert ex.read_bytes()==original
    paper("pack","export","my-kite",ex,error="cannot_create")
    paper("pack","replace",ROOT/"Packs/first-wish.json","--if-match",v0,error="builtin")
    paper("pack","replace",template,error="revision_required")
    paper("pack","restore","my-kite","../escape","--if-match",v0,error="no_snapshot")
    fresh = dict(example,name="Painted Kite")
    replacement = put(root/"kite-update.json",fresh)
    prior_settings = paper("inspect")
    proposed = paper("pack","replace",replacement,"--dry-run")
    assert proposed["changed"] and proposed["revision"]==v0
    assert persisted.read_bytes()==original
    edited = b"\n"+original+b"\n"
    persisted.write_bytes(edited)
    paper("pack","replace",replacement,"--if-match",v0,error="conflict")
    assert persisted.read_bytes()==edited
    v1 = paper("pack","inspect","my-kite")["revision"]
    action1=paper("pack","replace",replacement,"--if-match",v1)
    v2=action1["revision"]
    assert persisted.read_bytes()==replacement.read_bytes()
    assert v2==proposed["proposedRevision"] and paper("inspect")==prior_settings
    paper("pack","apply","my-kite","--pack-revision",v1,error="conflict")
    paper("pack","apply","my-kite","--pack-revision",v2,"--if-match",prior_settings["revision"],"--dry-run")
    snapshot = action1["snapshot"]
    assert paper("pack","inspect","my-kite")["history"]==[snapshot]
    paper("pack","restore","my-kite",snapshot,error="revision_required")
    paper("pack","restore","my-kite",snapshot,"--if-match",v1,error="conflict")
    assert paper("pack","restore","my-kite",snapshot,"--dry-run")["proposedRevision"]==v1
    assert paper("pack","restore","my-kite",snapshot,"--if-match",v2)["revision"]==v1
    assert persisted.read_bytes()==edited
    paths = [put(root/("design-"+str(i)+".json"),dict(example,name="Scene "+str(i))) for i in range(4)]
    def update_pack(path):
        return sp.run([str(cli),"pack","replace",str(path),"--if-match",v1],capture_output=True,
                      env=dict(os.environ,CHRISTMAS_LIGHTS_HOME=str(plugin_home)), timeout=15).returncode
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        pack_codes=list(pool.map(update_pack,paths))
    assert pack_codes.count(0)==1 and pack_codes.count(3)==3, pack_codes
    version=paper("pack","inspect","my-kite")["revision"]
    for i in range(8):
        result=paper("pack","replace",paths[i%4],"--if-match",version)
        version=result["revision"]
    assert len(paper("pack","inspect","my-kite")["history"])==6
    assert paper("inspect")==prior_settings
    print("PASS guarded pack update and exact raw restore, six snapshots, four racing editors and no profile changes")
    paper("pack","remove","my-kite")
    print("PASS native paper authoring, %d invalid designs, compact files, revision and rollback"%len(bad_cases))

    vault=root/"Keepsake testing"
    def vault_run(*args,**options):
        return run(*args,home=vault,**options)
    def bridge(*args,**options):
        return vault_run("compatibility",*args,**options)
    assert vault_run("help","compatibility","--json")["commands"]
    catalog=bridge("list")
    assert [v["keyCount"] for v in catalog["versions"]][:10]==[42,67,86,114,115,115,115,115,124,124]
    assert set(catalog["versions"][-1]["keys"])==set(vault_run("inspect")["settings"])
    assert not catalog["backups"]
    bridge("inspect","1.6",error="unsupported_version")
    bridge("export","2.0",vault/"settings.json",error="live_file")
    bridge("inspect","2.0","--pack","carillon","--preset","dummy",error="usage")
    bridge("prepare","2.7",error="revision_required")
    assert not bridge("prepare","2.7","--dry-run")["changed"] and not vault.exists()
    proof=root/"keepsake-print.png"
    result=bridge("proof","2.0",proof,"--pack","midnight-mail")
    assert "santa" in result["nonDefaultOmissions"] and not result["compatible"]
    png(proof,1208,532)
    bridge("proof","2.0",proof,"--pack","midnight-mail",error="cannot_create")
    vault_run("pack","apply","winter-gale")
    vault_run("set","snowTool","Snowmaker","fireSound","true","bulbSpacing","35")
    vault_run("preset","save","evergreen")
    copy=root/"old.json"
    report=bridge("export","2.0",copy,"--preset","evergreen")
    assert report["substitutions"]=={"snowTool":"None"} and report["kept"]==42
    assert bridge("inspect","2.0","--file",copy)["compatible"] is True
    bridge("export","2.0",copy,error="cannot_create")
    vfile=vault/"settings.json"
    custom=b"\n    "+vfile.read_bytes()+b"\n"
    vfile.write_bytes(custom)
    real=vault_run("inspect")
    rev=real["revision"]
    assert bridge("prepare","2.0","--dry-run")["changed"] and not bridge("list")["backups"]
    assert bridge("inspect","2.0")["omitted"]==report["omitted"]
    bridge("prepare","2.0","--if-match","wrong",error="conflict")
    assert not bridge("list")["backups"] and vfile.read_bytes()==custom
    saved=bridge("prepare","2.0","--if-match",rev)
    assert saved["changed"] and vfile.read_bytes()==copy.read_bytes()
    key=saved["backup"]
    current=saved["revision"]
    archive=vault/"Compatibility"/(key+".json")
    assert archive.read_bytes()==custom and archive.stat().st_mode & 0o077==0
    assert bridge("list")["backups"]==[key]
    assert bridge("restore",key,"--dry-run")["restoresSound"]
    bridge("restore",key,"--if-match",current,error="sound_confirmation")
    bridge("restore",key,"--if-match",rev,"--allow-sound",error="conflict")
    assert vfile.read_bytes()==copy.read_bytes()
    archive.write_bytes(custom+b"\n")
    bridge("restore",key,"--if-match",current,"--allow-sound",error="modified_backup")
    archive.unlink()
    archive.symlink_to(copy)
    bridge("restore",key,"--if-match",current,"--allow-sound",error="unreadable")
    archive.unlink()
    archive.write_bytes(custom)
    exact=bridge("restore",key,"--if-match",current,"--allow-sound")
    assert exact["exact"] and vfile.read_bytes()==custom
    assert not bridge("prepare",catalog["versions"][-1]["version"],"--if-match",rev)["changed"] and vfile.read_bytes()==custom
    bridge("prepare","2.0","--if-match",rev)
    edit=json.loads(vfile.read_bytes())
    edit["settings"]["snowWind"]=-73
    changed=json.dumps(edit).encode()
    vfile.write_bytes(changed)
    updated=vault_run("inspect")["revision"]
    bridge("restore",key,"--if-match",updated,error="profile_changed")
    merged=bridge("restore",key,"--dry-run","--keep-changes")
    assert merged["keptEdits"]==["snowWind"] and vfile.read_bytes()==changed
    actual=bridge("restore",key,"--keep-changes","--allow-sound","--if-match",updated)
    assert actual["keptEdits"]==["snowWind"] and not actual["exact"]
    assert vault_run("inspect")["settings"]==dict(real["settings"],snowWind=-73)
    assert any(p.read_bytes()==changed for p in (vault/"History").glob("*.json"))
    bridge("restore",key,"--keep-changes","--dry-run",error="profile_changed")
    vfile.write_bytes(b'{"format":1,"settings":{"futureSetting":1}}')
    bridge("prepare","2.0","--dry-run",error="unknown_key")
    assert b"futureSetting" in vfile.read_bytes()
    print("PASS projected versions, printed pair, private backup, invalid paths, concurrent and older edits, exact restore and sound opt-in")

    weather=root/"Winter weather"
    def frost(*args,**options): return run(*args,home=weather,**options)
    cold=frost("inspect")
    assert not any(cold["settings"][k] for k in ("snowCrystal","snowStreaks","spindrift","branchSnow"))
    for k,v in (("snowCrystal",1.1),("snowStreaks",-1),("spindrift","false"),("branchSnow",1),
                ("branchCapacity",0),("branchCapacity",2.5),("branchCapacity",15),("branchCatch",-0.01),
                ("branchShake",211),("branchRecoil",2.01),("crystalScale",0.64)):
        frost("set",k,v,error="invalid_value")
    assert frost("inspect")==cold
    frost("pack","apply","winter-gale")
    gust=frost("inspect")
    assert gust["settings"]["branchSnow"] and gust["settings"]["snowGust"]==62
    frost("pack","apply","carillon")
    assert frost("get","branchCapacity")["value"]==6 and frost("get","snowStreaks")["value"]==0.74
    frost("set","branchCatch",0.52,"crystalScale",1.5,"branchShake",43,"branchRecoil",1.3)
    assert frost("get","branchCatch")["value"]==0.52
    exports=root/"editable-winter.json"
    frost("export",exports)
    frost("pack","apply","fir-run")
    assert not any(frost("inspect")["settings"][k] for k in ("snowCrystal","snowStreaks","spindrift","branchSnow"))
    frost("import",exports,"--if-match",frost("inspect")["revision"])
    assert frost("get","branchShake")["value"]==43 and frost("get","crystalScale")["value"]==1.5
    print("PASS branch controls, bad inputs, weather export, scene reset and glass overlay")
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
    # A northern sky is an optional overlay. Imported packs cannot turn it on.
    clear=root/"sky"
    def night(*a,**kw):
        return run(*a,home=clear,**kw)
    keys={k for k,item in settings.items() if item["x-group"]=="Northern lights"}
    assert len(keys)==20 and "skyOverlay" in keys and "skyOverlay" not in allowed
    baseline=night("inspect")
    assert not any(baseline["settings"][k] for k in ("skyOverlay","aurora","moon","meteorRate"))
    night("set","aurora","yes",error="invalid_json")
    for key,value in [("aurora",1),("auroraCurtains",0),("auroraCurtains",5),("auroraLow","turquoise"),
                      ("auroraAltitude",1),("auroraSpeed",-0.01),("auroraSeed",4.5),("auroraGlow",2),
                      ("moonPhase",1.2),("moonRadius",1),("moonX",0),("meteorRate",40),("meteorSpeed",0),
                      ("meteorColor","#X1234F"),("skyOverlay",0.46)]:
        night("set",key,value,error="invalid_value")
    forbidden=put(root/"overlay.json",dict(format=1,name="Overlay",id="sky-test",settings={"skyOverlay":0.1}))
    night("pack","install",forbidden,error="restricted_setting")
    night("mix","new","star",root/"forbidden.json","celestial=borealis","--set","skyOverlay",0.1,error="restricted_setting")
    parts=night("mix","layers")["layers"]
    assert set(next(r for r in parts if r["id"]=="celestial")["keys"])==keys-{"skyOverlay"}
    invalid=root/"celestial-invalid.json"
    night("mix","new","blank",invalid,"celestial=fir-run",error="empty_layer")
    plan=root/"sky.json"
    night("mix","new","dusk",plan,"sky=powder-day","celestial=borealis","glass=carillon","--set","moonPhase",0.5)
    dusk=night("mix","inspect",plan)
    assert dusk["settings"]["aurora"] and dusk["origins"]["moonPhase"]=="@override"
    night("mix","preview",plan,root/"dusk.png")
    assert png(root/"dusk.png",1208,532)
    def isolated(file,sec,**overrides):
        path=root/(file+".png")
        look=dict(snowfall="false",lightsEdgeMask=0,**overrides)
        pairs=[p for pair in look.items() for p in pair]
        night("preview",path,"--width",534,"--height",278,"--at",sec,"--scale",1,*pairs)
        return png(path,534,278)
    phases=[isolated("moon-"+str(i),1,moon="true",moonPhase=phase) for i,phase in enumerate((0,0.15,0.25,0.50,0.75,0.85))]
    assert len(set(phases))==len(phases)
    a=isolated("aurora-a",0,aurora="true")
    b=isolated("aurora-b",2,aurora="true")
    assert a!=b and b==isolated("repeat",2,aurora="true")
    assert a==isolated("frozen",2,aurora="true",auroraSpeed=0)
    assert b!=isolated("other",2,aurora="true",auroraSeed=71)
    clear_sky=isolated("empty",1)
    assert clear_sky==isolated("no-glow",2,aurora="true",auroraGlow=0)
    assert clear_sky==isolated("waiting",0.5,meteorRate=8)
    assert clear_sky!=isolated("shooting",1.84,meteorRate=8)
    assert clear_sky==isolated("gone",3,meteorRate=8)
    night("film",root/"motion.png","--pack","borealis","--width",414,"--height",225,"--at",1,
          "--duration",1,"--fps",8)
    assert b"acTL" in (root/"motion.png").read_bytes()
    assert baseline==night("inspect")
    night("pack","apply","borealis")
    assert night("get","aurora")["value"] and night("get","skyOverlay")["value"]==0
    night("set","skyOverlay",0.18)
    profile=night("inspect")
    planned=night("compatibility","inspect","3.0")
    assert {"skyOverlay","aurora","moon"}<=set(planned["nonDefaultOmissions"])
    assert not planned["compatible"]
    swapped=night("compatibility","prepare","3.0","--if-match",profile["revision"])
    night("compatibility","restore",swapped["backup"],"--if-match",swapped["revision"])
    assert night("inspect")==profile
    print("PASS 20 sky controls, six phases, matching and advancing auroras, shooting stars, film, mixer and profile projection")
    station=root/"depot"
    def train(*a,**kw):
        return run(*a,home=station,**kw)
    def trip(*a,pack="holly-line",time=0,**kw):
        size=[] if "--width" in a or "--height" in a else ["--width",604,"--height",266]
        return train("railway","sample","--pack",pack,"--at",time,*size,*a,**kw)
    assert train("help","railway","--json")["commands"]
    railwayKeys={k for k,item in settings.items() if item["x-group"]=="Railway"}
    assert len(railwayKeys)==18 and railwayKeys<=set(allowed)
    plain=train("inspect")
    assert not plain["settings"]["railway"]
    train("railway","sample",error="inactive")
    train("railway","bad",error="usage")
    for key,v in (("trainSpeed",1),("railway",1),("trainDirection","Up"),("trainCargo","Live animals"),
                  ("trainPaint","wrong"),("trainScale",4),("trainInterval",-1),("trainCars",8),
                  ("trainSteam",2),("trainGlow",3),("railRise",-2),("stationWait",60),("stationPosition",0)):
        trip(key,v,error="invalid_value")
    trip("--file",root/"invalid.json",error="usage")
    trip("--width",12,error="usage")
    trip("--height",1700,error="usage")
    trip(time=121,error="usage")
    trip(time="nan",error="usage")
    a=trip()
    assert a["stops"] and a["direction"]=="Eastbound" and a["phase"]=="rolling"
    assert 0<a["braking"]<a["arrival"]<a["departure"]<a["ends"]<a["nextTrain"]<60
    slow=trip(time=(a["braking"]+a["arrival"])/2)
    assert slow["phase"]=="braking" and 0<slow["speed"]<a["speed"]
    stopped=trip(time=a["arrival"]+0.2)
    waiting=trip(time=a["departure"]-0.2)
    assert waiting["phase"]=="boarding" and stopped["speed"]==0
    assert [v["kind"] for v in waiting["vehicles"]]==["engine","Passengers","Parcels","Tree farm"]
    assert waiting["vehicles"]==stopped["vehicles"]
    for j,(m,n) in enumerate(zip(waiting["vehicles"],waiting["vehicles"][1:])):
        assert abs((m["arcDistance"]-n["arcDistance"])/a["scale"]-(98 if not j else 84))<1e-5
    leaving=trip(time=a["departure"]+0.3)
    assert leaving["phase"]=="departing" and 0<leaving["speed"]<a["speed"]
    assert leaving["vehicles"][0]["x"]>stopped["vehicles"][0]["x"]
    assert trip(time=a["ends"]+0.1)["phase"]=="waiting"
    returning=trip(time=a["nextTrain"]+0.4)
    assert returning["trip"]==2 and returning["direction"]=="Westbound"
    west=trip(pack="gingerbread-local",time=5.6)
    assert west["direction"]=="Westbound" and not west["stops"] and "platform" not in west
    assert len(west["vehicles"])==6 and west["vehicles"][0]["x"]<west["vehicles"][1]["x"]
    assert not trip("stationWait",0)["stops"]
    assert len(trip("trainCars",7)["vehicles"])==8
    assert trip("trainCars",0,"trainSpeed",30)["speed"]==30
    rehearsal=root/"railway.json"
    train("mix","new","village-train",rehearsal,"railway=holly-line","village=bell-street","celestial=foxglove-moon")
    assert train("railway","sample","--width",604,"--height",266,"--file",rehearsal,"--at",5)["vehicles"]==trip(time=5)["vehicles"]
    train("mix","build",rehearsal,root/"combined.json")
    assert train("railway","sample","--width",604,"--height",266,"--file",root/"combined.json","--at",4)["vehicles"]==trip(time=4)["vehicles"]
    def stillTrain(file,t,*args):
        path=root/("train-"+file+".png")
        train("preview",path,"--pack","holly-line","--at",t,"--width",604,"--height",266,
              "--scale",1,"lightsEdgeMask",0,"snowfall","false","aurora","false","moon","false","meteorRate",0,"trainSteam",0,*args)
        return png(path,604,266)
    platform=stillTrain("dwell",a["arrival"]+0.35)
    assert platform==stillTrain("dwell-late",a["departure"]-0.25)
    assert platform!=stillTrain("moving",a["braking"]+0.3)
    assert platform!=stillTrain("gone",a["ends"]+0.08)
    assert platform!=stillTrain("timber",a["arrival"]+0.35,"railBridge","false")
    assert platform!=stillTrain("no-light",a["arrival"]+0.35,"trainLights","false","trainGlow",0)
    assert platform!=stillTrain("no-coach",a["arrival"]+0.35,"trainCargo","Tree farm")
    train("film",root/"east.png","--pack","holly-line","--width",432,"--height",212,"--at",1,
          "--duration",1,"--fps",8)
    assert b"acTL" in (root/"east.png").read_bytes()
    assert train("inspect")==plain
    train("pack","apply","holly-line")
    saved=train("inspect")
    assert saved["settings"]["railway"] and not saved["settings"]["fireSound"]
    assert train("railway","sample","--width",604,"--height",266,"--at",a["arrival"]+0.2)["phase"]=="boarding"
    train("preset","save","depot")
    assert train("railway","sample","--preset","depot")==train("railway","sample","--width",880,"--height",456,"--at",3)
    train("railway","sample","--preset","depot","--pack","holly-line",error="usage")
    projected=train("compatibility","inspect","3.1")
    assert "railway" in projected["nonDefaultOmissions"]
    backup=train("compatibility","prepare","3.1","--if-match",saved["revision"])
    train("compatibility","restore",backup["backup"],"--if-match",backup["revision"])
    assert saved==train("inspect")
    print("PASS real train timetable, spacing, direction, model changes, timed PNG comparisons, motion, pack and profile recovery")
    version = run("--version")["version"]
    library = run("album", "list")
    cards = library["cards"]
    assert library["pageSize"] == 6 and library["pages"] == (len(cards)+5)//6
    seen = []
    for i in range(1, library["pages"]+1):
        dest = root / ("index-%d.png" % i)
        page = run("album", "sheet", dest, "--page", i)
        assert page["page"] == i
        seen.extend(page["versions"])
        digest = png(dest,1360,1008)
        run("album", "sheet", dest, error="cannot_create")
        assert png(dest) == digest
    assert seen == [e["version"] for e in reversed(cards)]
    for bad in (0,library["pages"]+1,"one",-1):
        run("album", "sheet", root/"never.png", "--page", bad, error="no_page|usage")
    run("album", "spread", "no-such-release", root/"never.png", error="no_card")
    assert not (root/"never.png").exists()
    for release in (cards[0], cards[-1]):
        dest = root / ("book-%s.png" % release["version"])
        run("album", "spread", release["version"], dest)
        png(dest,1208,532)
        run("album", "spread", release["version"], dest, error="cannot_create")
    print("PASS %d index pages with no omissions or repeats, cover spreads and output collision checks" % library["pages"])
    assert cards[-1]["version"] == version
    for entry in cards:
        target = root / (entry["version"] + ".png")
        run("album", "card", entry["version"], target)
        png(target,1360,1008)
    run("album", "card", "99", root/"no.png", error="no_card")
    print("PASS concurrent writers, 20-snapshot bound and %d rendered cards" % len(cards))
    print("PASS %d CLI subprocess checks + 4 concurrent setting editors + 4 pack editors • %d settings" % (calls,len(settings)))
