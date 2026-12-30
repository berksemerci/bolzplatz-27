# SPDX-License-Identifier: GPL-2.0-or-later
"""Letters of our own for painted signs. A letter is a few strokes in a box
that is 1 high; a brush runs along them, and its shape makes the style.
"""

import numpy as np


def arc(cx, cy, rx, ry, a0, a1, steps=14):
    """Part of an oval, its angles in degrees against the clock from the right."""
    a = np.radians(np.linspace(a0, a1, steps))
    return [(cx + rx * np.cos(t), cy + ry * np.sin(t)) for t in a]


def _bowl(x, y0, y1, right):
    """The round part of a D, a P or a B: out from x and back to it."""
    r = (y1 - y0) / 2
    bend = min(right - x, r * 1.0)
    return [(x, y1)] + arc(right - bend, y1 - r, bend, r, 90, -90) + [(x, y0)]


## Width, and the strokes.
LETTERS = {
    "A": (0.66, [[(0, 0), (0.33, 1), (0.66, 0)], [(0.12, 0.30), (0.54, 0.30)]]),
    "B": (0.56, [[(0, 0), (0, 1)], _bowl(0, 0.53, 1.0, 0.50), _bowl(0, 0.0, 0.53, 0.56)]),
    "C": (0.60, [arc(0.32, 0.5, 0.32, 0.5, 52, 308, 22)]),
    "D": (0.60, [[(0, 0), (0, 1)], _bowl(0, 0.0, 1.0, 0.60)]),
    "E": (0.48, [[(0.48, 1), (0, 1), (0, 0), (0.48, 0)], [(0, 0.52), (0.40, 0.52)]]),
    "F": (0.46, [[(0.46, 1), (0, 1), (0, 0)], [(0, 0.50), (0.38, 0.50)]]),
    "G": (0.62, [arc(0.32, 0.5, 0.32, 0.5, 52, 345, 22) + [(0.62, 0.45), (0.38, 0.45)]]),
    "H": (0.58, [[(0, 0), (0, 1)], [(0.58, 0), (0.58, 1)], [(0, 0.51), (0.58, 0.51)]]),
    "I": (0.0, [[(0, 0), (0, 1)]]),
    "J": (0.42, [[(0.42, 1), (0.42, 0.26)] + arc(0.21, 0.24, 0.21, 0.24, 0, -170)]),
    "K": (0.56, [[(0, 0), (0, 1)], [(0.54, 1), (0.02, 0.42)], [(0.20, 0.62), (0.56, 0)]]),
    "L": (0.46, [[(0, 1), (0, 0), (0.46, 0)]]),
    "M": (0.74, [[(0, 0), (0.04, 1), (0.37, 0.28), (0.70, 1), (0.74, 0)]]),
    "N": (0.60, [[(0, 0), (0, 1), (0.60, 0), (0.60, 1)]]),
    "O": (0.66, [arc(0.33, 0.5, 0.33, 0.5, 0, 360, 28)]),
    "P": (0.54, [[(0, 0), (0, 1)], _bowl(0, 0.44, 1.0, 0.54)]),
    "Q": (0.66, [arc(0.33, 0.5, 0.33, 0.5, 0, 360, 28), [(0.40, 0.26), (0.66, -0.06)]]),
    "R": (0.57, [[(0, 0), (0, 1)], _bowl(0, 0.47, 1.0, 0.54), [(0.26, 0.47), (0.57, 0)]]),
    "S": (0.54, [arc(0.28, 0.74, 0.25, 0.26, 35, 215, 14)[:-1]
                 + arc(0.27, 0.255, 0.27, 0.255, 62, -150, 16)]),
    "T": (0.58, [[(0, 1), (0.58, 1)], [(0.29, 1), (0.29, 0)]]),
    "U": (0.58, [[(0, 1), (0, 0.30)] + arc(0.29, 0.29, 0.29, 0.29, 180, 360) + [(0.58, 1)]]),
    "V": (0.62, [[(0, 1), (0.31, 0), (0.62, 1)]]),
    "W": (0.88, [[(0, 1), (0.21, 0), (0.44, 0.78), (0.67, 0), (0.88, 1)]]),
    "X": (0.58, [[(0, 0), (0.58, 1)], [(0, 1), (0.58, 0)]]),
    "Y": (0.60, [[(0, 1), (0.30, 0.46), (0.60, 1)], [(0.30, 0.46), (0.30, 0)]]),
    "Z": (0.54, [[(0, 1), (0.54, 1), (0, 0), (0.54, 0)]]),
    "&": (0.68, [[(0.68, 0), (0.17, 0.70)] + arc(0.32, 0.79, 0.19, 0.21, 200, -20)
                 + [(0.13, 0.42)] + arc(0.27, 0.23, 0.25, 0.23, 140, 300) + [(0.66, 0.42)]]),
    "'": (0.0, [[(0.02, 1), (0, 0.80)]]),
    ".": (0.0, [[(0, 0), (0, 0.01)]]),
    "-": (0.26, [[(0, 0.46), (0.26, 0.46)]]),
    " ": (0.20, []),
}


def write(text, height, brush, width=1.0, gap=0.0, slant=0.0, bounce=None):
    """The strokes of a line of text in pixels, from its lower left corner with
    y upwards, and how long it is. `brush` is how thick it is written: letters
    keep that much room. `bounce` gives letter i its lift and its turn."""
    strokes, x = [], brush / 2
    for i, sign in enumerate(text):
        wide, parts = LETTERS[sign]
        lift, turn = bounce(i) if bounce else (0.0, 0.0)
        middle = np.array((wide / 2, 0.5))
        c, s = np.cos(turn), np.sin(turn)
        for part in parts:
            p = np.array(part, float)
            p = (p - middle) @ np.array(((c, s), (-s, c))) + middle
            inside = height - brush
            q = np.stack([x + p[:, 0] * inside * width + p[:, 1] * inside * slant,
                          brush / 2 + p[:, 1] * inside + lift], -1)
            strokes.append(q)
        x += wide * (height - brush) * width + brush * 1.42 + gap
    return strokes, x - gap - brush * 0.92
