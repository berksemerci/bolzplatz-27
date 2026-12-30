# SPDX-License-Identifier: GPL-2.0-or-later
"""Sculpts and paints the head all faces start from: a man in his middle
twenties with everything as it is on average. What makes a face somebody's own
comes on top of it: `traits.py` bends the shape, and the shader of the game
mixes brows, beard, freckles and lines.

Heights in here are counted from the middle of the head, `MIDDLE`; the face
looks along +z. The sizes are those of grown men: 15 cm from ear to ear, 6.5
between the eyes, 3.7 across the nose, 5.1 across the mouth.

Paint is relative to the tone of the skin, which the game chooses: a colour of
(1, 1, 1) is the bare tone, and lips are the tone with less green and blue."""
import numpy as np

from fields import (F32, Field, capsule, ellipsoid, noise, smax, smoothstep, tube, turn, unit)

MIDDLE = 1.645
EYE = np.array([0.0312, 0.0040, 0.0628])
EYE_RADIUS = 0.0125
## Half the width of the opening of an eye.
EYE_WIDTH = 0.0146
UP = np.array([0, MIDDLE, 0])

## Sections of the face from the crown to the chin: height, half width, depth
## in front (without the nose), how square the section is.
FACE = np.array([
    [.120, .0150, .0150, 2.0], [.105, .0385, .0430, 2.1], [.090, .0535, .0615, 2.2],
    [.075, .0620, .0725, 2.25], [.055, .0664, .0795, 2.3], [.035, .0676, .0824, 2.35],
    [.020, .0668, .0830, 2.4], [.005, .0676, .0818, 2.35], [-.012, .0686, .0836, 2.3],
    [-.030, .0658, .0858, 2.25], [-.045, .0625, .0874, 2.2], [-.058, .0592, .0874, 2.2],
    [-.075, .0544, .0848, 2.2], [-.092, .0470, .0842, 2.3], [-.106, .0400, .0812, 2.35],
    [-.127, .0250, .0750, 2.0]])


def _section(column, y):
    """One column of FACE at any height, on a smooth curve."""
    t, v = FACE[::-1, 0], FACE[::-1, column]
    m = np.gradient(v, t)
    i = np.clip(np.searchsorted(t, y) - 1, 0, len(t) - 2)
    h = t[i + 1] - t[i]
    u = np.clip((y - t[i]) / h, 0, 1)
    return ((2 * u ** 3 - 3 * u ** 2 + 1) * v[i] + (u ** 3 - 2 * u ** 2 + u) * h * m[i]
            + (-2 * u ** 3 + 3 * u ** 2) * v[i + 1] + (u ** 3 - u ** 2) * h * m[i + 1])


def _mix(c, colour, share):
    return c + (np.asarray(colour) - c) * np.clip(share, 0, 1)[:, None]


def lids(x):
    """The upper and the lower edge of the opening of an eye; x and the result
    are counted from the middle of the eye. At rest the upper lid covers the
    top of the iris and the lower one touches its bottom."""
    u = np.clip(x / EYE_WIDTH, -1, 1)
    base = .0009 * u
    v = np.clip(1 - np.abs(u + .16 * (1 - u * u)) ** 2.1, 0, 1)
    w = np.clip(1 - np.abs(u - .22 * (1 - u * u)) ** 2.1, 0, 1)
    return base + .0050 * v ** .72, base - .0050 * w ** .85


def brow_line(u):
    """Height of an eyebrow from its inner (0) to its outer end (1)."""
    return (.0196 + .0016 * (1 - np.clip(u / .4, 0, 1)) ** 2
            + .0036 * np.sin(np.clip(u / .68, 0, 1) * 1.45)
            - .0052 * np.clip((u - .62) / .38, 0, 1) ** 1.5)


def brow_width(u):
    """Half the height of a brow as thick as one can be."""
    return np.interp(u, [0, .12, .55, 1], [.0036, .0050, .0040, .0012])


BROW_FROM, BROW_LENGTH = .0115, .0375


class Head:
    """The head: `field` is its shape, `bare` that of the head without ears,
    for the hair. With `age` it gets the lines of an old man."""

    def __init__(self, cell=.0009, age=0.0):
        self.age = age
        self.field = None
        self.bare = None
        self.sculpt(cell)

    def _face(self, x, y, z):
        """The mass of the face as a stack of sections."""
        y = y - MIDDLE
        w, front, square = (_section(i, y) for i in (1, 2, 3))
        depth = np.where(z > 0, front, .068)
        e = np.where(z > 0, square, 2.0)
        r = (np.abs(x / w) ** e + np.abs(z / depth) ** e + 1e-9) ** (1 / e)
        away = np.sqrt(x * x + z * z) + 1e-6
        # Above the brow it runs out into the round of the skull.
        return smax((r - 1) * away / np.maximum(r, .2), y - .072, .050)

    def front(self, x, y):
        """How far forward the skin is at a place on the face."""
        z = np.linspace(.125, .0, 260)
        q = np.stack([np.full(260, abs(x)), np.full(260, y + MIDDLE), z], 1)
        d = self.field.at(q)
        i = int(np.argmax(d < 0))
        if i == 0:
            return float(z[np.argmin(d)])
        return float(z[i - 1] + (z[i] - z[i - 1]) * d[i - 1] / (d[i - 1] - d[i]))

    def sculpt(self, cell):
        g = self.field = Field([0, 1.36, -.125], [.1, 1.785, .13], cell, True)

        def at(q):
            return [q[0], q[1] + MIDDLE, *q[2:]]

        def lump(c, r, k, rotation=None, margin=.02):
            g.add(ellipsoid(at(c), r, rotation), k, margin)

        def dig(c, r, k, rotation=None):
            g.cut(ellipsoid(at(c), r, rotation), k)

        def rod(points, k, steps=6):
            g.add(tube([at(q) for q in points], steps), k)

        def ridge(points, width):
            """A line in space: x, y, z, height."""
            g.groove([at(q) for q in points], width)

        def line(points, width):
            """A line drawn on the face: x, y, height or, below 0, depth."""
            g.groove([at([x, y, self.front(x, y), h]) for x, y, h in points], width)

        def brush(x, y, across, high, amount):
            """Raises a spot of the face, or dents it."""
            g.brush(at([x, y, self.front(x, y)]), [across, high, max(across, high)], amount)

        # The masses: face, the plane under the chin, skull.
        g.d = self._face(*g.grid()).astype(F32)
        g.clip(lambda x, y, z: ((-.0665 - .50 * z) - (y - MIDDLE)) * .87 + 0 * x, .012)
        lump([0, .0300, -.0130], [.0752, .0862, .0935], .024)
        # The neck, which gets broader towards the shoulders.
        g.add(capsule([0, MIDDLE - .045, -.026], [0, MIDDLE - .235, -.034], .0575, .0640), .018)
        g.add(tube([[.014, 1.612, -.052, .016], [.029, 1.560, -.051, .021],
                    [.040, 1.505, -.047, .0255], [.052, 1.440, -.044, .030]]), .030)
        # The edge of the lower jaw from its corner to the chin.
        g.brush(at([.0560, -.0640, .0060]), [.014, .016, .020], .0036)
        ridge([[.0570, -.0600, .0000, .0004], [.0535, -.0770, .0180, .0020],
               [.0400, -.0930, .0480, .0018], [.0210, -.1080, .0690, .0010]], .0075)

        # The nose: a flat bridge, the tip with its two halves, the wings.
        rod([[0, .0175, .0768, .0062], [0, .0080, .0788, .0058], [0, -.0050, .0874, .0062],
             [0, -.0200, .0984, .0068]], .0150)
        for x in (-.0022, .0022):
            g.add(tube([at(q) for q in ([x, -.0010, .0850, .0052], [x, -.0120, .0928, .0052])], 3),
                  .006)
        lump([0, -.0232, .1002], [.0080, .0076, .0082], .010)
        lump([.0034, -.0226, .1030], [.0042, .0046, .0046], .006)
        lump([.0117, -.0272, .0893], [.0054, .0068, .0110], .0095, turn(.15, .32, 0))
        lump([0, -.0322, .0950], [.0034, .0034, .0095], .005)
        dig([.0069, -.0350, .0945], [.0032, .0046, .0060], .0030, turn(.5, .25, .1))
        ridge([[.0136, -.0198, .0930, -.0002], [.0182, -.0232, .0880, -.0011],
               [.0190, -.0302, .0860, -.0013], [.0158, -.0352, .0880, -.0006]], .0023)
        ridge([[0, -.0215, .1085, -.0004], [0, -.0290, .1050, -.0004]], .0016)

        # The bones that show: brows, cheekbones, the hollow of the temple.
        line([[.0060, .0195, .0010], [.0180, .0208, .0026], [.0320, .0216, .0028],
              [.0460, .0165, .0016]], .0085)
        brush(0, .0215, .0100, .0080, .0012)
        g.brush(at([.0650, .0300, .0400]), [.012, .018, .018], -.0020)
        brush(.0440, -.0175, .0160, .0095, .0040)
        ridge([[.0520, -.0120, .0480, .0016], [.0660, -.0050, .0100, .0010]], .0095)
        brush(.0480, -.0430, .0130, .0160, -.0034)
        brush(.0300, -.0310, .0125, .0130, .0016)

        # Around the mouth: the fold beside it, the lips, the chin.
        brush(0, -.0520, .0230, .0170, .0024)
        line([[.0195, -.0290, -.0005], [.0262, -.0400, -.0013], [.0308, -.0520, -.0004]], .0042)
        line([[0, -.0400, -.0003], [0, -.0465, -.0009]], .0036)
        line([[.0050, -.0400, .0002], [.0056, -.0470, .0006]], .0024)
        rod([[0, -.0522, .0892, .0024], [.0050, -.0509, .0894, .0029],
             [.0135, -.0529, .0864, .0026], [.0240, -.0554, .0790, .0010]], .0044)
        rod([[0, -.0620, .0888, .0039], [.0085, -.0617, .0877, .0039],
             [.0165, -.0596, .0842, .0028], [.0240, -.0560, .0790, .0010]], .0048)
        ridge([[0, -.0562, .0922, -.0026], [.0050, -.0557, .0921, -.0026],
               [.0135, -.0563, .0888, -.0024], [.0246, -.0556, .0806, -.0014]], .0012)
        line([[.0010, -.0492, .0003], [.0048, -.0476, .0006], [.0130, -.0498, .0005],
              [.0215, -.0538, .0002]], .0011)
        brush(.0268, -.0558, .0038, .0042, -.0013)
        brush(.0318, -.0570, .0060, .0070, .0009)
        line([[0, -.0740, -.0020], [.0160, -.0722, -.0009]], .0060)
        brush(0, -.0955, .0150, .0110, .0032)
        line([[0, -.0900, -.0003], [0, -.1000, -.0004]], .0026)

        # The muscles of the neck, the throat.
        line([[.0590, -.080, .0010], [.0480, -.105, .0036], [.0330, -.150, .0040],
              [.0150, -.205, .0034]], .0090)
        brush(0, -.1480, .0095, .0130, .0042)
        brush(0, -.1640, .0110, .0090, .0014)

        self._eye(g, at, lump, line, brush)
        if self.age:
            self._lines(line, brush)
        self.bare = g.copy_of(g.d.copy())
        self._ear(g, at)

        # The skin is never quite even.
        x, y, z = g.grid()
        near = np.abs(g.d) < .006
        q = [np.broadcast_to(a, g.d.shape)[near] for a in (x, y, z)]
        g.d[near] -= (.0002 * (noise(*[a * 140 for a in q]) - .5)
                      + .0005 * (noise(*[a * 45 for a in q], 3) - .5)).astype(F32)
        g.clip(lambda x, y, z: (1.375 - y) + 0 * x + 0 * z)
        return g

    def _eye(self, g, at, lump, line, brush):
        ex, ey, ez = EYE
        r = EYE_RADIUS
        # The hollow the eye lies in, deepest beside the nose.
        g.brush(at([ex - .006, ey + .0085, .0800]), [.0150, .0070, .014], -.0052)
        g.brush(at([.0165, ey + .001, .0800]), [.0062, .0090, .009], -.0036)
        g.brush(at([ex, ey - .0095, .0790]), [.0150, .0060, .012], -.0026)
        lump([ex, ey, ez], [r + .0019] * 3, .0060, None, .012)
        g.cut(ellipsoid(at([ex, ey, ez + .004]), [r * .7] * 3), 0)
        # The upper lid lies on the eye; above it the skin folds over.
        line([[ex + x, ey + y, h] for x, y, h in (
            (-.0150, .0030, .0002), (-.0080, .0108, .0016), (.0010, .0128, .0022),
            (.0100, .0112, .0022), (.0180, .0058, .0014), (.0215, .0010, .0002))], .0030)
        line([[ex + x, ey + y, h] for x, y, h in (
            (-.0135, .0028, -.0004), (-.0075, .0078, -.0014), (.0010, .0092, -.0017),
            (.0090, .0080, -.0015), (.0160, .0036, -.0006))], .0010)
        # The lower lid, the bag below it and the furrow under that.
        line([[ex + x, ey + y, h] for x, y, h in (
            (-.0110, -.0050, .0002), (-.0020, -.0082, .0008), (.0070, -.0080, .0008),
            (.0140, -.0040, .0002))], .0020)
        line([[ex + x, ey + y, h] for x, y, h in (
            (-.0160, -.0060, -.0010), (-.0090, -.0125, -.0013), (.0010, -.0160, -.0009),
            (.0110, -.0150, -.0003))], .0030)
        # The opening, and the hollow the eyeball sits in.
        w = g.window(ellipsoid([ex, ey + MIDDLE, ez + .01], [.02, .013, .02]), .004)
        x, y, z = g.grid(w)
        top, bottom = lids(x - ex)
        q = y - MIDDLE - ey
        gap = np.maximum(np.maximum(q - top, bottom - q), np.abs(x - ex) - EYE_WIDTH + .0001)
        gap = np.maximum(gap, (ez - .004) - z)
        g.d[w] = smax(g.d[w], -gap.astype(F32), .0010)
        g.cut(ellipsoid(at(EYE), [r + .00015] * 3), .0003)
        lump([ex - .0136, ey - .0012, ez + .0056], [.0022, .0017, .0024], .0012, None, .004)

    def _lines(self, line, brush):
        """What the years leave in a face."""
        k = self.age
        for y, w in ((.0390, .030), (.0480, .033), (.0570, .029)):
            line([[a * w, y + .0016 * np.cos(a * 5) - .0020 * a, -.0013 * k * (1 - .6 * a)]
                  for a in (0, .25, .5, .75, 1)], .0014)
        line([[.0062, .0150, -.0004 * k], [.0068, .0210, -.0015 * k], [.0054, .0275, -.0005 * k]],
             .0015)
        ex, ey = EYE[:2]
        for up, far in ((.0060, .0045), (.0010, .0062), (-.0042, .0052)):
            line([[ex + .0185, ey + up * .5, -.0003 * k], [ex + .0215, ey + up * .8, -.0010 * k],
                  [ex + .0185 + far, ey + up * 1.35, -.0003 * k]], .0011)
        line([[.0185, -.0265, -.0006 * k], [.0250, -.0385, -.0026 * k],
              [.0305, -.0520, -.0016 * k], [.0315, -.0610, -.0004 * k]], .0028)
        line([[ex - .0125, ey - .0095, -.0008 * k], [ex - .0020, ey - .0152, -.0016 * k],
              [ex + .0110, ey - .0140, -.0008 * k]], .0018)
        brush(ex, ey - .0110, .0110, .0036, .0013 * k)
        line([[.0275, -.0600, -.0006 * k], [.0290, -.0720, -.0014 * k],
              [.0275, -.0820, -.0003 * k]], .0022)
        brush(.0380, -.0720, .0110, .0140, .0020 * k)
        for y in (-.1400, -.1620):
            line([[a, y + .10 * a, -.0010 * k] for a in (0, .015, .030)], .0018)

    def _ear(self, g, at):
        r = turn(-.12, .26, -.08)
        size = .97

        def on(u, v, w):
            """A place on the ear: u to the front, v up, w outwards."""
            return list(np.array([.0690, -.0050, -.0070]) + r @ np.array([w, v, u]) * size)

        def curve(points):
            return [at([*on(*q[:3]), q[3]]) for q in points]

        g.add(ellipsoid(at(on(-.009, .001, .0035)), [.0045, .0255, .0150], r), .0060)
        g.add(tube(curve([[.0055, .003, .0040, .0019], [.0080, .018, .0060, .0024],
                          [.0010, .0285, .0085, .0026], [-.0120, .0300, .0110, .0027],
                          [-.0225, .0190, .0125, .0026], [-.0235, .0030, .0115, .0025],
                          [-.0165, -.0140, .0085, .0026], [-.0075, -.0245, .0055, .0038]])), .0034)
        g.groove(curve([[.0020, .0215, .0105, -.0014], [-.0110, .0245, .0125, -.0018],
                        [-.0185, .0150, .0135, -.0018], [-.0190, .0010, .0125, -.0012]]), .0019)
        g.add(tube(curve([[-.0020, .0150, .0065, .0016], [-.0110, .0085, .0092, .0022],
                          [-.0135, -.0030, .0092, .0022], [-.0075, -.0135, .0080, .0022]])), .0036)
        g.cut(ellipsoid(at(on(-.0020, -.0015, .0105)), [.0062, .0095, .0070], r), .0030)
        g.add(ellipsoid(at(on(.0055, -.0050, .0050)), [.0026, .0060, .0030], r), .0040)
        g.add(ellipsoid(at(on(-.0035, -.0235, .0045)), [.0036, .0068, .0058], r), .0055)

# --- paint -------------------------------------------------------------------------

def paint(v):
    """The tint of the skin at points on the head."""
    x, y, z = v[:, 0], v[:, 1] - MIDDLE, v[:, 2]
    ax = np.abs(x)
    c = np.ones((len(v), 3))
    front = smoothstep(.02, .05, z)

    def spot(at, r):
        return np.exp(-((ax - at[0]) / r[0]) ** 2 - ((y - at[1]) / r[1]) ** 2
                      - ((z - at[2]) / r[2]) ** 2)

    # Blood under the skin: cheeks, nose, ears, chin. The forehead is paler and
    # a little yellow, the jaw greyer.
    uneven = noise(x * 60, v[:, 1] * 60, z * 60, 14)
    blood = (.24 * spot([.040, -.024, .064], [.026, .022, .032]) * (.6 + .8 * uneven)
             + .34 * spot([0, -.024, .104], [.014, .013, .015])
             + .30 * spot([.014, -.029, .090], [.008, .009, .012])
             + .70 * smoothstep(.0715, .080, ax) * smoothstep(-.05, -.03, y)
             + .22 * spot([0, -.096, .086], [.016, .010, .015])
             + .25 * spot([0, .016, .084], [.012, .010, .012]))
    c = _mix(c, [1.03, .74, .68], blood)
    c = _mix(c, [1.02, 1.02, .94], .5 * smoothstep(.02, .05, y))
    c = _mix(c, [.93, .95, .95], .35 * smoothstep(-.050, -.070, y) * smoothstep(-.150, -.110, y))
    # Eyelids are thin and dark, more so beside the nose and below.
    ex, ey = EYE[:2]
    c = _mix(c, [.84, .70, .68],
             .45 * front * np.exp(-((ax - ex) / .017) ** 2 - ((y - .0045 - ey) / .0085) ** 2))
    c = _mix(c, [.82, .70, .72],
             .34 * front * np.exp(-((ax - ex + .006) / .012) ** 2 - ((y + .012 - ey) / .005) ** 2))
    c = _paint_mouth(c, ax, y, z, front)
    c = _paint_lids(c, ax, y, front)
    # Blotches, pores and small veins.
    m = noise(x * 95, v[:, 1] * 95, z * 95, 9)
    f = noise(x * 420, v[:, 1] * 420, z * 420, 11)
    p = noise(x * 1300, v[:, 1] * 1300, z * 1300, 12)
    c = c * (.905 + .075 * m + .065 * f + .055 * p)[:, None]
    red = noise(x * 210, v[:, 1] * 210, z * 210, 13) - .5
    return c * np.stack([1 + .05 * red, 1 - .05 * red, 1 - .05 * red], 1)


def freckles(v):
    """Where freckles and moles come out, for those who have them."""
    x, y, z = v[:, 0], v[:, 1] - MIDDLE, v[:, 2]
    n = noise(x * 330 + 7, v[:, 1] * 330, z * 330, 21)
    small = noise(x * 620 + 3, v[:, 1] * 620, z * 620, 22)
    where = np.exp(-((y + .012) / .030) ** 2) * smoothstep(.02, .05, z)
    return where * np.maximum(smoothstep(.80, .92, n), .7 * smoothstep(.82, .93, small))


def _paint_mouth(c, ax, y, z, front):
    u = ax / .0243
    upper = np.interp(u, [0, .10, .22, .55, 1], [-.0501, -.0488, -.0484, -.0510, -.0555])
    lower = np.interp(u, [0, .35, .7, 1], [-.0664, -.0657, -.0624, -.0559])
    d = np.minimum(upper - y, y - lower)
    on_lips = smoothstep(-.0011, .0011, d) * (u < 1.03) * front
    colour = np.where((y > -.0563)[:, None], [.76, .52, .51], [.90, .62, .59])
    crease = .92 + .10 * np.sin(ax * 5200 + 2 * noise(ax * 300, y * 300, z * 0, 8))
    c = _mix(c, colour * crease[:, None], .74 * on_lips)
    gap = y - np.interp(u, [0, .2, .55, 1], [-.0562, -.0557, -.0563, -.0556])
    c = _mix(c, [.30, .14, .13], np.exp(-(gap / .0008) ** 2) * (u < 1.02) * front * .9)
    # The dark of the nostrils.
    return _mix(c, [.25, .10, .08],
                np.exp(-((ax - .0068) / .0029) ** 2 - ((y + .0328) / .0032) ** 2)
                * (z > .083) * .9)


def _paint_lids(c, ax, y, front):
    top, bottom = lids(ax - EYE[0])
    q = y - EYE[1]
    near = (np.abs(ax - EYE[0]) < EYE_WIDTH + .0002) * front
    c = _mix(c, [.80, .50, .47], near * np.exp(-((q - bottom + .0003) / .0008) ** 2) * .7)
    c = _mix(c, [.22, .13, .11], near * np.exp(-((q - top - .0002) / .0009) ** 2) * .8)
    corner = np.sqrt((ax - EYE[0] + .0136) ** 2 + (q + .0012) ** 2)
    return _mix(c, [.95, .58, .54], smoothstep(.0034, .0012, corner) * front * .7)


# --- single hairs: (root, middle, tip, thickness) ---------------------------------

def brow_place(v):
    """Where a point is on a brow: from its inner to its outer end (0 to 1),
    and how far above or below its line, in halves of its height."""
    u = (np.abs(v[:, 0]) - BROW_FROM) / BROW_LENGTH
    k = np.clip(u, 0, 1)
    return u, (v[:, 1] - MIDDLE - brow_line(k)) / brow_width(k)


def brows(head, rng, count=1150):
    """The hairs of both eyebrows, as thick as brows can be."""
    out = []
    for s in (1, -1):
        u = rng.uniform(0, 1, count) ** .9
        w = rng.uniform(-1, 1, count)
        w = np.sign(w) * np.abs(w) ** .9
        x = BROW_FROM + BROW_LENGTH * u
        height = MIDDLE + brow_line(u) + w * brow_width(u)
        p = head.field.drop(np.stack([x * s, height, .0800 - 9 * (x - .01) ** 2], 1), 0, 14)
        normal = head.field.normals(p, .0009)
        angle = (np.interp(u, [0, .15, .4, 1], [1.15, .62, .24, -.28]) - .35 * w
                 + rng.normal(0, .14, count))
        length = np.interp(u, [0, .5, 1], [.0052, .0068, .0050]) * rng.uniform(.6, 1.1, count)
        d = np.stack([np.cos(angle) * s, np.sin(angle),
                      -.55 * np.cos(angle) * (x / .045) ** 2], 1)
        d = unit(d - normal * (d * normal).sum(1)[:, None])
        a = p - normal * .0002
        b = p + d * (length * .5)[:, None] + normal * .0009
        c = p + d * length[:, None] + normal * .0006
        c[:, 1] -= length * .12
        out += [(a[i], b[i], c[i], .00012) for i in range(count)]
    return out


def lashes(lower=False, count=52):
    """Eyelashes that stay in the finished mesh: one triangle each."""
    v, f = [], []
    for s in (1, -1):
        for i in range(count):
            a = -.0122 + .0258 * (i + .5) / count
            top, bottom = lids(np.array([a]))
            u = a / EYE_WIDTH
            y = (bottom if lower else top)[0]
            r = EYE_RADIUS + .0012
            z = np.sqrt(max(r * r - a * a - y * y, 2e-5))
            root = np.array([a, y + (-.0001 if lower else .0001), z])
            length = .0020 if lower else .0046
            length *= (.75 + .25 * np.sin(i * 2.4)) * (1 - .30 * u * u)
            d = unit(np.array([u * .75, -.55 if lower else .32, .95]))
            tip = root + d * length + np.array([0, -.10 if lower else .24, 0]) * length
            t = unit(np.array([1, 0, -a / z])) * .00024
            o = len(v)
            for q in (root - t, root + t, tip):
                q = q + EYE + UP
                v.append([q[0] * s, q[1], q[2]])
            f.append((o, o + 1, o + 2) if s > 0 else (o + 1, o, o + 2))
    return np.array(v), np.array(f)


def strands(hairs, steps=4):
    """Turns hairs into thin three-sided rods."""
    v, f = [], []
    for a, b, c, r in hairs:
        bend = 2 * b - (a + c) / 2
        d = unit(c - a)
        u = unit(np.cross(d, [.3, .2, 1]))
        w = np.cross(d, u)
        o = len(v)
        for i, t in enumerate(np.linspace(0, 1, steps)):
            p = (1 - t) ** 2 * a + 2 * t * (1 - t) * bend + t * t * c
            k = r * (1 - .85 * t)
            v += [p + (u * np.cos(q) + w * np.sin(q)) * k for q in (0, 2.094, 4.189)]
        for i in range(steps - 1):
            for j in range(3):
                k = (j + 1) % 3
                f.append((o + i * 3 + j, o + i * 3 + k, o + i * 3 + 3 + k, o + i * 3 + 3 + j))
    return np.array(v), np.array(f)


def eyeballs(rows=9, columns=16):
    """Both eyes: (vertices, normals, places on the eye, faces). The place is
    counted from the middle of the pupil, in metres, for the shader to draw
    the iris."""
    v, n, place, f = [], [], [], []
    for s in (1, -1):
        th, ph = np.meshgrid(np.linspace(0, np.pi * .5, rows),
                             np.linspace(0, 2 * np.pi, columns + 1))
        q = np.stack([np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph), np.cos(th)],
                     -1).reshape(-1, 3)
        o = sum(len(a) for a in v)
        i = np.arange(len(q)).reshape(columns + 1, rows)
        quad = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
        tri = np.concatenate([quad[:, [0, 1, 2]], quad[:, [0, 2, 3]]])
        a, b, c = (q[tri[:, k]] for k in range(3))
        size = np.linalg.norm(np.cross(b - a, c - a), axis=1)
        tri = tri[size > 1e-9]
        a, b, c = (q[tri[:, k]] for k in range(3))
        wrong = np.einsum('ij,ij->i', np.cross(b - a, c - a), a + b + c) < 0
        tri[wrong] = tri[wrong][:, ::-1]
        bulge = .0007 * smoothstep(.0062, 0, np.hypot(q[:, 0], q[:, 1]) * EYE_RADIUS)
        p = q * EYE_RADIUS + EYE * [s, 1, 1] + UP
        p[:, 2] += bulge
        v.append(p)
        n.append(q)
        place.append(q[:, :2] * EYE_RADIUS)
        f.append(tri + o)
    return np.concatenate(v), np.concatenate(n), np.concatenate(place), np.concatenate(f)
