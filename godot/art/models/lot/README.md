# The Empty Lot

The ground, the back gardens, the houses and everything else around the first
ground of a career. All of it was made new for this project with the Blender
scripts in [`blender/lot/`](../../../../blender/lot/) and is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody drew
on photographs, scans or models from elsewhere: shapes, materials and light
are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/lot/build.py
```

The materials of the houses and of all other things, the twigs of the trees,
and cars and benches are those of the [Old Harbour](../harbour/README.md).

| File | What it is |
| --- | --- |
| `lot.glb` | Everything that stands still, as a few large meshes. The junk where a ground is built up later is the mesh `Clutter`. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `extras.glb` | The old tree with its swing, and tufts of grass, weeds and flowers. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the street lamps and of those beside the back doors. |
| `cleared_day.webp`, `cleared_evening.webp`, `cleared_night.webp` | The same three once more without the junk and its shadows, for a ground that is being built up. Every point has the same place on them. |
| `soil_colour.webp`, `soil_surface.webp` | Earth, turf, gravel and thin dry grass, as tiles of a texture array: colour and height; roughness, slopes and hollows. |
| `ground_map.webp` | What lies where, seen from above: grass, damp and puddles, gravel, wear. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
