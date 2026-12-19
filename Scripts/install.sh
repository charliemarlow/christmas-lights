#!/bin/bash
# User-only installation. No elevation, system preference writes or automatic launch.
set -euo pipefail
umask 077
here="$(cd "$(dirname "$0")" && pwd -P)"
if [[ -d "$here/Christmas Lights.app" ]]; then src="$here"; else src="$here/../build/release"; fi
prefix="$HOME"
with_saver=no
restore=
while (( $# )); do
  case "$1" in
    --prefix) prefix="${2:?Supply an absolute test root}"; shift 2 ;;
    --saver) with_saver=yes; shift ;;
    --restore) restore="${2:?Supply the backup directory}"; shift 2 ;;
    --help|-h)
      printf '%s\n' 'Usage: install.sh [--saver] [--prefix /test/root] [--restore /backup/folder]' \
        'Installs into ~/Applications and links ~/.local/bin/lights if available.' \
        'Before restoring older bundles, review lights compatibility inspect VERSION in the newer app.' \
        'Restore leaves the profile alone. See Docs/Keepsakes.md for the recovery procedure.' \
        'Quit Christmas Lights before updating. The saver is optional and is never selected or started.'
      exit 0 ;;
    *) echo "Unknown flag: $1" >&2; exit 2 ;;
  esac
done
[[ "$prefix" = /* && "$prefix" != / ]] || { echo 'Choose an absolute user directory.' >&2; exit 2; }
if [[ -n "$restore" ]]; then src="$restore"; fi
appName='Christmas Lights.app'
saverName='Christmas Lights.saver'
app="$prefix/Applications/$appName"
saver="$prefix/Library/Screen Savers/$saverName"
bin="$prefix/.local/bin"
backupRoot="$prefix/Library/Application Support/Christmas Lights/Install Backups"
verify() {
  [[ -d "$1" && ! -L "$1" && -f "$1/Contents/Info.plist" ]] || { echo "Missing or invalid bundle: $1" >&2; return 1; }
  [[ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$1/Contents/Info.plist")" == "$2" ]] || { echo "Unexpected bundle ID: $1" >&2; return 1; }
  /usr/bin/codesign --verify --strict "$1"
}
appID=local.jess.christmas-lights
saverID=local.jess.christmas-lights.saver
verify "$src/$appName" "$appID"
if [[ "$with_saver" == yes ]]; then verify "$src/$saverName" "$saverID"; fi
[[ ! -e "$app" && ! -L "$app" ]] || verify "$app" "$appID"
if [[ "$with_saver" == yes && ( -e "$saver" || -L "$saver" ) ]]; then verify "$saver" "$saverID"; fi
guard_version() {
  [[ -d "$2" && -z "$restore" ]] || return 0
  local incoming installed
  incoming="$(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$1/Contents/Info.plist")"
  installed="$(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$2/Contents/Info.plist")"
  if [[ "$incoming" =~ ^[0-9]+$ && "$installed" =~ ^[0-9]+$ && "$incoming" -lt "$installed" ]]; then
    echo "A newer build is installed. Use --restore with a verified backup to roll back." >&2
    return 1
  fi
}
guard_version "$src/$appName" "$app"
if [[ "$with_saver" == yes ]]; then guard_version "$src/$saverName" "$saver"; fi
mkdir -p "$prefix/Applications" "$backupRoot" "$bin"
if [[ "$with_saver" == yes ]]; then mkdir -p "$prefix/Library/Screen Savers"; fi
backup="$(mktemp -d "$backupRoot/$(date +%Y%m%d-%H%M%S).XXXXXX")"
movedApp=no
movedSaver=no
installedApp=no
installedSaver=no
finish() {
  local code=$?
  trap - EXIT
  if [[ $code != 0 ]]; then
    set +e
    if [[ "$installedSaver" == yes ]]; then mv "$saver" "$backup/incomplete.saver"; fi
    if [[ "$movedSaver" == yes ]]; then mv "$backup/$saverName" "$saver"; fi
    if [[ "$installedApp" == yes ]]; then mv "$app" "$backup/incomplete.app"; fi
    if [[ "$movedApp" == yes ]]; then mv "$backup/$appName" "$app"; fi
    echo "Installation failed. Inspect $backup for recovery files." >&2
  fi
  exit "$code"
}
trap finish EXIT
/usr/bin/ditto "$src/$appName" "$backup/incoming.app"
verify "$backup/incoming.app" "$appID"
if [[ "$with_saver" == yes ]]; then
  /usr/bin/ditto "$src/$saverName" "$backup/incoming.saver"
  verify "$backup/incoming.saver" "$saverID"
fi
if [[ -e "$app" ]]; then mv "$app" "$backup/$appName"; movedApp=yes; fi
mv "$backup/incoming.app" "$app"; installedApp=yes
verify "$app" "$appID"
if [[ "$with_saver" == yes ]]; then
  if [[ -e "$saver" ]]; then mv "$saver" "$backup/$saverName"; movedSaver=yes; fi
  mv "$backup/incoming.saver" "$saver"; installedSaver=yes
  verify "$saver" "$saverID"
fi
if [[ -x "$app/Contents/MacOS/lights" && ! -e "$bin/lights" && ! -L "$bin/lights" ]]; then
  ln -s "$app/Contents/MacOS/lights" "$bin/lights"
fi
# A release predating the CLI has nothing at the shortcut target. Retain
# only the exact link this installer creates, in the rollback folder.
if [[ ! -x "$app/Contents/MacOS/lights" && -L "$bin/lights" && "$(readlink "$bin/lights")" == "$app/Contents/MacOS/lights" ]]; then
  mv "$bin/lights" "$backup/previous-lights-link"
fi
if [[ "$movedApp" == no && "$movedSaver" == no ]]; then
  rmdir "$backup" || true
else
  printf 'Saved previous bundles in %s\n' "$backup"
fi
echo "Installed $app"
if [[ "$with_saver" == yes ]]; then echo "Installed $saver"; fi
if [[ -x "$app/Contents/MacOS/lights" ]]; then echo "CLI: $app/Contents/MacOS/lights"; fi
echo 'Launch manually when ready. No screen saver or login settings changed.'
