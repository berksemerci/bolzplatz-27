# SPDX-License-Identifier: GPL-2.0-or-later
"""Small textures that repeat over the figure, and the digits of the shirt
numbers.

`detail.webp` holds two patterns side by side in its channels: the knit of the
cloth (red and green are its normal) and the pores of the skin (blue and alpha
are theirs). `digits.webp` holds the figures 0 to 9 as distances to their
edge, so that a number is sharp from the stands and from up close.
"""
import os

import numpy as np

from bake import write_webp
from fields import spline
from scene import OUT

DIGIT_CELL = (96, 144)


def _normal(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-dx, -dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n[..., :2] * .5 + .5


def _tiling_noise(size, cells, seed):
    """Soft noise that repeats after `size` pixels."""
    rng = np.random.default_rng(seed)
    grid = rng.uniform(0, 1, (cells, cells))
    u = np.arange(size) / size * cells
    i = u.astype(int)
    f = u - i
    f = f * f * (3 - 2 * f)
    j = (i + 1) % cells
    a = grid[i][:, i] * (1 - f)[None] + grid[i][:, j] * f[None]
    b = grid[j][:, i] * (1 - f)[None] + grid[j][:, j] * f[None]
    return a * (1 - f)[:, None] + b * f[:, None]


def knit(size=256, cells=8):
    """The mesh knit of a sports shirt: small round holes in staggered rows
    between raised threads."""
    y, x = np.mgrid[0:size, 0:size] / size * cells
    height = np.zeros((size, size))
    for ox, oy in ((0, 0), (.5, .5)):
        dx = (x + ox) % 1 - .5
        dy = (y + oy) % 1 - .5
        hole = np.exp(-((dx / .21) ** 2 + (dy / .16) ** 2))
        height -= hole
    thread = np.sin((x * 6) * 2 * np.pi) * .5 + .5
    height += .16 * thread * (.6 + .4 * np.sin(y * 4 * np.pi))
    height += .10 * (_tiling_noise(size, 32, 3) - .5)
    return _normal(height, 2.2)


def pores(size=256):
    height = np.zeros((size, size))
    rng = np.random.default_rng(8)
    y, x = np.mgrid[0:size, 0:size].astype(float)
    for px, py in rng.uniform(0, size, (520, 2)):
        dx = (x - px + size / 2) % size - size / 2
        dy = (y - py + size / 2) % size - size / 2
        height -= np.exp(-(dx * dx + dy * dy) / rng.uniform(2.0, 6.5)) * rng.uniform(.3, 1)
    height += .9 * (_tiling_noise(size, 40, 5) - .5) + .6 * (_tiling_noise(size, 90, 6) - .5)
    return _normal(height, .9)


# --- digits -----------------------------------------------------------------------

def _arc(cx, cy, rx, ry, start, end, steps=24, square=2.5):
    """Part of a rounded box; angles in degrees, counted from the right,
    anticlockwise."""
    a = np.radians(np.linspace(start, end, steps))
    c, s = np.cos(a), np.sin(a)
    k = (np.abs(c) ** square + np.abs(s) ** square) ** (-1 / square)
    return np.stack([cx + rx * c * k, cy + ry * s * k], 1)


def _strokes():
    """The middle lines of the strokes of each digit, in a cell one high and
    two thirds wide around the origin."""
    w, top, low = .200, .375, -.375
    line = lambda *p: np.array(p, float)
    r = .195
    return [
        [_arc(0, 0, w, top, 0, 360, 72)],
        [line((-.115, .245), (.030, top)), line((.030, top), (.030, low))],
        [np.vstack([_arc(0, top - r, w, r, 172, -28), [(-w, low)]]), line((-w, low), (w, low))],
        [_arc(0, top - .18, w * .94, .18, 165, -90), _arc(0, low + .205, w, .205, 90, -165),
         line((-.035, .017), (.0, .017))],
        [line((.075, low), (.075, top)), line((.045, top), (-w, -.150)),
         line((-w, -.150), (w + .02, -.150))],
        [line((w * .88, top), (-w * .84, top)), line((-w * .84, top), (-w * .92, .035)),
         np.vstack([[(-w * .92, .035)], _arc(0, low + .235, w, .235, 118, -162)])],
        [_arc(0, low + .220, w, .220, 0, 360, 60),
         np.vstack([[(-w, low + .220)], [(-w, .120)], _arc(0, top - .22, w, .22, 180, 28)])],
        [line((-w, top), (w, top)), spline([(w, top), (.045, .05), (-.050, low)], 12)],
        [_arc(0, top - .175, w * .92, .175, 0, 360, 60), _arc(0, low + .205, w, .205, 0, 360, 60)],
        [_arc(0, top - .220, w, .220, 0, 360, 60),
         np.vstack([[(w, top - .220)], [(w, -.120)], _arc(0, low + .22, w, .22, 0, -152)])],
    ]


def digits(half=.066, reach=.14):
    """All digits in one row. A pixel is a half on the edge of a digit, more
    inside, and changes by a half over `reach` of its height."""
    w, h = DIGIT_CELL
    y, x = np.mgrid[0:h, 0:w]
    px = (x + .5) / w * (2 / 3) - 1 / 3
    py = (y + .5) / h - .5
    cells = []
    for strokes in _strokes():
        d = np.full((h, w), 9.0)
        for s in strokes:
            for a, b in zip(s[:-1], s[1:]):
                e = b - a
                t = np.clip(((px - a[0]) * e[0] + (py - a[1]) * e[1]) / max(e @ e, 1e-12), 0, 1)
                d = np.minimum(d, np.hypot(px - a[0] - e[0] * t, py - a[1] - e[1] * t))
        cells.append(np.clip(.5 - (d - half) / (2 * reach), 0, 1))
    return np.concatenate(cells, 1)


def build():
    write_webp(os.path.join(OUT, 'detail.webp'), np.dstack([knit(), pores()]), 100)
    write_webp(os.path.join(OUT, 'digits.webp'), digits()[..., None], 100)
