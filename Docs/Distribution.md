# Before you share a release

## What ships here

The [public release](https://github.com/jessmartin/christmas-lights/releases/latest) has a drag-and-drop disk image, ZIPs and a SHA-256 manifest. Each macOS bundle has a local ad-hoc code signature. The signatures can detect damage to signed bundle contents. Neither the ad-hoc signatures nor a checksum downloaded alongside an archive establish a trusted publisher identity. The app has no update daemon, installer privilege prompt or auto-launch hook.

[Apple describes the checks Gatekeeper makes for downloaded software.](https://support.apple.com/en-us/102445) A direct download of this build may be blocked. Keep those protections enabled. If you have reviewed the source and want to run it locally, use the build instructions in the README.

## Reproduce the app and ZIPs

1. Check out the release tag. Run `./Scripts/build.sh`. The default build compiles both processor architectures with the local Apple SDK. The process is repeatable. Changes in compiler, SDK, signing, image encoding and archive metadata can produce different bytes.
2. Run `./Tests/run.sh` in a graphical session. Use `--visible-fixtures --cadence` only in an appropriate session for a few nonactivating preview windows. See [the test log](Tests.md).
3. Review pack data, embedded sources, card, changelog and the staged diff. Avoid credentials, account records, private settings, global defaults, screenshots of other applications or machine paths in any release.
4. At a clean tested commit, run `./Scripts/package.sh`. It assembles the app, optional saver, CLI, diagnostics, sample packs, docs, cards and user-only installer. The source archive comes from the commit. Review `COMMIT` and `SHA256SUMS` before distributing a build.
5. Unzip to an empty directory, use the packaged installer with a temporary `--prefix`, and run the installed CLI with `CHRISTMAS_LIGHTS_HOME` set to a separate fixture. Compare both installed bundles with the verified archive. Try the restore operation against the backup the installer prints.

A source archive excludes the git history. To change an extracted copy, build and test directly. Creating a new versioned distribution with the packaging script also requires a local Git repository with your changes committed.

## Make the drag-and-drop download

For 3.2 the app and companion come from the original tag. The Finder packaging tools live on the main branch. Use a Mac with Xcode, Python 3 and a local copy of the tested distribution in `dist/3.2/`. The script accepts both the original three-file checksum manifest and the public four-file manifest.

```bash
python3 -m venv build/disk-env
build/disk-env/bin/python -m pip install --only-binary=:all: ds-store==1.3.1 mac-alias==2.2.2
build/disk-env/bin/python Scripts/disk-image.py 3.2
```

The script checks the macOS ZIP against that manifest, the recorded tag commit and the [test receipt](Checks/3.2.json). It places the unchanged app and an Applications link beside the illustrated arrow. AppKit draws the background from the app’s album photo. The two Python packages write Finder metadata without controlling Finder. The script mounts its own volume privately, checks both icon positions and the background alias, copies the app to an isolated Applications folder, ejects the image and exercises the standalone copy.

The verified outputs go into `dist/3.2/Finder/`. The script refuses to overwrite this folder. The disk image checksum can vary when remade because of filesystem metadata. Upload the original verified image as `Christmas-Lights.dmg` and its accompanying four-file `SHA256SUMS`. Keep that image name stable for the README’s latest-release link. Pin the version and digest together in the prompt, guide and release notes. Test a downloaded copy against its published digest.

```bash
build/disk-env/bin/python Scripts/disk-image.py 3.2 --verify /path/to/Christmas-Lights.dmg
./Tests/disk-image.sh /path/to/Christmas-Lights.dmg VERIFIED_SHA256
```

Use only a trusted, reviewed distribution. Both tests run code from it. The second test exercises the installed bundle through LaunchServices in hidden fixture mode and leaves its evidence in the ignored build folder.

## Developer ID and notarization

The public preview has no notarization ticket. A future Developer ID release requires an authorized signing identity. Confirm licensing before redistributing the software.

- Choose an appropriate Apple Developer Program identity and confirm the bundle identifiers for both products. Changing an identifier requires migration testing for existing installations and preferences.
- Review the [Developer ID and notarization requirements](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution). Sign every executable product with the distribution identity, a secure timestamp, and the required hardened runtime configuration. Review the command-line alias, diagnostic helper and saver module as independent test surfaces.
- Only once authorized, submit the intended distribution with Xcode or `notarytool`. Verify acceptance and review the log. Keep any signing credentials solely in the local signing environment. [Apple’s workflow for custom distributions](https://developer.apple.com/documentation/Security/customizing-the-notarization-workflow) explains ticket stapling. A ZIP cannot itself be stapled. Use a supported distributable container or staple eligible items before rebuilding the ZIP.
- Recompute checksums after the final signing and packaging steps. Test a quarantined download on clean supported Macs, offline startup, both processor architectures, update and rollback, and the chosen saver host in a dedicated test account. Record actual host behavior separately from the standalone preview.

This project never uploads a build to Apple or changes Gatekeeper in its build, install or test scripts.
