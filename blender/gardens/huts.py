# SPDX-License-Identifier: GPL-2.0-or-later
"""What the gardeners have built: painted sheds with verandas, greenhouses,
cold frames, a house for hens, beehives, and their fences and hedges. Each
stands on the origin and faces positive z. Imported by allotments.py."""
import math

import numpy as np

import buildings as b
import pavilion
import planting
from pavilion import lapped, overflowing

WHITE = (0.95, 0.94, 0.89)
SAND = (0.84, 0.75, 0.58)
OAK = (0.56, 0.44, 0.33)
FELT, TILES, SLATE = ("plaster", (0.46, 0.46, 0.45)), ("slates", (0.98, 0.62, 0.47)), ("slates", (0.66, 0.7, 0.72))
CLOTHS = ((0.93, 0.91, 0.84), (0.86, 0.5, 0.45), (0.95, 0.82, 0.5), (0.6, 0.72, 0.78))


def _heart(kit, x, y, z, size=0.055):
    """Cut into a shutter or a door: dark, because it is dark behind it."""
    kit.use("plain", (0.12, 0.1, 0.09))
    line = [(0.0, -1.0), (0.85, 0.05), (0.8, 0.6), (0.4, 0.8), (0.0, 0.42), (-0.4, 0.8), (-0.8, 0.6), (-0.85, 0.05)]
    kit.add([(x + px * size, y + py * size, z) for px, py in line], [list(range(8))], [(0, 0)] * 8)


def _opening(kit, x, y, wide, high, trim, cloth, box=True, tones=None, shutters=None):
    """A window: curtains behind its glass, white boards around it, and a box
    of flowers below."""
    with kit.light(0.0):
        b.window(kit, x, y, wide, high, z=-0.05, across=2, up=2, paint=trim, stone=False, sharp=True)
        for s in (-1, 1):
            kit.use("canvas", cloth, size=0.5)
            a, c = sorted((x + s * wide / 2 * 0.94, x + s * wide / 2 * 0.52))
            kit.add([(a, y + 0.05, -0.044), (c, y + 0.05, -0.044),
                     (x + s * wide * 0.14 if s < 0 else c, y + high - 0.04, -0.044),
                     (a if s < 0 else x + s * wide * 0.14, y + high - 0.04, -0.044)], [[0, 1, 2, 3]],
                    [(0, 0), (0.2, 0), (0.3, 1), (0, 1)])
        pavilion._trim(kit, x - wide / 2, y, x + wide / 2, y + high, 0.0, trim, 0.075)
        if shutters:
            for s in (-1, 1):
                at = x + s * (wide / 2 + 0.25)
                kit.use("plain", *shutters).shade(0.05)
                kit.box((at - 0.17, y - 0.03, 0.02), (at + 0.17, y + high + 0.03, 0.055), 0.0, 1)
                _heart(kit, at, y + high * 0.66, 0.057)
        if box:
            with kit.at(x, y - 0.3, 0.13):
                kit.use("plain", trim)
                kit.box((-wide / 2 - 0.05, 0.0, -0.1), (wide / 2 + 0.05, 0.2, 0.11), 0.0, 0)
                overflowing(kit, wide, tones or (planting.RED, planting.WHITE, planting.ROSE))


def _door(kit, x, paint, by, trim, high=1.86, half=0.42):
    with kit.light(0.0):
        b.dark(kit, x - half, 0.05, x + half, high, -0.03)
        for i in range(6):
            kit.use("plain", paint, by).shade(0.06)
            a = x - half + i * half / 3
            kit.box((a + 0.004, 0.06, -0.03), (a + half / 3 - 0.004, high - 0.01, 0.015), 0.0, 1)
        pavilion._trim(kit, x - half, 0.06, x + half, high, 0.0, trim, 0.075)
        _heart(kit, x, 1.45, 0.018, 0.085)
        kit.use("steel", (0.3, 0.3, 0.3))
        for y in (0.45, 1.25):
            kit.box((x - half, y - 0.02, 0.015), (x + 0.1, y + 0.02, 0.024), 0.0, 0)
        kit.block((x + half - 0.09, 0.96, 0.04), (0.04, 0.09, 0.05), 0.0)


def weathercock(kit):
    """A cock of sheet metal on an arrow, over the ridge on the origin."""
    kit.density = 0.0
    kit.use("steel", (0.3, 0.32, 0.32))
    kit.tube([(0, -0.1, 0), (0, 0.72, 0)], 0.016, 5)
    for a in (0, 90):
        with kit.at(0.0, 0.3, 0.0, turn=a + 20):
            kit.box((-0.2, -0.01, -0.01), (0.2, 0.01, 0.01), 0.0, 0)
    with kit.at(0.0, 0.62, 0.0, turn=-28):
        kit.box((-0.42, -0.012, -0.01), (0.42, 0.012, 0.01), 0.0, 0)
        for ring in ([(0.42, -0.06), (0.56, 0.0), (0.42, 0.06)],
                     [(-0.5, 0.07), (-0.44, 0.0), (-0.5, -0.07), (-0.34, -0.05), (-0.3, 0.0),
                                                                  (-0.34, 0.05)]):
            kit.prism(ring, -0.008, 0.008, 0.0)
        kit.use("steel", (0.78, 0.6, 0.28))
        parts = ([(-0.12, 0.05), (0.08, 0.05), (0.19, 0.2), (0.15, 0.3), (-0.02, 0.2), (-0.16, 0.22)],
                 [(0.15, 0.3), (0.19, 0.2), (0.25, 0.34), (0.22, 0.42), (0.14, 0.4)],
                 [(-0.16, 0.22), (-0.12, 0.05), (-0.3, 0.16), (-0.36, 0.36), (-0.27, 0.42), (-0.2, 0.32)])
        for ring in parts:
            kit.prism(ring, -0.012, 0.012, 0.0)
        kit.use("plain", (0.78, 0.24, 0.18))
        kit.prism([(0.13, 0.4), (0.22, 0.42), (0.24, 0.5), (0.19, 0.46), (0.17, 0.52), (0.13, 0.47)], -0.012, 0.012,
                  0.0)
        kit.prism([(0.25, 0.34), (0.32, 0.36), (0.24, 0.39)], -0.012, 0.012, 0.0)


def cabin(kit, wide=3.2, deep=2.8, eave=2.05, ridge=3.0, paint=(1, 1, 1), by="own", trim=WHITE, door=-0.45,
          windows=(0.5,),
          door_paint=None, roof=FELT, veranda=0.0, tones=None, shutters=None, pipe=False, lamp=True, box=True,
          size=0.72,
          board=0.17):
    """A shed somebody spends his Sundays in. `door` and `windows` say where
    they sit, in halves of its front; `veranda` is how deep that is."""
    half = wide / 2
    low = 0.16 if veranda else 0.0
    cloth = CLOTHS[int(kit.rng.integers(len(CLOTHS)))]
    at = door * half
    spots = [(x * half, 0.98, size, 0.8) for x in windows]
    with kit.at(0.0, low, 0.0):
        holes = [(at - 0.42, 0.0, at + 0.42, 1.86)] + [(x - w / 2, y, x + w / 2, y + h) for x, y, w, h in spots]
        kit.density = 20.0
        lapped(kit, -half, half, 0.0, eave, holes, ridge - eave, by, paint, board)
        for s, turn in ((1, 90), (-1, -90)):
            with kit.at(s * half, 0.0, -deep / 2, turn=turn):
                lapped(kit, -deep / 2, deep / 2, 0.0, eave, [(-0.36, 1.0, 0.36, 1.7)], 0.0, by, paint, board)
                _opening(kit, 0.0, 1.0, 0.72, 0.7, trim, cloth, False)
        with kit.at(0.0, 0.0, -deep, turn=180), kit.light(8.0):
            lapped(kit, -half, half, 0.0, eave, (), ridge - eave, by, paint, 0.34)
        with kit.light(0.0):
            kit.use("plain", trim)
            for s in (-1, 1):
                for z in (0.0, -deep):
                    kit.box((s * half - 0.05, 0.0, z - 0.05), (s * half + 0.05, eave, z + 0.05), 0.0, 1)
        _door(kit, at, *(door_paint or (WHITE, "own")), trim)
        for x, y, w, h in spots:
            _opening(kit, x, y, w, h, trim, cloth, box, tones, shutters)
        if lamp:
            with kit.at(at + 0.62, 1.72, 0.03), kit.light(0.0):
                b.wall_lamp(kit)
        # A little round window under the ridge.
        if ridge - eave > 0.8:
            with kit.light(0.0), kit.at(0.0, eave + (ridge - eave) * 0.34, 0.03, tilt=90):
                kit.use("plain", trim)
                kit.turned([(0.2, 0.0), (0.2, 0.03), (0.14, 0.03), (0.14, 0.0)], 12)
                kit.use("plain", (0.5, 0.6, 0.5), "lit")
                kit.disc(0.14, 0.01, 12)
        pavilion._pitched(kit, half, eave, ridge, veranda, -deep, *roof, 0.24, density=6.0)
        if pipe:
            kit.use("steel", (0.34, 0.36, 0.37))
            kit.tube([(half * 0.45, eave + 0.3, -deep * 0.7), (half * 0.45, ridge + 0.55, -deep * 0.7)], 0.07, 7)
            with kit.at(half * 0.45, ridge + 0.62, -deep * 0.7):
                kit.turned([(0.14, 0.0), (0.0, 0.12)], 8)
    if veranda:
        _veranda(kit, half, veranda, eave + low, ridge + low, at, trim)
    else:
        kit.density = 0.0
        kit.use("concrete", (0.86, 0.82, 0.74))
        kit.box((at - 0.5, -0.05, 0.02), (at + 0.5, 0.05, 0.5), 0.02, 0)


def far_cabin(kit, wide=3.2, deep=2.6, eave=2.05, ridge=3.0, paint=(1, 1, 1), by="own", roof=FELT):
    """The same seen from half a hundred metres away."""
    half = wide / 2
    with kit.light(3.0):
        for turn, x, z, long, gable in ((0, 0.0, 0.0, wide, ridge - eave), (180, 0.0, -deep, wide, ridge - eave),
                                        (90, half, -deep / 2, deep, 0.0),
                                        (-90, -half, -deep / 2, deep, 0.0)):
            with kit.at(x, 0.0, z, turn=turn):
                lapped(kit, -long / 2, long / 2, 0.0, eave, (), gable, by, paint, 0.5)
        pavilion._pitched(kit, half, eave, ridge, 0.0, -deep, *roof, 0.24, density=3.0)
    with kit.light(0.0):
        kit.use("plain", WHITE)
        kit.box((-half * 0.62 - 0.07, 0.0, 0.02), (-half * 0.62 + 0.91, 1.95, 0.05), 0.0, 1)
        for x in (half * 0.5,):
            kit.box((x - 0.44, 0.92, 0.02), (x + 0.44, 1.84, 0.05), 0.0, 0)
            b.pane(kit, x - 0.36, 1.0, x + 0.36, 1.76, 0.056)
            kit.use("plain", WHITE)
            kit.box((x - 0.02, 1.0, 0.05), (x + 0.02, 1.76, 0.07), 0.0, 1)
        kit.use("plain", (0.46, 0.56, 0.5))
        kit.box((-half * 0.62, 0.05, 0.05), (-half * 0.62 + 0.84, 1.88, 0.065), 0.0, 1)


def _veranda(kit, half, out, eave, ridge, at, trim):
    """A floor of boards, posts, rails with crosses, and a fretted edge."""
    with kit.light(8.0):
        kit.use("deck", (0.86, 0.76, 0.62))
        kit.box((-half - 0.05, 0.0, 0.0), (half + 0.05, 0.155, out + 0.04), 0.0, 0)
    kit.density = 0.0
    kit.use("timber", (0.72, 0.6, 0.46))
    kit.box((at - 0.5, 0.0, out + 0.04), (at + 0.5, 0.08, out + 0.34), 0.0, 0)
    posts = [-half + 0.05, at - 0.52, at + 0.52, half - 0.05]
    posts = [x for i, x in enumerate(posts) if i in (0, 3) or abs(x) < half - 0.35]
    kit.use("plain", trim)
    for x in posts:
        top = eave - 0.02
        kit.box((x - 0.045, 0.15, out - 0.1), (x + 0.045, top, out - 0.01), 0.0, 1)
        for s in (-1, 1):
            if abs(x + s * 0.3) < half:
                kit.beam((x, top - 0.36, out - 0.055), (x + s * 0.3, top - 0.04, out - 0.055), 0.04, 0.05, 0.0)
    kit.box((-half, eave - 0.1, out - 0.11), (half, eave, out), 0.0, 0)
    for a, c in zip(posts, posts[1:]):
        if a < at < c:
            continue
        for y in (0.3, 0.92):
            kit.box((a, y - 0.03, out - 0.085), (c, y + 0.03, out - 0.025), 0.0, 0)
        count = max(1, round((c - a) / 0.62))
        for i in range(count):
            p, q = a + (c - a) * i / count, a + (c - a) * (i + 1) / count
            for y0, y1 in ((0.33, 0.89), (0.89, 0.33)):
                kit.beam((p, y0, out - 0.055), (q, y1, out - 0.055), 0.03, 0.035, 0.0)
            if i:
                kit.box((p - 0.02, 0.3, out - 0.075), (p + 0.02, 0.92, out - 0.035), 0.0, 1)
    for s in (-1, 1):
        for y in (0.3, 0.6, 0.92):
            kit.box((s * (half - 0.05) - 0.025, y - 0.03, 0.0), (s * (half - 0.05) + 0.025, y + 0.03, out - 0.05), 0.0,
                    2)
    # Boards close the gable over the posts; a saw has been at their edge.
    fall = (ridge - eave) / half
    n = round(half * 2 / 0.16)
    for i in range(n):
        x0, x1 = -half + 2 * half * i / n, -half + 2 * half * (i + 1) / n
        m = (x0 + x1) / 2
        top = ridge - abs(m) * fall - 0.03
        if top - eave < 0.05:
            continue
        kit.use("plain", trim).shade(0.04)
        kit.add([(x0 + 0.006, eave + 0.07, out + 0.02), (m, eave - 0.02, out + 0.02),
                 (x1 - 0.006, eave + 0.07, out + 0.02),
                 (x1 - 0.006, ridge - abs(x1) * fall, out + 0.02), (x0 + 0.006, ridge - abs(x0) * fall, out + 0.02)],
                [[0, 1, 2, 3, 4]], [(0, 0)] * 5)


# --- under glass ---------------------------------------------------------------------------------

def _tomato(kit, high=1.5):
    """Tied to a cane, seen through the glass: its leaves are seen from both
    sides."""
    planting.tint(kit, (0.66, 0.54, 0.38))
    kit.box((-0.012, 0.0, -0.012), (0.012, high + 0.1, 0.012), 0.0, 1)
    for i in range(13):
        a, y = i * planting.TURN, 0.14 + (high - 0.1) * i / 13
        k = 0.75 + 0.35 * y / high
        planting.leaf(kit, (math.sin(a) * 0.04, y, math.cos(a) * 0.04), a, 0.38 - 0.1 * y / high, 0.22, 0.25, 0.9,
                      tuple(t * k for t in (0.22, 0.34, 0.15)), tuple(t * k for t in (0.4, 0.55, 0.25)), True)
    for i in range(7):
        a, y = i * planting.TURN + 0.8, 0.3 + (high - 0.45) * i / 7
        planting.tint(kit, (0.88, 0.22, 0.14) if y < high * 0.72 else (0.9, 0.58, 0.2), 0.06)
        with kit.at(math.sin(a) * 0.13, y, math.cos(a) * 0.13):
            kit.turned([(0.0, -0.045), (0.055, 0.0), (0.0, 0.045)], 5)


def glasshouse(walls, kit, wide=2.8, deep=5.2, eave=1.62, ridge=2.55):
    """White bars on a low wall of brick, tomatoes inside. Glass one only sees
    where it throws the sky back: a few slanting streaks."""
    half, sill = wide / 2, 0.42
    with walls.light(7.0):
        for turn, x, z, long in ((0, 0.0, 0.0, wide), (90, half, -deep / 2, deep), (-90, -half, -deep / 2, deep),
                                 (180, 0.0, -deep, wide)):
            with walls.at(x, 0.0, z, turn=turn):
                holes = [(-0.42, 0.0, 0.42, sill)] if turn == 0 else ()
                b.wall(walls, -long / 2, long / 2, -0.05, sill, holes, paint=(0.9, 0.72, 0.62), deep=0.1)
        # Its other side, seen through the glass.
        for turn, x, z, long in ((90, -half + 0.1, -deep / 2, deep), (-90, half - 0.1, -deep / 2, deep),
                                 (0, 0.0, -deep + 0.1, wide - 0.2)):
            with walls.at(x, 0.0, z, turn=turn), walls.light(0.0):
                b.wall(walls, -long / 2, long / 2, 0.0, sill, paint=(0.9, 0.72, 0.62))
    kit.density = 0.0
    kit.use("concrete", (0.9, 0.87, 0.8))
    for s in (-1, 1):
        kit.box((s * half - 0.07, sill, -deep - 0.05), (s * half + 0.05 * s, sill + 0.05, 0.05), 0.0, 2)
        kit.box((min(s * 0.42, s * half), sill, -0.08), (max(s * 0.42, s * half), sill + 0.05, 0.05), 0.0, 0)
    # The bars.
    kit.use("plain", WHITE)
    t = 0.02
    for end in (0.0, -deep):
        for i in range(7):
            x = -half + wide * i / 6
            top = eave + (ridge - eave) * (1 - abs(x) / half)
            kit.box((x - t, 0.0 if end == 0.0 and abs(x) < 0.5 else sill, end - 0.02), (x + t, top, end + 0.025), 0.0,
                    1)
        for s in (-1, 1):
            kit.beam((s * half, eave, end), (0.0, ridge, end), 0.06, 0.06, 0.0)
        kit.box((-half, eave - 0.025, end - 0.02), (half, eave + 0.025, end + 0.03), 0.0, 0)
    count = 8
    for i in range(1, count):
        z = -deep * i / count
        for s in (-1, 1):
            kit.box((s * half - t, sill, z - t), (s * half + t, eave, z + t), 0.0, 1)
            kit.beam((s * half, eave, z), (0.0, ridge, z), 0.034, 0.034, 0.0)
    for x, y in ((-half, eave), (half, eave), (0.0, ridge)):
        kit.box((x - 0.035, y - 0.035, -deep), (x + 0.035, y + 0.035, 0.03), 0.0, 2)
    for s in (-1, 1):
        kit.beam((s * half * 0.5, (eave + ridge) / 2, 0.0), (s * half * 0.5, (eave + ridge) / 2, -deep), 0.03, 0.03,
                 0.0)
    # One light of the roof stands open.
    with kit.at(half * 0.42, eave + (ridge - eave) * 0.62, -deep * 0.44, roll=-8):
        for box in ((-0.5, -0.02, -0.34, 0.1, 0.02, -0.3), (-0.5, -0.02, 0.3, 0.1, 0.02, 0.34),
                    (0.06, -0.02, -0.34, 0.1, 0.02, 0.34)):
            kit.box(box[:3], box[3:], 0.0)
    # A bulb for those who cannot stop in the evening.
    kit.use("rubber")
    kit.tube([(0.0, ridge, -deep / 2), (0.0, ridge - 0.42, -deep / 2)], 0.008, 3)
    with kit.at(0.0, ridge - 0.5, -deep / 2):
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, -0.07), (0.06, -0.02), (0.045, 0.05), (0.0, 0.09)], 7)
    # The ball at the peak.
    with kit.at(0.0, ridge + 0.1, 0.0):
        kit.turned([(0.02, -0.12), (0.05, -0.03), (0.05, 0.03), (0.0, 0.16)], 7)
    # What the sky leaves on the glass.
    def streak(a, c, d, e):
        kit.use("plain", (0.86, 0.93, 0.95)).shade(0.03)
        kit.add([a, c, d, e], [[0, 1, 2, 3]], [(0, 0)] * 4)
    for x, y, wide_, high in ((-1.02, 0.72, 0.03, 0.5), (-0.93, 0.9, 0.014, 0.4), (0.72, 0.86, 0.03, 0.5),
                              (0.82, 0.8, 0.014, 0.4)):
        streak((x, y, 0.012), (x + wide_, y, 0.012), (x + wide_ + 0.16, y + high, 0.012), (x + 0.16, y + high, 0.012))
    rise = (ridge - eave) / half
    for s in (-1, 1):
        for z in (-0.5, -0.62, -2.7, -3.9, -4.02):
            long = 0.07 if z in (-0.5, -2.7, -3.9) else 0.025
            p = [(s * half * 0.88, z), (s * half * 0.88, z - long), (s * half * 0.2, z - long - 0.3),
                 (s * half * 0.2, z - 0.3)]
            ring = [(x, eave + (half - abs(x)) * rise + 0.03, q) for x, q in p]
            streak(*(ring if s > 0 else ring[::-1]))
    # Earth on both sides of a path, tomatoes, a shelf with pots.
    for s in (-1, 1):
        kit.use("bark", (0.52, 0.38, 0.28))
        a, c = sorted((s * 0.45, s * (half - 0.1)))
        kit.box((a, 0.0, -deep + 0.1), (c, 0.16, -0.12), 0.0, 2)
        for i in range(7):
            with kit.at(s * (0.72 + 0.14 * (i % 2)), 0.14, -0.55 - i * (deep - 0.9) / 6.4, turn=kit.between(0, 360)):
                kit.use("plain")
                _tomato(kit, kit.between(1.25, 1.55))


def cold_frame(kit, wide=1.5, deep=0.95):
    """A box under an old window that is propped up; seedlings inside."""
    kit.density = 0.0
    kit.use("timber", (0.8, 0.68, 0.52))
    kit.box((-wide / 2, -0.03, -0.03), (wide / 2, 0.24, 0.0), 0.0, 0)
    kit.box((-wide / 2, -0.03, -deep), (wide / 2, 0.42, -deep + 0.03), 0.0, 0)
    for s in (-1, 1):
        x = s * wide / 2
        ring = [(x, -0.03, 0.0), (x, -0.03, -deep), (x, 0.42, -deep), (x, 0.24, 0.0)]
        for r in (ring, ring[::-1]):
            kit.add(r, [[0, 1, 2, 3]], [(p[2], p[1]) for p in r])
    kit.use("bark", (0.5, 0.37, 0.27))
    kit.add([(-wide / 2, 0.12, 0.0), (wide / 2, 0.12, 0.0), (wide / 2, 0.12, -deep), (-wide / 2, 0.12, -deep)],
            [[0, 1, 2, 3]],
            [(0, 0), (wide, 0), (wide, deep), (0, deep)])
    kit.use("plain")
    for i in range(round(wide * 9)):
        x, z = -wide / 2 + 0.14 + (i // 3) * 0.3, -0.18 - 0.28 * (i % 3)
        if x > wide / 2 - 0.1:
            break
        for k in range(3):
            planting.leaf(kit, (x, 0.12, z), i + k * 2.1, 0.13, 0.08, 0.5, 0.6, (0.34, 0.48, 0.2), (0.6, 0.76, 0.34),
                          True)
    with kit.at(0.0, 0.44, -deep, tilt=-20):
        kit.use("plain", WHITE)
        for x in (-wide / 2 + 0.03, 0.0, wide / 2 - 0.03):
            kit.box((x - 0.028, -0.015, 0.0), (x + 0.028, 0.02, deep + 0.05), 0.0, 2)
        for z in (0.03, deep * 0.5, deep + 0.03):
            kit.box((-wide / 2, -0.015, z - 0.028), (wide / 2, 0.02, z + 0.028), 0.0, 0)
        kit.use("plain", (0.86, 0.93, 0.95))
        for x in (-wide * 0.3, wide * 0.2):
            kit.add([(x, 0.012, deep * 0.9), (x + 0.1, 0.012, deep * 0.9), (x + 0.26, 0.012, 0.1),
                     (x + 0.16, 0.012, 0.1)], [[0, 1, 2, 3]],
                    [(0, 0)] * 4)
    kit.use("timber", OAK)
    kit.tube([(wide * 0.3, 0.2, -0.02), (wide * 0.3, 0.72, 0.02)], 0.014, 4)


# --- for animals -----------------------------------------------------------------------------------

def hen_house(kit):
    """On legs, with a ramp to its hatch and boxes for the eggs at its side."""
    kit.density = 0.0
    half, deep, floor, eave, ridge = 0.85, 1.3, 0.55, 1.45, 2.05
    kit.use("timber", OAK)
    for x in (-half + 0.08, half - 0.08):
        for z in (-0.08, -deep + 0.08):
            kit.box((x - 0.045, -0.05, z - 0.045), (x + 0.045, floor, z + 0.045), 0.0, 1)
    with kit.at(0.0, floor, 0.0):
        lapped(kit, -half, half, 0.0, eave - floor, [(-0.55, 0.04, -0.15, 0.56)], ridge - eave, "third", (1, 1, 1),
               0.15)
        for s, turn in ((1, 90), (-1, -90)):
            with kit.at(s * half, 0.0, -deep / 2, turn=turn):
                lapped(kit, -deep / 2, deep / 2, 0.0, eave - floor, (), 0.0, "third", (1, 1, 1), 0.15)
        b.dark(kit, -0.55, 0.04, -0.15, 0.56, -0.02)
        pavilion._trim(kit, -0.55, 0.04, -0.15, 0.56, 0.0, WHITE, 0.05)
        pavilion._trim(kit, 0.2, 0.3, 0.62, 0.62, 0.0, WHITE, 0.05)
        b.pane(kit, 0.2, 0.3, 0.62, 0.62, 0.0, "glass")
        kit.use("plain", WHITE)
        for s in (-1, 1):
            kit.box((s * half - 0.035, 0.0, -0.03), (s * half + 0.035, eave - floor, 0.04), 0.0, 1)
        pavilion._pitched(kit, half, eave - floor, ridge - floor, 0.0, -deep, *TILES, 0.16, density=0.0)
        # The ramp.
        kit.use("timber", (0.74, 0.62, 0.46))
        kit.beam((-0.35, 0.03, 0.02), (-0.35, -floor + 0.02, 1.15), 0.34, 0.03, 0.0)
        for i in range(6):
            t = (i + 0.5) / 6
            kit.box((-0.5, 0.045 - floor * t, 1.13 * t), (-0.2, 0.07 - floor * t, 1.13 * t + 0.03), 0.0, 0)
        # The nests.
        kit.use("plain", (1, 1, 1), "third")
        kit.box((half, 0.1, -deep + 0.15), (half + 0.34, 0.42, -0.2), 0.0, 2)
        kit.use("timber", (0.6, 0.5, 0.38))
        kit.box((half - 0.02, 0.42, -deep + 0.1), (half + 0.4, 0.46, -0.15), 0.0, 2)


def hive(kit, tone, high=2):
    """Boxes on a stand, a board to land on, a roof of tin with a stone."""
    kit.density = 0.0
    kit.use("timber", OAK)
    for x in (-0.2, 0.2):
        kit.box((x - 0.04, -0.03, -0.26), (x + 0.04, 0.3, 0.2), 0.0, 1)
    kit.use("plain", tone)
    kit.box((-0.27, 0.3, -0.27), (0.27, 0.36, 0.36), 0.0, 0)
    for i in range(high):
        y = 0.38 + i * 0.27
        kit.use("plain", tone if i % 2 == 0 else tuple(min(t * 1.12, 0.97) for t in tone)).shade(0.03)
        kit.box((-0.25, y, -0.25), (0.25, y + 0.26, 0.25), 0.012, 0)
        kit.use("plain", tuple(t * 0.6 for t in tone))
        kit.box((-0.06, y + 0.15, 0.25), (0.06, y + 0.18, 0.256), 0.0, 0)
    kit.use("plain", (0.12, 0.1, 0.08))
    kit.box((-0.16, 0.38, 0.245), (0.16, 0.405, 0.256), 0.0, 0)
    top = 0.38 + high * 0.27
    kit.use("steel", (0.82, 0.84, 0.84))
    kit.box((-0.29, top, -0.29), (0.29, top + 0.07, 0.29), 0.0, 0)
    kit.use("concrete", (0.75, 0.72, 0.66))
    kit.box((-0.1, top + 0.07, -0.07), (0.08, top + 0.14, 0.06), 0.02, 0, 0.01)


# --- what lies between the plots ----------------------------------------------------------------------

def pales(kit, x0, x1, high=0.82, paint=WHITE, by="own", step=0.13):
    """Painted pickets with round heads on two rails, flat where it does not
    show."""
    kit.density = 0.0
    kit.use("plain", tuple(t * 0.92 for t in paint), by)
    for y in (0.22, high - 0.22):
        kit.box((x0, y - 0.03, -0.045), (x1, y + 0.03, -0.015), 0.0, 0)
    count = max(2, round((x1 - x0) / step))
    for i in range(count):
        x = x0 + (i + 0.5) * (x1 - x0) / count
        kit.use("plain", paint, by).shade(0.05)
        top = high + kit.between(-0.015, 0.015)
        w = step * 0.33
        ring = [(x - w, 0.03), (x + w, 0.03), (x + w, top - 0.07), (x, top), (x - w, top - 0.07)]
        kit.add([(px, py, 0.0) for px, py in ring], [[0, 1, 2, 3, 4]], ring)
        kit.add([(px, py, -0.015) for px, py in ring[::-1]], [[0, 1, 2, 3, 4]], ring)
    kit.use("plain", tuple(t * 0.92 for t in paint), by)
    for x in np.linspace(x0, x1, max(2, round((x1 - x0) / 2.2) + 1)):
        kit.box((x - 0.04, -0.05, -0.1), (x + 0.04, high + 0.05, -0.02), 0.0, 1)


def wire(kit, x0, x1, high=0.95):
    """Wire netting between posts of chestnut: a few lines of it are enough."""
    kit.density = 0.0
    for x in np.linspace(x0, x1, max(2, round((x1 - x0) / 2.0) + 1)):
        kit.use("timber", (0.62, 0.5, 0.38)).shade(0.1)
        with kit.at(x, 0.0, 0.0, roll=kit.between(-3, 3)):
            kit.tube([(0, -0.1, 0), (0, high + 0.07, 0)], 0.036, 5)
    kit.use("steel", (0.62, 0.66, 0.64))
    for y in (0.08, high * 0.5, high):
        kit.tube([(x0, y, 0.0), (x1, y, 0.0)], 0.006, 3, caps=False)
    count = round((x1 - x0) / 0.36)
    for i in range(count):
        a, c = x0 + (x1 - x0) * i / count, x0 + (x1 - x0) * (i + 1) / count
        kit.beam((a, 0.08, 0.0), (c, high, 0.0), 0.005, 0.005, 0.0)
        kit.beam((a, high, 0.0), (c, 0.08, 0.0), 0.005, 0.005, 0.0)


def small_gate(kit, wide=1.1, high=0.95, paint=WHITE, by="own", open_=0.0):
    """A gate of pickets between two posts; its sill lies on the origin."""
    kit.density = 0.0
    kit.use("plain", tuple(t * 0.94 for t in paint), by)
    for s in (-1, 1):
        kit.box((s * (wide / 2 + 0.05) - 0.055, -0.05, -0.055), (s * (wide / 2 + 0.05) + 0.055, high + 0.16, 0.055),
                0.0, 1)
        with kit.at(s * (wide / 2 + 0.05), high + 0.16, 0.0):
            kit.turned([(0.065, 0.0), (0.065, 0.03), (0.03, 0.05), (0.05, 0.09), (0.0, 0.14)], 7)
    with kit.at(-wide / 2, 0.0, 0.0, turn=-open_):
        n = 7
        for y in (0.24, high - 0.26):
            kit.box((0.02, y - 0.03, -0.04), (wide - 0.02, y + 0.03, -0.01), 0.0, 0)
        kit.beam((0.05, 0.26, -0.025), (wide - 0.05, high - 0.28, -0.025), 0.025, 0.05, 0.0)
        for i in range(n):
            x = 0.03 + (i + 0.5) * (wide - 0.06) / n
            top = high - 0.12 + 0.13 * math.sin(math.pi * (i + 0.5) / n)
            kit.use("plain", paint, by).shade(0.05)
            kit.box((x - 0.045, 0.06, -0.01), (x + 0.045, top, 0.012), 0.0, 1)
