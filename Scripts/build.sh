#!/bin/bash
# Build the recovered menu-bar app, saver bundle and visual frame probe with Xcode.
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/build"
app="$out/Christmas Lights.app/Contents"
saver="$out/Christmas Lights.saver/Contents"
mkdir -p "$app/MacOS" "$app/Resources" "$saver/MacOS" "$saver/Resources/Source" "$out/objects"
cp App/Info.plist "$app/"
cp App/AppIcon.icns App/Lights.swift "$app/Resources/"
cp Saver/Info.plist "$saver/"
cp Saver/thumbnail.png "$saver/Resources/"
cp Saver/*.swift "$saver/Resources/Source/"
for arch in arm64 x86_64; do
  flags=(-O -swift-version 5 -target "$arch-apple-macosx12.0" -whole-module-optimization)
  xcrun swiftc "${flags[@]}" -module-name ChristmasLights App/Lights.swift -o "$out/objects/lights-$arch"
  xcrun swiftc "${flags[@]}" -module-name ChristmasLightsSaver -emit-library -Xlinker -bundle -framework ScreenSaver Saver/*.swift -o "$out/objects/saver-$arch"
done
xcrun lipo -create "$out"/objects/lights-{arm64,x86_64} -output "$app/MacOS/ChristmasLights"
xcrun lipo -create "$out"/objects/saver-{arm64,x86_64} -output "$saver/MacOS/ChristmasLightsSaver"
xcrun clang -O -fobjc-arc -mmacosx-version-min=14.2 -arch arm64 -arch x86_64 Diagnostics/Cadence.m -framework AppKit -framework ScreenSaver -framework QuartzCore -framework ScreenCaptureKit -framework CoreMedia -framework CoreVideo -o "$out/Measure Snow"
for item in "$app/.." "$saver/.." "$out/Measure Snow"; do
  codesign --force --sign - --timestamp=none "$item"
  codesign --verify --strict "$item"
done
"$app/MacOS/ChristmasLights" --self-test
file "$app/MacOS/ChristmasLights" "$saver/MacOS/ChristmasLightsSaver"
