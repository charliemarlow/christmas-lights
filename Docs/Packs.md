# Write your first pack

To put several looks together without writing JSON, use the [Scene mixer](Mixer.md). A recipe can also compile to the same format 1 pack described here.

Use [Glass studio](Glass.md) or `lights glass` to draw and inspect a bulb. The glass/1 descriptor uses the format 1 `bulbPath` setting.

A pack is a single local UTF-8 JSON document. Copy [Ice Ribbon](../Examples/ice-ribbon.json), give it a new ID, and change one thing. There’s no build step.

```json
{
  "format": 1,
  "id": "cranberry-drops",
  "name": "Cranberry Drops",
  "note": "A little ruby glass for a cold night.",
  "settings": {
    "bulbPalette": ["#FF5F67", "#FFCE80", "#9AE5DE"],
    "bulbPath": [[-1.2,-2.5], [-5,-2,-5,3,0,5.8], [5,3,5,-2,1.2,-2.5]],
    "bulbSpacing": 28,
    "bulbSize": 1.6,
    "glowOpacity": 0.54,
    "twinkleMode": "Duet",
    "snowfall": true
  }
}
```

Use the Workshop’s **Install pack…** button or run the following commands from a shell. The preview can be created straight from the local file before installing.

```bash
lights pack validate cranberry-drops.json
lights preview cranberry.png --file cranberry-drops.json --at 14
lights pack install cranberry-drops.json
lights pack show cranberry-drops
lights pack apply cranberry-drops --dry-run
lights pack apply cranberry-drops
```

Install copies validated data to the local catalog. It never makes the scene active. Applying a pack merges its listed keys, preserving the rest. Removing a pack with `lights pack remove cranberry-drops` leaves the current settings intact. Revert applied changes with the Workshop’s **Undo last edit** or a revision-checked rollback. To edit a built-in recipe, export `lights pack show polar-post` to a new file and assign a fresh ID.

## Shape grammar

The connector runs along the negative y axis. Positive y points toward the glass tip, into the display. One unit is a point before `bulbSize` scaling. The first pair moves the pen. Use 2, 4 or 6 numbers per subsequent segment.

| Numbers | Meaning |
| --- | --- |
| `[x,y]` | Straight line to the endpoint |
| `[cx,cy,x,y]` | Quadratic Bézier with one control point |
| `[ax,ay,bx,by,x,y]` | Cubic Bézier with two control points |

The outline closes automatically. A path takes 3–64 segments including the initial move, with coordinates between −6 and 6. `[]` restores the stock glass. A custom path overrides the shape picker until a stock shape is selected. A list of up to 24 six-digit sRGB colors overrides the theme palette. An empty list follows the theme. Empty color strings follow the corresponding default.

## Limits and compatibility

- Format 1 accepts only the documented fields. IDs are 1–40 lowercase ASCII letters, digits or hyphens, starting with a letter or digit. Use a plain name of 1–60 characters and an optional note of up to 200.
- Each input is a regular file up to 64 KiB. The reader rejects symlinked inputs, invalid versions, duplicate keys, nested objects deeper than 12 levels, unknown settings, out-of-range numbers, invalid colors and invalid geometry. Keep at most 128 user packs and 128 saved presets.
- `lights schema pack` is a JSON Schema for this build. Check it before targeting an older version. Validation in the installed program is authoritative, including the file, depth, collision and plain-label limits.
- Packs contain data. The loader has no scripting language, remote asset downloader, file references, subprocess hooks or executable extensions. It disallows keys marked `x-pack: false` in `lights schema`, including the desktop power switch and Shift requirement. The app’s own settings and presets have more authority. Review those before importing.
- The three built-ins are stored in [Packs](../Packs). [Examples](../Examples) contains extra recipes that exercise local installation.

## A pack can move

[Paper theatre](Paper.md) adds a drawing engine called `paper/1` inside a format 1 pack. Ask `lights plugin list` what this build supports. You can create a starter from the installed app with `lights plugin new paper/1 your-id NEW.json`. The design editor and CLI produce the same local data format.

## Update your own pack

A pack revision describes the exact bytes of one installed file. A settings revision describes the desktop. Inspect both when you want to apply an edited design. This example uses an isolated profile and Bash. It never changes your normal packs or desktop.

```bash
(
  set -eu
  lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
  dir="$(mktemp -d)"
  export CHRISTMAS_LIGHTS_HOME="$dir/profile"
  getfield() { python3 -c 'import json,sys; print(json.load(sys.stdin)[sys.argv[1]])' "$1"; }
  "$lights" plugin new paper/1 my-kite "$dir/kite.json"
  "$lights" pack install "$dir/kite.json"
  "$lights" pack export my-kite "$dir/copy.json"
  old=$("$lights" pack inspect my-kite | getfield revision)
  sed 's/#E73349/#104CB1/g' "$dir/copy.json" > "$dir/blue.json"
  "$lights" preview "$dir/proof.png" --file "$dir/blue.json" --at 6
  "$lights" pack replace "$dir/blue.json" --dry-run --if-match "$old"
  save=$("$lights" pack replace "$dir/blue.json" --if-match "$old")
  updated=$(echo "$save" | getfield revision)
  undo=$(echo "$save" | getfield snapshot)
  state=$("$lights" inspect | getfield revision)
  "$lights" pack apply my-kite --pack-revision "$updated" --if-match "$state" --dry-run
  "$lights" pack restore my-kite "$undo" --if-match "$updated"
  "$lights" pack export my-kite "$dir/restored.json"
  cmp "$dir/copy.json" "$dir/restored.json"
)
```

Replacement and restore accept user packs only. They keep the last six prior versions per ID in the local **Pack History** folder. `pack inspect ID` lists snapshots, newest first. The first writer to use a current revision wins. Even a whitespace change invalidates a revision. For an active look, review the settings diff and run the guarded `pack apply` without `--dry-run` only when ready. Installing, editing or removing a pack leaves the desktop unchanged.

## Design notes

Both native targets compile [Shared](../Shared). The settings catalog defines validation, CLI schema and the native control type for each knob. Add a bounded field there, consume it in the renderer, add a recipe and test both the desktop and saver. Keep the saver passive and silent. Keep personal files and screenshots out of the source tree. Render album photographs with the bundled CLI.
