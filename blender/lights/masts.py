# SPDX-License-Identifier: GPL-2.0-or-later
"""The floodlight masts of an empty lot that is built up, in three kinds: an old
telegraph pole with whatever lamps there were, a pole of galvanised steel, and a
lattice mast as grounds with a name have them.

The foot of a mast is at the origin and its lamps look towards -y. Glass and what
throws its light back is LAMP; how much of its paint is left says how brightly it
shines there."""

import numpy as np

from kit import (ACCENT, BARE, CONCRETE, LAMP, PLASTIC, RUST, STEEL, TIMBER, WHITE, ZINC, Shape,
                 unit)

## How high the lamps of each kind hang: LAMP_HEIGHTS in godot/data/seating.gd.
TIMBER_LAMPS, STEEL_LAMPS, LATTICE_LAMPS = 8.6, 10.6, 13.5
BLACK = (0.07, 0.07, 0.08)
ENAMEL = (0.14, 0.31, 0.26)
CREAM = (0.93, 0.90, 0.80)
YELLOW = (0.93, 0.70, 0.12)
ORANGE = (0.90, 0.36, 0.10)
GREY = (0.48, 0.52, 0.53)
DARK = (0.17, 0.19, 0.21)
## The glass of a lamp by day.
PANE = (0.30, 0.35, 0.39)


# --- lamps, looking towards -y from the origin ------------------------------------

def tin_shade(s, paint):
    """An enamelled shade from a yard, its bulb where the origin is. It hangs
    down; whoever puts it up leans it towards the pitch."""
    s.use(STEEL, paint, 0.72)
    s.lathe([(0.275, -0.075), (0.262, -0.055), (0.19, 0.05), (0.085, 0.115), (0.062, 0.2),
             (0.0, 0.215)], 14)
    s.use(LAMP, CREAM, 0.34)
    s.lathe([(0.055, 0.105), (0.18, 0.035), (0.262, -0.062)], 14)
    s.use(STEEL, CREAM, 0.9)
    s.lathe([(0.262, -0.0625), (0.275, -0.075)], 14)
    s.use(LAMP, (0.96, 0.94, 0.86), 1.0)
    s.lathe([(0.0, -0.075), (0.046, -0.05), (0.06, -0.01), (0.035, 0.05), (0.028, 0.1)], 8)


def site_lamp(s):
    """A lamp of a building site in its yellow frame, borrowed for good."""
    w, h = 0.21, 0.155
    s.use(STEEL, BLACK, 0.9)
    s.box((-w, 0.0, -h), (w, 0.085, h), 0.02)
    for x in np.linspace(-w + 0.05, w - 0.05, 5):
        s.box((x - 0.005, 0.08, -h + 0.03), (x + 0.005, 0.115, h - 0.03), 0.0, grain=2)
    _glass(s, w - 0.018, h - 0.018, -0.004)
    s.use(STEEL, YELLOW, 0.75)
    for side in (-1, 1):
        s.box((side * (w + 0.012) - 0.016, -0.03, -h - 0.02), (side * (w + 0.012) + 0.016, 0.05, h + 0.02),
              0.004, grain=2)
        s.box((-w, -0.03, side * (h + 0.006) - 0.014), (w, 0.05, side * (h + 0.006) + 0.014), 0.004)
    # The grille.
    s.use(ZINC)
    for x in (-0.1, 0.0, 0.1):
        s.beam((x, -0.032, -h), (x, -0.032, h), 0.007, 0.007, (0, -1, 0), 0.0, ends=False)
    _bracket(s, w + 0.05, 0.22, YELLOW)


def _glass(s, w, h, y):
    """The front of a lamp, brighter in its middle where the light is made."""
    s.use(LAMP, PANE)
    s.left = np.array([0.42, 0.62, 0.62, 0.42, 0.66, 1.0, 1.0, 0.66, 0.42, 0.62, 0.62, 0.42])
    s.panel((-w, y, -h), (2 * w, 0, 0), (0, 0, 2 * h), 1, (3, 2))
    s.left = 1.0


def _bracket(s, w, up, paint=GREY):
    """What a lamp swings in: a flat iron bent around it, held in its middle."""
    s.use(STEEL, paint)
    for side in (-1, 1):
        s.box((side * w - 0.006, 0.02, -0.03), (side * w + 0.006, 0.062, up), 0.0, grain=2)
    s.box((-w, 0.02, up - 0.012), (w, 0.062, up), 0.0)


def strong_lamp(s, w=0.23, h=0.19, bracket=True, ribs=5):
    """A floodlight: a deep housing with ribs that cool it, a hood and glass."""
    s.use(STEEL, DARK, 0.95)
    s.box((-w, 0.0, -h), (w, 0.1, h), 0.018)
    s.box((-w * 0.62, 0.1, -h * 0.6), (w * 0.62, 0.2, h * 0.6), 0.02)
    for x in np.linspace(-w * 0.82, w * 0.82, ribs):
        s.box((x - 0.005, 0.09, -h * 0.86), (x + 0.005, 0.155, h * 0.86), 0.0, grain=2)
    s.use(STEEL, GREY, 0.95)
    for side in (-1, 1):
        s.box((side * w - 0.012, -0.035, -h - 0.012), (side * w + 0.012, 0.02, h + 0.012), 0.0, grain=2)
        s.box((-w, -0.035, side * h - 0.012), (w, 0.02, side * h + 0.012), 0.0)
    _glass(s, w - 0.012, h - 0.012, -0.008)
    # A hood that keeps the light out of the windows around.
    s.use(STEEL, DARK, 0.95)
    s.panel((-w - 0.012, -0.17, h - 0.01), (2 * w + 0.024, 0, 0), (0, 0.17, 0.03), 0, both=True)
    if bracket:
        _bracket(s, w + 0.03, h + 0.085)


# --- what all of them have ---------------------------------------------------------

def bolt(s, x, y, z, size=0.016, high=0.03):
    s.use(ZINC)
    s.lathe([(size, z), (size, z + high * 0.55), (size * 0.45, z + high * 0.6),
             (size * 0.4, z + high)], 6, (x, y, 0.0))


def ladder(s, y, low, high, wide=0.15, step=0.3):
    """Two rails and rungs, on the far side of a mast."""
    s.use(ZINC)
    for side in (-1, 1):
        s.beam((side * wide, y, low), (side * wide, y, high), 0.028, 0.012, (1, 0, 0), 0.0, 4)
    for z in np.arange(low + 0.12, high, step):
        s.tube([(-wide, y, z), (wide, y, z)], 0.011, 4)


def danger(s, corner, size):
    """A yellow triangle with a bolt of lightning, towards -y."""
    x, y, z = corner
    s.use(STEEL, BLACK, 0.95)
    out = [(x - size, y, z), (x + size, y, z), (x, y, z + size * 1.74)]
    s.add(out, [(0, -1, 0)] * 3, [(p[0], p[2]) for p in out], [(0, 1, 2)])
    s.use(STEEL, YELLOW, 0.95)
    m = np.mean(out, axis=0)
    inner = [m + (np.array(p) - m) * 0.8 - (0, 0.002, 0) for p in out]
    s.add(inner, [(0, -1, 0)] * 3, [(p[0], p[2]) for p in inner], [(0, 1, 2)])
    s.use(STEEL, BLACK, 0.95)
    k = size * 0.42
    flash = np.array([(0.35, 1.1), (-0.5, 0.05), (0.05, 0.1), (0.5, 0.15), (-0.05, 0.05), (-0.3, -0.95)])
    spots = [m + (u * k, -0.004, v * k) for u, v in flash]
    s.add(spots, [(0, -1, 0)] * 6, flash * 0.05, [(0, 1, 3), (2, 5, 3)])


# --- the first four ----------------------------------------------------------------

def _lean(z):
    """The pole of 1950 is not quite straight any more."""
    t = z / 9.0
    return np.array((0.05 * np.sin(t * 2.6) * t, 0.035 * np.sin(t * 3.0), z))


def _thick(z):
    return 0.142 - 0.052 * z / 9.0


def timber(second, seed=61):
    """A weathered telegraph pole with lamps on a cross arm. The `second` kind
    has other lamps than the first."""
    s = Shape(seed + second)
    rng = s.rng
    side = -1 if second else 1
    # Its foot is tarred, and stones hold it.
    s.use(TIMBER, (0.10, 0.085, 0.075), 0.7, 0.8)
    s.tube([(0, 0, -0.05), _lean(0.6), _lean(1.15)], [0.152, 0.146, 0.141], 12)
    s.use(TIMBER, BARE, 0.0, 0.82)
    stops = [1.13, 2.4, 3.8, 5.2, 6.6, 7.9, 9.0]
    s.tube([_lean(z) for z in stops], [_thick(z) for z in stops], 12)
    for i in range(7):
        a = 0.5 + i * 0.9
        r = 0.05 + 0.02 * rng.random()
        s.use(CONCRETE, (0.52, 0.49, 0.44), 1.0)
        s.lathe([(r * 1.1, 0.0), (r, r * 0.7), (r * 0.5, r * 1.05), (0.0, r * 1.1)], 6,
                (np.cos(a) * 0.17, np.sin(a) * 0.17, -0.01))
    # A tin hat against the rain.
    s.use(ZINC)
    top = _lean(9.0)
    s.lathe([(0.112, -0.03), (0.114, 0.0), (0.0, 0.075)], 12, top)
    for z in (1.15, 5.4, 8.28):
        s.use(RUST if z < 8 else ZINC)
        r = _thick(z) + 0.005
        s.lathe([(r, -0.022), (r, 0.022)], 12, _lean(z))
    # Irons to climb up on, left and right in turn.
    for i, z in enumerate(np.arange(2.3, 8.2, 0.42)):
        way = 1 if i % 2 else -1
        p, r = _lean(z), _thick(z)
        s.use(RUST if rng.random() < 0.6 else ZINC)
        s.tube([p + (way * (r - 0.02), 0.0, 0.0), p + (way * (r + 0.14), -0.01, 0.0),
                p + (way * (r + 0.15), -0.01, 0.045)], 0.0105, 5)
    _cross_arm(s)
    _old_wires(s)
    # Lamps: the shades of a closed workshop, or one and one from a building site.
    z = TIMBER_LAMPS
    y = -0.2
    for x, site in ((-0.66, False), (0.66, bool(second))):
        x *= side
        turn = -np.sign(x) * 7
        if site:
            s.put(x, y - 0.05, z, turn, 30)
            site_lamp(s)
            s.put()
            s.use(ZINC)
            s.beam((x, -0.13, z + 0.24), (x, y - 0.08, z + 0.17), 0.03, 0.03, (1, 0, 0), 0.0)
        else:
            s.put(x, y - 0.12, z, turn, -46)
            tin_shade(s, ENAMEL if not second else (0.20, 0.29, 0.42))
            s.put()
            s.use(STEEL, BLACK, 0.8)
            up = np.array((0.0, 0.72, 0.69))
            neck = np.array((x, y - 0.12, z)) + up * 0.2
            s.tube([neck, neck + up * 0.05, (x, -0.14, z + 0.23)], 0.014, 6)
    _supply(s, side)
    return s


def _cross_arm(s):
    z = TIMBER_LAMPS + 0.27
    s.use(TIMBER, BARE, 0.0, 0.6)
    s.beam((-0.92, -0.14, z - 0.015), (0.92, -0.14, z + 0.015), 0.11, 0.09, (0, -1, 0), 0.008, 3)
    s.use(RUST)
    for side in (-1, 1):
        s.beam((side * 0.5, -0.09, z - 0.03), (side * 0.06, -0.09, z - 0.52), 0.036, 0.008, (0, -1, 0), 0.0)
    s.use(ZINC)
    for spot, r in (((0.0, z), 0.024), ((0.5, z - 0.02), 0.014), ((-0.5, z - 0.02), 0.014)):
        s.tube([(spot[0], -0.2, spot[1]), (spot[0], -0.17, spot[1])], r, 6, True)


def _old_wires(s):
    """From its days along a road: a short arm with porcelain, one piece gone."""
    z = 7.55
    p = _lean(z)
    s.use(TIMBER, BARE, 0.0, 1.0)
    s.beam((-0.42, p[1] + 0.15, z), (0.42, p[1] + 0.15, z), 0.08, 0.07, (0, 1, 0), 0.006)
    for x in (-0.34, -0.14, 0.34):
        s.use(RUST)
        s.tube([(x, p[1] + 0.15, z + 0.03), (x, p[1] + 0.15, z + 0.1)], 0.01, 5)
        s.use(PLASTIC, (0.92, 0.91, 0.87), 1.0)
        s.lathe([(0.038, 0.0), (0.042, 0.03), (0.026, 0.05), (0.034, 0.07), (0.026, 0.1), (0.0, 0.11)], 8,
                (x, p[1] + 0.15, z + 0.09))


def _supply(s, side):
    """The switch on the pole, its cable, and a coil of what was too long."""
    z = 1.52
    p, r = _lean(z), _thick(z)
    front = p[1] - r
    s.use(TIMBER, BARE, 0.0, 0.5)
    s.box((-0.115, front - 0.025, z - 0.24), (0.115, front + 0.02, z + 0.24), 0.005, grain=2)
    s.use(STEEL, GREY, 0.7)
    s.box((-0.095, front - 0.125, z - 0.1), (0.095, front - 0.025, z + 0.2), 0.01, grain=2)
    s.use(STEEL, GREY, 0.85)
    s.box((-0.105, front - 0.137, z - 0.11), (0.105, front - 0.122, z + 0.215), 0.004, grain=2)
    danger(s, (0.0, front - 0.139, z + 0.035), 0.062)
    # The lever that turns the evening into a match.
    s.use(STEEL, (0.78, 0.14, 0.10), 0.85)
    s.box((0.105, front - 0.1, z + 0.02), (0.128, front - 0.06, z + 0.06), 0.004)
    s.beam((0.12, front - 0.08, z + 0.04), (0.135, front - 0.08, z + 0.16), 0.022, 0.012, (1, 0, 0), 0.003)
    s.use(PLASTIC, BLACK, 1.0)
    s.lathe([(0.016, 0.0), (0.021, 0.02), (0.016, 0.042), (0.0, 0.048)], 7, (0.135, front - 0.08, z + 0.15))
    # The cable up the pole, clipped on every metre or so and never quite straight.
    a = -0.75 if side > 0 else -2.4
    line = [np.array((side * 0.05, front - 0.07, z + 0.2)), np.array((side * 0.06, front - 0.05, z + 0.32))]
    stops = np.arange(z + 0.5, 8.3, 0.62)
    for i, h in enumerate(stops):
        turn = a + 0.10 * np.sin(i * 1.9)
        line.append(_lean(h) + np.array((np.cos(turn), np.sin(turn), 0)) * (_thick(h) + 0.012))
    line.append(np.array((side * 0.1, -0.17, TIMBER_LAMPS + 0.16)))
    s.use(PLASTIC, BLACK, 1.0)
    s.tube(line, 0.0115, 5)
    for i, h in enumerate(stops[::2]):
        s.use(ZINC)
        turn = a + 0.10 * np.sin(i * 2 * 1.9)
        q = _lean(h) + np.array((np.cos(turn), np.sin(turn), 0)) * (_thick(h) + 0.012)
        s.box(q - (0.022, 0.016, 0.008), q + (0.022, 0.016, 0.008), 0.0)
    s.use(PLASTIC, BLACK, 1.0)
    for x in (-0.66, 0.66):
        far = np.array((x, -0.2, TIMBER_LAMPS + 0.24))
        near = np.array((side * 0.1, -0.17, TIMBER_LAMPS + 0.16))
        hang = [near + (far - near) * t - (0, 0.02, 0.1 * 4 * t * (1 - t)) for t in np.linspace(0, 1, 6)]
        s.tube(hang, 0.009, 4)
    # The coil hangs on a nail and its end goes off along the ground.
    c = _lean(1.05) + (0.0, -_thick(1.05) - 0.03, 0.0)
    s.use(PLASTIC, ORANGE, 1.0)
    loops = []
    for t in np.linspace(0, 2 * np.pi * 3, 34):
        r = 0.105 + 0.008 * np.sin(t * 1.3)
        loops.append(c + (np.sin(t) * r, -0.012 * np.sin(t * 0.37) - 0.01, np.cos(t) * r * 1.25 - 0.06))
    s.tube([np.array((-0.05, front - 0.07, z - 0.1)), c + (-0.03, -0.02, 0.18)] + loops, 0.0095, 4)
    s.use(RUST)
    s.tube([c + (0, 0.04, 0.07), c + (0, -0.05, 0.075)], 0.007, 5)


def stay(seed=63):
    """The wire that holds a pole from behind, where there is room for it."""
    s = Shape(seed)
    top, foot = _lean(7.2) + (0, 0.1, 0), np.array((0.0, 2.55, 0.16))
    s.use(ZINC)
    way = unit(top - foot)
    s.tube([foot + way * 0.5, (foot + top) / 2 - (0, 0, 0.03), top], 0.007, 4)
    # The screw that tightens it, and the anchor.
    s.tube([foot + way * 0.5, foot + way * 0.46, foot + way * 0.24, foot + way * 0.2],
           [0.008, 0.02, 0.02, 0.008], 6)
    s.use(RUST)
    s.tube([foot + way * 0.21, foot, (0.0, 2.62, -0.05)], 0.012, 5)
    s.use(ZINC)
    r = _thick(7.2) + 0.006
    s.lathe([(r, -0.03), (r, 0.03)], 12, _lean(7.2))
    # A sleeve in two colours, or somebody runs into it in the dark.
    for i in range(5):
        s.use(PLASTIC, (0.80, 0.16, 0.12) if i % 2 else (0.93, 0.92, 0.88), 1.0)
        a, b = foot + way * (0.62 + 0.24 * i), foot + way * (0.62 + 0.24 * (i + 1))
        s.tube([a, b], 0.024, 6)
    s.use(CONCRETE, (0.55, 0.52, 0.47), 1.0)
    s.lathe([(0.15, -0.03), (0.13, 0.05), (0.05, 0.085), (0.0, 0.085)], 9, (0.0, 2.6, 0.0))
    return s


# --- galvanised steel --------------------------------------------------------------

def steel(seed=65):
    s = Shape(seed)
    top = STEEL_LAMPS + 0.12
    s.use(CONCRETE)
    s.box((-0.172, -0.172, -0.05), (0.172, 0.172, 0.16), 0.02, back=False)
    s.use(ZINC)
    s.box((-0.14, -0.14, 0.16), (0.14, 0.14, 0.178), 0.003, back=False)
    for x in (-0.11, 0.11):
        for y in (-0.11, 0.11):
            bolt(s, x, y, 0.178, 0.018, 0.05)
    thick = lambda z: 0.098 - 0.042 * z / top  # noqa: E731
    s.use(ZINC)
    stops = [0.17, 2.2, 4.3, 6.4, 8.5, top]
    s.tube([(0, 0, z) for z in stops], [thick(z) for z in stops], 12)
    s.lathe([(0.062, 0.0), (0.0, 0.03)], 12, (0, 0, top))
    # Where the two halves were put into each other, and ribs at the foot.
    s.lathe([(thick(5.2) + 0.002, -0.2), (thick(5.2) + 0.008, -0.19), (thick(5.2) + 0.008, 0.0),
             (thick(5.2), 0.004)], 12, (0, 0, 5.2))
    for a in range(4):
        way = np.array((np.cos(a * np.pi / 2), np.sin(a * np.pi / 2), 0))
        s.beam(way * 0.112 + (0, 0, 0.178), way * 0.092 + (0, 0, 0.34), 0.012, 0.05, way, 0.0, narrow=0.3)
    # A band in the paint of the place.
    s.use(STEEL, ACCENT, 0.9)
    s.lathe([(thick(2.0) + 0.003, 0.0), (thick(2.4) + 0.003, 0.4)], 12, (0, 0, 1.95))
    s.use(STEEL, WHITE, 0.9)
    s.lathe([(thick(2.4) + 0.003, 0.0), (thick(2.5) + 0.003, 0.1)], 12, (0, 0, 2.35))
    # The ladder begins where no child gets up.
    ladder(s, 0.215, 2.75, top - 0.45)
    for z in np.arange(3.0, top - 0.5, 1.8):
        s.use(ZINC)
        s.beam((0, thick(z) - 0.01, z), (0, 0.215, z), 0.04, 0.008, (0, 0, 1), 0.0)
        s.beam((-0.15, 0.209, z), (0.15, 0.209, z), 0.04, 0.008, (0, -1, 0), 0.0)
    # The frame: two bars across, held by struts.
    z = STEEL_LAMPS
    s.use(ZINC)
    for h, half in ((0.27, 1.16), (-0.38, 0.62)):
        s.beam((-half, -0.1, z + h), (half, -0.1, z + h), 0.06, 0.06, (0, -1, 0), 0.005, 2)
    for side in (-1, 1):
        s.beam((side * 0.6, -0.1, z - 0.36), (side * 1.1, -0.1, z + 0.25), 0.04, 0.04, (0, -1, 0), 0.0)
        s.beam((side * 0.05, -0.1, z - 0.36), (side * 0.05, -0.1, z + 0.25), 0.045, 0.045, (0, -1, 0), 0.0)
        s.beam((side * 0.42, -0.09, z - 0.38), (side * 0.045, -0.02, z - 0.95), 0.04, 0.04, (0, -1, 0), 0.0)
    for h in (0.27, -0.38):
        s.box((-0.09, -0.08, z + h - 0.05), (0.09, 0.07, z + h + 0.05), 0.004)
    for i in range(4):
        x = (i - 1.5) * 0.585
        s.put(x, -0.21, z - 0.03, -x * 9, 26 + 3 * (i % 2))
        strong_lamp(s, 0.225, 0.185)
        s.put()
        s.use(PLASTIC, BLACK, 1.0)
        s.tube([(x, -0.06, z - 0.02), (x * 0.96, -0.03, z + 0.12), (x * 0.9, -0.09, z + 0.3)], 0.01, 4)
    _cable_box(s, 0.0, -thick(1.2), 1.0, 0.13, 0.42)
    s.use(PLASTIC, BLACK, 1.0)
    s.tube([(0.0, -thick(1.5) - 0.03, 1.4), (0.01, -thick(1.8) - 0.014, 1.75),
            (0.01, -thick(4.0) - 0.014, 4.0), (0.01, -thick(7.0) - 0.014, 7.0),
            (0.01, -thick(9.6) - 0.014, 9.6), (0.03, -0.11, z - 0.38)], 0.013, 5)
    s.use(ZINC)
    for h in np.arange(2.7, 9.6, 1.15):
        r = thick(h) + 0.004
        s.lathe([(r, -0.012), (r, 0.012)], 8, (0, 0, h))
    return s


def _cable_box(s, x, y, z, half, high, deep=0.13):
    """A box with a door, a lock and a warning."""
    s.use(STEEL, GREY, 0.95)
    s.box((x - half, y - deep, z), (x + half, y + 0.02, z + high), 0.01, grain=2)
    s.box((x - half + 0.012, y - deep - 0.012, z + 0.015), (x + half - 0.012, y - deep, z + high - 0.02),
          0.004, grain=2)
    s.beam((x - half - 0.02, y - deep / 2 - 0.01, z + high + 0.012),
           (x + half + 0.02, y - deep / 2 - 0.01, z + high + 0.012), deep + 0.07, 0.014, chamfer=0.004)
    danger(s, (x, y - deep - 0.014, z + high * 0.46), half * 0.5)
    s.use(ZINC)
    s.box((x + half - 0.045, y - deep - 0.024, z + high * 0.36),
          (x + half - 0.027, y - deep - 0.01, z + high * 0.56), 0.003, grain=2)


# --- the lattice mast --------------------------------------------------------------

LEG_FOOT, LEG_TOP, LATTICE = 0.225, 0.15, 12.75


def _leg(z):
    """Half the width of the mast at that height."""
    return LEG_FOOT + (LEG_TOP - LEG_FOOT) * z / LATTICE


def lattice(seed=67):
    s = Shape(seed)
    s.use(CONCRETE)
    s.box((-0.29, -0.29, -0.05), (0.29, 0.29, 0.2), 0.03, back=False)
    s.use(STEEL, YELLOW, 0.9)
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    low = 0.22
    for a, b in corners:
        r = _leg(low)
        s.use(ZINC)
        s.box((a * r - 0.058, b * r - 0.058, 0.2), (a * r + 0.058, b * r + 0.058, low), 0.003, back=False)
        for da, db in ((-1, 1), (1, -1)):
            bolt(s, a * r + da * 0.036, b * r + db * 0.036, low, 0.013, 0.055)
        s.use(ZINC)
        stops = [low, 4.4, 8.6, LATTICE]
        s.tube([(a * _leg(z), b * _leg(z), z) for z in stops], [0.03, 0.028, 0.025, 0.022], 6)
        # Flanges where its three lengths are bolted together.
        for z in stops[1:3]:
            s.lathe([(0.05, -0.02), (0.05, 0.02), (0.02, 0.024)], 6, (a * _leg(z), b * _leg(z), z))
    # The lattice: one way up on one side, the other way on the next.
    z, up, even = 0.42, True, True
    while z < LATTICE - 0.3:
        high = min(z + 2.35 * _leg(z), LATTICE - 0.05)
        for k in range(4):
            p, q = np.array(corners[k], float), np.array(corners[(k + 1) % 4], float)
            if (k % 2 == 0) == up:
                p, q = q, p
            face = np.array((p + q) / 2)
            s.use(ZINC)
            s.beam((*(p * _leg(z)), z), (*(q * _leg(high)), high), 0.024, 0.012, (*face, 0), 0.0, ends=False)
            if even or high > LATTICE - 0.3:
                s.beam((*(p * _leg(high)), high), (*(q * _leg(high)), high), 0.024, 0.012, (*face, 0), 0.0,
                       ends=False)
        z, up, even = high, not up, not even
    # A plate that keeps climbers down, in the paint of the place.
    s.use(STEEL, ACCENT, 0.95)
    r = _leg(2.4) + 0.034
    for k in range(4):
        p, q = np.array(corners[k], float) * r, np.array(corners[(k + 1) % 4], float) * r
        s.panel((*p, 2.15), (*(q - p), 0), (0, 0, 0.85), 1)
        s.panel((*q, 2.15), (*(p - q), 0), (0, 0, 0.85), 1)
    s.use(STEEL, WHITE, 0.95)
    for k in range(4):
        p, q = np.array(corners[k], float) * (r + 0.003), np.array(corners[(k + 1) % 4], float) * (r + 0.003)
        s.panel((*p, 2.86), (*(q - p), 0), (0, 0, 0.07), 1)
    ladder(s, 0.05, 3.0, 11.9, 0.11, 0.36)
    _platform(s, 11.95)
    _head(s)
    _cable_box(s, 0.0, -_leg(1.2) - 0.03, 0.95, 0.15, 0.55, 0.15)
    s.use(PLASTIC, BLACK, 1.0)
    for x in (-0.03, 0.0, 0.03):
        s.tube([(x, -_leg(1.5) + 0.02, 1.5), (x, -_leg(6) + 0.03, 6.0), (x, -_leg(12) + 0.03, 12.6)], 0.011, 4)
    return s


def _platform(s, z):
    """Where one stands to change a bulb, with a rail around it."""
    x, y0, y1 = 0.62, -0.1, 0.74
    s.use(ZINC)
    for side in (-1, 1):
        s.beam((side * x, y0, z), (side * x, y1, z), 0.05, 0.05, chamfer=0.0)
        s.beam((side * 0.15, 0.16, z - 0.6), (side * 0.45, y1 - 0.05, z - 0.02), 0.035, 0.035, (0, 0, 1), 0.0)
    for y in (y0, y1):
        s.beam((-x, y, z), (x, y, z), 0.05, 0.05, chamfer=0.0)
    for y in np.linspace(0.2, y1 - 0.06, 8):
        s.beam((-x, y, z + 0.01), (x, y, z + 0.01), 0.034, 0.02, chamfer=0.0, ends=False)
    posts = [(-x, y0), (-x, y1), (0.0, y1), (x, y1), (x, y0)]
    s.use(STEEL, YELLOW, 0.95)
    for a, b in posts:
        s.tube([(a, b, z), (a, b, z + 1.0)], 0.017, 5)
    for h in (0.52, 1.0):
        s.tube([(-x, y0, z + h), (-x, y1, z + h)], 0.017, 5)
        s.tube([(-x, y1, z + h), (x, y1, z + h)], 0.017, 5)
        s.tube([(x, y1, z + h), (x, y0, z + h)], 0.017, 5)


def lamp_places():
    """Where the lamps of the lattice mast are and how far down they look."""
    return [((i - 1.5) * 0.66, -0.3, LATTICE_LAMPS + (1 - j) * 0.6, 23 + 5 * j)
            for j in range(3) for i in range(4)]


def _head(s):
    z = LATTICE_LAMPS
    s.use(ZINC)
    for side in (-1, 1):
        s.beam((side * 0.15, -0.13, LATTICE - 1.0), (side * 0.15, -0.13, z + 0.98), 0.07, 0.07, (0, -1, 0),
               0.005)
        s.beam((side * 1.3, -0.13, z - 0.92), (side * 1.3, -0.13, z + 0.98), 0.06, 0.06, (0, -1, 0), 0.005)
        s.beam((side * 0.15, 0.12, LATTICE - 0.05), (side * 0.15, -0.1, z + 0.9), 0.04, 0.04, (0, 1, 0), 0.0)
        s.beam((side * 1.27, -0.12, z - 0.9), (side * 0.17, -0.12, z + 0.3), 0.035, 0.035, (0, 1, 0), 0.0)
    for j in range(4):
        s.beam((-1.33, -0.13, z - 0.9 + 0.62 * j), (1.33, -0.13, z - 0.9 + 0.62 * j), 0.05, 0.05, (0, -1, 0),
               0.004)
    for x, y, h, lean in lamp_places():
        s.put(x, y, h, -x * 9, lean)
        strong_lamp(s, 0.25, 0.205, False, 3)
        s.put()
        s.use(STEEL, GREY, 0.95)
        for side in (-1, 1):
            s.beam((x + side * 0.12, y + 0.08, h + 0.02), (x + side * 0.12, -0.12, h + 0.27), 0.03, 0.02,
                   (1, 0, 0), 0.0, ends=False)
    # What the lightning goes for first.
    s.use(ZINC)
    s.tube([(0.15, -0.13, z + 0.95), (0.15, -0.13, z + 1.9)], [0.012, 0.005], 4)
