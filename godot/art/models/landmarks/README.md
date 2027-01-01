# The landmarks

The tall things a ground can have behind its houses: chimneys with their
boiler house, a gas holder, a crane, a water tower and a clock tower. All of it
was made new for this project with the Blender scripts in
[`blender/landmarks/`](../../../../blender/landmarks/) and is licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Nobody drew on
photographs, scans or models from elsewhere: shapes, materials and light are
computed. One command makes the file here again:

```
blender -b --factory-startup -P blender/landmarks/build.py
```

The windmill is that of [the terraces](../terraces/README.md), and the
materials are those of the [Old Harbour](../harbour/README.md). All grounds
share the models: `match/scenery/landmarks.gd` puts them up, makes them
narrower where there is less room, and paints the brickwork like the houses of
the ground and the iron in its accent.

| File | What it is |
| --- | --- |
| `landmarks.glb` | All of them. What ends with `Walls` is made of the materials of the ground, the rest of those of things. Their light is that of open ground and of their own lamps; it lies in the corners, in the UV sets and vertex colours `match/shaders/baked.gdshaderinc` describes. |
