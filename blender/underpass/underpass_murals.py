# SPDX-License-Identifier: GPL-2.0-or-later
"""The pictures people have painted under the bridge. All of them were made up
for this game, and none of them says a word. Imported by the other scripts."""
import math

import numpy as np

from underpass_paint import (ACCENT, BONE, CORAL, INK, LEAF, OCHRE, PETROL, PLUM, ROSE, SKY, TEAL, Picture, bubbles,
                             smooth)


def mixed(a, b, t):
    return tuple(p + (q - p) * t for p, q in zip(a, b))


def _ground(pic, paint, rng, low=0.35, dripping=8):
    """A painted ground with a ragged lower edge."""
    edge = [(x, low + rng.uniform(-0.05, 0.05)) for x in np.linspace(0.0, pic.wide, 9)]
    pic.fill([*edge, (pic.wide, pic.high), (0.0, pic.high)], paint)
    pic.drips(0.2, pic.wide - 0.2, low, paint, rng, dripping, (0.05, max(low - 0.12, 0.06)))
    pic.low = low


def _waves(pic, base, high, long, phase, paint, crest=None):
    x = np.linspace(0.0, pic.wide, 40)
    top = [(a, base + high * math.sin(a / long * 2 * math.pi + phase)) for a in x]
    if crest is not None:
        pic.fill([(a, b + 0.07) for a, b in top][::-1] + [(a, b - 0.02) for a, b in top], crest)
    pic.fill([(pic.wide, 0.3), *top[::-1], (0.0, 0.3)], paint)


def whale(wide=10.8, high=4.3):
    """A whale that swims through the night and blows a ball up to the stars."""
    rng = np.random.default_rng(401)
    pic = Picture(wide, high)
    _ground(pic, PLUM, rng)
    # A paler sky in broad steps towards the moon.
    for r, t in ((3.1, 0.12), (2.3, 0.26), (1.6, 0.42)):
        pic.round(8.4, 3.1, r, mixed(PLUM, ROSE, t), 40)
    pic.round(8.4, 3.1, 0.98, mixed(OCHRE, BONE, 0.45), 36)
    for x, y, r in ((8.1, 3.3, 0.17), (8.7, 2.8, 0.22), (8.75, 3.5, 0.11), (8.2, 2.6, 0.1)):
        pic.round(x, y, r, mixed(OCHRE, BONE, 0.2), 14)
    for x, y, r, paint in ((0.7, 3.6, 0.2, BONE), (1.6, 2.9, 0.11, OCHRE), (2.5, 3.9, 0.13, BONE),
                           (5.9, 3.85, 0.17, OCHRE),
                           (6.5, 3.3, 0.09, BONE), (10.2, 3.9, 0.15, BONE), (10.1, 2.2, 0.12, OCHRE),
                           (0.5, 2.3, 0.1, BONE),
                           (4.9, 4.0, 0.08, BONE)):
        pic.star(x, y, r, paint, 4 if r < 0.13 else 5, 0.34, rng.uniform(0, 40))
    _waves(pic, 1.25, 0.16, 3.4, 0.6, mixed(PETROL, TEAL, 0.35), mixed(TEAL, SKY, 0.6))
    body = smooth([(1.25, 1.75), (1.75, 2.6), (3.1, 3.05), (4.9, 2.95), (6.4, 2.35), (7.6, 1.95), (8.15, 2.0),
                   (8.0, 1.72), (6.9, 1.35), (5.2, 0.92), (3.2, 0.78), (1.75, 1.05)], 6)
    fluke = [(7.7, 1.95), (8.3, 2.25), (8.75, 2.85), (9.35, 2.95), (8.95, 2.35), (8.7, 1.95), (9.15, 1.6), (9.5, 1.05),
             (8.8, 1.2), (8.15, 1.62)]
    pic.fill(smooth(fluke, 4), INK)
    pic.fill([(x + (x - 4.5) * 0.018, y + (y - 1.9) * 0.05) for x, y in body], INK)
    pic.fill(smooth([(x + (8.6 - x) * 0.1, y + (2.0 - y) * 0.1) for x, y in fluke], 4), mixed(TEAL, SKY, 0.25))
    pic.fill(body, mixed(TEAL, SKY, 0.25))
    # Its back is darker, its belly pale with furrows.
    pic.fill(smooth([(2.2, 2.66), (3.2, 2.95), (4.9, 2.86), (6.4, 2.28), (7.5, 1.9), (6.3, 2.0), (4.8, 2.42),
                     (3.4, 2.56)], 5),
             mixed(TEAL, PETROL, 0.45))
    belly = smooth([(1.32, 1.62), (2.4, 1.62), (4.2, 1.5), (5.9, 1.42), (6.9, 1.42), (5.2, 0.98), (3.2, 0.84),
                    (1.8, 1.1)], 5)
    pic.fill(belly, BONE)
    for k in range(4):
        y = 1.0 + k * 0.14
        pic.band([(1.62 - k * 0.05, y + 0.12), (3.2, y - 0.02), (4.9, y + 0.1), (6.0 + k * 0.1, y + 0.24)],
                 [0.02, 0.05, 0.05, 0.02],
                 mixed(BONE, TEAL, 0.7), 3)
    pic.band([(1.3, 1.72), (2.0, 1.6), (2.75, 1.72), (3.0, 1.95)], [0.04, 0.07, 0.07, 0.03], INK, 4)
    pic.round(2.62, 2.16, 0.19, BONE, 16)
    pic.round(2.65, 2.15, 0.11, INK, 12)
    pic.round(2.69, 2.2, 0.035, BONE, 7)
    pic.fill(smooth([(3.7, 1.5), (4.5, 1.35), (5.0, 0.72), (5.3, 0.42), (4.5, 0.58), (3.9, 0.98)], 5), INK)
    pic.fill(smooth([(3.82, 1.44), (4.45, 1.28), (4.88, 0.72), (5.05, 0.55), (4.5, 0.68), (3.98, 1.02)], 5), CORAL)
    for i in range(7):
        pic.round(3.4 + i * 0.5, 2.66 - 0.018 * i * i - 0.02 * (i % 2), 0.085 - i * 0.006, ACCENT, 10)
    # What it blows: two jets that carry the ball.
    for s in (-1, 1):
        pic.band([(3.3, 2.98), (3.3 + s * 0.08, 3.35), (3.3 + s * 0.34, 3.62), (3.3 + s * 0.62, 3.5),
                  (3.3 + s * 0.72, 3.3)],
                 [0.1, 0.12, 0.13, 0.1, 0.03], mixed(SKY, BONE, 0.55), 4)
    pic.ball(3.3, 3.8, 0.33, turn=14)
    _waves(pic, 0.66, 0.12, 2.3, 2.2, PETROL, mixed(TEAL, SKY, 0.35))
    for i in range(9):
        x = 0.5 + i * 1.22
        pic.round(x, 0.6 + 0.05 * (i % 2), 0.2, mixed(PETROL, TEAL, 0.5), 14, start=0, sweep=180)
    pic.drips(0.3, wide - 0.3, 0.36, PETROL, rng, 9, (0.05, 0.24))
    return pic


def fox(wide=10.4, high=4.1):
    """A fox of flat facets before a low sun."""
    rng = np.random.default_rng(403)
    pic = Picture(wide, high)
    _ground(pic, mixed(BONE, SKY, 0.5), rng, 0.3)
    for i in range(18):
        a = math.radians(i * 20 + 4)
        b = a + math.radians(10)
        pic.fill([(5.2, 1.5), (5.2 + math.cos(a) * 7, 1.5 + math.sin(a) * 7),
                  (5.2 + math.cos(b) * 7, 1.5 + math.sin(b) * 7)],
                 mixed(BONE, SKY, 0.24))
    pic.round(5.2, 1.9, 1.95, mixed(OCHRE, BONE, 0.2), 40)
    pic.round(5.2, 1.9, 1.62, mixed(OCHRE, CORAL, 0.35), 40)
    # Hills, facet by facet.
    peaks = [(0.0, 1.5), (1.3, 2.5), (2.5, 1.5), (3.3, 2.0), (4.4, 1.0)]
    for (ax, ay), (bx, by) in zip(peaks, peaks[1:]):
        pic.fill([(ax, 0.3), (bx, 0.3), (bx, by), (ax, ay)], TEAL if by > ay else PETROL)
    peaks = [(6.1, 1.0), (7.2, 1.9), (8.0, 1.4), (9.2, 2.7), (10.4, 1.7)]
    for (ax, ay), (bx, by) in zip(peaks, peaks[1:]):
        pic.fill([(ax, 0.3), (bx, 0.3), (bx, by), (ax, ay)], TEAL if by > ay else PETROL)
    for x, y, r in ((1.3, 2.5, 0.42), (9.2, 2.7, 0.5)):
        pic.fill([(x - r * 0.8, y - r * 0.68), (x - r * 0.3, y - r * 0.5), (x, y - r * 0.85),
                  (x + r * 0.45, y - r * 0.45),
                  (x + r, y - r * 0.85), (x, y)], BONE)

    def both(points, paint, other=None):
        pic.fill([(5.2 + x, y) for x, y in points], paint)
        pic.fill([(5.2 - x, y) for x, y in points][::-1], other or paint)

    red, deep, light = mixed(CORAL, OCHRE, 0.28), mixed(CORAL, INK, 0.3), mixed(CORAL, OCHRE, 0.68)
    # Shoulders, ears, brow, cheeks, snout.
    both([(0.0, 0.3), (1.75, 0.3), (1.15, 1.3), (0.0, 1.0)], deep, mixed(deep, red, 0.4))
    both([(0.0, 0.3), (0.75, 0.3), (0.55, 1.1), (0.0, 0.9)], BONE, mixed(BONE, SKY, 0.35))
    both([(0.5, 2.75), (1.62, 2.35), (1.5, 3.95)], INK)
    both([(0.72, 2.72), (1.42, 2.46), (1.36, 3.5)], ROSE, mixed(ROSE, PLUM, 0.25))
    both([(0.0, 2.45), (0.5, 2.85), (1.62, 2.3), (1.05, 1.95), (0.42, 1.9)], red, light)
    both([(0.0, 2.45), (0.42, 1.9), (0.2, 1.0), (0.0, 0.92)], light, red)
    both([(1.62, 2.3), (1.95, 1.72), (1.25, 1.5), (1.05, 1.95)], deep, red)
    both([(1.95, 1.72), (1.1, 0.98), (0.42, 1.2), (0.42, 1.9), (1.05, 1.95), (1.25, 1.5)], BONE, mixed(BONE, SKY, 0.3))
    both([(0.42, 1.9), (0.42, 1.2), (0.2, 1.0)], mixed(BONE, ROSE, 0.35))
    both([(0.42, 1.94), (0.98, 2.12), (0.88, 1.9), (0.55, 1.8)], INK)
    both([(0.66, 1.9), (0.74, 2.0), (0.82, 1.95), (0.74, 1.87)], ACCENT)
    both([(0.0, 1.14), (0.24, 1.12), (0.14, 0.92), (0.0, 0.84)], INK)
    both([(0.0, 2.45), (0.5, 2.85), (0.0, 3.02)], light, mixed(light, BONE, 0.3))
    pic.ball(8.3, 0.78, 0.42, turn=20)
    for i, x in enumerate((1.0, 2.1, 9.7)):
        for k in range(5):
            a = math.radians(-50 + k * 25)
            pic.band([(x, 0.3), (x + math.sin(a) * 0.35, 0.3 + math.cos(a) * 0.5),
                      (x + math.sin(a) * 0.8, 0.3 + math.cos(a) * 0.72)],
                     [0.1, 0.13, 0.02], LEAF if (i + k) % 2 else mixed(LEAF, PETROL, 0.5), 3)
    return pic


def octopus(wide=10.0, high=4.0):
    """Eight arms, and each has something to play with."""
    rng = np.random.default_rng(405)
    pic = Picture(wide, high)
    _ground(pic, mixed(PETROL, INK, 0.25), rng, 0.3)
    for x, y, r in ((1.0, 3.2, 0.9), (8.8, 1.3, 1.1), (5.0, 3.6, 1.6)):
        pic.round(x, y, r, mixed(PETROL, INK, 0.05), 26)
    body, dark = mixed(ROSE, CORAL, 0.45), mixed(PLUM, CORAL, 0.25)
    arms = [[(4.3, 1.7), (3.2, 1.0), (2.0, 1.2), (1.3, 2.1), (1.9, 2.7), (2.4, 2.35)],
            [(4.5, 1.5), (3.7, 0.6), (2.5, 0.55), (1.4, 0.75), (0.7, 1.35), (0.45, 2.1)],
            [(4.4, 1.9), (3.5, 1.75), (3.0, 2.4), (3.1, 3.1), (2.5, 3.4), (1.7, 3.3)],
            [(5.7, 1.7), (6.8, 1.0), (8.0, 1.2), (8.7, 2.1), (8.1, 2.7), (7.6, 2.35)],
            [(5.5, 1.5), (6.3, 0.6), (7.5, 0.55), (8.6, 0.75), (9.3, 1.35), (9.55, 2.1)],
            [(5.6, 1.9), (6.5, 1.75), (7.0, 2.4), (6.9, 3.1), (7.5, 3.4), (8.3, 3.3)],
            [(4.75, 1.5), (4.5, 0.8), (4.6, 0.3), (4.9, 0.1)], [(5.25, 1.5), (5.5, 0.8), (5.4, 0.3), (5.1, 0.1)]]
    for arm in arms:
        pic.band(arm, np.linspace(0.62, 0.16, len(arm)), INK, 5)
    for i, arm in enumerate(arms):
        pic.band(arm, np.linspace(0.5, 0.08, len(arm)), dark if i % 3 == 1 else body, 5)
        line = smooth(arm, 4, closed=False)
        for k in range(3, len(line) - 2, 2):
            pic.round(*line[k], 0.1 * (1 - 0.65 * k / len(line)), mixed(BONE, ROSE, 0.3), 8)
    head = smooth([(3.95, 2.0), (3.75, 2.9), (4.2, 3.65), (5.0, 3.88), (5.8, 3.65), (6.25, 2.9), (6.05, 2.0),
                   (5.0, 1.45)], 6)
    pic.fill([(5.0 + (x - 5.0) * 1.055, 2.7 + (y - 2.7) * 1.055) for x, y in head], INK)
    pic.fill(head, body)
    pic.fill(smooth([(4.1, 2.9), (4.45, 3.5), (5.0, 3.7), (5.1, 3.5), (4.6, 3.2), (4.35, 2.8)], 4),
             mixed(body, BONE, 0.45))
    for s in (-1, 1):
        pic.round(5.0 + s * 0.48, 2.36, 0.36, INK, 18)
        pic.round(5.0 + s * 0.48, 2.36, 0.3, BONE, 18)
        pic.round(5.0 + s * 0.42, 2.34, 0.16, INK, 12)
        pic.round(5.0 + s * 0.42 + 0.06, 2.41, 0.05, ACCENT, 7)
    pic.band([(4.72, 1.86), (5.0, 1.76), (5.28, 1.86)], 0.06, INK, 4)
    for x, y in ((5.6, 3.3), (5.85, 2.95), (5.45, 3.05)):
        pic.round(x, y, 0.1, dark, 10)
    pic.ball(2.62, 2.16, 0.3, turn=30)
    pic.star(0.5, 2.5, 0.42, OCHRE, 5, 0.45, 10)
    pic.round(1.35, 3.35, 0.36, ACCENT, 18)
    pic.round(1.35, 3.35, 0.2, mixed(PETROL, INK, 0.05), 14)
    pic.fill([(7.05, 2.0), (7.75, 2.1), (7.45, 2.7)], ACCENT)
    pic.box(9.3, 2.15, 9.85, 2.7, CORAL)
    pic.box(9.42, 2.27, 9.73, 2.58, BONE)
    pic.star(8.65, 3.35, 0.4, SKY, 8, 0.62)
    for _ in range(16):
        x, y = rng.uniform(0.2, wide - 0.2), rng.uniform(0.6, high - 0.2)
        pic.round(x, y, rng.uniform(0.03, 0.07), mixed(SKY, PETROL, 0.35), 7)
    return pic


def snake(wide=22.0, high=3.0, seed=407):
    """A long snake with a pattern that changes all the way to its tail."""
    rng = np.random.default_rng(seed)
    pic = Picture(wide, high)
    _ground(pic, mixed(OCHRE, BONE, 0.5), rng, 0.25, 14)
    for i in range(int(wide / 1.7)):
        x = 0.8 + i * 1.7
        pic.round(x, 0.25, rng.uniform(0.5, 0.95), mixed(LEAF, BONE, 0.45 if i % 2 else 0.25), 20, start=0, sweep=180)
    path = [(1.9 + k * (wide - 3.4) / 12, 1.55 + (0.72 if k % 2 else -0.62 if k else 0.0)) for k in range(13)]
    widths = [0.62, 0.72, 0.82, 0.86, 0.86, 0.84, 0.82, 0.78, 0.72, 0.62, 0.48, 0.3, 0.06]
    pic.band(path, [w + 0.14 for w in widths], INK, 7)
    pic.band(path, widths, PETROL, 7)
    line = smooth(path, 9, closed=False)
    thick = np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, 13), widths)
    for k in range(6, len(line) - 6, 2):
        x, y = line[k]
        r = thick[k] * 0.3
        dx, dy = line[k + 1][0] - line[k - 1][0], line[k + 1][1] - line[k - 1][1]
        turn = math.degrees(math.atan2(dy, dx))
        part = k * 4 // len(line)
        tone = [CORAL, ACCENT, OCHRE, SKY][part]
        if part % 2 == 0:
            a = math.radians(turn)
            c, s = math.cos(a), math.sin(a)
            pic.fill([(x + px * c - py * s, y + px * s + py * c) for px,
                      py in ((-r, 0), (0, -r * 1.35), (r, 0), (0, r * 1.35))],
                     tone if k % 4 else BONE)
        else:
            pic.round(x, y, r * 0.8, tone if k % 4 else BONE, 12)
    # Its head.
    pic.fill(smooth([(2.5, 1.95), (1.7, 2.3), (0.9, 2.1), (0.45, 1.65), (0.9, 1.2), (1.7, 1.05), (2.5, 1.15)], 5), INK)
    pic.fill(smooth([(2.45, 1.86), (1.7, 2.2), (0.96, 2.0), (0.56, 1.65), (0.96, 1.3), (1.7, 1.15), (2.45, 1.24)],
                    5), TEAL)
    pic.round(1.35, 1.86, 0.17, BONE, 12)
    pic.round(1.32, 1.86, 0.08, INK, 8)
    pic.band([(0.56, 1.58), (1.1, 1.46), (1.7, 1.52)], 0.05, INK, 3)
    pic.band([(0.5, 1.6), (0.25, 1.55), (0.1, 1.68)], [0.06, 0.05, 0.02], CORAL, 3)
    return pic


def swirl(wide=10.0, high=3.6, seed=411):
    """Arcs, dots and teeth in all the colours that were left."""
    rng = np.random.default_rng(seed)
    pic = Picture(wide, high)
    _ground(pic, mixed(SKY, TEAL, 0.55), rng, 0.3)
    tones = [CORAL, OCHRE, BONE, ACCENT, PETROL, ROSE, PLUM]
    centres = [(wide * 0.22, 0.3, 2.9), (wide * 0.74, high, 2.5), (wide * 0.52, 0.9, 1.3)]
    for n, (cx, cy, far) in enumerate(centres):
        for k in range(7):
            r = far * (1.0 - k / 7.5)
            pic.round(cx, cy, r, tones[(k + n * 2) % 7], 36)
    for k in range(11):
        x = 0.15 + k * wide / 11
        pic.fill([(x, 0.3), (x + wide / 11, 0.3), (x + wide / 22, 0.3 + 0.5)], INK if k % 2 else BONE)
    for _ in range(12):
        pic.round(rng.uniform(0.3, wide - 0.3), rng.uniform(1.0, high - 0.3), rng.uniform(0.07, 0.17),
                  tones[int(rng.integers(7))], 12)
    pic.drips(0.3, wide - 0.3, 0.33, INK, rng, 8, (0.05, 0.2))
    return pic


def faces(wide=9.0, high=3.0, seed=413):
    """Three faces that do not agree with each other."""
    rng = np.random.default_rng(seed)
    pic = Picture(wide, high)
    _ground(pic, mixed(PLUM, INK, 0.3), rng, 0.25)
    each = wide / 3
    for i, (left, right) in enumerate(((CORAL, mixed(CORAL, BONE, 0.45)), (TEAL, mixed(SKY, BONE, 0.2)),
                                       (OCHRE, mixed(OCHRE, BONE, 0.5)))):
        x, y, r = each * (i + 0.5), high * 0.53, min(each * 0.44, high * 0.42)
        squash = (1.0, 1.08, 0.94)[i]
        pic.round(x, y, r * 1.06, INK, 30, squash)
        pic.round(x, y, r, left, 30, squash)
        pic.round(x, y, r, right, 16, squash, start=-90, sweep=180)
        pic.fill([(x - 0.02, y + r * 0.35), (x + r * 0.28, y - r * 0.28), (x - 0.02, y - r * 0.22)], INK)
        for s in (-1, 1):
            at = x + s * r * 0.42
            pic.round(at, y + r * 0.26, r * 0.19, BONE, 14, 0.7 if (i + s) % 2 else 1.0)
            pic.round(at + r * 0.05, y + r * 0.26, r * 0.09, INK, 9)
            pic.band([(at - r * 0.24, y + r * (0.5 + 0.08 * s * (i - 1))), (at, y + r * 0.62),
                      (at + r * 0.24, y + r * (0.5 - 0.08 * s * (i - 1)))],
                     0.07, INK, 3)
        bend = (-0.16, 0.14, 0.0)[i]
        pic.band([(x - r * 0.4, y - r * 0.5), (x, y - r * (0.5 - bend)), (x + r * 0.4, y - r * 0.5)],
                 [0.05, 0.13, 0.05], INK, 4)
        pic.round(x - r * 0.62, y - r * 0.12, r * 0.13, ACCENT if i == 1 else ROSE, 10)
        pic.round(x + r * 0.62, y - r * 0.12, r * 0.13, ACCENT if i == 1 else ROSE, 10)
    return pic


def throw_ups(wide, high, seed, many=2, tops=0.85):
    """Quick work: a few names one beside the other, older paint below."""
    rng = np.random.default_rng(seed)
    pic = Picture(wide, high)
    fills = [(mixed(SKY, BONE, 0.3), PETROL, None), (mixed(ROSE, BONE, 0.2), PLUM, mixed(BONE, ROSE, 0.2)),
             (ACCENT, INK, None), (mixed(OCHRE, BONE, 0.3), INK, mixed(CORAL, BONE, 0.3)),
             (mixed(TEAL, BONE, 0.15), INK, mixed(SKY, BONE, 0.5)), (BONE, INK, None),
             (mixed(CORAL, BONE, 0.15), INK, None)]
    for _ in range(many + 1):
        x, w = rng.uniform(0.0, wide * 0.7), rng.uniform(1.0, 2.6)
        y, h = high * rng.uniform(0.1, 0.4), high * rng.uniform(0.18, 0.42)
        pic.soft([(x, y), (x + w / 2, y - 0.08), (x + w, y), (x + w, y + h), (x + w / 2, y + h + 0.07), (x, y + h)],
                 mixed(fills[int(rng.integers(2))][0], (0.55, 0.55, 0.53), 0.6), 3)
    each = wide / many
    for i in range(many):
        fill, line, glow = fills[int(rng.integers(len(fills)))]
        w, h = each * rng.uniform(0.66, 0.86), min(high * rng.uniform(0.42, 0.6), each * 0.55)
        x, y = each * i + (each - w) * rng.uniform(0.3, 0.7), rng.uniform(high * 0.1, max(high * tops - h, high * 0.12))
        bubbles(pic, x, y, w, h, fill, line, rng, glow, count=max(3, round(w / h * 1.5)))
        pic.drips(x + 0.1, x + w - 0.1, y + 0.05, line, rng, 3, (0.1, max(y - 0.05, 0.12)), (0.012, 0.025))
    scribbles(pic, rng, round(wide / 1.6))
    return pic


def barrier(wide, high, kind):
    """Something simple for a low wall: stripes, waves, peaks, dots, a
    caterpillar or a fish."""
    pic = Picture(wide, high)
    mid = high / 2
    if kind == 0:
        pic.box(0.0, 0.1, wide, high - 0.06, BONE)
        for x in np.arange(-0.4, wide, 0.42):
            pic.fill([(x, 0.1), (x + 0.21, 0.1), (x + 0.61, high - 0.06), (x + 0.4, high - 0.06)], PETROL)
    elif kind == 1:
        x = np.linspace(0.0, wide, 25)
        for k, tone in enumerate((SKY, TEAL, PETROL)):
            top = high * (0.86 - 0.24 * k)
            pic.fill([(0.0, 0.05), (wide, 0.05)]
                     + [(a, top + 0.06 * math.sin(a * 5.0 + k * 1.9)) for a in x[::-1]], tone)
        pic.ball(wide * 0.68, high * 0.62, 0.17, turn=14)
    elif kind == 2:
        pic.box(0.0, 0.06, wide, high - 0.04, mixed(PLUM, INK, 0.25))
        count = 6
        for k in range(count):
            a, c = wide * k / count, wide * (k + 1) / count
            pic.fill([(a, 0.06), (c, 0.06), ((a + c) / 2, high * 0.84)], [CORAL, OCHRE, TEAL, BONE][k % 4])
            pic.fill([((a + c) / 2, 0.06), (c, 0.06), ((a + c) / 2, high * 0.84)],
                     mixed([CORAL, OCHRE, TEAL, BONE][k % 4], INK, 0.22))
    elif kind == 3:
        pic.box(0.0, 0.06, wide, high - 0.04, mixed(OCHRE, BONE, 0.2))
        for k in range(5):
            x = wide * (k + 0.5) / 5
            pic.round(x, mid, 0.19, [CORAL, PETROL, BONE, TEAL, PLUM][k], 18)
            pic.round(x, mid, 0.09, [BONE, ACCENT, CORAL, INK, OCHRE][k], 12)
    elif kind == 4:
        pic.box(0.0, 0.06, wide, high - 0.04, mixed(SKY, BONE, 0.45))
        for k in range(7):
            x = 0.3 + k * (wide - 0.75) / 6
            y = 0.32 + 0.09 * math.sin(k * 1.5)
            pic.round(x, y - 0.17, 0.04, INK, 8)
            pic.round(x, y, 0.2, mixed(LEAF, INK, 0.3), 18)
            pic.round(x, y, 0.175, [LEAF, mixed(LEAF, BONE, 0.3)][k % 2], 18)
        x = wide - 0.43
        y = 0.32 + 0.09 * math.sin(9.0)
        pic.round(x + 0.05, y + 0.06, 0.055, BONE, 10)
        pic.round(x + 0.07, y + 0.06, 0.026, INK, 7)
        for d in (-0.03, 0.08):
            pic.band([(x + d, y + 0.16), (x + d * 2, y + 0.3)], 0.022, INK, 1)
    else:
        pic.box(0.0, 0.06, wide, high - 0.04, mixed(TEAL, INK, 0.35))
        for k, x in enumerate((wide * 0.24, wide * 0.58, wide * 0.88)):
            tone, s = [CORAL, OCHRE, BONE][k], [1.0, 0.8, 0.6][k]
            pic.fill([(x - 0.24 * s, mid), (x - 0.46 * s, mid + 0.17 * s), (x - 0.4 * s, mid),
                      (x - 0.46 * s, mid - 0.17 * s)], tone)
            pic.round(x, mid, 0.3 * s, tone, 18, 0.62)
            pic.round(x + 0.15 * s, mid + 0.04 * s, 0.04, INK, 8)
    return pic


def scribbles(pic, rng, many, high=None):
    """Small signs drawn in one go: crowns, arrows, spirals, hearts."""
    high = high or pic.high
    for _ in range(many):
        x, y, s = rng.uniform(0.3, pic.wide - 0.3), high * rng.uniform(0.18, 0.86), rng.uniform(0.14, 0.26)
        paint = [INK, BONE, mixed(CORAL, INK, 0.2), PETROL, ACCENT][int(rng.integers(5))]
        kind = int(rng.integers(5))
        if kind == 0:
            pic.fill([(x - s, y - s * 0.6), (x + s, y - s * 0.6), (x + s * 1.1, y + s * 0.7), (x + s * 0.5, y),
                      (x, y + s * 0.9),
                      (x - s * 0.5, y), (x - s * 1.1, y + s * 0.7)], paint)
        elif kind == 1:
            pic.band([(x - s * 1.6, y - s * 0.5), (x, y + s * 0.2), (x + s * 1.3, y)], 0.045, paint, 3)
            pic.fill([(x + s * 1.2, y + s * 0.4), (x + s * 1.9, y - s * 0.05), (x + s * 1.15, y - s * 0.4)], paint)
        elif kind == 2:
            pic.band([(x + math.cos(t * 1.1) * s * (0.15 + t * 0.14), y + math.sin(t * 1.1) * s * (0.15 + t * 0.14))
                      for t in range(9)], 0.04, paint, 2)
        elif kind == 3:
            pic.fill(smooth([(x, y - s), (x + s, y + s * 0.15), (x + s * 0.55, y + s * 0.8), (x, y + s * 0.4),
                             (x - s * 0.55, y + s * 0.8), (x - s, y + s * 0.15)], 3), paint)
        else:
            pic.fill([(x - s, y - s * 0.2), (x + s * 0.15, y - s * 0.1), (x - s * 0.1, y - s), (x + s, y + s * 0.3),
                      (x - s * 0.1, y + s * 0.12), (x + s * 0.2, y + s)], paint)


def pier(round_, high, front, kind, seed):
    """Paint all the way round a pier, `round_` metres long; `front` is the
    middle of the side that looks at the pitch."""
    rng = np.random.default_rng(seed)
    pic = Picture(round_, high)
    f = front
    if kind == "eyes":
        pic.box(0, 0.35, round_, 3.6, mixed(PETROL, INK, 0.1))
        pic.box(0, 3.45, round_, 3.75, ACCENT)
        for k in range(3):
            y = 0.95 + k * 0.95
            tone = [CORAL, BONE, OCHRE][k]
            pic.soft([(f - 0.8, y), (f - 0.3, y + 0.34), (f + 0.3, y + 0.34), (f + 0.8, y), (f + 0.3, y - 0.34),
                      (f - 0.3, y - 0.34)], tone, 4)
            pic.round(f, y, 0.25, INK, 16)
            pic.round(f, y, 0.14, [BONE, TEAL, CORAL][k], 12)
            pic.round(f, y, 0.06, INK, 7)
            for d in (1.95, -1.95):
                pic.round(f + d, y, 0.4, tone, 18)
                pic.round(f + d, y, 0.26, mixed(PETROL, INK, 0.1), 16)
        pic.drips(0.1, round_ - 0.1, 0.38, mixed(PETROL, INK, 0.1), rng, 9, (0.05, 0.25))
    elif kind == "stripes":
        tones = [CORAL, OCHRE, BONE, TEAL, PETROL]
        for k, tone in enumerate(tones):
            low = 0.35 + k * 0.62
            top = low + 0.66
            x = np.linspace(0.0, round_, 30)
            wave = [(a, top + 0.2 * math.sin(a / round_ * 4 * math.pi + k * 0.3)) for a in x]
            under = [(a, low + 0.2 * math.sin(a / round_ * 4 * math.pi + k * 0.3 - 0.3)) for a in x]
            pic.fill(under + wave[::-1], tone)
        pic.round(f, 2.2, 0.62, INK, 26)
        pic.ball(f, 2.2, 0.56, turn=8)
        pic.drips(0.1, round_ - 0.1, 0.4, CORAL, rng, 10, (0.08, 0.3))
    elif kind == "cat":
        pic.box(0, 0.35, round_, 2.9, mixed(OCHRE, BONE, 0.25))
        for d in (0.0, round_ / 2):
            x = (f + d) % round_
            pic.fill([(x - 0.72, 1.6), (x - 0.78, 3.35), (x - 0.25, 2.75), (x + 0.25, 2.75), (x + 0.78, 3.35),
                      (x + 0.72, 1.6)], INK)
            pic.round(x, 1.85, 0.82, INK, 26, 0.95)
            pic.fill([(x - 0.62, 2.5), (x - 0.66, 3.0), (x - 0.4, 2.68)], ROSE)
            pic.fill([(x + 0.62, 2.5), (x + 0.4, 2.68), (x + 0.66, 3.0)], ROSE)
            for s in (-1, 1):
                pic.soft([(x + s * 0.12, 1.95), (x + s * 0.34, 2.2), (x + s * 0.6, 2.05), (x + s * 0.34, 1.84)],
                         ACCENT, 4)
                pic.round(x + s * 0.34, 2.02, 0.075, INK, 8, 1.9)
                for k in (-1, 0, 1):
                    pic.band([(x + s * 0.3, 1.52 + k * 0.05), (x + s * 0.72, 1.55 + k * 0.17)], 0.03, BONE, 1)
            pic.fill([(x - 0.1, 1.68), (x, 1.56), (x + 0.1, 1.68)], ROSE)
            pic.band([(x - 0.2, 1.52), (x, 1.43), (x + 0.2, 1.52)], 0.04, BONE, 3)
        pic.drips(0.1, round_ - 0.1, 0.4, mixed(OCHRE, BONE, 0.25), rng, 8, (0.05, 0.28))
    elif kind == "leaves":
        pic.box(0, 0.35, round_, 3.3, mixed(PLUM, INK, 0.25))
        n = 9
        for row in range(4):
            for i in range(n):
                x = (i + 0.5 * (row % 2)) * round_ / n
                y = 0.35 + row * 0.72
                tone = [LEAF, TEAL, mixed(LEAF, OCHRE, 0.5), ACCENT][(i * 2 + row * 3) % 4]
                pic.soft([(x, y), (x + 0.26, y + 0.36), (x, y + 0.95), (x - 0.26, y + 0.36)], tone, 4)
                pic.band([(x, y + 0.05), (x, y + 0.8)], [0.045, 0.01], mixed(PLUM, INK, 0.25), 1)
        pic.round(f, 2.1, 0.5, CORAL, 20)
        pic.round(f, 2.1, 0.33, BONE, 16)
        pic.round(f, 2.1, 0.17, INK, 12)
    elif kind == "blocks":
        tones = [SKY, BONE, CORAL, PETROL, OCHRE, TEAL, ROSE]
        n = 8
        for row in range(5):
            for i in range(n):
                x0, x1 = i * round_ / n, (i + 1) * round_ / n
                y0, y1 = 0.35 + row * 0.58, 0.93 + row * 0.58
                a, c = tones[(i * 3 + row * 2) % 7], tones[(i + row * 4 + 3) % 7]
                if (i + row) % 2:
                    pic.fill([(x0, y0), (x1, y0), (x1, y1)], a)
                    pic.fill([(x0, y0), (x1, y1), (x0, y1)], c)
                else:
                    pic.fill([(x0, y0), (x1, y0), (x0, y1)], a)
                    pic.fill([(x1, y0), (x1, y1), (x0, y1)], c)
        pic.star(f, 2.05, 0.85, INK, 5, 0.45)
        pic.star(f, 2.05, 0.68, ACCENT, 5, 0.45)
    else:
        rough = throw_ups(round_, 2.6, seed, 3, 0.95)
        pic._shapes, pic._tones = rough._shapes, rough._tones
    return pic
