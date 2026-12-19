# Write your first pack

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

## Design notes

Both native targets compile [Shared](../Shared). The settings catalog defines validation, CLI schema and the native control type for each knob. Add a bounded field there, consume it in the renderer, add a recipe and test both the desktop and saver. Keep the saver passive and silent. Keep personal files and screenshots out of the source tree. Render album photographs with the bundled CLI.
