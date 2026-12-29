# Stands, benches, kiosks and advertising boards

What is built around the empty lot for those who watch, made for Bolzplatz 27
with the Blender scripts in `blender/stands/`. Licence: CC BY-SA 4.0 (see
[LICENSE-ASSETS.md](../../../../LICENSE-ASSETS.md)).

The businesses on the boards do not exist, and neither do their letters
anywhere else: both were drawn for this game (`letters.py`, `signs.py`).

| File | What it is | Made by |
|---|---|---|
| `stands.glb` | A block of a stand and its two ends for each of three tiers, a seat, benches, boards and three kiosks | `build.py` with `planks.py`, `steel.py`, `upper.py`, `small.py` and `kiosk.py` |
| `signs.webp` | Eight advertising boards, and the signs of the kiosks | `signs.py` |
| `tiles_look.webp`, `tiles_surface.webp` | Timber, steel, zinc, rust, plastic, corrugated sheet, concrete, cloth and chequered plate, as the tiles of two texture arrays. Five of them are those of the [pitch](../pitch/README.md), smaller | `tiles.py` |

To make all of it again, from the root of the repository:

    blender -b --factory-startup -P blender/stands/build.py
