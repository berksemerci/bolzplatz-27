# The School

The school, its yard and its garden around the Schoolyard. All of it was made
new for this project with the Blender scripts in
[`blender/school/`](../../../../blender/school/) and is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody drew on
photographs, scans or models from elsewhere: shapes, materials, light and the
mosaic on the end of the building are computed. One command makes every file
here again:

```
blender -b --factory-startup -P blender/school/build.py
```

The materials, the twigs of the trees, and cars and benches are those of the
[Old Harbour](../harbour/README.md); the tufts of grass and the flowers are
those of [the empty lot](../lot/README.md). The colours of the walls and of the
panels under the windows, the trees, what stands behind the school and what
goes on in the yard come from the data of the ground.

| File | What it is |
| --- | --- |
| `school.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `extras.glb` | What only some of these grounds have: strings of pennants and a game of chess with tall figures. Their light is that of open ground and of a lamp near by. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the lamps on the yard and in the streets. |
| `wear.webp` | What years of use have left on the yard, seen from above: puddles, moss, sand, stains, old patches in the concrete. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
