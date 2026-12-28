# SPDX-License-Identifier: GPL-2.0-or-later
"""What lies about on the quay: crates, pallets, barrels, fish boxes, coils,
nets, pots, sacks, containers. Imported by build.py. Each stands on the
ground around the origin of the kit."""
import math

import numpy as np

import plan as p


def crate(kit, size=(1.0, 0.8, 0.8), tone=1.0, lid=True):
    """A crate of boards with battens around it."""
    w, h, d = size
    rng = kit.rng
    base = np.array((0.9, 0.83, 0.74)) * tone
    t = 0.022
    kit.use("timber", tuple(base))
    # Dark inside, seen between the boards.
    kit.use("timber", tuple(base * 0.3))
    kit.box((-w / 2 + t, 0.06, -d / 2 + t), (w / 2 - t, h - t * 1.5, d / 2 - t), 0.0)
    rows = max(3, round(h / 0.17))
    step = (h - 0.05) / rows
    for i in range(rows):
        y = 0.05 + i * step
        for s in (-1, 1):
            kit.use("timber", tuple(base)).shade(0.16)
            kit.box((-w / 2, y + 0.006, s * d / 2 - t * (s > 0)), (w / 2, y + step - 0.006,
                    s * d / 2 + t * (s < 0)), 0.005, 0, 0.002)
            kit.use("timber", tuple(base)).shade(0.16)
            kit.box((s * w / 2 - t * (s > 0), y + 0.006, -d / 2 + t), (s * w / 2 + t * (s < 0),
                    y + step - 0.006, d / 2 - t), 0.005, 2, 0.002)
    if lid:
        boards = max(3, round(d / 0.17))
        wide = d / boards
        for i in range(boards):
            kit.use("timber", tuple(base)).shade(0.16)
            z = -d / 2 + i * wide
            kit.box((-w / 2, h - t, z + 0.005), (w / 2, h, z + wide - 0.005), 0.005, 0, 0.002)
    kit.use("timber", tuple(base * 0.86))
    b = 0.075
    for sx in (-1, 1):
        for sz in (-1, 1):
            x = sx * (w / 2 - b * 0.9)
            z = sz * (d / 2 + t * 0.5)
            kit.box((x - b / 2, 0.0, z - t * 0.55), (x + b / 2, h + 0.004, z + t * 0.55), 0.005, 1)
    for sx in (-1, 1):
        kit.box((sx * w / 2 - 0.012 + sx * 0.012, 0.05, -d / 2 + 0.02),
                (sx * w / 2 + 0.012 + sx * 0.012, 0.05 + b, d / 2 - 0.02), 0.005, 2)
        kit.box((sx * w / 2 - 0.012 + sx * 0.012, h - b - 0.03, -d / 2 + 0.02),
                (sx * w / 2 + 0.012 + sx * 0.012, h - 0.03, d / 2 - 0.02), 0.005, 2)
        kit.box((sx * (w / 2 - b * 0.9) - b / 2, h, -d / 2), (sx * (w / 2 - b * 0.9) + b / 2,
                h + 0.02, d / 2), 0.005, 2)
    for z in (-d / 2 + 0.08, d / 2 - 0.08):
        kit.box((-w / 2 + 0.02, 0.0, z - 0.04), (w / 2 - 0.02, 0.055, z + 0.04), 0.006, 0)


def pallet(kit, tone=1.0):
    base = np.array((0.88, 0.82, 0.74)) * tone
    for z in (-0.35, 0.0, 0.35):
        kit.use("timber", tuple(base)).shade(0.1)
        kit.box((-0.6, 0.0, z - 0.05), (0.6, 0.022, z + 0.05), 0.004, 0)
        for x in (-0.53, 0.0, 0.53):
            kit.use("timber", tuple(base * 0.85)).shade(0.1)
            kit.box((x - 0.07, 0.022, z - 0.05), (x + 0.07, 0.1, z + 0.05), 0.005, 0)
    for i in range(7):
        z = -0.4 + i * 0.8 / 6
        kit.use("timber", tuple(base)).shade(0.16)
        kit.box((-0.6, 0.1, z - 0.045), (0.6, 0.122, z + 0.045), 0.004, 0, 0.003)


def pallets(kit, count):
    for i in range(count):
        with kit.at(kit.between(-0.03, 0.03), i * 0.124, kit.between(-0.03, 0.03),
                    turn=kit.between(-3, 3)):
            pallet(kit, kit.between(0.75, 1.0))


def barrel(kit, tone=1.0):
    """An oak barrel with iron hoops."""
    h, r, belly = 0.88, 0.27, 0.075

    def radius(y):
        return r + belly * (1.0 - (2.0 * y / h - 1.0) ** 2)

    kit.use("timber", (0.62 * tone, 0.5 * tone, 0.4 * tone))
    sides = 18
    rows = []
    for j in range(sides + 1):
        a = 2 * math.pi * j / sides
        row = []
        for y in np.linspace(0.0, h, 9):
            row.append((math.sin(a) * radius(y), y, math.cos(a) * radius(y)))
        rows.append(row)
    # Staves stand upright, so the grain runs from the bottom to the top.
    kit.surface(rows, flip=True)
    kit.use("timber", (0.55 * tone, 0.45 * tone, 0.36 * tone))
    kit.turned([(r, h), (r - 0.022, h)], sides)
    kit.turned([(r - 0.022, h), (r - 0.022, h - 0.035)], sides)
    kit.disc(r - 0.022, h - 0.035, sides)
    kit.use("iron", (0.9, 0.85, 0.8))
    for y0, y1 in ((0.03, 0.075), (0.19, 0.23), (0.62, 0.66), (0.805, 0.85)):
        kit.turned([(radius(y0), y0), (radius(y0) + 0.006, y0), (radius(y1) + 0.006, y1),
                    (radius(y1), y1)], sides)


def drum(kit, paint=(0.2, 0.36, 0.5), by="own"):
    """A steel drum of two hundred litres."""
    kit.use("steel", paint, by)
    r = 0.29
    kit.turned([(r - 0.012, 0.0), (r, 0.01), (r, 0.03), (r - 0.008, 0.04), (r - 0.008, 0.27),
                (r + 0.006, 0.29), (r + 0.006, 0.305), (r - 0.008, 0.325), (r - 0.008, 0.56),
                (r + 0.006, 0.58), (r + 0.006, 0.595), (r - 0.008, 0.615), (r - 0.008, 0.85),
                (r, 0.86), (r, 0.885), (r - 0.012, 0.89), (r - 0.02, 0.87)], 18)
    kit.disc(r - 0.02, 0.87, 18)
    kit.use("iron", (1.0, 0.98, 0.95))
    with kit.at(0.17, 0.87, 0.05):
        kit.turned([(0.035, 0.0), (0.035, 0.018), (0.0, 0.02)], 8)


FISH_BOX = [(0.18, 0.38, 0.56), (0.8, 0.45, 0.18), (0.82, 0.8, 0.74), (0.24, 0.45, 0.38)]


def fish_box(kit, paint, full=False):
    """A shallow plastic box with handles, some with ice in them."""
    w, h, d, t = 0.78, 0.19, 0.46, 0.022
    kit.use("plain", paint).shade(0.08)
    kit.box((-w / 2, 0.0, -d / 2), (w / 2, 0.025, d / 2), 0.006)
    for s in (-1, 1):
        kit.box((-w / 2, 0.02, s * d / 2 - t * (s > 0)), (w / 2, h, s * d / 2 + t * (s < 0)), 0.006)
        kit.box((s * w / 2 - t * (s > 0), 0.02, -d / 2 + t), (s * w / 2 + t * (s < 0), h,
                d / 2 - t), 0.006)
        kit.box((s * w / 2 - 0.016, h - 0.03, -d / 2 - 0.012), (s * w / 2 + 0.016, h + 0.006,
                d / 2 + 0.012), 0.006)
        kit.box((-w / 2 - 0.012, h - 0.03, s * d / 2 - 0.016), (w / 2 + 0.012, h + 0.006,
                s * d / 2 + 0.016), 0.006)
        for x in (-0.24, 0.0, 0.24):
            kit.box((x - 0.012, 0.03, s * d / 2 - 0.009 + s * 0.006),
                    (x + 0.012, h - 0.03, s * d / 2 + 0.009 + s * 0.006), 0.004)
    if full:
        kit.use("concrete", (1.0, 1.0, 1.0))
        rows = []
        for z in np.linspace(d / 2 - t, -d / 2 + t, 5):
            rows.append([(x, h - 0.045 + kit.between(-0.018, 0.018), z)
                         for x in np.linspace(-w / 2 + t, w / 2 - t, 8)])
        kit.surface(rows)


def fish_boxes(kit, columns=3, most=4):
    for c in range(columns):
        paint = FISH_BOX[int(kit.rng.integers(len(FISH_BOX)))]
        high = int(kit.rng.integers(1, most + 1))
        for i in range(high):
            with kit.at((c - (columns - 1) / 2) * 0.86 + kit.between(-0.03, 0.03), i * 0.187,
                        kit.between(-0.03, 0.03), turn=kit.between(-3.5, 3.5)):
                fish_box(kit, paint, i == high - 1 and kit.rng.random() < 0.6)


def coil(kit, radius=0.42, layers=3, thick=0.026, tail=True):
    """A rope coiled down on the ground, its end lying beside it."""
    path = []
    turns = 5
    k = 16
    for layer in range(layers):
        for i in range(turns * k):
            a = i / k * 2 * math.pi
            share = i / (turns * k)
            r = radius - thick * 1.9 * turns * (share if layer % 2 == 0 else 1.0 - share)
            r += 0.008 * math.sin(a * 2.0 + layer)
            path.append((math.cos(a) * r, thick * (1.0 + 1.8 * layer) + 0.004 * math.sin(3 * a),
                         math.sin(a) * r))
    if tail:
        start = [(radius + 0.75, thick, -0.35), (radius + 0.6, thick, -0.1),
                 (radius + 0.35, thick, -0.05), (radius + 0.15, thick, -0.18)]
        path = start + path
    kit.rope(path, thick, 5, paint=(1.0, 0.97, 0.92))


def net_heap(kit, size=(1.3, 0.55, 0.9), paint=(0.26, 0.42, 0.38), floats=9):
    """A heap of fishing net with its cork floats."""
    w, h, d = size
    rng = kit.rng
    phase = rng.uniform(0, 6.28, 6)

    def top(u, v):
        r = math.hypot(u, v)
        base = max(0.0, 1.0 - r ** 2.4)
        lump = 0.16 * math.sin(u * 5.1 + phase[0]) * math.sin(v * 4.3 + phase[1]) \
            + 0.1 * math.sin(u * 9.0 + phase[2] + v * 3.0) + 0.06 * math.sin(v * 13.0 + phase[3])
        return h * max(0.0, base * (0.86 + lump) ** 1.0) ** 0.8

    kit.use("netting", paint)
    rows = []
    n = 13
    for v in np.linspace(1.0, -1.0, n):
        row = []
        for u in np.linspace(-1.0, 1.0, n + 4):
            # A square drawn into a round heap.
            x = u * math.sqrt(1.0 - 0.5 * v * v)
            z = v * math.sqrt(1.0 - 0.5 * u * u)
            row.append((x * w / 2, top(x, z) - 0.005, z * d / 2))
        rows.append(row)
    kit.surface(rows)
    line = []
    for i in range(floats):
        a = phase[4] + i * 0.62
        r = 0.72 - 0.045 * i
        x, z = math.cos(a) * r, math.sin(a) * r
        at = (x * w / 2, top(x, z) + 0.025, z * d / 2)
        line.append(at)
        kit.use("plain", (0.86, 0.4, 0.16) if i % 3 else (0.9, 0.82, 0.62)).shade(0.12)
        with kit.at(*at, turn=math.degrees(-a) + 90, roll=90):
            kit.turned([(0.0, -0.07), (0.035, -0.062), (0.05, -0.02), (0.05, 0.02), (0.035, 0.062),
                        (0.0, 0.07)], 8)
    kit.rope(np.array(line), 0.009, 4)


def pot(kit):
    """A pot for lobsters: a wooden base with hoops and net over them."""
    kit.use("timber", (0.7, 0.62, 0.52))
    for z in (-0.2, 0.0, 0.2):
        kit.box((-0.34, 0.0, z - 0.03), (0.34, 0.03, z + 0.03), 0.004, 0)
    for x in (-0.3, 0.0, 0.3):
        arch = [(x, 0.03 + 0.36 * math.sin(a), 0.23 * math.cos(a))
                for a in np.linspace(0, math.pi, 9)]
        kit.use("timber", (0.62, 0.53, 0.42))
        kit.tube(arch, 0.014, 5)
    kit.use("netting", (0.2, 0.33, 0.42))
    rows = []
    for x in (-0.3, 0.0, 0.3):
        rows.append([(x, 0.03 + 0.35 * math.sin(a), 0.222 * math.cos(a))
                     for a in np.linspace(0, math.pi, 9)])
    kit.surface(rows)
    for s in (-1, 1):
        ends = [(s * 0.3, 0.03, 0.222)] + [(s * 0.3, 0.03 + 0.35 * math.sin(a), 0.222 * math.cos(a))
                                          for a in np.linspace(0, math.pi, 9)][1:]
        order = list(range(len(ends)))
        kit.add(ends, [order if s < 0 else order[::-1]],
                [(e[2], e[1]) for e in (ends if s < 0 else ends[::-1])],
                [(e[2] + 0.23, e[1]) for e in (ends if s < 0 else ends[::-1])], [0], [(0.5, 0.4)])


def pots(kit, columns=3, rows=2, levels=3):
    for level in range(levels):
        for i in range(columns):
            for j in range(rows):
                if level == levels - 1 and kit.rng.random() < 0.45:
                    continue
                with kit.at((i - (columns - 1) / 2) * 0.72 + kit.between(-0.02, 0.02),
                            level * 0.385, (j - (rows - 1) / 2) * 0.52,
                            turn=kit.between(-4, 4)):
                    pot(kit)


def sack(kit, tone=1.0):
    """A filled sack lying on its side."""
    kit.use("canvas", (0.72 * tone, 0.62 * tone, 0.46 * tone))
    rows = []
    for t in np.linspace(0.0, 1.0, 8):
        x = (t - 0.5) * 0.85
        fat = (1.0 - abs(2 * t - 1) ** 3.5) ** 0.5
        ring_ = []
        for k in range(12):
            a = 2 * math.pi * k / 12
            y = math.sin(a) * 0.13 * fat
            z = math.cos(a) * (0.25 * (0.55 + 0.45 * fat))
            ring_.append((x, max(0.0, y + 0.12), z))
        rows.append(ring_)
    kit.surface(rows, closed_u=True, flip=True)


def sacks(kit):
    for x, y, z, t in ((-0.45, 0, 0.0, 4), (0.45, 0, 0.03, -6), (0.0, 0.2, 0.02, 85),
                       (-0.45, 0.2, 0.0, 7), (0.5, 0.21, 0.0, -3), (0.02, 0.4, 0.0, 3)):
        with kit.at(x, y, z, turn=t):
            sack(kit, kit.between(0.85, 1.05))


def container(kit, by="first", paint=(1.0, 1.0, 1.0), doors=1, detail=True):
    """A sea container of twenty feet, its long side along x, the doors at the
    end `doors` points to. Its walls are folded and have seen some knocks."""
    L, H, W = 6.06, 2.59, 2.44
    rng = kit.rng
    kit.use("steel", paint, by)
    post = 0.13
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (L / 2 - post / 2), sz * (W / 2 - post / 2)
            kit.block((x, H / 2, z), (post, H, post), 0.012, 1)
    for y, high in ((0.075, 0.15), (H - 0.055, 0.11)):
        for sz in (-1, 1):
            kit.block((0.0, y, sz * (W / 2 - 0.045)), (L - 2 * post, high, 0.07), 0.01, 0)
        for sx in (-1, 1):
            kit.block((sx * (L / 2 - 0.05), y, 0.0), (0.08, high, W - 2 * post), 0.01, 2)
    # The folded walls. Dents push a few folds in.
    dents = [(rng.uniform(-2.4, 2.4), rng.uniform(0.5, 1.8), rng.uniform(0.25, 0.6),
              rng.uniform(0.02, 0.055)) for _ in range(4)]

    def dent(x, y):
        return sum(deep * math.exp(-((x - dx) ** 2 + (y - dy) ** 2) / (wide * wide))
                   for dx, dy, wide, deep in dents)

    def fold(low, high, pitch):
        xs, out = [], []
        x = low
        while x < high - pitch * 0.5:
            for dx, o in ((0.0, 0.0), (0.3, 0.0), (0.5, 1.0), (0.8, 1.0)):
                xs.append(x + dx * pitch)
                out.append(o)
            x += pitch
        xs.append(high)
        out.append(0.0)
        return xs, out

    pitch = 0.28 if detail else 0.56
    ys = (0.15, 0.6, 1.1, 1.6, 2.1, H - 0.11) if detail else (0.15, H - 0.11)
    for s in (-1, 1):
        xs, out = fold(-L / 2 + post, L / 2 - post, pitch)
        rows = []
        for y in ys:
            rows.append([(x, y, s * (W / 2 - 0.05 + 0.034 * o - (dent(x, y) if s > 0 else 0.0)))
                         for x, o in zip(xs, out)])
        kit.surface(rows, flip=s < 0)
    end = -doors
    zs, out = fold(-W / 2 + post, W / 2 - post, pitch)
    rows = [[(end * (L / 2 - 0.05 + 0.034 * o), y, z) for z, o in zip(zs, out)]
            for y in (0.15, H - 0.11)]
    kit.surface(rows, flip=end > 0)
    # The roof is folded across.
    xs, out = fold(-L / 2 + post, L / 2 - post, pitch * 1.5)
    kit.surface([[(x, H - 0.045 + 0.018 * o, z) for x, o in zip(xs, out)]
                 for z in (W / 2 - 0.06, -W / 2 + 0.06)])
    # The doors with their rods.
    x = doors * (L / 2 - 0.06)
    for s in (-1, 1):
        kit.use("steel", paint, by)
        a, b = sorted((s * 0.012, s * (W / 2 - post)))
        kit.box((x - 0.03, 0.16, a), (x + 0.03, H - 0.12, b), 0.012, 1)
        for y in (0.55, 1.3, 2.05):
            kit.box((x + doors * 0.03 - 0.008, y - 0.05, a + 0.06),
                    (x + doors * 0.03 + 0.008, y + 0.05, b - 0.06), 0.004, 2)
        kit.use("iron", (1.0, 1.0, 1.0))
        for z in (s * 0.28, s * 0.78):
            kit.tube([(x + doors * 0.075, 0.1, z), (x + doors * 0.075, H - 0.06, z)], 0.018, 6)
            for y in (0.3, 1.3, 2.3):
                kit.block((x + doors * 0.055, y, z), (0.05, 0.07, 0.1), 0.006)
            kit.beam((x + doors * 0.1, 1.05, z), (x + doors * 0.1, 1.0, z + s * 0.32), 0.03, 0.012,
                     0.004)
    kit.use("iron")
    for sx in (-1, 1):
        for sy in (0.06, H - 0.06):
            for sz in (-1, 1):
                kit.block((sx * (L / 2 - 0.085), sy, sz * (W / 2 - 0.08)), (0.18, 0.12, 0.165),
                          0.012)


def bin_(kit):
    """A litter bin of slats in an iron frame."""
    kit.use("iron", (0.8, 0.9, 0.85))
    for y in (0.08, 0.42, 0.78):
        kit.turned([(0.215, y - 0.02), (0.225, y - 0.02), (0.225, y + 0.02), (0.215, y + 0.02)], 16)
    kit.turned([(0.2, 0.05), (0.2, 0.0)][::-1], 16)
    for i in range(14):
        with kit.at(turn=i * 360 / 14):
            kit.use("timber", (0.62, 0.45, 0.32)).shade(0.12)
            kit.box((-0.038, 0.05, 0.195), (0.038, 0.84, 0.213), 0.004, 1)
    kit.use("rubber")
    kit.disc(0.19, 0.7, 16)


def life_ring(kit):
    """A life ring on its post."""
    kit.use("timber", (0.9, 0.9, 0.88))
    kit.box((-0.05, -0.05, -0.05), (0.05, 1.55, 0.05), 0.012, 1)
    kit.use("plain", (0.74, 0.2, 0.14))
    kit.box((-0.3, 0.72, 0.05), (0.3, 1.42, 0.075), 0.015)
    big, small = 0.25, 0.062
    for part in range(8):
        kit.use("plain", (0.93, 0.92, 0.88) if part % 2 else (0.86, 0.33, 0.14))
        path = [(math.sin(a) * big, 1.07 + math.cos(a) * big, 0.13)
                for a in np.linspace(part * math.pi / 4, (part + 1) * math.pi / 4, 5)]
        kit.tube(path, small, 9, caps=False)
    loops = []
    for i in range(33):
        a = i / 32 * 2 * math.pi
        r = big + 0.07 + 0.045 * abs(math.sin(2 * a))
        loops.append((math.sin(a) * r, 1.07 + math.cos(a) * r, 0.135))
    kit.rope(loops, 0.008, 4)


def handcart(kit):
    """A two-wheeled cart with its handles on the ground, sacks on it."""
    base = (0.72, 0.6, 0.46)
    with kit.at(0.0, 0.42, 0.0, roll=-9):
        for i in range(6):
            kit.use("timber", base).shade(0.14)
            z = -0.42 + i * 0.14
            kit.box((-0.75, 0.0, z + 0.004), (0.75, 0.03, z + 0.136), 0.006, 0)
        kit.use("steel", (0.3, 0.45, 0.42))
        for z in (-0.4, 0.4):
            kit.box((-1.35, -0.07, z - 0.03), (0.78, 0.0, z + 0.03), 0.012, 0)
            kit.box((-0.75, 0.03, z - 0.012), (0.75, 0.2, z + 0.012), 0.008, 0)
        kit.box((0.72, 0.03, -0.4), (0.75, 0.34, 0.4), 0.008, 2)
        with kit.at(0.1, 0.03, 0.0, turn=90):
            sack(kit)
        with kit.at(-0.4, 0.03, 0.0, turn=84):
            sack(kit, 0.9)
    for z in (-0.52, 0.52):
        wheel(kit, (0.1, 0.38, z), 0.38)
    kit.use("iron")
    kit.tube([(0.1, 0.38, -0.55), (0.1, 0.38, 0.55)], 0.022, 6)


def wheel(kit, at, radius, spokes=10):
    kit.use("timber", (0.55, 0.42, 0.3))
    path = [(at[0] + math.cos(a) * radius * 0.92, at[1] + math.sin(a) * radius * 0.92, at[2])
            for a in np.linspace(0, 2 * math.pi, 21)[:-1]]
    kit.tube(path, 0.032, 6, closed=True)
    for i in range(spokes):
        a = 2 * math.pi * i / spokes
        kit.beam(at, (at[0] + math.cos(a) * radius * 0.9, at[1] + math.sin(a) * radius * 0.9,
                 at[2]), 0.028, 0.028, 0.005)
    kit.use("iron")
    path = [(at[0] + math.cos(a) * radius * 0.985, at[1] + math.sin(a) * radius * 0.985, at[2])
            for a in np.linspace(0, 2 * math.pi, 21)[:-1]]
    kit.tube(path, 0.016, 5, closed=True)
    kit.tube([(at[0], at[1], at[2] - 0.07), (at[0], at[1], at[2] + 0.07)], 0.05, 9)


def anchor(kit):
    """An old anchor that has been laid aside, flat on the ground."""
    kit.use("iron", (1.0, 0.95, 0.9))
    kit.tube([(0.0, 0.1, -0.95), (0.0, 0.12, 0.6)], [0.05, 0.065], 8)
    arms = [(math.sin(a) * 0.72, 0.1, 0.62 - (1 - math.cos(a)) * 0.95)
            for a in np.linspace(-1.05, 1.05, 11)]
    kit.tube(arms, [0.02, 0.035, 0.045, 0.055, 0.062, 0.066, 0.062, 0.055, 0.045, 0.035, 0.02], 8)
    for s in (-1, 1):
        with kit.at(s * 0.56, 0.1, 0.26, turn=s * 42):
            kit.solid([(-0.13, -0.012, -0.1), (0.13, -0.012, -0.1), (0.0, -0.012, 0.2),
                       (-0.13, 0.035, -0.1), (0.13, 0.035, -0.1), (0.0, 0.03, 0.2)],
                      [[0, 1, 2], [5, 4, 3], [1, 0, 3, 4], [2, 1, 4, 5], [0, 2, 5, 3]], 0.01)
    with kit.at(0.0, 0.1, -0.78, tilt=78):
        kit.tube([(-0.55, 0.0, 0.0), (0.55, 0.0, 0.0)], 0.032, 7)
    ring_ = [(math.cos(a) * 0.12, 0.09, -1.05 + math.sin(a) * 0.12)
             for a in np.linspace(0, 2 * math.pi, 13)[:-1]]
    kit.tube(ring_, 0.02, 6, closed=True)


def gull(kit, turn=0.0):
    """A herring gull that stands about."""
    white, grey, black = (0.93, 0.93, 0.92), (0.62, 0.66, 0.7), (0.13, 0.13, 0.14)
    with kit.at(turn=turn):
        kit.use("plain", white)
        rows = []
        for x, y, r in ((-0.17, 0.17, 0.012), (-0.12, 0.165, 0.045), (-0.04, 0.165, 0.072),
                        (0.05, 0.18, 0.076), (0.11, 0.215, 0.058), (0.135, 0.255, 0.04),
                        (0.15, 0.285, 0.041), (0.175, 0.3, 0.038), (0.2, 0.298, 0.022),
                        (0.21, 0.297, 0.004)):
            rows.append([(x, y + math.sin(a) * r, math.cos(a) * r * 0.85)
                         for a in np.linspace(0, 2 * math.pi, 9)[:-1]])
        kit.surface(rows, closed_u=True, flip=True)
        for s in (-1, 1):
            kit.use("plain", grey)
            wing = [[(0.08, 0.235, s * 0.055), (-0.05, 0.225, s * 0.05), (-0.17, 0.195, s * 0.022)],
                    [(0.07, 0.19, s * 0.078), (-0.05, 0.175, s * 0.078), (-0.18, 0.178, s * 0.03)]]
            kit.surface(wing, flip=s < 0)
            kit.use("plain", black)
            kit.surface([[(-0.17, 0.198, s * 0.022), (-0.26, 0.182, s * 0.006)],
                         [(-0.18, 0.176, s * 0.032), (-0.26, 0.176, s * 0.008)]], flip=s < 0)
            kit.use("plain", (0.86, 0.6, 0.42))
            kit.tube([(0.01, 0.0, s * 0.03), (0.0, 0.11, s * 0.03)], 0.006, 4)
        kit.use("plain", (0.9, 0.7, 0.2))
        kit.tube([(0.2, 0.296, 0.0), (0.25, 0.286, 0.0)], [0.011, 0.004], 5)


def tyre(kit, radius=0.33, thick=0.11):
    """An old tyre standing in the plane of x and y, as boats hang them out."""
    kit.use("rubber")
    path = [(math.cos(a) * radius, math.sin(a) * radius, 0.0)
            for a in np.linspace(0, 2 * math.pi, 17)[:-1]]
    kit.tube(path, thick, 8, closed=True)
