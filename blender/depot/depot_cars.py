# SPDX-License-Identifier: GPL-2.0-or-later
"""The trams of the depot, as they were built in the years around 1950, of no
maker in particular: a car on two axles, a long one on bogies, a trailer, and
an old car that now works for the men of the tracks. One sees into them: seats,
poles and the driver's stand are there. A car points to positive x, its middle
on the origin, the head of the rails at y 0. Imported by depot_all.py."""
import math

import numpy as np

import buildings as b

CREAM = (0.93, 0.88, 0.76)
ROOF = (0.66, 0.66, 0.64)
DARK = (0.12, 0.12, 0.13)
WOOD = (0.7, 0.55, 0.4)

## The heights of a car: skirt, floor, the line where its two paints meet, the
## windows, the gutter, the top of the roof.
SKIRT, FLOOR, WAIST, SILL, HEAD, GUTTER, TOP = 0.5, 0.82, 1.4, 1.5, 2.36, 2.6, 3.02
## How far the side draws in at a height.
LEAN = [(0.0, 0.1), (0.5, 0.05), (0.75, 0.01), (1.1, 0.0), (1.5, 0.0), (2.36, 0.045), (2.6, 0.085)]

TWO_AXLES = dict(length=10.4, axles=(-1.5, 1.5), doors=((-4.05, -2.9), (2.9, 4.05)), panes=5)
BOGIES = dict(length=14.4, axles=(-4.75, -3.05, 3.05, 4.75), doors=((-6.05, -4.9), (-0.65, 0.65), (4.9, 6.05)),
              panes=(4, 4))

## How each figure is drawn in a box 0.6 wide and 1 high.
FIGURES = {
    "0": [[(0.0, 0.25), (0.15, 0.0), (0.45, 0.0), (0.6, 0.25), (0.6, 0.75), (0.45, 1.0), (0.15, 1.0), (0.0, 0.75),
           (0.0, 0.25)]],
    "1": [[(0.1, 0.78), (0.35, 1.0), (0.35, 0.0)]],
    "2": [[(0.02, 0.78), (0.15, 1.0), (0.45, 1.0), (0.58, 0.8), (0.55, 0.58), (0.0, 0.0), (0.6, 0.0)]],
    "3": [[(0.03, 0.85), (0.18, 1.0), (0.45, 1.0), (0.57, 0.8), (0.45, 0.55), (0.25, 0.53)],
          [(0.45, 0.55), (0.6, 0.3), (0.45, 0.0), (0.15, 0.0), (0.0, 0.17)]],
    "4": [[(0.45, 0.0), (0.45, 1.0), (0.0, 0.3), (0.62, 0.3)]],
    "5": [[(0.55, 1.0), (0.1, 1.0), (0.05, 0.55), (0.4, 0.6), (0.6, 0.35), (0.45, 0.0), (0.12, 0.0), (0.0, 0.15)]],
    "6": [[(0.5, 1.0), (0.15, 0.7), (0.0, 0.3), (0.15, 0.0), (0.45, 0.0), (0.6, 0.28), (0.45, 0.55), (0.1, 0.5)]],
    "7": [[(0.0, 1.0), (0.6, 1.0), (0.2, 0.0)]],
    "8": [[(0.3, 0.54), (0.06, 0.74), (0.15, 1.0), (0.45, 1.0), (0.54, 0.74), (0.3, 0.54), (0.0, 0.27), (0.15, 0.0),
           (0.45, 0.0), (0.6, 0.27), (0.3, 0.54)]],
    "9": [[(0.1, 0.0), (0.45, 0.3), (0.6, 0.7), (0.45, 1.0), (0.15, 1.0), (0.0, 0.72), (0.15, 0.45), (0.5, 0.5)]]}


def figures(kit, number, x, y, high, z=0.0, paint=(0.1, 0.1, 0.11), by="own", bold=0.15):
    """A number painted on something that looks along z, its middle at x."""
    kit.use("plain", paint, by)
    text = str(number)
    at = x - (len(text) * 0.82 - 0.22) * high / 2
    half = bold * high / 2
    for sign in text:
        for line in FIGURES[sign]:
            p = np.array(line) * high + (at, y)
            for a, c in zip(p, p[1:]):
                along = (c - a) / np.linalg.norm(c - a)
                side = np.array((-along[1], along[0])) * half
                a, c = a - along * half * 0.8, c + along * half * 0.8
                ring = [(*(a - side), z), (*(c - side), z), (*(c + side), z), (*(a + side), z)]
                kit.add(ring, [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
        at += 0.82 * high


class Shell:
    """The line a car makes on the ground, with its windows and doors, and the
    skins that stand on it."""

    def __init__(self, length, half, doors, panes, nose=1.15, round_=2.7):
        self.half, self.end = half, length / 2
        self.straight = s = length / 2 - nose
        # What is between the doors: windows of one size with posts.
        cuts = [(a, c, "door") for a, c in doors]
        edges = [d for pair in doors for d in pair][1:-1]
        counts = panes if isinstance(panes, tuple) else (panes,)
        for (a, c), count in zip(zip(edges[::2], edges[1::2]), counts):
            step = (c - a - 0.1) / count
            cuts += [(a + 0.05 + i * step + 0.06, a + 0.05 + (i + 1) * step - 0.06, "window") for i in range(count)]
        cuts.sort()
        self.cuts = cuts
        points, kinds = [], []

        def run(x, z, kind):
            points.append((x, z))
            kinds.append(kind)

        def side(mine, z, back):
            at = s if back else -s
            for a, c, kind in (mine[::-1] if back else mine):
                u, v = (c, a) if back else (a, c)
                if abs(u - at) > 1e-6:
                    run(at, z, "wall")
                run(u, z, kind)
                at = v
            run(at, z, "wall")

        def front(sign):
            marks = [(0, "wall"), (10, "wall"), (20, "window"), (34, "window"), (50, "wall"), (57, "pane"),
                     (73, "pane"),
                     (90, "pane"), (107, "pane"), (123, "wall"), (130, "window"), (146, "window"), (160, "wall"),
                     (170, "wall")]
            e = 2.0 / round_
            for turn, kind in marks:
                a = math.radians(turn)
                x = s + nose * abs(math.sin(a)) ** e
                z = half * math.copysign(abs(math.cos(a)) ** e, math.cos(a))
                run(sign * x, sign * z, kind)

        side(cuts, half, False)
        front(1)
        side(cuts, -half, True)
        front(-1)
        self.points, self.kinds = np.array(points), kinds
        ahead = np.roll(self.points, -1, 0) - np.roll(self.points, 1, 0)
        ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
        self.out = np.stack([-ahead[:, 1], ahead[:, 0]], -1)

    def at(self, j, y, inside=0.0):
        """The corner j of the line at a height."""
        j %= len(self.points)
        d = float(np.interp(y, [k for k, _ in LEAN], [v for _, v in LEAN])) + inside
        x, z = self.points[j] - self.out[j] * d
        return (x, y, z)

    def skin(self, kit, levels, skip=(), inside=0.0, flip=False):
        """A skin over the heights `levels`, left open at some kinds."""
        count = len(self.points)
        shut = [k not in skip for k in self.kinds]
        if all(shut):
            kit.surface([[self.at(j, y, inside) for j in range(count)] for y in levels], closed_u=True, flip=flip)
            return
        start = next(j for j in range(count) if shut[j] and not shut[j - 1])
        j = start
        while j < start + count:
            if not shut[j % count]:
                j += 1
                continue
            first = j
            while shut[j % count]:
                j += 1
            kit.surface([[self.at(k, y, inside) for k in range(first, j + 1)] for y in levels], flip=flip)

    def openings(self, *kinds):
        """The first and the last corner of every opening of these kinds."""
        count = len(self.points)
        found = []
        for j in range(count):
            if self.kinds[j] in kinds and self.kinds[j - 1] != self.kinds[j]:
                k = j
                while self.kinds[k % count] == self.kinds[j]:
                    k += 1
                found.append((j, k))
        return found

    def ring(self, y, inside, down=False):
        points = [self.at(j, y, inside) for j in range(len(self.points))]
        return points[::-1] if down else points


def _reveal(kit, shell, j, k, low, high, deep=0.075):
    """The four sides of an opening between the outer and the inner skin."""
    o = lambda i, y: shell.at(i, y)
    n = lambda i, y: shell.at(i, y, deep)
    kit.surface([[o(i, low) for i in range(j, k + 1)], [n(i, low) for i in range(j, k + 1)]])
    kit.surface([[o(i, high) for i in range(j, k + 1)], [n(i, high) for i in range(j, k + 1)]], flip=True)
    kit.surface([[o(j, low), n(j, low)], [o(j, high), n(j, high)]])
    kit.surface([[n(k, low), o(k, low)], [n(k, high), o(k, high)]])


def _flat(kit, x0, y0, x1, y1, z):
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def _both(kit, x0, y0, x1, y1, z):
    """A thin flat piece that is seen from both sides."""
    _flat(kit, x0, y0, x1, y1, z)
    kit.add([(x1, y0, z - 0.02), (x0, y0, z - 0.02), (x0, y1, z - 0.02), (x1, y1, z - 0.02)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def _doors(kit, shell, lower, upper):
    """Folding doors of four narrow leaves, each open to the eye above."""
    for a, c, kind in shell.cuts:
        if kind != "door":
            continue
        for s in (-1, 1):
            x0, x1 = (a, c) if s > 0 else (-c, -a)
            with kit.at(0.0, 0.0, s * (shell.half - 0.075), turn=0 if s > 0 else 180):
                kit.use("plain", (0.07, 0.07, 0.075))
                _both(kit, x0, 0.44, x1, 1.0, -0.012)
                leaf = (x1 - x0) / 4
                for i in range(4):
                    u, v = x0 + i * leaf + 0.014, x0 + (i + 1) * leaf - 0.014
                    kit.use("plain", *lower)
                    _flat(kit, u, 0.48, v, 1.0, 0.0)
                    kit.use("plain", *upper)
                    for x in (u, v - 0.045):
                        _both(kit, x, 1.0, x + 0.045, HEAD - 0.02, 0.0)
                    _both(kit, u + 0.045, 1.0, v - 0.045, 1.07, 0.0)
                    _both(kit, u + 0.045, HEAD - 0.1, v - 0.045, HEAD - 0.02, 0.0)
                kit.use("steel", (0.3, 0.3, 0.31))
                kit.box((x0 - 0.02, 0.36, -0.12), (x1 + 0.02, 0.41, 0.06), 0.0, 0)


def _inside(kit, shell, lit):
    """Floor, ceiling and lining, seats in rows, poles and both stands."""
    count = len(shell.points)
    kit.use("timber", (0.5, 0.4, 0.31))
    ring = shell.ring(FLOOR, 0.075)
    kit.add(ring, [list(range(count))], [(q[0], q[2]) for q in ring])
    kit.use("plain", (0.95, 0.93, 0.87))
    ring = shell.ring(HEAD + 0.16, 0.075, True)
    kit.add(ring, [list(range(count))], [(q[0], q[2]) for q in ring])
    kit.use("timber", WOOD)
    shell.skin(kit, (FLOOR, SILL), ("door",), 0.075, True)
    kit.use("plain", CREAM)
    shell.skin(kit, (SILL, HEAD), ("door", "window", "pane"), 0.075, True)
    shell.skin(kit, (HEAD, HEAD + 0.16), (), 0.075, True)
    doors = [(a, c) for a, c, kind in shell.cuts if kind == "door"]
    for (_, a), (c, _) in zip(doors, doors[1:]):
        rows = int((c - a - 0.5) / 0.82)
        for i in range(rows):
            x = (a + c) / 2 + (i - (rows - 1) / 2) * 0.82
            # They look both ways, as in a car that never turns round.
            t = 1 if i >= rows / 2 else -1
            for z, wide in ((-0.56, 0.84), (0.56, 0.84)):
                kit.use("timber", (0.56, 0.42, 0.3)).shade(0.08)
                kit.box((x - 0.2, 1.2, z - wide / 2), (x + 0.2, 1.25, z + wide / 2), 0.0, 2)
                kit.beam((x + t * 0.19, 1.24, z), (x + t * 0.27, 1.78, z), wide, 0.035, 0.0, up=(1.0, 0.0, 0.0))
                kit.use("steel", (0.5, 0.5, 0.5))
                kit.box((x - 0.05, FLOOR, z - 0.04), (x + 0.05, 1.2, z + 0.04), 0.0, 1)
            if i % 2:
                kit.use("plain", (0.9, 0.84, 0.6))
                kit.tube([(x + 0.3, FLOOR, 0.16), (x + 0.3, HEAD + 0.16, 0.16)], 0.019, 5, caps=False)
    for a, c in doors:
        kit.use("plain", (0.9, 0.84, 0.6))
        kit.tube([((a + c) / 2, FLOOR, 0.0), ((a + c) / 2, HEAD + 0.16, 0.0)], 0.021, 5, caps=False)
    for s in (-1, 1):
        x = s * (shell.end - 0.62)
        kit.use("plain", (0.24, 0.32, 0.3))
        kit.box((x - 0.17, FLOOR, -0.22), (x + 0.17, 1.72, 0.22), 0.03, 1)
        kit.use("plain", (0.85, 0.68, 0.32))
        with kit.at(x, 1.72, 0.0):
            kit.turned([(0.16, 0.0), (0.16, 0.03), (0.03, 0.06), (0.0, 0.06)], 10)
        kit.beam((x, 1.8, 0.0), (x - s * 0.2, 1.84, 0.1), 0.03, 0.03, 0.0)
        kit.use("timber", (0.4, 0.3, 0.24))
        kit.box((x - s * 0.62 - 0.14, 1.34, -0.16), (x - s * 0.62 + 0.14, 1.4, 0.16), 0.0, 0)
        kit.box((x - s * 0.62 - 0.03, FLOOR, -0.03), (x - s * 0.62 + 0.03, 1.34, 0.03), 0.0, 1)
    for x in np.arange(-shell.end + 1.3, shell.end - 1.0, 1.6):
        kit.use("plain", (1.0, 0.95, 0.85) if lit else (0.85, 0.85, 0.82), "lamp" if lit else "own")
        with kit.at(x, HEAD + 0.15, 0.0, tilt=180):
            kit.turned([(0.11, 0.0), (0.1, 0.05), (0.0, 0.09)], 8)


def _roof(kit, shell, top, paint=ROOF):
    """The roof draws together towards a line along the middle."""
    count = len(shell.points)
    low = np.array([shell.at(j, GUTTER, -0.03) for j in range(count)])
    line = low.copy()
    line[:, 0] = np.clip(low[:, 0], -(shell.end - shell.half * 1.15), shell.end - shell.half * 1.15)
    line[:, 2] = 0.0
    rows = []
    for t in (0.0, 0.045, 0.14, 0.3, 0.52, 0.76, 1.0):
        row = low * (1 - t) + line * t
        row[:, 1] = GUTTER + (top - GUTTER) * math.sqrt(1.0 - (1.0 - t) ** 2)
        rows.append([tuple(q) for q in row])
    kit.use("plain", paint)
    kit.surface(rows, closed_u=True)
    # The gutter, seen as a dark line under the roof.
    kit.use("plain", tuple(c * 0.62 for c in paint))
    kit.surface([[shell.at(j, GUTTER - 0.05, -0.012) for j in range(count)],
                 [shell.at(j, GUTTER, -0.03) for j in range(count)]], closed_u=True)


def wheel(kit, radius=0.34, wide=0.075, sides=12):
    """A wheel in the plane of x and y, its flange towards negative z."""
    with kit.at(tilt=90):
        kit.use("iron", (0.8, 0.77, 0.74))
        kit.turned([(0.0, -wide), (radius + 0.03, -wide), (radius + 0.035, -wide + 0.025), (radius, -wide + 0.035),
                    (radius - 0.005, 0.02), (radius - 0.05, 0.025), (radius - 0.06, 0.0), (0.13, 0.01), (0.1, 0.05),
                    (0.0, 0.055)], sides)


def _truck(kit, axles, middle, gauge=0.55):
    """Axles in a frame with boxes, springs and brake shoes."""
    a, c = min(axles), max(axles)
    for x in axles:
        for s in (-1, 1):
            with kit.at(x, 0.345, s * (gauge + 0.07), turn=0 if s > 0 else 180):
                wheel(kit)
        kit.use("iron")
        kit.tube([(x, 0.345, -0.84), (x, 0.345, 0.84)], 0.05, 7)
    for s in (-1, 1):
        z = s * 0.83
        kit.use("steel", (0.2, 0.21, 0.22))
        kit.box((a - 0.5, 0.42, z - 0.035), (c + 0.5, 0.56, z + 0.035), 0.012, 0)
        for x in axles:
            kit.use("iron", (0.6, 0.58, 0.56))
            kit.box((x - 0.12, 0.22, z - 0.06), (x + 0.12, 0.47, z + 0.1), 0.02, 1)
            kit.use("steel", (0.32, 0.32, 0.32))
            for k in range(3):
                kit.box((x - 0.42 + k * 0.1, 0.54 + k * 0.03, z - 0.03),
                        (x + 0.42 - k * 0.1, 0.565 + k * 0.03, z + 0.06),
                        0.0, 0)
        # The rail that keeps people from under the wheels.
        kit.use("timber", (0.5, 0.42, 0.34))
        if c - a > 2.0:
            kit.box((a + 0.5, 0.14, z + s * 0.1 - 0.02), (c - 0.5, 0.26, z + s * 0.1 + 0.02), 0.0, 0)
    kit.use("steel", (0.18, 0.18, 0.19))
    kit.box((middle - 0.6, 0.26, -0.5), (middle + 0.6, 0.6, 0.5), 0.02, 0)


def pantograph(kit, up=5.35):
    """Two frames hinged in the middle that press a bow against the wire; the
    origin lies on the roof. `up` is the height of the wire over it."""
    kit.use("steel", (0.32, 0.3, 0.3))
    knee, high = up * 0.5, up - 0.04
    for s in (-1, 1):
        kit.box((-0.85, 0.1, s * 0.5 - 0.03), (0.85, 0.16, s * 0.5 + 0.03), 0.0, 0)
        for x in (-0.7, 0.7):
            kit.use("plain", (0.5, 0.26, 0.16))
            with kit.at(x, -0.04, s * 0.5):
                kit.turned([(0.05, 0.0), (0.065, 0.05), (0.04, 0.08), (0.05, 0.14), (0.0, 0.14)], 7)
        kit.use("steel", (0.3, 0.2, 0.18))
        for t in (-1, 1):
            kit.beam((t * 0.35, 0.16, s * 0.5), (t * 1.12, knee, s * 0.42), 0.035, 0.05, 0.0)
            kit.beam((t * 1.12, knee, s * 0.42), (t * 0.12, high - 0.06, s * 0.28), 0.026, 0.03, 0.0)
    for t in (-1, 1):
        kit.beam((t * 1.12, knee, -0.46), (t * 1.12, knee, 0.46), 0.035, 0.035, 0.0)
        kit.beam((t * 0.35, 0.16, -0.5), (t * 1.12, knee, 0.42), 0.02, 0.02, 0.0)
        kit.beam((t * 1.12, knee, 0.42), (t * 0.12, high - 0.06, -0.28), 0.016, 0.016, 0.0)
    kit.use("iron", (0.8, 0.76, 0.7))
    for x in (-0.14, 0.14):
        kit.tube([(x, high - 0.16, -0.86), (x, high - 0.03, -0.66), (x, high, -0.45), (x, high, 0.45),
                  (x, high - 0.03, 0.66), (x, high - 0.16, 0.86)], 0.022, 5)


def _faces(kit, shell, number, line, lit, lower):
    """What is on the two ends: lamps, a bumper, the box of the destination."""
    for s in (-1, 1):
        with kit.at(turn=0 if s > 0 else 180):
            e = shell.end
            for z, r in ((0.0, 0.14),):
                with kit.at(e - 0.01, 1.14, z, roll=-90):
                    kit.use("steel", (0.8, 0.8, 0.78))
                    kit.turned([(r + 0.03, -0.05), (r + 0.03, 0.05), (r, 0.07), (r - 0.01, 0.03)], 14)
                    kit.use("plain", (1.0, 0.96, 0.88), "lamp" if lit and s > 0 else "own")
                    kit.turned([(r, 0.03), (r * 0.5, 0.06), (0.0, 0.07)], 14)
            for z in (-0.72, 0.72):
                with kit.at(e - 0.24, 0.96, z, turn=90 - math.copysign(48, z), tilt=90):
                    kit.use("steel", (0.75, 0.75, 0.73))
                    kit.turned([(0.085, -0.06), (0.085, 0.03), (0.065, 0.04)], 10)
                    kit.use("plain", (0.68, 0.1, 0.07))
                    kit.turned([(0.066, 0.02), (0.0, 0.05)], 10)
            # Bumper and coupling.
            kit.use("steel", (0.3, 0.31, 0.32))
            path = [(e - 0.34, 0.62, 0.86), (e - 0.06, 0.62, 0.55), (e + 0.04, 0.62, 0.0), (e - 0.06, 0.62, -0.55),
                    (e - 0.34, 0.62, -0.86)]
            for a, c in zip(path, path[1:]):
                kit.beam(a, c, 0.06, 0.16, 0.0)
            kit.box((e - 0.3, 0.44, -0.09), (e + 0.24, 0.56, 0.09), 0.015, 0)
            kit.use("timber", (0.45, 0.38, 0.32))
            kit.box((e - 0.55, 0.12, -0.8), (e - 0.5, 0.34, 0.8), 0.0, 2)
            # The box of the destination; nothing is written in it.
            kit.use("plain", DARK)
            kit.box((e - 0.34, HEAD + 0.05, -0.52), (e + 0.0, GUTTER - 0.015, 0.52), 0.0, 2)
            with kit.at(e + 0.006, HEAD + 0.08, 0.0, turn=90):
                b.pane(kit, -0.47, 0.0, 0.47, 0.13, 0.0)
            if line:
                with kit.at(e - 0.52, GUTTER + 0.28, 0.0, turn=90):
                    kit.use("steel", (0.3, 0.3, 0.3))
                    kit.box((-0.2, -0.02, -0.06), (0.2, 0.36, 0.0), 0.0, 1)
                    kit.use("plain", (0.95, 0.94, 0.9))
                    _flat(kit, -0.18, 0.0, 0.18, 0.34, 0.004)
                    figures(kit, line, 0.0, 0.05, 0.24, 0.008)
            with kit.at(e + 0.012, 0.74, 0.0, turn=90):
                figures(kit, number, 0.0, 0.03, 0.14, 0.0, CREAM)
            # Wipers and the mirrors on their arms.
            kit.use("plain", DARK)
            kit.beam((e + 0.005, SILL + 0.02, 0.24), (e - 0.01, SILL + 0.6, 0.1), 0.014, 0.02, 0.0)
            for z in (-1, 1):
                kit.tube([(e - 0.5, 2.2, z * (shell.half - 0.06)), (e - 0.36, 2.16, z * (shell.half + 0.13))], 0.011, 3)
                kit.box((e - 0.4, 1.86, z * (shell.half + 0.13) - 0.08),
                        (e - 0.36, 2.14, z * (shell.half + 0.13) + 0.08),
                        0.0, 1)


def tram(kit, kind, number, line=0, bow=0.0, lit=False, lower=((0.92, 0.9, 0.9), "accent"), upper=(CREAM, "own"),
         wheels=True):
    """A whole car. `bow` is the height of the wire its pantograph reaches, 0
    for a trailer without one; `lit`: its lamps are on."""
    kit.density = 0.0
    shell = Shell(kind["length"], 1.09, kind["doors"], kind["panes"])
    kit.use("plain", *lower)
    shell.skin(kit, (SKIRT, 0.78, 1.1, WAIST), ("door",))
    kit.use("plain", DARK)
    shell.skin(kit, (WAIST, WAIST + 0.035), ("door",), -0.008)
    kit.use("plain", *upper)
    shell.skin(kit, (WAIST + 0.035, SILL), ("door",))
    shell.skin(kit, (SILL, 1.95, HEAD), ("door", "window", "pane"))
    shell.skin(kit, (HEAD, GUTTER - 0.05))
    for j, k in shell.openings("window", "pane"):
        kit.use("plain", (0.16, 0.16, 0.165))
        _reveal(kit, shell, j, k, SILL, HEAD)
        if shell.kinds[j] == "window" and k - j == 1:
            # The upper part slides open; where it is half open in some cars.
            kit.use("plain", (0.8, 0.8, 0.78))
            y = HEAD - 0.26 if kit.rng.random() < 0.8 else HEAD - 0.36
            kit.beam(shell.at(j, y, 0.03), shell.at(k, y, 0.03), 0.028, 0.032, 0.0)
    for j, k in shell.openings("door"):
        kit.use("plain", (0.16, 0.16, 0.165))
        _reveal(kit, shell, j, k, 0.5, HEAD, 0.08)
    _doors(kit, shell, lower, upper)
    _inside(kit, shell, lit)
    _roof(kit, shell, TOP)
    _faces(kit, shell, number, line, lit, lower)
    # The number on both sides, and a thin line around the skirt.
    middle = 0.0 if len(kind["doors"]) == 2 else 2.8
    for s in (-1, 1):
        with kit.at(0.0, 0.0, s * (shell.half + 0.004), turn=0 if s > 0 else 180):
            figures(kit, number, middle, 0.98, 0.2, 0.0, CREAM)
    kit.use("plain", *upper)
    shell.skin(kit, (0.66, 0.69), ("door",), -0.004)
    if wheels:
        axles = kind["axles"]
        if len(axles) == 2:
            _truck(kit, axles, 0.0)
        else:
            _truck(kit, axles[:2], sum(axles[:2]) / 2)
            _truck(kit, axles[2:], sum(axles[2:]) / 2)
            kit.use("steel", (0.22, 0.23, 0.24))
            for x, wide in ((-1.1, 1.3), (1.0, 1.7)):
                kit.box((x - wide / 2, 0.3, -0.85), (x + wide / 2, 0.66, 0.85), 0.02, 0)
    # On the roof: planks to walk on, the box of the resistors, the bow.
    kit.use("timber", (0.48, 0.45, 0.42))
    for z in (-0.3, 0.3):
        kit.box((-shell.end + 1.9, TOP - 0.035, z - 0.09), (shell.end - 1.9, TOP + 0.02, z + 0.09), 0.0, 0)
    if bow:
        kit.use("steel", (0.5, 0.5, 0.49))
        x = -kind["length"] * 0.27
        kit.box((x - 0.75, TOP - 0.02, -0.42), (x + 0.75, TOP + 0.26, 0.42), 0.03, 0)
        for i in range(7):
            kit.use("plain", (0.2, 0.2, 0.2))
            kit.box((x - 0.64 + i * 0.19, TOP + 0.04, -0.43), (x - 0.53 + i * 0.19, TOP + 0.2, 0.43), 0.0, 2)
        with kit.at(kind["length"] * 0.06, TOP - 0.02, 0.0):
            pantograph(kit, bow - TOP + 0.02)
    else:
        for x in (-2.6, 0.0, 2.6):
            kit.use("plain", ROOF)
            with kit.at(x, TOP - 0.03, 0.0):
                kit.turned([(0.16, 0.0), (0.15, 0.12), (0.2, 0.13), (0.18, 0.17), (0.0, 0.2)], 10)


def works_car(kit):
    """An open car of the track gang: a cab in the middle under a roof with a
    raised deck, a small crane, and what they need on its boards."""
    paint = ((0.8, 0.62, 0.24), "own")
    kit.density = 0.0
    _truck(kit, (-1.6, 1.6), 0.0)
    half, end = 1.05, 4.3
    kit.use("steel", (0.24, 0.25, 0.26))
    for s in (-1, 1):
        kit.box((-end, 0.6, s * half - 0.06), (end, 0.84, s * half + 0.06), 0.015, 0)
        kit.box((s * end - 0.07, 0.56, -half), (s * end + 0.07, 0.86, half), 0.015, 2)
        kit.use("iron")
        kit.box((s * (end + 0.05), 0.6, -0.1), (s * (end + 0.4), 0.74, 0.1), 0.02, 0)
        kit.use("steel", (0.24, 0.25, 0.26))
    for i in range(int(2 * end / 0.24)):
        kit.use("timber", (0.55, 0.45, 0.36)).shade(0.15)
        kit.box((-end + i * 0.24 + 0.006, 0.84, -half + 0.02), (-end + (i + 1) * 0.24 - 0.006, 0.89, half - 0.02),
                0.0, 2)
    # The cab, with openings one sees through.
    x0, x1, y0, sill, head = -1.35, 1.35, 0.89, 1.72, 2.55
    for s in (-1, 1):
        kit.use("plain", *paint)
        kit.box((x0, y0, s * 1.0 - 0.03), (x1, sill, s * 1.0 + 0.03), 0.01, 0)
        kit.box((x0, head, s * 1.0 - 0.03), (x1, 2.72, s * 1.0 + 0.03), 0.01, 0)
        for x in (x0, -0.45, 0.45, x1):
            kit.box((x - 0.05, sill, s * 1.0 - 0.03), (x + 0.05, head, s * 1.0 + 0.03), 0.0, 1)
        kit.box((s * x1 - 0.03, y0, -1.0), (s * x1 + 0.03, 1.5, 1.0), 0.01, 2)
        kit.box((s * x1 - 0.03, head, -1.0), (s * x1 + 0.03, 2.72, 1.0), 0.01, 2)
        for z in (-0.95, 0.0, 0.95):
            kit.box((s * x1 - 0.03, 1.5, z - 0.05), (s * x1 + 0.03, head, z + 0.05), 0.0, 1)
        kit.use("plain", DARK)
        kit.box((x0, 1.18, s * 1.034), (x1, 1.24, s * 1.036), 0.0, 0)
        # Stripes that warn, on the ends of the frame.
        for i in range(8):
            kit.use("plain", (0.86, 0.68, 0.2) if i % 2 else (0.12, 0.12, 0.13))
            kit.box((s * (end + 0.075), 0.58, -half + i * half / 4),
                    (s * (end + 0.085), 0.84, -half + (i + 1) * half / 4),
                    0.0, 2)
    kit.use("plain", (0.24, 0.32, 0.3))
    for s in (-1, 1):
        kit.box((s * 0.9 - 0.15, y0, -0.22), (s * 0.9 + 0.15, 1.75, 0.22), 0.02, 1)
    kit.use("plain", (0.9, 0.88, 0.82))
    kit.surface([[(x0 - 0.2, 2.72, 1.16), (x1 + 0.2, 2.72, 1.16)], [(x0 - 0.2, 2.86, 0.75), (x1 + 0.2, 2.86, 0.75)],
                 [(x0 - 0.2, 2.9, 0.0), (x1 + 0.2, 2.9, 0.0)], [(x0 - 0.2, 2.86, -0.75), (x1 + 0.2, 2.86, -0.75)],
                 [(x0 - 0.2, 2.72, -1.16), (x1 + 0.2, 2.72, -1.16)]])
    kit.use("plain", (0.3, 0.28, 0.26))
    kit.box((x0 - 0.18, 2.68, -1.12), (x1 + 0.18, 2.72, 1.12), 0.0, 0)
    # The raised deck for work on the wire.
    kit.use("steel", (0.45, 0.46, 0.47))
    for x in (-1.1, 1.1):
        for z in (-0.7, 0.7):
            kit.beam((x, 2.8, z), (x * 0.8, 3.5, z), 0.05, 0.05, 0.0)
    kit.use("timber", (0.62, 0.52, 0.42))
    kit.box((-1.2, 3.5, -0.85), (1.2, 3.57, 0.85), 0.01, 0)
    kit.use("steel", (0.8, 0.62, 0.24))
    for y in (4.0, 4.45):
        kit.tube([(-1.15, y, -0.8), (1.15, y, -0.8), (1.15, y, 0.8), (-1.15, y, 0.8)], 0.02, 4, closed=True)
    for x in (-1.15, 0.0, 1.15):
        for z in (-0.8, 0.8):
            kit.tube([(x, 3.57, z), (x, 4.45, z)], 0.02, 4, caps=False)
    # A crane with a hand winch on one end, rails, a cable drum and a box of
    # sand on the boards.
    kit.use("steel", *paint)
    kit.tube([(3.2, 0.89, 0.0), (3.2, 2.5, 0.0), (3.32, 2.72, 0.0), (3.6, 2.8, 0.0), (4.9, 2.95, 0.0)], 0.07, 8)
    kit.beam((3.2, 1.75, 0.0), (4.2, 2.86, 0.0), 0.06, 0.06, 0.0)
    kit.box((2.98, 1.1, -0.18), (3.3, 1.5, 0.18), 0.02, 2)
    kit.use("iron")
    kit.tube([(4.8, 2.93, 0.0), (4.8, 1.9, 0.0)], 0.012, 3, caps=False)
    kit.tube([(4.8, 1.9, 0.0), (4.87, 1.8, 0.0), (4.8, 1.72, 0.0), (4.74, 1.78, 0.0)], 0.02, 5)
    for i in range(4):
        kit.use("iron", (0.75, 0.6, 0.5)).shade(0.15)
        kit.box((-4.1, 0.9 + 0.11 * (i // 2), 0.35 + 0.16 * (i % 2)),
                (-1.5, 1.0 + 0.11 * (i // 2), 0.46 + 0.16 * (i % 2)),
                0.01, 0)
    with kit.at(-2.9, 1.42, -0.45, tilt=90):
        kit.use("timber", (0.66, 0.54, 0.4))
        for y in (-0.32, 0.27):
            kit.turned([(0.0, y), (0.52, y), (0.52, y + 0.05), (0.0, y + 0.05)], 18)
        kit.use("rubber")
        kit.turned([(0.4, -0.27), (0.4, 0.27)], 16)
