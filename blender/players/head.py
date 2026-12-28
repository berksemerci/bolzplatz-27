# SPDX-License-Identifier: GPL-2.0-or-later
"""Sculpts and paints a head. Heights in here are counted from the middle of
the head, `MIDDLE`; the face looks along +z.

Paint is relative to the tone of the skin, which the game chooses: a colour of
(1, 1, 1) is the bare tone, and lips are the tone with less green and blue. A
fourth number says how much of a spot is covered by hair, which takes the
colour of the hair instead."""
import numpy as np

from fields import (F32, Field, capsule, ellipsoid, noise, smax, smoothstep, tube, turn, unit)

MIDDLE = 1.645
EYE = np.array([0.0315, 0.0040, 0.0640])
EYE_RADIUS = 0.0131
UP = np.array([0, MIDDLE, 0])

## Sections of the face from the crown to the chin: height, half width, depth
## in front (without the nose), how square the section is.
FACE = np.array([
    [.120, .0120, .0150, 2.0], [.105, .0330, .0430, 2.0], [.090, .0480, .0610, 2.05],
    [.075, .0570, .0715, 2.1], [.055, .0620, .0785, 2.15], [.035, .0655, .0825, 2.2],
    [.020, .0668, .0838, 2.25], [.005, .0676, .0825, 2.3], [-.012, .0684, .0840, 2.3],
    [-.030, .0664, .0864, 2.25], [-.045, .0636, .0880, 2.2], [-.058, .0604, .0880, 2.15],
    [-.075, .0542, .0852, 2.15], [-.092, .0455, .0850, 2.25], [-.105, .0380, .0818, 2.3],
    [-.125, .0250, .0760, 2.0]])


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


class Head:
    """One person's head: `field` once `sculpt` has run, and what is painted
    on it."""

    def __init__(self, person):
        self.p = person
        self.field = None
        self.bare = None
        self.eye = EYE + [*person['eyes'], 0]

    # --- shapes that both the sculpting and the painting need ---

    def lids(self, x):
        """The upper and the lower edge of the opening of an eye; x and the
        result are counted from the middle of the eye."""
        p = self.p
        u = np.clip((x + .0002) / .0148, -1, 1)
        base = p['eye_tilt'] * u
        v = np.clip(1 - np.abs(u + .12 * (1 - u * u)) ** 2.2, 0, 1)
        w = np.clip(1 - np.abs(u - .20 * (1 - u * u)) ** 2.2, 0, 1)
        return (base + .0051 * p['eye_open'] * v ** .75,
                base - .0046 * (.5 + .5 * p['eye_open']) * w ** .85)

    def brow_line(self, u):
        """Height of an eyebrow from its inner (0) to its outer end (1)."""
        up, arch = self.p['brows'][:2]
        relaxed = self.p['relaxed'] * (1 - np.clip(u / .45, 0, 1)) ** 2
        return (.0204 + up + relaxed + self.p['eyes'][1]
                + (.0042 + arch) * np.sin(np.clip(u / .66, 0, 1) * 1.45)
                - .0044 * np.clip((u - .62) / .38, 0, 1) ** 1.5)

    def brow_width(self, u):
        return self.p['brows'][2] * np.interp(u, [0, .12, .55, 1], [.0022, .0031, .0026, .0006])

    def _face(self, x, y, z):
        """The mass of the face as a stack of sections."""
        y = y - MIDDLE
        y = y - self.p['chin_up'] * smoothstep(-.050, -.092, y)
        w, front, square = (_section(i, y) for i in (1, 2, 3))
        width = sorted(self.p['width'])
        w = w * np.interp(y, [q[0] for q in width], [q[1] for q in width])
        depth = np.where(z > 0, front, .068)
        e = np.where(z > 0, square, 2.0)
        r = (np.abs(x / w) ** e + np.abs(z / depth) ** e + 1e-9) ** (1 / e)
        away = np.sqrt(x * x + z * z) + 1e-6
        # Above the brow it runs out into the round of the skull.
        return smax((r - 1) * away / np.maximum(r, .2), y - .070, .050)

    def sculpt(self, cell=.0009):
        p = self.p
        g = self.field = Field([0, 1.36, -.125], [.1, 1.785, .13], cell, True)
        woman, chin, lips = p['woman'], p['chin_up'], p['lips']
        slim, wing, tip_up, tip_out = p['nose']
        age, folds = p['age'], .5 + .9 * p['age']

        def at(q):
            """A place on the head; the lower face moves up with the chin."""
            up = chin * float(smoothstep(-.066, -.080, q[1])) * (q[2] > .04)
            return [q[0], q[1] + MIDDLE + up, *q[2:]]

        def lump(c, r, k, rotation=None, margin=.02):
            g.add(ellipsoid(at(c), r, rotation), k, margin)

        def dig(c, r, k, rotation=None):
            g.cut(ellipsoid(at(c), r, rotation), k)

        def rod(points, k, steps=6):
            g.add(tube([at(q) for q in points], steps), k)

        def line(points, width):
            g.groove([at(q) for q in points], width)

        def brush(c, r, amount):
            g.brush(at(c), r, amount)

        def nose(q):
            return [q[0] * (wing if q[0] > .004 else 1),
                    q[1] + tip_up * float(smoothstep(-.004, -.022, q[1])),
                    q[2] + tip_out * float(smoothstep(.006, -.012, q[1])),
                    *[r * slim for r in q[3:]]]

        def mouth(q, thick=False):
            return [q[0] * p['mouth'],
                    -.0560 + (q[1] + .0560) * (.55 + .45 * lips)
                    + p['smile'] * (q[0] / .0243) ** 2,
                    q[2] + (lips - 1) * .0016, *[r * (lips if thick else 1) for r in q[3:]]]

        # The masses: face, the plane under the chin, skull, neck.
        g.d = self._face(*g.grid()).astype(F32)
        g.clip(lambda x, y, z: ((-.0635 + chin - .54 * z) - (y - MIDDLE)) * .87 + 0 * x, .016)
        lump([0, .0290, -.0120], [.0728, .0868, .0928], .024)
        g.add(capsule([0, MIDDLE - .045, -.026], [0, MIDDLE - .235, -.036], *p['neck']), .020)

        # Nose.
        rod([nose(q) for q in ([0, .0170, .0785, .0062], [0, .0060, .0840, .0060],
                               [0, -.0080, .0920, .0066], [0, -.0210, .0998, .0068])], .015)
        lump(nose([0, -.0235, .1015]), [.0074 * slim * (.5 + .5 * wing), .0074 * slim, .0084], .010)
        lump(nose([.0097, -.0275, .0905]), [.0046 * (.4 + .6 * wing), .0060 * slim, .0105], .0110,
             turn(.15, .32, 0))
        lump(nose([0, -.0322, .0955]), [.0034, .0034, .0095], .005)
        dig(nose([.0062, -.0345, .0955]), [.0027 * (.5 + .5 * wing), .0056, .0056], .0022,
            turn(.5, .25, .1))
        line([nose(q)[:3] + q[3:] for q in (
            [.0130, -.0200, .0925, -.0002], [.0165, -.0235, .0885, -.0009],
            [.0170, -.0305, .0870, -.0010], [.0145, -.0350, .0885, -.0005])], .0024)

        line([[0, .0060, .0860, .0026 * p['hump']], [0, -.0010, .0890, .0026 * p['hump']]], .0075)

        # Brow ridge, cheekbones, temples, cheeks, the corner of the jaw.
        line([[*q[:3], q[3] * p['brow_ridge']] for q in (
            [.0080, .0200, .0830, .0008], [.0200, .0225, .0820, .0020],
            [.0350, .0235, .0740, .0022], [.0490, .0170, .0570, .0012])], .0085)
        bone = p['cheekbone']
        brush([.0430, -.0190 + .003 * woman, .0640], [.0170, .0105, .018], .0030 * bone)
        line([[.0520, -.0130, .0470, .0016 * bone], [.0660, -.0050, .0100, .0008 * bone]], .0095)
        brush([.0340, -.0300, .0720], [.0160, .0140, .018], .0020 * p['cheek'])
        brush([.0240, -.0260, .0790], [.0130, .0110, .014], .0010)
        brush([.0520, -.0640, .0100], [.016, .014, .020], .0022 * p['jaw'])

        # Around the mouth, the lips, the chin.
        brush([0, -.0520, .0880], [.0230, .0170, .018], .0024)
        line([[*q[:3], q[3] * (1 - .6 * woman) * folds * 1.6] for q in (
            [.0190, -.0285, .0860, -.0004], [.0250, -.0390, .0820, -.0008],
            [.0300, -.0500, .0760, -.0002])], .0042)
        deep = p['philtrum']
        line([[0, -.0385, .0900, -.0005 * deep], [0, -.0460, .0905, -.0011 * deep]], .0026)
        line([[.0044, -.0390, .0900, .0004 * deep], [.0052, -.0470, .0900, .0007 * deep]], .0020)
        rod([mouth(q, True) for q in (
            [0, -.0523, .0893, .0026], [.0050, -.0508, .0893, .0031],
            [.0135, -.0530, .0862, .0028], [.0242, -.0553, .0786, .0012])], .0046)
        rod([mouth(q, True) for q in (
            [0, -.0622, .0885, .0042], [.0085, -.0618, .0874, .0042],
            [.0165, -.0594, .0838, .0030], [.0242, -.0558, .0785, .0011])], .0050)
        line([mouth(q) for q in (
            [0, -.0562, .0922, -.0026], [.0050, -.0556, .0920, -.0026],
            [.0135, -.0562, .0885, -.0024], [.0250, -.0552, .0800, -.0012])], .0012)
        brush(mouth([.0276, -.0552, .0785]), [.0040, .0045, .006], -.0010)
        line([[0, -.0745, .0865, -.0016], [.0160, -.0725, .0820, -.0007]], .0060)
        brush([0, -.0960, .0840], [.0150 * (1 - .2 * woman), .0110, .014],
              .0026 * (1 - .35 * woman) + p['chin'])
        if p['cleft']:
            line([[0, -.0900, .0850, -.0011], [0, -.1010, .0830, -.0009]], .0024)
        if age:
            for y in (.0400, .0490, .0570):
                line([[a, y + .0015 * np.cos(a * 90), .0800 - 9 * a * a, -.0011 * age]
                      for a in (0, .010, .020, .029)], .0016)
            line([[a, -.0100 - 3 * (a - .030) ** 2, .0780 - 7 * (a - .012) ** 2, -.0014 * age]
                  for a in (.017, .025, .033, .042)], .0022)

        # The muscles of the neck, the throat.
        k = p['neck'][0] / .047
        line([[q[0] * k, q[1], q[2] * k, q[3] * (1 - .45 * woman)] for q in (
            [.0520, -.060, -.020, .0010], [.0440, -.095, .000, .0032],
            [.0300, -.155, .0150, .0036], [.0130, -.215, .0180, .0030])], .0090)
        brush([0, -.1500, .0200], [.0095, .0130, .012], .0038 * p['throat'])

        self._eye(g, at, brush, lump, line)
        # Hair needs the head without the thickness of a beard.
        self.bare = g.copy_of(g.d.copy())
        if p['beard']:
            from hair import beard_area
            x, y, z = g.grid()
            g.d -= (.0014 * beard_area(x, y - MIDDLE, z)).astype(F32)
        self._ear(g, at)

        # The skin is never quite even.
        x, y, z = g.grid()
        near = np.abs(g.d) < .006
        q = [np.broadcast_to(a, g.d.shape)[near] for a in (x, y, z)]
        g.d[near] -= (.0002 * (noise(*[a * 140 for a in q]) - .5)
                      + .0004 * (noise(*[a * 45 for a in q], 3) - .5)).astype(F32)
        g.clip(lambda x, y, z: (1.375 - y) + 0 * x + 0 * z)
        return g

    def _eye(self, g, at, brush, lump, line):
        p = self.p
        ex, ey, ez = self.eye
        r = EYE_RADIUS
        woman = p['woman']
        brush([ex - .005, ey + .0065, .0800], [.0160, .0080, .014], -.0042 * (1 - .25 * woman))
        brush([.0165, ey + .001, .0800], [.0060, .0090, .009], -.0030)
        brush([ex, ey - .008, .0790], [.0150, .0060, .012], -.0022 * (1 - .5 * woman))
        lump([ex, ey, ez], [r + .0019] * 3, .0070, None, .012)
        g.cut(ellipsoid(at([ex, ey, ez + .004]), [r * .7] * 3), 0)
        # The fold and the fullness of the upper lid.
        up = .0051 * (p['eye_open'] - 1)
        line([[ex + a, ey + up * .8 + .0118 - .00002 * (a * 1000 - 3) ** 2,
               ez + .0118 - (max(a, 0) * 14) ** 2 * .06, .0014]
              for a in (-.012, -.004, .005, .014, .020)], .0038)
        line([[ex + a, ey + up + .0080 + p['eye_tilt'] * a / .0148 - .0042 * (a / .0150) ** 2,
               ez + np.sqrt(r * r * 1.22 - a * a), -.0010 * (1 - (a / .0200) ** 2)]
              for a in (-.0135, -.007, 0, .007, .0135)], .0010)
        # The opening, and the hollow the eyeball sits in.
        w = g.window(ellipsoid([ex, ey + MIDDLE, ez + .01], [.02, .013, .02]), .004)
        x, y, z = g.grid(w)
        top, bottom = self.lids(x - ex)
        q = y - MIDDLE - ey
        gap = np.maximum(np.maximum(q - top, bottom - q), np.abs(x - ex + .0002) - .0146)
        gap = np.maximum(gap, (ez - .004) - z)
        g.d[w] = smax(g.d[w], -gap.astype(F32), .0012)
        g.cut(ellipsoid(at(self.eye), [r + .00015] * 3), .0003)
        lump([ex - .0140, ey - .0013, ez + .0058], [.0022, .0018, .0026], .0012, None, .004)

    def _ear(self, g, at):
        r = turn(-.12, .26, -.08)
        size = .95 * self.p['ear']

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

    # --- paint ---------------------------------------------------------------------

    def paint(self, v):
        """(tint, share of hair) for points on the head."""
        p = self.p
        x, y, z = v[:, 0], v[:, 1] - MIDDLE, v[:, 2]
        ax = np.abs(x)
        c = np.ones((len(v), 3))
        hair = np.zeros(len(v))
        front = smoothstep(.02, .05, z)

        def spot(at, r):
            return np.exp(-((ax - at[0]) / r[0]) ** 2 - ((y - at[1]) / r[1]) ** 2
                          - ((z - at[2]) / r[2]) ** 2)

        # Blood under the skin: cheeks, nose, ears, chin. A paler forehead.
        blood = (p['blush'] * spot([.044, -.022, .062], [.020, .014, .025])
                 + .60 * spot([0, -.025, .104], [.011, .010, .012])
                 + .45 * spot([.013, -.029, .092], [.007, .007, .010])
                 + .75 * smoothstep(.0715, .080, ax) * smoothstep(-.05, -.03, y)
                 + .25 * spot([0, -.096, .086], [.016, .010, .015]))
        c = _mix(c, [1.02, .70, .64], blood)
        c = _mix(c, [1.03, 1.02, .95], .5 * smoothstep(.02, .05, y))
        # Eyelids and the shade below the eyes.
        c = _mix(c, [.86, .72, .72],
                 .42 * front * np.exp(-((ax - self.eye[0]) / .017) ** 2
                                      - ((y - .004 - self.eye[1]) / .0095) ** 2))
        c = _mix(c, [.90, .76, .76],
                 .22 * front * np.exp(-((ax - self.eye[0] + .003) / .012) ** 2
                                      - ((y + .013 - self.eye[1]) / .005) ** 2))
        # A shaved beard.
        shaved = (p['stubble']
                  * smoothstep(-.034, -.058, y - p['chin_up'] + .30 * np.maximum(0, .062 - z)
                               - .10 * np.maximum(0, .03 - z))
                  * smoothstep(-.012, .012, z) * smoothstep(-.150, -.110, y))
        lip_hair = (np.exp(-((y + .0430) / .0060) ** 2) * smoothstep(.030, .020, ax) * front
                    * smoothstep(.0015, .006, ax))
        n = noise(x * 1500, v[:, 1] * 1500, z * 1500, 5)
        hair = np.maximum(shaved, 1.45 * p['stubble'] * lip_hair) * (.22 + .30 * n)
        # Skin seen between the hairs of the brows and the beard.
        u = np.clip((ax - .0120) / .0365, 0, 1)
        q = y - self.brow_line(u)
        brow = (.62 * np.exp(-(q / (self.brow_width(u) * .85)) ** 2) * front
                * smoothstep(.0105, .0150, ax) * smoothstep(.0495, .0470, ax))
        hair = np.maximum(hair, brow)
        if p['beard']:
            from hair import beard_area
            m = beard_area(x, y, z) + .5 * (noise(x * 700, v[:, 1] * 700, z * 700, 6) - .5)
            hair = np.maximum(hair, .86 * smoothstep(.15, .85, m))

        c, hair = self._paint_mouth(c, hair, ax, y, z, front)
        c = self._paint_lids(c, ax, y, z, front)
        # Blotches, and freckles across the nose.
        m = noise(x * 95, v[:, 1] * 95, z * 95, 9)
        f = noise(x * 420, v[:, 1] * 420, z * 420, 11)
        c = c * (.945 + .045 * m + .065 * f)[:, None]
        spots = noise(x * 330 + 7, v[:, 1] * 330, z * 330, 21)
        t = p['freckles'] * smoothstep(.86, .95, spots) * smoothstep(.03, 0, np.abs(y + .012))
        c = _mix(c, [.72, .56, .50], t * front)
        return c, np.clip(hair, 0, 1)

    def _paint_mouth(self, c, hair, ax, y, z, front):
        p = self.p
        u = ax / (.0243 * p['mouth'])

        def height(q):
            return -.0560 + (np.array(q) + .0560) * (.5 + .5 * p['lips'])

        smile = p['smile'] * np.minimum(u, 1.1) ** 2
        upper = np.interp(u, [0, .10, .22, .55, 1],
                          height([-.0497, -.0484, -.0480, -.0507, -.0553])) + smile
        lower = np.interp(u, [0, .35, .7, 1], height([-.0668, -.0661, -.0626, -.0558])) + smile
        d = np.minimum(upper - y, y - lower)
        on_lips = smoothstep(-.0009, .0009, d) * (u < 1.03) * front
        red = p['lipstick']
        top = np.array([.72, .46, .46]) * (1 - red) + np.array([.74, .36, .37]) * red
        low = np.array([.86, .55, .53]) * (1 - red) + np.array([.90, .42, .42]) * red
        colour = np.where((y > -.0563 + smile)[:, None], top, low)
        c = _mix(c, colour, (.72 + .13 * red) * on_lips)
        gap = y - np.interp(u, [0, .2, .55, 1], [-.0562, -.0556, -.0562, -.0553]) - smile
        c = _mix(c, [.28, .12, .11], np.exp(-(gap / .0008) ** 2) * (u < 1.02) * front * .9)
        # The dark of the nostrils.
        slim, wing, tip_up, _ = p['nose']
        c = _mix(c, [.25, .10, .08],
                np.exp(-((ax - .0062 * wing) / .0028) ** 2 - ((y + .0325 - tip_up) / .0032) ** 2)
                * (z > .085) * .9)
        return c, hair * (1 - on_lips)

    def _paint_lids(self, c, ax, y, z, front):
        top, bottom = self.lids(ax - self.eye[0])
        q = y - self.eye[1]
        near = (np.abs(ax - self.eye[0]) < .0150) * front
        c = _mix(c, [.55, .30, .28], near * np.exp(-((q - bottom + .0002) / .0007) ** 2) * .7)
        line = .0009 + .0003 * self.p['lipstick']
        c = _mix(c, [.16, .09, .08], near * np.exp(-((q - top - .0002) / line) ** 2) * .85)
        corner = np.sqrt((ax - self.eye[0] + .0140) ** 2 + (q + .0013) ** 2)
        return _mix(c, [.95, .45, .42], smoothstep(.0040, .0015, corner) * front * .8)

    # --- single hairs: (root, middle, tip, thickness) ---------------------------------

    def brows(self, rng):
        """The hairs of both eyebrows."""
        out = []
        for s in (1, -1):
            n = int(640 * self.p['brows'][3])
            u = rng.uniform(0, 1, n) ** .9
            w = rng.uniform(-1, 1, n)
            w = np.sign(w) * np.abs(w) ** .8
            x = .0120 + .0365 * u
            height = MIDDLE + self.brow_line(u) + w * self.brow_width(u)
            p = self.field.drop(np.stack([x * s, height, .0800 - 9 * (x - .01) ** 2], 1), 0, 14)
            normal = self.field.normals(p, .0009)
            angle = (np.interp(u, [0, .15, .4, 1], [1.15, .62, .24, -.28]) - .35 * w
                     + rng.normal(0, .12, n))
            length = np.interp(u, [0, .5, 1], [.0050, .0066, .0050]) * rng.uniform(.7, 1.15, n)
            d = np.stack([np.cos(angle) * s, np.sin(angle),
                          -.55 * np.cos(angle) * (x / .045) ** 2], 1)
            d = unit(d - normal * (d * normal).sum(1)[:, None])
            a = p - normal * .0002
            b = p + d * (length * .5)[:, None] + normal * .0009
            c = p + d * length[:, None] + normal * .0006
            c[:, 1] -= length * .12
            out += [(a[i], b[i], c[i], .00013) for i in range(n)]
        return out

    def lashes(self, lower=False):
        """Eyelashes that stay in the finished mesh: one triangle each."""
        v, f = [], []
        n = 46 + 14 * self.p['woman']
        for s in (1, -1):
            for i in range(n):
                a = -.0125 + .0265 * (i + .5) / n
                top, bottom = self.lids(np.array([a]))
                u = a / .0148
                y = (bottom if lower else top)[0]
                r = EYE_RADIUS + .0012
                z = np.sqrt(max(r * r - a * a - y * y, 2e-5))
                root = np.array([a, y + (-.0001 if lower else .0001), z])
                length = .0022 if lower else .0050 * self.p['lashes']
                length *= (.75 + .25 * np.sin(i * 2.4)) * (1 - .30 * u * u)
                d = unit(np.array([u * .75, -.55 if lower else .42, .95]))
                tip = root + d * length + np.array([0, -.10 if lower else .28, 0]) * length
                t = unit(np.array([1, 0, -a / z])) * .00026
                o = len(v)
                for q in (root - t, root + t, tip):
                    q = q + self.eye + UP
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


def eyeballs(eye, rows=9, columns=16):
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
        p = q * EYE_RADIUS + eye * [s, 1, 1] + UP
        p[:, 2] += bulge
        v.append(p)
        n.append(q)
        place.append(q[:, :2] * EYE_RADIUS)
        f.append(tri + o)
    return np.concatenate(v), np.concatenate(n), np.concatenate(place), np.concatenate(f)
