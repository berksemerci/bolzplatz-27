# SPDX-License-Identifier: GPL-2.0-or-later
"""The painted hard court of a cage: what its surface looks like from close
by, as a texture that repeats every 2.4 metres, and what years of football
have left on it, as one picture of the whole floor.

    blender -b --factory-startup -P blender/pitch/court.py

Writes to godot/art/models/pitch/:
    court_normal.webp   the grain of the paint and of the stones under it
    court_surface.webp  red: tone, green: roughness, blue: how high the grain
                        stands, which is where paint goes first
    court_marks.webp    red: how worn a place is, green: dirt, scuffs and
                        stains, blue: cracks and joints
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import texture_kit as kit  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
TILE = 2.4
SIZE = 1024
# The floor of the cage: the pitch and the strip around it, in metres.
FLOOR = (46.0, 26.0)
MARKS = (2048, 1160)


def surface():
    shape = (SIZE, SIZE)
    # Stones of 6 to 10 millimetres rolled into tar, coated three times.
    near, second, owner = kit.grains(shape, (270, 270), 3)
    rng = np.random.default_rng(4)
    lift = rng.random(270 * 270)[owner]
    stones = np.clip(1.0 - near * 1.35, 0.0, 1.0) ** 0.6 * (0.45 + 0.55 * lift)
    fine = kit.clouds(shape, 5, 5, 0.8)
    wide = kit.clouds(shape, 220, 6, 1.9)
    coat = kit.blur(stones, 0.7) * 0.7 + fine * 0.3
    # The squeegee that spread the paint left faint lines along the pitch.
    drawn = kit.clouds(shape, 60, 7, 1.3, stretch=(1.0, 14.0))
    # Pinholes where the paint has not closed.
    holes, _, _ = kit.grains(shape, (52, 52), 8)
    pits = 1.0 - kit.smoothstep(0.03, 0.09, holes)
    height = coat * 0.0034 + drawn * 0.0006 + wide * 0.0030 - pits * 0.0022
    normal = kit.normal_map(height, TILE / SIZE)
    kit.save(os.path.join(OUT, "court_normal.webp"), normal, 88)

    tone = 0.5 + (coat - coat.mean()) * 0.34 + (drawn - 0.5) * 0.10 + (wide - 0.5) * 0.05
    tone -= pits * 0.22
    rough = 0.74 - (drawn - 0.5) * 0.10 - (coat - coat.mean()) * 0.16 + (wide - 0.5) * 0.12
    grain = kit.normalised(coat * 0.75 + kit.clouds(shape, 40, 9, 1.4) * 0.45, 2.0)
    kit.save(os.path.join(OUT, "court_surface.webp"), np.stack([tone, rough, grain], -1), 90)


def _curve(rng, start, heading, length, bend, step):
    points = [start]
    turn = rng.normal(0.0, bend)
    for _ in range(max(1, int(length / step))):
        heading += turn * step
        x, y = points[-1]
        points.append((x + np.cos(heading) * step, y + np.sin(heading) * step))
    return points


def _crack(canvas, rng, x, y, heading, length, width, scale):
    points = [(x, y)]
    way = heading
    for _ in range(int(length / 0.14)):
        way += rng.normal(0.0, 0.42) - (way - heading) * 0.25
        x, y = x + np.cos(way) * 0.14, y + np.sin(way) * 0.14
        points.append((x, y))
        if width > 0.6 and rng.random() < 0.035:
            _crack(canvas, rng, x, y, heading + rng.choice([-1.0, 1.0]) * rng.uniform(0.6, 1.3),
                   length * rng.uniform(0.15, 0.4), width * 0.6, scale)
    kit.stroke(canvas, [(px * scale, py * scale) for px, py in points], width, 0.95, 1.0)


def marks():
    w, h = MARKS
    shape = (h, w)
    scale = w / FLOOR[0]
    y, x = np.mgrid[0:h, 0:w]
    x = (x + 0.5) / scale - FLOOR[0] * 0.5
    y = (y + 0.5) / scale - FLOOR[1] * 0.5
    ax = np.abs(x)
    rng = np.random.default_rng(27)

    # Where people stand, turn and slide: in front of the goals, at the
    # centre, at the penalty spots, and in lanes along both wings.
    def spot(cx, cy, rx, ry, strength):
        return strength * np.exp(-((ax - cx) / rx) ** 2 - ((y - cy) / ry) ** 2)

    use = spot(18.9, 0.0, 1.7, 2.3, 1.0) + spot(16.0, 0.0, 3.0, 3.4, 0.42)
    use += spot(14.0, 0.0, 0.9, 0.9, 0.35) + spot(0.0, 0.0, 1.5, 1.3, 0.62)
    use += 0.22 * np.exp(-((np.abs(y) - 7.4) / 1.6) ** 2) * np.exp(-(ax / 15.0) ** 4)
    use += spot(19.7, 9.6, 1.1, 1.1, 0.4) + spot(19.7, -9.6, 1.1, 1.1, 0.4)
    broad = kit.clouds(shape, 380, 11, 1.7)
    fleck = kit.clouds(shape, 60, 12, 1.25)
    worn = use * (0.45 + 1.1 * fleck) + 0.34 * kit.smoothstep(0.45, 0.95, broad) * fleck
    worn = np.clip(worn, 0.0, 1.0)

    dirt = np.zeros(shape)
    # Rubber from the soles: short curved strokes, most where the play is.
    weight = 0.25 + use
    wanted = 2600
    placed = 0
    while placed < wanted:
        px, py = rng.uniform(0, w), rng.uniform(0, h)
        if rng.random() * 1.25 > weight[int(py), int(px)]:
            continue
        placed += 1
        length = rng.gamma(2.0, 0.11) * scale
        points = _curve(rng, (px, py), rng.uniform(0, 2 * np.pi), min(length, 1.1 * scale),
                        0.02, 3.0)
        kit.stroke(dirt, points, rng.uniform(0.5, 1.7), rng.uniform(0.08, 0.5), 1.2)
    # Dusty prints of the ball.
    prints = np.zeros(shape)
    for _ in range(420):
        px, py, r = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(1.6, 3.4)
        kit.stroke(prints, [(px, py), (px + 0.1, py)], r * 2.0, rng.uniform(0.05, 0.22), 2.5)
    dirt = np.maximum(dirt, prints)
    # Puddles that dried up: a dark rim around a paler inside.
    pool = kit.clouds(shape, 190, 14, 2.2)
    rim = np.exp(-((pool - 0.80) / 0.012) ** 2) * 0.30 + kit.smoothstep(0.80, 0.9, pool) * 0.14
    dirt = np.maximum(dirt, rim * (0.6 + 0.8 * fleck))
    # Grime that the rain washes against the boards, and into the corners.
    edge = np.minimum(FLOOR[0] * 0.5 - ax, FLOOR[1] * 0.5 - np.abs(y))
    corner = np.hypot(np.maximum(0.0, 3.0 - (FLOOR[0] * 0.5 - ax)),
                      np.maximum(0.0, 3.0 - (FLOOR[1] * 0.5 - np.abs(y)))) / 4.2
    wash = np.exp(-edge / 0.28) * 0.75 + np.exp(-edge / 0.9) * 0.35 * fleck + corner ** 3 * 0.4
    dirt = np.clip(dirt + wash * (0.35 + 0.9 * fleck), 0.0, 1.0)
    dirt = np.clip(dirt + 0.16 * (kit.clouds(shape, 520, 15, 1.9) - 0.4), 0.0, 1.0)

    cracks = np.zeros(shape)
    # Joints between the slabs.
    for i in range(1, 8):
        px = i * w / 8.0
        kit.stroke(cracks, [(px, 0), (px, h)], 0.8, 0.55, 1.0)
    for i in range(1, 4):
        py = i * h / 4.0
        kit.stroke(cracks, [(0, py), (w, py)], 0.8, 0.55, 1.0)
    for _ in range(9):
        _crack(cracks, rng, rng.uniform(1, FLOOR[0] - 1), rng.uniform(1, FLOOR[1] - 1),
               rng.uniform(0, 2 * np.pi), rng.uniform(2.0, 7.5), rng.uniform(0.7, 1.2), scale)
    kit.save(os.path.join(OUT, "court_marks.webp"), np.stack([worn, dirt, cracks], -1), 90)


if __name__ == "__main__":
    surface()
    marks()
