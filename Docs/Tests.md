# What actually ran

## Run the checks

Build with `./Scripts/build.sh` and run `./Tests/run.sh`. Each run makes an isolated folder in `build/evidence/`. No access to a working profile or external service is needed.

- `--visible-fixtures` briefly shows nonactivating, click-through test panels. The Swift checks capture only windows belonging to their own process and matching the expected ID. They fall back to offscreen view caches when capture permission is unavailable. Those caches can omit AppKit materials.
- `--cadence` adds a nonactivating six-second saver preview followed by the eight-second Fir Run scene, six seconds at Hickory House, eight seconds at North Pole, six seconds at The First Wish and eight seconds each at Winter Gale, Sugarplum Crossing, Borealis and The Holly Line. Pass `--behind` to keep fixtures behind normal windows. The original Cadence.m measures delivered frames by sampling distinct snow-field pixels from its own window. It never stores those frames or requests permission. It reports callbacks only when visual measurement is unavailable.
- The native controls are driven by AppKit target/action and performClick with fixture settings. No global pointer events are posted. The Start Screen Saver test intercepts the launch and verifies its target. It never starts the system engine.
- `Tests/cli.py` invokes the actual executable through the installed link. It checks both successful and rejected operations. `Diagnostics/SaverCheck.m` loads the installed fixture bundle in a real ScreenSaverView, observes live snow paths, changes settings by CLI and exercises stop, restart and resize.
- `./Tests/sky-cost.sh` times the [aurora painter](Sky.md) at four sizes and loads. Its output measures drawing cost separately from the preview harness.
- `./Tests/sky-compare.sh` measures Borealis, turning only the curtains on and off in isolated fixtures. An optional absolute path to a trusted build of the saver with Borealis support adds a second comparison. Running this loads that native module in the test process. Use only local builds you trust.

## Read the test record

The [records](Checks) contain counts, timing samples and the SHA-256 digests of the tested menu executable, saver executable and album photo. Each comes from one finished run of the matching build. The release checks compare those files with the unpacked archive. No profiles, log paths or desktop images go into the record. The data describe a single machine and preview session. They make no claim about the full-screen lock host.

```bash
# Inside a reviewed, unpacked binary release
python3 Tests/receipt.py Docs/Checks/3.2.json --verify .

# From a source checkout after building both targets
./Tests/run.sh > build/my-test.log
python3 Tests/receipt.py build/my-test.log
```

The second command pair reads the fixture left by the suite. It reports zero live captures without `--visible-fixtures` and no rates without `--cadence`. Keep the raw log and test folders private. A locally recompiled binary can have a different digest. Matching the record proves the files compared are identical to the test copies. Independently establish the origin of your download and follow [the signing checklist](Distribution.md).

## 3.2 disk image · 21 December 2026

The Finder image wraps the app from the tested 3.2 ZIP. On Apple silicon running macOS 15.7.7 the [packaging check](../Scripts/disk-image.py) verified the release tag, receipt, checksum, code signatures and universal slices. It mounted the compressed volume read-only, checked the Finder icon coordinates, background alias and Applications link, copied the app with `ditto` to a fresh temporary Applications folder and ejected the image. The copied app matched the release tree. Its CLI rendered the train and reproduced the 3.2 card byte for byte.

[The disk image test](../Tests/disk-image.sh) launched the installed fixture with LaunchServices in hidden Workshop test mode. The native controls, illustrated card, album, overlays and preview passed. The CLI installed the [quiet Rowan example](../Examples/quiet-rowan.json), changed only the paper layer and rendered 96 APNG frames. The existing app and optional saver suite also passed in an isolated home, including 544 CLI checks, 71 mixer calls, 471 MCP checks, native panels, the passive saver view, update and rollback.

The original visual probe measured 59.6 distinct snow-field frames per second over 20 seconds with the new bird over The red visitor, and 57.8 over eight seconds with The Holly Line. These measurements were taken in a 980 × 610-point saver preview behind other windows. They measure delivered snow pixels. The full-screen host was never started.

The test used a local file copy and inspected Finder metadata. It did not simulate a mouse drag, accept a first-open warning or run on Intel. Gatekeeper’s execution assessment rejected the ad-hoc signature. The [installation guide](Install.md) explains the limits and the user’s first-open decision.

### Signed-out downloads and the quieter bird

Both the README’s latest link and the agent prompt’s versioned link returned the same 13,788,681-byte disk image without GitHub credentials. The signed-out HTML included the agent prompt’s copy control. The downloaded image passed the LaunchServices fixture test. The optional ZIP, source and card matched the release manifest. The ZIP installer put both verified bundles and the command shortcut in another temporary home. On a fresh mount, macOS resolved the Finder background alias and decoded the standard and Retina artwork.

[The motion check](../Tests/Rowan.m) loads the passive view in a hidden panel. It samples the actual paper layer over complete loops at 1440 × 900 points. It verifies four hops, a fully hidden return, a smaller drawing and a slower path. One comparison gave a peak horizontal speed of 770.5 points per second in the original scene and 68.6 with the add-on, averaged over short intervals of at least 150 ms. The largest horizontal steps observed were 26.6 and 2.2 points respectively. The final run using the public pack measured 27.0 and 2.1 points. These are sampled positions in the layer, separate from the compositor’s frame-delivery measurements.

Run this optional check after building 3.2 on a Mac.

```bash
work="$(mktemp -d)"
xcrun clang -O -fobjc-arc Tests/Rowan.m -framework AppKit -framework ScreenSaver -framework QuartzCore -o "$work/Rowan"
CHRISTMAS_LIGHTS_HOME="$work/fixture" "$work/Rowan" \
  "$PWD/build/release/Christmas Lights.app/Contents/MacOS/lights" \
  "$PWD/build/release/Christmas Lights.saver" "$PWD/Examples/quiet-rowan.json"
```

## 3.2 · 19 December 2026

[The fixture report](Checks/3.2.json) covers 544 CLI checks, 71 mixer calls over 145 settings, 471 MCP checks and 28 individual window captures. The Apple silicon Mac ran macOS 15.7.7. Both targets contain arm64 and x86_64 slices. Native runtime tests ran on Apple silicon. The 14-card album, new release dismissal, restart and page turns passed.

The Workshop controls brought a train to the platform, dispatched it, reversed the next run, changed car count and signal states, turned the layer off, applied a draft and undid it. Eight CLI samples matched all 32 vehicle positions and eight drive wheel angles in the live renderer. The stationary print matched the CLI PNG byte for byte. The same train covered the same distance at 30, 60 and 120 simulated updates per second, even as part of it left the picture. The actual passive saver responded to the CLI, changed directions and number of cars, handled a resize and removed the railway. A separate 4K layout check passed.

All 18 scenes from 3.1 produced byte-identical comparison stills at 536 × 264 points and 5.4 seconds. The baseline upgrade and bundle rollbacks through 2.0 and 3.1 passed. Each of the 12 previous CLI releases read a projected profile and a later restore retained the edited values. Two client SDKs in four connection modes, a Claude Code handshake, Codex CLI registration, 3,510 paper authoring checks and 48 cross-language poses passed with disposable configurations.

The Mac was locked when the first nine-scene run began and unlocked by its end. The first five samples measured 16.1–19.9 distinct frames per second. Winter Gale measured 34.8 during the transition. The subsequent samples were 59.4 for Sugarplum Crossing, 57.8 for Borealis and 58.4 for The Holly Line. With the session unlocked, the same test profile delivered 59.6 fps in 3.1 and 59.7 fps in 3.2. North Pole delivered 58.9 fps.

Winter Gale showed the most variation. In three additional unlocked pairs, both versions read the same 3.1 profile and the same copy of Measure Snow supplied the frame probe. The 3.1 readings were 51.5, 56.2, 56.8 fps (median 56.2). The 3.2 readings were 46.2, 49.0, 54.9 fps (median 49). The second pair ran in reverse order. Winter Gale leaves the railway off. These short, single-machine samples cannot establish the cause of the timing differences.

A separate seven-second comparison used the same profile and alternated the order of three builds. The packaged 3.2 renderer delivered 57.0 and 55.2 fps, 3.1 delivered 54.2 and 56.8, and a temporary native build with the hidden train view detached delivered 58.1 and 57.1. That small change was within the variation seen across the runs. The temporary build is excluded from the release.

### Unlocked follow-up

Each eight-second sample used the 3.2 companion’s 980 × 610 point preview behind normal windows. The repeat checked the slower snowstorm. The session was unlocked before and after each sample. These are distinct captured frames from the preview. No full-screen lock-screen host ran.

| Scene | Distinct frames per second |
| --- | ---: |
| Test snow | 59.2 |
| Fir Run | 59.3 |
| Hickory House | 58.9 |
| North Pole | 59.9 |
| The First Wish | 56.3 |
| Winter Gale | 47.3 |
| Sugarplum Crossing | 49.3 |
| Borealis | 54.3 |
| The Holly Line | 52.9 |
| Winter Gale repeat | 44.7 |

Run `./Tests/preview-tour.sh` for all nine scenes or pass individual pack IDs such as `holly-line winter-gale`. The preview needs screen capture access to measure delivered frames. It requests no permissions and saves no video.

## 3.1 · 19 December 2026

The universal build on Apple silicon and macOS 15.7.7 passed 480 CLI checks, 71 mixer calls across 127 layer settings, 450 MCP checks, 26 isolated window captures and 13 cards on three index pages. The two real SDKs, Claude Code handshake and Codex CLI registration were checked in temporary client configurations, along with 3,510 paper authoring assertions and 48 cross-language poses.

[Sky tests](Sky.md) exercised all 20 controls, six distinct phases, seeded repeatability, zero glow, pause, a timed shooting star, a manual wish, the six-star cap and removal. Live and on-demand stills matched byte for byte. A 504 × 262 test scene yielded 92,578 lit aurora pixels and zero isolated holes between lit neighbours. Desktop sky opacity stayed at zero until manually set in the fixture. The real saver ignored that opacity and showed moving curtains and a shooting star. Resizing rebuilt the bounded surface. Disabling the sky released it. The Workshop applied the fixture change and undid it. A mid-draw switch-off discarded the in-flight image. The real saver rendered a new sky after resize.

On the same Mac, `./Tests/sky-cost.sh` measured 60 timed draws after four warm-up frames per case. With two ribbons, medians were 3.50 ms at 604 × 266, 5.05 ms at 980 × 610 and 4.91 ms at 3840 × 2160. Four ribbons at 3840 × 2160 took 9.11 ms at the median and 9.21 ms at the 95th percentile. All four sets contained 64 distinct images. These numbers measure the shared painter, excluding display. The large scenes use a 1080 × 390 working raster.

The guide produced the exact album photo and a 30-frame, three-second APNG. All 16 packs from 3.0 rendered byte-identically at 536 × 264 and 5.4 seconds. The 3.0 source ZIP rebuilt and passed its tests with matching card bytes and five matching schemas. Eleven earlier readers accepted projected profiles, rendered and made edits with their real CLI links. The installer upgraded and rolled back the recovered app and saver, 2.0 and 3.0. The latter two also presented their earlier previews and recovered the original 3.1 settings file byte for byte.

The Mac reported an already locked session. Distinct delivered preview rates were 17.1 fps (test snow), 17.7 (Fir Run), 18.9 (Hickory House), 16.6 (North Pole), 20.2 (The First Wish), 18.3 (Winter Gale), 17.0 (Sugarplum Crossing) and 16.3 (Borealis). Display-link callbacks ran at 60 Hz. On common settings, 3.0 delivered 17.0 fps and 3.1 delivered 18.6 fps. The separate North Pole run delivered 17.0 fps. Repeat in an unlocked session. These tests never launch the full-screen lock host.

The first 3.1 candidate drew each aurora on the display thread. Borealis delivered 14.8 fps and a pair of repeats measured 14.2 and 14.1 fps. After moving live drawing onto a single worker per view, the on-off-off-on test measured 16.0, 16.5, 16.8 and 17.0 fps. Holding the scene fixed and alternating the original and final 3.1 builds gave 14.9 and 14.4 fps for the original versus 16.6 and 17.5 fps for the final. These are two samples per condition under a locked session. They do not establish normal desktop or lock-screen performance.

## 3.0 · 19 December 2026

The universal build on Apple silicon and macOS 15.7.7 passed 422 general CLI process checks, 71 [mixer commands](Mixer.md), 425 MCP checks, 24 isolated window captures and all 12 cards. The two official MCP SDKs exercised mixed images, application and undo in four modes. Actual Claude Code handshake and Codex CLI registration passed in disposable homes. The authoring suite passed 3,510 checks and 48 cross-language pose comparisons.

The real Workshop picker loaded six source packs. The checks switched the glass, removed only the riders, cleared overrides, exported a recipe and a standalone pack, installed that pack and reopened the recipe. After an edit on disk, the UI refused to stage or save an unreviewed change. The test refreshed it, removed a source, replaced the missing layer, staged the repaired mix, pressed Apply and used Undo. Fixture URLs went to the normal import and export code. The system file chooser stayed closed. The passive saver rendered moving weather and a sleigh over the village without showing controls.

The CLI rejected 17 invalid documents plus missing sources, stale revisions, oversized files, links and output collisions. Its recipe, compiled pack and direct file preview produced byte-identical stills. The guide reproduced the card photo in a fresh profile. MCP rejected an edit after removal of the source in both single-pack and layered previews. All 15 earlier scenes matched 2.9 pixel for pixel in 536 × 264 previews at 5.4 seconds. The released 2.9 source ZIP rebuilt with the same card, four schemas and a passing fixture suite.

Ten previous app versions accepted compatible profiles through their own CLIs. The recovered 1.6 pair, 2.0 and 2.9 passed upgrade and rollback. Both 2.x packages rendered the older profiles, then the new version reinstalled and recovered the original bytes.

The Mac reported an already locked session. Distinct delivered preview rates were 17.8 fps (test snow), 17.5 (Fir Run), 20.0 (Hickory House), 16.8 (North Pole), 19.1 (The First Wish), 17.2 (Winter Gale) and 16.9 (Sugarplum Crossing). Display-link callbacks ran at 60 Hz. On matching settings the 2.9 and 3.0 previews delivered 17.8 and 18.2 fps respectively. The separate North Pole comparison measured 15.9 fps. Repeat in an unlocked session. These tests never launch the full-screen lock host.

## 2.9 · 19 December 2026

On the Apple silicon Mac running macOS 15.7.7 the final universal build passed 419 CLI process checks, 344 MCP checks, 22 isolated native window captures and all 11 album cards. Both MCP SDKs exercised the version comparison, preview, apply and undo in four modes. The local Claude Code and Codex CLI registration checks, 3,510 authoring assertions and 48 paper pose comparisons passed.

The native Keepsake Box saved a draft as a local preset, rejected a duplicate name and a changed preset, produced two different version pairs, exported a photograph and a shareable pack, installed that pack and passed stage, Apply and Undo. Checks covered power, sound, tool selection, brush size, force, push radius and delay. The fixture supplied output URLs to the real writers, leaving the system save dialog alone. The [guide example](Keepsakes.md) reproduced the released photograph. The MCP pair returned no ticket, invalidated prior tickets and excluded interaction settings.

Nine verified earlier releases (2.0 through 2.8) opened and rendered the projected profiles through their own CLI links. The first draft of this test inadvertently launched the older 2.0 menu executable with a temporary profile. It timed out and exited. We checked the installed app and unchanged preference hashes, added a CLI-only guard and reran the matrix. Conversions through 2.7 restored hand-formatted originals byte for byte, including unsupported tools. A second pass retained a real change to wind from each older CLI. Version 2.8 needed no conversion. Other tests covered stale revisions, damaged and linked backups, consent before restoring enabled sound, invalid profiles and profile-free comparisons.

The installer upgraded and restored the recovered pair, 2.0 and 2.8. Both 2.x cases also installed the newer profile, reverted the two bundles in an isolated home, rendered with the earlier version, reinstalled and recovered the newer bytes. The standalone 2.8 source archive rebuilt in a fresh directory with the same card, four schemas and a passing fixture suite.

The Mac reported an already locked session. Distinct delivered preview rates were 16.9 fps (test snow), 16.3 (Fir Run), 18.8 (Hickory House), 17.0 (North Pole), 18.7 (The First Wish) and 17.6 (Winter Gale). Display-link callbacks ran at 60 Hz. On matching settings the 2.8 and 2.9 previews delivered 16.0 and 20.2 fps respectively. The separate North Pole comparison measured 16.3 fps. Repeat in an unlocked session. These tests never launch the full-screen lock host.

## 2.8 · 19 December 2026

The universal build on an Apple silicon Mac with macOS 15.7.7 passed 379 CLI process checks, four simultaneous settings writers, four pack editors, 305 MCP checks, 16 distinct pack renders (15 bundled and one installed), ten album cards and 20 isolated window captures.

The Workshop caught 83 flakes, shook 83 free and exercised the heat lamp, blower, capacity and enable controls. In Winter Gale, 119 catches and 83 releases accompanied 596 lifted grains. A separate test filled all 1,800 airborne slots and queued 48 deposits. Opening 11 slots released exactly 11 grains. The remaining 37 came free when slots reopened. A strong westward wind lifted 916 grains without changing combined ground and airborne mass at takeoff. The real, invisible companion preview showed loaded branches and moving crystal paths, rebuilt after resizing and cleared all three weather effects on switching to Fir Run.

The [weather tutorial](Weather.md) recreated the two published PNGs byte for byte and generated a three-frame contact sheet without writing settings. The standalone 2.7 source archive rebuilt and passed the fixture suite with identical card bytes and four schemas.

Every one of the 13 packs bundled in 2.7 reproduced byte-identical frames in 2.8 at 536 × 264 after 5.4 seconds from isolated defaults. The upgrade, exact rollback and reinstall checks passed from both the recovered 1.6 pair and 2.7. Both MCP SDKs passed in four modes. Local Claude Code and Codex CLI registration, 3,510 paper authoring checks and 48 cross-language pose comparisons passed.

The Mac reported an already locked session. Distinct delivered preview rates were 17.7 fps (test snow), 16.5 (Fir Run), 18.7 (Hickory House), 15.8 (North Pole), 19.3 (The First Wish) and 18.7 (Winter Gale). Display-link callbacks ran at 60 Hz. Identical settings gave 16.7 fps in 2.7 and 19.1 in 2.8. Repeat in an unlocked session. These tests never launch the full-screen lock host.

## 2.7 · 19 December 2026

On the Apple silicon test Mac with macOS 15.7.7 the universal app passed 344 CLI process checks, four simultaneous setting writers, four pack editors, 290 MCP checks, 14 distinct pack renders, nine album cards and 17 isolated native window captures.

Ten glass starters produced ten different proofs. All 1,575 samples along original lines, quadratics and cubics agreed with their subdivided results. The native editor took local AppKit pointer and keyboard events. It passed a snapped drag with one-step undo and redo, Shift-arrow, coordinate bounds, double-click subdivision, degree changes, deletion, reflection, palette and slider edits, pack export and reinstall, preview, Apply and stale-edit rejection. The color well received an action in the fixture. The tests used the production file writer with a temporary path. They left the global cursor, system color picker and system save dialog alone.

Peppermint Sky, Candlelight and Polar Post rendered byte-identical PNGs before and after extracting the shared bulb renderer in a 480 × 244 preview at 2.5 seconds with snowfall disabled. The running passive ScreenSaverView produced different pixels after clearing just the glass path, then identical pixels after restoring the design. The [glass tutorial](Glass.md) also ran with a disposable profile.

The standalone 2.6 source archive rebuilt cleanly, passed its native and command tests and reproduced the released card and the three then-current schemas.

Upgrade and exact rollback from the original pair and from 2.6 passed, along with both MCP SDKs in four modes, the local Claude Code and Codex CLI registration checks, 3,510 authoring checks and 48 paper pose comparisons.

The Mac reported an already locked session. Distinct delivered preview rates were 17.1 fps (test snow), 16.8 (Fir Run), 19.4 (Hickory House), 16.5 (North Pole) and 21.3 (The First Wish). Display-link callbacks ran at 60 Hz. A comparison on identical settings recorded 19.5 fps on 2.6 and 18.8 on 2.7. Repeat in an unlocked session. These tests never launch the full-screen lock host.

## 2.6 · 19 December 2026

The arm64 Mac on macOS 15.7.7 passed 288 CLI subprocess checks plus four concurrent settings editors and four pack editors, 279 MCP checks, eight Christmas cards, two index pages, 12 distinct scene renders and 15 isolated window captures. Both official SDKs requested filmstrips across four negotiation modes. Temporary Claude Code and Codex CLI registrations, the installed passive saver, the recovered baseline and 2.5 upgrade and rollback checks all passed.

The Workshop opened the native Postcard panel, rejected an oversized clip and launched the real bundled CLI. The test stopped one job, checked temporary-folder removal, rendered again with a new start, length, frame rate and size, then played and paused a 30-frame movie. It picked frame 16, compared both saved files with the preview, checked six distinct decoded frames and attempted an output collision. It also checked the worker’s temporary scene for unrelated preferences. The native save writer was called with a temporary filename. The system file picker was left closed.

An independent Python reader checked chunk sizes, sequence numbers, CRCs, frame counts, infinite-loop flags, timing and decompression of the real PNG streams, including the [six-second example](midnight-mail.png). Initial 15 fps encoding lost a fraction of a millisecond per frame. The shipped version distributes rounding and the tests check total duration within 2 ms. Pack, preset and file inputs, frame and pixel limits, malformed arguments, stale tickets and profile isolation all ran against the executable.

A separate clean rebuild of the 2.5 source ZIP passed the native suite, all three schema comparisons, the pose checks and a byte-for-byte card comparison.

The Mac reported an already locked session. Distinct delivered preview rates were 18.5 fps (test snow), 18.2 (Fir Run), 18.1 (Hickory House), 17.3 (North Pole) and 18.2 (The First Wish). Display-link callbacks ran at 60 Hz. The matched comparison measured 18.1 fps for 2.5 and 21.0 for 2.6. The saver source is unchanged apart from its version metadata. Repeat in an unlocked session. These tests never launch the full-screen lock host.

## 2.5 · 19 December 2026

On Apple silicon running macOS 15.7.7, the universal build passed 261 CLI subprocess checks, four concurrent settings writers, four competing pack writers, 226 MCP checks, seven full-size card renders, two index pages and 14 isolated window captures. The test traversed every card in both orders, hit-tested all seven buttons, clicked the first card, delivered arrow and Escape events to the panel, saved both kinds of page and verified that existing output files stayed intact.

An early test exposed an exception in the system page-curl filter. The shipped renderer uses Core Graphics. Five fold positions produced five distinct images, a reverse turn ran to completion, and the native index, center fold and card were visually reviewed. The save tests called the production writer with a temporary destination. The system file picker, physical trackpad gesture and a manual VoiceOver session remain untested.

The 2.4 source archive also rebuilt without Git metadata in a clean folder. Its native suite passed, all three schemas and the released card matched byte for byte, and 48 paper poses agreed with the separate authoring library.

Both official MCP SDKs returned the index image across four negotiation modes. A temporary Claude Code registration and handshake, temporary Codex CLI registration and lookup, 3,510 authoring checks and all 48 native pose comparisons passed. Both the recovered installation and the 2.4 package passed upgrade and exact bundle rollback tests. The passive companion’s source is unchanged in this release apart from version metadata.

With the Mac already reporting a locked session, five isolated behind-window previews delivered 17.4, 16.7, 18.9, 17.0 and 21.2 distinct fps respectively for test snow, Fir Run, Hickory House, North Pole and The First Wish. The display-link callbacks still ran at 60 Hz. A separate matched comparison with identical settings gave 17.0 fps on 2.4 and 17.7 on 2.5. Retest in an unlocked session. These tests never start the full-screen lock host.

## 2.4 · 19 December 2026

On arm64 macOS 15.7.7, the universal build passed 247 CLI subprocess checks, four competing settings writers, four pack writers, 192 native MCP checks, 12 distinct pack renders (including the local example), six album cards and 11 isolated captures. Commands ran through the installer’s actual shortcut inside a temporary home. The signed app hosted the native controls. The companion was loaded as a real ScreenSaverView.

The new editor test exercised the time slider, size, duration, copy count, selected paint layer, color well, snow anchor and easing. It used the production writer directly for the chosen temporary file, avoiding a system save dialog. It reinstalled that pack, tested Apply and rejected a stale edit. An installed pack update preserved the exact original bytes, capped recovery at six snapshots and left the active look alone. Bad plugin payloads, a 384-segment design, compact exports and history restoration all ran against the actual CLI.

The [optional authoring tests](Paper.md) made 3,510 checks including 34 invalid examples. The native CLI rejected another set of 29 invalid documents. Swift agreed with the JavaScript library on 48 sampled poses. The generated First Wish data matched the bundled file byte for byte. Both introductory command sequences ran with temporary profiles.

The companion animated the actual sprites, reloaded a second plugin by CLI and released the old layers. The original bundles and the 2.3 archive both passed update and rollback tests. The installed 2.3 menu app and saver were also checked separately on the original Mac.

The five background previews captured 17.4 distinct fps for test snow, 16.2 for Fir Run, 19.4 for Hickory House, 17.8 for North Pole and 18.8 for The First Wish. The Mac reported an already locked session. The display link ticked at 60 Hz. An unlocked visual retest is still needed. The lock-screen host was never invoked by these tests.

## 2.3 · 19 December 2026

The arm64 test Mac ran the optimized universal app and saver with temporary preferences. All 153 CLI process checks, four simultaneous editors, nine distinct renders (including the local pack), five cards and nine live panel captures passed. The 181 MCP checks included the combined scene and rejected out-of-range walker counts. Both official SDKs, a Claude Code handshake and Codex CLI registration passed with isolated configurations.

The Workshop and desktop code exercised settling foundations, boot prints, flickering window lights, walkers, both travel directions, scheduled and immediate flybys, moving reins, starlight removal and a switch from North Pole to Candlelight. The loaded companion showed motion in both teams and walkers, resized cleanly and removed the scene on a CLI edit. The test runs the saver’s own view behind ordinary windows or in an invisible panel. It never starts the lock-screen host.

`Tests/upgrade.sh` checked the recovered bundles and the 2.2 archive. The older CLI wrote the test settings and read them after the restore. The actual Mac had also received 2.2, matching the package with its live menu-bar process and unchanged preference checks.

**Frame delivery needs a follow-up in an unlocked session.** The display link called back at 60 Hz, but the private preview yielded 17.7 distinct fps for test snow, 16.4 for Fir Run, 19.3 for Hickory House and 16.2 for North Pole. The session reported locked during this test. `./Tests/compare.sh /absolute/path/to/extracted/Christmas-Lights-2.2` repeated a common profile. Version 2.2 measured 17.3 and 2.3 measured 18.4 fps, with North Pole at 16.7. An earlier comparison saw 17.7 on both. These are observed capture rates. They do not establish full-screen performance or identify the cause of the lower readings.

## 2.2 · 19 December 2026

On arm64 macOS 15.7.7, the optimized universal build passed 126 CLI subprocess checks plus four concurrent editors, six distinct pack renders, four card exports, seven live panel captures, the native controls, album and original regressions. The fixture installer upgraded the recovered app and saver, restored their exact files, reinstalled and handled both an occupied shortcut and an app-only installation.

Hickory House burned steadily at 30 and 60 updates per second. Stirring raised mean firelight from 0.567 to 0.716. The Workshop poker and desktop Shift interaction worked with snow disabled. The real sound checkbox controlled the saved preference, powered audio graph and offline PCM output. Disabling it returned the mixer to silence. Speaker playback was intentionally omitted. The loaded saver showed a moving fire with no interactive poker or sound.

The installed command passed 170 MCP checks over stdio. The official TypeScript SDK 1.32.3 and client 2.6.0 tested tool listings, inspection, PNGs, applying an edit and undo. The latter ran with initialization, discovery and automatic negotiation. Disposable client homes confirmed a Claude Code 2.1.92 handshake and Codex CLI 0.166.0 registration and argument retrieval. We did not drive a model conversation, the ChatGPT desktop UI, or Grok. Personal client configurations stayed untouched.

The [frame probe](../Diagnostics/Cadence.m) sampled its own preview behind ordinary windows. It delivered 58.5 distinct snow frames per second with the test settings, 58.0 at Fir Run and 58.4 at Hickory House. These figures describe preview windows only. The full-screen system host remained closed.

## 2.1 · 19 December 2026

The arm64 Mac ran the optimized universal app and saver in temporary homes. The suite passed 123 CLI subprocess checks, four concurrent editors, five distinct pack renders, three card exports, native controls, Workshop conflicts and live reload. It also exercised the loaded passive saver, the private installation report and installer rollback.

The production overlay consumed fixture coordinates for all six tools through the same desktop update function used by the menu app. Shift gating, cursor images, the off switch, snow mass transfer, growing trees, carving, trails, bank clearing and live palette changes passed. The checks use AppKit control actions, never synthetic system-wide input.

Six click-through AppKit panel captures passed. The first run around a machine disconnect yielded only 17.1 distinct snow frames/s and a shortened 17.8 fps landscape sample, despite 60 display-link callbacks/s. Repeating at 980 × 610 with the packaged saver in a complete session measured **59.0 distinct frames/s** for snow (6 seconds, 354 samples, p95 21.4 ms) and **59.4** for Fir Run (8 seconds, 475 samples, p95 26.2 ms, no 30 ms gaps). A second, matched pass with a profile created by the earlier CLI measured 59.8 fps for 2.0, 58.8 for 2.1 and 57.6 for Fir Run. This measures only the standalone preview. The lock-screen host was never launched.

`./Tests/upgrade.sh` with the actual rebuilt 1.6 app and 1.2 saver proved the upgrade, byte-for-byte bundle restore, reinstall, app-only path and occupied shortcut handling in a temporary home. For a previous release elsewhere, pass its directory as the first argument. The earlier 2.0 release was also installed on the original Mac. Its running accessory app, installed artifacts and unchanged preference checks were verified separately.

## 2.0 · 19 December 2026

On arm64 macOS 15.7.7 with Swift 6.2.3, the optimized universal build passed the recovered regression suite, six isolated panel captures, native controls, hidden overlay, Workshop preview, pack installation, Apply, Undo, stale-edit conflict, restart, card dismissal, update and album navigation. The close control was fixed and visibly checked after the first run.

120 CLI invocations plus four simultaneous writers passed. Exactly one writer using the same old revision succeeded. All four sampled packs rendered distinct PNGs. Both cards exported at 1360 × 1008. A fixture installation, repeated update and installer rollback preserved the settings export byte-for-byte. The loaded saver changed snow, edge and sky settings during playback.

At 980 × 610 points with density 2.5 and wind −11, the six-second saver preview recorded 60.0 display-link callbacks/s and **59.2 distinct snow frames/s** (356 presented samples, p95 26.8 ms, two gaps of at least 30 ms). The 30 Hz timer is a watchdog. The recovered 1.2 baseline measured 59.9 distinct frames/s over five seconds with different settings.

The Intel slice was built and verified, not run. This does not verify a full-screen login or lock host, host sandbox access, an actual physical menu-bar click, another Mac, notarization or Gatekeeper acceptance. No system protection was disabled.
