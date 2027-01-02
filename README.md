# Bolzplatz 27

[![Tests](https://github.com/berksemerci/bolzplatz-27/actions/workflows/tests.yml/badge.svg?branch=master)](https://github.com/berksemerci/bolzplatz-27/actions/workflows/tests.yml)

**Community Edition** — a modern revival of the 2006 classic.

Bolzplatz 27 is an unofficial, open-source continuation of
[Bolzplatz 2006](https://github.com/Xenoage/Bolzplatz2006) (also released as
*Slam Soccer 2006* and *Coup de Foot 2006*), the comic-style 3D football game
by Xenoage Software.

![A match at the Old Harbour](docs/screenshots/match.jpg)

> **Status:** the game is there from kick-off to career, and the first
> release is being prepared. Until it is out there are no downloads: the game
> runs from the [Godot editor](godot/README.md#running-it).

This project is an independent community fork. It is not affiliated with or
endorsed by Xenoage Software.

## The game

Six against six in a cage: small pitch, no offside, kick-ins instead of
throw-ins, a referee who does not see everything.

- **Matches** against the computer at five levels, with up to four people on
  one machine, or against somebody on another one.
- **A career from the bottom up.** It begins in the lowest of four divisions,
  on bare earth with rubbish bins for goals. Win, and the money builds the
  place up step by step: posts and nets, turf, a fence, stands, floodlights.
- **Season and cup** with thirty-two invented teams.
- **Three formations**: a midfielder between defence and attack, a third
  defender, or a third forward.
- **Your own teams and grounds**: an editor for teams, their kits and players,
  and one for the place they play at.
- **Keyboard, gamepad and mouse** throughout; every key can be changed.
- Windows, Linux and macOS.

How to play is in [docs/playing.md](docs/playing.md).

| | |
|---|---|
| ![A career begins on an empty lot](docs/screenshots/lot.jpg) | ![Some seasons later](docs/screenshots/ground.jpg) |
| ![A night match on the roof of a tower block](docs/screenshots/night.jpg) | ![An evening match by the canal](docs/screenshots/evening.jpg) |
| ![Building up the ground](docs/screenshots/building.jpg) | ![The table of a season](docs/screenshots/season.jpg) |
| ![The squad in the team editor](docs/screenshots/teams.jpg) | ![The ground editor](docs/screenshots/grounds.jpg) |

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

| Phase | Scope | State |
|---|---|---|
| 0 — Legal compliance | Licence audit, removal of the Gold Edition and the original assets, trademark check, preserving the original copyright notices | Done |
| 1 — Project revival | Clean repository, analysis of the original game's architecture, rules and dependencies | Done |
| 2 — Engine modernization | Modern engine, physics, performance, platform support | Done |
| 3 — Visual modernization | New characters, stadiums, animations, interface, sound and visual identity | Done for the first release |
| 4 — Gameplay modernization | AI, career mode, tournaments, team editor, stadium editor, multiplayer | Done for the first release |
| 5 — Bolzplatz 27 release | Platform packages, licence compliance checks, first stable release | In progress |

Phase 1 produced the [legacy analysis](docs/legacy-analysis.md): how the
original game works, with which numbers, where it is broken, and what follows
for the rebuild. Everything after it is the
[Godot project](godot/README.md): a match simulation written from scratch,
with its own ball physics, that runs in fixed steps and is covered by tests,
and the game around it. What came when is in the [changelog](CHANGELOG.md).

## Repository layout

| Path | Contents |
|---|---|
| `docs/` | Project documentation, starting with the [legacy analysis](docs/legacy-analysis.md) |
| `docs/playing.md` | [How to play](docs/playing.md): controls, tips, rules, ways to play, and what to do if something is wrong |
| `docs/screenshots/` | The pictures above, taken by `godot/tools/take_pictures.gd` |
| `docs/building.md` | [How the game is exported](docs/building.md) for Windows, Linux and macOS, what goes into a package and how a release is made |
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
