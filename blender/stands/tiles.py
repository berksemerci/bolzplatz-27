# SPDX-License-Identifier: GPL-2.0-or-later
"""The materials of the stands as tiles of two metres, all on two pictures:

    tiles_look.webp      red: tone, where 0.5 leaves a colour as it is; green:
                         where there is paint, or for timber the order in which
                         it comes off, low first; blue: cracks and knots
    tiles_surface.webp   red: roughness; green and alpha: the slope across and
                         up; blue: how open the point is

in the order of the stuffs of kit.py. Timber, steel, zinc, rust and concrete are
those of blender/pitch at half their size; the others are made here.
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import texture_kit as kit  # noqa: E402

PITCH = os.path.join(ROOT, "godot", "art", "models", "pitch")
OUT = os.path.join(ROOT, "godot", "art", "models", "stands")
SIZE = 512
SHAPE = (SIZE, SIZE)
ACROSS = 3
METRES = 2.0


def _half(a):
    """A picture at SIZE."""
    n = a.shape[0] // SIZE
    return a.reshape(SIZE, n, SIZE, n, -1).mean((1, 3))


def _borrowed(name, timber=False):
    surface = _half(kit.load(os.path.join(PITCH, name + "_surface.webp"))[..., :3])
    slopes = _half(kit.load(os.path.join(PITCH, name + "_normal.webp"))[..., :3])
    if timber:
        rough, crack = np.full(SHAPE, 0.8), surface[..., 2]
        return surface[..., 0], surface[..., 1], crack, rough, slopes, 1.0 - 0.4 * crack
    return (surface[..., 0], surface[..., 2], np.zeros(SHAPE), surface[..., 1], slopes,
            np.ones(SHAPE))


def _made(tone, cover, rough, height, open_=None):
    slopes = kit.normal_map(height, METRES / SIZE)
    return (tone, cover, np.zeros(SHAPE), rough, slopes, np.ones(SHAPE) if open_ is None else open_)


def plastic():
    """Seats that have seen many summers: bleached, scratched, dusty."""
    cloud = kit.clouds(SHAPE, 90, 1, 1.8) - 0.5
    fine = kit.clouds(SHAPE, 8, 2, 1.0) - 0.5
    scratch = np.zeros(SHAPE)
    rng = np.random.default_rng(3)
    for _ in range(150):
        x, y = rng.random(2) * SIZE
        a, long = rng.uniform(-0.6, 0.6), rng.uniform(8, 50)
        kit.stroke(scratch, [(x, y), (x + long * np.cos(a), y + long * np.sin(a))], 0.8,
                   rng.uniform(0.2, 0.9))
    tone = 0.5 + cloud * 0.10 + fine * 0.05 + scratch * 0.07
    return _made(tone, np.ones(SHAPE), 0.48 + cloud * 0.25 + scratch * 0.2, fine * 0.0008)


def sheet():
    """Corrugated sheets: waves that run along x, 8 cm apart, with a lap every
    metre, screws, and rust that has started from both."""
    y, x = (np.mgrid[0:SIZE, 0:SIZE] + 0.5) / SIZE * METRES
    wave = np.sin(2 * np.pi * y / 0.08)
    lap = np.abs((x + 0.02) % 1.0 - 0.02)
    screw = np.hypot((x - 0.06) % 1.0 - 0.0, ((y - 0.02) % 0.24) - 0.0)
    screw = np.minimum(screw, np.hypot((x - 0.06) % 1.0, 0.24 - (y - 0.02) % 0.24))
    cloud = kit.clouds(SHAPE, 60, 5, 1.6, stretch=(3.0, 1.0))
    fine = kit.clouds(SHAPE, 12, 6, 1.2, stretch=(3.0, 1.0))
    start = np.exp(-lap / 0.05) * 0.16 + np.exp(-screw / 0.03) * 0.2
    rust = kit.smoothstep(0.80, 0.86, cloud * 0.66 + fine * 0.28 + start)
    edge = np.exp(-(lap / 0.008) ** 2)
    head = np.clip(1.0 - (screw / 0.011) ** 2, 0, 1)
    tone = 0.5 + (cloud - 0.5) * 0.10 + (fine - 0.5) * 0.05 + 0.035 * wave - edge * 0.12 + head * 0.1
    tone = np.where(rust > 0.5, 0.34 + 0.4 * fine, tone)
    height = 0.0075 * wave + 0.0015 * (lap < 0.02) + head * 0.003
    return _made(tone, 1.0 - rust, 0.55 + 0.3 * rust + (cloud - 0.5) * 0.2, height,
                 0.80 + 0.20 * wave)


def cloth():
    weave = kit.clouds(SHAPE, 3, 7, 0.4) - 0.5
    fold = kit.clouds(SHAPE, 60, 8, 2.0) - 0.5
    tone = 0.5 + weave * 0.05 + fold * 0.09
    return _made(tone, np.ones(SHAPE), np.full(SHAPE, 0.92), fold * 0.006 + weave * 0.0006)


def plate():
    """Chequered steel plate: short bars, every other one across, bright where
    feet have rubbed them, dirt between them."""
    y, x = (np.mgrid[0:SIZE, 0:SIZE] + 0.5) / SIZE * METRES
    pitch = METRES / 40
    height = np.zeros(SHAPE)
    for k in range(2):
        u, v = (x + y) / pitch, (x - y) / pitch
        i, j = np.floor(u), np.floor(v)
        du, dv = u - i - 0.5, v - j - 0.5
        mine = (i + j) % 2 == k
        a, b = (du, dv) if k else (dv, du)
        bar = np.clip(1.0 - np.hypot(a / 0.44, b / 0.17), 0, 1)
        height = np.maximum(height, np.where(mine, np.minimum(bar * 2.2, 1.0), 0))
    dirt = kit.clouds(SHAPE, 80, 9, 1.8)
    fine = kit.clouds(SHAPE, 7, 10, 1.0)
    tone = 0.40 + height * 0.12 + (dirt - 0.5) * 0.16 + (fine - 0.5) * 0.08
    rust = kit.smoothstep(0.80, 0.86, kit.clouds(SHAPE, 34, 11, 1.4))
    return _made(np.where(rust > 0.5, 0.35 + 0.3 * fine, tone), 1.0 - rust,
                 0.62 - height * 0.16 + (dirt - 0.5) * 0.2, height * 0.0022)


def main():
    stuffs = [_borrowed("timber", True), _borrowed("steel"), _borrowed("zinc"), _borrowed("rust"),
              plastic(), sheet(), _borrowed("concrete"), cloth(), plate()]
    look = np.zeros((SIZE * ACROSS, SIZE * ACROSS, 3))
    surface = np.zeros((SIZE * ACROSS, SIZE * ACROSS, 4))
    for i, (tone, cover, crack, rough, slopes, open_) in enumerate(stuffs):
        y, x = i // ACROSS * SIZE, i % ACROSS * SIZE
        look[y:y + SIZE, x:x + SIZE] = np.stack([tone, cover, crack], -1)
        surface[y:y + SIZE, x:x + SIZE] = np.stack([rough, slopes[..., 0], open_, slopes[..., 1]], -1)
    kit.save(os.path.join(OUT, "tiles_look.webp"), look, 86)
    kit.save(os.path.join(OUT, "tiles_surface.webp"), surface, 86)


if __name__ == "__main__":
    main()
