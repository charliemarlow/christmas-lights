Christmas Lights frame cadence
==============================
In Terminal:
  "$HOME/Applications/Christmas Lights Diagnostics/Measure Snow" "$HOME/Library/Screen Savers/Christmas Lights.saver" 8

The harness opens its own nonactivating, self-closing preview window with the installed .saver bundle and its current settings. Turn Snow on before testing visible flake movement. It measures ScreenSaverView scheduling, display-link cadence (if present), and distinct snow-field pixels using timestamps from the window capture. It captures only its own window, never stores any pixels or audio, and requests no extra permissions. If permission isn't available, only callback measurements are reported. This tests a live visible preview, not the lock-screen host.

Source: Cadence.m. Rebuild with Xcode tools:
  clang -O -fobjc-arc -mmacosx-version-min=14.2 Cadence.m -framework AppKit -framework ScreenSaver -framework QuartzCore -framework ScreenCaptureKit -framework CoreMedia -framework CoreVideo -o "Measure Snow"
