# SPDX-License-Identifier: GPL-2.0-or-later
"""The boats of the harbour. Imported by build.py. Each lies on the water
around the origin of the kit: y is 0 at the water, the bow points to positive
x. Nothing of a hull reaches more than a finger's breadth below the water,
because the game shows the boats a second time upside down as their
reflection."""
import math

import numpy as np

import cargo
import quay

CABIN = (0.9, 0.88, 0.82)
TAR = (0.16, 0.16, 0.17)
IRON = (0.9, 0.9, 0.9)
WOOD = (0.78, 0.6, 0.44)


class Hull:
    """The shape of a hull: how wide and how high it is along its length."""

    def __init__(self, length, beam, stern=0.55, stern_part=0.12, bow_part=0.34, bow_power=1.7,
                 low=1.0, fore=1.5, aft=1.1, lowest=0.4, rake=0.5, tuck=0.12, count=18):
        self.length, self.beam = length, beam
        self.stern, self.stern_part = stern, stern_part
        self.bow_part, self.bow_power = bow_part, bow_power
        self.low, self.fore, self.aft, self.lowest = low, fore, aft, lowest
        self.rake, self.tuck = rake, tuck
        # Stations closer together where the hull is round.
        t = np.linspace(0.0, 1.0, count)
        self.t = t - 0.09 * np.sin(2 * math.pi * t) * -1.0 * 0.0 \
            + 0.055 * np.sin(math.pi * t) * (2 * t - 1) * 1.0
        self.t[0], self.t[-1] = 0.0, 1.0

    def half(self, t):
        if t < self.stern_part:
            s = 1.0 - t / self.stern_part
            return self.beam * 0.5 * (self.stern + (1 - self.stern) * math.sqrt(1 - s * s))
        if t > 1.0 - self.bow_part:
            s = (t - 1.0 + self.bow_part) / self.bow_part
            return self.beam * 0.5 * max(0.0, 1.0 - s ** self.bow_power) ** 0.8
        return self.beam * 0.5

    def sheer(self, t):
        if t > self.lowest:
            s = (t - self.lowest) / (1.0 - self.lowest)
            return self.low + (self.fore - self.low) * s * s
        s = (self.lowest - t) / self.lowest
        return self.low + (self.aft - self.low) * s * s

    def point(self, t, h, side, inset=0.0, extra=0.0):
        """A point of the skin at share `h` of its height."""
        wide = self.half(t)
        # Fuller at the deck than at the water, most of all fore and aft.
        ends = max(0.0, (t - 1.0 + self.bow_part) / self.bow_part) if self.bow_part else 0.0
        pinch = 1.0 - self.tuck * (1.0 - h) ** 1.4 * (0.35 + 1.6 * ends)
        x = (t - 0.5) * self.length
        x -= self.rake * (1.0 - h) * max(0.0, (t - 0.62) / 0.38) ** 2
        x += self.rake * 0.35 * (1.0 - h) * max(0.0, 1.0 - t / 0.18) ** 2
        z = max(0.0, wide * pinch - inset)
        return (x, self.sheer(t) * h + extra, side * z)

    def ring(self, h, inset=0.0, extra=0.0):
        """Once around the hull, from the stern along positive z to the bow and
        back."""
        near = [self.point(t, h, 1.0, inset, extra) for t in self.t]
        away = [self.point(t, h, -1.0, inset, extra) for t in self.t[::-1]]
        if self.half(1.0) < 1e-6 or inset > 0:
            away = away[1:]
        return near + away

    def level(self, h, y, inset=0.0):
        return [(x, y if y is not None else yy, z) for x, yy, z in self.ring(h, inset)]


def skin(kit, hull, shares, inset=0.0):
    """The side of a hull between shares of its height."""
    kit.surface([hull.ring(h, inset) for h in shares], closed_u=True)


def rail(kit, hull, h, radius, extra=0.0, out=0.0, sides=6, t0=0.0, t1=1.0):
    """A strake or a bar that follows the hull, on both sides."""
    for s in (1.0, -1.0):
        path = [hull.point(t, h, s, -out, extra) for t in np.linspace(t0, t1, 22)]
        kit.tube(path, radius, sides)


def bulwark(kit, hull, thick, deck, cap=0.05):
    """The inside of the side above the deck and the rail that caps it."""
    out = hull.ring(1.0)
    inside = hull.ring(1.0, thick)
    if len(out) != len(inside):
        out = out[:len(inside)]
    low = [(x, y - deck, z) for x, y, z in inside]
    kit.surface([low, inside], closed_u=True, flip=True)
    return inside, out


def cap_rail(kit, hull, thick, high=0.04, over=0.03):
    """A flat rail on top of the bulwark."""
    a = hull.ring(1.0, -over)
    b = hull.ring(1.0, thick + over)
    n = min(len(a), len(b))
    a, b = a[:n], b[:n]
    up = lambda ring, d: [(x, y + d, z) for x, y, z in ring]
    kit.surface([up(a, -0.01), up(a, high), up(b, high), up(b, -0.01)], closed_u=True)


def deck(kit, hull, inset, drop, camber=0.04, t0=0.0, t1=1.0, count=16):
    """The deck, seen from above."""
    rows = []
    ts = np.linspace(t0, t1, count)
    for share in (1.0, 0.5, 0.0, -0.5, -1.0):
        row = []
        for t in ts:
            x, y, z = hull.point(t, 1.0, 1.0, inset)
            row.append((x, y - drop + camber * (1.0 - share * share), z * share))
        rows.append(row)
    kit.surface(rows)


def pane(kit, corners, out=0.012, by="lit", frame=None, bar=0.045):
    """A window: four corners counter-clockwise from outside, a frame around."""
    c = np.asarray(corners, dtype=float)
    normal = np.cross(c[1] - c[0], c[3] - c[0])
    normal /= np.linalg.norm(normal)
    if frame is not None:
        kit.use("plain", frame)
        for i in range(4):
            a, b = c[i], c[(i + 1) % 4]
            kit.beam(a + normal * out * 0.5, b + normal * out * 0.5, bar, out * 2 + 0.02, 0.005,
                     up=normal)
    kit.use("plain", (0.2, 0.25, 0.28), by)
    q = c + normal * out * 0.6
    # How soon a window is lit is in its paint; see the shader.
    kit.paint = (float(kit.rng.uniform(0.15, 0.9)),) * 3
    w, h = np.linalg.norm(c[1] - c[0]), np.linalg.norm(c[3] - c[0])
    at = [(0, 0), (w, 0), (w, h), (0, h)]
    kit.add(q, [[0, 1, 2, 3]], at, at, [0], [(w, h)])


def house(kit, x0, x1, half, y0, y1, slope=0.12, tuck=0.06, paint=CABIN, layer="steel",
          windows=(3, 3, 2), sill=0.52, head=0.86, by="own", edge=0.03, frame=None):
    """A wheelhouse with a raked front; `windows` in front, along each side and
    behind."""
    a = [(x0, y0, half), (x1, y0, half), (x1, y0, -half), (x0, y0, -half)]
    b = [(x0 + slope * 0.3, y1, half - tuck), (x1 - slope, y1, half - tuck),
         (x1 - slope, y1, -half + tuck), (x0 + slope * 0.3, y1, -half + tuck)]
    kit.use(layer, paint, by)
    kit.solid(a + b, [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6],
                      [3, 0, 4, 7]], edge)
    a, b = np.array(a), np.array(b)
    walls = [(1, 2, windows[0]), (0, 1, windows[1]), (2, 3, windows[1]), (3, 0, windows[2])]
    density = kit.density
    kit.density = 0.0
    for i, j, count in walls:
        for k in range(count):
            u0 = 0.09 + (k + 0.06) * 0.82 / count
            u1 = 0.09 + (k + 0.94) * 0.82 / count
            low = lambda u: a[i] * (1 - u) + a[j] * u
            high = lambda u: b[i] * (1 - u) + b[j] * u
            at = lambda u, v: low(u) * (1 - v) + high(u) * v
            pane(kit, [at(u0, sill), at(u1, sill), at(u1, head), at(u0, head)], frame=frame)
    kit.density = density


def roof(kit, x0, x1, half, y, paint, by="own", thick=0.07, layer="steel"):
    kit.use(layer, paint, by)
    outline = [(-half, y), (-half * 0.5, y + 0.035), (0.0, y + 0.05), (half * 0.5, y + 0.035),
               (half, y), (half, y + thick), (half * 0.5, y + thick + 0.035),
               (0.0, y + thick + 0.05), (-half * 0.5, y + thick + 0.035), (-half, y + thick)]
    with kit.at((x0 + x1) * 0.5, 0.0, 0.0, turn=90):
        k = (x1 - x0) * 0.5
        kit.prism(outline, -k, k, 0.02, 2)


def cloth(kit, rows, thick=0.012):
    """A piece of cloth, seen from both sides."""
    front = np.asarray(rows, dtype=float)
    way = np.cross(front[0, -1] - front[0, 0], front[-1, 0] - front[0, 0])
    way *= thick * 0.5 / np.linalg.norm(way)
    kit.surface(front + way)
    kit.surface(front - way, flip=True)


def fence(kit, points, height=0.9, rows=2, radius=0.016, paint=(0.93, 0.93, 0.9), gap=1.2):
    """A railing along points on a deck."""
    kit.use("steel", paint)
    points = np.asarray(points, dtype=float)
    for a, b in zip(points[:-1], points[1:]):
        count = max(1, round(np.linalg.norm(b - a) / gap))
        for i in range(count + 1):
            q = a + (b - a) * i / count
            kit.tube([q, q + (0, height, 0)], radius, 5)
    for r in range(rows):
        kit.tube(points + (0, height * (1.0 - r / rows), 0), radius * (1.0 if r else 1.2), 5)


def bitts(kit, gap=0.42, height=0.42):
    """A pair of posts to make a rope fast to, with a few turns around them."""
    kit.use("iron")
    kit.block((0, 0.02, 0), (gap + 0.4, 0.04, 0.3), 0.01)
    for s in (-1, 1):
        with kit.at(s * gap / 2, 0.0, 0.0):
            kit.turned([(0.085, 0.03), (0.08, height * 0.85), (0.115, height * 0.9),
                        (0.115, height), (0.0, height + 0.02)], 10)
    path = []
    for k in range(3):
        for a in np.linspace(0, 2 * math.pi, 17)[:-1]:
            path.append((math.sin(a) * (gap / 2 + 0.105) * abs(math.sin(a)) ** 0.2,
                         0.12 + k * 0.045 + a * 0.006, math.sin(2 * a) * 0.115))
    kit.rope(np.array(path), 0.02)


def fender_row(kit, hull, count=5, t0=0.16, t1=0.72, side=1.0):
    for i in range(count):
        t = t0 + (t1 - t0) * i / (count - 1)
        x, y, z = hull.point(t, 0.62, side, -0.1)
        with kit.at(x, max(0.38, y * 0.75), z):
            cargo.tyre(kit, 0.24, 0.085)
        kit.rope([(x, max(0.38, y * 0.75) + 0.2, z), (x, y + 0.45, z - side * 0.06)], 0.012, 4)


def barge(kit, length=25.0):
    """A river barge: a black hull with a coloured strake, a long hold under
    boards and tarpaulin, the wheelhouse aft and a home on top of it all."""
    hull = Hull(length, 5.0, stern=0.62, stern_part=0.09, bow_part=0.2, bow_power=2.2, low=1.35,
                fore=2.0, aft=1.6, lowest=0.45, rake=1.0, tuck=0.1, count=26)
    kit.density = 9.0
    kit.use("steel", TAR)
    skin(kit, hull, (-0.012, 0.2, 0.52))
    kit.use("steel", (1.0, 1.0, 1.0), "accent")
    skin(kit, hull, (0.52, 0.76, 1.0))
    kit.density = 0.0
    kit.use("steel", (0.9, 0.89, 0.84))
    rail(kit, hull, 0.98, 0.035, out=0.015)
    kit.use("steel", (0.2, 0.2, 0.21))
    rail(kit, hull, 0.53, 0.06, out=0.01)
    kit.use("steel", (0.55, 0.55, 0.55), "accent")
    bulwark(kit, hull, 0.1, 0.32)
    kit.use("steel", (0.88, 0.87, 0.82))
    cap_rail(kit, hull, 0.1, 0.035, 0.02)
    kit.density = 9.0
    kit.use("steel", (0.44, 0.46, 0.45))
    deck(kit, hull, 0.1, 0.3, 0.03, count=26)

    base = 1.06
    hold0, hold1, wide, top = -4.6, 9.0, 1.78, base + 0.62
    kit.use("steel", (0.8, 0.8, 0.8), "accent")
    for s in (-1, 1):
        kit.box((hold0, base - 0.05, s * wide - 0.05), (hold1, top, s * wide + 0.05), 0.02, 0)
    for x in (hold0, hold1):
        kit.box((x - 0.05, base - 0.05, -wide), (x + 0.05, top, wide), 0.02, 2)
    kit.density = 0.0
    for i in range(15):
        x = hold0 + 0.45 + i * (hold1 - hold0 - 0.9) / 14
        for s in (-1, 1):
            kit.solid([(x - 0.03, base, s * (wide + 0.05)), (x + 0.03, base, s * (wide + 0.05)),
                       (x + 0.03, base, s * (wide + 0.24)), (x - 0.03, base, s * (wide + 0.24)),
                       (x - 0.03, top - 0.08, s * (wide + 0.05)), (x + 0.03, top - 0.08, s * (wide + 0.05)),
                       (x + 0.03, top - 0.08, s * (wide + 0.09)), (x - 0.03, top - 0.08, s * (wide + 0.09))],
                      [f if s > 0 else f[::-1] for f in
                       ([0, 1, 2, 3][::1], [7, 6, 5, 4], [1, 0, 4, 5], [2, 1, 5, 6], [3, 2, 6, 7],
                        [0, 3, 7, 4])], 0.006)
    # Boards over the aft half of the hold ...
    split = 2.2
    kit.density = 10.0
    count = round((split - hold0) / 0.62)
    step = (split - hold0) / count
    for i in range(count):
        tone = kit.between(0.72, 0.98)
        kit.use("deck", (tone, tone * 0.97, tone * 0.93))
        x = hold0 + i * step
        with kit.at(x + step / 2, top + kit.between(-0.004, 0.012), 0.0, turn=kit.between(-0.5, 0.5)):
            kit.box((-step / 2 + 0.012, 0.0, -wide - 0.12), (step / 2 - 0.012, 0.075, wide + 0.12),
                    0.014, 2)
        kit.density = 0.0
        kit.use("iron")
        for s in (-1, 1):
            with kit.at(x + step / 2, top + 0.08, s * (wide - 0.35)):
                kit.tube([(-0.09, 0.0, 0), (-0.09, 0.05, 0), (0.09, 0.05, 0), (0.09, 0.0, 0)],
                         0.011, 5)
        kit.density = 10.0
    # ... and a tarpaulin over the rest, on hoops, with cords along its hem.
    xs = np.linspace(split - 0.1, hold1 + 0.16, 27)
    around = np.linspace(-1.0, 1.0, 17)
    rows = []
    for s in around[::-1]:
        row = []
        for x in xs:
            a = abs(s)
            if a > 0.8:
                z = math.copysign(wide + 0.12 + 0.03 * math.sin(x * 9.0), s)
                y = top + 0.12 - (a - 0.8) / 0.2 * 0.42 + 0.02 * math.sin(x * 5.0 + s)
            else:
                z = s / 0.8 * (wide + 0.1)
                rib = abs(math.sin((x - split) * math.pi / 1.12))
                y = top + 0.12 + (0.34 - 0.07 * rib ** 0.7) * math.cos(a / 0.8 * math.pi / 2)
            if x > hold1:
                y = min(y, top + 0.1 + (hold1 + 0.16 - x) * 1.5)
            row.append((x, y, z))
        rows.append(row)
    kit.use("canvas", (0.34, 0.42, 0.37))
    kit.surface(rows)
    kit.density = 0.0
    for s in (-1, 1):
        cord = []
        for i, x in enumerate(np.linspace(split + 0.1, hold1 - 0.1, 25)):
            cord.append((x, top - (0.14 if i % 2 else 0.36), s * (wide + 0.17)))
        kit.rope(cord, 0.009, 4)

    # The home of the skipper and the wheelhouse on it.
    kit.density = 9.0
    aft = -length / 2 + 1.5
    house(kit, aft, aft + 5.6, 1.85, base - 0.05, base + 1.15, 0.1, 0.05, (0.9, 0.88, 0.82),
          windows=(0, 4, 0), sill=0.32, head=0.78, frame=(0.5, 0.33, 0.22))
    kit.density = 9.0
    roof(kit, aft - 0.12, aft + 5.72, 1.98, base + 1.12, (0.62, 0.63, 0.6))
    level = base + 1.22
    house(kit, aft + 2.2, aft + 4.9, 1.35, level - 0.08, level + 1.95, 0.22, 0.08,
          (0.9, 0.88, 0.82), windows=(3, 3, 2), sill=0.44, head=0.86, frame=(0.46, 0.3, 0.2))
    kit.density = 9.0
    roof(kit, aft + 1.95, aft + 5.15, 1.55, level + 1.93, (1.0, 1.0, 1.0), "accent")
    kit.density = 0.0
    kit.use("timber", (0.72, 0.47, 0.31))
    kit.box((aft + 2.15, level - 0.05, -0.36), (aft + 2.24, level + 1.75, 0.36), 0.012, 1)
    pane(kit, [(aft + 2.13, level + 1.0, -0.24), (aft + 2.13, level + 1.0, 0.24),
               (aft + 2.13, level + 1.6, 0.24), (aft + 2.13, level + 1.6, -0.24)], by="glass")
    # On the roof: a radar, a horn, a lamp and the mast with its lines.
    up = level + 2.05
    kit.use("steel", CABIN)
    kit.tube([(aft + 3.4, up, 0), (aft + 3.4, up + 1.7, 0)], [0.045, 0.03], 7)
    kit.tube([(aft + 3.4, up + 1.35, -0.6), (aft + 3.4, up + 1.35, 0.6)], 0.018, 5)
    kit.box((aft + 3.32, up + 0.72, -0.45), (aft + 3.48, up + 0.82, 0.45), 0.02, 2)
    kit.use("plain", (1, 1, 1), by="lamp")
    with kit.at(aft + 3.4, up + 1.7, 0):
        kit.turned([(0.0, 0.0), (0.05, 0.02), (0.05, 0.12), (0.0, 0.15)], 8)
    kit.use("iron")
    kit.tube([(aft + 4.6, up + 0.02, 0.6), (aft + 4.6, up + 0.12, 0.6), (aft + 4.95, up + 0.13, 0.6)],
             [0.02, 0.03, 0.06], 7)
    # A chimney from the stove below.
    kit.use("iron")
    kit.tube([(aft + 0.9, level - 0.05, -1.1), (aft + 0.9, level + 0.85, -1.1)], 0.075, 9)
    with kit.at(aft + 0.9, level + 0.85, -1.1):
        kit.turned([(0.12, 0.05), (0.13, 0.06), (0.03, 0.14), (0.0, 0.14)], 9)
    # Somebody lives here: washing on a line, pots of flowers, a bicycle.
    line = quay.hang((aft + 2.1, level + 1.62, 1.1), (aft + 0.1, level + 1.35, 1.1), 0.06, 9)
    kit.use("steel", CABIN)
    kit.tube([(aft + 0.1, level - 0.05, 1.1), (aft + 0.1, level + 1.4, 1.1)], 0.018, 5)
    kit.rope(line, 0.006, 3)
    for i, (paint, w, h) in enumerate((((0.86, 0.84, 0.78), 0.44, 0.62), ((0.4, 0.52, 0.62), 0.3, 0.5),
                                       ((0.78, 0.42, 0.34), 0.34, 0.42), ((0.9, 0.88, 0.84), 0.4, 0.66))):
        x = aft + 1.85 - i * 0.48
        kit.use("canvas", paint)
        rows = [[(x - w * u, level + 1.53 - 0.055 * i - h * v,
                  1.1 + 0.05 * v * math.sin(u * 5 + i) + 0.04 * v) for u in np.linspace(1, 0, 6)]
                for v in np.linspace(1, 0, 4)]
        cloth(kit, rows)
    for x in (aft + 5.0, aft + 5.35):
        with kit.at(x + 0.1, level + 0.03, 1.4 if x < aft + 5.2 else -1.3):
            flowers(kit)
    # Fore: a winch, bitts, a hatch, and a mast lying on its rest.
    bow = length / 2
    with kit.at(bow - 1.9, base + 0.22, 0.0):
        winch(kit)
    for x, z in ((bow - 2.7, 1.45), (bow - 2.7, -1.45), (-bow + 0.95, 1.35), (-bow + 0.95, -1.35)):
        with kit.at(x, base + (0.12 if x > 0 else 0.15), z):
            bitts(kit)
    kit.use("steel", (0.86, 0.85, 0.8))
    with kit.at(hold1 + 1.0, base, 0.0):
        kit.tube([(0, 0, 0), (0, 2.7, 0)], [0.06, 0.04], 8)
        kit.tube([(-0.0, 1.9, -0.45), (0, 1.9, 0.45)], 0.02, 5)
        for s in (-1, 1):
            kit.use("iron")
            kit.tube([(0, 2.6, 0), (-0.3, 0.05, s * 1.7)], 0.008, 4)
    kit.use("plain", (1, 1, 1), by="lamp")
    with kit.at(hold1 + 1.0, base + 2.7, 0):
        kit.turned([(0.0, 0.0), (0.06, 0.02), (0.06, 0.13), (0.0, 0.17)], 8)
    with kit.at(hold1 + 0.75, base + 0.04, 1.2):
        cargo.coil(kit, 0.34, 2, 0.022, False)
    near = [hull.point(t, 1.0, 1.0, 0.05, 0.03) for t in np.linspace(0.02, 0.27, 6)]
    away = [hull.point(t, 1.0, -1.0, 0.05, 0.03) for t in np.linspace(0.02, 0.27, 6)]
    fence(kit, near, 0.72)
    fence(kit, away, 0.72)
    fender_row(kit, hull, 6, 0.14, 0.8, 1.0)
    fender_row(kit, hull, 4, 0.2, 0.75, -1.0)


def flowers(kit):
    kit.use("plain", (0.68, 0.4, 0.29))
    kit.box((-0.3, 0.0, -0.09), (0.3, 0.17, 0.09), 0.015, 0)
    for i in range(26):
        x, z = kit.between(-0.28, 0.28), kit.between(-0.1, 0.1)
        y = kit.between(0.18, 0.34)
        r = kit.between(0.035, 0.06)
        if i % 3 == 0:
            kit.use("plain", (0.85, 0.3, 0.32) if i % 2 else (0.92, 0.75, 0.78))
            r *= 0.75
            y += 0.04
        else:
            kit.use("moss", (0.95, 1.0, 0.9))
        with kit.at(x, y, z, turn=kit.between(0, 90)):
            kit.turned([(0.0, -r * 0.8), (r, -r * 0.1), (r * 0.7, r * 0.6), (0.0, r * 0.8)], 5)


def winch(kit):
    kit.use("steel", (0.36, 0.42, 0.42))
    for s in (-1, 1):
        kit.solid([(-0.35, 0, s * 0.45 - 0.03), (0.35, 0, s * 0.45 - 0.03), (0.1, 0.6, s * 0.45 - 0.03),
                   (-0.1, 0.6, s * 0.45 - 0.03), (-0.35, 0, s * 0.45 + 0.03), (0.35, 0, s * 0.45 + 0.03),
                   (0.1, 0.6, s * 0.45 + 0.03), (-0.1, 0.6, s * 0.45 + 0.03)],
                  [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]],
                  0.012)
    with kit.at(0, 0.42, 0, tilt=90):
        kit.use("iron")
        kit.turned([(0.0, -0.72), (0.12, -0.72), (0.09, -0.6), (0.05, -0.56), (0.05, 0.56),
                    (0.09, 0.6), (0.12, 0.72), (0.0, 0.72)], 10)
        for y in (-0.36, 0.33):
            kit.turned([(0.05, y), (0.26, y), (0.26, y + 0.03), (0.05, y + 0.03)], 14)
        kit.metres = 0.2
        kit.use("rope")
        kit.metres = 0.12
        kit.turned([(0.15, -0.33), (0.165, -0.2), (0.16, 0.0), (0.168, 0.2), (0.15, 0.33)], 14)


def fishing_boat(kit):
    """A small wooden cutter for inshore fishing."""
    hull = Hull(10.6, 3.5, stern=0.72, stern_part=0.14, bow_part=0.46, bow_power=2.0, low=0.92,
                fore=2.05, aft=1.2, lowest=0.36, rake=0.95, tuck=0.22, count=24)
    kit.density = 12.0
    kit.use("carvel", (0.55, 0.23, 0.18))
    skin(kit, hull, (-0.012, 0.1, 0.2))
    kit.use("carvel", (1, 1, 1), "first")
    skin(kit, hull, (0.2, 0.4, 0.6, 0.8, 1.0))
    kit.density = 0.0
    kit.use("carvel", (0.92, 0.9, 0.84))
    rail(kit, hull, 0.2, 0.018, out=0.005)
    rail(kit, hull, 0.74, 0.05, out=0.0)
    kit.use("carvel", (0.78, 0.8, 0.74))
    bulwark(kit, hull, 0.07, 0.42)
    kit.use("timber", WOOD)
    cap_rail(kit, hull, 0.07, 0.05, 0.03)
    kit.density = 12.0
    kit.use("deck", (1.0, 0.97, 0.92))
    deck(kit, hull, 0.07, 0.4, 0.05, count=22)
    base = 0.56
    kit.density = 12.0
    house(kit, -2.9, -0.7, 0.98, base - 0.05, base + 2.0, 0.24, 0.07, CABIN, "carvel",
          windows=(3, 2, 1), sill=0.5, head=0.85, frame=(0.44, 0.29, 0.2))
    kit.density = 12.0
    roof(kit, -3.15, -0.62, 1.12, base + 1.98, (1, 1, 1), "first", 0.06, "carvel")
    kit.density = 0.0
    top = base + 2.1
    kit.use("timber", WOOD)
    kit.box((-2.96, base, -0.3), (-2.86, base + 1.72, 0.3), 0.012, 1)
    # The mast with its boom, stays and lamps.
    kit.use("timber", (0.95, 0.8, 0.6))
    kit.tube([(0.0, base, 0), (0.0, 6.6, 0)], [0.085, 0.05], 9)
    kit.tube([(0.05, base + 1.3, 0), (3.3, 3.5, 0.0)], [0.055, 0.04], 8)
    kit.use("iron")
    for end in ((4.9, 1.95, 0), (-5.0, 1.25, 0.5), (-5.0, 1.25, -0.5), (-0.5, 1.0, 1.65),
                (-0.5, 1.0, -1.65), (0.4, 1.0, 1.62), (0.4, 1.0, -1.62)):
        kit.tube([(0, 6.35, 0), end], 0.009, 4)
    kit.tube([(0, 6.1, 0), (3.25, 3.52, 0)], 0.008, 4)
    kit.tube([(3.2, 3.45, 0), (3.2, 2.2, 0)], 0.008, 4)
    with kit.at(3.2, 2.1, 0):
        kit.use("timber", WOOD)
        kit.turned([(0.0, -0.1), (0.05, -0.08), (0.06, 0.0), (0.05, 0.08), (0.0, 0.1)], 7)
    kit.use("plain", (1, 1, 1), by="lamp")
    with kit.at(0.12, 5.2, 0):
        kit.turned([(0.0, -0.07), (0.05, -0.05), (0.05, 0.05), (0.0, 0.07)], 8)
    # Nets hang from the boom, more lie aft with their floats.
    kit.use("netting", (0.3, 0.44, 0.36))
    rows = []
    for v in np.linspace(1.0, 0.0, 7):
        r = 0.08 + 0.32 * math.sin(math.pi * min(1.0, 0.15 + v * 0.8)) ** 0.8
        rows.append([(2.5 + math.sin(a) * r * 0.8, 3.0 - v * 2.05, math.cos(a) * r)
                     for a in np.linspace(0, 2 * math.pi, 12)[:-1]])
    kit.surface(rows, closed_u=True)
    with kit.at(-4.0, base + 0.04, 0.0):
        cargo.net_heap(kit, (1.3, 0.6, 1.9), (0.66, 0.35, 0.2), 11)
    with kit.at(1.35, base + 0.06, -0.85, turn=8):
        cargo.fish_box(kit, cargo.FISH_BOX[0], True)
    with kit.at(1.4, base + 0.25, -0.85, turn=3):
        cargo.fish_box(kit, cargo.FISH_BOX[0], True)
    with kit.at(1.25, base + 0.06, 0.8, turn=-5):
        cargo.fish_box(kit, cargo.FISH_BOX[1], True)
    with kit.at(3.0, base + 0.42, 0.0, turn=90, scale=0.8):
        winch(kit)
    # Marker buoys with flags stand in the stern.
    for i, z in enumerate((-1.1, -0.95, -1.22)):
        kit.use("timber", (0.9, 0.8, 0.62))
        head = np.array((-3.35 - 0.12 * i, 3.1 + 0.15 * i, z - 0.05))
        kit.tube([(-3.3, base, z), head], 0.013, 5)
        kit.use("canvas", (0.12, 0.12, 0.13) if i != 1 else (0.72, 0.2, 0.15))
        w = [[head + (-0.42 * u, -0.34 * v, 0.05 * math.sin(u * 6 + i) * u)
              for u in np.linspace(1, 0, 5)] for v in (1, 0)]
        cloth(kit, w)
        with kit.at(-3.32, base + 0.75 + 0.2 * i, z):
            kit.use("plain", (0.88, 0.42, 0.16))
            kit.turned([(0.0, -0.13), (0.09, -0.1), (0.12, 0.0), (0.09, 0.1), (0.0, 0.13)], 9)
    kit.use("iron")
    kit.tube([(-2.2, top, -0.6), (-2.2, top + 0.75, -0.6)], 0.045, 8)
    with kit.at(-1.6, top + 0.02, 0.5):
        kit.use("plain", (0.86, 0.33, 0.14))
        kit.tube([(math.sin(a) * 0.25, 0.05, math.cos(a) * 0.25)
                  for a in np.linspace(0, 2 * math.pi, 17)[:-1]], 0.055, 7, closed=True)
    for t in (0.3, 0.5):
        for s in (1.0, -1.0):
            x, y, z = hull.point(t, 0.7, s, -0.1)
            with kit.at(x, 0.5, z):
                cargo.tyre(kit, 0.2, 0.075)
            kit.rope([(x, 0.68, z), (x, y + 0.36, z - s * 0.08)], 0.01, 4)


def launch(kit):
    """An open launch with a varnished cabin forward."""
    hull = Hull(6.8, 2.2, stern=0.8, stern_part=0.1, bow_part=0.5, bow_power=2.0, low=0.66,
                fore=1.1, aft=0.76, lowest=0.3, rake=0.6, tuck=0.18, count=22)
    kit.density = 12.0
    kit.use("carvel", (0.3, 0.32, 0.34))
    skin(kit, hull, (-0.012, 0.22))
    kit.use("carvel", (1, 1, 1), "second")
    skin(kit, hull, (0.22, 0.5, 0.8, 1.0))
    kit.density = 0.0
    kit.use("timber", (0.8, 0.52, 0.34))
    rail(kit, hull, 0.86, 0.032, out=0.0)
    kit.use("timber", (0.7, 0.55, 0.42))
    bulwark(kit, hull, 0.06, 0.42)
    kit.use("timber", (0.78, 0.5, 0.33))
    cap_rail(kit, hull, 0.06, 0.035, 0.03)
    kit.density = 12.0
    kit.use("deck", (0.95, 0.88, 0.8))
    deck(kit, hull, 0.06, 0.4, 0.0, 0.0, 0.62)
    kit.use("deck", (1.0, 0.92, 0.84))
    deck(kit, hull, 0.05, 0.03, 0.03, 0.6, 1.0, 9)
    kit.density = 12.0
    house(kit, -0.5, 1.5, 0.78, 0.35, 1.55, 0.3, 0.1, (0.72, 0.42, 0.26), "timber",
          windows=(2, 2, 0), sill=0.52, head=0.88, frame=(0.86, 0.84, 0.78))
    kit.density = 12.0
    roof(kit, -0.75, 1.4, 0.86, 1.53, (0.92, 0.9, 0.84), thick=0.045, layer="plain")
    kit.density = 0.0
    kit.use("timber", (0.8, 0.58, 0.4))
    for s in (-1, 1):
        kit.box((-2.7, 0.62, s * 0.72 - 0.17), (-0.8, 0.66, s * 0.72 + 0.17), 0.01, 0)
        kit.box((-2.7, 0.3, s * 0.57 - 0.012), (-0.8, 0.63, s * 0.57 + 0.012), 0.004, 0)
    kit.box((-2.95, 0.62, -0.85), (-2.65, 0.66, 0.85), 0.01, 2)
    kit.box((-1.95, 0.3, -0.33), (-1.15, 0.78, 0.33), 0.03, 0)
    kit.use("steel", (0.85, 0.83, 0.76))
    kit.tube([(0.3, 1.6, 0), (0.3, 2.6, 0)], [0.028, 0.018], 6)
    kit.use("canvas", (0.74, 0.2, 0.15))
    w = [[(0.3 - 0.36 * u, 2.56 - 0.24 * v, 0.03 * math.sin(6 * u)) for u in np.linspace(1, 0, 5)]
         for v in (1, 0)]
    cloth(kit, w)
    kit.use("iron")
    with kit.at(2.75, 1.0, 0):
        kit.tube([(-0.11, 0.0, 0), (-0.09, 0.07, 0), (0.09, 0.07, 0), (0.11, 0.0, 0)], 0.018, 6)
    with kit.at(2.35, 1.0, 0.1):
        cargo.coil(kit, 0.18, 1, 0.014, False)
    for t, s in ((0.25, 1.0), (0.55, 1.0), (0.25, -1.0), (0.55, -1.0)):
        x, y, z = hull.point(t, 0.7, s, -0.1)
        with kit.at(x, 0.42, z):
            kit.use("plain", (0.9, 0.89, 0.85))
            kit.turned([(0.0, -0.24), (0.06, -0.22), (0.085, -0.15), (0.085, 0.15), (0.06, 0.22),
                        (0.0, 0.25)], 9)
        kit.rope([(x, 0.65, z), (x, y + 0.24, z - s * 0.09)], 0.008, 4)


def rowing_boat(kit, by="third", oars=True):
    """An open rowing boat: planks outside, ribs and thwarts inside."""
    hull = Hull(3.9, 1.46, stern=0.7, stern_part=0.12, bow_part=0.52, bow_power=1.9, low=0.44,
                fore=0.72, aft=0.52, lowest=0.36, rake=0.35, tuck=0.3, count=20)
    kit.density = 14.0
    kit.use("carvel", (1, 1, 1), by)
    skin(kit, hull, (-0.03, 0.3, 0.6, 1.0))
    kit.use("timber", (0.8, 0.62, 0.45))
    inside = [hull.ring(h, 0.035) for h in (0.2, 0.6, 1.0)]
    kit.surface(inside, closed_u=True, flip=True)
    rows = []
    for share in (1.0, 0.0, -1.0):
        rows.append([(x, 0.12, z * share) for x, y, z in
                     [hull.point(t, 0.2, 1.0, 0.03) for t in np.linspace(0, 1, 14)]])
    kit.use("deck", (0.95, 0.84, 0.72))
    kit.surface(rows)
    kit.density = 0.0
    kit.use("timber", (0.75, 0.52, 0.36))
    cap_rail(kit, hull, 0.035, 0.03, 0.02)
    for t in np.linspace(0.1, 0.86, 10):
        for s in (1.0, -1.0):
            kit.use("timber", (0.72, 0.54, 0.38))
            kit.tube([hull.point(t, h, s, 0.045) for h in (0.25, 0.6, 0.97)], 0.014, 4)
    for t, wide in ((0.1, 0.4), (0.38, 0.24), (0.66, 0.24)):
        x, y, z = hull.point(t, 0.72, 1.0, 0.03)
        kit.use("timber", (0.86, 0.68, 0.5))
        kit.box((x - wide / 2, y - 0.015, -z), (x + wide / 2, y + 0.018, z), 0.008, 2)
    if oars:
        for s in (-1, 1):
            kit.use("timber", (0.95, 0.8, 0.6))
            kit.tube([(-1.75, 0.5, s * 0.16), (0.95, 0.56, s * 0.24)], 0.022, 6)
            kit.box((0.9, 0.55, s * 0.24 - 0.065), (1.5, 0.57, s * 0.26 + 0.065), 0.006, 0)
    with kit.at(1.25, 0.16, 0.0, scale=0.8):
        cargo.coil(kit, 0.17, 2, 0.014, False)


def sailing_boat(kit, length=7.5, by="second", cover=(0.25, 0.35, 0.5)):
    """A small yacht at its mooring, the sail stowed under a cover."""
    hull = Hull(length, length * 0.3, stern=0.55, stern_part=0.16, bow_part=0.6, bow_power=1.8,
                low=length * 0.095, fore=length * 0.14, aft=length * 0.11, lowest=0.3,
                rake=length * 0.12, tuck=0.25, count=18)
    kit.use("plain", (0.5, 0.2, 0.17))
    skin(kit, hull, (-0.02, 0.12))
    kit.use("plain", (1, 1, 1), by)
    skin(kit, hull, (0.12, 0.5, 1.0))
    kit.use("deck", (1, 0.95, 0.88))
    deck(kit, hull, 0.02, 0.02, 0.05)
    kit.use("timber", (0.7, 0.45, 0.3))
    cap_rail(kit, hull, 0.03, 0.05, 0.0)
    y = length * 0.1
    house(kit, -length * 0.08, length * 0.2, length * 0.075, y, y + 0.42, 0.3, 0.06,
          (0.9, 0.88, 0.83), "plain", (0, 2, 0), 0.35, 0.75)
    kit.use("timber", (0.95, 0.82, 0.62))
    x = length * 0.1
    kit.tube([(x, y, 0), (x, length * 1.28, 0)], [0.06, 0.035], 6)
    kit.tube([(x, y + 0.85, 0), (-length * 0.4, y + 0.8, 0)], 0.035, 5)
    kit.use("canvas", cover)
    kit.tube([(x + 0.08, y + 1.05, 0), (0, y + 1.0, 0), (-length * 0.2, y + 0.93, 0),
              (-length * 0.39, y + 0.86, 0)], [0.13, 0.13, 0.1, 0.06], 7)
    kit.use("iron")
    top = (x, length * 1.26, 0)
    for end in (hull.point(1.0, 1.0, 1), hull.point(0.0, 1.0, 1, 1.0), hull.point(0.55, 1.0, 1),
                hull.point(0.55, 1.0, -1)):
        kit.tube([top, end], 0.012, 3)


def buoy(kit, paint):
    """A round mooring buoy with a ring."""
    kit.use("steel", paint)
    kit.turned([(0.52, -0.02), (0.56, 0.08), (0.55, 0.24), (0.42, 0.4), (0.2, 0.48), (0.0, 0.5)], 14)
    kit.use("iron")
    kit.tube([(math.sin(a) * 0.1, 0.56 + math.cos(a) * 0.1, 0) for a in np.linspace(0, 6.283, 11)[:-1]],
             0.018, 5, closed=True)
