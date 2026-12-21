# 🎄 Christmas Lights for Mac

Twinkling bulbs around your screen, snow you can shovel and a tiny train that stops for passengers.

## [⬇ Download Christmas Lights for Mac](https://github.com/jessmartin/christmas-lights/releases/latest/download/Christmas-Lights.dmg)

**Version 3.2** · 13 MB · macOS 12 or later · Apple silicon and Intel · No Terminal or Xcode needed

1. Open **Christmas-Lights.dmg** in Downloads.
2. Drag **Christmas Lights** onto the **Applications** folder in the window.
3. Eject **Christmas Lights** in Finder. Open **Christmas Lights** from **Applications**.

Look for 🎄 by the clock in the menu bar. Click the tree for settings or the striped switch to turn the lights on and off. There’s no Dock icon.

**If your Mac can’t verify the developer** — This build is ad-hoc signed and hasn’t been notarized by Apple. After trying to open it, go to **System Settings → Privacy & Security** and look for **Open Anyway** next to Christmas Lights. Use it only if you trust this download. Stop if macOS says the app is damaged or harmful. [Apple’s guide](https://support.apple.com/en-us/102445)

[Installation help and updates](Docs/Install.md) · [Other downloads](https://github.com/jessmartin/christmas-lights/releases/tag/v3.2) · [See the scenes](#pick-a-winter-evening)

## Install with an agent

Copy this prompt into an agent that can work on your Mac.

```text
Install Christmas Lights 3.2 on this Mac (macOS 12 or later).
Get the Mac disk image from this GitHub release.
https://github.com/jessmartin/christmas-lights/releases/download/v3.2/Christmas-Lights.dmg
Verify the DMG’s SHA-256 before opening it. Stop on a mismatch.
1726db85e4a614786f0ae517c693adb455029a174b7b8d801d6a9a7075c7e3af

If Christmas Lights is already installed, tell me the version and
ask before replacing it. Never downgrade or discard unsaved work.
Otherwise mount the image read-only, verify the app signature and
bundle ID local.jess.christmas-lights, copy just the app into
~/Applications, then eject the image. Keep quarantine intact.
No sudo, login items, screen saver, or settings changes.

Open the installed copy normally. It’s ad-hoc signed and hasn’t
been notarized by Apple. If macOS blocks it, stop for my decision.
Never bypass Gatekeeper. Verify the running app’s path and version
and show me where to find the tree in the menu bar.
```

[Guide for local agents](Docs/Agents.md) · [Try the built-in MCP server](Docs/MCP.md)

## A trip on the Holly Line

[![The Holly Line, captured from Christmas Lights](Cards/3.2.png)](CHANGELOG.md)

The 10:10 is pulling into Frost Junction. Pick [**The Holly Line**](Docs/Railway.md) in the Workshop, choose **Railway** and press **Call train**. When the signal turns red, press **All aboard** to send [the train](Docs/arrival.png) on its way.

Open the [Christmas album](Docs/Album.md), pick a picture from the index and try that night’s scene. The arrow keys turn a page. **Save…** keeps a copy of the card.

Each edge tucks away independently. Move near the cord to nudge it and watch the filaments cool and warm at different rates.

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
| [The First Wish](Docs/Paper.md) | Open **Paper theatre → Edit cutouts…** to paint Rowan’s feathers or [try four gentle hops](Docs/Paper.md#give-rowan-a-quieter-route). |

Try any pack in the live preview. Changing your desktop takes an explicit **Apply**. All 162 settings have machine-readable types and limits. A local agent can use the [CLI](Docs/Agents.md) or the [built-in MCP server](Docs/MCP.md) to look at a real preview before suggesting a change.

| [![Polar Post](Docs/polar.png)](Packs/polar-post.json) | [![Candlelight](Docs/honey.png)](Packs/candlelight.json) |
| --- | --- |
| **Polar Post** · alternating ice lanterns | **Candlelight** · honey drops, warm filaments |

## Build from source

The [Mac download](https://github.com/jessmartin/christmas-lights/releases/latest/download/Christmas-Lights.dmg) is ready to drag into Applications. To edit and build the app, use Xcode with a modern macOS SDK (14.2+ for diagnostics), Git and Python 3. See the [test record](Docs/Tests.md) for the tested hardware and limitations.

```bash
git clone https://github.com/jessmartin/christmas-lights.git
cd christmas-lights
./Scripts/build.sh
./Tests/run.sh
./Scripts/install.sh
open "$HOME/Applications/Christmas Lights.app"
```

Add `--saver` to the install command only if you want the optional passive screen saver too. Quit an older copy before updating. See [install, update and restore](Docs/Install.md) for the ZIP and source paths.

**Try it.** Select a snow tool and hold Shift while moving over settled snow. The overlay passes clicks through to the work underneath. Use **Pointer → Undo last edit** to bring back a previous look.

## Make something glow

The app includes a local CLI. The optional `install.sh` also links it at `~/.local/bin/lights` if that name is available.

```bash
app="/Applications/Christmas Lights.app"
[ -d "$app" ] || app="$HOME/Applications/Christmas Lights.app"
lights="$app/Contents/MacOS/lights"
"$lights" help
"$lights" --version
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

Read the [release and signing checklist](Docs/Distribution.md) before sharing a build. No open-source license has been selected.
