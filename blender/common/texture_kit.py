# SPDX-License-Identifier: GPL-2.0-or-later
"""Textures made from numbers: noise that repeats without a seam, strokes,
normal maps, and saving pictures with Blender's own writers.

A picture is a numpy array of floats from 0 to 1, height by width (by
channels), its first row at the top. Everything repeats at its edges unless
a function says otherwise.
"""

import os

import bpy
import numpy as np


def smoothstep(low, high, x):
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def normalised(a, spread=2.5):
    """Brings noise to a mean of 0.5, with `spread` deviations to either end."""
    return np.clip(0.5 + (a - a.mean()) / (a.std() * 2.0 * spread + 1e-9), 0.0, 1.0)


def _frequencies(shape):
    fy = np.fft.fftfreq(shape[0])[:, None]
    fx = np.fft.rfftfreq(shape[1])[None, :]
    return fy, fx


def _filtered(shape, seed, spectrum):
    white = np.random.default_rng(seed).standard_normal(shape)
    return normalised(np.fft.irfft2(np.fft.rfft2(white) * spectrum, s=shape))


def blobs(shape, size, seed, stretch=(1.0, 1.0)):
    """Soft blobs about `size` pixels wide; `stretch` makes them longer in y, x."""
    fy, fx = _frequencies(shape)
    f2 = (fy * stretch[0]) ** 2 + (fx * stretch[1]) ** 2
    return _filtered(shape, seed, np.exp(-f2 * (size * 1.6) ** 2))


def clouds(shape, largest, seed, slope=1.7, stretch=(1.0, 1.0)):
    """Fractal noise whose largest forms are about `largest` pixels wide."""
    fy, fx = _frequencies(shape)
    f = np.sqrt((fy * stretch[0]) ** 2 + (fx * stretch[1]) ** 2)
    return _filtered(shape, seed, 1.0 / (f ** 2 + (0.5 / largest) ** 2) ** (slope * 0.5))


def grains(shape, cells, seed):
    """Worley noise: distance to the nearest and to the second nearest of
    cells[0] x cells[1] scattered points, in cells, and the number of the cell."""
    rng = np.random.default_rng(seed)
    ny, nx = cells
    jitter = rng.random((ny, nx, 2))
    y, x = np.mgrid[0:shape[0], 0:shape[1]]
    y = (y + 0.5) / shape[0] * ny
    x = (x + 0.5) / shape[1] * nx
    iy, ix = np.floor(y).astype(int), np.floor(x).astype(int)
    first = np.full(shape, 9.0)
    second = np.full(shape, 9.0)
    owner = np.zeros(shape, int)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            cy, cx = iy + dy, ix + dx
            j = jitter[cy % ny, cx % nx]
            d = np.hypot(cy + j[..., 0] - y, cx + j[..., 1] - x)
            nearer = d < first
            second = np.where(nearer, first, np.minimum(second, d))
            owner = np.where(nearer, (cy % ny) * nx + cx % nx, owner)
            first = np.where(nearer, d, first)
    return first, second, owner


def blur(a, size):
    fy, fx = _frequencies(a.shape)
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-(fy ** 2 + fx ** 2) * (size * 4.0) ** 2),
                         s=a.shape)


def stroke(canvas, points, width, strength, soft=1.0):
    """Draws a line through `points` (x, y in pixels) into `canvas`, keeping
    whichever is stronger. It does not repeat at the edges."""
    h, w = canvas.shape
    for (ax, ay), (bx, by) in zip(points[:-1], points[1:]):
        reach = width * 0.5 + soft + 1.0
        x0, x1 = int(max(0, min(ax, bx) - reach)), int(min(w, max(ax, bx) + reach + 1))
        y0, y1 = int(max(0, min(ay, by) - reach)), int(min(h, max(ay, by) + reach + 1))
        if x0 >= x1 or y0 >= y1:
            continue
        y, x = np.mgrid[y0:y1, x0:x1] + 0.5
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0.0, 1.0)
        d = np.hypot(x - ax - t * dx, y - ay - t * dy)
        mark = np.clip((width * 0.5 + soft * 0.5 - d) / soft, 0.0, 1.0) * strength
        part = canvas[y0:y1, x0:x1]
        np.maximum(part, mark, out=part)


def normal_map(height, metres_per_pixel):
    """The normal map (y up, as Blender and Godot want it) of a height in metres."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / (2.0 * metres_per_pixel)
    dy = (np.roll(height, 1, 0) - np.roll(height, -1, 0)) / (2.0 * metres_per_pixel)
    n = np.stack([-dx, -dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def to_srgb(linear):
    linear = np.clip(linear, 0.0, 1.0)
    return np.where(linear <= 0.0031308, linear * 12.92, 1.055 * linear ** (1 / 2.4) - 0.055)


def to_linear(srgb):
    srgb = np.asarray(srgb, float)
    return np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)


def colour(hex_code):
    """The colour of a hex code as it is written, not as light."""
    return np.array([int(hex_code[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def save(path, picture, quality=92):
    """Writes a picture as it is, without any change of colour space. The
    ending of `path` says whether it becomes a PNG or a WebP."""
    picture = np.asarray(picture, dtype=np.float32)
    if picture.ndim == 2:
        picture = np.repeat(picture[..., None], 3, -1)
    h, w, channels = picture.shape
    rgba = np.ones((h, w, 4), np.float32)
    rgba[..., :channels] = np.clip(picture, 0.0, 1.0)
    image = bpy.data.images.new("save", w, h, alpha=channels == 4)
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(rgba[::-1].ravel())
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image.file_format = "PNG" if path.endswith(".png") else "WEBP"
    image.filepath_raw = path
    if path.endswith(".png"):
        image.save()
    else:
        image.save(quality=quality)
    bpy.data.images.remove(image)
    print("wrote %s, %d KB" % (os.path.basename(path), os.path.getsize(path) // 1024))


def load(path):
    """Reads a picture back, as it is written in the file."""
    image = bpy.data.images.load(path)
    image.colorspace_settings.name = "Non-Color"
    w, h = image.size
    pixels = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return pixels.reshape(h, w, 4)[::-1]
