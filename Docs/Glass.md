# Glass studio

[![Five Carillon bell bulbs seen at high magnification](../Cards/2.7.png)](../Packs/carillon.json)

Open the **Workshop**, choose **Carillon**, then click **Glass studio…**. Try **Tinsel Trees** for an outline made entirely of straight lines.

![Real native Glass studio with a bell in the editing grid](glass-studio.png)

## Draw by hand

- Choose a shape and click **Load**. The three stock bulbs and seven originals are starting points. **Starting design** restores the original outline. **Undo** and **Redo** keep up to 80 edits in the open studio. One drag is one edit.
- Drag a white endpoint or a gold curve handle. The lit preview uses the strand renderer. Its scale and spacing are enlarged for close inspection. Click a point and use the arrow keys for a 0.1-point step, or hold Shift for 0.5 points. **Snap to ¼** affects dragging. Use the point menu and **Move** for exact coordinates.
- Double-click near a segment to split it. **Split** divides the selected segment halfway. Splitting preserves its curve. **Delete** removes the selected row. Converting a curve to a line or reducing its degree can change the shape. **Mirror** reverses the horizontal coordinates.
- Pick a paint and use the color well. **+** duplicates a color, **−** removes one and **Theme** goes back to the current theme. You can have up to 24 paints.
- **Save pack…** creates a file containing only the bulb design, palette, size and spacing. **Use in preview** brings the change into the Workshop. **Apply to desktop** is a separate step. If another editor changes the settings, save your drawing to a new pack before reopening.

## Draw by command

The installed CLI has the same subdivision and editing operations. These commands create a series of new files in a temporary directory. None of them changes the desktop or installs a pack.

```bash
lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
out="$(mktemp -d)"
"$lights" glass list
"$lights" plugin schema glass/1
"$lights" glass new bell berry-bells "$out/bell.json"
"$lights" glass inspect --file "$out/bell.json"
"$lights" glass split "$out/bell.json" 1 0.4 "$out/split.json"
"$lights" glass move "$out/split.json" 1 1 -5 1 "$out/berry.json"
"$lights" glass proof "$out/bells.png" --file "$out/berry.json"
"$lights" pack validate "$out/berry.json"
"$lights" preview "$out/strand.png" --file "$out/berry.json" bulbSize 1.8
```

Use `glass proof` for five magnified lamps at full heat and fixed spacing. Use `preview` for actual size, spacing, edge choice, twinkle and other layers. Both `glass inspect` and `glass proof` accept one of `--shape DESIGN`, `--pack ID` and `--file FILE`, or use the current settings. To keep the result, explicitly [install the final pack](Packs.md). To update a pack with the same ID, use its pack revision.

## How the data works

`glass/1` identifies the existing `bulbPath` format to discovery tools. It uses the normal format 1 pack envelope and needs no new setting or executable code. `lights plugin new glass/1 my-bell FILE.json` is the short form for a new bell. `lights glass list` returns every template. Glass edits read a pack, retain its ID and other settings, and write a new file. Keep the original to preserve its exact whitespace.

Rows and coordinate pairs are numbered from zero. Each pair is `[x,y]` in local points. Positive Y extends away from the wire. The editing grid faces the top edge, so positive X points left. Both coordinates range from −6 to 6. The path has a single closed contour. An empty array uses the stock bulb selected by `bulbShape`.

| Row | Numbers | Meaning |
| --- | --- | --- |
| 0 | 2 | Start point. Splitting row 0 divides the implicit closing line. |
| 1–63 | 2 | Straight line to the endpoint |
| 1–63 | 4 | Quadratic control point, then endpoint |
| 1–63 | 6 | Two cubic control points, then endpoint |

A custom path needs 3–64 rows. Use `glass curve FILE ROW DEGREE NEW.json` for a line (1), quadratic (2) or cubic (3). Use `glass remove FILE ROW NEW.json` to drop a row, or `glass mirror FILE NEW.json` to reflect horizontally. Coordinates remain bounded after every edit. `sampledSocket` and `coversOrigin` are drawing hints. The socket test samples a finite set of points and can miss a narrow connection. A valid outline can intentionally leave the filament exposed or the bulb disconnected.

The [test record](Tests.md) includes curve preservation, native editing, stale edits, CLI checks and passive saver rendering. The [paper engine](Paper.md) is available separately for characters and motion paths.
