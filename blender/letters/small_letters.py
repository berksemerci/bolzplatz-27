# SPDX-License-Identifier: GPL-2.0-or-later
"""The small letters. Each function draws one with its leftmost ink at 0; the
room at its sides comes from `spacing.py`.

Measures are written as pairs: for the heading face, then for the text face.
"""

import math

from outline import Path, box, oval, polygon


def dot(f, x, y, size=None):
    """The dots of this family are squares with their corners cut off, like
    the letters of the word mark."""
    d = size or f.dot
    c = d * 0.25
    return polygon((x + c, y), (x, y + c), (x, y + d - c), (x + c, y + d), (x + d - c, y + d),
                   (x + d, y + d - c), (x + d, y + c), (x + d - c, y))


def _arch(f, x, w, top, v, foot=0.0):
    """Out of the stem that ends at x, over, and down to the foot at w. It
    leaves the stem thin: two full strokes would clot where they meet."""
    high, h = top + f.over, f.h
    crown, inner = x + (w - x) * 0.55, x + (w - v - x) * 0.54
    notch, join = top - f.of(54, 66), top - f.of(176, 180)
    path = Path().move(x - 20, notch).line(x, notch)
    path.curve(x + (crown - x) * 0.20, notch + (high - notch) * 0.66, crown - (crown - x) * 0.50, high, crown, high)
    path.fall(w, high - f.of(172, 176), f.level, f.upright).line(w, foot).line(w - v, foot)
    path.line(w - v, high - h - f.of(104, 112)).rise(inner, high - h, f.upright, f.level)
    path.curve(inner - (inner - x) * 0.52, high - h, x + (inner - x) * 0.10, join + (high - h - join) * 0.60, x, join)
    return path.line(x - 20, join).close().shape()


def _bowl(f, x, w, top, bottom=0.0):
    """The round of b and p: an arch above, the same arch below."""
    high, low, h, v = top + f.over, bottom - f.over, f.h, f.v * f.round
    crown, inner = x + (w - x) * 0.53, x + (w - v - x) * 0.52
    notch, join = f.of(54, 66), f.of(172, 178)
    out, within = f.of(182, 196), f.of(112, 128)
    path = Path().move(x - 20, top - notch).line(x, top - notch)
    path.curve(x + (crown - x) * 0.20, top - notch + (notch + f.over) * 0.66,
               crown - (crown - x) * 0.50, high, crown, high)
    path.fall(w, high - out, f.level, f.upright).line(w, low + out).rise(crown, low, f.upright, f.level)
    path.curve(crown - (crown - x) * 0.50, low, x + (crown - x) * 0.20, bottom + notch - (notch + f.over) * 0.66,
               x, bottom + notch)
    outer = path.line(x - 20, bottom + notch).close().shape()
    rise, fall = high - h - (top - join), low + h - (bottom + join)
    path = Path().move(x, top - join)
    path.curve(x + (inner - x) * 0.10, top - join + rise * 0.60, inner - (inner - x) * 0.52, high - h, inner, high - h)
    path.fall(w - v, high - h - within, f.level, f.upright).line(w - v, low + h + within)
    path.rise(inner, low + h, f.upright, f.level)
    path.curve(inner - (inner - x) * 0.52, low + h, x + (inner - x) * 0.10, bottom + join + fall * 0.60,
               x, bottom + join)
    return outer - path.close().shape()


def a(f):
    w, v, h = f.of(406, 428), f.v, f.h
    high, low = f.x + f.over, -f.over
    left, cut = f.of(18, 22), f.x - f.of(146, 128)
    centre = w * 0.49
    path = Path().move(left, cut).rise(centre, high, f.upright, f.level)
    path.fall(w, high - f.of(168, 172), f.level, f.upright).line(w, 0).line(w - v, 0)
    path.line(w - v, high - h - f.of(96, 100)).rise(centre, high - h, f.upright, f.level)
    arm = path.fall(left + v * f.of(0.98, 1.0), cut, f.level, f.upright).close().shape()
    top, bar = f.of(318, 324), h * f.of(0.90, 0.94)
    join, notch = f.of(136, 142), f.of(50, 58)
    edge, belly = w - v, w * f.of(0.42, 0.41)
    middle = (top + low) / 2.0
    path = Path().move(edge + 20, top).line(w * 0.50, top).fall(0, middle + 6, f.level, f.upright)
    path.line(0, middle - 6).rise(belly, low, f.upright, f.level)
    path.curve(belly + (edge - belly) * 0.55, low, edge - (edge - belly) * 0.16, notch - (notch - low) * 0.62,
               edge, notch)
    bowl = path.line(edge + 20, notch).close().shape()
    v = v * f.of(1.0, 1.03)
    path = Path().move(edge, top - bar).line(w * 0.52, top - bar).fall(v, middle + 2, f.level, f.upright)
    path.line(v, middle).rise(belly + f.of(16, 10), low + h, f.upright, f.level)
    path.curve(belly + (edge - belly) * 0.66, low + h, edge - (edge - belly) * 0.10, join - (join - low - h) * 0.55,
               edge, join)
    return arm | (bowl - path.close().shape())


def b(f):
    return box(0, 0, f.v, f.up) | _bowl(f, f.v, f.of(412, 446), f.x)


def _open_round(f, w, top, v, h, straight, lower, upper):
    """A round with its right side taken out between two heights."""
    o = f.over
    ring = oval(0, -o, w, top + o, straight, f.level, f.upright) \
        - oval(v, h - o, w - v, top + o - h, straight + f.of(0.06, 0.04), f.level, f.upright)
    return ring - box(w * 0.5, lower, w + 50, upper)


def c(f):
    return _open_round(f, f.of(392, 410), f.x, f.v * f.round, f.h, f.of(0.16, 0.14),
                       f.of(158, 146), f.x - f.of(158, 146))


def d(f):
    return b(f).mirror(f.of(412, 446))


def e(f):
    w, v, h = f.of(414, 446), f.v * f.round, f.h
    bar = f.of(226, 235)
    ring = _open_round(f, w, f.x, v, h, f.of(0.18, 0.15), f.of(142, 126), bar)
    return ring | box(v * 0.5, bar, w - v * 0.5, bar + h * f.of(0.86, 0.90))


def _f(f):
    w, v, h, x = f.of(288, 296), f.v, f.h, f.of(54, 56)
    path = Path().move(x, 0).line(x, f.up - 160).rise(x + 150, f.up, f.upright, f.level)
    path.line(w, f.up).line(w, f.up - h).line(x + f.of(188, 192), f.up - h)
    path.fall(x + v, f.up - h - f.of(72, 88), f.level, f.upright).line(x + v, 0)
    return path.close().shape() | box(0, f.x - h * 0.94, w - f.of(10, 12), f.x)


def g(f):
    w, v, h = f.of(412, 446), f.v, f.h
    bowl = _bowl(f, v, w, f.x, f.of(16, 8)).mirror(w)
    path = Path().move(w, f.x).line(w, f.down + f.of(160, 170)).rise(w - f.of(178, 190), f.down, f.upright, f.level)
    path.line(f.of(34, 42), f.down).line(f.of(34, 42), f.down + h).line(w - f.of(192, 196), f.down + h)
    path.fall(w - v, f.down + h + f.of(76, 94), f.level, f.upright).line(w - v, f.x)
    return bowl | path.close().shape()


def h(f):
    return box(0, 0, f.v, f.up) | _arch(f, f.v, f.of(406, 428), f.x, f.v)


def dotless_i(f):
    return box(0, 0, f.v, f.x)


def dot_height(f):
    """Where the dot of an i begins."""
    return f.x + f.of(66, 84)


def i(f):
    return dotless_i(f) + dot(f, (f.v - f.dot) / 2.0, dot_height(f))


def dotless_j(f):
    """The stem stands at 0 to v; the hook goes to the left of it."""
    v, h = f.v, f.h
    path = Path().move(v, f.x).line(v, f.down + f.of(150, 160)).rise(v - 150, f.down, f.upright, f.level)
    path.line(f.of(-84, -98), f.down).line(f.of(-84, -98), f.down + h).line(v - f.of(174, 166), f.down + h)
    path.fall(0, f.down + h + f.of(66, 84), f.level, f.upright).line(0, f.x)
    return path.close().shape()


def j(f):
    return dotless_j(f) + dot(f, (f.v - f.dot) / 2.0, dot_height(f))


def arms(x, top, edge, w, low, out, thick):
    """The two arms of k and K: one from the stem at x up to the right, the
    other out of its lower side, `out` beside the stem, down to w."""
    slope = (edge - x) / (top - low)
    arm = thick * math.hypot(1.0, slope)
    upper = polygon((x - 20, low - 20 / slope), (edge, top), (edge - arm, top), (x - 20, low + (arm - 20) / slope))
    knee = (x + out, low + out / slope)
    leg = thick
    for _ in range(20):
        lean = (w - leg - knee[0]) / knee[1]
        leg = thick * math.hypot(1.0, lean)
    rise = top - knee[1]
    lower = polygon((w - leg, 0), (knee[0] - lean * rise, top), (knee[0] - lean * rise + leg, top), (w, 0))
    # Nothing of the leg may show above the arm.
    middle = low + arm / 2.0 / slope
    under = polygon((x - 400 * slope, middle - 400), (x + 900 * slope, middle + 900), (3000, -3000))
    return upper | (lower & under)


def k(f, top=None):
    w = f.of(414, 428)
    return box(0, 0, f.v, f.up if top is None else top) \
        | arms(f.v, f.x, w - f.of(14, 12), w, f.of(146, 158), f.of(46, 66), f.v * f.of(0.98, 1.0))


def l(f):
    """With a foot, so that nobody takes it for a capital I or a one."""
    w, v, h = f.of(188, 192), f.v, f.h
    path = Path().move(0, f.up).line(0, f.of(132, 140)).rise(f.of(128, 124), 0, f.upright, f.level)
    path.line(w, 0).line(w, h).line(f.of(152, 142), h)
    return path.fall(v, h + f.of(44, 64), f.level, f.upright).line(v, f.up).close().shape()


def m(f):
    v, w = f.v * f.of(0.965, 0.97), f.of(636, 694)
    middle = (w + v) / 2.0
    return box(0, 0, v, f.x) | _arch(f, v, middle, f.x, v) | _arch(f, middle, w, f.x, v)


def n(f):
    return box(0, 0, f.v, f.x) | _arch(f, f.v, f.of(406, 428), f.x, f.v)


def o(f):
    w, v, h = f.of(422, 458), f.v * f.round, f.h
    return oval(0, -f.over, w, f.x + f.over, f.of(0.18, 0.15), f.level, f.upright) \
        - oval(v, h - f.over, w - v, f.x + f.over - h, f.of(0.24, 0.19), f.level, f.upright)


def p(f):
    return box(0, f.down, f.v, f.x) | _bowl(f, f.v, f.of(412, 446), f.x)


def q(f):
    return p(f).mirror(f.of(412, 446))


def r(f):
    x, w, h = f.v, f.of(268, 286), f.h * 1.04
    high = f.x + f.over * 0.6
    notch, join = f.x - f.of(58, 68), f.x - f.of(190, 194)
    path = Path().move(x - 20, notch).line(x, notch)
    path.curve(x + (w - x) * 0.18, notch + (high - notch) * 0.72, x + (w - x) * 0.50, high, w, high)
    path.line(w, high - h)
    path.curve(x + (w - x) * 0.34, high - h, x + (w - x) * 0.04, join + (high - h - join) * 0.52, x, join)
    return box(0, 0, f.v, f.x) | path.line(x - 20, join).close().shape()


def ess(f, w, top, v, h, spine, angle, inset, cut, straight):
    """S and s: two edges, each the outside of one bowl and the inside of the
    other, that cross the middle side by side."""
    o = f.over
    d = complex(math.cos(math.radians(angle)), -math.sin(math.radians(angle)))
    centre = complex(w * 0.5, top * 0.508)
    under, over = centre + d * 1j * -spine / 2.0, centre + d * 1j * spine / 2.0
    xc = w / 2.0
    # The levels where the two bowls are at their widest.
    upper, lower = top * 0.742, top * 0.264
    right, left = w - inset, inset
    wide, tight = f.of((0.58, 0.46), (0.58, 0.46)), f.of((0.52, 0.40), (0.54, 0.42))

    def across(path, target, going, x, y):
        """From the pen down to the spine and on to the other side, first
        round the outside of one bowl, then round the inside of the other."""
        x0, y0 = path.now.real, path.now.imag
        reach = abs(target.real - x0) / abs(d.real) * wide[1]
        path.curve(x0, y0 + (target.imag - y0) * wide[0], *_xy(target - going * reach), *_xy(target))
        reach = abs(x - target.real) / abs(d.real) * tight[1]
        return path.curve(*_xy(target + going * reach), x, y + (target.imag - y) * tight[0], x, y)

    path = Path().move(right, top - cut).rise(xc, top + o, f.upright, f.level)
    path.fall(left, upper + straight, f.level, f.upright).line(left, upper)
    across(path, under, d, w - v, lower)
    path.line(w - v, lower - straight * 0.4).rise(xc, h - o, f.upright, f.level).fall(v, cut, f.level, f.upright)
    path.line(0, cut).rise(xc, -o, f.upright, f.level).fall(w, lower - straight, f.level, f.upright).line(w, lower)
    across(path, over, -d, left + v, upper)
    path.line(left + v, upper + straight * 0.4).rise(xc, top + o - h, f.upright, f.level)
    return path.fall(right - v, top - cut, f.level, f.upright).close().shape()


def _xy(p):
    return p.real, p.imag


def s(f):
    return ess(f, f.of(374, 390), f.x, f.v * f.of(0.99, 1.0), f.h * f.of(0.98, 1.0), f.v * f.of(0.96, 0.98),
               f.of(31, 26), 8, f.of(146, 128), 0)


def t(f):
    x, w, v, h = 54, f.of(290, 300), f.v, f.h
    top = f.x + f.of(132, 124)
    path = Path().move(x, top).line(x, f.of(150, 154)).rise(x + f.of(146, 148), 0, f.upright, f.level)
    path.line(w, 0).line(w, h).line(x + f.of(174, 166), h)
    path.fall(x + v, h + f.of(62, 80), f.level, f.upright).line(x + v, top)
    return path.close().shape() | box(0, f.x - h * 0.94, w - 6, f.x)


def u(f):
    return n(f).turn(f.of(406, 428), f.x)


def wedge(w, top, arm, foot, crotch):
    """A v: two arms that lose a little width on their way down."""
    c = w / 2.0
    return polygon((0, top), (arm, top), (c, crotch), (w - arm, top), (w, top), (c + foot / 2.0, 0),
                   (c - foot / 2.0, 0))


def v(f):
    return wedge(f.of(410, 432), f.x, f.of(126, 103), f.of(126, 102), f.of(172, 138))


def w(f):
    half, arm, foot, crotch = f.of(340, 366), f.of(112, 92), f.of(110, 92), f.of(190, 156)
    one = wedge(half, f.x, arm, foot, crotch)
    return one | one.move(half - arm)


def x(f):
    w, arm = f.of(414, 430), f.of(134, 110)
    return polygon((0, 0), (w - arm - 6, f.x), (w - 6, f.x), (arm, 0)) \
        | polygon((6, f.x), (arm + 6, f.x), (w, 0), (w - arm, 0))


def y(f):
    """The right arm runs on below the line, the left one leans against it."""
    w, arm, tail = f.of(412, 434), f.of(126, 103), f.of(113, 98)
    lean = (w - tail) / 2.0 / f.x
    foot = w - lean * (f.x - f.down)

    def side(height):
        share = (height - f.down) / (f.x - f.down)
        return foot - tail + (w - arm - foot + tail) * share

    crotch, seat = f.of(196, 162), 6.0
    return polygon((w - arm, f.x), (w, f.x), (foot, f.down), (foot - tail, f.down)) \
        | polygon((0, f.x), (arm, f.x), (side(crotch), crotch), (side(seat) + 20, seat), (side(seat), seat))


def z(f):
    w, h, arm = f.of(358, 384), f.h, f.of(138, 114)
    return box(0, f.x - h, w - 6, f.x) | box(0, 0, w, h) \
        | polygon((0, h - 4), (0, h + 1), (w - 6 - arm, f.x - h + 1), (w - 6, f.x - h + 1), (w - 6, f.x - h - 4),
                  (arm, h - 1), (arm, h - 4))


LETTERS = {"a": a, "b": b, "c": c, "d": d, "e": e, "f": _f, "g": g, "h": h, "i": i, "j": j, "k": k, "l": l, "m": m,
           "n": n, "o": o, "p": p, "q": q, "r": r, "s": s, "t": t, "u": u, "v": v, "w": w, "x": x, "y": y, "z": z}
