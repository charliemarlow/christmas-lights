# Workshop log

Each new release gets a card, source tag, test record and installable archive. The repository is private. Never commit personal preferences, machine-specific logs or signing material.

## 2026-12-19 · Recovery

- Recovered the installed universal app 1.6 (17), saver 1.2 (3), their embedded sources, icon, preview thumbnail and Cadence.m.
- Copied the original bundles and preferences into a separate, private rollback directory. Confirmed byte-for-byte file equality and strict signature verification for the copies.
- No changes to system idle, sleep, lock or login items. Test the actual saver only in its own nonactivating preview window.

## Next up

1. Build the recovered universal targets and run the original tests.
2. Add one settings engine for agents, app and saver. Ship safe previews, packs, a native workshop and an illustrated album.
3. Bring the snow to life. Check pointer tools, drifting and real frame delivery.
4. Add a village, simulated fire, sound opt-in, surprise flights and new pack recipes.
5. Finish distribution and verify a local agent integration.

### Baseline verified · Dec 19

- Swift 6.2.3 on arm64 macOS 15.7.7. Built both architectures from installed source using Scripts/build.sh. Ad-hoc signatures verified. The Intel slices were built, not executed.
- Original self-test passed including 16 edge masks, cord motion, thermal timing, drift and all four working snow tools. The actual Start Screen Saver control was exercised with the engine launch intercepted.
- Rebuilt Cadence.m loaded the rebuilt 1.2 module in its own 980 × 610 preview window. Five-second sample gave 60.0 display callbacks/s and 59.9 distinct presented frames/s (300 samples, p95 24.4 ms, one gap ≥30 ms). Never launched the lock-screen host.
