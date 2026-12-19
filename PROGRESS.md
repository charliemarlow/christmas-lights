# Workshop log

## Verified builds

| Release | Status | Details |
| --- | --- | --- |
| [2.8](CHANGELOG.md) · 19 Dec | Universal build and rollback verified | Snow-loaded branches, ridge erosion, rotating crystals, nine controls and two new ski runs |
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

1. Make settings readable by earlier versions during a rollback and keep an exact path back.
2. Browse saved looks in the Workshop and compare them before applying one.
3. Compose parts of multiple packs without editing raw JSON.
4. Recheck the app, CLI, agent tools, install, rollback and passive saver delivery for each release.

## Sharing gates

The repository is private. The builds are ad-hoc signed. Public distribution, licensing and any Developer ID credentials belong to the owner. No marketplace submission or public publication has been made.
