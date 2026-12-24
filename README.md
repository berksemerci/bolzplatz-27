# Bolzplatz 27

**Community Edition** — a modern revival of the 2006 classic.

Bolzplatz 27 is an unofficial, open-source continuation of
[Bolzplatz 2006](https://github.com/Xenoage/Bolzplatz2006) (also released as
*Slam Soccer 2006* and *Coup de Foot 2006*), the comic-style 3D football game
by Xenoage Software.

> **Status:** early days. The repository currently holds the original Java
> sources and game data as a reference. There is no playable Bolzplatz 27
> build yet.

This project is an independent community fork. It is not affiliated with or
endorsed by Xenoage Software.

## Goals

- Keep what made the original fun: fast small-sided street football with a
  sense of humour.
- Make it play like football: realistic match dynamics, mechanics and game
  logic (ball physics, player movement, AI, refereeing).
- Rebuild it on a modern engine ([Godot 4](https://godotengine.org/)) with new
  characters, stadiums, animations, interface and sound.
- Stay fully open source and developed in the open.

## Roadmap

| Phase | Scope |
|---|---|
| 0 — Legal compliance | Licence audit, Gold Edition cleanup, trademark check, preserving the original copyright notices |
| 1 — Project revival | Clean repository, building the original game, analysis of dependencies and architecture |
| 2 — Engine modernization | Modern engine, physics, performance, platform support |
| 3 — Visual modernization | New characters, stadiums, animations, interface, sound and visual identity |
| 4 — Gameplay modernization | AI, career mode, tournaments, team editor, stadium editor, multiplayer |
| 5 — Bolzplatz 27 release | Platform packages, licence compliance checks, first stable release |

Phase 0 is in progress.

## Repository layout

| Path | Contents |
|---|---|
| `game/` | Original game: Java sources (`src/`), data (`data/`), docs and build files |
| `libs/` | Sources of the patched Irrlicht 1.2 engine, the Jirr Java binding and LWJGL |
| `tools/` | Original installer scripts and launcher notes |

### Differences from the upstream repository

The following were removed from this fork (see [NOTICE.md](NOTICE.md) for the
full list and reasons):

- the Gold Edition (team editor, stadium editor, language and font tools,
  installers) and the in-game screen that advertised it
- the archived website and user mods
- `irrklang.jar`
- the bitmap fonts rendered from the commercial "Java Jive" typeface

Because the fonts are gone, the original game cannot draw text when built
from this fork. The upstream repository links to the original installers if
you want to play the 2006 game.

### Building the original game

See [game/readme-compile.txt](game/readme-compile.txt). Note that the native
libraries and some third-party jars (for example dom4j) are not part of the
repository and have to be built or obtained separately.

## Licence

- **Source code:** GNU General Public License, version 2 or (at your option)
  any later version — see [LICENSE](LICENSE).
- **Original game data** (models, images, sounds, music, texts):
  Creative Commons Attribution-NonCommercial-ShareAlike 2.5 — see
  [LICENSE-ASSETS.md](LICENSE-ASSETS.md). **Commercial use is not permitted.**
- **Third-party libraries:** see [game/license.txt](game/license.txt).

The original licence text shipped with the game is kept unchanged in
[game/license.txt](game/license.txt).

## Credits

Bolzplatz 2006 is Copyright © 2006 by Xenoage Software
([www.xenoage.com](http://www.xenoage.com)). The full list of the people who
made it is in [game/doc/en/credits.html](game/doc/en/credits.html).

Bolzplatz 27 exists thanks to their decision to release the game as free
software.
