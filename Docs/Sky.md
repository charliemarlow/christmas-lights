# Make a wish

![The lit spruces and the moon over the Borealis ski run](borealis-workshop.png)

Open **Workshop → Borealis**. In the section menu, select **Northern lights**, then press **Make a wish**. Watch for a fleck of gold, a long trail and a few sparks. Try **Foxglove Moon** for a peach-colored moon and violet curtains behind Bell Street.

The Workshop, album, stills, moving postcards and passive saver share the sky. **Apply to desktop** saves the look. By default the desktop keeps its transparent background and sky effects stay in the other views. To show them over your desktop, set **Desktop sky opacity** to a small number such as `0.12` in the same section and apply. The maximum is 0.45. The sky ignores clicks. To remove the overlay set this control back to zero. A pack or an MCP tool cannot opt you in. When you have already opted in, a pack can change what the overlay draws.

## Paint the sky

| Try this | Controls |
| --- | --- |
| Change the moon | `moon`, `moonColor`, `moonRadius`, `moonX`, `moonY` |
| Turn the moon | `moonPhase` runs from new at 0, through first quarter at 0.25 and full at 0.5 to last quarter at 0.75 and new at 1. These are artistic controls, independent of date and location. |
| Draw one to four moving ribbons | `aurora`, `auroraCurtains`, `auroraAltitude`, `auroraHeight`, `auroraFold` |
| Color the lower edge and upper veil | `auroraLow`, `auroraHigh`, `auroraGlow` |
| Change the wind in the sky | `auroraSpeed` sets movement. Zero holds the ribbons still. `auroraSeed` changes the pattern and shooting star paths. |
| Add shooting stars | `meteorRate` controls the average number per minute, up to 36. `meteorSpeed` and `meteorColor` affect flight. Each shower opens with a star about 1.4 seconds into a fresh scene. Set the rate to zero to stop the automatic shower. |
| Show the sky on the desktop | `skyOverlay` is a local preference, zero by default. The background gradient never covers the desktop. |

**Make a wish** sends one preview star when at least one sky effect is enabled. To remove just the moon, lights and meteors, choose **Mix scenes… → Moon & aurora → Turn off**. It leaves the separate **Night sky** gradient and star count alone. Mix `celestial` with another pack’s `sky`, `glass`, `landscape` or `village`. See [the mixer guide](Mixer.md).

## Try it from Terminal

Run the following block in a subshell. It prints the folder containing the [card photograph](../Cards/3.1.png), a second sky, a short [moving postcard](wish.png) and a combined [recipe](Mixer.md).

```bash
(
  set -eu
  lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
  work="$(mktemp -d)"
  export CHRISTMAS_LIGHTS_HOME="$work/profile"
  "$lights" preview "$work/borealis.png" --pack borealis --width 604 --height 266 --scale 2 --at 5.12
  "$lights" preview "$work/violet.png" --pack foxglove-moon --width 604 --height 266 --scale 2 --at 5.2
  "$lights" film "$work/wish.png" --pack borealis --width 384 --height 192 --at 1 --duration 3 --fps 10
  "$lights" mix new skies "$work/sky.json" celestial=borealis glass=carillon sky=powder-day village=bell-street --set moonPhase 0.5
  "$lights" mix preview "$work/sky.json" "$work/mix.png"
  printf '%s\n' "$work"
)
```

![Full moon and shooting star above Bell Street](foxglove.png)

For an MCP client, ask for a preview with `{"layers":{"celestial":"borealis","village":"bell-street"},"seconds":1.8}`. Use `lights_schema` with the group `Northern lights` for the allowed bounds.

## Under the hood

Each ribbon has a curved edge with overlapping folds. Color and brightness change along each ray. The painter samples back from each pixel to the corresponding rays to keep the lines continuous as they fan out. A 1,080 × 390 pixel limit keeps the working buffer bounded on high-resolution displays. The sky updates at most 20 times per simulated second. On the live desktop and in the saver, a background worker can draw one image at a time per view. The next display tick takes the finished image. A scene change or resize discards old work. The moon reuses its image, a paused curtain skips redrawing, and at most six meteors can be present. The rest of the scene keeps its own timing.

`./Tests/sky-cost.sh` in the source tree times the optimized painter alone. Use the [real saver preview harness](Tests.md) for delivered frames. No part of the test starts the lock-screen host.
