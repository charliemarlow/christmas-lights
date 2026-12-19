# The Keepsake Box

[![A pair of prints of North Pole, with today’s appearance and the controls from 2.1](../Album/2.9.png)](../Cards/2.9.png)

Open **Workshop → Keepsakes…**. Your unsaved draft is on the left. On the right, choose a saved preset or a version of Christmas Lights. Both pictures use the current renderer. An older version in this menu limits the settings in the right picture to those the release supported. It never launches another copy of the app.

- **Keep preview** saves the entire draft as a private local preset. “First Snow” becomes `first-snow`. The name must give 1–40 lowercase ASCII letters, digits or dashes. Choose another name for a second edition.
- **Save picture…** keeps the pair as a single 1208 × 532 PNG.
- **Save pack…** exports the appearance on the right, leaving out private controls such as fire sounds and the menu-bar power switch. Give it a new name and install it from the Workshop when you’re ready.
- **Try this look** stages the right-hand appearance in the Workshop. Your tools, sound and power choices stay in place. Press **Apply to desktop** for a live change. **Undo last edit** brings back the preceding look.

If someone edits the saved preset while the box is open, select **Refresh** and compare it again. If your current profile changes, return to the Workshop and review the latest version.

## Try a comparison from the CLI

Use new output paths. The pack in this command starts from clean defaults. Omit `--pack` for the current profile. You can also choose `--preset ID` or `--file SETTINGS.json`.

```bash
lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
"$lights" compatibility list
"$lights" compatibility proof 2.1 comparison.png --pack north-pole
"$lights" compatibility inspect 2.0 --pack winter-gale
"$lights" compatibility export 2.0 older-settings.json --pack winter-gale
```

`compatibility inspect` lists omitted fields, nondefault omissions and replacement values. For example, 2.0 cannot read Plow or Snowmaker, so the projected profile selects None for either. An exported settings file contains personal controls. For a pack you plan to share, use the Keepsake Box.

The local [MCP server](MCP.md) accepts `lights_compatibility` with `{"version":"2.1","pack":"north-pole"}`. It compares appearance fields only. Like other MCP previews, the pack is applied over the current look. This tool invalidates any pending edit ticket. It never writes a file, prepares a rollback or changes a setting.

## Rolling back the app and saver

Moving older bundles into place keeps your settings file untouched. An older app can reject even one unfamiliar field. Follow these steps **before** the rollback if your current version is 2.9 or later. Version 1.6 uses its own legacy preferences and has no JSON interface. The conversion tool covers 2.0 and up.

1. Quit the menu app. Keep the current installer, the earlier backup folder and its version handy. Leave the saver selection and system preferences alone.
2. Run `lights inspect` locally for your revision. Treat the output as private. Follow the example for 2.0 below, substituting your version and revision. With no settings file or an already compatible one, preparation leaves everything alone and returns no backup ID.
3. Read the dry run and the list of omissions. Run the guarded preparation only if you want to proceed. It saves the exact original bytes in the user’s `Christmas Lights/Compatibility` folder under Application Support, checks the copy, then changes the active profile. Keep the returned `backup` ID. Check existing IDs with `compatibility list`.
4. Use the reviewed installer’s `--restore` option with the recognized backup directory. Include `--saver` only for a pair that includes the companion. Check the installed version before opening the app.

```bash
"$lights" inspect
"$lights" compatibility inspect 2.0
"$lights" compatibility prepare 2.0 --dry-run
"$lights" compatibility prepare 2.0 --if-match "$REV"
./install.sh --restore "$BACKUP_DIRECTORY" --saver
"$lights" --version
```

To return to the newer build, quit the older app and reinstall the newer pair from your reviewed distribution. Run its `lights inspect` to get the **new** current revision. If preparation returned an ID, use it as `BACKUP_ID`.

```bash
./install.sh --saver
"$lights" inspect
"$lights" compatibility restore "$BACKUP_ID" --dry-run
"$lights" compatibility restore "$BACKUP_ID" --if-match "$CURRENT_REV"
```

With no intervening edits, the restored file matches the original bytes, including formatting. If you changed the old file, the exact restore stops. Review `compatibility restore "$BACKUP_ID" --keep-changes --dry-run`. To keep the listed edits, use `--keep-changes --if-match "$CURRENT_REV"`. This merges the older values that differ from the projected copy and preserves the newer controls. The merged file is reformatted. Recovering an enabled fire soundtrack from a muted profile requires a separate `--allow-sound` opt-in.

Files must be regular local JSON documents of at most 64 KiB. Backups use a content-derived ID. Edited backups fail validation. There is room for 128 different compatibility copies, separate from the last 20 edits. Archive old backups outside that folder if necessary. Keep your personal copies out of the project and shared packs.

## For maintainers

Add the new version and any new keys to `Compatibility.introduced`. If the meaning or valid range of an older key changes, add an explicit conversion. For the historical tests, pass only archives you already trust. The test verifies checksums and signatures, then executes the actual earlier `lights` links with disposable profiles. It does not open earlier menu apps. An ad-hoc signature alone does not prove who built a download.

```bash
python3 Tests/profile_versions.py \
  "$PWD/build/release/Christmas Lights.app/Contents/MacOS/lights" \
  --trusted-archives "$PWD/dist"
```

Use `--only 2.0` to run one older reader. Each version folder contains `SHA256SUMS` and the corresponding macOS ZIP. To exercise a real bundle swap under a throwaway home, run `./Tests/upgrade.sh "/absolute/path/to/an/unpacked/trusted/release"`.
