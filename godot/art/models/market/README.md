# The Market

The stalls, the fountain, the town hall, the café and the old houses around
the cage of Old Market. All of it was made new for this project with the
Blender scripts in [`blender/market/`](../../../../blender/market/) and is
licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
Nobody drew on photographs, scans or models from elsewhere: shapes, materials
and light are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/market/build.py
```

The materials, the twigs of the trees, and cars and benches are those of the
[Old Harbour](../harbour/README.md); the tufts of grass are those of
[the empty lot](../lot/README.md). The colours of the walls, the banners and
half of the canvas roofs, the trees, and whether a tower, another landmark or
an old tree stands on the plot beside the town hall come from the data of
each ground.

| File | What it is |
| --- | --- |
| `market.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the lanterns, the bulbs over the stalls and the windows. |
| `wear.webp` | What years of use have left on the setts, seen from above: puddles, moss, sand, stains. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
