# The Park

The pond, the bandstand, the boat house, the keeper's hut, the paths, lawns
and flower beds around the cages of Parkside and Northside. All of it was made
new for this project with the Blender scripts in
[`blender/park/`](../../../../blender/park/) and is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody drew
on photographs, scans or models from elsewhere: shapes, materials and light
are computed. One command makes every file here again:

```
blender -b --factory-startup -P blender/park/build.py
```

The materials, and cars and benches are those of the
[Old Harbour](../harbour/README.md); the grass and the wild flowers are those
of [the empty lot](../lot/README.md). Both grounds share these files: how many
trees there are and of what kind, the paint of the houses, the boat house and
the boats, and whether a landmark stands behind the pond come from the data of
each ground.

| File | What it is |
| --- | --- |
| `park.glb` | Everything that stands still, as a few large meshes. The UV sets and the vertex colours hold what `match/shaders/baked.gdshaderinc` says. |
| `extras.glb` | What the game puts up in many copies: the trees of the park, wood and leaves apart, its shrubs, and tulips, roses, lavender and mixed borders for the beds. |
| `seasons.glb` | What only some grounds have, with its light in the vertex colours: the ice-cream cart, the picnic and the kite as long as the trees have leaves; the warming hut, its logs, the bird feeders and a string of bulbs among firs. |
| `light_day.webp`, `light_evening.webp` | Light maps: RGB the root of the light from the sky and from other surfaces, A how much of the sun a point sees. |
| `light_night.webp` | The same for the night: the light of the lamps and of the bandstand. |
| `wear.webp` | What years of use have left on lawns and paths, seen from above: puddles, moss, trodden places, leaves. |
| `shore.webp` | How deep the pond is, and how far it is to its edge, for the water. |
| `places.json` | Where each plant stands, and where the ground has its light on the light map. |
