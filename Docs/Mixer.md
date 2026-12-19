# Sugarplum Crossing

Six packs make one winter evening. The glass bells come from Carillon, the pink sky from Powder Day and the wind from Winter Gale. The riders at Fir Run have wandered into Bell Street just in time for Midnight Mail.

![The native mixer preview and source menus](scene-mixer.png)

## Make your own

1. Choose **Workshop → Mix scenes… → Try an example**. The picture moves while you edit.
2. Try **Glass & spacing → Tinsel Trees**. Try another source for **Color, glow & cord**. Each menu lists only packs that supply something in that layer.
3. **Keep preview** keeps the Workshop draft underneath that layer. **Factory defaults** resets the whole layer. **Turn off**, where offered, sends only an off switch. Changing a menu clears just that layer’s custom overrides. Hover over the change count to see where each value came from.
4. Choose **Try in Workshop**. You can still adjust any field, revert the draft or press **Apply to desktop**. The mixer never changes your desktop on its own.
5. Inside the mixer, choose **Save recipe…** to keep editing with the same source packs. Choose **Save pack…** to send a self-contained copy of the selected settings. Pick a new, short filename. Open a recipe in the mixer and install a pack in the Workshop. A recipient only needs your pack and an app that supports its settings.

The exported pack includes just the settings you selected. Other settings in the recipient’s profile stay as they were. To make a layer independent of existing settings, choose its defaults and supply any changes you want in the recipe’s `settings`. Power, sound, tools, gesture preferences and card dismissal are kept private.

## From a shell

These commands write to a fresh folder. For the same photograph as the card, use a clean profile. Run the block in a subshell so the test profile stays local.

```bash
(
  set -eu
  lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
  project="$(mktemp -d)"
  cd "$project"
  export CHRISTMAS_LIGHTS_HOME="$project/fixture"
  "$lights" mix layers
  "$lights" plugin schema mix/1
  "$lights" plugin new mix/1 bells example.json
  "$lights" mix inspect example.json
  "$lights" mix preview example.json crossing.png --at 7.35
  "$lights" mix build example.json bells.json
  "$lights" pack validate bells.json
  "$lights" filmstrip study.png --file example.json --at 4 --duration 6
  "$lights" mix new little-village tiny.json glass=carillon village=bell-street \
    sleigh=@off sky=powder-day --name "Little Village" --set villageCount 4
  "$lights" mix preview tiny.json village.png
  printf '%s\n' "$project"
)
```

Use the printed folder to find the photos. The full [recipe](../Examples/sugarplum.mix.json) and its [compiled pack](../Packs/sugarplum-crossing.json) are included with the app. The [agent guide](Agents.md) covers explicit installation, preview and guarded edits.

## Format `mix/1`

Every input is a regular local UTF-8 JSON file of at most 64 KiB. A recipe resolves one level of installed or bundled packs by ID. No scripts, external links, path imports, other recipes or executable code. Use `lights mix layers` to discover the exact membership of each layer and which packs contribute. In 3.2 the 13 layers cover 145 distinct settings.

```json
{
  "format": "mix/1",
  "id": "little-village",
  "name": "Little Village",
  "layers": {
    "glass": "carillon",
    "village": "bell-street",
    "sleigh": "@off",
    "sky": "powder-day"
  },
  "settings": { "villageCount": 4 }
}
```

The required fields are `format`, `id`, `name` and a nonempty `layers` map. IDs and display text use the [pack limits](Packs.md). The optional `note` travels with a CLI-compiled pack. Each named source contributes **only the keys it actually contains in that layer**. Optional `settings` apply last, including when they override an off switch. Every setting must pass the same range, color and drawing checks as a regular pack.

| Menu | Key | Special behavior |
| --- | --- | --- |
| Glass & spacing | `glass` | Bulb geometry, size and spacing |
| Color, glow & cord | `lights` | Turn off hides the edges |
| Twinkle | `twinkle` | Turn off means steady light |
| Night sky | `sky` | Gradient and stars |
| Snow & weather | `weather` | Snowfall, physics and branch loads |
| Hills & trees | `landscape` | Terrain and forest share the ground |
| Riders | `riders` | Turn off sets the rider count to zero |
| Hearth & fire | `hearth` | The fire stays silent by default |
| Village | `village` | Houses, smoke and walkers |
| Sleigh | `sleigh` | Reindeer, timing and stardust |
| Paper theatre | `paper` | Bounded paper cutouts and their animation |
| Moon & aurora | `celestial` | [Moon, curtains and meteors](Sky.md). Desktop sky opacity is private. |
| Railway | `railway` | [Engine, cars, track, station and signals](Railway.md) |

A manually written recipe may omit `pins`. The app and `mix new` record every named pack’s revision in that map. A whitespace edit also changes a revision. No personal profile values are copied into the recipe from the preview. The stand-alone pack contains no source IDs or pin map.

## Updating a recipe

Run `lights mix inspect old.json`. Review the current values, per-key origins, stale source IDs and any visibility notices. A missing pack needs to be installed again or replaced. To accept a change, use `lights mix refresh old.json updated.json --if-match PLAN_REV`, passing the exact `planRevision` from inspection. It checks the original recipe bytes and each source’s current revision. The old file remains intact. `mix build` accepts the same guard. Use the separate `profileRevision` if you later plan to change live settings.

In the Workshop, **Refresh** reloads the source packs and shows the new result. Save it under a new name. Live [MCP](MCP.md) previews also remember which packs they used. If a source changes or disappears, the server refuses the old ticket.
