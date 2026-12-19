# What actually ran

## Run the checks

Build with `./Scripts/build.sh` and run `./Tests/run.sh`. Each run makes an isolated folder in `build/evidence/`. No access to a working profile or external service is needed.

- `--visible-fixtures` briefly shows nonactivating, click-through test panels. The Swift checks capture only windows belonging to their own process and matching the expected ID. They fall back to offscreen view caches when capture permission is unavailable. Those caches can omit AppKit materials.
- `--cadence` adds a six-second nonactivating saver preview. The original Cadence.m measures delivered frames by sampling distinct snow-field pixels from its own window. It never stores those frames or requests permission. It reports callbacks only when visual measurement is unavailable.
- The native controls are driven by AppKit target/action and performClick with fixture settings. No global pointer events are posted. The Start Screen Saver test intercepts the launch and verifies its target. It never starts the system engine.
- `Tests/cli.py` invokes the actual executable through the installed link. It checks both successful and rejected operations. `Diagnostics/SaverCheck.m` loads the installed fixture bundle in a real ScreenSaverView, observes live snow paths, changes settings by CLI and exercises stop, restart and resize.

## 2.0 · 19 December 2026

On arm64 macOS 15.7.7 with Swift 6.2.3, the optimized universal build passed the recovered regression suite, six isolated panel captures, native controls, hidden overlay, Workshop preview, pack installation, Apply, Undo, stale-edit conflict, restart, card dismissal, update and album navigation. The close control was fixed and visibly checked after the first run.

120 CLI invocations plus four simultaneous writers passed. Exactly one writer using the same old revision succeeded. All four sampled packs rendered distinct PNGs. Both cards exported at 1360 × 1008. A fixture installation, repeated update and installer rollback preserved the settings export byte-for-byte. The loaded saver changed snow, edge and sky settings during playback.

At 980 × 610 points with density 2.5 and wind −11, the six-second saver preview recorded 60.0 display-link callbacks/s and **59.2 distinct snow frames/s** (356 presented samples, p95 26.8 ms, two gaps of at least 30 ms). The 30 Hz timer is a watchdog. The recovered 1.2 baseline measured 59.9 distinct frames/s over five seconds with different settings.

The Intel slice was built and verified, not run. This does not verify a full-screen login or lock host, host sandbox access, an actual physical menu-bar click, another Mac, notarization or Gatekeeper acceptance. No system protection was disabled.
