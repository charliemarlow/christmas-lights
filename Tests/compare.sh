#!/bin/bash
# Compare two *real* bundles under the same previous-version settings. Use
# only app/saver builds you trust. This loads the named saver in our process.
set -euo pipefail
cd "$(dirname "$0")/.."
old="${1:?Pass the absolute path to an older, extracted Christmas Lights release directory.}"
out="$PWD/build/release"
app='Christmas Lights.app'
saver='Christmas Lights.saver'
[[ "$old" == /* && -x "$old/$app/Contents/MacOS/lights" ]] || { echo "Use a release from 2.0 or later." >&2; exit 2; }
for source in "$old" "$out"; do
  for item in "$app" "$saver"; do
    codesign --verify --strict "$source/$item"
  done
done
mkdir -p build/evidence
dir="$(mktemp -d "$PWD/build/evidence/pair.XXXXXXXX")"
echo "Isolated results in $dir"
export CHRISTMAS_LIGHTS_TEST_BEHIND=1
export CHRISTMAS_LIGHTS_HOME="$dir/common"
"$old/$app/Contents/MacOS/lights" set snowfall true snowDensity 2.5 snowWind -11 > /dev/null
cp "$CHRISTMAS_LIGHTS_HOME/settings.json" "$dir/original.json"
for key in previous candidate; do
  source="$old"
  if [[ "$key" == candidate ]]; then source="$out"; fi
  echo "$key"
  "$source/$app/Contents/MacOS/lights" --version
  "$out/Measure Snow" "$source/$saver" 6 | tee "$dir/$key.log"
  cmp "$dir/original.json" "$CHRISTMAS_LIGHTS_HOME/settings.json"
done
export CHRISTMAS_LIGHTS_HOME="$dir/flight"
"$out/$app/Contents/MacOS/lights" pack apply north-pole >/dev/null
"$out/Measure Snow" "$out/$saver" 8 | tee "$dir/north-pole.log"
python3 - "$dir" <<'PY'
from pathlib import Path
import re, sys
def fps(name):
    log=(Path(sys.argv[1])/(name+".log")).read_text()
    found=re.search(r"Distinct captured snow-field frames: ([0-9.]+) fps",log)
    if found is None:
        raise SystemExit("No visual result for "+name+". Callback counts cannot substitute for delivered frames.")
    return float(found[1])
before,after,scene=map(fps,["previous","candidate","north-pole"])
print(f"Measured {before} → {after} fps on common settings and {scene} fps at North Pole.")
if after < before * 0.90:
    print("Investigate the lower result on the same display before release.")
if min(before,after,scene)<45:
    print("Low visual frame counts. Repeat in an awake graphical session. Keep system settings unchanged.")
PY
