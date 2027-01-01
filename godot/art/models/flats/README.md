# The Flats

The blocks of flats, the shops, the square and the playground around The Cage,
Station Road and Kiosk Corner. All of it was made new for this project with the
Blender scripts in [`blender/flats/`](../../../../blender/flats/) and is
licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
Nobody drew on photographs, scans or models from elsewhere: shapes, materials
and light are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/flats/build.py
```

The materials, the twigs of the trees, and cars and benches are those of the
[Old Harbour](../harbour/README.md); the tufts of grass and the flowers are
those of [the empty lot](../lot/README.md). All grounds here share these
files: the colours of the fronts, the cloths and the balconies, the trees, what
stands on the square and what goes on around the kiosk come from the data of
each ground.

| File | What it is |
| --- | --- |
| `flats.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `extras.glb` | What only some of these grounds have: a market stall, a barrow with flowers, a station clock, a pillar with posters, the light of a taxi, strings of lamps, and the iron grates that street trees stand in. Their light is that of open ground and of a street lamp near by. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the street lamps and the shops. |
| `wear.webp` | What years of use have left on the streets, seen from above: puddles, moss, sand, stains. |
| `places.json` | Where each tuft stands, and where the ground has its light on the light map. |
