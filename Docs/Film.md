# Postcards that move

[![Santa flies over Bell Street in a six-second moving postcard](midnight-mail.png)](midnight-mail.png)

Open the picture in a viewer that supports animated PNG. A viewer that only understands still PNGs may show just the first frame. The [three-frame strip](../Cards/2.6.png) works as a still picture too.

## Make one

1. Open the Workshop and try **Midnight Mail**. Click **Postcard…**. Nothing is applied to the desktop.
2. Choose the start time, length, frame rate and size. Try starting at 6 seconds to catch the sleigh. Click **Make preview**. The first picture comes from the Workshop. The rendered loop starts from a fresh copy of that scene, so moving snow and surprise flights can vary.
3. Click **Pause** or drag the timeline to choose the moment you like. **Save frame…** keeps that single picture. **Save loop…** (⌘S) writes the exact animated PNG you just previewed. Choose a new filename for each one.
4. The **Stop** button cancels an in-progress render. Changing the size or timing disables both save actions until a new preview is ready. With Reduce Motion enabled you can start playback yourself.

![The native sheet paused at frame 16 of 30](postcard-studio.png)

A loop repeats from the beginning. The first and last frames can be different. This is a silent, local rendering of your scene. It never records windows, keys, microphone input or system audio. A child process runs the bundled CLI in a private temporary directory with the appearance settings and power state. The app removes that directory when the process finishes or is cancelled normally. The app never sends the result to anyone.

## From the command line

```bash
lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
folder="$(mktemp -d)"
"$lights" film "$folder/sleigh.png" --pack midnight-mail --at 4 --duration 6 --width 320 --height 180 --fps 8
"$lights" filmstrip "$folder/triptych.png" --pack midnight-mail --at 4 --duration 6
"$lights" film "$folder/paper.png" --pack first-wish --at 1.5 --duration 2 --fps 15 --width 416 --height 216 snowWind 18
```

Choose one of `--pack ID`, `--file FILE` or `--preset ID`, or leave out the source to use the current look. Valid setting overrides can follow. The same profile and pack checks apply as for `lights preview`. No export changes the settings or replaces an existing file.

| Option | Default | Range |
| --- | --- | --- |
| `--at` | 3 seconds | 0–30 seconds, including fractions |
| `--duration` | 3 seconds | 1–8 whole seconds |
| `--fps` | 12 | 6–30 whole frames per second |
| `--width` | 480 | 260–1024 pixels |
| `--height` | 270 | 160–624 pixels |

A film has at most 120 frames and at most 40 million total pixels. Acceptable sizes depend on the duration and frame rate. `film_budget` means the total is too large. For a smaller file, reduce dimensions or duration first. A full-color animation can take several megabytes.

A filmstrip takes only the start and duration options. It draws the start, midpoint and endpoint of one simulation at a fixed 380 × 340 stage size in a 1208 × 532 print. The last sample sits exactly at the end of the interval. A movie with the same duration ends one frame earlier, then loops. The strip and the movie start independent simulations.

The [MCP bridge](MCP.md) returns a PNG from `lights_filmstrip`. For example, send `{"pack":"midnight-mail","seconds":4,"duration":6}`. The result includes the three timestamps. The server limits the start to 20 seconds. Requesting a strip clears any pending edit ticket. For an edit, use a new `lights_preview` and confirm its proposed settings first.

## Inside the renderer

One hidden stage advances in steps of at most 1/60 second. The CLI passes the frames to [Apple Image I/O](https://developer.apple.com/documentation/imageio/cgimagedestination) and supplies [APNG timing](https://developer.apple.com/documentation/imageio/kcgimagepropertyapngunclampeddelaytime) for each one. Integer millisecond delays are distributed through the sequence to avoid clock drift. The player decodes the resulting PNG. The [tests](Tests.md) also check the APNG control records, chunk checksums, delay totals and compressed frame data using Python’s standard library.
