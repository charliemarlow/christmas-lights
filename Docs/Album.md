# One more page for the album

[![A Christmas album with six photographs and a card mid-turn](../Cards/2.5.png)](../CHANGELOG.md)

Click the tree next to the candy-cane switch, then **Album**. The newest card is at the back of the book. Use **Earlier** and **Later**, the arrow keys or the system’s horizontal swipe gesture. macOS Reduce Motion skips the fold.

**Index** (⌘I) opens the page that contains the current card. The newest six pictures come first. Choose any photograph to read its story. Use **Card** or Escape to go back without changing the selection. Each tile gives its name, date and version to accessibility clients. **Save…** (⌘S) writes the visible card or sheet at double resolution. Choose a fresh filename. The writer refuses to replace an existing file.

Choose **Try this scene** to carry a card’s pack into the Workshop. The first historical card has no pack. The Workshop takes over for editing. Your desktop stays the same until you click **Apply**.

A release announcement has **Dismiss** and **Open Christmas album** controls. It expires on its own. Use **Workshop → New release cards** or the CLI’s `showCards` switch to turn future announcements off. `cardSeconds` sets a display time from 5 to 90 seconds. The album stays available either way.

## Local exports

```bash
lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
folder="$(mktemp -d)"
"$lights" album list
"$lights" album card 2.3 "$folder/mail.png"
"$lights" album sheet "$folder/index.png" --page 1
"$lights" album spread 2.4 "$folder/book.png"
```

The list returns dated cards in release order, page count and page size. A sheet returns the pictured versions from newest to earliest, starting with page 1. Single cards and sheets are 1360 × 1008 pixels. A 1208 × 532 spread shows the newest index page **as of** the supplied version beside the last card turning into view. The very first version has a single flat card on the right.

The [MCP bridge](MCP.md) accepts `lights_album({})` for the list, `{"version":"2.3"}` for one card, or `{"page":1}` for a sheet. It returns pictures as PNG blocks. File destinations stay under local CLI or app control.

## Make a new entry

1. Use the same release version and build number in both product Info.plists. Add a dated entry to `Album/Entries.json` with a short title, a two-line note, a caption and optionally a bundled pack ID.
2. Add the photo command to `Scripts/photos.sh`. For a scene, use `shot VERSION PACK SECONDS` with optional setting overrides. For an album spread, use the previous version. Avoid including a card in its own photograph.
3. Run `./Scripts/build.sh --fast`, then `./Scripts/photos.sh dev`. Only missing pictures are generated. Every historical image stays fixed when the scene changes.
4. Run `./Scripts/build.sh` to embed the album. Render the release card with the new bundle’s `lights album card VERSION Cards/VERSION.png`. Review the picture, caption, title and line wrapping at actual size and add the written notes to the [changelog](../CHANGELOG.md).
5. Exercise `./Tests/run.sh --visible-fixtures --behind` in a suitable graphical test session. See [the test log](Tests.md) for coverage. The packager compares the card in the repository with a fresh export.
