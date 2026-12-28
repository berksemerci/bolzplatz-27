# SPDX-License-Identifier: GPL-2.0-or-later
"""Asphalt: what it looks like from close by, as a texture that repeats every
two metres, and what thirty years, three trenches and many buckets of tar
have made of a whole yard of it.

    blender -b --factory-startup -P blender/pitch/asphalt.py

Writes to godot/art/models/pitch/:
    asphalt_normal.webp   stones rolled into tar
    asphalt_surface.webp  red: tone, green: the stones, for where the tar has
                          worn off them, blue: how high it stands
    patched_marks.webp    the whole floor. Red: how old and pale a place is,
                          with patches of several ages and the stains of
                          puddles, green: tar along the edges, blue: cracks
    patched_relief.webp   the same floor as a normal map: patches stand up,
                          trenches have sunk
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import texture_kit as kit  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
TILE = 2.0
SIZE = 1024
# The whole floor in metres, and in pixels.
FLOOR = (46.0, 26.0)
MARKS = (2048, 1160)

# Where the yard was mended: the middle, the size, the turn in degrees, how
# pale it is by now (a new patch is black) and how far it stands up in
# metres. Later ones lie on earlier ones.
PATCHES = [
    # A trench for a water pipe, right across, and one for a cable.
    (-7.6, 0.0, 1.0, 27.0, 2.5, 0.60, -0.010),
    (6.0, -5.9, 35.0, 0.72, -1.2, 0.46, -0.008),
    (11.5, 7.6, 7.4, 3.4, 1.0, 0.66, 0.006),
    (-15.4, -6.4, 4.6, 3.1, -3.0, 0.40, 0.010),
    (3.4, 3.7, 3.1, 2.2, 6.0, 0.30, 0.012),
    (-2.6, 8.4, 5.2, 2.4, -2.0, 0.56, 0.008),
    (14.6, -1.9, 2.5, 3.7, 3.0, 0.34, 0.012),
    (16.1, -3.2, 1.7, 1.5, -8.0, 0.16, 0.014),
    (-12.2, 4.6, 2.0, 1.5, 9.0, 0.20, 0.014),
    (-18.3, 1.7, 1.6, 2.3, 4.0, 0.44, 0.010),
    (-4.7, -2.7, 1.5, 1.2, -12.0, 0.14, 0.015),
    (7.9, -8.3, 2.7, 1.8, 2.0, 0.24, 0.012),
    (1.0, -10.6, 6.0, 1.6, 0.5, 0.62, 0.006),
    (20.3, 8.2, 2.0, 2.6, -4.0, 0.36, 0.010),
    (-20.6, -9.5, 2.4, 2.0, 7.0, 0.62, 0.008),
    (8.7, 1.0, 1.1, 0.9, 15.0, 0.18, 0.015),
]


def surface():
    shape = (SIZE, SIZE)
    near, second, owner = kit.grains(shape, (250, 250), 3)
    rng = np.random.default_rng(4)
    lift = rng.random(250 * 250)[owner]
    small, _, small_owner = kit.grains(shape, (430, 430), 5)
    stones = np.clip(1.0 - (near / 0.62) ** 2, 0.0, 1.0) ** 0.5 * (0.3 + 0.7 * lift)
    chips = np.clip(1.0 - (small / 0.6) ** 2, 0.0, 1.0) * 0.35
    fine = kit.clouds(shape, 4, 6, 0.7)
    wide = kit.clouds(shape, 260, 7, 1.9)
    # Places where the roller has closed the surface, and others it has not.
    closed = kit.smoothstep(0.35, 0.75, kit.clouds(shape, 80, 8, 1.4))
    bed = np.maximum(stones, chips)
    height = bed * 0.0036 * (1.0 - 0.45 * closed) + fine * 0.0007 + (wide - 0.5) * 0.004
    kit.save(os.path.join(OUT, "asphalt_normal.webp"), kit.normal_map(height, TILE / SIZE), 82)
    tone = 0.5 + (bed - bed.mean()) * 0.34 + (fine - 0.5) * 0.14 + (wide - 0.5) * 0.05
    tone += (rng.random(250 * 250)[owner] - 0.5) * 0.10 * (stones > 0.3)
    # A stone shows once the tar is off its top: the high ones first.
    bare = kit.smoothstep(0.35, 0.85, stones) * (0.4 + 0.6 * rng.random(250 * 250)[owner])
    stands = kit.normalised(bed + fine * 0.3, 2.2)
    kit.save(os.path.join(OUT, "asphalt_surface.webp"), np.stack([tone, bare, stands], -1), 84)


def _crack(canvas, rng, x, y, heading, length, width, scale):
    points = [(x, y)]
    way = heading
    for _ in range(int(length / 0.13)):
        way += rng.normal(0.0, 0.46) - (way - heading) * 0.25
        x, y = x + np.cos(way) * 0.13, y + np.sin(way) * 0.13
        points.append((x, y))
        if width > 0.7 and rng.random() < 0.06:
            _crack(canvas, rng, x, y, heading + rng.choice([-1.0, 1.0]) * rng.uniform(0.6, 1.4),
                   length * rng.uniform(0.15, 0.4), width * 0.6, scale)
    kit.stroke(canvas, [(px * scale, py * scale) for px, py in points], width,
               min(1.0, 0.55 + width * 0.3), 1.0)


def patched():
    w, h = MARKS
    shape = (h, w)
    metre = w / FLOOR[0]
    y, x = np.mgrid[0:h, 0:w]
    x = (x + 0.5) / metre - FLOOR[0] * 0.5
    y = (y + 0.5) / metre - FLOOR[1] * 0.5
    rng = np.random.default_rng(31)
    broad = kit.clouds(shape, 420, 11, 1.8)
    fleck = kit.clouds(shape, 60, 12, 1.4)
    small = kit.clouds(shape, 12, 13, 1.0)
    # Nobody cuts a patch with a ruler.
    wave_x = (kit.clouds(shape, 90, 14, 1.9) - 0.5) * 0.30 + (small - 0.5) * 0.05
    wave_y = (kit.clouds(shape, 90, 15, 1.9) - 0.5) * 0.30 + (small - 0.5) * 0.05

    age = 0.78 + (broad - 0.5) * 0.22 + (fleck - 0.5) * 0.12
    height = (kit.clouds(shape, 260, 16, 2.2) - 0.5) * 0.05
    tar = np.zeros(shape)
    cracks = np.zeros(shape)

    # What tore first: long cracks, and nets of them where cars have stood.
    for _ in range(26):
        _crack(cracks, rng, rng.uniform(0, FLOOR[0]), rng.uniform(0, FLOOR[1]),
               rng.choice([0.0, 1.571]) + rng.normal(0.0, 0.35), rng.uniform(2.5, 9.0),
               rng.uniform(0.9, 1.9), metre)
    near, second, _ = kit.grains(shape, (58, 102), 17)
    net = 1.0 - kit.smoothstep(0.02, 0.10, second - near)
    torn = np.zeros(shape)
    for cx, cy, r in ((-13.0, -1.6, 2.4), (9.6, -3.6, 1.9), (18.0, 4.0, 2.2), (-3.5, 5.6, 1.7),
                      (-19.0, 9.5, 2.0), (2.5, -7.4, 1.6)):
        torn = np.maximum(torn, np.exp(-(((x - cx) / r) ** 2 + ((y - cy) / (r * 0.8)) ** 2)))
    torn = kit.smoothstep(0.30, 0.62, torn * (0.55 + 0.9 * fleck))
    cracks = np.maximum(cracks, net * torn * 0.85)
    height -= torn * 0.006
    age -= torn * 0.10

    for number, (cx, cy, wide, deep, turn, pale, up) in enumerate(PATCHES):
        a = np.radians(turn)
        px, py = x - cx + wave_x, y - cy + wave_y
        u, v = px * np.cos(a) + py * np.sin(a), -px * np.sin(a) + py * np.cos(a)
        dx, dy = np.abs(u) - wide / 2, np.abs(v) - deep / 2
        # A corner that is a little round.
        off = np.hypot(np.maximum(dx + 0.12, 0), np.maximum(dy + 0.12, 0)) - 0.12
        off += np.minimum(np.maximum(dx, dy) + 0.12, 0.0)
        on = kit.smoothstep(0.02, -0.03, off)
        mottled = pale + (fleck - 0.5) * 0.10 + (broad - 0.5) * 0.10
        # Rolled in strips: every lap of the roller shows a little.
        age = age * (1.0 - on) + on * mottled
        cracks *= 1.0 - on * (0.94 if pale < 0.5 else 0.7)
        tar *= 1.0 - on
        height = height * (1.0 - on * 0.4) + on * up
        # Tar poured along the edge: here broad, there run dry. The oldest
        # patches never had any, or have lost it: their edge has opened.
        # (Fresh ones are neater.)
        poured = kit.clouds(shape, 60, 60 + number, 1.6)
        half = 0.035 + 0.05 * poured
        seam = kit.smoothstep(half + 0.025, half - 0.012, np.abs(off))
        if pale > 0.58:
            cracks = np.maximum(cracks, kit.smoothstep(0.035, 0.0, np.abs(off + 0.01))
                                * kit.smoothstep(0.35, 0.6, poured) * 0.9)
            seam *= kit.smoothstep(0.55, 0.72, poured)
        else:
            seam *= kit.smoothstep(0.12, 0.3, poured)
        tar = np.maximum(tar, seam * (0.75 + 0.25 * small))

    # Some of the long cracks were poured out with tar as well.
    band = np.zeros(shape)
    for _ in range(7):
        _crack(band, rng, rng.uniform(2, FLOOR[0] - 2), rng.uniform(2, FLOOR[1] - 2),
               rng.uniform(0, 6.283), rng.uniform(2.0, 5.5), 0.69, metre)
    band = kit.smoothstep(0.10, 0.34, kit.blur(band, 1.5))
    tar = np.maximum(tar, band * 0.9)
    height += kit.blur(tar, 1.0) * 0.004 - kit.blur(cracks, 1.0) * 0.006

    # Puddles stand in the hollows: a pale rim where one dried up, and dark
    # inside, where the last of the silt still holds the damp.
    pool = kit.clouds(shape, 200, 18, 2.3)
    rim = np.exp(-((pool - 0.755) / 0.010) ** 2) * 0.16
    rim += np.exp(-((pool - 0.80) / 0.008) ** 2) * 0.08
    inside = kit.smoothstep(0.76, 0.84, pool)
    age = age + rim * (0.5 + fleck) - inside * (0.20 + 0.16 * fleck)
    # Oil, where the vans used to stand.
    for _ in range(9):
        ox, oy, r = rng.uniform(-21, 21), rng.uniform(-11, 11), rng.uniform(0.18, 0.5)
        away = np.hypot(x - ox + wave_x * 1.4, y - oy + wave_y * 1.4) / r
        age -= kit.smoothstep(1.0, 0.45, away) * 0.26 * (0.6 + 0.6 * small)
    kit.save(os.path.join(OUT, "patched_marks.webp"),
             np.stack([np.clip(age, 0.0, 1.0), tar, cracks], -1), 84)
    normal = kit.normal_map(height, FLOOR[0] / w)
    kit.save(os.path.join(OUT, "patched_relief.webp"), normal, 80)


if __name__ == "__main__":
    surface()
    patched()
