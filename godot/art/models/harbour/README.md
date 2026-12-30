# The Old Harbour

The quay, the boats and everything else around the cage of the Old Harbour.
All of it was made new for this project with the Blender scripts in
[`blender/harbour/`](../../../../blender/harbour/) and is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody drew
on photographs, scans or models from elsewhere: shapes, materials and light
are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/harbour/build.py
```

| File | What it is |
| --- | --- |
| `harbour.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `extras.glb` | What a ground may have more or less of: trees, cars, benches, the crane. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the lamps on the quays. |
| `leaves.webp` | Twigs for the crowns of trees: leaves twice, blossom, fir. |
| `shore.webp` | How near a wall or a hull is for every place on the water. |
| `ground_colour.webp`, `ground_surface.webp` | Setts, granite, brick, asphalt, slabs, paving bricks, gravel and lawn, as tiles of a texture array: colour and paint mask; roughness, slopes and hollows. |
| `things_colour.webp`, `things_surface.webp` | Sixteen more materials in the same way: painted and bare steel, planks, rope, canvas, nets, slates and so on. |
| `wear.webp` | What years of use have left on the quay, seen from above: puddles, moss, sand, stains. |
| `waves.webp` | The slopes of small waves, and foam. |
