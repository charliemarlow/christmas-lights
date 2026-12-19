# 🎄 Christmas Lights

**A little light switch for your Mac. A workshop for everyone who wants to rewire it.**

[![A cardinal’s wish, captured from Christmas Lights](Cards/2.4.png)](CHANGELOG.md)

Choose **The First Wish**. In **Workshop → Paper theatre**, select **Edit cutouts…** to repaint Rowan’s feathers, add a moon and scrub the animation. You can [share your own designs](Docs/Paper.md) as small JSON packs.

Choose [Midnight Mail](Docs/BellStreet.md) and look up. Santa passes a village of candlelit houses and lantern walkers. **Call Santa** starts a flight in the preview. For the whole village, forest, hearth and sleigh together, choose **North Pole**.

Choose **Hickory House** in the Workshop to light a corner [hearth](Docs/Hearth.md). Hold Shift to stir the coals. The optional fire sound is off until you choose it.

Ask an agent for a preview through the [built-in local MCP server](Docs/MCP.md). The read-only tools return real pictures, the appearance schema and Christmas cards. Run `lights mcp config` to print an entry for your own machine.

In **Workshop**, select [Fir Run](Docs/FirRun.md) to grow a snow-covered forest, watch skiers and sledders cut new paths, and try the plow and snowmaker. All 115 settings have machine-readable types and limits.

Click the candy-cane lever in the menu bar to turn the strand on or off. Click the tree for **Lights**, **Snow** and **Pointer**. Each edge tucks away on its own. The wire yields to the pointer, the filaments cool and warm at different rates, and the snow piles up grain by grain.

Choose **Workshop** to try a scene. Pick a pack, change a setting and watch the live preview before applying. Try **Album** to flip through the actual releases, then take a favorite scene back to the Workshop.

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

Omit `--saver` to install only the app. For a reviewed binary archive, verify `shasum -a 256 -c SHA256SUMS` beside the three downloaded files, unzip the macOS archive and run its `./install.sh`. Quit an older copy first. The installer backs up existing recognized bundles and prints their location. Run the same installer with `--restore "/path/to/that/backup" --saver` to put both back. It leaves system idle, sleep, login and lock settings alone. The saver never starts during install.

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
