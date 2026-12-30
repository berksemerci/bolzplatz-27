# SPDX-License-Identifier: GPL-2.0-or-later
"""The bare earth of an empty lot, trodden by feet and wheels: what it looks
like from close by, as a texture that repeats every three metres, and what
is where on the whole floor.

    blender -b --factory-startup -P blender/pitch/earth.py

Writes to godot/art/models/pitch/:
    earth_normal.webp   clods, grit, stones and the prints of soles
    earth_surface.webp  red: tone, green: stones, blue: how high it stands
    earth_relief.webp   the hollows, ruts and heaps of the whole floor, as a
                        normal map
    earth_marks.webp    the whole floor. Red: trodden to pale dust, green:
                        how much grass and weed grows, blue: how damp it is
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import texture_kit as kit  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
TILE = 3.0
SIZE = 1024
# The whole floor in metres, and in pixels.
FLOOR = (46.0, 26.0)
MARKS = (2048, 1160)


def _prints(shape, count, seed):
    """Where soles have been: ovals that are flat inside and have a rim, on a
    floor that repeats."""
    rng = np.random.default_rng(seed)
    metre = shape[0] / TILE
    y, x = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float32)
    sunk = np.zeros(shape, np.float32)
    for _ in range(count):
        cx, cy, way = rng.uniform(0, shape[1]), rng.uniform(0, shape[0]), rng.uniform(0, 6.283)
        depth = rng.uniform(0.25, 1.0)
        dx = (x - cx + shape[1] / 2) % shape[1] - shape[1] / 2
        dy = (y - cy + shape[0] / 2) % shape[0] - shape[0] / 2
        along = (dx * np.cos(way) + dy * np.sin(way)) / metre
        across = (-dx * np.sin(way) + dy * np.cos(way)) / metre
        # Narrow in the middle, as a sole is.
        wide = 0.045 - 0.012 * np.exp(-((along + 0.02) / 0.05) ** 2)
        far = np.sqrt((along / 0.135) ** 2 + (across / wide) ** 2)
        inside = 1.0 - kit.smoothstep(0.86, 1.04, far)
        tread = 0.75 + 0.25 * np.sign(np.sin(along * 2 * np.pi / 0.026))
        rim = np.exp(-((far - 1.16) / 0.10) ** 2)
        sunk += depth * (rim * 0.45 - inside * tread)
    return sunk


def surface():
    shape = (SIZE, SIZE)
    wide = kit.clouds(shape, 260, 1, 1.9)
    clods = kit.clouds(shape, 46, 2, 1.7)
    grit = kit.clouds(shape, 7, 3, 0.8)
    height = (wide - 0.5) * 0.012 + (clods - 0.5) * 0.0055 + (grit - 0.5) * 0.0016
    prints = _prints(shape, 46, 4)
    height += prints * 0.0034
    # Crumbs that lie loose, and stones that stick out of the ground.
    near, _, owner = kit.grains(shape, (120, 120), 5)
    crumb = np.random.default_rng(6).random(120 * 120)[owner] ** 5 * 0.44
    crumbs = np.sqrt(np.clip(1.0 - (near / (crumb + 1e-3)) ** 2, 0.0, 1.0)) * (crumb > 0.08)
    height += crumbs * crumb * 0.014
    near, _, owner = kit.grains(shape, (30, 30), 7)
    rng = np.random.default_rng(8)
    size = np.where(rng.random(900) > 0.88, rng.uniform(0.08, 0.26, 900), 0.0)[owner]
    bent = near * (1.0 + 0.5 * (kit.clouds(shape, 18, 9, 1.4) - 0.5))
    stones = np.sqrt(np.clip(1.0 - (bent / (size + 1e-3)) ** 2, 0.0, 1.0)) * (size > 0)
    height = height * (1.0 - 0.7 * (stones > 0)) + stones * size * 0.032
    kit.save(os.path.join(OUT, "earth_normal.webp"), kit.normal_map(height, TILE / SIZE), 86)

    stands = kit.normalised(height - kit.blur(height, 14.0), 2.4)
    tone = 0.5 + (stands - 0.5) * 0.17 + (clods - 0.5) * 0.09 + (grit - 0.5) * 0.07
    tone += crumbs * 0.05
    mask = kit.smoothstep(0.0, 0.25, stones)
    shade = rng.uniform(0.40, 0.66, 900)[owner]
    tone = tone * (1.0 - mask) + mask * (shade + (grit - 0.5) * 0.1)
    kit.save(os.path.join(OUT, "earth_surface.webp"), np.stack([tone, mask, stands], -1), 88)


def _track(canvas, points, metre, apart, width, strength):
    """Two wheels that went along `points`, given in metres."""
    points = np.array(points)
    way = np.gradient(points, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.stack([-way[:, 1], way[:, 0]], -1)
    for sign in (-0.5, 0.5):
        wheel = (points + side * apart * sign) * metre
        kit.stroke(canvas, [tuple(p) for p in wheel], width * metre, strength, 0.16 * metre)


def _bend(ends, middle, count=60):
    t = np.linspace(0.0, 1.0, count)[:, None]
    a, b, c = np.array(ends[0]), np.array(middle), np.array(ends[1])
    return (1 - t) ** 2 * a + 2 * t * (1 - t) * b + t ** 2 * c


def floor():
    w, h = MARKS
    shape = (h, w)
    metre = w / FLOOR[0]
    y, x = np.mgrid[0:h, 0:w]
    x = (x + 0.5) / metre - FLOOR[0] * 0.5
    y = (y + 0.5) / metre - FLOOR[1] * 0.5
    ax = np.abs(x)

    def spot(cx, cy, rx, ry, strength):
        return strength * np.exp(-((ax - cx) / rx) ** 2 - ((y - cy) / ry) ** 2)

    broad = kit.clouds(shape, 420, 11, 1.8)
    fleck = kit.clouds(shape, 70, 12, 1.4)
    small = kit.clouds(shape, 16, 13, 1.1)
    use = spot(18.6, 0.0, 2.2, 2.6, 1.0) + spot(15.0, 0.0, 4.0, 4.2, 0.5)
    use += spot(0.0, 0.0, 3.0, 2.6, 0.75) + 0.45 * np.exp(-(y / 6.5) ** 4 - (ax / 17.0) ** 6)
    dust = np.clip(use * (0.55 + 0.8 * fleck) + 0.4 * kit.smoothstep(0.5, 0.9, broad), 0.0, 1.0)

    ruts = np.zeros(shape)
    _track(ruts, _bend([(-2.0, 21.5), (48.0, 5.0)], (26.0, 24.0)), metre, 1.45, 0.21, 1.0)
    _track(ruts, _bend([(-2.0, 23.4), (48.0, 9.5)], (25.0, 21.0)), metre, 1.45, 0.20, 0.55)
    _track(ruts, _bend([(9.0, -2.0), (-2.0, 9.0)], (8.0, 7.5)), metre, 1.45, 0.21, 0.8)
    worn_down = 1.0 - 0.75 * np.clip(use, 0.0, 1.0)
    ruts *= worn_down * (0.55 + 0.6 * fleck)

    # A hollow in front of each goal, where the keeper always stands, and
    # flat heaps where the earth went.
    hollows = kit.clouds(shape, 150, 14, 2.3)
    height = (hollows - 0.5) * 0.13 + (kit.clouds(shape, 44, 15, 2.2) - 0.5) * 0.022
    height -= spot(19.0, 0.0, 1.0, 1.5, 0.05)
    edge = np.clip(kit.blur(ruts, 5.0) * 1.8 - ruts, 0.0, 1.0)
    height += edge * 0.030 - kit.blur(ruts, 1.6) * 0.045
    kit.save(os.path.join(OUT, "earth_relief.webp"),
             kit.normal_map(height, FLOOR[0] / w), 84)

    out = np.maximum(ax - 20.0, np.abs(y) - 10.0)
    grass = kit.smoothstep(-4.5, 3.0, out) * 0.75 + 0.42 * kit.smoothstep(0.52, 0.8, broad)
    grass *= 1.0 - np.clip(use * 1.4, 0.0, 1.0)
    grass = np.clip(grass * (0.35 + 1.2 * fleck) - ruts * 0.6 + edge * 0.15, 0.0, 1.0)
    # Weeds grow in tufts.
    tufts = kit.smoothstep(1.04 - 0.62 * grass, 1.16 - 0.62 * grass, small * 0.65 + fleck * 0.5)
    grass = np.clip(tufts * (0.5 + 0.6 * small), 0.0, 1.0) * kit.smoothstep(0.04, 0.2, grass)

    wet = kit.smoothstep(0.42, 0.22, hollows) * 0.75 + ruts * 0.7
    wet = wet * (0.5 + 0.7 * fleck) * (1.0 - 0.8 * np.clip(use, 0, 1))
    kit.save(os.path.join(OUT, "earth_marks.webp"),
             np.stack([dust, grass, np.clip(wet, 0.0, 1.0)], -1), 88)


if __name__ == "__main__":
    surface()
    floor()
