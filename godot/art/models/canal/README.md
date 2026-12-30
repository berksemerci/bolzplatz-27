# The Canal

The banks, the boats, the bridges and the houses around the cage of
Canalside. All of it was made new for this project with the Blender scripts in
[`blender/canal/`](../../../../blender/canal/) and is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody drew
on photographs, scans or models from elsewhere: shapes, materials and light
are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/canal/build.py
```

The materials, the waves, the twigs of the trees, and cars and benches are
those of the [Old Harbour](../harbour/README.md); the tufts of grass and the
flowers are those of [the empty lot](../lot/README.md).

| File | What it is |
| --- | --- |
| `canal.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the lanterns, the street lamps and the shops. |
| `shore.webp` | How near a wall, a hull or a reed is for every place on the water. |
| `wear.webp` | What years of use have left on the banks, seen from above: puddles, moss, sand, stains. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
