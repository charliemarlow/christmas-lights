# Paper theatre

Christmas Lights packs can bring a character you draw to the desk. An ornament has a stack of colored cutouts, a few poses and a clock. Try [The red visitor](../Packs/red-visitor.json) for a hopping cardinal. [Honey Moon](../Packs/honeymoon.json) layers a smiling crescent and three passing stars.

## Give Rowan a quieter route

Download [Rowan in the snow](https://github.com/jessmartin/christmas-lights/releases/download/v3.2/quiet-rowan.json) as `quiet-rowan.json`. In **Pointer → Open workshop**, click **Install pack…** and choose the file. Watch four short hops over 22 seconds before choosing **Apply to desktop**. This pack replaces only the paper cutouts. Existing paper actors such as the moon will be removed from that scene. Use **Pointer → Undo last edit** to restore them.

![The first hop at two, three and four seconds in the actual 3.2 renderer](quiet-rowan.png)

The 46-point cardinal follows the snow. Its feet pause at each landing. The long move back to the starting position happens with the bird fully transparent. The [editable example](../Examples/quiet-rowan.json) works with the 3.2 disk image and the previous 3.1 app.

The optional pack’s SHA-256 is `024d01a177393f7dac0d65fe0757eb3c3e68f107157cb49bc9c39246ce56a3c2`. It is a separate addition to the release. The 3.2 disk image keeps the original bundled scenes.

## Make something move without writing JSON

In **Workshop**, choose **The First Wish**. Select **Paper theatre → Animated cutouts → Edit cutouts…**. The left menu chooses a drawing already on the stage. The right menu and **+** add a kite, cardinal, crescent moon or shooting star. Use **−** to remove the current drawing.

![The native editor with two copies of Rowan and the dotted timeline](paper-desk.png)

Drag the playhead to see a pose. The gold dots mark keyframes. Pick a layer and use the color well to repaint it. Set a loop duration, change the size or stagger up to twelve copies of this drawing. **Follow snow** adds the snow depth to the vertical position. The editor shows a flat reference line. The Workshop preview shows the real moving snowbank.

**Use in preview** returns to the Workshop. Only **Apply to desktop** writes the look to your settings. **Save pack…** writes a new file containing just the ornaments. The file name supplies the pack’s title and ID. Use **Install pack…** to add it to the scene menu. The editor checks whether another writer changed the settings while it was open.

## Start with the installed command

This example writes only into a temporary directory. It uses the same native engine that drives the app and passive saver.

```bash
lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
dir="$(mktemp -d)"
"$lights" plugin list
"$lights" plugin schema paper/1
"$lights" plugin new paper/1 my-kite "$dir/kite.json"
"$lights" pack validate "$dir/kite.json"
"$lights" plugin sample "$dir/kite.json" --at 6
"$lights" preview "$dir/kite.png" --file "$dir/kite.json" --at 6
```

`plugin sample` returns a normalized pose for every copy. The y coordinate is relative to the bottom of the display or the snow surface, according to its anchor. `plugin schema paper/1` describes the ornaments array. `schema pack` describes the whole document. Use `pack validate` for the aggregate limits and increasing keyframe times.

## A tiny paper kite

Copy the document into `kite.json`. The two filled paths share one square canvas. The first frame starts beyond the left edge and the last fades out above the right.

```json
{
  "format": 1,
  "id": "kite",
  "name": "Kite on the wind",
  "settings": {
    "ornaments": [{
      "plugin": "paper/1",
      "name": "Kite",
      "anchor": "screen",
      "interpolation": "linear",
      "copies": 1,
      "seconds": 12,
      "size": 58,
      "layers": [
        {"fill":"#E73349","path":[[0,1],[0.7,0.2],[0,-1],[-0.7,0.2]]},
        {"fill":"#FCC270","path":[[0,1],[0.7,0.2],[0,-1]]}
      ],
      "frames": [
        [0,-0.1,0.4,0.8,-21,0],
        [0.2,0.18,0.56,1,18,1],
        [0.8,0.82,0.77,1.2,-12,1],
        [1,1.1,0.89,0.5,16,0]
      ]
    }]
  }
}
```

```sh
lights pack validate kite.json
lights preview flight.png --file kite.json --at 5
lights pack install kite.json
lights pack apply kite --dry-run
```

When it looks right, apply from the Workshop or run `lights pack apply kite --if-match REV` with the current revision from `lights inspect`. Remove the art with `lights set ornaments '[]'`. Uninstalling a pack keeps already applied settings intact.

## Paint in layers

The pack envelope remains format 1. The plugin identifier `paper/1` selects the drawing language. Every field in the example’s ornament is required. Unknown fields are errors. Draw from back to front, with up to 12 paths per design. Each layer has one six-digit `#RRGGBB` fill and one closed path.

Each path uses 3–32 segments. Coordinates run from −1 to 1, centered at the origin with positive y up. The first segment is a starting point. Subsequent segments use two numbers for a line, four for a quadratic curve or six for a cubic curve. Put control points first, then the end point. The renderer closes the shape automatically.

## Animate

Each pose is an array of six numbers.

| Position | Quantity | Range |
| --- | --- | --- |
| 1 | Time, as a fraction of the loop | From 0 to 1, strictly increasing |
| 2 | Horizontal position, as a fraction of screen width | −0.25 to 1.25 |
| 3 | Vertical position, as a fraction of screen height | −0.25 to 1.25 |
| 4 | Scale | 0.1 to 2 |
| 5 | Rotation, in degrees counterclockwise | −1080 to 1080 |
| 6 | Opacity | 0 to 1 |

Use 2–16 poses. Begin at time 0 and end at time 1. Make both endpoints match, or hide the jump with zero opacity. Use `linear` for steady movement and `smooth` to ease into every keyframe. The `screen` anchor measures height from the bottom edge. The `snow` anchor adds the current height of the drift directly underneath the cutout. Each evenly spaced copy shares a single rasterized drawing.

## Limits and safety

- Give each ornament a unique name with 1–40 printable characters.
- Use 8–144 points for size, 2–300 seconds per loop and 1–12 copies.
- The full array permits up to eight designs, 48 copies and 384 path segments in 48 KiB of compact JSON.
- The app checks numeric ranges, keyframe order and cumulative budgets before writing settings. The generated JSON Schema documents field constraints. Use `lights pack validate` to enforce all cross-field limits.
- Files are data. There are no scripts, paths, fonts, external references, network calls, interaction handlers or sound triggers. A pack never installs the optional authoring library.

## JavaScript authoring

[paper.mjs](../Agents/paper.mjs) is a standalone helper for creating documents without a checkout. It exports `paperDesign`, `paperPack`, `validatePaper` and `poseAt`. Import it into your own build script, never into the app. `poseAt(design, seconds, copyIndex)` samples a zero-based copy before the snow-height offset. The native CLI makes the final validation and produces the release photograph.

To run the authoring tests with a modern Node.js runtime, use `node Tests/paper.mjs`. The application itself has no Node dependency.

The [First Wish generator](../Agents/first-wish.mjs) uses these functions to combine the bird, moon, shooting stars and Bell Street. The two JavaScript files under `Agents` are optional source tools. The engine uses only the generated JSON. From the project root, these checks reproduce the bundled pack, compare 48 sampled poses against Swift and exercise the signed CLI.

```bash
node Tests/paper.mjs
node Tests/paper-cli.mjs
cmp <(node Agents/first-wish.mjs) Packs/first-wish.json
```
