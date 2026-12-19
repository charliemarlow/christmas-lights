#!/bin/bash
# Build first. Snapshot only reviewed git files and explicit deliverables.
set -euo pipefail
cd "$(dirname "$0")/.."
git diff --quiet HEAD -- && [[ -z "$(git ls-files --others --exclude-standard -- App Shared Saver Album Packs Scripts Diagnostics Agents Cards Docs Examples Tests)" ]] || { echo 'Commit the tested source before packaging.' >&2; exit 1; }
out="$PWD/build/release"
app="$out/Christmas Lights.app"
saver="$out/Christmas Lights.saver"
cli="$app/Contents/MacOS/lights"
version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")"
test "$version" = "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' App/Info.plist)"
test "$version" = "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$saver/Contents/Info.plist")"
for target in "$app" "$saver" "$out/Measure Snow"; do codesign --verify --strict "$target"; done
for f in App/*.swift Shared/*.swift; do cmp "$f" "$app/Contents/Resources/Source/$f"; done
for f in Saver/*.swift Shared/*.swift; do cmp "$f" "$saver/Contents/Resources/Source/$f"; done
dist="$PWD/dist/$version"
mkdir -p "$dist"
tmp="$(mktemp -d "$PWD/build/package.XXXXXXXX")"
trap 'rm -rf "$tmp"' EXIT
name="Christmas-Lights-$version"
folder="$tmp/$name"
mkdir -p "$folder/Diagnostics"
cp -R "$app" "$saver" "$folder/"
cp "$out/Measure Snow" Diagnostics/README.txt "$folder/Diagnostics"
git archive --format=tar HEAD Scripts/install.sh README.md CHANGELOG.md PROGRESS.md Examples Docs Cards Packs Agents Tests/receipt.py | /usr/bin/tar -xf - -C "$folder"
mv "$folder/Scripts/install.sh" "$folder/install.sh"
rmdir "$folder/Scripts"
git rev-parse HEAD > "$folder/COMMIT"
export CHRISTMAS_LIGHTS_HOME="$tmp/fixture"
"$cli" album card "$version" "$tmp/$name-Card.png"
"$cli" schema > "$folder/Docs/settings.schema.json"
"$cli" schema pack > "$folder/Docs/pack.schema.json"
"$cli" plugin schema paper/1 > "$folder/Docs/paper-v1.schema.json"
"$cli" plugin schema glass/1 > "$folder/Docs/glass-v1.schema.json"
"$cli" plugin schema mix/1 > "$folder/Docs/mix-v1.schema.json"
cmp "$folder/Cards/$version.png" "$tmp/$name-Card.png"
for data in Album Packs; do
  mkdir -p "$tmp/tracked"
  git archive --format=tar HEAD "$data" | /usr/bin/tar -xf - -C "$tmp/tracked"
  diff -rq "$tmp/tracked/$data" "$app/Contents/Resources/$data"
done
for example in "$folder"/Examples/*.json; do
  cmp "$example" "$app/Contents/Resources/Examples/$(basename "$example")"
done
(cd "$tmp" && /usr/bin/zip -Xqry "$name-macOS.zip" "$name")
git archive --format=zip --prefix="$name-source/" --output="$tmp/$name-source.zip" HEAD
mkdir "$tmp/verify"
/usr/bin/unzip -q "$tmp/$name-macOS.zip" -d "$tmp/verify"
record="$tmp/verify/$name/Docs/Checks/$version.json"
if [[ -f "$record" ]]; then
  python3 Tests/receipt.py "$record" --verify "$tmp/verify/$name"
fi
"$tmp/verify/$name/install.sh" --prefix "$tmp/try" --saver
cmp <("$tmp/try/.local/bin/lights" album list) <("$cli" album list)
"$tmp/try/.local/bin/lights" preview "$tmp/try/installed.png" --pack peppermint-sky --scale 1 >/dev/null
"$tmp/try/.local/bin/lights" mix build "$tmp/verify/$name/Examples/sugarplum.mix.json" "$tmp/compiled.json" >/dev/null
cmp "$tmp/compiled.json" "$tmp/verify/$name/Packs/sugarplum-crossing.json"
python3 Tests/privacy.py "$tmp/$name-source.zip" "$tmp/$name-macOS.zip"
for f in "$tmp/$name-"*; do cp "$f" "$dist/"; done
(cd "$dist" && shasum -a 256 "$name-"* > SHA256SUMS && shasum -a 256 -c SHA256SUMS)
printf 'Verified archives in %s\n' "$dist"
