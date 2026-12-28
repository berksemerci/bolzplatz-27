# The cage, the goals and the ball

Models and textures of what stands on every ground, made for Bolzplatz 27
with the Blender scripts in `blender/pitch/`. Licence: CC BY-SA 4.0 (see
[LICENSE-ASSETS.md](../../../../LICENSE-ASSETS.md)).

| File | What it is | Made by |
|---|---|---|
| `cage.glb` | The parts of the fence, the kerb, a goal and its net | `cage.py` |
| `bins.glb` | Two rubbish bins, for a goal on an empty lot | `bins.py` |
| `frames.glb` | Goals of planks, timber and bare steel, what holds a mended one together, and a peg | `frames.py` |
| `boards.glb` | Boards of four kinds, and what makes a low or a high fence of them | `boards.py` |
| `nets.glb` | A patched net and a strong one | `nets.py` |
| `floor_light.webp` | How much of the sky each spot of the floor sees | `cage.py` |
| `ball.glb`, `ball_colour.webp`, `ball_normal.webp` | The ball | `ball.py` |
| `court_surface.webp`, `court_normal.webp` | The grain of a painted hard court | `court.py` |
| `court_marks.webp` | Wear, dirt and cracks of a whole court | `court.py` |
| `earth_surface.webp`, `earth_normal.webp` | Bare earth from close by | `earth.py` |
| `earth_relief.webp`, `earth_marks.webp` | Ruts, dust, weeds and damp of a whole floor of earth | `earth.py` |
| `raked_surface.webp`, `raked_normal.webp` | Earth under one pull of a rake | `levelled.py` |
| `rolled_surface.webp`, `rolled_normal.webp` | Rolled earth with hairline cracks | `levelled.py` |
| `levelled_marks.webp`, `packed_marks.webp` | Trodden places, weeds, damp and dust of a whole floor, raked or rolled | `levelled.py` |
| `asphalt_surface.webp`, `asphalt_normal.webp` | Asphalt from close by | `asphalt.py` |
| `patched_marks.webp`, `patched_relief.webp` | Patches, tar, cracks and stains of a whole floor of old asphalt | `asphalt.py` |
| `turf_surface.webp`, `turf_normal.webp` | Artificial turf: the yarn, its height and the sand and rubber between it | `turf.py` |
| `line_looks.webp` | Lines of chalk, of brick and of brushed paint | `lines.py` |
| `rope_surface.webp`, `rope_normal.webp` | A twisted rope | `lines.py` |
| `steel_surface.webp`, `steel_normal.webp` | Painted steel | `materials.py` |
| `planks_surface.webp`, `planks_normal.webp` | Painted planks | `materials.py` |
| `concrete_surface.webp`, `concrete_normal.webp` | Cast concrete | `materials.py` |
| `timber_surface.webp`, `timber_normal.webp` | Timber of any age, with the order in which its paint comes off | `weathered.py` |
| `rust_surface.webp`, `rust_normal.webp` | Rusty steel with scraps of paint | `weathered.py` |
| `zinc_surface.webp`, `zinc_normal.webp` | Galvanised steel | `weathered.py` |

To make one again, run its script from the root of the repository:

    blender -b --factory-startup -P blender/pitch/cage.py
