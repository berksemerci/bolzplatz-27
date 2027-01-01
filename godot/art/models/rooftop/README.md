# The Rooftop

The roof of a tower with the cage of Highrise Quarter on it, and the city
around and far below it. All of it was made new for this project with the
Blender scripts in [`blender/rooftop/`](../../../../blender/rooftop/) and is
licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
Nobody drew on photographs, scans or models from elsewhere: shapes, materials
and light are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/rooftop/build.py
```

The materials, the twigs of the trees, and cars and benches are those of the
[Old Harbour](../harbour/README.md); the tufts of grass are those of
[the empty lot](../lot/README.md). The colours of the walls, the boxes and
doors in the ground's paint, the trees in their tubs, and whether a landmark
or a garden stands on the house across the street come from the data of each
ground.

| File | What it is |
| --- | --- |
| `rooftop.glb` | Everything that stands still, on the roof and far below it, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `extras.glb` | What the game puts up where a ground wants it: the house under the landmark, and a tub for a tree. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the lamps on the roof, in the streets and of the windows. |
| `wear.webp` | What the weather has left on the roof, seen from above: puddles, moss, sand, stains. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
