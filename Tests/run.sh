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
    --behind) export CHRISTMAS_LIGHTS_TEST_BEHIND=1 ;;
    --cadence) cadence=yes ;;
    *) echo 'Use --visible-fixtures, --cadence or --behind' >&2; exit 2;;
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
"$prefix/.local/bin/lights" doctor --prefix "$prefix" > "$scratch/doctor.json"
python3 - "$scratch/doctor.json" <<'PY'
import json, sys
report=json.load(open(sys.argv[1]))
assert report["ok"] and report["settingsValid"] and report["shortcutMatches"]
assert report["invalidPackCount"] == 0 and report["isolatedSettings"]
for key in ("app","saver"):
    item=report[key]
    assert item["version"]==report["version"] and item["signatureIntact"] and item["recognized"]
assert "file" not in report and "settings" not in report and "settings.json" not in str(report)
print("PASS private installation report checks both bundles")
PY
"$program" --self-test
"$program" --test-screen-saver-button
CHRISTMAS_LIGHTS_HOME="$scratch/ui" "$program" --check-workshop ${ui[@]+"${ui[@]}"}
python3 Tests/cli.py "$prefix/.local/bin/lights"
python3 Tests/mix.py "$prefix/.local/bin/lights"
python3 Tests/mcp.py "$prefix/.local/bin/lights"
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
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/cadence.txt"
  export CHRISTMAS_LIGHTS_HOME="$scratch/landscape"
  "$cli" pack apply fir-run >/dev/null
  "$out/Measure Snow" "$saver" 8 | tee "$scratch/fir-run.txt"
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/fir-run.txt"
  export CHRISTMAS_LIGHTS_HOME="$scratch/hearth"
  "$cli" pack apply hickory-house >/dev/null
  "$out/Measure Snow" "$saver" 6 | tee "$scratch/hearth.txt"
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/hearth.txt"
  export CHRISTMAS_LIGHTS_HOME="$scratch/flight"
  "$cli" pack apply north-pole >/dev/null
  "$out/Measure Snow" "$saver" 8 | tee "$scratch/flight.txt"
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/flight.txt"
  export CHRISTMAS_LIGHTS_HOME="$scratch/ornaments"
  "$cli" pack apply first-wish >/dev/null
  "$out/Measure Snow" "$saver" 6 | tee "$scratch/ornaments.txt"
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/ornaments.txt"
  export CHRISTMAS_LIGHTS_HOME="$scratch/gale"
  "$cli" pack apply winter-gale >/dev/null
  "$out/Measure Snow" "$saver" 8 | tee "$scratch/gale.txt"
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/gale.txt"
  export CHRISTMAS_LIGHTS_HOME="$scratch/medley"
  "$cli" pack apply sugarplum-crossing >/dev/null
  "$out/Measure Snow" "$saver" 8 | tee "$scratch/medley.txt"
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/medley.txt"
  export CHRISTMAS_LIGHTS_HOME="$scratch/borealis"
  "$cli" pack apply borealis >/dev/null
  "$out/Measure Snow" "$saver" 8 | tee "$scratch/borealis.txt"
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/borealis.txt"
  export CHRISTMAS_LIGHTS_HOME="$scratch/train"
  "$cli" pack apply holly-line >/dev/null
  "$out/Measure Snow" "$saver" 8 | tee "$scratch/train.txt"
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/train.txt"
fi
echo "Results in $scratch"
