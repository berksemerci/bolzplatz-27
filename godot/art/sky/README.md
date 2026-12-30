# Skies

Panoramas of the sky at three times of day, without the disc of the sun: the
light of a match stands for that. Up is at the top; both ends look towards
negative z of a match, away from the camera, and the middle towards it.

They were made new for this project with [`blender/sky/build.py`](../../../blender/sky/build.py)
(Blender's model of the air, clouds grown from noise and rendered as volumes)
and are licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). One command
makes them again:

```
blender -b --factory-startup -P blender/sky/build.py
```

The three skies with clouds are painted by the game itself, from noise in a
shader of [`tools/paint_clouds.gd`](../../tools/paint_clouds.gd), and have the
same licence:

```
godot --path godot --script res://tools/paint_clouds.gd
```

| File | What it is |
| --- | --- |
| `day.webp` | A summer day with small heaps of cloud |
| `evening.webp` | The sun is about to go down |
| `night.webp` | A clear night over a town |
| `day_clouds.webp` | The same day under a closed cover of cloud, for rain and snow |
| `evening_clouds.webp` | The evening under clouds |
| `night_clouds.webp` | The night under clouds that the town lights from below |
