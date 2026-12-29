# The people who watch

Everything in this folder was made for Bolzplatz 27 with the scripts in
[`blender/spectators`](../../../../blender/spectators), and is licensed under
**CC BY-SA 4.0** like all other assets of the game. No shape, texture or
movement comes from elsewhere, and none of the people is a real one. Faces,
hands and most of the hair are those of [the players](../players/README.md).
To make all of it again:

    blender -b --factory-startup -P blender/spectators/build.py

The files carry no colours of skin, hair or clothes: those come from the game,
through the shader `match/shaders/spectator.gdshader`.

| File | What it is |
|---|---|
| `people.glb` | six bodies in their clothes, six heads and a scarf; any head goes on any body. Each is there twice: for a camera close by, and with few triangles (`_far`) for a match |
| `people_shape.webp` | their normals (red, green) and how open each place lies (blue), a square for each of them |
| `people_look.webp` | how bright the cloth, skin or hair is there; alpha: how much of the colour comes from the game |
| `poses.exr` | how people sit, stand, talk, clap and cheer: for every moment (a row) the turn and the place of each bone, adults on the left, children on the right |
| `poses.json` | which rows of that belong to what |
