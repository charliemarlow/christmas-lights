#!/usr/bin/env python3
"""Turn a completed local fixture run into a path-free test record.

Use only logs from this checkout's Tests/run.sh. Never run a program from
a downloaded archive. Verification reads the two executables and card.
"""
from argparse import ArgumentParser
from hashlib import sha256
import json
from pathlib import Path
import plistlib
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
SCENES = {"cadence": "test snow", "fir-run": "fir-run", "hearth": "hickory-house",
          "flight": "north-pole", "ornaments": "first-wish", "gale": "winter-gale",
          "medley": "sugarplum-crossing", "borealis": "borealis", "train": "holly-line"}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def load(path, limit=2_000_000):
    check(path.is_file() and not path.is_symlink() and path.stat().st_size <= limit, "Missing or invalid input.")
    return path.read_bytes()


def identity(app, saver):
    app, saver = app / "Contents", saver / "Contents"
    app_info, saver_info = (plistlib.loads(load(b / "Info.plist")) for b in (app, saver))
    version = app_info["CFBundleShortVersionString"]
    build = app_info["CFBundleVersion"]
    check(re.fullmatch(r"\d{1,4}\.\d{1,4}", version) and re.fullmatch(r"\d{1,7}", build), "Invalid version.")
    check(version == saver_info["CFBundleShortVersionString"] and build == saver_info["CFBundleVersion"],
          "App and saver versions differ.")
    files = {"app": app / "MacOS/ChristmasLights", "saver": saver / "MacOS/ChristmasLightsSaver",
             "albumPhoto": app / ("Resources/Album/" + version + ".png")}
    return {"version": version, "build": build,
            "sha256": {key: sha256(load(file, 128 << 20)).hexdigest() for key, file in files.items()}}


def extract(pattern, text):
    match = re.search(pattern, text, flags=re.MULTILINE)
    check(match and len(re.findall(pattern, text, flags=re.MULTILINE)) == 1, "Missing or duplicated test result.")
    return match.groups()


def summarize(log):
    text = load(log).decode()
    begin, = extract(r"^Fixture results in (.+)$", text)
    end, = extract(r"^Results in (.+)$", text)
    result = Path(begin)
    check(begin == end and result.resolve().parent == (ROOT / "build/evidence").resolve()
          and re.fullmatch(r"check\.[A-Za-z0-9]+", result.name) and not result.is_symlink(),
          "The log must refer to one completed test run in this checkout.")
    home = result / "Fixture Home"
    stamp = identity(home / "Applications/Christmas Lights.app", home / "Library/Screen Savers/Christmas Lights.saver")
    report = json.loads(load(result / "doctor.json"))
    check(report["isolatedSettings"] and report["ok"] and report["invalidPackCount"] == 0,
          "Health check did not pass.")
    for key in ("app", "saver"):
        check(report[key]["signatureIntact"] and report[key]["version"] == stamp["version"],
              "Signature or version mismatch in fixture.")
    for marker in ("native button targeted the expected engine URL. Launch was intercepted.",
                   "PASS AppKit power, all edges", "PASS illustrated card, dismissal",
                   "PASS native Workshop edit", "PASS loaded saver preview",
                   "PASS isolated install, update and bundle rollback with unchanged settings"):
        check(marker in text, "Missing a required native, upgrade or companion check.")
    check(load(result / "before.json") == load(result / "after.json"), "Fixture settings changed on upgrade.")
    cli, settings = extract(r"^PASS (\d+) CLI subprocess checks .* (\d+) settings$", text)
    mixer, layer_keys = extract(r"^PASS (\d+) mixer commands, (\d+) layer settings,", text)
    mcp, = extract(r"^Passed (\d+) checks against the installed MCP server over stdio\.$", text)
    panels = re.findall(r"^PASS isolated live fixture capture ([a-z0-9-]+)$", text, flags=re.MULTILINE)
    check(len(set(panels)) == len(panels), "Repeated panel identifier.")
    for panel in panels:
        check(load(result / ("ui/" + panel + ".png"), 16 << 20).startswith(b"\x89PNG\r\n\x1a\n"),
              "Missing native panel capture.")
    evidence = dict(cli=int(cli), mixer=int(mixer), mcpStdio=int(mcp), layerSettings=int(layer_keys),
                    settings=int(settings), cards=int(report["cards"]), builtInPacks=int(report["packCount"]),
                    ownWindowCaptures=len(panels), passiveSaver=True, buttonLaunchIntercepted=True,
                    fixtureUpgradeAndRollback=True)
    train = re.findall(r"^PASS (\d+) actual car positions, (\d+) drive wheel angles, .*CLI frame identity$", text, re.M)
    if train:
        check("PASS real passive east and west trains" in text and "30/60/120 Hz identity" in text,
              "Missing live train tests.")
        evidence["railway"] = dict(carPositionsCompared=int(train[0][0]), wheelAnglesCompared=int(train[0][1]),
                                   stationPngIdentical=True, simulatedUpdatesPerSecond=[30, 60, 120])
    rates = []
    for leaf, scene in SCENES.items():
        path = result / (leaf + ".txt")
        if not path.exists():
            continue
        sample = load(path, 8192).decode()
        check(sample in text and sample.startswith("Saver: " + stamp["version"] + ","),
              "The cadence log differs from its recorded sample.")
        callbacks, = extract(r"^Display-link callbacks: ([\d.]+) fps,", sample)
        distinct, frames, p50, p95, maximum, gaps = extract(
            r"^Distinct captured snow-field frames: ([\d.]+) fps, (\d+) samples, p50 ([\d.]+) ms, "
            r"p95 ([\d.]+) ms, max ([\d.]+) ms, (\d+) gaps >=30 ms$", sample)
        rates.append(dict(scene=scene, displayLinkHz=float(callbacks), distinctFps=float(distinct),
                          samples=int(frames), p50Ms=float(p50), p95Ms=float(p95), maxMs=float(maximum),
                          gapsAtLeast30ms=int(gaps)))
    check(len(rates) == text.count("Distinct captured snow-field frames:"),
          "Add this suite’s new preview to the allowlist in Tests/receipt.py.")
    return {"format": "lights-test/1", "tested": stamp, "checks": evidence,
            "screenSaver": {"entryPoint": "ScreenSaverView preview", "fullScreenLockHost": False,
                            "visualSamples": rates}}


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="Local Tests/run.sh log, or the JSON record when verifying")
    parser.add_argument("--verify", type=Path, help="Folder containing both unpacked bundles")
    args = parser.parse_args()
    if args.verify:
        entry = json.loads(load(args.input))
        actual = identity(args.verify / "Christmas Lights.app", args.verify / "Christmas Lights.saver")
        check(entry["format"] == "lights-test/1" and actual == entry["tested"],
              "Version, executable or album photo differs from the recorded build.")
        print("PASS", actual["version"], "both executable hashes and the album photo match the tested fixture")
    else:
        print(json.dumps(summarize(args.input), indent=2, sort_keys=True, allow_nan=False))


if __name__ == "__main__":
    try:
        main()
    except (KeyError, OSError, UnicodeError, TypeError, ValueError, plistlib.InvalidFileException):
        sys.exit("Could not verify this build or record. Use one complete test log and its original fixture.")
