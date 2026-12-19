# The first gust after a snowfall

[![Two riders among spruces before sunrise](powder-day.png)](../Packs/powder-day.json)

Choose **Powder Day** in the Workshop. Once the trees have grown, give the branches a few seconds to fill. Press **Shake trees**. Every white cap breaks up into loose powder. Let the trees settle, then hold Shift and run the heat lamp over one tree. Watch its neighbor keep its snow.

Switch to [Winter Gale](../Packs/winter-gale.json) to see the wind do the work. Look for six-armed crystals turning in the foreground and blowing snow just above the ridgeline. **Apply to desktop** keeps the look. The button to shake the trees acts on the preview only. Choose the leaf blower, broom, shovel or plow in **Snow** to knock powder loose on the desktop. The companion saver runs the same wind and snowfall without a pointer or sound.

[![Winter Gale, rendered 9.65 seconds into the run](../Album/2.8.png)](../Cards/2.8.png)

## Make your own weather

The two scenes use the same nine controls under **Winter weather**. The default look keeps these effects off. Complete bundled scenes restore the weather they were designed for. A glass-only pack keeps the weather you already have.

| Control | Range | Effect |
| --- | --- | --- |
| `branchSnow` | true or false | Catch falling flakes on six moving tiers of each spruce. Enable `snowfall` and `forest`, with at least 2.5 points of `snowDriftDepth`. |
| `branchCapacity` | 1–14 | Flakes per tier. A full branch bows in the wind and drops a clump after a short delay. |
| `branchCatch` | 0–1 | Chance of a catch on crossing a branch. Zero lets new flakes fall through. |
| `branchShake` | 12–210 | Local wind speed in points per second above which the load can slip. |
| `branchRecoil` | 0–2 | Set to zero for only the original tree sway. |
| `spindrift` | 0–1 | Lift exposed grains when wind speed exceeds 28 points per second. |
| `snowCrystal` | 0–1 | Fraction of the large foreground flakes drawn as crystals, up to 160. |
| `crystalScale` | 0.65–1.85 | Size of the crystal arms. |
| `snowStreaks` | 0–1 | Length of the translucent trails. |

Use fresh file names. These commands create pictures without saving settings.

```bash
lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
"$lights" preview still-morning.png --pack powder-day --at 11.7 \
  --width 604 --height 266 --scale 2
"$lights" preview crosswind.png --pack winter-gale --at 9.65 \
  --width 604 --height 266 --scale 2
"$lights" filmstrip ridge.png --pack winter-gale --at 4 --duration 6 \
  snowWind -57 branchShake 63 branchCapacity 4 spindrift 1
```

The tree keeps a separate count on each tier. The landing point shifts the shape of the snow cap. A damped spring handles recoil, while the wind and tools send released flakes into the same gravity, drag, collision and settling code used by the shovel. When the 1,800-grain airborne limit is reached, a shake queues the rest. A heat lamp melts snow in place. The ridge loses one grain for each one it sends into the air. New snowfall, melting, particles leaving the scene and the lifetime of airborne grains all change the total over time.

To try changes with an agent, pass the same keys to `lights_preview` through [the local MCP server](MCP.md). The live settings still require a separate, revision-checked apply.
