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

| File | What it is |
| --- | --- |
| `day.webp` | A summer day with small heaps of cloud |
| `evening.webp` | The sun is about to go down |
| `night.webp` | A clear night over a town |
