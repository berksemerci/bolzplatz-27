# SPDX-License-Identifier: GPL-2.0-or-later
"""Trees, and the picture of the twigs their crowns are made of. Imported by
build.py.

A crown is a cloud of small cards with a twig on each. A card carries where
the crown as a whole looks at that place (as a colour, in place of paint), so
that the tree is lit as one round thing and not as a heap of paper.
"""
import math
import os

import numpy as np

import noise as n
import textures
from kit import unit

SIZE = 512


def _blank():
    return np.zeros((SIZE, SIZE, 4))


def _leaf(sheet, x, y, angle, long, wide, tone, fold=0.12, point=1.0, blunt=0.0):
    """One leaf that starts at x, y (pixels, y down)."""
    reach = int(long) + 3
    x0, x1 = max(0, int(x) - reach), min(SIZE, int(x) + reach)
    y0, y1 = max(0, int(y) - reach), min(SIZE, int(y) + reach)
    if x1 <= x0 or y1 <= y0:
        return
    gy, gx = np.mgrid[y0:y1, x0:x1]
    dx, dy = gx + 0.5 - x, gy + 0.5 - y
    along = (dx * math.cos(angle) + dy * math.sin(angle)) / long
    across = (-dx * math.sin(angle) + dy * math.cos(angle)) / wide
    t = np.clip(along, 0.0, 1.0)
    half = np.sin(math.pi * t ** 0.8) ** 0.8 * (1.0 - 0.25 * point * t) + blunt * (t < 0.9)
    cover = np.clip((half - np.abs(across)) * wide + 0.5, 0.0, 1.0) * (along > 0) * (along < 1)
    rib = np.exp(-(across * wide / 0.9) ** 2)
    veins = 0.5 + 0.5 * np.sin((along * 9.0 - np.abs(across) * 2.2) * 2 * math.pi)
    light = tone * (1.0 + fold * np.sign(across) + 0.14 * rib - 0.05 * veins - 0.12 * (1 - t))
    colour = np.stack([light * (1.0 + 0.05 * (tone - 0.8)), light, light * 0.94], -1)
    part = sheet[y0:y1, x0:x1]
    part[..., :3] = part[..., :3] * (1 - cover[..., None]) + colour * cover[..., None]
    part[..., 3] = np.maximum(part[..., 3], cover)


def _twig(sheet, path, wide, tone):
    for a, b in zip(path, path[1:]):
        a, b = np.array(a, float), np.array(b, float)
        long = np.linalg.norm(b - a)
        for t in np.linspace(0, 1, int(long) + 1):
            x, y = a + (b - a) * t
            xi, yi = int(x), int(y)
            r = max(1, int(wide))
            part = sheet[max(0, yi - r):yi + r, max(0, xi - r):xi + r]
            part[..., :3] = np.array((0.42, 0.34, 0.27)) * tone
            part[..., 3] = 1.0


def broadleaf(seed, blossom=False):
    rng = np.random.default_rng(seed)
    sheet = _blank()
    leaves = []
    for arm in range(17):
        base = np.array([SIZE * 0.5 + rng.normal() * 44, SIZE * 0.5 + rng.normal() * 44])
        a = arm * 2.4 + rng.uniform(-0.4, 0.4)
        path = [base]
        for _ in range(8):
            a += rng.normal() * 0.28
            path.append(path[-1] + np.array([math.cos(a), math.sin(a)]) * rng.uniform(15, 24))
        _twig(sheet, path, 2.4, 0.8)
        for k, at in enumerate(path):
            for side in (-1, 1):
                for _ in range(2 if k else 3):
                    leaves.append((*at, a + side * rng.uniform(0.35, 1.5), rng.uniform(21, 37)))
        leaves.append((*path[-1], a, 34))
    order = rng.permutation(len(leaves))
    for i, k in enumerate(order):
        x, y, a, long = leaves[k]
        depth = i / len(order)
        tone = 0.3 + 0.5 * depth + rng.normal() * 0.09
        if blossom:
            for p in range(5):
                _leaf(sheet, x, y, a + p * 2 * math.pi / 5, long * 0.5, long * 0.27,
                      min(tone + 0.18, 1.0), 0.03, 0.2)
        else:
            _leaf(sheet, x, y, a, long, long * rng.uniform(0.2, 0.27), tone)
    return sheet


def fir(seed):
    """A branch of a fir that grows from the left edge to the right."""
    rng = np.random.default_rng(seed)
    sheet = _blank()

    def needles(path, long, step, tone):
        for a, b in zip(path, path[1:]):
            a, b = np.array(a, float), np.array(b, float)
            way = math.atan2(*(b - a)[::-1])
            for t in np.arange(0, np.linalg.norm(b - a), step):
                at = a + (b - a) * t / np.linalg.norm(b - a)
                for side in (-1, 1):
                    _leaf(sheet, *at, way + side * rng.uniform(0.5, 1.0), long * rng.uniform(0.7, 1.1),
                          2.6, tone * rng.uniform(0.7, 1.1), 0.1)

    trunk = [(4, SIZE / 2)] + [(4 + i * 62, SIZE / 2 + rng.normal() * 5) for i in range(1, 9)]
    for tone in (0.55, 0.85):
        for i in range(1, 9):
            x, y = trunk[i]
            for side in (-1, 1):
                long = (1.0 - i / 9.5) * 235 * rng.uniform(0.8, 1.1)
                a = side * rng.uniform(0.75, 0.95)
                path = [(x + math.cos(a) * long * t, y + math.sin(a) * long * t + side * 12 * t * t)
                        for t in np.linspace(0, 1, 5)]
                _twig(sheet, path, 1.5, 0.7)
                needles(path, 24, 3.2, tone)
    _twig(sheet, trunk, 3.0, 0.8)
    needles(trunk, 26, 3.0, 0.9)
    return sheet


def picture(path):
    """Four twigs in one picture: leaves, more leaves, blossom, fir."""
    tiles = [broadleaf(5), broadleaf(6), broadleaf(7, True), fir(8)]
    full = np.zeros((2 * SIZE, 2 * SIZE, 4))
    for i, tile in enumerate(tiles):
        # The colour goes on past the edge of the leaves, or they get a rim.
        cover = tile[..., 3:4]
        soft, weight = tile[..., :3] * cover, cover.copy()
        for radius in (3, 9, 30):
            wide = np.stack([n.blur(soft[..., k], radius) for k in range(3)], -1)
            share = n.blur(weight[..., 0], radius)[..., None]
            tile[..., :3] = np.where(cover > 0.5, tile[..., :3], np.where(
                share > 0.02, wide / np.maximum(share, 1e-3), 0.55))
            if radius == 3:
                near = tile[..., :3].copy()
        tile[..., :3] = np.where(n.blur(weight[..., 0], 3)[..., None] > 0.02, near, tile[..., :3])
        y, x = i // 2 * SIZE, i % 2 * SIZE
        full[y:y + SIZE, x:x + SIZE] = tile
    full[..., 3] = np.clip(full[..., 3], 4 / 255, 1.0)
    full[..., :3] = textures.encode(np.clip(full[..., :3], 0, 1))
    textures.save(full.astype(np.float32), os.path.join(path, "leaves.webp"), 88)


def _card(kit, at, normal, size, tile, spin, crown, open_, droop=None):
    """A twig in the air. `crown` is where the tree looks here."""
    normal = unit(normal)
    side = unit(np.cross(normal, (0.0, 1.0, 0.0)) + 1e-6)
    up = np.cross(side, normal)
    c, s = math.cos(spin), math.sin(spin)
    right, top = side * c + up * s, up * c - side * s
    half = size * 0.5
    points = [at - right * half - top * half, at + right * half - top * half,
              at + right * half + top * half, at - right * half + top * half]
    tx, ty = tile % 2, tile // 2
    e = 0.004
    uv = [((tx + u) / 2, 1.0 - (ty + 1 - v) / 2) for u, v in ((e, e), (1 - e, e), (1 - e, 1 - e), (e, 1 - e))]
    kit.metres = 1.0
    kit.paint = tuple((unit(crown) * 0.5 + 0.5) ** 2)
    kit.layer, kit.by = int(kit.rng.integers(0, 16)), 0
    kit.add(points, [[0, 1, 2, 3]], uv)
    kit.open.append(open_)


def broadleaf_tree(wood, leaves, high=6.6, cards=620):
    """A tree of the street: a trunk that forks, a round crown in clumps."""
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    wood.use("bark")
    fork = high * 0.33
    wood.tube([(0, -0.1, 0), (0.02, 0.15, 0.01), (0.04, fork * 0.5, 0.03), (0.0, fork, 0.0),
               (-0.05, high * 0.55, 0.04), (0.03, high * 0.75, 0.0)],
              [0.2, 0.145, 0.115, 0.1, 0.06, 0.02], 9)
    middle = np.array((0.0, high * 0.66, 0.0))
    wide, tall = high * 0.31, high * 0.35
    clumps = []
    for i in range(11):
        a = i * 2.4 + rng.uniform(-0.3, 0.3)
        up = 1.0 - 2.0 * (i + 0.5) / 11
        flat = math.sqrt(1 - up * up)
        at = middle + np.array((math.sin(a) * flat * wide * 0.72, up * tall * 0.66, math.cos(a) * flat * wide * 0.72))
        clumps.append((at, high * rng.uniform(0.125, 0.165)))
        start = np.array((0.0, fork + (at[1] - fork) * 0.35, 0.0))
        if at[1] > fork + 0.2:
            knee = (start + at) / 2 + np.array((0, -0.15, 0))
            wood.use("bark")
            wood.tube([start, knee, at], [0.055, 0.035, 0.012], 5, caps=False)
    for i in range(cards):
        at, r = clumps[i % len(clumps)]
        d = unit(rng.normal(size=3))
        place = at + d * r * rng.uniform(0.55, 1.05)
        whole = unit((place - middle) / np.array((wide, tall, wide)))
        looks = unit(d * 0.75 + whole * 0.8 + np.array((0, 0.12, 0)))
        far = np.linalg.norm((place - middle) / np.array((wide, tall, wide)))
        shade = np.clip(0.18 + 0.6 * far ** 2 + 0.22 * looks[1], 0.1, 1.0)
        _card(leaves, place, unit(d + rng.normal(size=3) * 0.55), high * rng.uniform(0.13, 0.19),
              int(rng.integers(0, 2)), rng.uniform(0, 6.28), looks, shade)


def far_tree(wood, leaves, high=8.0, cards=60):
    """The same for the other shore, with few and large cards."""
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    wood.use("bark")
    wood.tube([(0, 0, 0), (0, high * 0.6, 0)], [0.2, 0.08], 5)
    middle = np.array((0.0, high * 0.62, 0.0))
    size = np.array((high * 0.33, high * 0.36, high * 0.33))
    for i in range(cards):
        d = unit(rng.normal(size=3))
        place = middle + d * size * rng.uniform(0.6, 0.95)
        shade = float(np.clip(0.55 + 0.35 * d[1], 0.2, 1.0))
        _card(leaves, place, unit(d + rng.normal(size=3) * 0.4), high * rng.uniform(0.3, 0.38),
              int(rng.integers(0, 2)), rng.uniform(0, 6.28), d, shade)


def fir_tree(wood, leaves, high=7.4, rings=13, around=9):
    rng = wood.rng
    leaves.open = []
    wood.density = 0.0
    wood.use("bark")
    wood.tube([(0, -0.1, 0), (0, high * 0.5, 0), (0, high * 0.97, 0)], [0.15, 0.09, 0.015], 7)
    for i in range(rings):
        t = i / (rings - 1)
        y = high * (0.13 + 0.82 * t)
        long = high * 0.27 * (1 - t) ** 0.85 + 0.22
        for k in range(max(5, round(around * (1 - 0.45 * t)))):
            a = k * 2 * math.pi / max(5, round(around * (1 - 0.45 * t))) + i * 1.3 + rng.uniform(-0.15, 0.15)
            out = np.array((math.sin(a), 0.0, math.cos(a)))
            drop = -0.38 + 0.5 * t + rng.uniform(-0.08, 0.08)
            way = unit(out + np.array((0, drop, 0)))
            side = unit(np.cross(way, (0, 1, 0)))
            up = np.cross(side, way)
            base = np.array((0.0, y, 0.0))
            e = 0.004
            half = long * 0.42
            points = [base - side * half, base - side * half + way * long,
                      base + side * half + way * long, base + side * half]
            uv = [((1 + u) / 2, 1.0 - (1 + 1 - v) / 2) for u, v in ((e, e), (1 - e, e), (1 - e, 1 - e), (e, 1 - e))]
            leaves.metres = 1.0
            looks = unit(out * 0.8 + up * 0.7)
            leaves.paint = tuple((looks * 0.5 + 0.5) ** 2)
            leaves.layer, leaves.by = int(rng.integers(0, 16)), 0
            leaves.add(points, [[0, 1, 2, 3]], uv)
            leaves.open.append(float(np.clip(0.45 + 0.4 * t, 0, 1)))
