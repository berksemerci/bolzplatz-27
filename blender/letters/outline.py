# SPDX-License-Identifier: GPL-2.0-or-later
"""Outlines of letters: paths of lines and quadratic curves, the strokes that
become such paths, and the sums and differences of shapes.

Points are complex numbers, x to the right and y up, in thousandths of an em.
A shape is a set of closed contours without overlaps. TrueType would allow
overlaps, but a renderer that smooths edges shows them as faint seams, and a
letter put together from a stem and a bowl would have some at every join.
"""

import math

import numpy as np

# How far a quadratic may stray from the cubic it stands for.
TOLERANCE = 0.12
# How far beside an edge we look to see whether there is ink.
BESIDE = 0.0371
# Ends of edges this close to each other are the same point.
SAME = 0.1
# A cut this close to the end of an edge is no cut: two curves that run on into
# each other meet, as far as numbers can tell, over a whole stretch.
NEAR = 0.03
# Handles of a quarter of a circle are 0.5523 of its radius; longer ones push
# the curve into the corner, which gives the squarish rounds of this family.
SQUARISH = 0.64


def _cross(a, b):
    return a.real * b.imag - a.imag * b.real


def _at(segment, t):
    a, c, b = segment
    if c is None:
        return a + (b - a) * t
    s = 1.0 - t
    return a * s * s + 2.0 * c * s * t + b * t * t


def _slope(segment, t):
    a, c, b = segment
    if c is None:
        return b - a
    return 2.0 * ((c - a) * (1.0 - t) + (b - c) * t)


def _cut(segment, t0, t1):
    """The part of a segment between two places on it."""
    a, c, b = segment
    if c is None:
        return (_at(segment, t0), None, _at(segment, t1))
    start, end = _at(segment, t0), _at(segment, t1)
    return (start, start + _slope(segment, t0) * (t1 - t0) / 2.0, end)


def _through(start, along_start, end, along_end):
    """One quadratic between two points with the directions given there."""
    turn = _cross(along_start, along_end)
    if abs(turn) > 1e-9 * abs(along_start) * abs(along_end):
        s = _cross(end - start, along_end) / turn
        t = _cross(end - start, along_start) / turn
        if s > 0.0 and t < 0.0:
            return (start, start + along_start * s, end)
    return (start, None, end)


def _cubic_at(p, t):
    s = 1.0 - t
    return p[0] * s ** 3 + 3.0 * p[1] * s * s * t + 3.0 * p[2] * s * t * t + p[3] * t ** 3


def _cubic_slope(p, t):
    s = 1.0 - t
    along = 3.0 * ((p[1] - p[0]) * s * s + 2.0 * (p[2] - p[1]) * s * t + (p[3] - p[2]) * t * t)
    if abs(along) < 1e-9:
        along = p[2] - p[0] if t < 0.5 else p[3] - p[1]
    return along


def _quadratics(p):
    """A cubic as the fewest quadratics, joined without a corner, that follow
    it within the tolerance."""
    for count in range(1, 9):
        places = [i / count for i in range(count + 1)]
        parts = [_through(_cubic_at(p, t0), _cubic_slope(p, t0), _cubic_at(p, t1), _cubic_slope(p, t1))
                 for t0, t1 in zip(places, places[1:])]
        worst = 0.0
        for part, t0, t1 in zip(parts, places, places[1:]):
            near = [_at(part, k / 24.0) for k in range(25)]
            for k in (0.25, 0.5, 0.75):
                target = _cubic_at(p, t0 + (t1 - t0) * k)
                worst = max(worst, min(abs(target - q) for q in near))
        # The samples lie a little apart, so their distance is never quite nought.
        reach = max(abs(p[3] - p[0]), 1.0) / count / 48.0
        if worst < TOLERANCE + reach * 0.3:
            return parts
    return parts


class Path:
    """Draws contours one after another, the way a pen would be told."""

    def __init__(self):
        self.contours = []

    def move(self, x, y):
        self.contours.append([])
        self.start = self.now = complex(x, y)
        return self

    def line(self, x, y):
        end = complex(x, y)
        if abs(end - self.now) > 1e-9:
            self.contours[-1].append((self.now, None, end))
        self.now = end
        return self

    def curve(self, x1, y1, x2, y2, x, y):
        p = (self.now, complex(x1, y1), complex(x2, y2), complex(x, y))
        self.contours[-1] += _quadratics(p)
        self.now = p[3]
        return self

    def rise(self, x, y, first=SQUARISH, second=SQUARISH):
        """A quarter round that leaves upright and arrives level."""
        x0, y0 = self.now.real, self.now.imag
        return self.curve(x0, y0 + (y - y0) * first, x - (x - x0) * second, y, x, y)

    def fall(self, x, y, first=SQUARISH, second=SQUARISH):
        """A quarter round that leaves level and arrives upright."""
        x0, y0 = self.now.real, self.now.imag
        return self.curve(x0 + (x - x0) * first, y0, x, y - (y - y0) * second, x, y)

    def close(self):
        self.line(self.start.real, self.start.imag)
        return self

    def shape(self):
        return united(self.contours)


class Shape:
    """Contours without overlaps, ink on the right of each. `|` joins two
    shapes, `-` cuts one out of the other, `&` keeps what they share."""

    def __init__(self, contours=()):
        self.contours = [list(c) for c in contours]

    def __or__(self, other):
        return _combined([self, other], lambda a, b: a or b)

    def __sub__(self, other):
        return _combined([self, other], lambda a, b: a and not b)

    def __and__(self, other):
        return _combined([self, other], lambda a, b: a and b)

    def __add__(self, other):
        """Puts shapes side by side that are known not to touch."""
        return Shape(self.contours + other.contours)

    def _mapped(self, place, flipped):
        contours = []
        for contour in self.contours:
            new = [(place(a), None if c is None else place(c), place(b)) for a, c, b in contour]
            if flipped:
                new = [(b, c, a) for a, c, b in reversed(new)]
            contours.append(new)
        return Shape(contours)

    def move(self, dx, dy=0.0):
        return self._mapped(lambda p: p + complex(dx, dy), False)

    def scale(self, sx, sy=None):
        sy = sx if sy is None else sy
        return self._mapped(lambda p: complex(p.real * sx, p.imag * sy), sx * sy < 0)

    def mirror(self, width):
        """Left and right exchanged within the width."""
        return self._mapped(lambda p: complex(width - p.real, p.imag), True)

    def flip(self, height):
        """Top and bottom exchanged within the height."""
        return self._mapped(lambda p: complex(p.real, height - p.imag), True)

    def turn(self, width, height):
        """Half a turn within the box."""
        return self._mapped(lambda p: complex(width - p.real, height - p.imag), False)

    def rotate(self, degrees, x=0.0, y=0.0):
        centre = complex(x, y)
        by = complex(math.cos(math.radians(degrees)), math.sin(math.radians(degrees)))
        return self._mapped(lambda p: centre + (p - centre) * by, False)

    def lean(self, by):
        return self._mapped(lambda p: complex(p.real + p.imag * by, p.imag), False)

    def bounds(self):
        xs, ys = [], []
        for contour in self.contours:
            for segment in contour:
                places = [0.0, 1.0]
                a, c, b = segment
                if c is not None:
                    bend = a - 2.0 * c + b
                    for top, under in (((a - c).real, bend.real), ((a - c).imag, bend.imag)):
                        if abs(under) > 1e-9 and 0.0 < top / under < 1.0:
                            places.append(top / under)
                for t in places:
                    p = _at(segment, t)
                    xs.append(p.real)
                    ys.append(p.imag)
        return (min(xs), min(ys), max(xs), max(ys)) if xs else (0.0, 0.0, 0.0, 0.0)

    def span(self, y):
        """Where the ink begins and ends on one level, or None."""
        met = []
        for contour in self.contours:
            for a, c, b in contour:
                met += _level(a, c, b, y)
        return (min(met), max(met)) if met else None


def _level(a, c, b, y):
    if c is None:
        low, high = min(a.imag, b.imag), max(a.imag, b.imag)
        if not low <= y < high:
            return []
        return [a.real + (b.real - a.real) * (y - a.imag) / (b.imag - a.imag)]
    return [_at((a, c, b), t).real
            for t in _roots((a - 2.0 * c + b).imag, 2.0 * (c - a).imag, a.imag - y) if 0.0 <= t <= 1.0]


def _roots(a, b, c):
    """The places where a t^2 + b t + c is nought."""
    if abs(a) < 1e-10:
        return [] if abs(b) < 1e-12 else [-c / b]
    inside = b * b - 4.0 * a * c
    if inside < 0.0:
        # A line that only just touches a curve: take the point of contact.
        return [-b / (2.0 * a)] if inside > -1e-7 * max(b * b, 1.0) else []
    q = -(b + math.copysign(math.sqrt(inside), b)) / 2.0
    return [q / a] if abs(q) < 1e-14 else [q / a, c / q]


class _Ink:
    """Tells whether a point lies in a shape, by the turns of its contours."""

    def __init__(self, contours):
        rows = []
        for contour in contours:
            for a, c, b in contour:
                if c is None:
                    parts = [(a, None, b)]
                else:
                    bend = (a - 2.0 * c + b).imag
                    t = (a - c).imag / bend if abs(bend) > 1e-12 else -1.0
                    whole = (a, c, b)
                    parts = [_cut(whole, 0.0, t), _cut(whole, t, 1.0)] if 0.0 < t < 1.0 else [whole]
                for p, q, r in parts:
                    if p.imag == r.imag:
                        continue
                    q = (p + r) / 2.0 if q is None else q
                    rows.append((min(p.imag, r.imag), max(p.imag, r.imag), 1.0 if r.imag > p.imag else -1.0,
                                 p.real, q.real, r.real, p.imag, q.imag, r.imag))
        self.rows = np.array(rows).reshape(-1, 9)

    def holds(self, point):
        r = self.rows
        x, y = point.real, point.imag
        r = r[(r[:, 0] <= y) & (y < r[:, 1])]
        turns = 0.0
        for low, high, way, x0, x1, x2, y0, y1, y2 in r.tolist():
            if x0 <= x and x1 <= x and x2 <= x:
                continue
            best = None
            for t in _roots(y0 - 2.0 * y1 + y2, 2.0 * (y1 - y0), y0 - y):
                off = max(-t, t - 1.0, 0.0)
                if best is None or off < best[0]:
                    best = (off, t)
            if best is None:
                continue
            t = min(max(best[1], 0.0), 1.0)
            s = 1.0 - t
            if x0 * s * s + 2.0 * x1 * s * t + x2 * t * t > x:
                turns += way
        return round(turns) != 0


def _box(segment):
    points = [p for p in segment if p is not None]
    xs, ys = [p.real for p in points], [p.imag for p in points]
    return min(xs), min(ys), max(xs), max(ys)


def _apart(a, b):
    return a[2] < b[0] - 1e-6 or b[2] < a[0] - 1e-6 or a[3] < b[1] - 1e-6 or b[3] < a[1] - 1e-6


def _meet_lines(s, t):
    a, _, b = s
    c, _, d = t
    u, v = b - a, d - c
    turn = _cross(u, v)
    if abs(turn) < 1e-7 * abs(u) * abs(v):
        if abs(_cross(c - a, u)) > 1e-4 * abs(u):
            return []
        # On one line: each is cut where the other begins and ends.
        found = []
        for point in (c, d):
            found.append((((point - a) * u.conjugate()).real / abs(u) ** 2, None))
        for point in (a, b):
            found.append((None, ((point - c) * v.conjugate()).real / abs(v) ** 2))
        return found
    return [(_cross(c - a, v) / turn, _cross(c - a, u) / turn)]


def _meet_line_curve(line, curve):
    a, _, b = line
    u = b - a
    p, q, r = (_cross(u, z - a) for z in curve)
    found = []
    for t in _roots(p - 2.0 * q + r, 2.0 * (q - p), p):
        found.append((((_at(curve, t) - a) * u.conjugate()).real / abs(u) ** 2, t))
    return found


def _meet_curves(one, two):
    if {one[0], one[2]} == {two[0], two[2]} and abs(one[1] - two[1]) < 1e-6:
        return []
    found = []
    bends = [abs(s[0] - 2.0 * s[1] + s[2]) / 4.0 for s in (one, two)]
    waiting = [(0.0, 1.0, 0.0, 1.0)]
    while waiting:
        a0, a1, b0, b1 = waiting.pop()
        part, other = _cut(one, a0, a1), _cut(two, b0, b1)
        if _apart(_box(part), _box(other)):
            continue
        flat_one, flat_two = bends[0] * (a1 - a0) ** 2 < 0.02, bends[1] * (b1 - b0) ** 2 < 0.02
        if flat_one and flat_two:
            s, t = (a0 + a1) / 2.0, (b0 + b1) / 2.0
            for _ in range(12):
                u, v = _slope(one, s), _slope(two, t)
                gap = _at(two, t) - _at(one, s)
                turn = _cross(u, v)
                if abs(turn) < 1e-9:
                    break
                s, t = s + _cross(gap, v) / turn, t + _cross(gap, u) / turn
            if a0 - 0.02 <= s <= a1 + 0.02 and b0 - 0.02 <= t <= b1 + 0.02 \
                    and abs(_at(one, s) - _at(two, t)) < 1e-4:
                found.append((s, t))
            continue
        middle_a, middle_b = (a0 + a1) / 2.0, (b0 + b1) / 2.0
        halves_a = [(a0, a1)] if flat_one else [(a0, middle_a), (middle_a, a1)]
        halves_b = [(b0, b1)] if flat_two else [(b0, middle_b), (middle_b, b1)]
        waiting += [p + q for p in halves_a for q in halves_b]
    return found


def _meetings(one, two):
    if one[1] is None and two[1] is None:
        return _meet_lines(one, two)
    if one[1] is None:
        return _meet_line_curve(one, two)
    if two[1] is None:
        return [(t, s) for s, t in _meet_line_curve(two, one)]
    return _meet_curves(one, two)


def _combined(shapes, rule):
    """Every edge is cut wherever it meets another; the pieces with ink on one
    side only are the outline of the result."""
    edges = [s for shape in shapes for contour in shape.contours for s in contour]
    boxes = [_box(e) for e in edges]
    cuts = [[0.0, 1.0] for _ in edges]
    for i in range(len(edges)):
        for j in range(i):
            if _apart(boxes[i], boxes[j]):
                continue
            for s, t in _meetings(edges[i], edges[j]):
                # Lines and curves go on for ever in the sums, not in a letter.
                if all(place is None or -1e-5 < place < 1.0 + 1e-5 for place in (s, t)):
                    cuts[i] += [s] if s is not None else []
                    cuts[j] += [t] if t is not None else []
    inks = [_Ink(shape.contours) for shape in shapes]
    pieces, seen = [], set()
    for i, edge in enumerate(edges):
        places = _spaced(edge, sorted(cuts[i]))
        for t0, t1 in zip(places, places[1:]):
            piece = _cut(edge, t0, t1)
            middle, along = _at(piece, 0.5), _slope(piece, 0.5)
            side = along / abs(along) * 1j * BESIDE
            left = rule(*[ink.holds(middle + side) for ink in inks])
            right = rule(*[ink.holds(middle - side) for ink in inks])
            if left == right:
                continue
            # The odd part keeps round numbers away from the edge of rounding.
            ends = [(round(p.real * 9.0 + 0.317), round(p.imag * 9.0 + 0.317)) for p in (piece[0], piece[2], middle)]
            key = (tuple(sorted(ends[:2])), ends[2])
            if key in seen:
                continue
            seen.add(key)
            origin = (i, t0, t1)
            if left:
                piece, origin = (piece[2], piece[1], piece[0]), (i, t1, t0)
            pieces.append((piece, origin))
    return Shape(_linked(pieces, edges))


def _spaced(edge, places):
    """The cuts without those that lie on top of another or of an end."""
    kept, before = [0.0], edge[0]
    for t in places:
        point = _at(edge, t)
        if 0.0 < t < 1.0 and abs(point - before) > NEAR and abs(point - edge[2]) > NEAR:
            kept.append(t)
            before = point
    return kept + [1.0]


def _linked(pieces, edges):
    left = list(range(len(pieces)))
    contours = []
    while left:
        chain = [left.pop(0)]
        start = pieces[chain[0]][0][0]
        while True:
            last = pieces[chain[-1]][0]
            if abs(last[2] - start) < SAME and len(chain) > 1:
                break
            near = [k for k in left if abs(pieces[k][0][0] - last[2]) < SAME]
            if not near:
                raise ValueError("an outline stays open at %s" % last[2])
            if len(near) > 1:
                # Contours that touch in a point: stay on the one turned right.
                into = _slope(last, 1.0)
                near.sort(key=lambda k: (round(abs(pieces[k][0][0] - last[2]) / NEAR),
                                         -_turning(into, _slope(pieces[k][0], 0.0))))
            chain.append(near[0])
            left.remove(near[0])
        contour = _tidied([pieces[k] for k in chain], edges)
        if abs(_area(contour)) > 2.0:
            contours.append(contour)
    return contours


def _turning(a, b):
    """The turn from one direction to another, to the right counted up."""
    return -math.atan2(_cross(a, b), (a * b.conjugate()).real)


def _area(contour):
    total = 0.0
    for a, c, b in contour:
        total += _cross(a, b) / 2.0
        if c is not None:
            total += _cross(c - a, b - a) / 3.0
    return total


def _square(segment):
    """Whether it is a level or an upright line."""
    along = segment[2] - segment[0]
    return segment[1] is None and min(abs(along.real), abs(along.imag)) < 1e-6


def _tidied(chain, edges):
    """Joins again what was cut without need, and closes the small gaps."""
    joined = []
    for piece, origin in chain:
        if joined:
            before, place = joined[-1]
            if place[0] == origin[0] and abs(place[2] - origin[1]) < 1e-6:
                whole = (place[0], place[1], origin[2])
                joined[-1] = (_cut(edges[whole[0]], whole[1], whole[2]), whole)
                continue
        joined.append((piece, origin))
    if len(joined) > 2 and joined[0][1][0] == joined[-1][1][0] \
            and abs(joined[-1][1][2] - joined[0][1][1]) < 1e-6:
        whole = (joined[0][1][0], joined[-1][1][1], joined[0][1][2])
        joined[0] = (_cut(edges[whole[0]], whole[1], whole[2]), whole)
        joined.pop()
    lines = [piece for piece, _ in joined]
    lines = [(a, c, lines[(k + 1) % len(lines)][0]) for k, (a, c, _) in enumerate(lines)]
    # Splinters where two curves cross near the end of a piece. Level and
    # upright edges stay as they are, a stem must not lean for a splinter.
    k = 0
    while len(lines) > 3 and k < len(lines):
        before, after = k - 1, (k + 1) % len(lines)
        if abs(lines[k][2] - lines[k][0]) < 1.5 and not _square(lines[before]) and not _square(lines[after]):
            lines[before] = (lines[before][0], lines[before][1], lines[after][0])
            lines.pop(k)
        else:
            k += 1
    # Lines that go on straight become one.
    k = 0
    while len(lines) > 2 and k < len(lines):
        one, two = lines[k], lines[(k + 1) % len(lines)]
        if one[1] is None and two[1] is None:
            u, v = one[2] - one[0], two[2] - two[0]
            if abs(_cross(u, v)) < 1e-4 * abs(u) * abs(v) and (u * v.conjugate()).real > 0.0:
                lines[k] = (one[0], None, two[2])
                lines.pop((k + 1) % len(lines))
                if k >= len(lines):
                    k = len(lines) - 1
                continue
        k += 1
    return lines


def united(contours):
    """One shape of contours drawn in any direction, all of them ink."""
    whole = Shape()
    for contour in contours:
        single = _combined([Shape([contour])], lambda a: a)
        whole = whole | single if whole.contours else single
    return whole


def polygon(*points):
    path = Path().move(*points[0])
    for point in points[1:]:
        path.line(*point)
    return path.close().shape()


def box(x0, y0, x1, y1):
    return polygon((x0, y0), (x0, y1), (x1, y1), (x1, y0))


def oval(x0, y0, x1, y1, straight=0.0, level=SQUARISH, upright=SQUARISH, lean=0.0):
    """A squarish round that fills the box; the part `straight` of its height
    is an upright line on both sides. `lean` moves the top to the right and the
    bottom to the left by as much."""
    xc, yc = (x0 + x1) / 2.0, (y0 + y1) / 2.0
    s = (y1 - y0) / 2.0 * straight
    path = Path().move(x0, yc - s).line(x0, yc + s)
    path.rise(xc + lean, y1, upright, level).fall(x1, yc + s, level, upright)
    path.line(x1, yc - s).rise(xc - lean, y0, upright, level).fall(x0, yc - s, level, upright)
    return path.close().shape()


def stroke(points, upright, level, start=None, end=None):
    """A line with width along cubics that follow one another: `points` are the
    first point and then three for each cubic. The width goes from `level`
    where the line runs level to `upright` where it runs upright; `start` and
    `end`, when given, are factors at the two ends."""
    cubics = []
    points = [complex(*p) for p in points]
    for k in range(0, len(points) - 1, 3):
        cubics.append(tuple(points[k:k + 4]))
    start, end = start or 1.0, end or 1.0

    def edge(cubic, t, side, k):
        along = _cubic_slope(cubic, t)
        along /= abs(along)
        width = math.hypot(upright * along.imag, level * along.real)
        whole = (k + t) / len(cubics)
        if whole < 0.5:
            width *= start + (1.0 - start) * min(whole * 4.0, 1.0)
        else:
            width *= end + (1.0 - end) * min((1.0 - whole) * 4.0, 1.0)
        return _cubic_at(cubic, t) + side * 1j * along * width / 2.0

    def run(side):
        found = []
        for k, cubic in enumerate(cubics):
            steps = 6
            for i in range(steps + (k == len(cubics) - 1)):
                t = i / steps
                low, high = max(t - 1e-4, 0.0), min(t + 1e-4, 1.0)
                slope = edge(cubic, high, side, k) - edge(cubic, low, side, k)
                found.append((edge(cubic, t, side, k), slope))
        return found

    one, two = run(1.0), run(-1.0)
    contour = []
    for (a, u), (b, v) in zip(one, one[1:]):
        contour.append(_through(a, u, b, v))
    contour.append((one[-1][0], None, two[-1][0]))
    for (a, u), (b, v) in zip(two[::-1], two[-2::-1]):
        contour.append(_through(a, -u, b, -v))
    contour.append((two[0][0], None, one[0][0]))
    return united([contour])
