# Contributing to Bolzplatz 27

Thank you for wanting to help. This is a small project that is developed in
the open; issues and pull requests are welcome.

## What you need

- [Godot 4.8](https://godotengine.org/) (the standard build, not the .NET
  one). Nothing else: no add-ons, no other tools.
- The project is the [`godot/`](godot/README.md) folder. Its README says how
  to run the game and the tests and how the code is laid out.

## Before you open a pull request

- Run the tests and start the game once, as described in the README of the
  Godot project. GitHub runs the same for every pull request.
- Add tests for what you build wherever it can be tested without a window.
  The match simulation has to stay deterministic: the same seed gives the
  same match, on either side of the pitch.
- Keep a pull request to one subject, and say in it what you checked and
  what you could not check.

## Code

- Typed GDScript, tabs, lines of up to 100 characters, in the style of the
  files around it. Comments say what a thing is for, in plain English.
- Every source file starts with
  `# SPDX-License-Identifier: GPL-2.0-or-later`.
- Text a player reads is English.

## Content

- Everything in the game is made new for it. Do not add anything from the
  2006 game or its Gold Edition, and nothing you did not make yourself or
  cannot license as described below. This includes fonts, models, textures,
  sounds and music.
- No real clubs, players, competitions, sponsors or brands, and no parodies
  of them.
- Do not copy code from the old Java sources in `game/`. They are kept as a
  reference for rules and numbers; [docs/legacy-analysis.md](docs/legacy-analysis.md)
  says what they do.

## Licences

By contributing you agree that

- your code is licensed under the GNU General Public License, version 2 or
  (at your option) any later version ([LICENSE](LICENSE)), and
- your other content (pictures, models, sounds, texts) is licensed under
  CC BY-SA 4.0 ([LICENSE-ASSETS.md](LICENSE-ASSETS.md)), listed in the
  `README.md` of the folder it is in.

A test checks the licence lines and the lists of assets.
