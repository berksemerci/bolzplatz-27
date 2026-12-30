# SPDX-License-Identifier: GPL-2.0-or-later
"""What a player wears that is not draped: collar, socks, boots and the
gloves of a goalkeeper. All of it is sculpted for the left side."""
import numpy as np

import anatomy as A
from fields import (F32, Field, bump, capsule, ellipsoid, noise, smax, smin, smoothstep, spline,
                    tube, turn)

SOCK_TOP = .437
CUFF_BOTTOM = .386
BOOT_TOP = .098
## Height of the studs under the sole.
STUD = .0085


def collar(cell=0.0011):
    """A ribbed crew neck with a slight dip in front."""
    g = Field([0, 1.40, -.13], [.13, 1.54, .10], cell, True)
    x, y, z = g.grid()
    # A ring around the neck that leans forward.
    q = y + (z + .020) * .42
    a = np.arctan2(x, z + .020)
    front = np.cos(a)
    r = np.sqrt(x * x + ((z + .020) * .96) ** 2)
    middle = .0615 + .0030 * smoothstep(.2, 1, front) + .70 * np.maximum(0, 1.484 - q)
    u = np.maximum(0, np.abs(r - middle) - .0006)
    v = np.maximum(0, np.maximum(q - 1.4830, 1.4650 - q))
    g.d = (np.sqrt(u * u + v * v) - .0015).astype(F32)
    # The seam where it is sewn to the shirt.
    g.d += (.0008 * bump(q - 1.4665, .0009)).astype(F32)
    return g


def sock(cell=0.0012):
    """A football sock over a shin guard, with a ribbed cuff turned over below
    the knee."""
    g = Field([.02, .040, -.11], [.175, .450, .10], cell)
    A.leg(g)
    x, y, z = g.grid()
    guard = (smoothstep(.115, .155, y) * smoothstep(.385, .345, y)
             * smoothstep(.052, .036, np.abs(x - .092)) * smoothstep(.0, .022, z))
    edge = bump(y - .128, .010) * smoothstep(.040, .030, np.abs(x - .092)) * smoothstep(0, .02, z)
    g.d -= (.0030 + .0042 * guard - .0006 * edge).astype(F32)
    # Loose rolls above the boot, and long soft creases up the calf.
    a = np.arctan2(x - .095, z)
    bend = y + .012 * np.sin(a + .6) + .007 * np.sin(a * 2 + 2.2 + y * 30)
    wave = np.sin(bend * 260 + 1.5 * noise(a * 1.7 + 4, y * 25, 0 * z + 1.5, 4))
    deep = .0030 * noise(a * 2.1 + 7, y * 40, 0 * z + 4.5, 6)
    g.d -= (deep * wave * smoothstep(.215, .125, y) * smoothstep(.070, .100, y)).astype(F32)
    crease = noise(a * 2.6 + 9, y * 13 + a * 1.4, 0 * z + 2.5, 8) - .5
    g.d -= (.0034 * crease * smoothstep(.14, .22, y) * (1 - .75 * guard)).astype(F32)
    # The cuff: a second layer with a soft lower edge.
    band = smax(np.maximum(CUFF_BOTTOM - y, y - (SOCK_TOP - .004)), g.d - .0042, .0035)
    g.d = smin(g.d, band.astype(F32), .0012)
    g.d += (.0009 * bump(y - .4085 - .0008 * np.sin(a * 3), .0011)
            * (np.abs(g.d) < .006)).astype(F32)
    # Open at the top: hollow, so that a knee can bend out of it.
    hollow = Field([.02, .040, -.11], [.175, .450, .10], cell)
    A.leg(hollow)
    inside = np.maximum(hollow.d - .0008, .418 - y)
    g.d = smax(g.d, -inside.astype(F32), .0015)
    g.d = smax(g.d, (y - SOCK_TOP).astype(F32) + 0 * g.d, .0020)
    return g


# --- boots ---------------------------------------------------------------------

## Outline of the sole: z from the heel to the toe, the middle and half the
## width.
SOLE = np.array([[-.0840, .0950, .0040], [-.0780, .0950, .0180], [-.0600, .0955, .0288],
                 [-.0300, .0965, .0308], [.0100, .0985, .0300], [.0500, .1015, .0345],
                 [.0850, .1030, .0408], [.1200, .1020, .0408], [.1500, .0985, .0350],
                 [.1750, .0950, .0275], [.1880, .0933, .0170], [.1945, .0926, .0050]])
SOLE = spline(SOLE, 8)
## Sections of the upper along the foot: z, middle, half width, height.
UPPER = np.array([[-.080, .0950, .0070, .044], [-.074, .0950, .0205, .070],
                  [-.058, .0952, .0290, .088], [-.030, .0955, .0325, .094],
                  [.000, .0965, .0335, .094], [.030, .0985, .0330, .0790],
                  [.060, .1005, .0355, .0610], [.090, .1018, .0395, .0480],
                  [.120, .1010, .0392, .0425], [.150, .0980, .0342, .0395],
                  [.172, .0950, .0262, .0350], [.184, .0935, .0180, .0300],
                  [.1905, .0928, .0080, .0240]])
_FINE = spline(UPPER, 6)
STUDS = [(-.060, -.013), (-.060, .015), (-.030, -.017), (-.030, .018), (.050, -.021), (.052, .023),
         (.085, -.028), (.088, .002), (.088, .030), (.122, -.026), (.125, .003), (.122, .026),
         (.155, -.013), (.155, .014)]


def _sole_at(z):
    return np.interp(z, SOLE[:, 0], SOLE[:, 1]), np.interp(z, SOLE[:, 0], SOLE[:, 2])


def boot(cell=0.0010):
    """A light football boot: moulded sole with studs, stitched upper, tongue,
    laces with a bow."""
    g = Field([.040, -.004, -.100], [.160, .128, .206], cell)
    x, y, z = g.grid()

    def lump(c, r, k, rotation=None):
        g.add(ellipsoid(c, r, rotation), k, .012)

    # The upper.
    middle, half, high = (np.interp(z, _FINE[:, 0], _FINE[:, i]) for i in (1, 2, 3))
    base = .0060
    u = np.abs(x - middle) / half
    v = (y - base) / (high - base)
    # Below the widest line the side goes straight down into the sole.
    r = np.where(v > .32, (u ** 2.35 + np.abs((v - .32) / .68) ** 2.1 + 1e-9) ** (1 / 2.2), u)
    d = (r - 1) * np.minimum(half, (high - base) * .8)
    d = np.maximum(d, np.maximum(_FINE[0, 0] - z, z - _FINE[-1, 0]))
    d = smax(d, base - y, .003)
    g.d = d.astype(F32)
    # The heel counter and the padded edge around the ankle.
    g.brush([.095, .050, -.075], [.020, .024, .014], .0022)
    g.brush([.128, .060, .000], [.012, .020, .030], -.0032)
    g.brush([.063, .060, .004], [.012, .020, .030], -.0032)
    top = BOOT_TOP - .010 - .10 * np.maximum(0, z + .010) + .010 * smoothstep(-.045, -.075, z)
    g.d = smax(g.d, (y - top).astype(F32), .0045)
    opening = np.sqrt(((x - .0955) / 1.0) ** 2 + ((z + .010) / 1.55) ** 2) - .0262
    inside = np.maximum(opening, .066 - y)
    g.d = smax(g.d, -inside.astype(F32), .0035)
    g.d -= (.0014 * bump(y - top + .0065, .0050) * (np.abs(g.d) < .008)).astype(F32)

    # The seams of the panels.
    def seam(f, width=.0010, depth=.0008):
        g.d += (depth * bump(f, width) * (np.abs(g.d) < .004)).astype(F32)

    def panel(f, rise=.0008):
        g.d -= (rise * smoothstep(.0008, -.0008, f) * (np.abs(g.d) < .004)).astype(F32)

    panel(np.maximum(z + .046 - (y - .02) * .28, .016 - y))
    seam(z + .0435 - (y - .02) * .28)
    toe = .126 - z + (y - .02) * .55 + ((x - .100) / .040) ** 2 * .010
    panel(toe)
    seam(toe - .0028)
    outside = np.where(x > .0985, 1.0, -1.0)
    eyelets = np.abs(np.abs(x - .0985) - .0185 - .02 * np.maximum(0, .06 - z)) - .0058
    eyelets = np.maximum(eyelets, np.maximum(.012 - z, z - .098))
    panel(np.where(y > .030, eyelets, 1.0), .0010)
    seam(np.where(y > .030, eyelets - .0022, 1.0), .0008, .0006)
    # Raised ribs on the instep where the ball is struck.
    ribs = np.sin((z * .8 + y * .7) * 900) * smoothstep(.055, .070, z) * smoothstep(.122, .108, z)
    ribs = ribs * smoothstep(.014, .020, y) * smoothstep(.052, .040, y)
    g.d -= (.00038 * ribs * (np.abs(x - .0985) > .022) * (np.abs(g.d) < .003)).astype(F32)

    # The sole: a thin plate that bends up at the toe, and its studs.
    m, w = _sole_at(z)
    side = np.maximum(np.abs(x - m) - w, np.maximum(-.0835 - z, z - .1940))
    lift = STUD + .0060 * smoothstep(.130, .190, z) + .0015 * smoothstep(-.055, -.080, z)
    thick = .0052 + .0055 * smoothstep(.0, -.055, z) + .0030 * smoothstep(.150, .188, z)
    plate = smax(side, np.abs(y - lift - thick / 2) - thick / 2, .0022)
    g.d = smin(smax(g.d, (lift + .002 - y).astype(F32), 0), plate.astype(F32), .0014)
    g.d += (.0006 * bump(y - lift - thick * .55, .0008) * (np.abs(side) < .004)).astype(F32)
    for at, across in STUDS:
        c, w = _sole_at(at)
        up = STUD + .0060 * float(smoothstep(.130, .190, at)) + .002
        g.add(capsule([c + across, .0036, at], [c + across, up, at], .0036, .0056), .0012, .004)
    g.d = smax(g.d, (.0004 - y).astype(F32) + 0 * g.d, .0008)

    # The tongue and the laces.
    p, q = _instep(-.12), _instep(.50)
    for across in (-.0080, 0, .0080):
        g.add(capsule(p + [across, -.002, 0], q + [across * .7, -.0060, 0], .0125, .0105),
              .005, .012)
    lump(_instep(-.17) + [0, .0050, -.003], [.0205, .0060, .0110], .004, turn(.6))
    for shape in laces():
        g.add(shape, .0005, .006)
    return g


def _instep(t):
    """A point on top of the foot, from the ankle (0) to the toes (1)."""
    at = .010 + .090 * t
    return np.array([.0985 - .001 * t, float(np.interp(at, _FINE[:, 0], _FINE[:, 3])), at])


def laces():
    """The laces and their bow as single shapes."""
    out = []
    up = np.array([0, .86, .50])
    for i in range(6):
        t = .06 + i * .155
        w = .0175 - .0006 * i
        a, b = _instep(t), _instep(t + .10)
        for k, h in ((1, .0072), (-1, .0056)):
            out.append(tube([[a[0] - k * w, *(a + up * (h - .0062))[1:], .0016],
                             [a[0], *((a + b) / 2 + up * (h - .0012))[1:], .0018],
                             [a[0] + k * w, *(b + up * (h - .0062))[1:], .0016]], 6))
    bow = _instep(.0) + up * .0068
    for k in (1, -1):
        out.append(tube([[*bow, .0018], [bow[0] + k * .0115, bow[1] + .0050, bow[2] + .004, .0017],
                         [bow[0] + k * .0225, bow[1] - .0040, bow[2] + .006, .0017],
                         [bow[0] + k * .0100, bow[1] - .0025, bow[2] + .004, .0017]], 6))
        out.append(tube([[*bow, .0018], [bow[0] + k * .0090, bow[1] - .0030, bow[2] + .012, .0016],
                         [bow[0] + k * .0190, bow[1] - .0150, bow[2] + .020, .0016]], 6))
    out.append(ellipsoid(bow, [.0034, .0028, .0030]))
    return out


# --- gloves --------------------------------------------------------------------

GLOVE_FINGERS = [(.0345, .0780, .0128, .20), (.0115, .0850, .0131, .24),
                 (-.0120, .0790, .0126, .29), (-.0345, .0640, .0114, .34)]


def glove(cell=0.0012):
    """A goalkeeper's glove: thick latex palm, ribbed fingers, a wide strap."""
    top = A.WRIST
    g = Field([-.100, top - .200, -.085], [.070, top + .095, .100], cell)

    def rod(a, b, r0, r1, k):
        g.add(capsule(a, b, r0, r1), k, .012)

    rod([0, top + .056, 0], [0, top - .010, 0], .0415, .0315, 0)
    for z in (-.0300, -.0105, .0105, .0300):
        rod([-.001, top - .020, z * .68], [.001, A.KNUCKLES + .004, z], .0190, .0165, .014)
    g.add(ellipsoid([-.0120, top - .044, .0230], [.0170, .0390, .0200]), .012)
    g.add(ellipsoid([-.0110, top - .048, -.0215], [.0155, .0420, .0180]), .012)
    for z, length, radius, bend in GLOVE_FINGERS:
        points = A.finger(z, length, radius, bend, spread=.10)
        g.add(tube(points, 6), .0035, .012)
        for k in np.linspace(.18, .80, 4):
            c = np.array([np.interp(k * 4, range(5), [q[i] for q in points]) for i in range(3)])
            g.groove([[c[0] + radius * .9, c[1], z - .008, -.0012],
                      [c[0] + radius * 1.02, c[1], z, -.0014],
                      [c[0] + radius * .9, c[1], z + .008, -.0012]], .0022, 3)
    thumb = [[q[0] - .001, q[1], q[2] + .003, q[3] * 1.36] for q in A.THUMB]
    g.add(tube(thumb, 6), .008, .012)
    x, y, z = g.grid()
    near = np.abs(g.d) < .008
    # The strap, its loose end, and the bottom edge of the cuff.
    strap = np.abs(y - top - .022) - .0165
    g.d -= (.0022 * smoothstep(.0010, -.0010, strap) * near).astype(F32)
    end = np.maximum(strap + .003, np.maximum(np.abs(z + .004) - .013, -x))
    g.d -= (.0016 * smoothstep(.0008, -.0008, end) * near).astype(F32)
    g.d -= (.0012 * bump(y - top - .0475, .0030) * near).astype(F32)
    g.d = smax(g.d, (y - top - .050).astype(F32) + 0 * g.d, .002)
    # Seams between the back and the palm, and a pad across the back.
    g.d += (.0009 * bump(x + .0045, .0011) * (y < top - .01) * near).astype(F32)
    pad = np.maximum(np.abs(y - top + .055) - .022, np.abs(z) - .030)
    g.d -= (.0016 * smoothstep(.0015, -.0015, pad) * (x > .005) * near).astype(F32)
    g.d += (.0010 * bump(np.sin((y + z * .6) * 300), .22) * smoothstep(0, -.002, pad)
            * (x > .005) * near).astype(F32)
    hollow = capsule([0, top + .100, 0], [0, top + .022, 0], .0415, .0290)
    g.cut(hollow, .001)
    return g
