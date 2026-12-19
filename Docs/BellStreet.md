# Christmas on Bell Street

Pick a scene in **Workshop** and watch the preview for a few seconds. You can play with it without changing the desktop. Choose **Apply to desktop** to keep it or **Revert preview** to discard your changes.

| Scene | Look out for |
| --- | --- |
| [Bell Street](../Packs/bell-street.json) | Wreaths on the doors, snow on the eaves, lantern walkers and smoke blowing in the wind |
| [Midnight Mail](../Packs/midnight-mail.json) | A team of three takes off after two seconds and carries Santa past the clock tower |
| [North Pole](../Packs/north-pole.json) | Sit by the fire and watch the village, trees, skiers and sleigh together |

![A frame from Midnight Mail](../Album/2.3.png)

## Build a street

Open **Village**. Turn on the village, choose a paint palette and move the street center. The cottage count sets a maximum. On a small display the planner fits fewer so the doors have room to open. A repeatable street plan determines which cottages appear. One plot with the clock tower switched off gives you a cabin.

The foundations ease to the local average snow height. Try shoveling under a house. The walkers follow the surface, while the boots leave up to 96 prints between them. The prints fade faster in heavier snowfall. If you turn off snow, the village stands on the bottom edge. A tree line grows behind it when **Terrain** and the forest are enabled.

## Catch a flight

Open **Sleigh**. Switch on **Santa flybys**, then press **Call Santa** for an immediate Workshop flight. The button only operates the preview. Give Santa one to six reindeer and choose the direction, length of the crossing and trail. Pick **Either** to let him decide. The renderer fits the team to the available sky.

**First flight** sets the initial delay in seconds after enabling the scene. Zero gives a surprise. Each random wait is between 55% and 145% of **Typical wait**, measured after landing. The live app and saver use independent random seeds. File previews use a repeatable flight path. Neither the menu app nor the saver runs a scheduled background job to arrange flights.

## Try it with the CLI

These commands draw a preview into a fresh temporary directory and report the proposed changes. They leave active preferences alone.

```bash
lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
dir="$(mktemp -d)"
"$lights" preview "$dir/village.png" --pack bell-street --at 9 villageWalls '["#6B427A","#267F71"]'
"$lights" preview "$dir/sleigh.png" --pack midnight-mail --at 7.5 santaDirection 'Left to right'
"$lights" set village true carolers 4 santa true santaInterval 180 --dry-run
```

Use `lights schema` for bounds and `lights inspect` for the current revision. Built-in scenes explicitly switch off unrelated foreground layers. Partial custom packs touch only the settings they name.
