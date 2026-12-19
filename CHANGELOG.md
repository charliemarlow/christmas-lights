# Christmas album

## 3.2 · 19 December 2026 · The Holly Line

[![A steam train waits under the clock at Frost Junction](Cards/3.2.png)](Docs/Railway.md)

- [The Holly Line](Packs/holly-line.json) calls at a snowy station on a stone viaduct. [Gingerbread Local](Packs/gingerbread-local.json) heads west on timber trestles. Call a train into the Workshop preview or send it off early.
- Mix a railway with any scene. Set the route, cargo, headlight, steam, lights, clock station and schedule with [18 controls](Docs/Railway.md). On the passive saver the trains run by themselves.
- Use `lights railway sample` to choose a time for a [moving postcard](Docs/arrival.png) or match a picture to the exact car positions. Numeric fields in the Workshop now show short decimals without rounding your edits away.
- [Read the test record](Docs/Checks/3.2.json) or verify the included executable and photo digests with `python3 Tests/receipt.py Docs/Checks/3.2.json --verify .` from the reviewed, unpacked release.

## 3.1 · 19 December 2026 · Make a wish

[![A gold meteor, crescent moon and the last skier home](Cards/3.1.png)](Docs/Sky.md)

- [Borealis](Packs/borealis.json) and [Foxglove Moon](Packs/foxglove-moon.json) bring rippling curtains, lunar phases and short meteor showers to the Workshop and saver. Use **Make a wish** to send a single star through the preview.
- Mix the new **Moon & aurora** layer with a separate sky and any existing scene. Adjust 20 controls from the Workshop or CLI. Desktop sky opacity is a separate local opt-in that starts at zero.
- Stills and [animated PNGs](Docs/wish.png) skip painting unseen intermediate curtains. The simulator continues to run between exported frames. A stationary curtain reuses its image.

## 3.0 · 19 December 2026 · Sugarplum Crossing

[![Santa and a team of three soar over Sugarplum Crossing](Cards/3.0.png)](Docs/Mixer.md)

- Mix parts of installed packs in a live Workshop preview. Change the glass, cord, sky, weather or cast without giving up the rest of a draft.
- Save an editable [recipe](Examples/sugarplum.mix.json) or a [standalone pack](Packs/sugarplum-crossing.json). Reopen a recipe, review changes to its sources and replace a missing layer. Keep desktop power, tools and sound private.
- The CLI discovers all 11 layers and 108 appearance keys. Inspect the origin of each setting, guard a build by revision and render stills, filmstrips or silent loops without applying the mix.
- The local [MCP server](Docs/MCP.md) supports layered previews. Applying a ticket checks revisions of the contributing packs as well as the live profile.

## 2.9 · 19 December 2026 · The Keepsake Box

[![Two prints of North Pole on tartan](Cards/2.9.png)](Docs/Keepsakes.md)

- The Workshop can save a preview as a local preset, compare two looks, and export the pair of photographs or an appearance pack. A changed preset needs another look before it can be staged.
- Compare the current appearance with the settings supported by an earlier release using the [compatibility commands](Docs/Keepsakes.md) or read-only MCP tool. Both photographs use the current renderer.
- Prepare a profile for an older app, preserve the exact original file and optionally carry older edits forward on return. Stale revisions, changed backup files and unexpected reactivation of fire sounds stop the operation.

## 2.8 · 19 December 2026 · A shake of the spruces

[![Skiers heading down the Winter Gale run](Cards/2.8.png)](Docs/Weather.md)

- Snow catches on six moving tiers of each spruce. Caps grow around the landing points. Full branches shed clumps, and gusts lift powder from the ridge.
- Shake the trees in the Workshop, brush them with the blower or melt just one branch. The passive saver shares the weather.
- Nine [weather controls](Docs/Weather.md) tune the loads, wind threshold, recoil, ridge erosion, streaks and six-armed crystals. The original look keeps the effects off.
- **Powder Day** and **Winter Gale** join the pack shelf. Glass-only designs leave the weather alone.

## 2.7 · 19 December 2026 · Bells from the glass studio

[![Five magnified Carillon bells](Cards/2.7.png)](Docs/Glass.md)

- Draw or repaint a strand in the [Glass studio](Docs/Glass.md). Try the new **Carillon** and **Tinsel Trees** packs or choose from ten starter outlines.
- Drag and nudge points, change a segment’s curve, split it without changing its shape, mirror the outline and undo a whole drag in one step. An enlarged preview uses the app’s glass, gradient, filament and glow drawing code.
- Save a pack containing only your new glass, colors, scale and spacing. Stage it in the Workshop. A conflicting hand edit blocks a stale save.
- Discover the existing path format through `lights plugin schema glass/1`. The new `lights glass` commands edit a pack into a fresh file and render magnified proofs.

## 2.6 · 19 December 2026 · Special delivery

[![Santa flies over the village in a three-frame strip](Cards/2.6.png)](Docs/Film.md)

- Play and scrub a [moving postcard](Docs/Film.md) in the Workshop. Set the start, duration, frame rate and size. Save the exact silent loop or one still picture.
- Run `lights film` to render an animated PNG or `lights filmstrip` for three frames of one simulation. The [six-second sample](Docs/midnight-mail.png) came from the real CLI.
- Inspect motion through `lights_filmstrip` on the local [MCP bridge](Docs/MCP.md). A strip clears any pending edit ticket and never supplies a new one.
- Keep renders local and bounded. No microphone, screen recording or audio engine is involved in exporting a postcard.

## 2.5 · 19 December 2026 · A book of winter

[![Six pictures from Christmas Lights and a page curling back to reveal Rowan](Cards/2.5.png)](Docs/Album.md)

- Choose a photograph from a stitched evergreen index. The newest pictures come first. Each card keeps its own caption, date and scene.
- Flip through the book with the arrow keys and save a full-resolution card or sheet with ⌘S. The pages turn using the actual card artwork. Reduce Motion skips the animation.
- Explore the [album commands](Docs/Album.md) with `lights help album`. Render past spreads and browse the index through the local MCP server.

## 2.4 · 19 December 2026 · A cardinal’s wish

[![Rowan, a crescent moon and a falling star above the snow](Cards/2.4.png)](Packs/first-wish.json)

- Paint each layer, add copies, choose a loop time and scrub the timeline in the [Paper theatre editor](Docs/Paper.md). Export just your cutouts as a new local pack.
- Try **The red visitor**, **Honey Moon** and **The First Wish**. The desktop, Workshop, CLI and passive saver use the same bounded drawing engine.
- Generate a starter with `lights plugin new paper/1 my-kite NEW.json`. Inspect the schema or sample a pose. The optional [authoring library](Agents/paper.mjs) and [example program](Agents/first-wish.mjs) generate data. The app never executes them.
- Inspect, export, replace or restore [local packs](Docs/Packs.md). File revisions include whitespace changes and the last six versions stay available. Applying a scene is a separate decision.
- Keep valid large drawings editable by using compact JSON when pretty printing would exceed the 64 KiB file limit.

## 2.3 · 19 December 2026 · Midnight on Bell Street

[![Santa and three reindeer over Bell Street](Cards/2.3.png)](Packs/midnight-mail.json)

- Build [Bell Street](Docs/BellStreet.md) with up to 24 cottages, a clock tower, chimney smoke and walkers who leave boot prints in the drifts. Try shoveling under a foundation.
- Change the reindeer team, direction, flight timing, altitude, starlight and sleigh paint. The reins follow the team’s motion. Set the initial wait to zero for a surprise.
- Try **North Pole** to put the whole scene together. Built-in packs switch off unrelated foreground layers, so changing back to Candlelight leaves a quiet strand.
- Applying the sound switch now updates the audio graph immediately. The companion saver keeps the new scenes silent and passive.

## 2.2 · 19 December 2026 · A seat by the fire

[![Hickory House, with glowing logs, a draped strand and four stockings](Cards/2.2.png)](Packs/hickory-house.json)

- Stoke a [corner hearth](Docs/Hearth.md) with Shift or the Workshop button. Heat rises and cools, sparks fly and light spills onto the bricks.
- Choose the corner, fuel, draft, flame color, stockings, garland and mantel lights. An optional synthesized crackle responds to stirring. It starts off. All previews and the saver stay silent.
- Connect an agent to the [built-in MCP server](Docs/MCP.md) over local pipes. Browse the album, inspect the appearance and render PNG previews. Optional writes use a five-minute ticket for a particular edit, revision and process.
- Copy a ready-to-merge JSON entry with `lights mcp config`. The app never changes another client’s configuration.

## 2.1 · 19 December 2026 · First tracks at Fir Run

[![First tracks at Fir Run](Cards/2.1.png)](Packs/fir-run.json)

- Seed a ridge with actual snow grains. Iced firs grow over the bank and tiny skiers and sledders push powder into ridges as they pass.
- Try the plow and snowmaker alongside four familiar tools. Each has a custom cursor in the Workshop and an indicator at the desktop pointer.
- Tune gravity, drag, settling, cohesion, bounce, gusts and flutter. The [Fir Run guide](Docs/FirRun.md) covers the new tools and settings.
- Check the installed bundles and settings with `lights doctor`. The installer preserves a conflicting CLI name and avoids accidental downgrades.

## 2.0 · 19 December 2026 · A workshop for the tree

[![A workshop for the tree](Cards/2.0.png)](Packs/peppermint-sky.json)

- Try a pack, fine-tune its settings, apply it or undo it in a native Workshop.
- Draw a glass outline from lines, quadratic and cubic curves. Blend up to 24 colors. Change the heat and cooling constants or try Chase, Tide, Duet and Sparkle.
- Use 42 settings from a local CLI with JSON schemas and errors, presets, import/export, dry runs, render-only previews, revision checks and a 20-snapshot history.
- Browse the cards in Album. Take a scene straight from the card to a live preview.
- Share one renderer across app, saver and preview. The display-linked saver follows appearance settings without pointer tools.

## 1.6 · 18 December 2026 · Snow day, on demand

![The original strand](Cards/1.6.png)

The recovered app added the Start Screen Saver button. The passive companion at recovery was 1.2 with display-linked snow. This retrospective card reuses the original saver thumbnail.
