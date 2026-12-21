#!/usr/bin/env python3
"""Wrap the tested release app in a Finder disk image. See Docs/Distribution.md."""
import argparse
from contextlib import contextmanager
from hashlib import sha256
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile

from ds_store import DSStore
from mac_alias import Alias

ROOT = Path(__file__).resolve().parents[1]
VOLUME = "Christmas Lights"
APP = VOLUME + ".app"
ART = ".background/Install.tiff"
DMG = "Christmas-Lights.dmg"
ICONS = {APP: (150, 203), "Applications": (454, 203)}


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def run(*args):
    subprocess.run(args, check=True)


@contextmanager
def mount(image, folder, access):
    folder.mkdir()
    run("hdiutil", "attach", "-nobrowse", "-noautoopen", "-owners", "off",
        access, "-mountpoint", folder, image)
    try:
        require(folder.is_mount(), "Disk image did not mount at the expected location.")
        yield folder
    finally:
        run("hdiutil", "detach", folder)


def layout(root):
    alias = Alias.for_file(str(root / ART))
    # The Finder alias must survive a different mount path on the recipient's Mac.
    alias.volume.posix_path = ("/Volumes/" + VOLUME).encode()
    with DSStore.open(str(root / ".DS_Store"), "w+") as db:
        db["."]["vSrn"] = ("long", 1)
        db["."]["vstl"] = ("type", b"icnv")
        db["."]["bwsp"] = dict(ShowStatusBar=False, ShowTabView=False, ShowSidebar=False,
            ShowToolbar=False, ShowPathbar=False, ContainerShowSidebar=False,
            WindowBounds="{{180, 138}, {604, 436}}", SidebarWidth=0)
        db["."]["icvp"] = dict(viewOptionsVersion=1, backgroundType=2,
            backgroundImageAlias=alias.to_bytes(), backgroundColorRed=0.9,
            backgroundColorGreen=0.95, backgroundColorBlue=0.98, gridOffsetX=0.0,
            gridOffsetY=0.0, gridSpacing=100.0, arrangeBy="none", showIconPreview=True,
            showItemInfo=False, labelOnBottom=True, textSize=13.0, iconSize=96.0)
        for name, point in ICONS.items():
            db[name]["Iloc"] = point


def verify_layout(root):
    require({f.name for f in root.iterdir() if not f.name.startswith(".")} == set(ICONS),
            "Unexpected visible files on image.")
    require(os.readlink(root / "Applications") == "/Applications", "Incorrect Applications link.")
    require((root / ART).is_file(), "Missing artwork.")
    store = root / ".DS_Store"
    for marker in (str(Path.home()), str(ROOT), "/private/var/folders/"):
        for encoding in ("utf8", "utf-16-be", "utf-16-le"):
            require(marker.encode(encoding) not in store.read_bytes(), "Local path in Finder data.")
    with DSStore.open(str(store), "r") as db:
        for name, point in ICONS.items():
            require(db[name]["Iloc"] == point, "Missing icon position.")
        require(db["."]["vstl"][1] == b"icnv", "Expected Finder icon view.")
        options = db["."]["icvp"]
        alias = Alias.from_bytes(options["backgroundImageAlias"])
        require(options["backgroundType"] == 2 and alias.target.posix_path == "/" + ART and
                alias.volume.name == VOLUME and alias.target.cnid == (root / ART).stat().st_ino,
                "Incorrect Finder background alias.")
    print("PASS application, Applications shortcut, icon locations and background alias", flush=True)


def build(src, disk, work, version):
    raw = work / "installer.dmg"
    art = work / "art.tiff"
    run("xcrun", "swift", ROOT / "Scripts/DiskArtwork.swift",
        src / APP / "Contents/Resources/Album" / (version + ".png"), art)
    run("hdiutil", "create", "-size", "64m", "-fs", "HFS+", "-volname", VOLUME,
        "-nospotlight", raw)
    with mount(raw, work / "stage", "-readwrite") as root:
        run("ditto", src / APP, root / APP)
        (root / "Applications").symlink_to("/Applications")
        (root / ART).parent.mkdir()
        shutil.copyfile(art, root / ART)
        layout(root)
        verify_layout(root)
    run("hdiutil", "convert", raw, "-format", "UDZO", "-imagekey", "zlib-level=9",
        "-o", disk)


def verify(src, disk, work, version):
    run("hdiutil", "verify", "-quiet", disk)
    prefix = work / "Test Home"
    copied = prefix / "Applications" / APP
    copied.parent.mkdir(parents=True)
    with mount(disk, work / "test", "-readonly") as root:
        verify_layout(root)
        require((root / APP).is_dir() and not (root / APP).is_symlink(), "Expected an app bundle.")
        run("codesign", "--verify", "--deep", "--strict", root / APP)
        run("ditto", root / APP, copied)
    run("diff", "-rq", src / APP, copied)
    run("codesign", "--verify", "--deep", "--strict", copied)
    program = copied / "Contents/MacOS/ChristmasLights"
    run("xcrun", "lipo", program, "-verify_arch", "arm64", "x86_64")
    cli = program.parent / "lights"
    require(os.readlink(cli) == "ChristmasLights", "Incorrect command-line link.")
    os.environ["CHRISTMAS_LIGHTS_HOME"] = str(work / "fixture")
    run(program, "--self-test")
    run(cli, "--version")
    run(cli, "doctor", "--prefix", prefix)
    shot = work / "card.png"
    run(cli, "album", "card", version, shot)
    run("cmp", shot, src / "Cards" / (version + ".png"))
    run(cli, "preview", work / "test.png", "--pack", "holly-line", "--scale", "1")
    print("PASS mounted read-only, copied, ejected, verified both architectures and ran the copied app")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("version", help="Local verified distribution in dist/VERSION")
    parser.add_argument("--verify", type=Path, help="Check an existing DMG against the local archive")
    opts = parser.parse_args()
    version = opts.version
    require(re.fullmatch(r"[0-9]+\.[0-9]+", version), "Expected a release such as 3.2.")
    dist = ROOT / "dist" / version
    name = "Christmas-Lights-" + version
    archive = dist / (name + "-macOS.zip")
    target = dist / "Finder"
    if not opts.verify:
        require(not target.exists(), "Move the existing Finder directory aside before rebuilding.")
    manifest = [line for line in (dist / "SHA256SUMS").read_text().splitlines()
                if not line.endswith("  " + DMG)]
    expected = {name + suffix for suffix in ("-Card.png", "-macOS.zip", "-source.zip")}
    require(len(manifest) == 3 and all(re.fullmatch(r"[0-9a-f]{64}  .+", line) for line in manifest)
            and {line[66:] for line in manifest} == expected, "Unexpected release manifest.")
    require(sha256(archive.read_bytes()).hexdigest() + "  " + archive.name in manifest,
            "The local macOS archive differs from its manifest.")
    run(sys.executable, ROOT / "Tests/privacy.py", archive)
    (ROOT / "build").mkdir(exist_ok=True)
    work = Path(tempfile.mkdtemp(prefix="image.", dir=ROOT / "build"))
    try:
        run("unzip", "-q", archive, "-d", work)
        src = work / name
        require((src / "COMMIT").read_text().strip() ==
                subprocess.check_output(["git", "rev-parse", "v" + version + "^{commit}"], cwd=ROOT, text=True).strip(),
                "Archive and release tag disagree.")
        record = ROOT / "Docs/Checks" / (version + ".json")
        run(sys.executable, ROOT / "Tests/receipt.py", record, "--verify", src)
        run("codesign", "--verify", "--deep", "--strict", src / APP)
        meta = plistlib.loads((src / APP / "Contents/Info.plist").read_bytes())
        require(meta["CFBundleIdentifier"] == "local.jess.christmas-lights" and
                meta["CFBundleShortVersionString"] == version, "Unexpected app identity.")
        out = work / "Finder"
        out.mkdir()
        disk = opts.verify.resolve() if opts.verify else out / DMG
        if not opts.verify:
            build(src, disk, work, version)
        verify(src, disk, work, version)
        digest = sha256(disk.read_bytes()).hexdigest()
        print(digest, DMG)
        if not opts.verify:
            (out / "SHA256SUMS").write_text("\n".join([*manifest, digest + "  " + DMG]) + "\n")
            out.rename(target)
            print("Verified disk image in", target)
    finally:
        if any((work / f).is_mount() for f in ("stage", "test")):
            print("Leaving mounted workspace untouched at", work, file=sys.stderr)
        else:
            shutil.rmtree(work)


if __name__ == "__main__":
    main()
