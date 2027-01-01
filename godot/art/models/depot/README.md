# The Tram Depot

The car shed, the workshop, the offices, the tracks and the trams around the
cage of the Tram Depot. All of it was made new for this project with the
Blender scripts in [`blender/depot/`](../../../../blender/depot/) and is
licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
Nobody drew on photographs, scans or models from elsewhere: shapes, materials
and light are computed. The cars are of no real make and no real town. One
command makes every file here again:

```
blender -b --factory-startup -P blender/depot/build.py
```

The materials, the twigs of the trees, and cars and benches are those of the
[Old Harbour](../harbour/README.md); the tufts of grass and the flowers are
those of [the empty lot](../lot/README.md). The colours of walls and doors, the
colour the cars are painted in and the trees come from the data of the ground.

| File | What it is |
| --- | --- |
| `depot.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. In the evening the lamps in the halls and over the yard are in it too. |
| `light_night.webp` | The same for the night: the light of the lamps in the halls, in the cars and over the yard. |
| `wear.webp` | What years of use have left on the setts, seen from above: puddles, moss, sand, stains. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
