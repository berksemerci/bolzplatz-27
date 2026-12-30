# The players

Everything in this folder was made for Bolzplatz 27 with the scripts in
[`blender/players`](../../../../blender/players), and is licensed under
**CC BY-SA 4.0** like all other assets of the game. No shape, texture or font
comes from elsewhere, and none of the people is a real one. To make all of it
again:

    blender -b --factory-startup -P blender/players/build.py

The files carry no colours of a kit, of skin or of hair: those come from the
game, through the shaders `match/shaders/player*.gdshader`.

| File | What it is |
|---|---|
| `player.glb` | the figure from the neck down in short sleeves |
| `keeper.glb` | the same in long sleeves and gloves |
| `body_shape.webp` | its normals (red, green) and the shade of nearby things (blue) |
| `body_mask.webp` | what is trim, seam, sole, laces, nail or reddened skin; the table is in `blender/players/kit.py` |
| `head.glb` | the head all faces are made from: skin, eyes and lashes, with one shape for each trait of a face |
| `head_skin.webp` | its colours relative to the tone of the skin |
| `head_shape.webp` | its normals and the shade of nearby things |
| `head_old.webp` | the normals and the shade of the same head with the lines of age |
| `head_hairs.webp` | where there are single hairs, stubble and freckles |
| `head_areas.webp` | where moustache, chin beard and sideburns grow (red, green, blue) and how thick the brows can get (alpha) |
| `hair_short.glb`, `hair_cropped.glb`, `hair_curls.glb`, `hair_bun.glb`, `hair_long.glb`, `hair_parted.glb`, `hair_afro.glb` | hair, with the shapes of the head that it has to go along with |
| `hair_short.webp`, `hair_cropped.webp`, `hair_curls.webp`, `hair_bun.webp`, `hair_long.webp`, `hair_parted.webp`, `hair_afro.webp` | its normals and how light each lock is |
| `detail.webp` | a tile with the knit of the shirts (red, green) and the pores of skin (blue, alpha) |
| `digits.webp` | the digits of the shirt numbers as distances to their edges |
