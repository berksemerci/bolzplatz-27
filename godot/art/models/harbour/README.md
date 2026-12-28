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
| `harbour.glb` | Everything that stands still, as a few large meshes. The second UV set and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `light_day.webp` | The light map of a sunny day: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `ground_colour.webp`, `ground_surface.webp` | Setts, granite, brick and asphalt, as tiles of a texture array: colour and paint mask; roughness, slopes and hollows. |
| `things_colour.webp`, `things_surface.webp` | Sixteen more materials in the same way: painted and bare steel, planks, rope, canvas, nets, slates and so on. |
| `wear.webp` | What years of use have left on the quay, seen from above: puddles, moss, sand, stains. |
| `waves.webp` | The slopes of small waves, and foam. |
