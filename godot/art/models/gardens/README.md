# The Allotments

The sheds, greenhouses, beds and fences behind the cage of The Allotments, the
lanes between them and the backs of the terraces beyond. All of it was made
new for this project with the Blender scripts in
[`blender/gardens/`](../../../../blender/gardens/) and is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody drew
on photographs, scans or models from elsewhere: shapes, materials and light
are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/gardens/build.py
```

The materials, the trees behind the houses, and cars and benches are those of
the [Old Harbour](../harbour/README.md); the grass is that of
[the empty lot](../lot/README.md). The colours of houses and sheds, the number
and kind of the trees, and whether a landmark stands between the rows of
houses come from the data of the ground.

| File | What it is |
| --- | --- |
| `gardens.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `extras.glb` | What the game puts up in many copies: the fruit tree, its leaves and its apples, each vegetable and flower of the beds, and tall grass. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the lanterns and the lamps at the sheds. |
| `wear.webp` | What years of use have left on paths and grass, seen from above: puddles, moss, trodden places, cinders. |
| `places.json` | Where each plant stands, and where the ground has its light on the light map. |
