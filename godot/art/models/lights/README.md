# Floodlight masts

The masts that light the empty lot once it is built up, made for Bolzplatz 27
with the Blender scripts in `blender/lights/`. Licence: CC BY-SA 4.0 (see
[LICENSE-ASSETS.md](../../../../LICENSE-ASSETS.md)).

| File | What it is | Made by |
|---|---|---|
| `masts.glb` | An old telegraph pole with lamps, in two kinds, and the wire that holds one; a pole of galvanised steel with four lamps; a lattice mast with a platform and twelve lamps | `build.py` with `masts.py` |

They are made with the tools of the stands (`blender/stands/kit.py`) and drawn
with their tiles (`../stands/`).

To make it again, from the root of the repository:

    blender -b --factory-startup -P blender/lights/build.py
