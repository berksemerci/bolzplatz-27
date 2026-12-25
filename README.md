# Bolzplatz 27

[![Tests](https://github.com/berksemerci/bolzplatz-27/actions/workflows/tests.yml/badge.svg?branch=master)](https://github.com/berksemerci/bolzplatz-27/actions/workflows/tests.yml)

**Community Edition** — a modern revival of the 2006 classic.

Bolzplatz 27 is an unofficial, open-source continuation of
[Bolzplatz 2006](https://github.com/Xenoage/Bolzplatz2006) (also released as
*Slam Soccer 2006* and *Coup de Foot 2006*), the comic-style 3D football game
by Xenoage Software.

> **Status:** early days. A first playable prototype of the new game lives in
> [`godot/`](godot/README.md): one five-a-side match with placeholder
> graphics, against the computer or with two players on one machine. There
> are no downloads yet; it runs from the Godot editor.

This project is an independent community fork. It is not affiliated with or
endorsed by Xenoage Software.

## Goals

- Keep what made the original fun: fast small-sided street football with a
  sense of humour.
- Make it play like football: realistic match dynamics, mechanics and game
  logic (ball physics, player movement, AI, refereeing).
- Rebuild it on a modern engine ([Godot 4](https://godotengine.org/)) with
  entirely new content: characters, teams, stadiums, animations, interface
  and sound.
- Stay fully open source and developed in the open.

## Roadmap

| Phase | Scope |
|---|---|
| 0 — Legal compliance | Licence audit, removal of the Gold Edition and the original assets, trademark check, preserving the original copyright notices |
| 1 — Project revival | Clean repository, analysis of the original game's architecture, rules and dependencies |
| 2 — Engine modernization | Modern engine, physics, performance, platform support |
| 3 — Visual modernization | New characters, stadiums, animations, interface, sound and visual identity |
| 4 — Gameplay modernization | AI, career mode, tournaments, team editor, stadium editor, multiplayer |
| 5 — Bolzplatz 27 release | Platform packages, licence compliance checks, first stable release |

The project is currently in Phase 2. Phase 1 produced the
[legacy analysis](docs/legacy-analysis.md): how the original game works, with
which numbers, where it is broken, and what follows for the rebuild. Phase 2
started with the [Godot project](godot/README.md): a match simulation written
from scratch, with its own ball physics, that runs in fixed steps and is
covered by tests.

## Repository layout

| Path | Contents |
|---|---|
| `docs/` | Project documentation, starting with the [legacy analysis](docs/legacy-analysis.md) |
| `docs/building.md` | [How the game is exported](docs/building.md) for Windows, Linux, macOS and the Web, what goes into a package and how a release is made |
| `packaging/` | What every package carries besides the game: the notes for players and the scripts that add them and the licences |
| `CHANGELOG.md` | [What changed](CHANGELOG.md) in each version |
| `godot/` | The new game: a Godot 4 project — see its [README](godot/README.md) for how to run it |
| `game/` | Original Java sources (`src/`) and build files, kept as a reference for game rules and AI |
| `tools/` | Original installer scripts and launcher notes |

### Differences from the upstream repository

The following were removed from this fork (see [NOTICE.md](NOTICE.md) for the
full list and reasons):

- the original game data: models, images, sounds, music, teams, stadiums,
  interface definitions and the manual
- the Gold Edition (team editor, stadium editor, language and font tools,
  installers)
- the archived website and user mods
- the bundled third-party libraries: the prebuilt jars and the sources of the
  patched Irrlicht engine, the Jirr binding and LWJGL

As a result the original game cannot be built or run from this fork. To play
the 2006 game, use the installers linked from the
[upstream repository](https://github.com/Xenoage/Bolzplatz2006).
[game/readme-compile.txt](game/readme-compile.txt) documents how the original
was built.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

- **Source code:** GNU General Public License, version 2 or (at your option)
  any later version — see [LICENSE](LICENSE). This covers the original Java
  sources and the new code under `godot/`.
- **Third-party libraries:** see [game/license.txt](game/license.txt).
- **Original game data:** not included. It is licensed under Creative Commons
  Attribution-NonCommercial-ShareAlike 2.5 and remains available upstream.
- **Content created for Bolzplatz 27** (pictures, models, sounds, the logo,
  teams, texts): Creative Commons Attribution-ShareAlike 4.0 — see
  [LICENSE-ASSETS.md](LICENSE-ASSETS.md).

The original licence text shipped with the game is kept unchanged in
[game/license.txt](game/license.txt).

## Credits

Bolzplatz 2006 is Copyright © 2006 by Xenoage Software
([www.xenoage.com](http://www.xenoage.com)). The people who made it are
listed in [CREDITS.md](CREDITS.md).

Bolzplatz 27 exists thanks to their decision to release the game as free
software.
