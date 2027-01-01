# The Underpass

The raised road over the far side of the cage at the Underpass, the pictures
on its piers, and the life below it: a place to skate, a snack stand, a
workshop, garages, and behind them a railway and blocks of flats. All of it was
made new for this project with the Blender scripts in
[`blender/underpass/`](../../../../blender/underpass/) and is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody drew on
photographs, scans or models from elsewhere: shapes, pictures, materials and
light are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/underpass/build.py
```

The materials, the twigs of the trees, and cars and benches are those of the
[Old Harbour](../harbour/README.md); the tufts of grass and the flowers are
those of [the empty lot](../lot/README.md). The colours of the blocks of flats,
of awnings, rails and stripes, and the trees come from the data of the ground.

| File | What it is |
| --- | --- |
| `underpass.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. The lamps below the deck are in them too. |
| `light_night.webp` | The same for the night: the light of the tubes, of the lamps at the piers and in the streets, and of what is still open. |
| `open_day.webp` | How much of the sky each point sees by day, without the lamps: where rain and snow get to. |
| `wear.webp` | What years of use have left on the ground, seen from above: puddles, moss, dust, stains. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
