# The Yard

The workshops, the yard and the street around the cages of the Gasworks and
the Brickyard. All of it was made new for this project with the Blender
scripts in [`blender/yard/`](../../../../blender/yard/) and is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody drew on
photographs, scans or models from elsewhere: shapes, materials and light are
computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/yard/build.py
```

The materials, the twigs of the trees, and cars and benches are those of the
[Old Harbour](../harbour/README.md); the tufts of grass and the weeds are those
of [the empty lot](../lot/README.md), and what stands in the yard behind the
gate is one of [the landmarks](../landmarks/README.md). Both grounds share
these files: whether gas or bricks are made here, the goods that are stored
behind the fence and the colours of doors, lorry and crane come from the data
of each ground.

| File | What it is |
| --- | --- |
| `yard.glb` | Everything that stands still at both grounds, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `extras.glb` | What the game puts up: all that only a gasworks or only a brickyard has, modelled where it stands, and three kinds of goods. What ends with `Walls` is made of the materials of the ground. Their light is that of open ground and of the lamps near by. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the lamps of the yard, the workshops and the gate. |
| `wear.webp` | What years of work have left on the ground, seen from above: puddles, moss, sand, stains. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
