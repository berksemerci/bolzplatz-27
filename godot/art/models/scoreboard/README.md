# Scoreboards

The scoreboards of an empty lot that is built up, made for Bolzplatz 27 with
the Blender scripts in `blender/scoreboard/`. Licence: CC BY-SA 4.0 (see
[LICENSE-ASSETS.md](../../../../LICENSE-ASSETS.md)).

| File | What it is | Made by |
|---|---|---|
| `scoreboard.glb` | A chalkboard, a board with plates to flip over and one with lamps, and for each of them what holds it: with nothing behind it, behind one or two tiers, and at the parapet of a third | `boards.py` |
| `figures.webp` | The letters and figures on the plates, drawn for this game with the brush of the [signs at the stands](../stands/README.md) | `pictures.py` |
| `chalk.webp` | The slate with what stays on it, and the figures in chalk | `pictures.py` |

The boards are made of the tiles of the stands. The score itself is put on them
by the game (`match/scoreboard_view.gd`, `match/shaders/scoreboard.gdshader`), and
the letters made of lamps are in `match/lamp_letters.gd`.

To make all of it again, from the root of the repository:

    blender -b --factory-startup -P blender/scoreboard/build.py
