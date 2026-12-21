# Install Christmas Lights on a Mac

## [⬇ Download Christmas Lights 3.2](https://github.com/jessmartin/christmas-lights/releases/download/v3.2/Christmas-Lights.dmg)

Use the **.dmg** for the menu bar app. It works on macOS 12 Monterey or later, on both Apple silicon and Intel. Check your version in **Apple menu → About This Mac**. The download is about 13 MB.

1. Open **Christmas-Lights.dmg** in Downloads.
2. Drag **Christmas Lights** onto the **Applications** folder in the window.
3. Eject **Christmas Lights** in Finder. Open **Christmas Lights** from **Applications**.

Look for 🎄 by the clock in the menu bar. Click the tree for settings or the striped switch to turn the lights on and off. There’s no Dock icon.

If the disk opens without a window, select **Christmas Lights** under **Locations** in Finder. You can also drag the app into the Applications folder in your home folder if you don’t have permission to use the shared one. Choose **Go → Home** in Finder and create a folder named **Applications** there if needed.

## If macOS blocks the first open

This independent build has an ad-hoc signature. It has no Apple Developer ID signature or notarization. Apple can’t verify the publisher or check the app for malicious content. The decision to open it is yours.

1. Check that you downloaded the app from [jessmartin/christmas-lights](https://github.com/jessmartin/christmas-lights/releases/tag/v3.2). Open the copy you put in Applications first.
2. If the warning is about an unverified developer and you trust the download, dismiss the warning. In **System Settings → Privacy & Security**, scroll to **Security**. On Monterey, use **System Preferences → Security & Privacy → General**.
3. Look for **Open Anyway** beside **Christmas Lights**. Review the confirmation and choose **Open** only if you want to allow this app. The button appears for a limited time after the blocked attempt.

If your Mac reports damage or malware, stop. If your organization manages the Mac or the option is absent, leave its protections in place. [Read Apple’s safety guidance](https://support.apple.com/en-us/102445).

## Your first minute

- **Try a scene.** Click the tree, then **Pointer → Open workshop**. Select **The Holly Line**, choose **Railway** and click **Call train**. Click **All aboard** when the train stops. Choose **Apply to desktop** when you like the preview.
- **Find the controls.** If the tree is missing, leave full screen or move the pointer to the top of the display. Click the candy-cane switch to show or hide the lights. Open the tree and use **Pointer → Undo last edit** to reverse an appearance change.
- **Quit.** Click the tree and choose **Quit**. Reopen the app from Applications whenever you want. Installing it doesn’t start it at login or change screen saver, lock or sleep settings.
- **Ask an agent.** [Copy the install prompt](../README.md#install-with-an-agent) into an agent with access to your Mac.

## Updates and removal

Before replacing an existing copy, save any Workshop draft, quit the app and check where the old one lives. In Finder, choose the app and press **⌘I** to see its version. Keep a backup of that copy. Use the same Applications folder for the new app. Avoid duplicating it between **Applications** and **Home → Applications**. Skip the replacement if your copy is already current or newer.

To uninstall the menu app, quit it and move the copy from Applications to the Trash. Your settings, presets and packs stay in your home Library. The disk image installs no other files. The optional ZIP installer also creates a CLI link when available and can install a separate screen saver.

## Other downloads

| File | Who needs it |
| --- | --- |
| [Christmas-Lights.dmg](https://github.com/jessmartin/christmas-lights/releases/download/v3.2/Christmas-Lights.dmg) | Most people. Contains the app, 20 scenes, the album and the built-in CLI. |
| [Rowan in the snow](https://github.com/jessmartin/christmas-lights/releases/download/v3.2/quiet-rowan.json) | Optional [small, slow cardinal](Paper.md#give-rowan-a-quieter-route). Choose **Pointer → Open workshop → Install pack…** to preview the file. |
| [Full macOS ZIP](https://github.com/jessmartin/christmas-lights/releases/download/v3.2/Christmas-Lights-3.2-macOS.zip) | People who also want the optional screen saver, diagnostics or the command-line installer. |
| [Source ZIP](https://github.com/jessmartin/christmas-lights/releases/download/v3.2/Christmas-Lights-3.2-source.zip) | Developers who want the tested 3.2 source, scripts and tests. GitHub’s green **Code** button also downloads source. |
| [Christmas card](https://github.com/jessmartin/christmas-lights/releases/download/v3.2/Christmas-Lights-3.2-Card.png) | The illustrated 3.2 album page. |
| [SHA256SUMS](https://github.com/jessmartin/christmas-lights/releases/download/v3.2/SHA256SUMS) | Checksums for the disk image, card and both ZIPs. The [pack guide](Paper.md#give-rowan-a-quieter-route) lists the bird’s checksum. |

The two original ZIPs were made before the public release. Their README still describes a private preview. This guide covers the current download.

<details>
<summary>Verify the disk image in Terminal (optional)</summary>

Run this in Terminal, then compare the result with the line below or the release checksum file.

```sh
shasum -a 256 "$HOME/Downloads/Christmas-Lights.dmg"
```

```text
1726db85e4a614786f0ae517c693adb455029a174b7b8d801d6a9a7075c7e3af  Christmas-Lights.dmg
```

A checksum confirms matching bytes. It cannot establish who signed the app.

</details>

<details>
<summary>Install the optional screen saver and CLI link from the full ZIP</summary>

Download the full macOS ZIP and compare its SHA-256 with the matching entry in the release checksum file. Expand the ZIP and review `install.sh`. Save drafts and quit the old app. If you installed the app in the shared Applications folder, move your backup out of that folder before using this per-user installer to avoid two installed copies.

In Terminal, from inside the extracted folder, run the following.

```sh
./install.sh --saver
open "$HOME/Applications/Christmas Lights.app"
```

Omit `--saver` for the app and CLI link only. The script puts the app in `~/Applications`, offers `~/.local/bin/lights`, and prints a backup location when updating. It does not choose or start the saver. macOS may also restrict third-party screen saver modules.

Before restoring old bundles, [check settings compatibility](Keepsakes.md). Use the installer with `--restore "/path/to/printed/backup"` and include `--saver` only if both bundles were backed up. Restoring bundles keeps your profile.

</details>
