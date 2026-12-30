# SPDX-License-Identifier: GPL-2.0-or-later
"""Noise and small image tools for the textures of the harbour.

Everything here works on square arrays of numbers that repeat without a seam:
row 0 is the top of the picture, a value is a float. Imported by textures.py;
there is nothing to run in this file.
"""
import numpy as np


def _frequencies(size, stretch=(1.0, 1.0)):
    """How many waves each term of the Fourier transform has along the picture."""
    fy = np.fft.fftfreq(size)[:, None] * size * stretch[1]
    fx = np.fft.rfftfreq(size)[None, :] * size * stretch[0]
    return np.sqrt(fx * fx + fy * fy)


def even(field):
    """Spreads the values of a field evenly over 0 to 1."""
    order = np.argsort(np.argsort(field, axis=None))
    return (order.reshape(field.shape) + 0.5) / field.size


def fractal(size, seed, low=2.0, high=None, fall=1.0, stretch=(1.0, 1.0)):
    """Fractal noise from `low` to `high` waves across the picture.

    `fall` says how quickly the small waves get weaker, `stretch` draws the
    pattern out along x or y that many times. The values have a mean of 0 and a spread of 1.
    """
    rng = np.random.default_rng(seed)
    f = _frequencies(size, stretch)
    high = high or size / 2
    gain = np.where(f > 0.0, np.maximum(f, 1e-6) ** -(fall + 1.0), 0.0)
    gain = gain * 1.0 / (1.0 + (low / np.maximum(f, 1e-6)) ** 8)
    gain = gain * 1.0 / (1.0 + (f / high) ** 8)
    field = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((size, size))) * gain, (size, size))
    field -= field.mean()
    return field / field.std()


def blur(field, radius):
    """Gaussian blur; `radius` in pixels."""
    f = _frequencies(field.shape[0]) / field.shape[0]
    return np.fft.irfft2(np.fft.rfft2(field) * np.exp(-2.0 * (np.pi * radius * f) ** 2), field.shape)


def shift(field, dx, dy):
    """The field as it looks when every point is read `dx`, `dy` pixels away."""
    size = field.shape[0]
    y, x = np.mgrid[0:size, 0:size].astype(np.float64)
    x = (x + dx) % size
    y = (y + dy) % size
    x0 = np.floor(x).astype(int)
    y0 = np.floor(y).astype(int)
    tx = x - x0
    ty = y - y0
    x0 %= size
    y0 %= size
    x1 = (x0 + 1) % size
    y1 = (y0 + 1) % size
    return ((field[y0, x0] * (1 - tx) + field[y0, x1] * tx) * (1 - ty)
            + (field[y1, x0] * (1 - tx) + field[y1, x1] * tx) * ty)


def step(low, high, x):
    """0 below `low`, 1 above `high`, and a soft way from one to the other."""
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def mix(a, b, t):
    return a * (1.0 - t) + b * t


def cells(size, across, down, seed, jitter=0.85):
    """Points strewn over a grid: the distance to the nearest and the second
    nearest one, in cells, and a random number for each cell."""
    rng = np.random.default_rng(seed)
    px = rng.random((down, across)) * jitter + (1 - jitter) * 0.5
    py = rng.random((down, across)) * jitter + (1 - jitter) * 0.5
    own = rng.random((down, across))
    y, x = np.mgrid[0:size, 0:size].astype(np.float64)
    x = (x + 0.5) / size * across
    y = (y + 0.5) / size * down
    cx = np.floor(x).astype(int)
    cy = np.floor(y).astype(int)
    first = np.full((size, size), 9.0)
    second = np.full((size, size), 9.0)
    chosen = np.zeros((size, size))
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            ix = (cx + ox) % across
            iy = (cy + oy) % down
            d = np.hypot(cx + ox + px[iy, ix] - x, cy + oy + py[iy, ix] - y)
            nearer = d < first
            second = np.where(nearer, first, np.minimum(second, d))
            chosen = np.where(nearer, own[iy, ix], chosen)
            first = np.where(nearer, d, first)
    return first, second, chosen


def colour(*rgb):
    """A colour given as it is seen on a screen (0 to 1), as light."""
    c = np.array(rgb, dtype=np.float64)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def paint(value, stops):
    """Colours along a ramp: `stops` is a list of (value, colour)."""
    at = [s[0] for s in stops]
    return np.stack([np.interp(value, at, [s[1][k] for s in stops]) for k in range(3)], axis=-1)


def cover(base, top, amount):
    """Lays a colour over a picture where `amount` is 1."""
    return base * (1.0 - amount[..., None]) + np.asarray(top) * amount[..., None]


def slopes(height, metres):
    """The normal of a surface from its height, both in metres, as x and y
    from -1 to 1. x points right and y up in the picture."""
    pixel = metres / height.shape[0]
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / (2 * pixel)
    dy = (np.roll(height, 1, 0) - np.roll(height, -1, 0)) / (2 * pixel)
    long = np.sqrt(dx * dx + dy * dy + 1.0)
    return -dx / long, -dy / long


def hollows(height, radius):
    """How deep a point lies under what is around it, in the units of height."""
    return np.maximum(blur(height, radius) - height, 0.0)
