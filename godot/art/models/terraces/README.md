# The Terraces

The houses, the green, the streets and the mill around the cages of Mill Lane
and Bakery Lane. All of it was made new for this project with the Blender
scripts in [`blender/terraces/`](../../../../blender/terraces/) and is licensed
under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody
drew on photographs, scans or models from elsewhere: shapes, materials and
light are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/terraces/build.py
```

The materials, the twigs of the trees, and cars and benches are those of the
[Old Harbour](../harbour/README.md); the tufts of grass and the flowers are
those of [the empty lot](../lot/README.md). Both grounds share these files:
the colours of walls, doors and shutters, the trees, and whether the mill or
an old tree stands on the plot come from the data of each ground.

| File | What it is |
| --- | --- |
| `terraces.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `mill.glb` | The windmill and its sails, which the game puts up and turns. Their light is that of open ground and of the lanterns near by. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the lanterns and the shops. |
| `wear.webp` | What years of use have left on the streets, seen from above: puddles, moss, sand, stains. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
