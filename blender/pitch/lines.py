# SPDX-License-Identifier: GPL-2.0-or-later
"""What the lines of a pitch are made of where there is no paint: chalk
strewn by hand, strokes of a broken brick, and a twisted rope.

    blender -b --factory-startup -P blender/pitch/lines.py

Writes to godot/art/models/pitch/:
    line_looks.webp    six metres of a line, 32 centimetres wide. Red: how
                       much chalk lies there, green: what a brick has left,
                       blue: where a brush has laid paint on
    rope_surface.webp  40 centimetres of rope, 10 wide. Red: tone, green:
                       where there is rope, blue: how high it stands
    rope_normal.webp   its three strands and their yarns
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import texture_kit as kit  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
LINE = (6.0, 0.32)
LINE_SIZE = (2048, 128)
ROPE = (0.4, 0.1)
ROPE_SIZE = (512, 128)
# How long a strand takes once around, how thick it is, and how far its
# middle is from the middle of the rope, in metres.
LAY = 0.2
STRAND = 0.0150
APART = 0.0120


def looks():
    w, h = LINE_SIZE
    shape = (h, w)
    x, y = (np.mgrid[0:w, 0:h].astype(float) + 0.5).transpose(0, 2, 1)
    x *= LINE[0] / w
    y = y * LINE[1] / h - LINE[1] / 2
    # The noise is made on a square so that it has the same grain both ways.
    # A pixel is 2.9 mm long and 2.5 mm wide.
    fine = kit.clouds(shape, 5, 1, 0.6)
    clump = kit.clouds(shape, 22, 2, 1.2)
    slow = kit.clouds((h, w), 420, 3, 1.9)[h // 2][None, :]
    sway = (kit.clouds((h, w), 500, 4, 2.2)[h // 3][None, :] - 0.5) * 0.035
    width = 0.050 + 0.016 * (kit.clouds((h, w), 160, 5, 1.7)[h // 4][None, :] - 0.5) * 2.0

    # Powder that ran out of a tin: thick in the middle, dust at the sides,
    # and thin where the hand went too fast.
    away = np.abs(y - sway) + (clump - 0.5) * 0.030
    chalk = kit.smoothstep(width + 0.022, width - 0.026, away)
    chalk *= 0.34 + 0.72 * kit.smoothstep(0.18, 0.62, slow) + 0.30 * (clump - 0.5)
    haze = np.exp(-(np.abs(y - sway) / 0.085) ** 4) * 0.26
    near, _, owner = kit.grains(shape, (40, 640), 6)
    size = np.random.default_rng(7).random(40 * 640)[owner]
    specks = (size > 0.90) * (1.0 - kit.smoothstep(0.18, 0.34, near))
    specks = specks * np.exp(-(np.abs(y - sway) / 0.10) ** 4) * 0.75
    chalk = np.maximum(np.maximum(chalk, haze * (0.4 + 1.2 * fine)), specks)
    chalk = chalk * (0.80 + 0.4 * fine)

    # A brick goes over the same line again and again, and never quite.
    brick = np.zeros(shape)
    rng = np.random.default_rng(8)
    for number in range(6):
        course = (kit.clouds((h, w), 330, 20 + number, 2.0)[h // 2][None, :] - 0.5) * 0.050
        course = course + rng.uniform(-0.034, 0.034)
        broad = 0.007 + 0.008 * kit.clouds((h, w), 120, 30 + number, 1.6)[h // 2][None, :]
        press = kit.clouds((h, w), 170, 40 + number, 1.5)[h // 2][None, :]
        stroke = kit.smoothstep(broad + 0.005, broad - 0.003, np.abs(y - course))
        brick = np.maximum(brick, stroke * kit.smoothstep(0.22, 0.62, press))
    brick = np.maximum(brick, np.exp(-(y / 0.05) ** 4) * 0.22)
    # It only touches what stands up, and crumbles as it goes.
    brick *= kit.smoothstep(0.22, 0.62, fine * 0.55 + clump * 0.45) * 0.75 + 0.35

    # A broad brush: straight edges with the odd hair astray, and streaks.
    streak = kit.clouds(shape, 40, 9, 1.2, stretch=(1.0, 22.0))
    edge = np.abs(y) + (streak - 0.5) * 0.008 + (clump - 0.5) * 0.006
    paint = kit.smoothstep(0.0625, 0.0575, edge)
    paint *= 0.78 + 0.34 * kit.smoothstep(0.2, 0.6, streak)
    picture = np.clip(np.stack([chalk, brick, paint], -1), 0.0, 1.0)
    # Nothing at the rim, which touches the other rim where it repeats.
    picture *= kit.smoothstep(0.158, 0.140, np.abs(y))[..., None]
    kit.save(os.path.join(OUT, "line_looks.webp"), picture, 86)


def rope():
    w, h = ROPE_SIZE
    shape = (h, w)
    y, x = np.mgrid[0:h, 0:w] + 0.5
    x = x * ROPE[0] / w
    y = y * ROPE[1] / h - ROPE[1] / 2
    height = np.full(shape, -1.0)
    seam = np.zeros(shape)
    for strand in range(3):
        turn = 2 * np.pi * (x / LAY + strand / 3.0)
        middle, up = APART * np.cos(turn), APART * np.sin(turn)
        # Cut along the rope, a strand that runs aslant is a little wider.
        side = (y - middle) / (STRAND * 1.06)
        round_top = np.sqrt(np.clip(1.0 - side ** 2, 0.0, 1.0))
        # The yarns are laid the other way round than the strands.
        yarn = np.arcsin(np.clip(side, -1.0, 1.0)) * 5.0 + 2 * np.pi * x / LAY * 7.0
        cut = np.abs(np.sin(yarn * 0.5 + strand))
        top = up + STRAND * round_top - (1.0 - cut) ** 2 * 0.0016
        inside = np.abs(side) < 1.0
        higher = inside & (top > height)
        height = np.where(higher, top, height)
        seam = np.where(higher, cut * (0.35 + 0.65 * round_top), seam)
    there = height > -0.5
    fibres = kit.clouds(shape, 22, 3, 1.1, stretch=(0.7, 3.0))
    shown = np.where(there, height + (fibres - 0.5) * 0.0012, 0.0)
    kit.save(os.path.join(OUT, "rope_normal.webp"), kit.normal_map(shown, ROPE[0] / w), 90)
    stands = np.clip((shown + 0.004) / (APART + STRAND + 0.004), 0.0, 1.0)
    tone = 0.24 + 0.24 * seam + 0.16 * stands + (fibres - 0.5) * 0.22
    cover = np.clip(kit.blur(there.astype(float), 0.6), 0.0, 1.0)
    # Hairs that stand off it.
    rng = np.random.default_rng(5)
    hairs = np.zeros(shape)
    for _ in range(70):
        px, side = rng.uniform(4, w - 24), rng.choice([-1.0, 1.0])
        py = h / 2 + side * 0.024 * h / ROPE[1]
        kit.stroke(hairs, [(px, py), (px + rng.uniform(4, 14), py + side * rng.uniform(3, 11))],
                   0.7, rng.uniform(0.25, 0.6), 1.0)
    tone = np.where(there, tone, 0.52)
    kit.save(os.path.join(OUT, "rope_surface.webp"),
             np.stack([tone, np.maximum(cover, hairs), stands], -1), 90)


if __name__ == "__main__":
    looks()
    rope()
