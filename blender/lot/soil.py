# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints the ground of the lot: four materials that repeat without a seam, a
map that says where each of them lies, and where the tufts of grass stand.

    blender -b --factory-startup -P blender/lot/build.py -- ground

    soil_colour    RGB the colour; A how high a point stands, for the seams
    soil_surface   as the surfaces of the harbour (see its textures.py)
    ground_map     R grass, G damp and puddles, B gravel, A wear (1 is clean)
"""
import json
import os

import numpy as np

import layout as l
import noise as n
import textures

c = n.colour
SIZE = 512
## The layers and how many metres one tile covers, as in lot.gdshader.
SOIL = [("earth", 3.0), ("turf", 2.6), ("gravel", 1.8), ("straw", 2.6)]
ACROSS = 2048


def _finish(albedo, height, rough, metres, deep):
    top, below = textures._finish(albedo, height, rough, n.even(height), metres, deep)
    return top, below


def earth(size, metres):
    """Trodden earth, dry on top: small stones, crumbs, a few cracks."""
    fine = n.fractal(size, 301, 50, None, 0.3)
    middle = n.fractal(size, 302, 8, 90, 0.7)
    wide = n.fractal(size, 303, 2, 8, 1.0)
    value = np.clip(0.55 + 0.17 * wide + 0.12 * middle + 0.05 * fine, 0.0, 1.0)
    albedo = n.paint(value, [(0.0, c(0.44, 0.35, 0.255)), (0.4, c(0.525, 0.43, 0.315)),
                             (0.7, c(0.585, 0.485, 0.36)), (1.0, c(0.66, 0.565, 0.43))])
    f1, _, tone = n.cells(size, 46, 46, 304)
    stone = n.step(0.3, 0.2, f1 + (tone < 0.8) * 1.0)
    grey = n.paint((tone - 0.8) * 5.0, [(0.0, c(0.5, 0.44, 0.36)), (1.0, c(0.66, 0.61, 0.53))])
    albedo = n.cover(albedo, grey, stone * 0.8)
    g1, g2, _ = n.cells(size, 11, 11, 305, jitter=1.0)
    gap = n.shift(g2 - g1, 9 * middle, 9 * wide)
    crack = n.step(0.05, 0.01, gap) * n.step(0.3, 1.4, wide + 0.4 * middle)
    albedo = n.cover(albedo, c(0.33, 0.26, 0.19), crack * 0.55)
    height = middle * 0.0016 + wide * 0.002 + fine * 0.0003 + stone * 0.004 - crack * 0.003
    return _finish(albedo, height, 0.93 + 0.03 * fine, metres, n.hollows(height, 5) * 70.0)


def _strokes(size, seed, count, long, wide, tones, base, curl=0.5):
    """Blades of grass from above, one over the other: colour and height."""
    rng = np.random.default_rng(seed)
    albedo = np.ones((size, size, 3)) * base
    height = np.zeros((size, size))
    cluster = rng.random((60, 2)) * size
    for i in range(count):
        depth = i / count
        if rng.random() < 0.7:
            x, y = cluster[int(rng.integers(60))] + rng.normal(size=2) * size * 0.05
            a = np.arctan2(*(np.array([y, x]) - 0.0)) + rng.uniform(0, 6.283)
        else:
            x, y = rng.random(2) * size
            a = rng.uniform(0, 6.283)
        reach = long * rng.uniform(0.5, 1.1)
        steps = int(reach * 1.4)
        t = np.arange(steps) / steps
        turn = a + curl * rng.normal() * t
        px = x + np.cumsum(np.cos(turn)) * reach / steps
        py = y + np.cumsum(np.sin(turn)) * reach / steps
        tone = tones[int(rng.integers(len(tones)))] * rng.uniform(0.75, 1.15) * (0.5 + 0.6 * depth)
        half = wide * (1.0 - t ** 2) * 0.5
        for off in np.arange(-wide / 2, wide / 2 + 0.5, 0.7):
            on = np.abs(off) <= half + 0.2
            qx = (px - np.sin(turn) * off)[on].astype(int) % size
            qy = (py + np.cos(turn) * off)[on].astype(int) % size
            light = (0.72 + 0.4 * t[on])[:, None] * (1.0 + 0.12 * np.sign(off))
            albedo[qy, qx] = tone * light
            height[qy, qx] = 0.004 + 0.012 * depth * (0.4 + 0.6 * t[on])
    return albedo, height


GREENS = [c(0.36, 0.43, 0.2), c(0.42, 0.48, 0.23), c(0.33, 0.41, 0.21), c(0.5, 0.52, 0.28),
          c(0.58, 0.55, 0.34)]
STRAWS = [c(0.68, 0.6, 0.41), c(0.6, 0.53, 0.36), c(0.5, 0.5, 0.3), c(0.74, 0.67, 0.49),
          c(0.45, 0.47, 0.27)]


def turf(size, metres):
    """Rough grass with clover in it, seen from above."""
    albedo, height = _strokes(size, 311, 11000, 26, 2.6, GREENS, c(0.2, 0.2, 0.11))
    rng = np.random.default_rng(312)
    y, x = np.mgrid[0:size, 0:size].astype(np.float64)
    patch = rng.random((5, 2)) * size
    for i in range(420):
        cx, cy = patch[int(rng.integers(5))] + rng.normal(size=2) * size * 0.055
        tone = c(0.33, 0.45, 0.24) * rng.uniform(0.75, 1.2)
        for k in range(3):
            a = rng.uniform(0, 6.283) if k == 0 else a + 2.094
            lx, ly = int(cx + np.cos(a) * 4.2), int(cy + np.sin(a) * 4.2)
            gy, gx = np.mgrid[ly - 4:ly + 5, lx - 4:lx + 5]
            inside = np.hypot(gx - lx, gy - ly) < 3.9
            qy, qx = gy[inside] % size, gx[inside] % size
            albedo[qy, qx] = tone * (0.85 + 0.05 * np.hypot(gx - cx, gy - cy)[inside])[:, None]
            height[qy, qx] = 0.013
    albedo *= (1.0 + 0.09 * n.fractal(size, 313, 2, 10, 1.0))[..., None]
    height = n.blur(height, 0.7)
    return _finish(albedo, height, np.full((size, size), 0.9), metres, n.hollows(height, 6) * 90.0)


def straw(size, metres):
    """Thin, dry grass on the way from earth to turf."""
    ground, below = earth(size, metres)
    albedo, height = _strokes(size, 321, 3800, 24, 2.2, STRAWS, c(0.0, 0.0, 0.0))
    on = n.blur((height > 0.0).astype(float), 0.6)
    albedo = n.cover(ground[..., :3] * 0.92, albedo, np.where(height > 0.0, 1.0, 0.0))
    height = n.blur(height, 0.7) + n.fractal(size, 302, 8, 90, 0.7) * 0.0012
    return _finish(albedo, height, 0.92 - 0.04 * on, metres, n.hollows(height, 6) * 80.0)


def gravel(size, metres):
    """Cinders and crushed brick, driven into the ground."""
    f1, f2, tone = n.cells(size, 34, 34, 331)
    g1, _, other = n.cells(size, 80, 80, 332)
    fine = n.fractal(size, 333, 40, None, 0.4)
    wide = n.fractal(size, 334, 2, 12, 1.0)
    stone = n.step(0.02, 0.2, f2 - f1) * (tone > 0.25)
    small = n.step(0.55, 0.3, g1)
    base = c(0.47, 0.42, 0.355) * (1.0 + 0.1 * fine + 0.1 * wide)[..., None]
    grit = n.paint(other, [(0.0, c(0.42, 0.4, 0.37)), (1.0, c(0.62, 0.58, 0.52))])
    albedo = n.cover(base, grit, small * 0.7)
    big = n.paint(tone, [(0.25, c(0.45, 0.44, 0.42)), (0.6, c(0.58, 0.56, 0.52)),
                         (0.85, c(0.65, 0.62, 0.57)), (0.9, c(0.6, 0.41, 0.33)),
                         (1.0, c(0.52, 0.35, 0.29))])
    albedo = n.cover(albedo, big * (1.0 + 0.08 * fine)[..., None], stone * 0.9)
    dome = np.clip(1.0 - f1 * 1.3, 0.0, 1.0)
    height = stone * (0.004 + dome * 0.008) + small * 0.0018 + wide * 0.0015
    return _finish(albedo, height, 0.9 + 0.03 * fine, metres, n.hollows(height, 6) * 55.0)


# --- the map --------------------------------------------------------------------------------

def _along(points, x, z):
    """How far a place is from a line through `points`."""
    best = np.full(x.shape, 1e9)
    for (ax, az), (bx, bz) in zip(points, points[1:]):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
        best = np.minimum(best, np.hypot(x - ax - t * dx, z - az - t * dz))
    return best


def _curve(points, steps=10):
    """A smooth line through points."""
    p = np.array([points[0], *points, points[-1]], dtype=float)
    out = []
    for i in range(1, len(p) - 2):
        for t in np.arange(steps) / steps:
            a = 2 * p[i] + (p[i + 1] - p[i - 1]) * t
            a = a + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t
            a = a + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3
            out.append(tuple(a / 2))
    return [*out, tuple(p[-1])]


def _box(x, z, x0, x1, z0, z1):
    """How far a place is outside a rectangle; negative inside."""
    return np.maximum(np.maximum(x0 - x, x - x1), np.maximum(z0 - z, z - z1))


def ground_map():
    x0, z0, wide_, deep_ = l.MAP
    down = round(ACROSS * deep_ / wide_)
    z, x = np.mgrid[0:down, 0:ACROSS].astype(np.float64)
    x = (x + 0.5) / ACROSS * wide_ + x0
    z = (z + 0.5) / down * deep_ + z0

    def field(seed, low, high=None, fall=0.9):
        return n.fractal(ACROSS, seed, low, high, fall)[:down]

    wide, middle, fine = field(341, 5, 40), field(342, 18, 160, 0.8), field(343, 80, None, 0.5)
    out = np.hypot(np.maximum(np.abs(x) - l.PITCH_X, 0.0), np.maximum(np.abs(z) - l.PITCH_Z, 0.0))
    # Bare where they play, weeds towards the edges, and patches of both.
    grass = n.step(-0.2, 7.0, out + 1.5 * wide + 0.8 * middle)
    grass = np.minimum(grass, n.step(0.1, 1.5, out + 0.3 * middle))
    bald = n.step(0.75, 1.7, field(344, 7, 60) + 0.35 * middle)
    grass = grass * (1.0 - 0.8 * bald) * (0.82 + 0.13 * middle)
    for points, w in l.PATHS:
        d = _along(_curve(points), x, z) + 0.16 * middle + 0.12 * wide
        grass = grass * (1.0 - 0.94 * n.step(w * 1.5, w * 0.5, d))
    track = _curve(l.TRACK)
    d = _along(track, x, z)
    rut = n.step(0.34, 0.12, np.abs(d - l.WHEELS) + 0.05 * middle)
    grass = grass * (1.0 - 0.93 * rut)
    grass = grass * (1.0 - 0.3 * n.step(1.7, 0.8, d))
    gravel = np.zeros_like(x)
    g0, count, w, front = l.GARAGES
    for box, reach in (((g0 - 2, g0 + count * w + 1.5, front - 9, front + 3.6), 1.6),
                       ((*l.LANE, -46.0, l.FENCE + 1.0), 1.2),
                       ((36.4, 39.0, -44.0, -20.0), 0.9), ((36.8, 39.0, -20.0, 24.0), 0.9),
                       ((-64.0, 64.0, 21.0, 24.6), 0.8)):
        d = _box(x, z, *box) + 0.35 * middle + 0.4 * wide
        gravel = np.maximum(gravel, n.step(reach, -0.3, d))
    grass = grass * (1.0 - 0.8 * gravel * (0.8 + 0.2 * n.step(0.4, -0.6, middle)))
    # The gardens are tended: a lawn, beds, a path to every house.
    for a, b in l.GARDENS:
        inside = n.step(0.05, -0.05, _box(x, z, a, b, l.HOUSES, l.FENCE))
        lawn = 0.92 + 0.05 * middle
        path = n.step(0.5, 0.36, np.abs(x - (a + b) / 2 - 0.5 * np.sin(z * 0.35 + a)) + 0.03 * middle)
        grass = n.mix(grass, lawn * (1.0 - path), inside)
        gravel = n.mix(gravel, path * 0.9, inside)
    bed = np.zeros_like(x)
    for bx, bz, a, b in l.BEDS:
        bed = np.maximum(bed, n.step(0.12, -0.08, _box(x, z, bx - a, bx + a, bz - b, bz + b)
                                     + 0.05 * middle))
    grass, gravel = grass * (1.0 - bed), gravel * (1.0 - bed)
    # Under the old tree nothing grows, for the shade and the feet.
    d = np.hypot(x - l.OLD_TREE[0], (z - l.OLD_TREE[1]) * 1.3) + 0.5 * middle
    grass = grass * (0.12 + 0.88 * n.step(1.6, 4.2, d))
    # Weeds stand along every wall and fence, where no foot comes.
    edge = np.exp(-np.abs(z - l.FENCE - 0.2) / 0.5) * ((x > l.LANE[1]) & (x < l.GABLE[0]))
    grass = np.maximum(grass, 0.9 * edge * n.step(-1.0, 0.2, middle + wide))

    water = np.zeros_like(x)
    for px, pz, a, b, turn in l.PUDDLES:
        s, k = np.sin(np.radians(turn)), np.cos(np.radians(turn))
        u, v = (x - px) * k - (z - pz) * s, (x - px) * s + (z - pz) * k
        d = np.hypot(u / a, v / b) + 0.2 * middle + 0.14 * wide + 0.03 * fine
        water = np.maximum(water, n.step(1.7, 0.5, d))
    damp = 0.24 * rut + 0.34 * bed + 0.2 * n.step(0.9, 2.2, wide + 0.3 * middle)
    water = np.maximum(water, damp)
    grass = grass * (1.0 - n.step(0.35, 0.6, water))
    clean = 0.8 + 0.13 * wide + 0.07 * middle - 0.18 * rut - 0.3 * bed
    clean = np.where(out > 0.0, clean, n.mix(0.85, clean, 0.5))
    return np.clip(np.stack([grass, water, gravel, np.clip(clean, 0.1, 1.0)], -1), 0.0, 1.0)


# --- what grows on it ---------------------------------------------------------------------------

## Kinds of tufts, in the order lot_models.gd knows them.
KINDS = ["Grass", "Tall", "Weed", "Dandelion", "Daisy"]


def spots(ground):
    """Where tufts stand: kind, x, z, turn, size and tone, small whole numbers."""
    rng = np.random.default_rng(51)
    down, across = ground.shape[:2]
    x0, z0, wide, deep = l.MAP
    out = {k: [] for k in KINDS}

    def at(x, z):
        i = np.clip(((x - x0) / wide * across).astype(int), 0, across - 1)
        j = np.clip(((z - z0) / deep * down).astype(int), 0, down - 1)
        return ground[j, i]

    clumps = n.fractal(512, 52, 6, 60, 0.7)

    def sow(kind, tries, x_from, x_to, z_from, z_to, share, low, high, need=0.45, bunch=0.6):
        x, z = rng.uniform(x_from, x_to, tries), rng.uniform(z_from, z_to, tries)
        g = at(x, z)
        thick = clumps[(z * 7).astype(int) % 512, (x * 7).astype(int) % 512]
        keep = (g[:, 0] > need) & (g[:, 1] < 0.4) \
            & (rng.random(tries) < share * np.clip(g[:, 0] * (1.0 + bunch * thick), 0.0, 1.0))
        # Not on the roads, not where people park.
        keep &= (x < 38.0) & (z < 23.6)
        # Not where children who were sent off stand.
        keep &= ~((np.abs(z + 14.34) < 0.8) & (np.abs(np.abs(x) - 3.8) < 1.6))
        size = rng.uniform(low, high, tries) * (0.75 + 0.4 * g[:, 0])
        for i in np.flatnonzero(keep):
            out[kind].append([round(x[i] * 100), round(z[i] * 100), int(rng.integers(0, 360)),
                              round(size[i] * 100), int(rng.integers(0, 100))])

    # Far side, both ends, near side; shorter where the ring is.
    sow("Grass", 9000, -46, 38, -25.4, -14.0, 0.75, 0.6, 1.25)
    sow("Grass", 2600, -34, -24, -14, 19, 0.6, 0.6, 1.1)
    sow("Grass", 2600, 24, 38, -14, 19, 0.6, 0.6, 1.1)
    sow("Grass", 2400, -34, 34, 14.4, 23, 0.6, 0.55, 1.0)
    sow("Tall", 2200, -36, 38, -25.6, -22.2, 0.8, 0.75, 1.3, 0.45, 1.6)
    sow("Tall", 700, -34, 36, -22.2, -15.0, 0.5, 0.6, 0.95, 0.6, 2.4)
    sow("Tall", 1500, -60, -34.5, -23, 20, 0.6, 0.8, 1.35, 0.5, 1.6)
    sow("Weed", 420, -36, 38, -25.5, -16.0, 0.55, 0.6, 1.1, 0.5, 1.2)
    sow("Weed", 300, -30, 21, -39.0, -26.4, 0.35, 0.6, 1.0, 0.5, 1.0)
    sow("Dandelion", 1500, -36, 38, -25.0, -14.2, 0.5, 0.9, 1.35, 0.4, 1.6)
    sow("Daisy", 800, -36, 38, -25.0, -14.2, 0.5, 0.9, 1.3, 0.4, 1.8)
    sow("Dandelion", 500, -34, 38, -14, 23, 0.35, 0.8, 1.2, 0.45, 1.6)
    # Rows of vegetables in the beds.
    for bx, bz, a, b in l.BEDS:
        for u in np.arange(-a + 0.3, a - 0.1, 0.5):
            for v in np.arange(-b + 0.25, b - 0.1, 0.42):
                if rng.random() < 0.86:
                    out["Weed"].append([round((bx + u) * 100), round((bz + v) * 100),
                                        int(rng.integers(0, 360)), int(rng.integers(45, 70)),
                                        int(rng.integers(100, 140))])
    return out


def make(out):
    size = SIZE
    top = np.zeros((2 * size, 2 * size, 4), dtype=np.float32)
    below = np.zeros_like(top)
    mean = {}
    for i, (layer, metres) in enumerate(SOIL):
        a, b = globals()[layer](size, metres)
        mean[layer] = a[..., :3].reshape(-1, 3).mean(0).tolist()
        a[..., :3] = textures.encode(a[..., :3])
        y, x = i // 2 * size, i % 2 * size
        top[y:y + size, x:x + size], below[y:y + size, x:x + size] = a, b
        print("painted", layer, np.round(textures.encode(np.array(mean[layer])), 3))
    top[..., 3] = np.clip(top[..., 3], 12 / 255, 1.0)
    below[..., 3] = np.clip(below[..., 3], 4 / 255, 1.0)
    textures.save(top, os.path.join(out, "soil_colour.webp"), 84)
    h = 2 * size
    textures.save(below.reshape(h // 2, 2, h // 2, 2, 4).mean((1, 3)),
                  os.path.join(out, "soil_surface.webp"), 93)
    ground = ground_map()
    ground[..., 3] = np.clip(ground[..., 3], 4 / 255, 1.0)
    textures.save(ground.astype(np.float32), os.path.join(out, "ground_map.webp"), 82)
    return ground


def write_spots(ground, light, path):
    """`light`: six numbers that lead from x and z to the light map."""
    found = spots(ground)
    print("tufts:", {k: len(v) for k, v in found.items()})
    with open(path, "w", encoding="utf8", newline="\n") as file:
        json.dump({"light": light, **found}, file, separators=(",", ":"))
