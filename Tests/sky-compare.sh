#!/bin/bash
# Compare identical previews, toggling only the aurora. Pass an optional
# previously built, trusted saver to measure the same pack on that build.
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/build/release"
cli="$out/Christmas Lights.app/Contents/MacOS/lights"
saver="$out/Christmas Lights.saver"
other="${1:-}"
tests=(on1 off1 off2 on2)
if [[ -n "$other" ]]; then
  [[ "$other" == /* && -d "$other" ]] || { echo 'Pass the absolute path to a trusted comparison saver.' >&2; exit 2; }
  codesign --verify --strict "$other"
  tests+=(old1 new1 new2 old2)
fi
codesign --verify --strict "$saver"
mkdir -p "$PWD/build/evidence"
scratch="$(mktemp -d "$PWD/build/evidence/sky.XXXXXXXX")"
echo "Comparison $scratch"
export CHRISTMAS_LIGHTS_TEST_BEHIND=1
for phase in "${tests[@]}"; do
  export CHRISTMAS_LIGHTS_HOME="$scratch/$phase"
  "$cli" pack apply borealis >/dev/null
  if [[ "$phase" = off* ]]; then "$cli" set aurora false >/dev/null; fi
  source="$saver"
  if [[ "$phase" = old* ]]; then source="$other"; fi
  echo "$phase"
  "$out/Measure Snow" "$source" 8 | tee "$scratch/$phase.txt" | grep -E 'Display-link callbacks|Distinct captured'
  grep -q 'Distinct captured snow-field frames: .* fps' "$scratch/$phase.txt"
done
python3 - "$scratch" <<'PY'
import re,statistics,sys
from pathlib import Path
folder=Path(sys.argv[1])
for mode in ("off","on","old","new"):
    rows=sorted(folder.glob(mode+"*.txt"))
    if rows:
        rates=[float(re.search(r'Distinct captured snow-field frames: ([0-9.]+) fps',p.read_text())[1]) for p in rows]
        print("Preview",mode,"measured",rates,"mean",round(statistics.mean(rates),2),"fps")
PY
