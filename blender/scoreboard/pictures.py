# SPDX-License-Identifier: GPL-2.0-or-later
"""What is written on the scoreboards of an empty lot:

    figures.webp   the letters and figures on the plates of the second board,
                   white on black, each in a cell: A to Z, then 0 to 9
    chalk.webp     above, the slate of the first board with what stays on it;
                   below, its figures in chalk, white on black
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
sys.path.insert(0, os.path.join(ROOT, "blender", "stands"))
import texture_kit as kit  # noqa: E402
from letters import LETTERS, arc  # noqa: E402
from signs import Canvas  # noqa: E402

## As in godot/match/shaders/scoreboard.gdshader: the size of a cell, how many
## of them are in a row, and how high the slate is.
CELL = (128, 192)
ACROSS = 8
SLATE = (1024, 616)
SIGNS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

## Figures as the letters are: width, and strokes in a box that is 1 high.
FIGURES = {
    "0": (0.58, [arc(0.29, 0.70, 0.29, 0.30, 0, 180, 14) + arc(0.29, 0.30, 0.29, 0.30, 180, 360, 14)
                 + [(0.58, 0.70)]]),
    "1": (0.30, [[(0, 0.78), (0.24, 1), (0.24, 0)]]),
    "2": (0.56, [arc(0.28, 0.72, 0.28, 0.28, 165, -25, 16) + [(0.0, 0.0), (0.56, 0.0)]]),
    "3": (0.56, [arc(0.27, 0.75, 0.25, 0.25, 155, -80, 14) + [(0.22, 0.53)],
                 [(0.22, 0.53)] + arc(0.27, 0.265, 0.29, 0.265, 80, -155, 16)]),
    "4": (0.60, [[(0.44, 0), (0.44, 1), (0, 0.30), (0.60, 0.30)]]),
    "5": (0.56, [[(0.50, 1), (0.08, 1), (0.04, 0.56)]
                 + arc(0.27, 0.31, 0.29, 0.31, 118, -150, 18)]),
    "6": (0.58, [[(0.46, 1), (0.16, 0.62)] + arc(0.29, 0.30, 0.29, 0.30, 150, 510, 26)]),
    "7": (0.54, [[(0, 1), (0.54, 1), (0.18, 0)]]),
    "8": (0.58, [arc(0.29, 0.765, 0.235, 0.235, 270, -90, 24),
                 arc(0.29, 0.27, 0.29, 0.27, 90, 450, 26)]),
    "9": (0.58, [arc(0.29, 0.70, 0.29, 0.30, 330, -30, 26) + [(0.42, 0.38), (0.12, 0)]]),
}


def strokes(sign, middle, foot, size, brush, widest):
    """The strokes of a sign around `middle`, no wider than `widest`."""
    wide, parts = (FIGURES if sign in FIGURES else LETTERS)[sign]
    inside = size - brush
    across = min(inside * 1.0, (widest - brush) / max(wide, 0.01))
    return [np.stack([middle + (np.array(p)[:, 0] - wide / 2) * across,
                      foot - brush / 2 - np.array(p)[:, 1] * inside], -1) for p in parts]


def plates():
    w, h = CELL
    sheet = np.zeros((h * 5, w * ACROSS))
    for i, sign in enumerate(SIGNS):
        c = Canvas(w, h, "000000")
        for p in strokes(sign, w / 2, h - 17, h - 34, 25, w - 18):
            c.stroke(p, 25, "ffffff", 2.6)
        x, y = i % ACROSS * w, i // ACROSS * h
        sheet[y:y + h, x:x + w] = c.picture[..., 0]
    return sheet


def chalked(canvas, lines, brush, colour, seed, strength=0.95):
    """Lines in chalk: a dry stick skips over the grain of the slate."""
    grain = kit.clouds((canvas.h, canvas.w), 9, seed, 0.9, stretch=(1.0, 1.6))
    before = canvas.picture.copy()
    for p in lines:
        canvas.stroke(p, brush, colour, 2.4)
    keeps = kit.smoothstep(0.16, 0.56, grain)[..., None] * strength
    canvas.picture = before + (canvas.picture - before) * keeps


def hand(points, seed, by):
    """The same line, not drawn with a ruler."""
    p = np.asarray(points, float)
    steps = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    at = np.linspace(0, steps[-1], max(3, int(steps[-1] / 9)))
    q = np.stack([np.interp(at, steps, p[:, k]) for k in (0, 1)], -1)
    rng = np.random.default_rng(seed)
    a, b = rng.uniform(0, 6.3, 2)
    return q + by * np.stack([np.sin(at / 31 + a), np.sin(at / 43 + b)], -1)


def slate():
    w, h = SLATE
    c = Canvas(w, h, "262c2b")
    # The dust of what has been wiped away, in the sweeps of a rag.
    rng = np.random.default_rng(31)
    dust = kit.clouds((h, w), 150, 311, 1.7, stretch=(1.6, 1.0))
    swept = Canvas(w, h, "000000")
    for _ in range(15):
        x, y, r = rng.uniform(0, w), rng.uniform(170, h), rng.uniform(120, 260)
        a = rng.uniform(0.1, 0.9)
        sweep = [(x + r * np.cos(t), y - r * 0.45 * np.sin(t)) for t in np.linspace(a, a + 1.7, 14)]
        swept.stroke(sweep, 62, "ffffff", 2.0, 0.24)
    trails = kit.clouds((h, w), 40, 314, 1.0, stretch=(6.0, 1.0))
    c.picture += (kit.blur(swept.picture[..., 0], 2.2) * 0.20 * (0.4 + 1.2 * trails)
                  + (dust - 0.40) * 0.15)[..., None]
    words = []
    for k, (word, long) in enumerate((("HOME", 330), ("GUESTS", 410))):
        x = w * (0.25 + 0.5 * k)
        wide = sum(LETTERS[s][0] for s in word)
        room = long / (wide + 0.24 * (len(word) - 1))
        at = x - long / 2
        for i, s in enumerate(word):
            foot = 140 + (6, -2, 3, -4, 2, 4)[i]
            for j, p in enumerate(LETTERS[s][1]):
                p = np.array(p) * (room, 100)
                words.append(hand(np.stack([at + p[:, 0], foot - p[:, 1]], -1),
                                  i * 7 + j + k * 50, 1.6))
            at += (LETTERS[s][0] + 0.24) * room
    chalked(c, words, 17, "f3f1e8", 312)
    rules = [hand([(w / 2 + 4, 34), (w / 2 - 3, h - 40)], 91, 3.0),
             hand([(52, 178), (w / 2 - 34, 170)], 92, 2.5),
             hand([(w / 2 + 34, 173), (w - 50, 180)], 93, 2.5)]
    chalked(c, rules, 9, "e9cf74", 313)
    # Older and darker towards the frame.
    y, x = np.mgrid[0:h, 0:w] + 0.5
    edge = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y))
    c.picture *= (0.72 + 0.28 * kit.smoothstep(0, 46, edge))[..., None]
    return c.picture


def chalk():
    w, h = CELL
    sheet = np.zeros((SLATE[1] + 2 * h + 24, 1024, 3))
    sheet[:SLATE[1]] = slate()
    for i in range(10):
        c = Canvas(w, h, "000000")
        lines = [hand(p, 400 + i * 5 + j, 1.8) for j, p in enumerate(
            strokes(str(i), w / 2, h - 12, h - 24, 23, w - 20))]
        chalked(c, lines, 23, "ffffff", 330 + i, 1.0)
        x, y = i % ACROSS * w, SLATE[1] + 24 + i // ACROSS * h
        sheet[y:y + h, x:x + w] = c.picture
    return sheet


def main(out):
    kit.save(os.path.join(out, "figures.webp"), plates(), 90)
    kit.save(os.path.join(out, "chalk.webp"), chalk(), 88)
