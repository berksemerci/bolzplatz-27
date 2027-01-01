# SPDX-License-Identifier: GPL-2.0-or-later
"""Points, brackets, money, sums, arrows and everything else that is neither a
letter nor a figure. Each function gives a shape with its ink from x = 0.
"""

import math

import capitals as big
import digits
import small_letters as small
from outline import Path, Shape, box, oval, polygon, stroke
from small_letters import dot


def _thick(f):
    """Strokes of signs: between the upright and the level ones of letters."""
    return f.of(96, 82)


def period(f):
    return dot(f, 0, 0, f.dot * f.of(1.0, 1.04))


def comma(f):
    d = f.dot * f.of(1.0, 1.04)
    c = d * 0.25
    return polygon((c, 0), (0, c), (0, d - c), (c, d), (d - c, d), (d, d - c), (d, d * 0.02), (d * 0.56, -d * 0.78),
                   (d * 0.10, -d * 0.78), (d * 0.38, 0))


def high_comma(f):
    d = f.dot * f.of(1.0, 1.04)
    return comma(f).move(0, f.up - d)


def high_comma_turned(f):
    d = f.dot * f.of(1.0, 1.04)
    return comma(f).turn(d, 0).move(0, f.up - d * 0.78)


def double(f, one):
    shape = one(f)
    return shape + shape.move(f.dot * f.of(1.0, 1.04) + f.of(34, 42))


def colon(f):
    return period(f) + period(f).move(0, f.x - f.dot * f.of(1.06, 1.14))


def colon_between_figures(f):
    """The same two dots around half the height of the figures: 3:2."""
    return colon(f).move(0, (f.cap - f.x) / 2.0)


def semicolon(f):
    return comma(f) + period(f).move(0, f.x - f.dot * f.of(1.06, 1.14))


def exclamation(f):
    v, d = f.vc * f.of(1.06, 1.10), f.dot * f.of(1.0, 1.04)
    low = f.of(208, 204)
    inset = (v - d) / 2.0
    return polygon((v * 0.11, low), (0, f.cap), (v, f.cap), (v * 0.89, low)) + dot(f, inset, 0, d)


def question(f):
    w, v, h, high = f.of(372, 402), f.vc, f.hc, f.cap + f.over
    c, cut, wide = w * 0.49, f.cap - f.of(200, 178), f.cap * 0.745
    left = w * 0.5 - v * 0.50
    low, d = f.of(208, 204), f.dot * f.of(1.0, 1.04)
    path = Path().move(0, cut).rise(c, high, f.upright, f.level).fall(w, wide + f.of(6, 0), f.level, f.upright)
    path.line(w, wide - f.of(10, 2))
    path.curve(w, f.of(408, 420), left + v, f.of(408, 396), left + v, f.of(262, 264)).line(left + v, low)
    path.line(left, low).line(left, f.of(270, 272))
    path.curve(left, f.of(430, 428), w - v, f.of(430, 446), w - v, wide - f.of(10, 6)).line(w - v, wide)
    path.rise(c, high - h, f.upright, f.level).fall(v, cut, f.level, f.upright)
    return path.close().shape() + dot(f, left + (v - d) / 2.0, 0, d)


def turned(f, one):
    """The Spanish signs hang below the line by as much as small letters do."""
    shape = one(f)
    left, _, right, _ = shape.bounds()
    return shape.turn(left + right, f.x)


def hyphen(f):
    y = f.of(212, 218)
    return box(0, y, f.of(196, 214), y + f.h)


def dash(f, length):
    y = f.of(216, 222)
    return box(0, y, length, y + f.h * f.of(0.90, 0.92))


def underscore(f):
    return box(0, -f.of(150, 140), f.of(440, 500), -f.of(150, 140) + f.h * 0.9)


def quote(f):
    v, top = f.of(104, 92), f.up
    return polygon((v * 0.16, top - f.of(250, 246)), (0, top), (v, top), (v * 0.84, top - f.of(250, 246)))


def double_quote(f):
    return quote(f) + quote(f).move(f.of(104, 92) + f.of(44, 54))


def parenthesis(f):
    """A bow without serif or swell, a little thinner than a letter."""
    w, v, h = 180, f.v * f.of(0.92, 0.94), f.h * 0.84
    top, low = f.up + 8, -f.of(112, 118)
    middle = (top + low) / 2.0
    x = w - h * 1.18
    path = Path().move(x, low).curve(x * 0.36, low + 130, 0, low + 262, 0, middle)
    path.curve(0, top - 262, x * 0.36, top - 130, x, top).line(w, top)
    path.curve(v + (w - v) * 0.34, top - 140, v, top - 266, v, middle)
    return path.curve(v, low + 266, v + (w - v) * 0.34, low + 140, w, low).close().shape()


def bracket(f):
    w, v, h = f.of(182, 178), f.v * f.of(0.92, 0.94), f.h * 0.84
    top, low = f.up + 8, -f.of(112, 118)
    return box(0, low, v, top) | box(0, low, w, low + h) | box(0, top - h, w, top)


def brace(f):
    v, h = f.v * f.of(0.86, 0.90), f.h * 0.84
    w, x = f.of(236, 232), 62
    top, low = f.up + 8, -f.of(112, 118)
    middle, half = (top + low) / 2.0, h * 0.5
    path = Path().move(w, top).line(w - 50, top).fall(x, top - f.of(116, 118), f.level, f.upright)
    path.line(x, middle + f.of(112, 104)).rise(0, middle + half, 0.5, 0.5).line(0, middle - half)
    path.fall(x, middle - f.of(112, 104), 0.5, 0.5).line(x, low + f.of(116, 118))
    path.rise(w - 50, low, f.upright, f.level).line(w, low).line(w, low + h).line(w - 40, low + h)
    path.fall(x + v, low + h + f.of(46, 58), f.level, f.upright).line(x + v, middle - f.of(88, 86))
    path.curve(x + v, middle - f.of(40, 36), x + v * 0.62, middle - 10, x + v * 0.40, middle)
    path.curve(x + v * 0.62, middle + 10, x + v, middle + f.of(40, 36), x + v, middle + f.of(88, 86))
    path.line(x + v, top - h - f.of(46, 58)).rise(w - 40, top - h, f.upright, f.level).line(w, top - h)
    return path.close().shape()


def slash(f):
    w, arm = f.of(310, 330), f.of(108, 92)
    return polygon((0, -f.of(70, 74)), (w - arm, f.up), (w, f.up), (arm, -f.of(70, 74)))


def bar(f):
    return box(0, -150, f.v * 0.84, f.up + 20)


def broken_bar(f):
    return bar(f) - box(-10, 250, 400, 360)


def _sum_middle(f):
    return f.cap / 2.0


def _sum_width(f):
    return f.of(364, 404)


def plus(f):
    w, t, c = _sum_width(f), _thick(f), _sum_middle(f)
    return box(0, c - t * 0.49, w, c + t * 0.49) | box((w - t) / 2.0, c - w / 2.0, (w + t) / 2.0, c + w / 2.0)


def minus(f):
    c, t = _sum_middle(f), _thick(f)
    return box(0, c - t * 0.49, _sum_width(f), c + t * 0.49)


def times(f):
    w, t, c = _sum_width(f) * 1.02, _thick(f), _sum_middle(f)
    one = box(-w / 2.0, -t / 2.0, w / 2.0, t / 2.0)
    shape = one.rotate(45) | one.rotate(-45)
    return shape.move(-shape.bounds()[0], c)


def divide(f):
    w, c, d = _sum_width(f), _sum_middle(f), f.dot * 0.94
    gap = f.of(66, 76) + _thick(f) / 2.0
    return minus(f) + dot(f, (w - d) / 2.0, c + gap, d) + dot(f, (w - d) / 2.0, c - gap - d, d)


def equal(f):
    return minus(f).move(0, f.of(86, 80)) + minus(f).move(0, -f.of(86, 80))


def not_equal(f):
    w, c = _sum_width(f), _sum_middle(f)
    return equal(f) | polygon((w * 0.18, c - 220), (w * 0.18 + 86, c - 220), (w * 0.82, c + 220),
                              (w * 0.82 - 86, c + 220))


def plus_minus(f):
    shape = plus(f).move(0, f.of(66, 62))
    low = shape.bounds()[1]
    return shape | box(0, low - f.of(146, 132), _sum_width(f), low - f.of(146, 132) + _thick(f) * 0.96)


def less(f):
    w, t, c, half = _sum_width(f), _thick(f) * 1.08, _sum_middle(f), f.of(190, 200)
    return polygon((0, c - t * 0.52), (0, c + t * 0.52), (w, c + half + t * 0.3), (w, c + half - t * 0.78),
                   (t * 1.25, c), (w, c - half + t * 0.78), (w, c - half - t * 0.3))


def greater(f):
    return less(f).mirror(_sum_width(f))


def less_equal(f):
    shape = less(f).move(0, f.of(64, 60))
    low = shape.bounds()[1]
    return shape | box(0, low - f.of(136, 124), _sum_width(f), low - f.of(136, 124) + _thick(f) * 0.96)


def greater_equal(f):
    return less_equal(f).mirror(_sum_width(f))


def about(f, lift=0.0):
    """The wave of ~."""
    w, t, c, rise = _sum_width(f), _thick(f), _sum_middle(f) + lift, f.of(34, 36)
    half = w / 2.0 - t * 0.12
    shape = stroke([(-half, c - rise * 1.5), (-half * 0.84, c + rise * 1.5), (-half * 0.42, c + rise * 1.3), (0, c),
                    (half * 0.42, c - rise * 1.3), (half * 0.84, c - rise * 1.5), (half, c + rise * 1.5)], t, t)
    return shape.move(-shape.bounds()[0])


def almost_equal(f):
    return about(f, f.of(84, 78)) + about(f, -f.of(84, 78))


def logical_not(f):
    w, t, c = _sum_width(f), _thick(f), _sum_middle(f)
    return box(0, c, w, c + t) | box(w - t, c - 130, w, c + t)


def caret(f):
    w, arm = f.of(330, 350), f.of(106, 88)
    top, low, c = f.cap, f.cap - f.of(290, 300), f.of(165, 175)
    return polygon((0, low), (c - arm * 0.5, top), (c + arm * 0.5, top), (w, low), (w - arm, low),
                   (c, top - f.of(130, 110)), (arm, low))


def asterisk(f):
    """Three bars through one point, as on an old shirt press."""
    t, r, c = f.of(84, 70), f.of(160, 158), f.cap - f.of(158, 156)
    shape = Shape()
    for turn in (0, 60, 120):
        shape = shape | box(-t / 2.0, -r, t / 2.0, r).rotate(turn)
    return shape.move(-shape.bounds()[0], c)


def number_sign(f):
    w, t, h = f.of(448, 520), f.of(88, 76), f.of(82, 72)
    high, side, level = f.cap, f.of(84, 104), f.of(178, 184)
    shape = box(side, 0, side + t, high) | box(w - side - t, 0, w - side, high)
    shape = shape | box(0, level, w, level + h) | box(0, high - level - h, w, high - level)
    shape = shape.lean(0.10)
    return shape.move(-shape.bounds()[0])


def _small_figure(f, figure, scale, weight=0.80):
    """A figure shrunk without its strokes becoming thin."""
    return figure(f.small(scale, weight)).scale(scale)


def percent(f):
    # Wider than a shrunk nought, which would close up.
    s = 0.56
    ring = digits.zero(f.small(0.64, f.of(0.66, 0.76))).scale(0.64, s)
    w = ring.bounds()[2]
    gap, arm = f.of(64, 74), f.of(92, 78)
    far = w * 2.0 + gap + f.of(64, 90)
    low = far * 0.5 - f.of(150, 168)
    line = polygon((low, 0), (low + arm, 0), (far - low, f.cap), (far - low - arm, f.cap))
    return ring.move(0, f.cap * (1.0 - s)) + line + ring.move(far - w, 0)


def ampersand(f):
    v, h = f.vc * f.of(0.96, 0.98), f.hc * f.of(1.0, 1.02)
    w, o = f.of(500, 560), f.over
    low, high = -o + h / 2.0, f.cap + o - h / 2.0
    left, loop_left, loop_right = v / 2.0, f.of(112, 122), f.of(330, 366)
    c, lc = f.of(196, 222), (loop_left + loop_right) / 2.0
    end, arm = w - f.of(66, 62), 322
    return stroke([(w - f.of(40, 34), -40), (w - f.of(150, 180), 150),
                   (loop_left + f.of(40, 60), 380), (loop_left + f.of(12, 14), f.cap * 0.68),
                   (loop_left - f.of(18, 20), f.cap * 0.80), (loop_left + 4, high), (lc, high),
                   (loop_right, high), (loop_right + 6, f.cap * 0.80), (loop_right - f.of(24, 26), f.cap * 0.70),
                   (loop_right - f.of(70, 90), f.cap * 0.57), (left, f.of(372, 380)), (left, f.of(190, 200)),
                   (left, f.of(80, 84)), (c - f.of(76, 86), low), (c, low),
                   (c + f.of(130, 140), low), (end, 150), (end, arm)], v, h) & box(-50, -o, 900, 900)


def at(f):
    w, t, h = f.of(690, 760), f.of(74, 66), f.of(66, 60)
    top, low = f.cap, -f.of(120, 124)
    ring = oval(0, low, w, top, 0.10, f.level, f.upright) - oval(t, low + h, w - t, top - h, 0.12, f.level, f.upright)
    ring = ring - box(w * 0.60, low - 10, w + 10, f.of(120, 116))
    s = f.small(0.74, f.of(0.74, 0.80))
    inner = small.q(s).scale(0.74)
    left, _, right, _ = inner.bounds()
    x, y = w * 0.49 - (right - left) / 2.0, f.of(118, 116)
    inner = (inner - box(right - s.v * 0.74 - 1, -400, right + 1, 0)).move(x, y)
    edge = x + right
    foot = box(edge - t, y, w - t * 0.5, y + h)
    side = box(w - t, y, w, 330)
    return ring | inner | foot | side


def section(f):
    """A ring between two hooks, each of which shares a stroke with it."""
    w, v, h = f.of(354, 380), f.v * f.of(0.88, 0.92), f.h * f.of(0.80, 0.86)
    high, low = f.of(376, 380), f.of(150, 146)

    def ring(y0, y1):
        return oval(0, y0, w, y1, 0.06, f.level, f.upright) - oval(v, y0 + h, w - v, y1 - h, 0.10, f.level, f.upright)

    upper = ring(high - h, f.up + 4) - box(w * 0.5, high - h - 20, w + 50, f.up - f.of(136, 124))
    lower = ring(-f.of(118, 122), low + h) - box(-50, f.of(22, 6), w * 0.5, low + h + 20)
    return upper | ring(low, high) | lower


def pilcrow(f):
    w, v = f.of(440, 470), f.v * 0.86
    low = 330
    head = Path().move(w, f.cap).line(f.of(200, 210), f.cap).fall(0, (f.cap + low) / 2.0, f.level, f.upright)
    head = head.rise(f.of(200, 210), low, f.upright, f.level).line(w - v, low).line(w - v, f.cap - 1).close().shape()
    second = w - v - f.of(44, 50)
    return head | box(w - v, -80, w, f.cap) | box(second - v, -80, second, f.cap)


def degree(f):
    size, v, h = f.of(246, 236), f.of(72, 62), f.of(64, 58)
    low = f.cap + f.over - size
    return oval(0, low, size, low + size, 0, 0.58, 0.58) \
        - oval(v, low + h, size - v, low + size - h, 0, 0.57, 0.57)


def bullet(f):
    size = f.of(214, 196)
    return dot(f, 0, f.of(355, 300) - size / 2.0, size)


def middle_dot(f):
    return dot(f, 0, f.of(300, 268) - f.dot / 2.0)


def ellipsis(f):
    step = f.dot + f.of(64, 86)
    return period(f) + period(f).move(step) + period(f).move(step * 2.0)


def angle_quote(f):
    w, arm, half, c = 190, f.of(116, 96), f.of(168, 166), f.of(262, 268)
    return polygon((0, c), (w - arm, c + half), (w, c + half), (arm, c), (w, c - half), (w - arm, c - half))


def double_angle_quote(f):
    return angle_quote(f) + angle_quote(f).move(172)


def _barred(f, shape, y, gap, left, right):
    h = f.of(70, 60)
    return shape | box(left, y, right, y + h) | box(left, y + h + gap, right, y + h * 2.0 + gap)


def euro(f):
    """As wide as a figure: sums stand in tables."""
    w, v, h, o = f.of(392, 440), f.vc * f.of(0.96, 0.98), f.hc * 0.96, f.over
    x, cut = f.of(52, 58), f.of(182, 160)
    ring = oval(x, -o, w + f.of(26, 22), f.cap + o, f.of(0.34, 0.20), f.level, f.upright) \
        - oval(x + v, h - o, w + f.of(26, 22) - v, f.cap + o - h, f.of(0.42, 0.24), f.level, f.upright)
    ring = ring - box(x + w * 0.5, cut, w + 90, f.cap - cut)
    t, gap = f.of(70, 62), f.of(52, 56)
    low, far = f.cap / 2.0 - t - gap / 2.0, w - f.of(96, 104)
    return ring | box(0, low, far - 14, low + t) | box(0, low + t + gap, far, low + 2.0 * t + gap)


def pound(f):
    w, v, h, high = f.of(404, 448), f.vc, f.hc, f.cap + f.over
    x, cut = f.of(64, 70), f.cap - f.of(186, 164)
    path = Path().move(x, 0).line(x, high - f.of(190, 214)).rise(f.of(240, 268), high, f.upright, f.level)
    path.fall(w - 6, cut, f.level, f.upright).line(w - 6 - v, cut).rise(f.of(238, 264), high - h, f.upright, f.level)
    path.fall(x + v, high - h - f.of(104, 136), f.level, f.upright).line(x + v, 0)
    low = f.of(292, 296)
    return path.close().shape() | box(0, 0, w, h) | box(0, low, w - f.of(96, 108), low + h * 0.88)


def yen(f):
    w = f.of(446, 516) * f.of(0.95, 0.90)
    shape = big.Y(f)
    wide = shape.bounds()[2]
    shape = shape.scale(w / wide, 1.0)
    return _barred(f, shape, f.of(108, 118), f.of(46, 48), w * 0.5 - f.of(172, 186), w * 0.5 + f.of(172, 186))


def dollar(f):
    shape = big.S(f).scale(0.95, 1.0)
    t, c, out = f.of(84, 72), shape.bounds()[2] / 2.0, 84
    return shape | box(c - t / 2.0, f.cap - 30, c + t / 2.0, f.cap + out) | box(c - t / 2.0, -out, c + t / 2.0, 30)


def cent(f):
    shape = small.c(f)
    t, c, out = f.of(80, 70), f.of(200, 212), 92
    return shape | box(c - t / 2.0, f.x - 20, c + t / 2.0, f.x + out) | box(c - t / 2.0, -out, c + t / 2.0, 20)


def currency(f):
    size, v = f.of(330, 340), f.of(84, 72)
    low = f.cap / 2.0 - size / 2.0
    ring = oval(0, low, size, low + size, 0, 0.6, 0.6)
    hole = oval(v, low + v, size - v, low + size - v, 0, 0.6, 0.6)
    c, r, t = complex(size / 2.0, f.cap / 2.0), f.of(262, 264), f.of(78, 66)
    for turn in (45, 135):
        ring = ring | box(c.real - r, c.imag - t / 2.0, c.real + r, c.imag + t / 2.0).rotate(turn, c.real, c.imag)
    shape = ring - hole
    return shape.move(-shape.bounds()[0])


def _stamped(f, letter, scale):
    """A capital in a ring, for © and ®."""
    size, t = f.of(700, 730), f.of(62, 56)
    low = f.cap / 2.0 - size / 2.0
    ring = oval(0, low, size, low + size, 0, 0.57, 0.57) - oval(t, low + t, size - t, low + size - t, 0, 0.57, 0.57)
    inner = letter(f.small(scale, f.of(0.66, 0.74))).scale(scale)
    left, bottom, right, top = inner.bounds()
    return ring + inner.move((size - left - right) / 2.0, f.cap / 2.0 - (bottom + top) / 2.0)


def copyright_sign(f):
    return _stamped(f, big.C, 0.56)


def registered(f):
    return _stamped(f, big.R, 0.54)


def trade_mark(f):
    s = f.small(0.50, f.of(0.62, 0.68))
    one = big.T(s).scale(0.50)
    two = big.M(s).scale(0.50).move(one.bounds()[2] + f.of(28, 36))
    return (one + two).move(0, f.cap * 0.50)


def numero(f):
    one = big.N(f)
    ring = small.o(f.small(0.66, f.of(0.80, 0.86))).scale(0.66)
    x, low = one.bounds()[2] + f.of(58, 68), f.cap - f.x * 0.66 - 6
    w = ring.bounds()[2]
    return one + ring.move(x, low) + box(x + 8, low - f.of(128, 122), x + w - 8, low - f.of(128, 122) + f.h * 0.84)


def ordinal(f, letter):
    shape = letter(f.small(0.62, f.of(0.74, 0.80))).scale(0.62)
    low = f.cap - f.x * 0.62 - 4
    w = shape.bounds()[2]
    return shape.move(0, low) + box(4, low - f.of(112, 108), w - 4, low - f.of(112, 108) + f.h * 0.76)


def raised(f, figure):
    shape = _small_figure(f, figure, 0.60, f.of(0.68, 0.74))
    return shape.move(-shape.bounds()[0], f.cap * 0.40)


def fraction(f, upper, lower):
    s, weight = 0.56, f.of(0.66, 0.72)
    one, two = _small_figure(f, upper, s, weight), _small_figure(f, lower, s, weight)
    one, two = one.move(-one.bounds()[0]), two.move(-two.bounds()[0])
    arm, lean, gap = f.of(74, 64), f.of(230, 250), f.of(34, 40)
    x = one.bounds()[2] + gap - f.of(112, 120)
    line = polygon((x, 0), (x + arm, 0), (x + arm + lean, f.cap), (x + lean, f.cap))
    # The lower figure moves in under the line until the room is even.
    return one.move(0, f.cap * (1.0 - s)) + line + two.move(x + arm + gap + f.of(54, 60))


def _three_quarters(f):
    return fraction(f, digits.three, digits.four)


def arrow(f):
    """To the right; the others are turns of it."""
    w, t, c, r = f.of(560, 600), _thick(f) * 1.04, f.cap / 2.0, f.of(206, 204)
    return box(0, c - t / 2.0, w - t * 0.7, c + t / 2.0) | _head(w, c, r, t)


def _head(w, c, r, t):
    """A point made of two bars with flat ends."""
    a = t * math.sqrt(2.0)
    return polygon((w, c), (w - r, c + r), (w - r - a, c + r), (w - a, c), (w - r - a, c - r), (w - r, c - r))


def arrow_left(f):
    return arrow(f).mirror(f.of(560, 600))


def arrow_up(f):
    shape = arrow(f).rotate(90)
    left, low, _, high = shape.bounds()
    return shape.move(-left, f.cap / 2.0 - (low + high) / 2.0)


def arrow_down(f):
    return arrow_up(f).flip(f.cap)


def arrow_both(f):
    w, t, c, r = f.of(860, 840), _thick(f) * 1.04, f.cap / 2.0, f.of(184, 190)
    return box(t * 0.7, c - t / 2.0, w - t * 0.7, c + t / 2.0) | _head(w, c, r, t) | _head(w, c, r, t).mirror(w)


def arrow_up_down(f):
    shape = arrow_both(f).rotate(90)
    left, low, _, high = shape.bounds()
    return shape.move(-left, f.cap / 2.0 - (low + high) / 2.0)


def arrows_swap(f):
    w, t, c, r, apart = f.of(600, 640), _thick(f) * 0.88, f.cap / 2.0, 138, f.of(182, 178)
    one = box(0, c - t / 2.0, w - t * 0.7, c + t / 2.0) | _head(w, c, r, t)
    return one.move(0, apart) + one.mirror(w).move(0, -apart)


def triangle(f):
    """Points up."""
    w, high = f.of(560, 580), f.of(500, 510)
    return polygon((0, 0), (w / 2.0, high), (w, 0)).move(0, (f.cap - high) / 2.0)


def triangle_down(f):
    return triangle(f).flip(f.cap)


def triangle_right(f):
    shape = triangle(f).rotate(-90)
    left, low, _, high = shape.bounds()
    return shape.move(-left, f.cap / 2.0 - (low + high) / 2.0)


def triangle_left(f):
    shape = triangle_right(f)
    return shape.mirror(shape.bounds()[2])


def check(f):
    t, low, c = _thick(f) * 1.16, f.of(60, 70), f.of(210, 214)
    a = t * math.sqrt(2.0)
    left, right = f.of(166, 170), f.of(400, 420)
    return polygon((c, low), (c - left, low + left), (c - left + a / 2.0, low + left + a / 2.0), (c, low + a),
                   (c + right - a / 2.0, low + right + a / 2.0), (c + right, low + right)).move(left - c)


def cross(f):
    t, r, c = _thick(f) * 1.12, f.of(300, 306), f.cap / 2.0
    one = box(-r, -t / 2.0, r, t / 2.0)
    shape = one.rotate(45) | one.rotate(-45)
    return shape.move(-shape.bounds()[0], c)


def dagger(f):
    w, t = f.of(330, 350), f.v * 0.94
    return box((w - t) / 2.0, -80, (w + t) / 2.0, f.cap) | box(0, f.of(440, 450), w, f.of(440, 450) + f.h)


def double_dagger(f):
    w = f.of(330, 350)
    return dagger(f) | box(0, f.of(120, 126), w, f.of(120, 126) + f.h)


SIGNS = {
    ".": period, ",": comma, ":": colon, ";": semicolon, "!": exclamation, "?": question,
    "¡": lambda f: turned(f, exclamation), "¿": lambda f: turned(f, question),
    "-": hyphen, "‐": hyphen, "‑": hyphen, "\u00ad": hyphen, "–": lambda f: dash(f, f.of(400, 440)),
    "—": lambda f: dash(f, f.of(720, 780)), "―": lambda f: dash(f, f.of(720, 780)), "_": underscore,
    "'": quote, '"': double_quote, "‘": high_comma_turned, "’": high_comma, "‚": comma,
    "“": lambda f: double(f, high_comma_turned), "”": lambda f: double(f, high_comma), "„": lambda f: double(f, comma),
    "(": parenthesis, ")": lambda f: parenthesis(f).mirror(180),
    "[": bracket, "]": lambda f: bracket(f).mirror(f.of(182, 178)),
    "{": brace, "}": lambda f: brace(f).mirror(f.of(236, 232)),
    "/": slash, "\\": lambda f: slash(f).mirror(f.of(310, 330)), "|": bar, "¦": broken_bar,
    "+": plus, "−": minus, "×": times, "÷": divide, "=": equal, "≠": not_equal, "±": plus_minus,
    "<": less, ">": greater, "≤": less_equal, "≥": greater_equal, "~": about, "≈": almost_equal, "¬": logical_not,
    "^": caret, "*": asterisk, "#": number_sign, "%": percent, "&": ampersand, "@": at, "§": section, "¶": pilcrow,
    "°": degree, "•": bullet, "·": middle_dot, "…": ellipsis,
    "‹": angle_quote, "›": lambda f: angle_quote(f).mirror(190),
    "«": double_angle_quote, "»": lambda f: double_angle_quote(f).mirror(362),
    "€": euro, "£": pound, "¥": yen, "$": dollar, "¢": cent, "¤": currency,
    "©": copyright_sign, "®": registered, "™": trade_mark, "№": numero,
    "ª": lambda f: ordinal(f, small.a), "º": lambda f: ordinal(f, small.o),
    "¹": lambda f: raised(f, digits.one), "²": lambda f: raised(f, digits.two), "³": lambda f: raised(f, digits.three),
    "½": lambda f: fraction(f, digits.one, digits.two), "¼": lambda f: fraction(f, digits.one, digits.four),
    "¾": _three_quarters,
    "→": arrow, "←": arrow_left, "↑": arrow_up, "↓": arrow_down, "↔": arrow_both, "↕": arrow_up_down, "⇄": arrows_swap,
    "▲": triangle, "▼": triangle_down, "▶": triangle_right, "◀": triangle_left, "✓": check, "✗": cross,
    "†": dagger, "‡": double_dagger,
}
