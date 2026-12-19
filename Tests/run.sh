#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/build/release"
mkdir -p "$PWD/build/evidence"
scratch="$(mktemp -d "$PWD/build/evidence/check.XXXXXXXX")"
prefix="$scratch/Fixture Home"
app="$prefix/Applications/Christmas Lights.app"
saver="$prefix/Library/Screen Savers/Christmas Lights.saver"
cli="$app/Contents/MacOS/lights"
program="$app/Contents/MacOS/ChristmasLights"
export CHRISTMAS_LIGHTS_HOME="$scratch/default"
echo "Fixture results in $scratch"
ui=()
cadence=no
for flag in "$@"; do
  case "$flag" in
    --visible-fixtures) ui+=(--visible-fixtures) ;;
    --cadence) cadence=yes ;;
    *) echo 'Use --visible-fixtures or --cadence' >&2; exit 2;;
  esac
done
./Scripts/install.sh --prefix "$prefix" --saver
for file in "$program" "$saver/Contents/MacOS/ChristmasLightsSaver"; do
  xcrun lipo "$file" -verify_arch arm64 x86_64
done
cmp <("$prefix/.local/bin/lights" --version) <("$cli" --version)
cmp <("$prefix/.local/bin/lights" pack list) <("$cli" pack list)
cmp <("$prefix/.local/bin/lights" album list) <("$cli" album list)
echo "PASS installed CLI shortcut resolves version, built-ins and album"
"$program" --self-test
"$program" --test-screen-saver-button
CHRISTMAS_LIGHTS_HOME="$scratch/ui" "$program" --check-workshop ${ui[@]+"${ui[@]}"}
python3 Tests/cli.py "$prefix/.local/bin/lights"
xcrun clang -O -fobjc-arc Diagnostics/SaverCheck.m -framework AppKit -framework ScreenSaver -framework QuartzCore -o "$scratch/SaverCheck"
CHRISTMAS_LIGHTS_HOME="$scratch/saver" "$scratch/SaverCheck" "$cli" "$saver"
"$cli" set snowWind -11 snowfall true snowDensity 2.5 > /dev/null
"$cli" export "$scratch/before.json" >/dev/null
./Scripts/install.sh --prefix "$prefix" --saver
backups=("$prefix/Library/Application Support/Christmas Lights/Install Backups"/*)
test -d "${backups[0]}/Christmas Lights.app"
./Scripts/install.sh --prefix "$prefix" --restore "${backups[0]}" --saver
"$cli" export "$scratch/after.json" >/dev/null
cmp "$scratch/before.json" "$scratch/after.json"
codesign --verify --strict "$app"
codesign --verify --strict "$saver"
echo "PASS isolated install, update and bundle rollback with unchanged settings"
if [[ "$cadence" == yes ]]; then
  "$out/Measure Snow" "$saver" 6 | tee "$scratch/cadence.txt"
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/cadence.txt" || echo "No delivered-frame result available."
fi
echo "Results in $scratch"
