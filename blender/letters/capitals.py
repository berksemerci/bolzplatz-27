# SPDX-License-Identifier: GPL-2.0-or-later
"""The capitals. Measures are pairs: for the heading face, then for the text
face. Each letter has its leftmost ink at 0.
"""

from outline import Path, box, oval, polygon
from small_letters import arms, ess, wedge


def _slab(w, y0, y1, flat, curve, f):
    """Flat on the left, round on the right: the outside of D, P and B."""
    path = Path().move(0, y0).line(0, y1).line(flat, y1).fall(w, y1 - curve, f.level, f.upright)
    return path.line(w, y0 + curve).rise(flat, y0, f.upright, f.level).close().shape()


def _bowl(f, w, y0, y1, flat, curve, v=None, h=None):
    """That slab and the hole in it."""
    v, h = v or f.vc * f.round, h or f.hc
    hole = _slab(w - v - f.vc, y0 + h, y1 - h, max(flat - f.vc + f.of(2, 4), 4), curve - h + f.of(10, 6), f)
    return _slab(w, y0, y1, flat, curve, f), hole.move(f.vc)


def A(f):
    w, foot, top, crotch = f.of(468, 542), f.of(135, 109), f.of(140, 108), f.of(206, 164)
    c, high = w / 2.0, f.cap
    legs = polygon((0, 0), (foot, 0), (c, high - crotch), (w - foot, 0), (w, 0), (c + top / 2.0, high),
                   (c - top / 2.0, high))
    hull = polygon((0, 0), (c - top / 2.0, high), (c + top / 2.0, high), (w, 0))
    low = f.of(126, 152)
    return legs | (box(foot * 0.5, low, w - foot * 0.5, low + f.hc * f.of(0.90, 0.94)) & hull)


def B(f):
    w, upper, half = f.of(428, 480), f.of(410, 456), f.hc * f.of(0.47, 0.48)
    middle = f.cap * 0.525
    top, top_hole = _bowl(f, upper, middle - half, f.cap, f.of(200, 250), f.of(150, 164))
    low, low_hole = _bowl(f, w, 0, middle + half, f.of(206, 254), f.of(168, 182))
    return (top | low) - top_hole - low_hole


def _round(f, w):
    o, v, h = f.over, f.vc * f.round, f.hc
    return oval(0, -o, w, f.cap + o, f.of(0.36, 0.28), f.level, f.upright), \
        oval(v, h - o, w - v, f.cap + o - h, f.of(0.43, 0.33), f.level, f.upright)


def C(f):
    w, cut = f.of(424, 490), f.of(196, 176)
    outer, inner = _round(f, w)
    return outer - inner - box(w * 0.5, cut, w + 50, f.cap - cut)


def D(f):
    w = f.of(438, 508)
    outer, hole = _bowl(f, w, 0, f.cap, f.of(196, 222), f.of(206, 262))
    return outer - hole


def E(f):
    w, v, h = f.of(352, 400), f.vc, f.hc
    low = f.cap * 0.52 - h / 2.0
    return box(0, 0, v, f.cap) | box(0, 0, w, h) | box(0, f.cap - h, w - 6, f.cap) \
        | box(0, low, w - f.of(32, 40), low + h * 0.96)


def F(f):
    w, v, h = f.of(340, 386), f.vc, f.hc
    low = f.cap * f.of(0.47, 0.475) - h / 2.0
    return box(0, 0, v, f.cap) | box(0, f.cap - h, w, f.cap) | box(0, low, w - f.of(28, 36), low + h * 0.96)


def G(f):
    w, h = f.of(436, 514), f.hc
    outer, inner = _round(f, w)
    bar = f.of(376, 372)
    return (outer - inner - box(w * 0.5, bar, w + 50, f.cap - f.of(196, 176))) \
        | box(w * 0.54, bar - h * 0.95, w - f.vc * 0.5, bar)


def H(f):
    w, v, h = f.of(442, 502), f.vc, f.hc
    low = f.cap * 0.515 - h / 2.0
    return box(0, 0, v, f.cap) | box(w - v, 0, w, f.cap) | box(0, low, w, low + h * 0.97)


def I(f):
    return box(0, 0, f.vc, f.cap)


def J(f):
    w, v, h, o = f.of(340, 368), f.vc, f.hc, f.over
    centre, cut = (w - v * 0.1) * 0.49, f.of(196, 176)
    path = Path().move(w, f.cap).line(w, f.of(182, 196)).rise(centre, -o, f.upright, f.level)
    path.fall(0, cut, f.level, f.upright).line(v * f.of(0.98, 1.0), cut)
    path.rise(centre, h - o, f.upright, f.level).fall(w - v, h + f.of(104, 126), f.level, f.upright)
    return path.line(w - v, f.cap).close().shape()


def K(f):
    w = f.of(450, 512)
    return box(0, 0, f.vc, f.cap) \
        | arms(f.vc, f.cap, w - f.of(16, 14), w, f.of(206, 224), f.of(62, 92), f.vc * f.of(0.98, 1.0))


def L(f):
    return box(0, 0, f.vc, f.cap) | box(0, 0, f.of(334, 380), f.hc)


def M(f):
    w, v, c = f.of(570, 640), f.vc * f.of(0.96, 0.98), f.of(285, 320)
    arm, foot = f.of(134, 112), f.of(96, 78)
    vee, crotch = f.of(150, 180), f.of(318, 312)
    slope = (c - arm) / (f.cap - crotch)
    shoulder = vee + (c - foot / 2.0 - v) / slope
    return box(0, 0, v, f.cap) | box(w - v, 0, w, f.cap) \
        | polygon((v - 10, shoulder), (v - 10, f.cap), (arm, f.cap), (c, crotch), (w - arm, f.cap), (w - v + 10, f.cap),
                  (w - v + 10, shoulder), (w - v, shoulder), (c + foot / 2.0, vee), (c - foot / 2.0, vee),
                  (v, shoulder))


def N(f):
    w, v, arm = f.of(454, 512), f.vc * f.of(0.96, 0.98), f.of(138, 114)
    return box(0, 0, v, f.cap) | box(w - v, 0, w, f.cap) | polygon((0, f.cap), (arm, f.cap), (w, 0), (w - arm, 0))


def O(f):
    outer, inner = _round(f, f.of(446, 552))
    return outer - inner


def P(f):
    w = f.of(416, 466)
    outer, hole = _bowl(f, w, f.cap * f.of(0.375, 0.385), f.cap, f.of(200, 240), f.of(170, 184))
    return (outer | box(0, 0, f.vc, f.cap)) - hole


def Q(f):
    """The tail is a plain bar. In the text face it reaches into the round; the
    heading face has no room there and would only show a splinter."""
    w = f.of(446, 552)
    thick, lean = f.of(118, 98), f.of(0.62, 0.80)
    x, low = w + f.of(6, -2), f.of(-82, -58)
    top = f.of(50, 166)
    far = x - lean * (top - low)
    return O(f) | polygon((x - thick, low), (far - thick, top), (far, top), (x, low))


def R(f):
    w, low = f.of(424, 482), f.cap * f.of(0.395, 0.405)
    outer, hole = _bowl(f, f.of(416, 466), low, f.cap, f.of(200, 240), f.of(160, 172))
    thick, top = f.of(132, 111), low + f.hc * 0.5
    start = f.of(168, 220)
    leg = polygon((start, top), (start + thick, top), (w + 8, 0), (w + 8 - thick, 0))
    return (outer | box(0, 0, f.vc, f.cap) | leg) - hole


def S(f):
    return ess(f, f.of(420, 472), f.cap, f.vc * f.of(0.99, 1.0), f.hc * f.of(0.99, 1.0), f.vc * f.of(0.98, 1.0),
               f.of(36, 29), f.of(9, 10), f.of(198, 172), f.of(22, 0))


def T(f):
    w, v = f.of(394, 460), f.vc
    return box(0, f.cap - f.hc, w, f.cap) | box((w - v) / 2.0, 0, (w + v) / 2.0, f.cap)


def U(f):
    w, v, h, o, c = f.of(438, 502), f.vc, f.hc, f.over, f.of(219, 251)
    path = Path().move(0, f.cap).line(0, f.of(206, 224)).rise(c, -o, f.upright, f.level)
    path.fall(w, f.of(206, 224), f.level, f.upright).line(w, f.cap).line(w - v, f.cap)
    path.line(w - v, f.of(216, 226)).rise(c, h - o, f.upright, f.level)
    return path.fall(v, f.of(216, 226), f.level, f.upright).line(v, f.cap).close().shape()


def V(f):
    return wedge(f.of(458, 532), f.cap, f.of(135, 109), f.of(138, 114), f.of(214, 172))


def W(f):
    half, arm = f.of(390, 448), f.of(120, 99)
    one = wedge(half, f.cap, arm, f.of(118, 100), f.of(232, 208))
    return one | one.move(half - arm)


def X(f):
    w, arm = f.of(458, 520), f.of(146, 120)
    return polygon((0, 0), (w - arm - 10, f.cap), (w - 10, f.cap), (arm, 0)) \
        | polygon((10, f.cap), (arm + 10, f.cap), (w, 0), (w - arm, 0))


def Y(f):
    w, v, arm = f.of(446, 516), f.vc, f.of(138, 111)
    c, join, crotch = w / 2.0, f.of(262, 272), f.of(414, 390)
    return polygon((0, f.cap), (arm, f.cap), (c, crotch), (w - arm, f.cap), (w, f.cap), (c + v / 2.0, join),
                   (c + v / 2.0, 0), (c - v / 2.0, 0), (c - v / 2.0, join))


def Z(f):
    w, h, arm = f.of(394, 462), f.hc, f.of(146, 121)
    return box(4, f.cap - h, w - 8, f.cap) | box(0, 0, w, h) \
        | polygon((0, h - 4), (0, h + 1), (w - 8 - arm, f.cap - h + 1), (w - 8, f.cap - h + 1), (w - 8, f.cap - h - 4),
                  (arm, h - 1), (arm, h - 4))


LETTERS = {letter.__name__: letter for letter in (A, B, C, D, E, F, G, H, I, J, K, L, M, N, O, P, Q, R, S, T, U, V, W,
                                                  X, Y, Z)}
