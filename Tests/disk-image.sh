#!/bin/bash
# Run against the local image or an identical download. A clean temporary home
# stands in for the Finder destination. No user settings or real app are touched.
set -euo pipefail
cd "$(dirname "$0")/.."
disk="$1"
expected="$2"
[[ "$expected" =~ ^[a-f0-9]{64}$ ]]
test "$(shasum -a 256 "$disk" | cut -d ' ' -f1)" = "$expected"
hdiutil verify -quiet "$disk"
mkdir -p build
work="$(mktemp -d "$PWD/build/Finder-check.XXXXXXXX")"
mount="$work/Image"
prefix="$work/Fresh Mac"
copy="$prefix/Applications/Christmas Lights.app"
mkdir -p "$mount" "$prefix/Applications"
printf 'Fixture in %s\n' "$work"
hdiutil attach -readonly -quiet -nobrowse -noautoopen -mountpoint "$mount" "$disk"
trap 'hdiutil detach -quiet "$mount"' EXIT
test "$(readlink "$mount/Applications")" = /Applications
codesign --verify --deep --strict "$mount/Christmas Lights.app"
ditto "$mount/Christmas Lights.app" "$copy"
hdiutil detach -quiet "$mount"
trap - EXIT
codesign --verify --deep --strict "$copy"
xcrun lipo "$copy/Contents/MacOS/ChristmasLights" -verify_arch arm64 x86_64
test "$(plutil -extract CFBundleShortVersionString raw "$copy/Contents/Info.plist")" = "$(plutil -extract CFBundleShortVersionString raw App/Info.plist)"
export CHRISTMAS_LIGHTS_HOME="$work/Isolated"
cli="$copy/Contents/MacOS/lights"
"$cli" doctor --prefix "$prefix" > "$work/report.json"
python3 - "$work/report.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
assert d["ok"] and d["isolatedSettings"] and d["settingsValid"]
assert d["app"]["installed"] and d["app"]["recognized"] and d["app"]["signatureIntact"]
assert not d["saver"]["installed"] and not d["shortcutMatches"]
print("PASS standalone app",d["app"]["version"],"build",d["app"]["build"],"in a fresh folder")
PY
"$cli" preview "$work/Train.png" --pack holly-line --at 3 > /dev/null
"$cli" pack validate Examples/quiet-rowan.json > /dev/null
"$cli" pack install Examples/quiet-rowan.json > /dev/null
"$cli" pack apply quiet-rowan --dry-run > "$work/planned.json"
"$cli" pack apply quiet-rowan > "$work/applied.json"
"$cli" film "$work/Rowan.png" --at 1 --duration 4 --fps 24 --width 800 --height 450 >/dev/null
"$cli" get ornaments > "$work/bird.json"
python3 - "$work" <<'PY'
import json,sys
from pathlib import Path
root=Path(sys.argv[1])
for doc in ("planned","applied"):
    assert json.loads((root/(doc+".json")).read_bytes())["changed"]==["ornaments"]
art=json.loads((root/"bird.json").read_bytes())["value"]
assert art==json.loads(Path("Examples/quiet-rowan.json").read_bytes())["settings"]["ornaments"]
header=(root/"Rowan.png").read_bytes()[:500]
start=header.index(b"acTL")+4
assert int.from_bytes(header[start:start+4],"big")==96
print("PASS CLI preview, bird pack validation, install, dry run, apply and 96 animated frames")
PY
# Exercise the app bundle through LaunchServices with no foreground windows.
open -n -g -W --env "CHRISTMAS_LIGHTS_HOME=$work/Native UI" \
    --env CHRISTMAS_LIGHTS_TEST_BEHIND=1 --stdout "$work/native.log" --stderr "$work/errors.log" \
    "$copy" --args --check-workshop
grep -q '^PASS native Workshop edit' "$work/native.log"
grep -q '^PASS illustrated card, dismissal' "$work/native.log"
grep -q '^PASS rendered paper plugins' "$work/native.log"
grep -q '^PASS AppKit power' "$work/native.log"
grep -q '^PASS east and westbound trains' "$work/native.log"
test -s "$work/Native UI/lights.png"
echo "PASS LaunchServices, native controls, album, overlays and hidden Workshop"
