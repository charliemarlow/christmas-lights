# 🎄 Christmas Lights

**A little light switch for your Mac. A workshop for everyone who wants to rewire it.**

[![The Holly Line, captured from Christmas Lights](Cards/3.2.png)](CHANGELOG.md)

The 10:10 is pulling into Frost Junction. Pick [**The Holly Line**](Docs/Railway.md) in the Workshop, choose **Railway** and press **Call train**. When the signal turns red, press **All aboard** to send [the train](Docs/arrival.png) on its way.

Open the [Christmas album](Docs/Album.md), pick a picture from the index and try that night’s scene. The arrow keys turn a page. **Save…** keeps a copy of the card.

Click the candy-cane switch in the menu bar to light the strand. Click the tree for **Lights**, **Snow**, **Pointer**, **Album** and **Workshop**. Each edge tucks away independently. Move near the cord to nudge it and watch the filaments cool and warm at different rates.

## Pick a winter evening

| In the Workshop | What to try |
| --- | --- |
| [The Holly Line](Docs/Railway.md) | Open Railway, **Call train**, then **All aboard**. [Watch it arrive](Docs/arrival.png). |
| [Borealis](Docs/Sky.md) | Choose Northern lights, press **Make a wish** and [watch a meteor cross the moonlit hills](Docs/wish.png). |
| [Mix scenes…](Docs/Mixer.md) | Pick the bells from Carillon and the snow from Winter Gale. Save your own recipe. |
| [Keepsakes…](Docs/Keepsakes.md) | Save a draft, put two looks side by side and export a picture or an appearance pack. |
| [Winter Gale](Docs/Weather.md) | Watch wind carry the snow away. In **Powder Day**, press **Shake trees** after a short wait. |
| [Carillon](Docs/Glass.md) | Open **Glass studio**, reshape a bell, paint the strand and save a pack. |
| [Postcard…](Docs/Film.md) | Pick Midnight Mail and [keep the sleigh ride](Docs/midnight-mail.png) as a silent loop. |
| [Fir Run](Docs/FirRun.md) | Watch sledders carve the growing drifts. Hold Shift to plow through the snow or spray powder over the trail. |
| [Hickory House](Docs/Hearth.md) | Stir the coals with the poker. Turn on a little crackle if you like. Sound starts off. |
| [Midnight Mail](Docs/BellStreet.md) | Follow the lanterns down the street. **Call Santa** brings the sleigh into the preview. |
| **North Pole** | Bring together Santa, the village, the forest and the corner fire. |
| [The First Wish](Docs/Paper.md) | Open **Paper theatre → Edit cutouts…** to paint Rowan’s feathers, add a moon and scrub the animation. |

Try any pack in the live preview. Changing your desktop takes an explicit **Apply**. All 162 settings have machine-readable types and limits. A local agent can use the [CLI](Docs/Agents.md) or the [built-in MCP server](Docs/MCP.md) to look at a real preview before suggesting a change.

| [![Polar Post](Docs/polar.png)](Packs/polar-post.json) | [![Candlelight](Docs/honey.png)](Packs/candlelight.json) |
| --- | --- |
| **Polar Post** · alternating ice lanterns | **Candlelight** · honey drops, warm filaments |

## Get it running

The menu app and optional passive screen saver are universal macOS binaries targeting macOS 12+. The source build uses Xcode with a modern SDK (14.2+ for the diagnostics), Git and Python 3 for tests. See the [actual test record](Docs/Tests.md) for tested hardware and limitations.

**Private preview.** The local binaries have ad-hoc signatures. They are not Developer ID signed or notarized. Gatekeeper may block downloaded bundles. Leave macOS protections enabled. Build from reviewed source on your own Mac if needed.

```bash
git clone https://github.com/jessmartin/christmas-lights.git
cd christmas-lights
./Scripts/build.sh
./Tests/run.sh
./Scripts/install.sh --saver
open "$HOME/Applications/Christmas Lights.app"
```

Omit `--saver` to install only the app. For a reviewed binary archive, verify `shasum -a 256 -c SHA256SUMS` beside the three downloaded files, unzip the macOS archive and run its `./install.sh`. Quit an older copy first. The installer backs up existing recognized bundles and prints their location. For an older release, [check profile compatibility](Docs/Keepsakes.md) first. Run the same installer with `--restore "/path/to/that/backup" --saver` to put both back. It leaves system idle, sleep, login and lock settings alone. The saver never starts during install.

**Try it.** Select a snow tool and hold Shift while moving over settled snow. The overlay passes clicks through to the work underneath. Use **Pointer → Undo last edit** to bring back a previous look.

## Make something glow

The installer offers `~/.local/bin/lights` without changing your shell configuration. If another program owns that name, use the direct path.

```bash
lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
"$lights" help
"$lights" doctor
"$lights" mcp config
"$lights" pack list
"$lights" preview "$TMPDIR/peppermint.png" --pack peppermint-sky --at 16
"$lights" preset save before-the-party
"$lights" set snowWind -22 snowfall true bulbPalette '["#FF6969","#FBD77E","#6DFFEA"]'
```

- [Write a pack](Docs/Packs.md) with bounded lines, quadratic and cubic glass outlines, palettes, patterns and physics. Try [Ice Ribbon](Examples/ice-ribbon.json).
- [Drive the local CLI](Docs/Agents.md) with discoverable JSON schemas, safe previews, conflict checks and rollback.
- [Browse the album](CHANGELOG.md), [see what passed](Docs/Tests.md) or [follow the workshop log](PROGRESS.md).

## Inside the box

`Shared/` holds one settings catalog, the store, renderer and snow simulation. `App/` is the AppKit menu app, album, Workshop and CLI. `Saver/` contains the display-link host. `Diagnostics/` contains the real frame probe. Every build carries editable Swift source in its Resources. Use the source archive for the full build scripts, tests, cards and examples.

For a quick local build, use `./Scripts/build.sh --fast`. For a distribution build run the normal build and tests, commit reviewed files, then run `./Scripts/package.sh`. Archives go into `dist/<version>/`. The script installs the unpacked result under a temporary home, renders a scene and checks signatures and archive contents.

Read the [release and signing checklist](Docs/Distribution.md) before sharing a build. This repository is private. No public distribution license has been chosen.
