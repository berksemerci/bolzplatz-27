# SPDX-License-Identifier: GPL-2.0-or-later
"""The figures. All are as wide as each other together with the room at their
sides, so that they stand below one another in a table.
"""

from outline import Path, box, oval, polygon


def width(f):
    """The ink of a broad figure such as 0."""
    return f.of(396, 436)


def advance(f):
    return f.of(468, 532)


def _heights(f):
    return f.cap + f.over, -f.over, f.vc * f.of(0.98, 1.0), f.hc * f.of(0.98, 1.0)


def zero(f):
    """Narrower than an O, with straighter sides."""
    w, (high, low, v, h) = f.of(388, 430), _heights(f)
    return oval(0, low, w, high, f.of(0.42, 0.34), f.level, f.upright) \
        - oval(v, low + h, w - v, high - h, f.of(0.48, 0.40), f.level, f.upright)


def one(f):
    v, top = f.vc, f.cap
    x = f.of(156, 176)
    drop = f.of(146, 142)
    flag = polygon((0, top - drop - f.of(108, 84)), (0, top - drop + 6), (x + v * 0.3, top), (x + v, top),
                   (x + v, top - f.of(100, 84)), (x + 10, top - f.of(112, 96)))
    return flag | box(x, 0, x + v, top)


def two(f):
    w, (high, low, v, h) = width(f), _heights(f)
    edge, c, cut = w - f.of(6, 10), w * 0.49, f.cap - f.of(200, 178)
    wide = f.cap * 0.735
    arm = f.of(152, 125)
    path = Path().move(f.of(4, 6), cut).rise(c, high, f.upright, f.level)
    path.fall(edge, wide + f.of(20, 0), f.level, f.upright).line(edge, wide - f.of(6, 0))
    path.curve(edge, wide - f.of(120, 130), edge - f.of(62, 84), f.cap * f.of(0.47, 0.45), arm, h)
    path.line(w, h).line(w, 0).line(0, 0).line(0, h + f.of(4, 0))
    path.curve(edge - v - f.of(64, 92), f.cap * f.of(0.47, 0.46), edge - v, wide - f.of(112, 116),
               edge - v, wide - f.of(2, 4))
    path.line(edge - v, wide + f.of(8, 0)).rise(c, high - h, f.upright, f.level)
    return path.fall(f.of(4, 6) + v, cut, f.level, f.upright).close().shape()


def _bend(f, left, right, outer, inner, cut, stub, v, h, flat, sign, middle):
    """Half a 3: from the open end round to the bar in the middle. `sign` is 1
    for the upper half and -1 for the lower one."""
    near, far = middle - sign * h * 0.5, middle + sign * h * 0.5
    c = (left + right) / 2.0
    path = Path().move(left, cut).rise(c, outer, f.upright, f.level)
    level = abs(outer - near)
    path.fall(right, outer - sign * level * 0.42, f.level, f.upright).line(right, near + sign * level * 0.40)
    path.rise(flat, near, f.upright, f.level).line(stub, near).line(stub, far).line(flat, far)
    path.fall(right - v, far + sign * (level - 2 * h) * 0.44, f.level, f.upright)
    path.line(right - v, inner - sign * (level - 2 * h) * 0.46)
    return path.rise(c, inner, f.upright, f.level).fall(left + v, cut, f.level, f.upright).close().shape()


def three(f):
    w, (high, low, v, h) = width(f), _heights(f)
    middle = f.cap * 0.523
    upper = _bend(f, f.of(8, 12), w - f.of(14, 20), high, high - h, f.cap - f.of(196, 172), f.of(122, 130), v, h,
                  w * 0.50, 1, middle)
    lower = _bend(f, 0, w, low, low + h, f.of(196, 172), f.of(122, 130), v, h, w * 0.50, -1, middle)
    return upper | lower


def four(f):
    w, v, h = f.of(414, 462), f.vc, f.hc
    right, low = w - f.of(52, 72), f.of(128, 138)
    x = right - v
    left = x + v * 0.98 - f.of(146, 116)
    # The long side of the hole runs beside the long side of the letter.
    arm = f.of(130, 110)
    bar = low + h * 0.97
    slope = left / (f.cap - bar - f.of(6, 4))
    hole = polygon((arm, bar), (x, bar), (x, bar + (x - arm) / slope))
    return (polygon((0, low), (0, bar + f.of(6, 4)), (left, f.cap), (right, f.cap), (right, low))
            | box(0, low, w, bar) | box(x, 0, right, f.cap)) - hole


def five(f):
    w, (high, low, v, h) = width(f), _heights(f)
    x, top = f.of(22, 30), f.of(458, 450)
    seat = f.of(298, 296)
    stem = v * f.of(0.95, 0.96)
    edge, c = x + stem, w * 0.50
    crown, inner = f.of(216, 244), f.of(212, 240)
    notch, join = top - f.of(56, 60), seat + f.of(14, 10)
    path = Path().move(edge - 20, notch).line(edge, notch)
    path.curve(edge + (crown - edge) * 0.24, notch + (top - notch) * 0.72, crown - (crown - edge) * 0.52, top,
               crown, top)
    path.fall(w, top - f.of(182, 196), f.level, f.upright).line(w, f.of(178, 196)).rise(c, low, f.upright, f.level)
    path.fall(0, f.of(184, 164), f.level, f.upright).line(v, f.of(184, 164)).rise(c, low + h, f.upright, f.level)
    path.fall(w - v, low + h + f.of(104, 118), f.level, f.upright).line(w - v, top - h - f.of(104, 118))
    path.rise(inner, top - h, f.upright, f.level)
    path.curve(inner - (inner - edge) * 0.56, top - h, edge + (inner - edge) * 0.08, join + (top - h - join) * 0.62,
               edge, join)
    bowl = path.line(edge, seat).line(edge - 20, seat).close().shape()
    return bowl | box(x, seat, edge, f.cap) | box(x, f.cap - f.hc, w - f.of(20, 26), f.cap)


def six(f):
    w, (high, low, v, h) = width(f), _heights(f)
    c, cut, top = w * 0.50, f.cap - f.of(190, 166), f.of(436, 438)
    wide = f.of(206, 226)
    crown = f.of(216, 242)
    notch = top - f.of(56, 62)
    path = Path().move(w - f.of(8, 12), cut).rise(c, high, f.upright, f.level)
    path.fall(0, high - f.of(210, 244), f.level, f.upright).line(0, wide).rise(c, low, f.upright, f.level)
    path.fall(w, low + f.of(190, 206), f.level, f.upright).line(w, top - f.of(184, 196))
    path.rise(crown, top, f.upright, f.level)
    path.curve(crown - (crown - v) * 0.50, top, v + (crown - v) * 0.20, notch + (top - notch) * 0.66, v, notch)
    path.line(v, high - h - f.of(122, 168)).rise(c, high - h, f.upright, f.level)
    body = path.fall(w - f.of(8, 12) - v, cut, f.level, f.upright).close().shape()
    return body - oval(v, low + h, w - v, top - h, f.of(0.22, 0.14), f.level, f.upright)


def seven(f):
    w, h, arm = f.of(386, 426), f.hc, f.of(136, 112)
    foot = f.of(84, 98)
    return polygon((0, f.cap), (w, f.cap), (w, f.cap - h * f.of(0.92, 0.90)), (foot + arm, 0), (foot, 0),
                   (w - arm - f.of(4, 2), f.cap - h), (0, f.cap - h))


def eight(f):
    w, (high, low, v, h) = width(f), _heights(f)
    inset, middle, half = f.of(13, 16), f.cap * 0.528, h * 0.48
    upper = (inset, middle - half, w - inset, high)
    lower = (0, low, w, middle + half)
    shape = oval(*upper, f.of(0.12, 0.06), f.level, f.upright) | oval(*lower, f.of(0.16, 0.10), f.level, f.upright)
    for (x0, y0, x1, y1), straight in ((upper, f.of(0.12, 0.06)), (lower, f.of(0.18, 0.12))):
        shape = shape - oval(x0 + v, y0 + h, x1 - v, y1 - h, straight, f.level, f.upright)
    return shape


def nine(f):
    return six(f).turn(width(f), f.cap)


FIGURES = {"zero": zero, "one": one, "two": two, "three": three, "four": four, "five": five, "six": six,
           "seven": seven, "eight": eight, "nine": nine}
