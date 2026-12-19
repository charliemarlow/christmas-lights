#!/bin/bash
# Render only missing photographs. Historical cards keep their original frames.
# For an exact historical renderer, build the corresponding release tag.
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-release}"
cli="build/$mode/Christmas Lights.app/Contents/MacOS/lights"
work="$(mktemp -d "$PWD/build/album.XXXXXX")"
trap 'rm -rf "$work"' EXIT
export CHRISTMAS_LIGHTS_HOME="$work/settings"
if [[ ! -f Album/1.6.png ]]; then cp Saver/thumbnail.png Album/1.6.png; fi
shot() {
  local version="$1" pack="$2" seconds="$3"
  shift 3
  if [[ -e "Album/$version.png" ]]; then return 0; fi
  "$cli" preview "$work/$version.png" --pack "$pack" --width 604 --height 266 --at "$seconds" --scale 2 "$@"
  cp -n "$work/$version.png" "Album/$version.png"
}
shot 2.0 peppermint-sky 27
shot 2.1 fir-run 5
shot 2.2 hickory-house 6
shot 2.3 midnight-mail 7.5
shot 2.4 first-wish 4
if [[ ! -e Album/2.5.png ]]; then
  "$cli" album spread 2.4 "$work/2.5.png"
  cp -n "$work/2.5.png" Album/2.5.png
fi
if [[ ! -e Album/2.6.png ]]; then
  "$cli" filmstrip "$work/2.6.png" --pack midnight-mail --at 4 --duration 6
  cp -n "$work/2.6.png" Album/2.6.png
fi
if [[ ! -e Album/2.7.png ]]; then
  "$cli" glass proof "$work/2.7.png" --pack carillon
  cp -n "$work/2.7.png" Album/2.7.png
fi
shot 2.8 winter-gale 9.65
if [[ ! -e Album/2.9.png ]]; then
  "$cli" compatibility proof 2.1 "$work/2.9.png" --pack north-pole
  cp -n "$work/2.9.png" Album/2.9.png
fi
shot 3.0 sugarplum-crossing 7.35
shot 3.1 borealis 5.12
shot 3.2 holly-line 6.6
