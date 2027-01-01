# SPDX-License-Identifier: GPL-2.0-or-later
"""Letters beyond the twenty-six: joined ones, crossed ones, and those of the
northern and western alphabets.
"""

import copy

import capitals as big
import signs
import small_letters as small
from outline import Path, box, oval, polygon


def _far(shape):
    return shape.bounds()[2]


def _sharp(f, w, upper, top, v, h, curve):
    """ß and its capital: a stem that turns over into two bowls, open below."""
    middle = top * f.of(0.515, 0.525)
    crown = upper * 0.50
    near, far = middle - h * 0.48, middle + h * 0.48
    stub, turn = v + f.of(50, 60), upper - v - f.of(42, 60)
    path = Path().move(0, 0).line(0, top - curve).rise(crown, top + f.over, f.upright, f.level)
    path.fall(upper, top - curve * 0.90, f.level, f.upright).line(upper, near + curve * 0.62)
    path.rise(turn, near, f.upright, f.level).line(stub, near).line(stub, far).line(turn, far)
    path.fall(upper - v, far + curve * 0.34, f.level, f.upright)
    path.line(upper - v, top + f.over - h - curve * 0.46)
    path.rise(crown, top + f.over - h, f.upright, f.level).fall(v, top + f.over - h - curve * 0.52, f.level, f.upright)
    stem = path.line(v, 0).close().shape()
    path = Path().move(stub, 0).line(w * 0.60, 0).fall(w, curve, f.level, f.upright)
    path.line(w, far - curve * 0.96).rise(turn, far, f.upright, f.level).line(stub, far).line(stub, near)
    path.line(turn, near).fall(w - v, near - curve * 0.50, f.level, f.upright).line(w - v, h + curve * 0.46)
    return stem | path.rise(w * 0.58, h, f.upright, f.level).line(stub, h).close().shape()


def sharp_s(f):
    return _sharp(f, f.of(424, 452), f.of(402, 426), f.up, f.v, f.h, f.of(160, 172))


def big_sharp_s(f):
    return _sharp(f, f.of(454, 512), f.of(428, 480), f.cap, f.vc, f.hc, f.of(166, 186))


def ae(f):
    one, edge = small.a(f), _far(small.a(f)) - f.v
    # The foot of the a would fill the corner that the e leaves round.
    one = one - box(edge, -40, edge + 400, f.of(92, 100)) - box(edge + 24, -60, edge + 400, f.of(150, 160))
    return one | small.e(f).move(edge + 3)


def oe(f):
    one = small.o(f)
    # A little less than a stem deep: edges that only touch are hard to tell apart.
    return one | small.e(f).move(_far(one) - f.v * f.round + 4)


def big_ae(f):
    x, high, foot = f.of(236, 268), f.cap, f.of(135, 109)
    bars = big.E(f).move(x)
    top = f.of(92, 74)
    leg = polygon((0, 0), (x - top, high), (x + 30, high), (x + 30, high - 60), (x, high - f.hc), (foot, 0))
    low = f.of(126, 152)
    slope = (x - top) / high
    return bars | leg | (box(0, low, x + 10, low + f.hc * f.of(0.90, 0.94))
                         - polygon((-50, 0), (foot * 0.5, 0), (foot * 0.5 + slope * 600, 600), (-50, 600)))


def big_oe(f):
    x = f.of(232, 300)
    w, v, h = x * 2.0, f.vc * f.round, f.hc
    straight = (f.of(0.36, 0.28), f.of(0.46, 0.33))
    left = oval(0, 0, w, f.cap, straight[0], f.level, f.upright) \
        - oval(v, h, w - v + f.of(30, 0), f.cap - h, straight[1], f.level, f.upright)
    left = left & box(-10, -50, x, f.cap + 50)
    return left | big.E(f).move(x)


def _crossed(f, letter, w, top, thick):
    """A stroke from the lower left to the upper right, over the edges."""
    out, over = f.of(18, 20), f.of(34, 36)
    return letter | polygon((-out, -over), (-out + thick * 1.1, -over), (w + out, top + over),
                            (w + out - thick * 1.1, top + over))


def oslash(f):
    return _crossed(f, small.o(f), f.of(422, 458), f.x, f.h * 0.72)


def big_oslash(f):
    return _crossed(f, big.O(f), f.of(446, 552), f.cap, f.hc * 0.74)


def dstroke(f):
    w, y = f.of(412, 446), f.x + f.of(66, 76)
    return small.d(f) | box(w - f.v - f.of(112, 128), y, w + f.of(40, 46), y + f.h * f.of(0.78, 0.84))


def eth(f):
    w, v, h = f.of(418, 454), f.v * f.round, f.h
    top = f.x * f.of(0.93, 0.92)
    body = oval(0, -f.over, w, top, f.of(0.12, 0.04), f.level, f.upright)
    path = Path().move(w, 235).line(w, 330)
    path.curve(w, 520, w * 0.72, f.of(652, 650), w * 0.34, f.up)
    path.line(w * 0.34 - f.of(40, 34), f.up - h)
    path.curve(w * 0.56, f.of(590, 612), w - v, f.of(470, 500), w - v, 300)
    body = body | path.line(w - v, 235).close().shape()
    bar = h * f.of(0.72, 0.78)
    cross = polygon((w * 0.18, f.of(540, 560)), (w * 0.18, f.of(540, 560) + bar), (w * 0.94, f.of(668, 690) + bar),
                    (w * 0.94, f.of(668, 690)))
    return (body | cross) - oval(v, h - f.over, w - v, top - h, f.of(0.16, 0.06), f.level, f.upright)


def big_eth(f):
    low = f.cap * 0.515 - f.hc / 2.0
    return big.D(f) | box(-f.of(46, 52), low, f.of(232, 262), low + f.hc * 0.92)


def thorn(f):
    w = f.of(412, 446)
    return box(0, f.down, f.v, f.up) | (small.p(f) & box(-10, f.down - 10, w + 10, f.x + 40))


def big_thorn(f):
    w = f.of(412, 466)
    low, high = f.cap * 0.175, f.cap * 0.815
    outer, hole = big._bowl(f, w, low, high, f.of(200, 240), f.of(166, 182))
    return (outer | box(0, 0, f.vc, f.cap)) - hole


def hstroke(f):
    y = f.x + f.of(66, 76)
    return small.h(f) | box(-f.of(40, 46), y, f.v + f.of(112, 128), y + f.h * f.of(0.78, 0.84))


def big_hstroke(f):
    w, y = f.of(442, 502), f.cap * 0.735
    return big.H(f) | box(-f.of(42, 48), y, w + f.of(42, 48), y + f.hc * 0.84)


def tstroke(f):
    y = f.of(236, 244)
    return small.t(f) | box(0, y, f.of(266, 272), y + f.h * f.of(0.78, 0.86))


def big_tstroke(f):
    w, y = f.of(394, 460), f.cap * 0.40
    return big.T(f) | box(w * 0.5 - f.of(140, 154), y, w * 0.5 + f.of(140, 154), y + f.hc * 0.88)


def _slashed(f, letter, v, y):
    """The stroke through a Polish l leans like an accent."""
    out, rise, thick = f.of(56, 62), f.of(52, 56), f.h * f.of(1.06, 1.12)
    return letter | polygon((-out, y - rise), (-out, y - rise + thick), (v + out, y + rise + thick),
                            (v + out, y + rise))


def lstroke(f):
    return _slashed(f, small.l(f), f.v, f.of(322, 330))


def big_lstroke(f):
    return _slashed(f, big.L(f), f.vc + f.of(18, 24), f.of(306, 312))


def eng(f):
    v, w = f.v, f.of(406, 428)
    hook = small.dotless_j(f) & box(-400, -400, 400, 40)
    return small.n(f) | hook.move(w - v)


def big_eng(f):
    v, w = f.vc, f.of(440, 500)
    heavy = copy.copy(f)
    heavy.v, heavy.h = f.vc, f.hc
    hook = (small.dotless_j(heavy) & box(-400, -400, 400, 60)).move(w - v)
    arch = small._arch(heavy, v, w, f.cap, v)
    return box(0, 0, v, f.cap) | arch | hook | box(w - v, 0, w, 60)


def kra(f):
    return small.k(f, f.x)


def long_s(f):
    shape = small._f(f)
    x = f.of(54, 56)
    return shape - box(x + f.v, 0, x + f.v + 200, f.x + 2) - box(-20, 0, x, f.x + 2)


def l_dot(f):
    shape = small.l(f)
    return shape + small.dot(f, f.v + f.of(50, 62), f.of(262, 270), f.dot * 0.92)


def big_l_dot(f):
    return big.L(f) + small.dot(f, f.vc + f.of(70, 92), f.of(310, 316), f.dot * 0.96)


def n_apostrophe(f):
    tick = signs.high_comma(f)
    return tick + small.n(f).move(_far(tick) + f.of(34, 46))


def ij(f):
    return small.i(f) + small.j(f).move(f.v + f.of(94, 130))


def big_ij(f):
    return big.I(f) + big.J(f).move(f.vc + f.of(60, 84))


def mu(f):
    return small.u(f) | box(0, f.down, f.v, f.x)


LETTERS = {"ß": sharp_s, "ẞ": big_sharp_s, "æ": ae, "œ": oe, "Æ": big_ae, "Œ": big_oe, "ø": oslash,
           "Ø": big_oslash, "đ": dstroke, "ð": eth, "Ð": big_eth, "Đ": big_eth, "þ": thorn, "Þ": big_thorn,
           "ħ": hstroke, "Ħ": big_hstroke, "ŧ": tstroke, "Ŧ": big_tstroke, "ł": lstroke, "Ł": big_lstroke,
           "ŋ": eng, "Ŋ": big_eng, "ĸ": kra, "ſ": long_s, "ŀ": l_dot, "Ŀ": big_l_dot, "ŉ": n_apostrophe,
           "ĳ": ij, "Ĳ": big_ij, "µ": mu, "ı": small.dotless_i, "ȷ": small.dotless_j}
