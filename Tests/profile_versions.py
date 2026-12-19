#!/usr/bin/env python3
"""Run trusted earlier macOS releases in fresh, throwaway profiles only.

Usage: python3 Tests/profile_versions.py PATH_TO_NEW_LIGHTS --trusted-archives "$PWD/dist"
The directory must hold trusted, reviewed macOS release ZIPs with SHA256SUMS.
Do not use downloads you would not be comfortable installing yourself.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import subprocess
import tempfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("cli", type=Path)
parser.add_argument("--trusted-archives", type=Path, required=True)
parser.add_argument("--only", action="append", default=[])
a = parser.parse_args()
latest = a.cli.absolute()
archive_dir = a.trusted_archives.absolute()


def cmd(binary, *argv):
    # Hard guard against opening the GUI. The app executable enters its CLI
    # only through this link or through an explicit --cli switch.
    if binary.name != 'lights':
        raise RuntimeError('Pass the lights CLI, never the graphical executable')
    result = subprocess.run([str(binary), *map(str, argv)], capture_output=True, check=False,
                            env=env, timeout=45, text=True)
    if result.returncode:
        raise AssertionError((binary.name, argv, result.returncode, result.stderr[:500]))
    return json.loads(result.stdout)


def verify_archive(version, folder):
    name = "Christmas-Lights-" + version
    package = archive_dir / version / (name + "-macOS.zip")
    expected = hashlib.sha256(package.read_bytes()).hexdigest() + "  " + package.name
    assert expected in (package.parent / "SHA256SUMS").read_text().splitlines()
    subprocess.run(["/usr/bin/unzip", "-q", str(package), "-d", str(folder)], check=True)
    app = folder / name / "Christmas Lights.app"
    subprocess.run(["/usr/bin/codesign", "--verify", "--strict", str(app)], check=True)
    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    assert info["CFBundleShortVersionString"] == version
    assert info["CFBundleIdentifier"] == "local.jess.christmas-lights"
    binary = app / "Contents/MacOS/ChristmasLights"
    assert binary.is_file() and not binary.is_symlink()
    link = binary.parent / 'lights'
    assert link.is_symlink() and link.resolve() == binary.resolve()
    return link


with tempfile.TemporaryDirectory(prefix="christmas-compat-") as directory:
    root = Path(directory)
    env = dict(os.environ, CHRISTMAS_LIGHTS_HOME=str(root / "blank"))
    active = cmd(latest, "--version")["version"]
    plans = cmd(latest, "compatibility", "list")["versions"]
    assert plans[-1]["version"] == active
    wanted = a.only or [p["version"] for p in plans[:-1]]
    assert wanted and set(wanted) <= {p["version"] for p in plans[:-1]}
    for target in wanted:
        entry = next(p for p in plans if p["version"] == target)
        folder = root / target
        folder.mkdir()
        old = verify_archive(target, folder)
        env["CHRISTMAS_LIGHTS_HOME"] = str(folder / "profile")
        assert cmd(old, "--version")["version"] == target
        supported = cmd(old, "schema")["properties"]["settings"]["properties"]
        assert sorted(supported) == entry["keys"], (target, "key set")
        cmd(latest, "pack", "apply", "north-pole")
        cmd(latest, "set", "snowTool", "Plow", "snowCrystal", 0.82, "branchSnow", "true",
            "branchCapacity", 8, "snowWind", 31, "bulbSize", 1.67)
        if "aurora" in plans[-1]["keys"]:
            cmd(latest,"set","aurora","true","moon","true","moonPhase",0.35,"skyOverlay",0.12,"meteorRate",8)
        if "railway" in plans[-1]["keys"]:
            cmd(latest,"set","railway","true","trainCars",5,"trainPaint","#9E251F","stationWait",3.65)
        path = folder / "profile/settings.json"
        manual = b"  " + path.read_bytes() + b"\n \n"
        path.write_bytes(manual)
        original = cmd(latest, "inspect")
        projected = folder / "projected.json"
        info = cmd(latest, "compatibility", "export", target, projected)
        assert path.read_bytes() == manual
        assert json.loads(projected.read_bytes())["settings"].keys() == supported.keys()
        saved = cmd(latest, "compatibility", "prepare", target, "--if-match", original["revision"])
        assert saved["changed"] == (not info["compatible"])
        if saved["changed"]:
            assert path.read_bytes() == projected.read_bytes()
        cmd(old, "validate", projected)
        current = cmd(old, "inspect")
        assert current["settings"]["bulbSize"] == 1.67 and current["settings"]["snowWind"] == 31
        assert current["settings"]["snowTool"] == ("None" if target == "2.0" else "Plow")
        png = folder / "older.png"
        cmd(old, "preview", png, "--width", 396, "--height", 228, "--at", 6.25, "--scale", 1)
        assert png.read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
        if saved["changed"]:
            key = saved["backup"]
            exact = cmd(latest, "compatibility", "restore", key, "--if-match", saved["revision"])
            assert exact["exact"] and path.read_bytes() == manual
            again = cmd(latest, "compatibility", "prepare", target, "--if-match", original["revision"])
            assert again["backup"] == key
        cmd(old, "set", "snowWind", -18, "--if-match", current["revision"])
        if saved["changed"]:
            revision = cmd(latest, "inspect")["revision"]
            merged = cmd(latest, "compatibility", "restore", key, "--keep-changes", "--if-match", revision)
            assert merged["keptEdits"] == ["snowWind"]
        result = cmd(latest, "inspect")["settings"]
        assert result == dict(original["settings"], snowWind=-18), (target, "a newer preference was lost")
        print("PASS", target, len(supported), "real schema, export, native earlier preview, compatible write,",
              "exact recovery and merged edits" if saved["changed"] else "no preparation needed", flush=True)
    print("PASS", len(wanted), "archived readers checked against", active)
