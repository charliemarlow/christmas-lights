# Fir Run

Open **Workshop**, choose **Fir Run**, then **Apply to desktop**. On the Snow page choose a tool and hold Shift over settled powder. The Workshop replaces the pointer with a native tool cursor in the snow zone. The click-through desktop draws a matching tool by the pointer so another app keeps control of its own cursor. Disable the artwork with `lights set toolCursor false`. To change its size, use `toolScale`.

With **Hold Shift to use tool** enabled, the desktop waits for a quarter-second hold and a full second since the last key press. Typing pauses the tool. This checks elapsed time only, so a focused text box alone won’t block the tool.

| Tool | What it does |
| --- | --- |
| Shovel | Scoops and tosses existing grains |
| Leaf blower | Launches powder along your sweep |
| Broom | Sends a low spray across the surface |
| Heat lamp | Removes grains inside the radius |
| Flamethrower | Melts a cone of powder and branch snow down and left of the pointer. Tool size changes its reach. |
| Plow | Moves a wedge of the bank ahead of the pointer |
| Snowmaker | Adds fresh powder |

The four moving tools transfer mass. The snowmaker creates grains. The heat lamp and flamethrower remove them. A cleared hill stays clear until snowfall builds up again or the terrain is reseeded. Skiers and sledders accelerate down slopes and push grains into ridges. Tracks fade independently. Fir trees follow the surface as the snow changes.

## A different morning

```sh
lights schema
lights preview powder.png --pack fir-run --at 6 --width 900 --height 410 \
    snowWind -14 riders 3 riderStyle Sledders trailSeconds 7 \
    snowCohesion 1 snowGravity 390 snowGust 28
```

Use a new PNG filename each time. The preview never changes your desktop. To keep this look, stage the pack in the Workshop, or apply the pack and use a guarded CLI patch with the new revision. The schema gives current defaults and exact bounds.

- Use `snowfall` and nonzero `snowDriftDepth` for the bank. Enable `terrain` for an initial hill. Change `terrainSeed` for a new ridge.
- Set `forest` for conifers, `treeLights` for fairy lights and `riders` for the number of visitors. Turn off `riderCarve` to keep the paths purely visual.
- Use `snowCohesion`, `snowRestitution`, `snowSettleRate` and `snowDrag` for powder or a more cohesive bank. These are visual simulation controls.
- Each display has its own simulation. The saver shares the appearance and never runs the pointer tools.
