# Workshop log

## Verified builds

| Release | Status | Details |
| --- | --- | --- |
| [3.2](CHANGELOG.md) · 19 Dec | [Public Mac download](https://github.com/jessmartin/christmas-lights/releases/tag/v3.2) · 21 Dec · Installed and verified on the original Mac | Steam train, snowbound station, 18 railway controls, two new looks, a CLI timetable and machine-readable test record |
| [3.1](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | Moving aurora, moon phases, shooting stars, 20 settings, two scenes, a twelfth mixer layer and a sky drawing benchmark |
| [3.0](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | Scene mixer, 11 layers, 108 appearance keys, editable recipes, standalone packs and source-aware MCP previews |
| [2.9](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | Native preset shelf, paired pictures, older settings export, exact profile recovery and a read-only MCP comparison |
| [2.8](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | Snow-loaded branches, ridge erosion, rotating crystals, nine controls and two new ski runs |
| [2.7](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | Native glass drawing, 10 outlines, 2 new packs, curve editing, magnified proofs and a second declarative plugin descriptor |
| [2.6](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | Silent APNG loops, Workshop player and frame picker, CLI animation export and MCP filmstrips |
| [2.5](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | Seven cards, a visual index, keyboard navigation, animated page turns and PNG exports |
| [2.4](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | 115 controls, native Paper theatre editor, declarative animation, agent authoring tools and pack recovery |
| [2.3](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | 114 settings, animated village, boot prints, sleigh flights and North Pole |
| [2.2](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | Hearth, 86 settings, silent-by-default fire, native local MCP |
| [2.1](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | 67 settings, Fir Run, six tool images, physics, installation report |
| [2.0](CHANGELOG.md) · 19 Dec | Installed and verified on the original Mac | 42 settings, Workshop, CLI, bounded packs, album, 59.2 displayed preview fps |
| [Recovery](https://github.com/jessmartin/christmas-lights/tree/recovered-1.6) · 19 Dec | Universal app 1.6 (17), saver 1.2 (3) | Rebuilt installed source, original tests passed, 59.9 displayed preview fps |

The original app, saver, diagnostics and preferences were backed up privately outside Git. Both recovered bundle signatures passed. The full-screen lock host has not been started. [Test record](Docs/Tests.md) · [Cards](CHANGELOG.md)

## Next up

1. Let people draw original blink patterns and play them on the strand and hearth.
2. Give local agents a way to rehearse a one-time event and capture a picture.
3. Add woodland visitors and trails that respond to the terrain.
4. Keep checking native controls, CLI, MCP, rollback and visual delivery on each build.

## Distribution

The [Finder disk image](https://github.com/jessmartin/christmas-lights/releases/latest/download/Christmas-Lights.dmg) wraps the original tested 3.2 app. The [installation guide](Docs/Install.md) covers first open and updates. The [agent prompt](README.md#install-with-an-agent) pins the disk image checksum. The optional [quiet cardinal](Docs/Paper.md#give-rowan-a-quieter-route) uses the same declarative engine. Developer ID signing, notarization and licensing remain open. No marketplace submission has been made.
