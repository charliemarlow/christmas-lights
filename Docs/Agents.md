# Local agent guide

For older versions, [compare before a rollback](Keepsakes.md). `lights compatibility proof 2.1 pair.png --pack north-pole` makes the same two pictures as the Keepsake Box. The read-only `lights_compatibility` MCP tool returns a PNG and omitted appearance controls.

Start with the installed program. The CLI uses local files and needs neither a checkout nor an account. It cannot change login, sleep, lock or screen saver selection. If the user asks for an appearance change, keep those settings untouched.

## Install on a Mac

[Copy the install prompt](../README.md#install-with-an-agent) for an agent that has local file and app access. A chat-only assistant can guide the person through [Finder installation](Install.md).

Use the [versioned DMG](https://github.com/jessmartin/christmas-lights/releases/download/v3.2/Christmas-Lights.dmg) and verify its SHA-256 against the [published value](Install.md#other-downloads). Check both `/Applications` and `~/Applications` for an existing app. Ask before replacing a copy. Preserve unsaved Workshop work, quarantine and any existing settings. For a fresh install, mount the verified image read-only, verify the bundle with `codesign --verify --deep --strict`, check `CFBundleIdentifier` is `local.jess.christmas-lights` and `CFBundleVersion` is `32`, then copy only `Christmas Lights.app` into `~/Applications`. Eject your image. Use LaunchServices to open the installed copy. If macOS blocks opening, let the person decide. Do not run the bundled executable to get around that decision.

After a successful open, check `lights --version`. For a home-folder install, `lights doctor` should find the recognized app with one running menu process. For the shared Applications folder, check the running path and app version directly. Version 3.2’s doctor looks under the home folder by default. A DMG install omits the CLI shortcut and separate saver.

## Discover the installed CLI

For an MCP client, see [the local setup guide](MCP.md). Get a machine-specific JSON snippet from `lights mcp config` and use read-only mode first. For CLI support questions, `lights doctor` reports local bundle and settings health without dumping the settings.

For the optional companion, verify the full ZIP checksum and read the included installer before running it. The source tree has `Scripts/install.sh`. The macOS archive has `install.sh` next to the two bundles. Use `--saver` to include the passive companion. The installer doesn’t launch anything. There is no need for root privileges.

```bash
app="$HOME/Applications/Christmas Lights.app"
[ -d "$app" ] || app="/Applications/Christmas Lights.app"
lights="$app/Contents/MacOS/lights"
"$lights" help --json
"$lights" inspect
"$lights" schema
"$lights" pack list
"$lights" get snowWind
```

## Time a photograph

`lights railway sample --pack holly-line` reports arrival, departure, the next train and each vehicle’s pose. Use the same pack, time, width and height with `lights preview`. [Try the trip](Railway.md) from a fresh profile. Both commands leave the profile untouched.

## Combine installed packs

Use `lights mix layers` for available parts and `lights plugin schema mix/1` for the [recipe format](Mixer.md). A recipe stores selected local pack IDs, source revisions and optional overrides. Read `lights mix inspect RECIPE` to see each key’s origin, stale sources and any notices. Use its `planRevision` for `mix build` or a reviewed `mix refresh`. Recheck the live profile revision before applying an installed pack. A shell-free client can send the same `layers` map to the preview and filmstrip [MCP tools](MCP.md).

## Edit without surprises

1. Read `inspect` immediately before an edit. Keep the opaque revision locally. Don’t send the user’s settings or machine paths to a service.
2. Build the smallest patch. Use pairs of keys and values or `key=value`. Strings are plain arguments. Arrays are JSON. Numbers and booleans are strict.
3. Check `--dry-run`. For a picture, render a new PNG locally. Preview and validation leave live settings unchanged.
4. Apply with `--if-match` using the revision you read. Check the returned change list, then read back the relevant keys. Exit code 3 means a competing edit. Read again and reconsider the patch. Exit 2 means validation, usage or I/O failed. The JSON error on stderr includes a stable code, message and field when available.
5. To undo, read the current revision and use `rollback`. The newest 20 prior snapshots are kept in the local profile. An undo creates its own snapshot.

```bash
rev=$("$lights" inspect | /usr/bin/plutil -extract revision raw -o - -)
"$lights" set snowWind -21 bulbSpacing 32 --dry-run
"$lights" preview "$TMPDIR/winter-01.png" --at 4 snowWind -21 bulbSpacing 32
"$lights" set snowWind -21 bulbSpacing 32 --if-match "$rev"
"$lights" get snowWind
"$lights" history
```

Run `lights help preset` for named snapshots. `import FILE`, `reset`, `preset apply ID` and `rollback [ID]` replace the whole profile and require the current revision. Missing fields in an imported document take their defaults. Use `export` with a new filename for a portable, resolved settings document. Exports refuse to overwrite existing files.

## Live updates and isolation

`~/Library/Application Support/Christmas Lights/settings.json` contains `{"format":1,"settings":{…}}`. Edit the file atomically. The app polls about every 0.7 seconds and the running saver about every 1.5 seconds when its host permits access. Until a settings file exists, the app reads the prior menu app’s preferences. It leaves those preferences in place. A malformed edit leaves the running scene unchanged and blocks new writes until fixed.

The store takes a short advisory lock among its writers, compares the revision just before replacement, writes atomically and retains history. External editors do not honor the lock. Keep edits small and use revisions. A competing external write in the final filesystem swap window remains possible.

For tests, point `CHRISTMAS_LIGHTS_HOME` to an unused absolute folder in the test process environment. This disables legacy preferences and isolates packs, presets, history and card receipts. Never point a test at the live profile.

## Glass

Use `lights glass list` and `lights plugin schema glass/1` to discover [bounded bulb design](Glass.md). Keep each edit in a new file. Inspect a magnified proof and a normal preview before installing a pack.

## Film

Use `lights help film` for [moving postcards](Film.md). A film is a silent animated PNG. A filmstrip shows three moments in one simulation, even in a client that can display only still images. Specify a new local PNG path. Avoid sending the result elsewhere without permission.

## Album

Use `lights help album` to list [local picture exports](Album.md). A card, index page or historical spread goes to a new PNG. Browsing leaves the profile alone.

## Local packs

Run `lights plugin list` before using animated cutouts. Inspect the [paper schema and examples](Paper.md), generate a starter with `lights plugin new paper/1 my-kite NEW.json`, and verify representative poses with `lights plugin sample NEW.json --at 6`. Use the [revision-guarded pack workflow](Packs.md) when replacing a local pack. A pack revision and a settings revision have different scopes.

Follow [the format guide](Packs.md). Arbitrary commands, network hooks and membership in a marketplace are outside this pack format. An agent with permission to run local commands can already use the CLI. A remote-only assistant needs a separately configured, authorized bridge.
