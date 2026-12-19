#!/bin/bash
# Run the real compositor probe for one or more scenes. Keep all panels
# nonactivating, click-through and below normal windows. No lock-screen host.
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/build/release"
saver="$out/Christmas Lights.saver"
cli="$out/Christmas Lights.app/Contents/MacOS/lights"
mkdir -p build/evidence
dir="$(mktemp -d "$PWD/build/evidence/tour.XXXXXXXX")"
echo "Preview logs in $dir"
export CHRISTMAS_LIGHTS_TEST_BEHIND=1
export CHRISTMAS_LIGHTS_HOME="$dir/version"
for item in "$out/Christmas Lights.app" "$saver" "$out/Measure Snow"; do
  codesign --verify --strict "$item"
done
"$cli" --version
xcrun swiftc Tests/Session.swift -o "$dir/Session"
if [[ $# == 0 ]]; then
  set -- test-snow fir-run hickory-house north-pole first-wish winter-gale sugarplum-crossing borealis holly-line
fi
n=0
for scene in "$@"; do
  [[ "$scene" =~ ^[a-z0-9][a-z0-9-]{0,39}$ ]] || { echo "Expected a scene ID"; exit 2; }
  n=$((n+1))
  export CHRISTMAS_LIGHTS_HOME="$dir/fixture-$n"
  if [[ "$scene" == test-snow ]]; then
    "$cli" set snowWind -11 snowfall true snowDensity 2.5 > /dev/null
  else
    "$cli" pack apply "$scene" > /dev/null
  fi
  before="$("$dir/Session")"
  "$out/Measure Snow" "$saver" 8 > "$dir/$n-$scene.txt"
  after="$("$dir/Session")"
  printf '%s %s to %s ' "$scene" "$before" "$after"
  grep '^Distinct captured snow-field frames:' "$dir/$n-$scene.txt"
done
