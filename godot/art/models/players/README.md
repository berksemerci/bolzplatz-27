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
| `player_man.glb`, `player_woman.glb` | the figure from the neck down in short sleeves |
| `keeper_man.glb`, `keeper_woman.glb` | the same in long sleeves and gloves |
| `body_shape.webp` | its normals (red, green) and the shade of nearby things (blue) |
| `body_mask.webp` | what is trim, seam, sole, laces, nail or reddened skin; the table is in `blender/players/kit.py` |
| `head_0.glb`, `head_1.glb`, `head_2.glb`, `head_3.glb`, `head_4.glb` | five people: skin, eyes and lashes |
| `head_0_skin.webp`, `head_1_skin.webp`, `head_2_skin.webp`, `head_3_skin.webp`, `head_4_skin.webp` | their colours relative to the tone of the skin; in the alpha channel brows and beard |
| `head_0_shape.webp`, `head_1_shape.webp`, `head_2_shape.webp`, `head_3_shape.webp`, `head_4_shape.webp` | their normals and the shade of nearby things |
| `hair_short.glb`, `hair_cropped.glb`, `hair_curls.glb`, `hair_bun.glb`, `hair_long.glb` | hair that fits every head |
| `hair_short.webp`, `hair_cropped.webp`, `hair_curls.webp`, `hair_bun.webp`, `hair_long.webp` | its normals and how light each lock is |
| `detail.webp` | a tile with the knit of the shirts (red, green) and the pores of skin (blue, alpha) |
| `digits.webp` | the digits of the shirt numbers as distances to their edges |
