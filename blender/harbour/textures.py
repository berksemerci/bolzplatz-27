# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints the materials of the harbour as pictures that repeat without a seam.

    blender -b --factory-startup -P blender/harbour/build.py -- textures

There are two sets. `ground` holds what covers large areas (setts, masonry,
brick, asphalt, concrete, earth, grass), `things` holds paint, rust, wood,
rope and whatever else boats and cargo are made of. Each set is one picture for the colours and one
for the surface, with its materials as square tiles that the game loads as
the layers of a texture array:

    colour   RGB the colour; A how much of it takes the paint of a thing
    surface  R roughness, G slope up, A slope to the right, B hollows

The slopes sit in G and A because that is where compressed textures keep the
most detail.
"""
import json
import os

import bpy
import numpy as np

import noise as n
import water
import wear

GROUND_SIZE = 1024
THINGS_SIZE = 512

## The layers of both sets, in their order: the name and how many metres of
## the world one tile covers.
GROUND = [("setts", 3.0), ("granite", 3.0), ("brick", 2.25), ("asphalt", 4.0),
          ("flags", 3.0), ("clinker", 2.4), ("gravel", 2.5), ("lawn", 2.5),
          ("earth", 2.0), ("felt", 4.0), ("cast", 6.0), ("ballast", 2.0)]
THINGS = [
    ("steel", 2.0), ("iron", 1.2), ("deck", 1.6), ("carvel", 1.6),
    ("timber", 1.0), ("rope", 0.24), ("canvas", 1.0), ("netting", 0.7),
    ("concrete", 3.0), ("plaster", 3.0), ("slates", 2.4), ("sheet", 2.0),
    ("plain", 1.0), ("bark", 1.0), ("rubber", 0.6), ("moss", 1.0)]

c = n.colour


def _finish(albedo, height, rough, mask, metres, deep=None):
    """Brings one material into the two pictures."""
    right, up = n.slopes(height, metres)
    if deep is None:
        deep = np.zeros_like(height)
    top = np.concatenate([np.clip(albedo, 0.0, 1.0), np.clip(mask, 0.0, 1.0)[..., None]], axis=-1)
    below = np.stack([np.clip(rough, 0.03, 1.0), up * 0.5 + 0.5, np.clip(1.0 - deep, 0.0, 1.0),
                      right * 0.5 + 0.5], axis=-1)
    return top, below


# --- ground ----------------------------------------------------------------------------

def _courses(size, rows, stones, seed, wave=0.0, spread=0.35, bond=None,
             corner=0.22):
    """Stones in rows. Returns for every pixel the distance to the nearest edge
    of its stone in shares of a row's height, the place in the stone (-1 to 1
    both ways) and three random numbers of the stone."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:size, 0:size].astype(np.float64)
    x = (x + 0.5) / size
    y = (y + 0.5) / size
    if wave > 0.0:
        x = x + n.fractal(size, seed + 1, 3, 14, 1.0) * wave
        y = y + n.fractal(size, seed + 2, 3, 14, 1.0) * wave
    v = (y % 1.0) * rows
    row = np.minimum(np.floor(v).astype(int), rows - 1)
    v = v - row
    edge = np.zeros((size, size))
    u_in = np.zeros((size, size))
    own = np.zeros((size, size, 3))
    for r in range(rows):
        if bond is None:
            wide = 1.0 + (rng.random(stones) - 0.5) * 2.0 * spread
        else:
            wide = np.ones(stones)
        ends = np.concatenate([[0.0], np.cumsum(wide)]) / wide.sum()
        start = rng.random() if bond is None else (r % 2) * bond / stones
        numbers = rng.random((stones, 3))
        here = row == r
        u = (x[here] + start) % 1.0
        k = np.clip(np.searchsorted(ends, u, side="right") - 1, 0, stones - 1)
        left = (u - ends[k]) * rows
        right = (ends[k + 1] - u) * rows
        edge[here] = np.minimum(left, right)
        u_in[here] = (u - ends[k]) / (ends[k + 1] - ends[k]) * 2.0 - 1.0
        own[here] = numbers[k]
    v_edge = np.minimum(v, 1.0 - v)
    # Round corners: the distance to the edges adds up near a corner.
    r = corner
    a = np.maximum(r - edge, 0.0)
    b = np.maximum(r - v_edge, 0.0)
    inner = np.where((a > 0.0) & (b > 0.0), r - np.hypot(a, b), np.minimum(edge, v_edge))
    return inner, u_in, v * 2.0 - 1.0, own


def setts(size, metres):
    edge, u, v, own = _courses(size, 20, 15, 11, wave=0.0016, spread=0.3)
    fine = n.fractal(size, 21, 40, None, 0.4)
    rough = n.fractal(size, 22, 12, 120, 0.7)
    wide = n.fractal(size, 23, 2, 10, 1.0)
    dome = n.step(0.02, 0.36, edge + rough * 0.012)
    stone = n.step(0.045, 0.1, edge + rough * 0.014)
    lean = (own[..., 1] - 0.5) * u + (own[..., 2] - 0.5) * v
    height = stone * (0.007 + dome * 0.009 + own[..., 0] * 0.005 + lean * 0.0035
                      + rough * 0.0007 + fine * 0.00022)
    sand = 0.0045 + 0.0016 * wide + fine * 0.0003
    height = np.maximum(height, sand)
    open_joint = n.step(0.004, 0.0, height - sand)
    grey = n.paint(own[..., 1], [
        (0.0, c(0.47, 0.46, 0.45)), (0.3, c(0.54, 0.525, 0.5)), (0.55, c(0.5, 0.505, 0.515)),
        (0.8, c(0.58, 0.545, 0.505)), (0.93, c(0.52, 0.455, 0.42)), (1.0, c(0.42, 0.43, 0.45))])
    # The crystals of granite: light feldspar and dark mica.
    f1, f2, tone = n.cells(size, 260, 260, 31)
    grain = n.blur(1.0 + (tone - 0.5) * 0.36 - 0.36 * (tone > 0.93), 0.6) + rough * 0.05
    albedo = grey * (grain * (0.86 + own[..., 2] * 0.28))[..., None]
    # Worn tops are paler, the shoulders keep the dirt.
    albedo *= (0.74 + 0.3 * dome)[..., None]
    joint = n.mix(1.0, 0.72, n.step(-0.5, 1.2, wide))[..., None] * (
        c(0.52, 0.47, 0.38) * (1.0 + 0.16 * fine)[..., None])
    albedo = n.cover(albedo, joint * 0.9, open_joint)
    glossy = 0.74 - 0.18 * dome * (0.5 + own[..., 0]) + 0.05 * rough
    return _finish(albedo, height, n.mix(glossy, 0.97, open_joint), stone * (1.0 - open_joint),
                   metres, n.hollows(height, 9) * 60.0)


def granite(size, metres):
    """Large dressed blocks, as in the wall of a quay and its coping."""
    edge, u, v, own = _courses(size, 6, 4, 41, wave=0.0012, spread=0.22, corner=0.07)
    fine = n.fractal(size, 42, 60, None, 0.3)
    rough = n.fractal(size, 43, 8, 200, 0.8)
    wide = n.fractal(size, 44, 2, 12, 1.0)
    stone = n.step(0.008, 0.026, edge + rough * 0.004)
    dome = n.step(0.01, 0.12, edge + rough * 0.02)
    pits = n.step(1.7, 2.6, n.fractal(size, 45, 40, 180, 0.5))
    height = stone * (0.012 + dome * 0.006 + rough * 0.0011 + fine * 0.00025 - pits * 0.002)
    grey = n.paint(own[..., 0], [
        (0.0, c(0.55, 0.54, 0.52)), (0.5, c(0.62, 0.605, 0.575)), (1.0, c(0.57, 0.575, 0.58))])
    f1, f2, tone = n.cells(size, 280, 280, 46)
    grain = n.blur(1.0 + (tone - 0.5) * 0.28 - 0.32 * (tone > 0.94), 0.6) + rough * 0.045
    albedo = grey * grain[..., None]
    stains = n.step(0.2, 1.8, n.fractal(size, 47, 3, 60, 0.9, stretch=(1.0, 4.0)))
    albedo = n.cover(albedo, albedo * c(0.78, 0.73, 0.66), stains * 0.8)
    albedo = n.cover(albedo, c(0.36, 0.34, 0.31), (1.0 - stone))
    return _finish(albedo, height, 0.78 - 0.08 * dome + 0.04 * rough + 0.15 * (1 - stone), stone,
                   metres, n.hollows(height, 7) * 55.0)


def brick(size, metres):
    """Old brickwork. The bricks take the colour of the house, the joints and
    what the weather has left on them do not."""
    edge, u, v, own = _courses(size, 30, 10, 51, wave=0.0008, bond=0.5, corner=0.12)
    fine = n.fractal(size, 52, 40, None, 0.4)
    rough = n.fractal(size, 53, 10, 160, 0.7)
    wide = n.fractal(size, 54, 2, 9, 1.0)
    whole = n.step(0.05, 0.12, edge + rough * 0.018)
    chipped = n.step(1.5, 2.3, n.fractal(size, 55, 14, 80, 0.8))
    height = whole * (0.007 + own[..., 0] * 0.0022 + rough * 0.0006 + fine * 0.00015
                      - chipped * 0.0035) + (1.0 - whole) * fine * 0.0003
    # A mean of about 0.8, so that the tint of the wall comes out as it is.
    tone = 0.62 + 0.34 * own[..., 1] + 0.05 * rough + 0.03 * fine
    burnt = n.step(0.86, 0.95, own[..., 2])
    tone = tone * (1.0 - 0.45 * burnt)
    hue = np.stack([np.ones_like(tone), 0.94 + 0.1 * own[..., 0], 0.92 + 0.14 * own[..., 2]], -1)
    albedo = tone[..., None] * hue
    mortar = c(0.63, 0.6, 0.55) * (1.0 + 0.1 * fine + 0.1 * wide)[..., None]
    albedo = n.cover(albedo, mortar, 1.0 - whole)
    lime = n.step(1.1, 2.4, n.fractal(size, 56, 3, 80, 0.8)) * 0.45
    albedo = n.cover(albedo, c(0.74, 0.71, 0.66), lime)
    mask = whole * (1.0 - lime)
    return _finish(albedo, height, 0.88 + 0.05 * rough, mask, metres, n.hollows(height, 5) * 60.0)


def asphalt(size, metres):
    """An old hard standing: tar with worn stones, patched and cracked."""
    fine = n.fractal(size, 61, 60, None, 0.3)
    wide = n.fractal(size, 62, 2, 12, 1.0)
    f1, f2, tone = n.cells(size, 150, 150, 63)
    stone = n.step(0.62, 0.3, f1)
    height = stone * (0.0016 + tone * 0.0016) + fine * 0.0003 + wide * 0.001
    base = n.paint(tone, [(0.0, c(0.33, 0.325, 0.32)), (0.6, c(0.42, 0.41, 0.395)),
                          (1.0, c(0.53, 0.51, 0.48))])
    albedo = n.cover(np.ones((size, size, 3)) * c(0.29, 0.285, 0.28), base, stone * 0.85)
    albedo *= (1.0 + 0.12 * wide)[..., None]
    # Cracks run where two large cells meet.
    dx, dy = n.fractal(size, 64, 4, 60, 0.7) * 16, n.fractal(size, 65, 4, 60, 0.7) * 16
    g1, g2, _ = n.cells(size, 4, 4, 66, jitter=0.95)
    gap = n.shift(g2 - g1, dx, dy)
    crack = n.step(0.022, 0.004, gap) * n.step(-0.4, 0.5, n.fractal(size, 67, 2, 8, 1.0))
    height -= crack * 0.008
    albedo = n.cover(albedo, c(0.17, 0.16, 0.14), crack * 0.85)
    dust = n.step(0.3, 2.2, n.fractal(size, 68, 3, 100, 0.8)) * 0.4
    albedo = n.cover(albedo, c(0.56, 0.52, 0.45), dust)
    return _finish(albedo, height, 0.86 + 0.05 * fine + 0.05 * dust, stone, metres,
                   n.hollows(height, 5) * 90.0)


def flags(size, metres):
    """Slabs of pale stone, as pavements are laid with."""
    edge, u, v, own = _courses(size, 6, 5, 71, wave=0.0007, spread=0.24, corner=0.05)
    fine = n.fractal(size, 72, 60, None, 0.3)
    rough = n.fractal(size, 73, 8, 200, 0.8)
    wide = n.fractal(size, 74, 2, 12, 1.0)
    stone = n.step(0.012, 0.03, edge + rough * 0.004)
    dome = n.step(0.01, 0.09, edge + rough * 0.012)
    lean = (own[..., 1] - 0.5) * u + (own[..., 2] - 0.5) * v
    height = stone * (0.006 + dome * 0.0022 + lean * 0.0022 + rough * 0.0006 + fine * 0.0002) \
        + (1.0 - stone) * fine * 0.0003
    grey = n.paint(own[..., 0], [
        (0.0, c(0.6, 0.58, 0.54)), (0.35, c(0.68, 0.655, 0.61)), (0.7, c(0.64, 0.63, 0.61)),
        (1.0, c(0.72, 0.68, 0.61))])
    f1, f2, tone = n.cells(size, 240, 240, 75)
    albedo = grey * (n.blur(1.0 + (tone - 0.5) * 0.2, 0.7) + rough * 0.05 + fine * 0.02)[..., None]
    albedo *= (0.86 + 0.14 * dome)[..., None]
    stains = n.step(0.4, 2.0, n.fractal(size, 76, 3, 80, 0.9))
    albedo = n.cover(albedo, albedo * c(0.76, 0.72, 0.66), stains * 0.8)
    joint = c(0.4, 0.37, 0.31) * (1.0 + 0.15 * fine + 0.1 * wide)[..., None]
    albedo = n.cover(albedo, joint, 1.0 - stone)
    return _finish(albedo, height, 0.8 - 0.06 * dome + 0.04 * rough + 0.12 * (1 - stone), stone, metres,
                   n.hollows(height, 7) * 70.0)


def clinker(size, metres):
    """Paving bricks laid on edge, from red to violet, as along a canal."""
    edge, u, v, own = _courses(size, 26, 12, 81, wave=0.0012, bond=0.5, corner=0.14)
    fine = n.fractal(size, 82, 40, None, 0.4)
    rough = n.fractal(size, 83, 10, 160, 0.7)
    wide = n.fractal(size, 84, 2, 9, 1.0)
    whole = n.step(0.05, 0.12, edge + rough * 0.02)
    dome = n.step(0.04, 0.3, edge + rough * 0.02)
    height = whole * (0.005 + dome * 0.003 + own[..., 0] * 0.0035 + rough * 0.0005 + fine * 0.00015)
    tone = n.paint(own[..., 1], [
        (0.0, c(0.5, 0.33, 0.28)), (0.3, c(0.6, 0.4, 0.32)), (0.55, c(0.55, 0.41, 0.37)),
        (0.8, c(0.66, 0.47, 0.37)), (1.0, c(0.43, 0.34, 0.34))])
    albedo = tone * (0.86 + own[..., 2] * 0.26 + 0.05 * rough + 0.03 * fine)[..., None]
    albedo *= (0.78 + 0.25 * dome)[..., None]
    sand = c(0.55, 0.49, 0.39) * (0.9 + 0.14 * fine + 0.1 * wide)[..., None]
    albedo = n.cover(albedo, sand, 1.0 - whole)
    dust = n.step(0.2, 2.2, n.fractal(size, 86, 3, 90, 0.8)) * 0.4
    albedo = n.cover(albedo, c(0.56, 0.5, 0.43), dust)
    return _finish(albedo, height, 0.84 - 0.1 * dome * own[..., 0] + 0.08 * dust, whole, metres,
                   n.hollows(height, 6) * 70.0)


def gravel(size, metres):
    """Fine gravel, trodden into a path."""
    fine = n.fractal(size, 91, 60, None, 0.3)
    wide = n.fractal(size, 92, 2, 12, 1.0)
    f1, f2, tone = n.cells(size, 130, 130, 93)
    g1, _, small = n.cells(size, 260, 260, 94)
    loose = n.step(-1.1, 1.4, n.fractal(size, 95, 3, 40, 0.9))
    stone = n.step(0.6, 0.25, f1) * (tone < 0.35 + 0.65 * loose)
    height = stone * (0.0025 + tone * 0.003) + n.step(0.6, 0.2, g1) * 0.0012 + wide * 0.0012 + fine * 0.0002
    earth = c(0.6, 0.53, 0.42) * (0.93 + 0.1 * wide + 0.05 * fine + 0.12 * (small - 0.5))[..., None]
    pebble = n.paint(tone, [(0.0, c(0.52, 0.48, 0.42)), (0.4, c(0.68, 0.63, 0.55)),
                            (0.75, c(0.6, 0.58, 0.55)), (1.0, c(0.78, 0.74, 0.66))])
    albedo = n.cover(earth, pebble, stone * 0.9)
    return _finish(albedo, height, 0.93 + 0.03 * fine, stone * 0.5, metres, n.hollows(height, 4) * 90.0)


def lawn(size, metres):
    """Short grass seen from above, with clover and dry ends in it."""
    def blades(seed, lie):
        return n.fractal(size, seed, 40, None, 0.35, stretch=(1.0, 5.0) if lie else (5.0, 1.0))

    a, b, d = blades(101, True), blades(102, False), n.fractal(size, 103, 60, None, 0.3)
    wide = n.fractal(size, 104, 2, 12, 1.0)
    middle = n.fractal(size, 105, 10, 60, 0.8)
    top = np.maximum(np.maximum(a, b), 0.8 * d)
    height = 0.004 * np.clip(top * 0.4 + 0.5, 0.0, 1.6) + 0.002 * middle
    light = np.clip(0.5 + 0.28 * top, 0.0, 1.3)
    green = n.paint(light, [(0.0, c(0.15, 0.2, 0.08)), (0.5, c(0.31, 0.4, 0.17)),
                            (0.9, c(0.45, 0.53, 0.25)), (1.3, c(0.58, 0.62, 0.36))])
    green *= (1.0 + 0.1 * wide + 0.07 * middle)[..., None]
    dry = n.step(0.3, 2.0, 0.7 * wide + 0.8 * middle + 0.3 * d)
    green = n.cover(green, c(0.55, 0.52, 0.31) * (0.6 + 0.55 * light)[..., None], dry * 0.6)
    clover = n.step(1.1, 1.8, n.fractal(size, 106, 5, 30, 0.8))
    green = n.cover(green, c(0.24, 0.38, 0.17) * (0.7 + 0.5 * light)[..., None], clover * 0.7)
    return _finish(green, height, np.full((size, size), 0.9), np.full((size, size), 0.6), metres,
                   n.hollows(height, 5) * 90.0)


def earth(size, metres):
    """Dug earth, dark and crumbly, as in a bed or on a building site."""
    fine = n.fractal(size, 111, 50, None, 0.3)
    middle = n.fractal(size, 112, 8, 90, 0.7)
    wide = n.fractal(size, 113, 2, 10, 1.0)
    f1, _, tone = n.cells(size, 70, 70, 114, jitter=1.0)
    g1, _, small = n.cells(size, 190, 190, 115, jitter=1.0)
    crumb = n.step(0.75, 0.25, f1 + 0.12 * middle)
    height = crumb * (0.004 + 0.007 * tone) + n.step(0.7, 0.2, g1) * 0.002 + middle * 0.0018 + wide * 0.002 \
        + fine * 0.0003
    value = np.clip(0.42 + 0.1 * wide + 0.08 * middle + 0.05 * fine + crumb * (0.42 * tone - 0.12), 0.0, 1.0)
    albedo = n.paint(value, [(0.0, c(0.25, 0.185, 0.135)), (0.4, c(0.36, 0.275, 0.2)),
                             (0.7, c(0.45, 0.355, 0.265)), (1.0, c(0.56, 0.46, 0.35))])
    stone = n.step(0.46, 0.36, f1 + (tone < 0.965) * 1.0)
    albedo = n.cover(albedo, c(0.55, 0.5, 0.42), stone * 0.75)
    return _finish(albedo, height, 0.95 + 0.03 * fine, np.full((size, size), 0.55), metres,
                   n.hollows(height, 6) * 60.0)


def felt(size, metres):
    """Sheets of roofing felt under slate grit, their laps sealed with tar."""
    fine = n.fractal(size, 121, 60, None, 0.3)
    middle = n.fractal(size, 122, 6, 90, 0.8)
    wide = n.fractal(size, 123, 2, 10, 1.0)
    f1, _, tone = n.cells(size, 260, 260, 124)
    y = (np.mgrid[0:size, 0:size][0] + 0.5) / size
    # Four sheets across a tile, each lying a little over the next.
    v = ((y + 0.0022 * n.fractal(size, 125, 2, 20, 1.0)) * 4.0) % 1.0
    over = n.step(0.0, 0.012, v) * n.step(0.16, 0.1, v)
    seam = n.step(0.02, 0.006, np.abs(v - 0.012) + 0.004 * middle)
    ooze = n.step(0.05, 0.02, np.abs(v - 0.012) + 0.012 * middle)
    # Blisters, and hollows where water stood and left its dust.
    blister = n.step(1.7, 2.6, n.fractal(size, 126, 6, 22, 0.8))
    dust = n.step(0.4, 2.0, 0.8 * wide + 0.6 * middle)
    height = over * 0.003 + blister * 0.006 + middle * 0.0008 + n.step(0.7, 0.2, f1) * 0.0006 - seam * 0.002
    base = n.paint(tone, [(0.0, c(0.36, 0.365, 0.375)), (0.6, c(0.45, 0.455, 0.46)), (1.0, c(0.57, 0.57, 0.56))])
    albedo = base * (1.0 + 0.07 * wide + 0.05 * middle + 0.03 * fine)[..., None]
    albedo = n.cover(albedo, c(0.6, 0.57, 0.5), dust * 0.4)
    albedo = n.cover(albedo, c(0.13, 0.13, 0.135), ooze * 0.8)
    return _finish(albedo, height, n.mix(0.92 + 0.03 * fine, 0.45, ooze), 0.85 * (1.0 - ooze), metres,
                   n.hollows(height, 5) * 60.0 + seam * 0.3)


def cast(size, metres):
    """Concrete cast in place in large bays: brushed, with a joint of tar
    around each bay, cracks at some corners, rust and the marks of tyres."""
    edge, u, v, own = _courses(size, 2, 2, 131, wave=0.0004, spread=0.0, bond=0.0, corner=0.004)
    fine = n.fractal(size, 132, 60, None, 0.3)
    middle = n.fractal(size, 133, 6, 90, 0.8)
    wide = n.fractal(size, 134, 2, 10, 1.0)
    brushed = n.fractal(size, 135, 60, 400, 0.4, stretch=(1.0, 14.0))
    bay = n.step(0.006, 0.013, edge + 0.001 * middle)
    rim = n.step(0.045, 0.014, edge + 0.004 * middle)
    height = bay * (0.004 + own[..., 0] * 0.003 + wide * 0.001 + brushed * 0.00025 + fine * 0.0002)
    tone = np.clip(0.5 + 0.09 * wide + 0.07 * middle + 0.03 * fine + 0.025 * brushed + 0.24 * (own[..., 1] - 0.5),
                   0.0, 1.0)
    albedo = n.paint(tone, [(0.0, c(0.5, 0.485, 0.455)), (0.5, c(0.645, 0.63, 0.595)), (1.0, c(0.77, 0.75, 0.71))])
    albedo = n.cover(albedo, albedo * 0.72, rim * 0.6)
    pits = n.step(2.1, 2.8, n.fractal(size, 136, 40, 200, 0.4))
    height -= pits * 0.0015
    albedo = n.cover(albedo, albedo * 0.55, pits)
    dx, dy = n.fractal(size, 137, 4, 60, 0.7) * 14, n.fractal(size, 138, 4, 60, 0.7) * 14
    g1, g2, _ = n.cells(size, 3, 3, 139, jitter=0.95)
    crack = n.step(0.012, 0.003, n.shift(g2 - g1, dx, dy)) * n.step(0.2, 1.0, n.fractal(size, 140, 2, 6, 1.0)) * bay
    height -= crack * 0.004
    albedo = n.cover(albedo, c(0.24, 0.225, 0.2), crack * 0.8)
    stain = n.step(0.2, 2.6, n.fractal(size, 141, 3, 200, 0.7))
    albedo = n.cover(albedo, albedo * c(0.74, 0.7, 0.64), stain * 0.55)
    albedo = n.cover(albedo, c(0.15, 0.145, 0.14), 1.0 - bay)
    return _finish(albedo, height, 0.88 + 0.04 * fine - 0.2 * (1.0 - bay), bay * 0.85, metres,
                   n.hollows(height, 5) * 80.0 + (1.0 - bay) * 0.3)


def ballast(size, metres):
    """Broken stone: under rails, and as pebbles on flat roofs."""
    fine = n.fractal(size, 151, 60, None, 0.3)
    wide = n.fractal(size, 152, 2, 12, 1.0)
    f1, f2, tone = n.cells(size, 44, 44, 153, jitter=0.95)
    g1, g2, small = n.cells(size, 78, 78, 154, jitter=0.95)
    upper = tone > 0.42
    lump = np.where(upper, n.step(0.02, 0.34, f2 - f1), 0.0)
    under = n.step(0.02, 0.34, g2 - g1)
    high = lump > 0.05
    lean = n.fractal(size, 155, 20, 60, 0.4)
    height = np.where(high, 0.012 + lump * 0.012 + 0.008 * tone, under * 0.011) + lean * 0.0012 + fine * 0.0003
    own = np.where(high, tone, small)
    grey = n.paint(own, [(0.0, c(0.42, 0.41, 0.4)), (0.4, c(0.55, 0.535, 0.51)), (0.7, c(0.5, 0.45, 0.4)),
                         (1.0, c(0.72, 0.7, 0.665))])
    body = np.where(high, 0.55 + 0.45 * lump, 0.36 + 0.4 * under)
    albedo = grey * (body * (1.0 + 0.06 * wide + 0.05 * fine))[..., None]
    return _finish(albedo, height, 0.92 + 0.03 * fine, np.full((size, size), 0.9), metres,
                   n.hollows(height, 6) * 40.0)


# --- things ------------------------------------------------------------------------------

def _rust(size, seed):
    """The colour of rusty iron and how high its scales stand."""
    fine = n.fractal(size, seed, 16, None, 0.5)
    wide = n.fractal(size, seed + 1, 3, 40, 0.8)
    value = np.clip(0.5 + 0.2 * wide + 0.12 * fine, 0.0, 1.0)
    colours = n.paint(value, [
        (0.0, c(0.21, 0.15, 0.125)), (0.35, c(0.34, 0.215, 0.16)), (0.62, c(0.46, 0.29, 0.2)),
        (0.85, c(0.54, 0.38, 0.27)), (1.0, c(0.55, 0.45, 0.36))])
    return colours, 0.0004 * wide + 0.00022 * fine


def steel(size, metres):
    """Painted plate: brushed on by hand, chipped, with rust in the chips and
    streaks of it below them."""
    fine = n.fractal(size, 71, 30, None, 0.4)
    wide = n.fractal(size, 72, 2, 10, 1.0)
    chips = n.fractal(size, 73, 14, 200, 0.6) + 1.1 * n.fractal(size, 78, 2, 9, 1.0)
    bare = n.step(3.0, 3.2, chips)
    rim = n.step(2.7, 3.05, chips) - bare
    rust, scale = _rust(size, 74)
    drips = np.zeros((size, size))
    fall = bare.copy()
    for k in range(9):
        fall = np.maximum(fall * 0.86, np.roll(fall, 2 ** min(k, 5), 0) * 0.86)
    drips = np.clip(n.blur(fall, 1.5) * n.step(-0.8, 1.6, n.fractal(size, 75, 6, 90, 0.5,
                    stretch=(1.0, 14.0))), 0.0, 1.0)
    tone = 0.93 + 0.022 * wide + 0.012 * fine
    chalk = n.step(0.2, 2.4, n.fractal(size, 76, 3, 60, 0.9, stretch=(1.0, 2.5))) * 0.1
    albedo = np.repeat(tone[..., None], 3, -1)
    albedo = n.cover(albedo, c(0.86, 0.85, 0.83), chalk)
    streak = np.clip(drips * 0.55, 0.0, 1.0)
    albedo = n.cover(albedo, c(0.52, 0.33, 0.21), streak)
    albedo = n.cover(albedo, rust, bare)
    mask = (1.0 - chalk) * (1.0 - streak) * (1.0 - bare)
    height = (1.0 - bare) * 0.0008 + rim * 0.0003 + bare * scale + wide * 0.0009 + fine * 0.00004
    roughness = n.mix(0.42 + 0.05 * wide + 0.03 * fine + chalk * 0.9 + streak * 0.3, 0.92, bare)
    return _finish(albedo, height, roughness, mask, metres, rim * 0.25)


def iron(size, metres):
    """Cast iron, painted black long ago."""
    rust, scale = _rust(size, 81)
    fine = n.fractal(size, 82, 30, None, 0.4)
    wide = n.fractal(size, 83, 2, 20, 0.9)
    worn = n.step(0.7, 1.9, wide + 0.35 * fine)
    black = np.ones((size, size, 3)) * c(0.24, 0.235, 0.235) * (1.0 + 0.12 * fine)[..., None]
    albedo = n.cover(black, rust, worn * 0.85)
    height = scale * 1.2 + (1.0 - worn) * 0.0004 + fine * 0.00016
    return _finish(albedo, height, n.mix(0.5 + 0.05 * fine, 0.88, worn), 1.0 - worn, metres)


def _grain(size, seed, rings=26, knots=5):
    """The grain of wood along x: a value that runs through its years."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:size, 0:size].astype(np.float64) / size
    bend = n.fractal(size, seed + 1, 1, 6, 1.2, stretch=(5.0, 1.0)) * 0.045
    eye = np.zeros((size, size))
    for _ in range(knots):
        kx, ky, r = rng.random(), rng.random(), rng.uniform(0.008, 0.018)
        dx = (x - kx + 0.5) % 1.0 - 0.5
        dy = (y - ky + 0.5) % 1.0 - 0.5
        bend += 0.03 * np.exp(-(dx / 0.09) ** 2 - (dy / 0.04) ** 2) * np.sign(dy)
        eye = np.maximum(eye, n.step(1.3, 0.8, np.hypot(dx * 0.7, dy) / r))
    years = (y + bend) * rings
    ring = (years % 1.0)
    ring = n.step(0.0, 0.8, ring) * n.step(1.0, 0.86, ring)
    fibres = n.fractal(size, seed + 2, 20, None, 0.3, stretch=(18.0, 1.0))
    return ring, fibres, eye


def _boards(size, count, seed, gap=0.02):
    """Boards along x: the board a pixel is in, the distance to its edge in
    boards, and random numbers of each board."""
    rng = np.random.default_rng(seed)
    y = (np.arange(size) + 0.5) / size * count
    board = np.minimum(y.astype(int), count - 1)
    edge = np.minimum(y - board, 1.0 - (y - board))
    numbers = rng.random((count, 4))
    return board, np.repeat(edge[:, None], size, 1), numbers


def _board_grain(size, count, seed):
    """Grain that is another one on every board."""
    ring, fibres, eye = _grain(size, seed, rings=count * 5, knots=count)
    board, edge, own = _boards(size, count, seed + 5)
    for b in range(count):
        rows = board == b
        by = int(own[b, 0] * size)
        ring[rows] = np.roll(ring[rows], by, 1)
        fibres[rows] = np.roll(fibres[rows], by, 1)
        eye[rows] = np.roll(eye[rows], by, 1)
    return ring, fibres, eye, board, edge, own


def deck(size, metres):
    """Boards of a deck or a jetty, silvered by the weather."""
    ring, fibres, eye, board, edge, own = _board_grain(size, 8, 91)
    wide = n.fractal(size, 97, 2, 16, 0.9, stretch=(2.0, 1.0))
    seam = n.step(0.05, 0.02, edge)
    tone = 0.5 + 0.14 * (own[board, 1][:, None] - 0.5) * 2.0 + 0.13 * (ring - 0.5) \
        + 0.075 * fibres + 0.06 * wide
    albedo = n.paint(tone, [
        (0.0, c(0.27, 0.225, 0.185)), (0.35, c(0.45, 0.4, 0.345)), (0.6, c(0.57, 0.53, 0.475)),
        (1.0, c(0.7, 0.67, 0.62))])
    albedo = n.cover(albedo, c(0.24, 0.19, 0.15), eye * 0.7)
    split = n.step(1.9, 2.5, n.fractal(size, 98, 8, 120, 0.5, stretch=(16.0, 1.0)))
    albedo = n.cover(albedo, c(0.16, 0.13, 0.11), np.maximum(seam, split * 0.8))
    round_ = n.step(0.0, 0.1, edge)
    height = round_ * 0.006 + ring * 0.0006 + fibres * 0.00025 - split * 0.0025 \
        + own[board, 2][:, None] * 0.0015
    # Two nails at every beam.
    y, x = np.mgrid[0:size, 0:size] / size
    for k in range(8):
        for at in (0.25, 0.75):
            for post in (0.125, 0.625):
                d = np.hypot(x - post - (own[k, 3] - 0.5) * 0.01, y - (k + at) / 8) * metres
                nail = n.step(0.006, 0.004, d)
                stain = n.step(0.03, 0.004, np.hypot((x - post) * 0.5, y - (k + at) / 8) * metres)
                albedo = n.cover(albedo, c(0.24, 0.17, 0.13), np.maximum(nail, stain * 0.4))
    return _finish(albedo, height, 0.84 + 0.04 * fibres, np.full((size, size), 0.35), metres,
                   seam * 0.7)


def carvel(size, metres):
    """The planks of a boat's side, painted over many times."""
    ring, fibres, eye, board, edge, own = _board_grain(size, 10, 101)
    fine = n.fractal(size, 107, 30, None, 0.4)
    wide = n.fractal(size, 108, 2, 12, 1.0)
    seam = n.step(0.055, 0.015, edge + 0.006 * fine)
    flakes = n.fractal(size, 109, 6, 130, 0.7, stretch=(2.6, 1.0)) + 0.4 * wide + 0.35 * seam
    bare = n.step(1.95, 2.15, flakes)
    tone = 0.92 + 0.03 * wide + 0.012 * fine + 0.05 * (own[board, 1][:, None] - 0.5)
    albedo = np.repeat(tone[..., None], 3, -1)
    wood = n.paint(0.5 + 0.2 * (ring - 0.5) + 0.12 * fibres, [
        (0.0, c(0.33, 0.26, 0.2)), (0.5, c(0.5, 0.42, 0.33)), (1.0, c(0.62, 0.55, 0.45))])
    dirt = n.step(0.4, 2.6, n.fractal(size, 110, 4, 80, 0.8, stretch=(1.0, 3.0))) * 0.35
    albedo = n.cover(albedo, albedo * c(0.75, 0.7, 0.62), dirt)
    albedo = n.cover(albedo, albedo * 0.45, seam * 0.8)
    albedo = n.cover(albedo, wood, bare)
    height = n.step(0.0, 0.12, edge) * 0.003 + (1.0 - bare) * 0.0008 + fibres * 0.00009 \
        + wide * 0.0006
    return _finish(albedo, height, n.mix(0.46 + 0.05 * wide + dirt * 0.5, 0.88, bare),
                   (1.0 - bare) * (1.0 - 0.3 * dirt), metres, seam * 0.5)


def timber(size, metres):
    """Sawn wood, its grain along x: crates, pallets, posts, benches."""
    ring, fibres, eye = _grain(size, 111, rings=22, knots=6)
    wide = n.fractal(size, 117, 2, 14, 0.9, stretch=(3.0, 1.0))
    tone = 0.55 + 0.17 * (ring - 0.5) + 0.07 * fibres + 0.07 * wide
    albedo = n.paint(tone, [
        (0.0, c(0.38, 0.28, 0.19)), (0.4, c(0.58, 0.46, 0.33)), (0.65, c(0.7, 0.58, 0.43)),
        (1.0, c(0.82, 0.72, 0.57))])
    albedo = n.cover(albedo, c(0.33, 0.22, 0.14), eye * 0.75)
    split = n.step(2.0, 2.6, n.fractal(size, 118, 8, 100, 0.5, stretch=(20.0, 1.0)))
    albedo = n.cover(albedo, c(0.2, 0.15, 0.11), split * 0.7)
    grey = n.step(-0.6, 2.2, n.fractal(size, 119, 2, 30, 0.9)) * 0.5
    albedo = n.cover(albedo, albedo.mean(-1, keepdims=True) * c(0.95, 0.93, 0.9), grey)
    height = ring * 0.0005 + fibres * 0.0003 - split * 0.0018
    return _finish(albedo, height, 0.8 + 0.04 * fibres, np.ones((size, size)), metres, split * 0.4)


def rope(size, metres):
    """Laid rope. x runs along it, y once around it."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float64) / size
    strand = (y * 3.0 + x * 3.0) % 1.0
    dome = np.sqrt(np.clip(1.0 - (strand * 2.0 - 1.0) ** 2, 0.0, 1.0))
    yarn = np.sin((y * 14.0 - x * 9.0) * 2.0 * np.pi) * 0.5 + 0.5
    fine = n.fractal(size, 121, 30, None, 0.3)
    wide = n.fractal(size, 122, 2, 10, 0.9)
    tone = np.clip(0.2 + 0.55 * dome + 0.16 * yarn + 0.05 * fine + 0.05 * wide, 0.0, 1.0)
    albedo = n.paint(tone, [
        (0.0, c(0.2, 0.15, 0.1)), (0.45, c(0.5, 0.41, 0.29)), (1.0, c(0.78, 0.69, 0.53))])
    height = dome * 0.006 + yarn * 0.0012 + fine * 0.0003
    return _finish(albedo, height, 0.92 + 0.03 * fine, np.ones((size, size)), metres,
                   (1.0 - dome) * 0.6)


def canvas(size, metres):
    """Tarpaulin: a plain weave with creases and seams."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float64) / size
    threads = 128
    warp = np.abs(np.sin(x * np.pi * threads))
    weft = np.abs(np.sin(y * np.pi * threads))
    over = ((np.floor(x * threads) + np.floor(y * threads)) % 2 == 0)
    weave = np.where(over, warp, weft)
    fine = n.fractal(size, 131, 20, None, 0.4)
    folds = n.fractal(size, 132, 2, 12, 1.4)
    creases = 1.0 - np.minimum(np.abs(n.fractal(size, 133, 2, 24, 1.3)) * 3.0, 1.0)
    tone = 0.78 + 0.14 * weave + 0.03 * fine + 0.04 * folds
    stain = n.step(0.4, 2.2, n.fractal(size, 134, 2, 50, 0.9)) * 0.3
    albedo = np.repeat(tone[..., None], 3, -1)
    albedo = n.cover(albedo, albedo * c(0.8, 0.75, 0.66), stain)
    height = weave * 0.0007 + folds * 0.003 + creases * 0.0012
    return _finish(albedo, height, 0.84 + 0.05 * fine, np.full((size, size), 1.0), metres)


def netting(size, metres):
    """A heap of fishing net: knotted twine over the dark of what is below."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float64) / size
    height = np.zeros((size, size))
    albedo = np.ones((size, size, 3)) * c(0.13, 0.15, 0.14)
    for layer in range(4):
        dx = n.fractal(size, 141 + layer, 2, 9, 1.2) * 0.022
        dy = n.fractal(size, 151 + layer, 2, 9, 1.2) * 0.022
        k = 13 + layer
        turn = [(1, 1), (1, 1), (2, 1), (1, 2)][layer]
        a = ((x + dx) * k * turn[0] + (y + dy) * k * turn[1] + layer * 0.3) % 1.0
        b = ((x + dx) * k * turn[0] - (y + dy) * k * turn[1] + layer * 0.17) % 1.0
        line = np.minimum(np.abs(a - 0.5), np.abs(b - 0.5))
        twine = n.step(0.1, 0.05, line)
        shade = 0.55 + 0.15 * layer
        albedo = n.cover(albedo, np.array([0.8, 0.8, 0.8]) * shade, twine)
        height = np.maximum(height, twine * (0.004 + 0.003 * layer))
    mask = n.step(0.002, 0.004, height)
    return _finish(albedo, height, np.full((size, size), 0.9), mask, metres, (1.0 - mask) * 0.5)


def concrete(size, metres):
    fine = n.fractal(size, 161, 40, None, 0.4)
    wide = n.fractal(size, 162, 2, 30, 0.9)
    pits = n.step(2.0, 2.7, n.fractal(size, 163, 30, 120, 0.4))
    tone = 0.56 + 0.05 * wide + 0.03 * fine
    albedo = n.paint(tone, [(0.0, c(0.42, 0.41, 0.39)), (0.5, c(0.62, 0.61, 0.58)),
                            (1.0, c(0.77, 0.76, 0.73))])
    streak = n.step(0.4, 2.2, n.fractal(size, 164, 3, 50, 0.8, stretch=(1.0, 6.0))) * 0.4
    albedo = n.cover(albedo, albedo * c(0.72, 0.69, 0.63), streak)
    albedo = n.cover(albedo, albedo * 0.5, pits)
    height = wide * 0.0014 + fine * 0.0003 - pits * 0.0025
    return _finish(albedo, height, 0.86 + 0.05 * fine, np.full((size, size), 0.8), metres,
                   pits * 0.5)


def plaster(size, metres):
    """Rendered walls: washed, stained from above, patched."""
    fine = n.fractal(size, 171, 40, None, 0.5)
    wide = n.fractal(size, 172, 2, 20, 1.0)
    streak = n.step(0.0, 2.4, n.fractal(size, 173, 3, 60, 0.8, stretch=(1.0, 5.0)))
    lost = n.step(2.2, 2.32, n.fractal(size, 174, 3, 90, 0.9))
    tone = 0.88 + 0.03 * wide + 0.015 * fine
    albedo = np.repeat(tone[..., None], 3, -1)
    albedo = n.cover(albedo, albedo * c(0.82, 0.78, 0.72), streak * 0.5)
    albedo = n.cover(albedo, c(0.55, 0.5, 0.44), lost)
    height = wide * 0.002 + fine * 0.0004 - lost * 0.007
    return _finish(albedo, height, 0.88 + 0.04 * fine, (1.0 - lost) * (1.0 - 0.3 * streak), metres,
                   n.hollows(height, 4) * 60.0)


def slates(size, metres):
    """A roof of slates, the upper rows lying on the lower ones."""
    edge, u, v, own = _courses(size, 10, 9, 181, wave=0.0006, bond=0.5, corner=0.05)
    fine = n.fractal(size, 182, 30, None, 0.4)
    rough = n.fractal(size, 183, 6, 100, 0.8, stretch=(1.0, 2.0))
    lift = (v * 0.5 + 0.5)
    crack = n.step(0.05, 0.02, edge)
    height = lift * 0.012 + own[..., 0] * 0.003 + rough * 0.0006
    tint = n.paint(own[..., 1], [
        (0.0, c(0.33, 0.34, 0.36)), (0.5, c(0.41, 0.41, 0.42)), (0.8, c(0.46, 0.44, 0.42)),
        (1.0, c(0.37, 0.33, 0.33))])
    albedo = tint * (1.0 + 0.07 * rough + 0.04 * fine)[..., None]
    lichen = n.step(1.5, 2.3, n.fractal(size, 184, 5, 90, 0.7)) * 0.6
    albedo = n.cover(albedo, c(0.55, 0.54, 0.42), lichen)
    albedo = n.cover(albedo, albedo * 0.3, crack)
    return _finish(albedo, height, 0.66 + 0.08 * rough + 0.2 * lichen, np.full((size, size), 0.8),
                   metres, crack * 0.6)


def sheet(size, metres):
    """Corrugated sheet. The waves run along x, one every eighth of a metre."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float64) / size
    wave = np.sin(y * 2.0 * np.pi * 16)
    fine = n.fractal(size, 191, 30, None, 0.4)
    wide = n.fractal(size, 192, 2, 16, 1.0)
    rust, scale = _rust(size, 193)
    worn = n.step(1.75, 2.6, n.fractal(size, 196, 3, 90, 0.8, stretch=(3.0, 1.0)) - wave * 0.25)
    lap = n.step(0.012, 0.004, np.abs((x * 2.0) % 1.0 - 0.02))
    tone = 0.84 + 0.04 * wide + 0.02 * fine
    albedo = np.repeat(tone[..., None], 3, -1)
    albedo = n.cover(albedo, rust, worn * 0.8)
    albedo *= (0.9 + 0.1 * wave - 0.4 * lap)[..., None]
    height = wave * 0.009 + scale * worn + n.step(0.02, 0.024, (x * 2.0) % 1.0) * 0.0015
    return _finish(albedo, height, n.mix(0.55 + 0.05 * fine, 0.9, worn), 1.0 - worn * 0.9, metres,
                   np.clip(-wave, 0.0, 1.0) * 0.35)


def plain(size, metres):
    """Whatever has no pattern of its own: plastic, enamel, small things."""
    fine = n.fractal(size, 201, 20, None, 0.5)
    wide = n.fractal(size, 202, 2, 20, 1.0)
    tone = 0.93 + 0.02 * wide + 0.012 * fine
    scratch = n.step(2.1, 2.7, n.fractal(size, 203, 8, 160, 0.4, stretch=(1.0, 7.0))) * 0.3
    albedo = n.cover(np.repeat(tone[..., None], 3, -1), c(0.8, 0.78, 0.75), scratch)
    return _finish(albedo, wide * 0.0005 + fine * 0.00006, 0.5 + 0.05 * wide + 0.3 * scratch,
                   1.0 - scratch, metres)


def bark(size, metres):
    ridge = n.fractal(size, 211, 14, 90, 0.5, stretch=(3.5, 1.0))
    fine = n.fractal(size, 212, 20, None, 0.4, stretch=(2.0, 1.0))
    high = n.step(-0.8, 1.2, ridge)
    albedo = n.paint(np.clip(high * 0.8 + 0.06 * fine + 0.1, 0.0, 1.0), [
        (0.0, c(0.2, 0.165, 0.13)), (0.5, c(0.4, 0.345, 0.285)), (1.0, c(0.55, 0.5, 0.43))])
    green = n.step(0.5, 2.0, n.fractal(size, 213, 2, 30, 0.9)) * 0.35
    albedo = n.cover(albedo, c(0.4, 0.43, 0.28), green)
    return _finish(albedo, high * 0.012 + fine * 0.0008, 0.92 + 0.02 * fine,
                   np.ones((size, size)), metres, (1.0 - high) * 0.5)


def rubber(size, metres):
    fine = n.fractal(size, 221, 20, None, 0.4)
    wide = n.fractal(size, 222, 2, 20, 0.9)
    y, x = np.mgrid[0:size, 0:size].astype(np.float64) / size
    tread = n.step(0.12, 0.2, np.abs(((x * 12) % 1.0) - 0.5) * 2.0 - 0.2)
    dust = n.step(-0.6, 2.4, wide) * 0.35
    albedo = np.ones((size, size, 3)) * c(0.17, 0.17, 0.175) * (1.0 + 0.1 * fine)[..., None]
    albedo = n.cover(albedo, c(0.42, 0.4, 0.37), dust)
    return _finish(albedo, tread * 0.003 + fine * 0.0002, 0.78 + 0.2 * dust,
                   np.zeros((size, size)), metres, (1.0 - tread) * 0.4)


def moss(size, metres):
    f1, f2, tone = n.cells(size, 60, 60, 231)
    fine = n.fractal(size, 232, 20, None, 0.4)
    wide = n.fractal(size, 233, 3, 30, 0.8)
    height = np.clip(1.0 - f1, 0.0, 1.0) * 0.012 + wide * 0.004 + fine * 0.001
    value = np.clip(0.4 + 0.35 * tone - 0.2 * f1 + 0.1 * wide, 0.0, 1.0)
    albedo = n.paint(value, [
        (0.0, c(0.17, 0.19, 0.11)), (0.5, c(0.33, 0.37, 0.2)), (1.0, c(0.49, 0.51, 0.3))])
    return _finish(albedo, height, np.full((size, size), 0.95), np.zeros((size, size)), metres,
                   np.clip(f1, 0.0, 1.0) * 0.5)


# --- pictures ----------------------------------------------------------------------------

def encode(light):
    """Light as a screen wants it."""
    light = np.clip(light, 0.0, 1.0)
    return np.where(light <= 0.0031308, light * 12.92, 1.055 * light ** (1 / 2.4) - 0.055)


def save(pixels, path, quality=92):
    """Writes values from 0 to 1 as they are, row 0 at the top. No pixel may
    be wholly see-through: a WebP forgets the colour of such a pixel."""
    height, width = pixels.shape[:2]
    full = np.ones((height, width, 4), dtype=np.float32)
    full[..., :pixels.shape[2]] = pixels
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image = bpy.data.images.new("picture", width, height, alpha=True, float_buffer=False)
    image.colorspace_settings.name = "Non-Color"
    image.alpha_mode = "CHANNEL_PACKED"
    image.pixels.foreach_set(full[::-1].ravel())
    image.file_format = "WEBP" if path.endswith(".webp") else "PNG"
    image.filepath_raw = path
    image.save(filepath=path, quality=quality)
    bpy.data.images.remove(image)


def make(layers, size, across, name, folder):
    """Paints a set and lays its tiles out in one picture, row by row."""
    down = -(-len(layers) // across)
    top = np.zeros((down * size, across * size, 4), dtype=np.float32)
    below = np.zeros_like(top)
    means = {}
    for i, (layer, metres) in enumerate(layers):
        a, b = globals()[layer](size, metres)
        means[layer] = (a[..., :3].reshape(-1, 3).mean(0), float(a[..., 3].mean()))
        y, x = i // across * size, i % across * size
        a[..., :3] = encode(a[..., :3])
        top[y:y + size, x:x + size] = a
        below[y:y + size, x:x + size] = b
        print("painted", layer, "mean", np.round(means[layer][0], 3))
    top[..., 3] = top[..., 3] * (1.0 - 12 / 255) + 12 / 255
    below[..., 3] = np.clip(below[..., 3], 4 / 255, 1.0)
    save(top, os.path.join(folder, name + "_colour.webp"), 90)
    # Slopes are smooth; half the size does for them.
    h, w = below.shape[:2]
    below = below.reshape(h // 2, 2, w // 2, 2, 4).mean((1, 3))
    save(below, os.path.join(folder, name + "_surface.webp"), 93)
    return means


def make_all(folder, notes):
    """Paints both sets, and notes the mean colour of every material down for
    the bake, where light bounces off them."""
    means = make(GROUND, GROUND_SIZE, 2, "ground", folder)
    save(water.waves(), os.path.join(folder, "waves.webp"), 93)
    save(wear.paint(), os.path.join(folder, "wear.webp"), 88)
    means.update(make(THINGS, THINGS_SIZE, 4, "things", folder))
    os.makedirs(notes, exist_ok=True)
    with open(os.path.join(notes, "means.json"), "w", encoding="utf8") as file:
        json.dump({k: [*map(float, v[0]), v[1]] for k, v in means.items()}, file, indent=1)
