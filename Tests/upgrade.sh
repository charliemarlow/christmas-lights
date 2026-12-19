#!/bin/bash
# Supply a previous build directory or an unpacked release containing both bundles.
# The original baseline can be built from git tag recovered-1.6.
set -euo pipefail
cd "$(dirname "$0")/.."
old="${1:-$PWD/build}"
new="$PWD/build/release"
app='Christmas Lights.app'
saver='Christmas Lights.saver'
mkdir -p build/evidence
scratch="$(mktemp -d "$PWD/build/evidence/upgrade.XXXXXXXX")"
home="$scratch/Test Home"
export CHRISTMAS_LIGHTS_HOME="$home/Library/Application Support/Christmas Lights"
echo "Update fixture in $scratch"
for target in "$app" "$saver"; do
  for from in "$old" "$new"; do codesign --verify --strict "$from/$target"; done
done
mkdir -p "$home/Applications" "$home/Library/Screen Savers" "$home/.local/bin"
ditto "$old/$app" "$home/Applications/$app"
ditto "$old/$saver" "$home/Library/Screen Savers/$saver"
writer="$new/$app/Contents/MacOS/lights"
if [[ -x "$home/Applications/$app/Contents/MacOS/lights" ]]; then
  writer="$home/Applications/$app/Contents/MacOS/lights"
  ln -s "$home/Applications/$app/Contents/MacOS/lights" "$home/.local/bin/lights"
fi
prior="$("$writer" inspect | python3 -c 'import sys,json; print(json.load(sys.stdin)["revision"])')"
"$writer" set --if-match "$prior" bulbSize 1.61 snowWind 11.5 >/dev/null
prefs="$CHRISTMAS_LIGHTS_HOME/settings.json"
cp "$prefs" "$scratch/expected.json"
./Scripts/install.sh --prefix "$home" --saver
cmp "$prefs" "$scratch/expected.json"
diff -rq "$new/$app" "$home/Applications/$app"
diff -rq "$new/$saver" "$home/Library/Screen Savers/$saver"
"$home/.local/bin/lights" get bulbSize | python3 -c 'import sys,json; assert json.load(sys.stdin)["value"]==1.61'
backups=("$CHRISTMAS_LIGHTS_HOME/Install Backups"/*)
diff -rq "$old/$app" "${backups[0]}/$app"
diff -rq "$old/$saver" "${backups[0]}/$saver"
./Scripts/install.sh --prefix "$home" --restore "${backups[0]}" --saver
diff -rq "$old/$app" "$home/Applications/$app"
diff -rq "$old/$saver" "$home/Library/Screen Savers/$saver"
cmp "$prefs" "$scratch/expected.json"
if [[ ! -x "$old/$app/Contents/MacOS/lights" ]]; then
  test ! -L "$home/.local/bin/lights"
else
  # Restore the prior reader as well as its bundle and settings.
  "$home/.local/bin/lights" get snowWind | python3 -c 'import sys,json; assert json.load(sys.stdin)["value"]==11.5'
  cmp <("$old/$app/Contents/MacOS/lights" --version) <("$home/.local/bin/lights" --version)
  echo "PASS old CLI wrote the profile and can use it again after restore"
fi
./Scripts/install.sh --prefix "$home" --saver
cmp "$prefs" "$scratch/expected.json"
"$home/.local/bin/lights" --version
# Start with a newer, hand-formatted profile. Exercise the older app via
# the restored shortcut, then return to this build and recover the exact file.
if [[ -x "$old/$app/Contents/MacOS/lights" ]]; then
  cli="$home/.local/bin/lights"
  release="$("$old/$app/Contents/MacOS/lights" --version | python3 -c 'import sys,json; print(json.load(sys.stdin)["version"])')"
  "$cli" pack apply winter-gale >/dev/null
  "$cli" set snowWind 38 snowTool Plow >/dev/null
  printf '\n \n' >> "$prefs"
  cp "$prefs" "$scratch/latest.json"
  revision() {
    "$cli" inspect | python3 -c 'import sys,json; print(json.load(sys.stdin)["revision"])'
  }
  action="$("$cli" compatibility prepare "$release" --if-match "$(revision)" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("backup","none"))')"
  cp "$prefs" "$scratch/compatible.json"
  ./Scripts/install.sh --prefix "$home" --restore "${backups[0]}" --saver
  cmp "$prefs" "$scratch/compatible.json"
  diff -rq "$old/$app" "$home/Applications/$app"
  diff -rq "$old/$saver" "$home/Library/Screen Savers/$saver"
  "$cli" get snowWind | python3 -c 'import sys,json; assert json.load(sys.stdin)["value"]==38'
  "$cli" preview "$scratch/older.png" --width 536 --height 264 --at 5.4 --scale 1 >/dev/null
  ./Scripts/install.sh --prefix "$home" --saver
  if [[ "$action" != none ]]; then
    "$cli" compatibility restore "$action" --if-match "$(revision)" >/dev/null
  fi
  cmp "$prefs" "$scratch/latest.json"
  echo "PASS $release real app + saver rollback, earlier preview, reinstall and newer profile byte recovery"
fi
# The shortcut is optional. A real, unrelated file must stay untouched.
other="$scratch/Occupied"
mkdir -p "$other/.local/bin"
printf 'reserved by another app\n' > "$other/.local/bin/lights"
./Scripts/install.sh --prefix "$other"
test "$(cat "$other/.local/bin/lights")" = 'reserved by another app'
test ! -d "$other/Library/Screen Savers"
echo "PASS upgrade, exact rollback, reinstall, app-only install and occupied shortcut"
