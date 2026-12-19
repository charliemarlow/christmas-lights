#!/bin/bash
# Build without Xcode projects, signing identities or network access.
set -euo pipefail
cd "$(dirname "$0")/.."
arches=(arm64 x86_64)
opt=(-O -whole-module-optimization)
out="$PWD/build/release"
if [[ "$#" == 1 && "$1" == --fast ]]; then
  arches=("$(uname -m)")
  opt=(-Onone)
  out="$PWD/build/dev"
elif [[ "$#" != 0 ]]; then
  echo 'Usage: Scripts/build.sh [--fast]' >&2
  exit 2
fi
if [[ "$#" == 0 ]]; then
  python3 - <<'PY_CARD'
from pathlib import Path
import json, plistlib
album=Path("Album")
entries=json.loads((album/"Entries.json").read_bytes())
v=plistlib.loads(Path("App/Info.plist").read_bytes())["CFBundleShortVersionString"]
if not entries or entries[-1]["version"]!=v:
    raise SystemExit("Add the release to Album/Entries.json before a universal build.")
for item in entries:
    if not (album/(item["version"]+".png")).is_file():
        raise SystemExit("Missing album photo. Build --fast, run Scripts/photos.sh dev, then build again.")
    if "pack" in item and not Path("Packs",item["pack"]+".json").is_file():
        raise SystemExit("Missing album pack for "+item["version"])
PY_CARD
fi
mkdir -p "$out"
tmp="$(mktemp -d "$out/stage.XXXXXXXX")"
trap 'rm -rf "$tmp"' EXIT
app="$tmp/Christmas Lights.app/Contents"
saver="$tmp/Christmas Lights.saver/Contents"
mkdir -p "$app/MacOS" "$app/Resources/Source/"{App,Shared} "$saver/MacOS" "$saver/Resources/Source/"{Shared,Saver}
cp App/Info.plist "$app/"
cp App/AppIcon.icns "$app/Resources/"
cp App/*.swift "$app/Resources/Source/App/"
cp Shared/*.swift "$app/Resources/Source/Shared/"
cp -R Album Packs "$app/Resources/"
mkdir -p "$app/Resources/Examples"
cp Examples/kite.json "$app/Resources/Examples/"
ln -s ChristmasLights "$app/MacOS/lights"
cp Saver/Info.plist "$saver/"
cp Saver/thumbnail.png "$saver/Resources/"
cp Saver/*.swift "$saver/Resources/Source/Saver/"
cp Shared/*.swift "$saver/Resources/Source/Shared/"
appbins=()
saverbins=()
ccarch=()
for arch in "${arches[@]}"; do
  flags=("${opt[@]}" -swift-version 5 -target "$arch-apple-macosx12.0" -debug-prefix-map "$PWD=.")
  appbins+=("$tmp/lights-$arch")
  saverbins+=("$tmp/saver-$arch")
  ccarch+=(-arch "$arch")
  xcrun swiftc "${flags[@]}" -module-name ChristmasLights App/*.swift Shared/*.swift -o "$tmp/lights-$arch"
  xcrun swiftc "${flags[@]}" -D SAVER -module-name ChristmasLightsSaver -emit-library -Xlinker -bundle -framework ScreenSaver Saver/*.swift Shared/*.swift -o "$tmp/saver-$arch"
done
xcrun lipo -create "${appbins[@]}" -output "$app/MacOS/ChristmasLights"
xcrun lipo -create "${saverbins[@]}" -output "$saver/MacOS/ChristmasLightsSaver"
xcrun clang -O -fobjc-arc -mmacosx-version-min=14.2 "${ccarch[@]}" Diagnostics/Cadence.m -framework AppKit -framework ScreenSaver -framework QuartzCore -framework ScreenCaptureKit -framework CoreMedia -framework CoreVideo -o "$tmp/Measure Snow"
for name in "Christmas Lights.app" "Christmas Lights.saver" "Measure Snow"; do
  codesign --force --sign - --timestamp=none "$tmp/$name"
  codesign --verify --strict "$tmp/$name"
done
CHRISTMAS_LIGHTS_HOME="$tmp/fixture" "$app/MacOS/ChristmasLights" --self-test
for name in "Christmas Lights.app" "Christmas Lights.saver" "Measure Snow"; do
  if [[ -e "$out/$name" ]]; then mv "$out/$name" "$tmp/previous-$name"; fi
  mv "$tmp/$name" "$out/$name"
done
printf 'Built %s (%s)\n' "$out" "${arches[*]}"
