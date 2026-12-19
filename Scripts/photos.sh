#!/bin/bash
# Reproduce a release photograph entirely from the real renderer, with isolated defaults.
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-release}"
cli="build/$mode/Christmas Lights.app/Contents/MacOS/lights"
work="$(mktemp -d "$PWD/build/album.XXXXXX")"
trap 'rm -rf "$work"' EXIT
export CHRISTMAS_LIGHTS_HOME="$work/settings"
cp Saver/thumbnail.png "$work/1.6.png"
"$cli" preview "$work/2.0.png" --pack peppermint-sky --width 604 --height 266 --at 27 --scale 2
"$cli" preview "$work/2.1.png" --pack fir-run --width 604 --height 266 --at 5 --scale 2
for file in "$work"/*.png; do
  dest="Album/$(basename "$file")"
  if [[ ! -e "$dest" ]]; then cp "$file" "$dest"; fi
done
