# SPDX-License-Identifier: GPL-2.0-or-later
"""The workshops of the yard: gabled halls with sliding doors, one of them
open, a shop under a saw-tooth roof, a store with its dock, plain halls for
further away. Imported by works_together.py.

As in blender/harbour/buildings.py a building is written into two kits at
once, `walls` for its brick and `kit` for all the rest; it stands with the
middle of its front on the origin and faces positive z."""
import math

import numpy as np

import buildings as b
import cargo
import works_inside
from tall_kit import COPING, arched, bar, hood, hung_lamp, iron_window, rail, sill, teeth

## Darker bricks at the foot of a wall, paler ones over openings.
FOOT = (0.52, 0.31, 0.25)
PALE = (0.94, 0.72, 0.52)
IRON = (0.3, 0.33, 0.33)
GUTTER = (0.42, 0.45, 0.45)


def pier(walls, x, low, high, wide=0.5, out=0.1, tint=b.BRICK[0], cap=True, by="own"):
    """A flat pillar on a wall, its head a little wider."""
    with walls.light(0.0):
        walls.use("brick", tint, by)
        walls.box((x - wide / 2, low, -0.05), (x + wide / 2, high, out), 0.0, 1)
        walls.use("brick", FOOT)
        walls.box((x - wide / 2 - 0.04, low, -0.05), (x + wide / 2 + 0.04, low + 0.55, out + 0.05), 0.0, 1)
        if cap:
            walls.use("brick", tint, by)
            walls.box((x - wide / 2 - 0.05, high - 0.2, -0.05), (x + wide / 2 + 0.05, high, out + 0.06), 0.0, 0)


def foot(walls, x0, x1, holes=(), high=0.5, out=0.06):
    """The darker bricks at the bottom of a wall, left out where a door is."""
    gaps = sorted((h[0], h[2]) for h in holes if h[1] < high)
    at = x0
    with walls.light(0.0):
        walls.use("brick", FOOT)
        for a, c in [*gaps, (x1, x1)]:
            if a - at > 0.05:
                walls.box((at, 0.0, -0.04), (a, high, out), 0.0, 0)
            at = c


def leaf(kit, x0, x1, low, high, z, by="accent", paint=(1, 1, 1), glazed=True, near=True):
    """One leaf of a sliding door: a frame, boards in it, panes at the top and
    a brace across."""
    wide = x1 - x0
    dull = tuple(v * 0.86 for v in paint)
    top = high - 1.05 if glazed else high
    count = max(3, round(wide / 0.19))
    step = wide / count
    if near:
        for i in range(count):
            kit.use("timber", paint, by).shade(0.07)
            kit.box((x0 + i * step + 0.004, low, z - 0.03), (x0 + (i + 1) * step - 0.004, top, z), 0.0, 1)
    else:
        kit.use("timber", paint, by)
        kit.box((x0, low, z - 0.03), (x1, top, z), 0.0, 1)
    kit.use("timber", dull, by)
    t = 0.14
    for a, c in ((x0, x0 + t), (x1 - t, x1)):
        kit.box((a, low, z), (c, high, z + 0.045), 0.006 if near else 0.0, 1)
    middle = low + (top - low) * 0.48
    for y in (low + 0.02, middle, top - t, *((high - t,) if glazed else ())):
        kit.box((x0 + t, y, z), (x1 - t, y + t, z + 0.045), 0.006 if near else 0.0, 0)
    if near:
        for y0, y1 in ((low + 0.02 + t, middle), (middle + t, top - t)):
            kit.beam((x0 + t, y0, z + 0.02), (x1 - t, y1, z + 0.02), 0.035, 0.12, 0.0)
    if glazed:
        b.pane(kit, x0 + t, top, x1 - t, high - t, z + 0.012)
        kit.use("timber", dull, by)
        panes = max(2, round(wide / 0.55))
        for i in range(1, panes):
            x = x0 + t + (wide - 2 * t) * i / panes
            kit.box((x - 0.025, top, z + 0.012), (x + 0.025, high - t, z + 0.045), 0.0, 1)
        y = (top + high - t) / 2
        kit.box((x0 + t, y - 0.02, z + 0.012), (x1 - t, y + 0.02, z + 0.04), 0.0, 0)
    if near:
        kit.use("iron", (0.8, 0.78, 0.75))
        x = x1 - 0.28
        kit.tube([(x, 1.0, z + 0.05), (x, 1.02, z + 0.1), (x, 1.26, z + 0.1), (x, 1.28, z + 0.05)], 0.014, 5)


def slide(kit, x0, x1, low, high, z=0.14, open_=0.0, leaves=2, reach=None, **more):
    """A sliding door over the opening from x0 to x1: its leaves hang from an
    iron rail on rollers, drawn aside by `open_` of their width."""
    with kit.light(0.0):
        half = (x1 - x0) / leaves + 0.08
        places = [(x0 - 0.1, x0 - 0.1 + half), (x1 + 0.1 - half, x1 + 0.1)] if leaves == 2 else [(x0 - 0.1, x1 + 0.1)]
        for i, (a, c) in enumerate(places):
            move = open_ * (c - a) * (-1 if i == 0 and leaves == 2 else 1)
            a, c = a + move, c + move
            leaf(kit, a, c, low + 0.04, high + 0.06, z, **more)
            kit.use("iron", (0.62, 0.6, 0.58))
            for x in (a + 0.3, c - 0.3):
                kit.box((x - 0.04, high - 0.1, z + 0.045), (x + 0.04, high + 0.3, z + 0.065), 0.0, 1)
                with kit.at(x, high + 0.28, z + 0.02, tilt=90):
                    kit.turned([(0.0, -0.02), (0.085, -0.02), (0.085, 0.03), (0.0, 0.03)], 8)
        reach = reach if reach is not None else open_ * half + 0.15
        kit.use("iron", (0.7, 0.68, 0.65))
        kit.box((x0 - reach, high + 0.17, z - 0.02), (x1 + reach, high + 0.23, z + 0.02), 0.0, 0)
        for x in np.linspace(x0 - reach + 0.2, x1 + reach - 0.2, max(3, round((x1 - x0 + 2 * reach) / 1.1))):
            kit.box((x - 0.03, high + 0.15, -0.02), (x + 0.03, high + 0.3, z + 0.03), 0.0, 2)


def coping(walls, kit, half, eave, ridge, steps=13, tint=b.BRICK[0], by="own"):
    """What ends a gable above its roof: a parapet with stone on it, and a
    frieze of bricks that climbs along under it."""
    slope = (ridge - eave) / half
    with walls.light(0.0), kit.light(0.0):
        for s in (-1, 1):
            walls.use("brick", tint, by)
            for i in range(steps):
                t = (i + 0.5) / steps
                x, y = s * half * (1 - t), eave + (ridge - eave) * t
                w = half / steps * 0.5
                walls.box((x - w / 2, y - 0.5, -0.02), (x + w / 2, y - 0.2, 0.075), 0.0, 1)
            low, top = np.array((s * (half + 0.16), eave - 0.14 * slope)), np.array((0.0, ridge))
            # The strip of wall between frieze and stone, a little forward.
            a, c = (low, top) if s < 0 else (top, low)
            walls.solid([(a[0], a[1] - 0.24, -0.3), (c[0], c[1] - 0.24, -0.3), (c[0], c[1] + 0.14, -0.3),
                         (a[0], a[1] + 0.14, -0.3), (a[0], a[1] - 0.24, 0.1), (c[0], c[1] - 0.24, 0.1),
                         (c[0], c[1] + 0.14, 0.1), (a[0], a[1] + 0.14, 0.1)],
                        [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 0.0)
            kit.use("concrete", COPING)
            kit.solid([(a[0], a[1] + 0.14, -0.38), (c[0], c[1] + 0.14, -0.38), (c[0], c[1] + 0.26, -0.38),
                       (a[0], a[1] + 0.26, -0.38), (a[0], a[1] + 0.14, 0.17), (c[0], c[1] + 0.14, 0.17),
                       (c[0], c[1] + 0.26, 0.17), (a[0], a[1] + 0.26, 0.17)],
                      [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 0.0, 0)
            kit.box((s * (half + 0.02) - 0.26, eave - 0.22 * slope - 0.3, -0.4),
                    (s * (half + 0.02) + 0.26, eave + 0.02, 0.2), 0.02, 1)
        kit.solid([(-0.34, ridge - 0.02, -0.4), (0.34, ridge - 0.02, -0.4), (0.34, ridge + 0.3, -0.4),
                   (0.0, ridge + 0.5, -0.4), (-0.34, ridge + 0.3, -0.4), (-0.34, ridge - 0.02, 0.2),
                   (0.34, ridge - 0.02, 0.2), (0.34, ridge + 0.3, 0.2), (0.0, ridge + 0.5, 0.2),
                   (-0.34, ridge + 0.3, 0.2)],
                  [(4, 3, 2, 1, 0), (5, 6, 7, 8, 9), (0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (3, 4, 9, 8),
                   (4, 0, 5, 9)], 0.02, 0)


def monitor(kit, y, z0, z1, half=0.85, high=0.75, paint=(0.66, 0.7, 0.7)):
    """A raised strip of glass along a ridge, lit from inside at night."""
    with kit.light(0.0):
        for s in (-1, 1):
            with kit.at(s * half, 0.0, (z0 + z1) / 2, turn=90 * s):
                long = (z0 - z1) / 2
                b.pane(kit, -long, y - 0.15, long, y + high, 0.0)
                kit.use("steel", paint)
                for x in np.linspace(-long, long, max(3, round(long * 2 / 0.8))):
                    kit.box((x - 0.03, y - 0.3, 0.0), (x + 0.03, y + high, 0.04), 0.0, 1)
                kit.box((-long, y - 0.35, -0.02), (long, y - 0.12, 0.05), 0.0, 0)
            kit.use("slates", b.SLATE)
            rows = [[(s * (half + 0.2), y + high - 0.06, z0 + 0.2), (s * (half + 0.2), y + high - 0.06, z1 - 0.2)],
                    [(0.0, y + high + 0.32, z0 + 0.2), (0.0, y + high + 0.32, z1 - 0.2)]]
            kit.surface(rows, flip=s < 0)
        kit.use("slates", (0.62, 0.64, 0.68))
        for z, out in ((z0, 1), (z1, -1)):
            with kit.at(0.0, 0.0, z, turn=0 if out > 0 else 180):
                kit.add([(-half, y - 0.6, 0.0), (half, y - 0.6, 0.0), (half, y + high, 0.0), (0.0, y + high + 0.3, 0.0),
                         (-half, y + high, 0.0)], [[0, 1, 2, 3, 4]],
                        [(-half, 0), (half, 0), (half, high), (0, high + 0.3), (-half, high)])


def gable_hall(walls, kit, wide, kind, deep=19.0, eave=4.75, ridge=8.0, dense=9.0, tint=(1, 1, 1), by="third",
               lamp=True):
    """A hall whose gable looks at the yard. `kind`: "open", its doors drawn
    aside and people's work to be seen; "doors", closed; "window", a tall
    window of cast iron and a small door. The game says what its bricks look
    like."""
    half = wide / 2
    side = half - 1.35
    small = [(s * side - 0.55, 1.15, s * side + 0.55, 3.55, 0.3) for s in (-1, 1)]
    g = 1.95
    if kind == "window":
        big = (-1.75, 1.15, 1.75, 5.5, 1.5)
        door = (small[1][0] - 0.05, 0.0, small[1][2] + 0.05, 2.75, 0.34)
        holes = [big, small[0], door]
    else:
        big = (-g, 0.0, g, 3.95, 0.55)
        holes = [big, *small]
    eye = ridge - 1.75 if kind != "window" else None
    with walls.light(dense):
        arched(walls, -half, half, 0.0, eave, [h for h in holes if h[3] < eave], paint=tint, by=by,
               gable=ridge - eave) if kind != "window" else \
                _tall_gable(walls, half, eave, ridge, holes, tint, by)
    for s in (-1, 1):
        pier(walls, s * half, 0.0, eave - 0.1, 0.7, tint=tint, by=by)
        pier(walls, s * (g + 0.5 if kind != "window" else 2.25), 0.0, eave - 0.1, 0.42, 0.08, tint, by=by)
    foot(walls, -half + 0.35, half - 0.35, holes)
    with walls.light(0.0):
        for h in holes:
            walls.use("brick", PALE)
            hood(walls, h, wide=0.24, out=0.045, parts=8)
        walls.use("brick", tint, by)
        edge = 2.5 if kind == "window" else 0.0
        for a, c in ((-half + 0.35, -edge), (edge, half - 0.35)) if edge else ((-half + 0.35, half - 0.35),):
            walls.box((a, eave - 0.3, -0.04), (c, eave - 0.1, 0.1), 0.0, 0)
            teeth(walls, a, c, eave - 0.5, round((c - a) / 0.42), 0.2, 0.08)
    with kit.light(0.0):
        for h in holes:
            if h[1] > 0.5:
                sill(kit, h)
                near = h is big
                # The large one is always lit.
                kit.asleep, asleep = 0.0 if near else kit.asleep, kit.asleep
                iron_window(kit, h, across=5 if near else 3, up=7 if near else 5, paint=IRON, whole=True,
                            thin=0.045 if near else 0.035)
                kit.asleep = asleep
    if kind == "window":
        small_door(kit, holes[2])
    elif kind == "doors":
        b.dark(kit, -g - 0.1, 0.0, g + 0.1, 4.0, -0.05)
        slide(kit, -g, g, 0.0, 3.95, reach=1.3)
    else:
        slide(kit, -g, g, 0.0, 3.95, open_=0.86, z=0.16)
        works_inside.hall(walls, kit, half - 0.3, eave, 9.5)
    if eye and kind == "open":
        clock(kit, 0.0, eye + 0.05, 0.0)
        with kit.light(0.0), kit.at(0.0, eye + 1.06, 0.03):
            hung_lamp(kit, 0.6, 0.8)
    elif eye:
        with kit.light(0.0):
            with kit.at(0.0, eye, 0.0, tilt=90):
                kit.use("concrete", COPING)
                kit.turned([(0.62, -0.04), (0.62, 0.07), (0.46, 0.07), (0.46, 0.0)], 18)
            with kit.at(0.0, eye, 0.03, tilt=90):
                kit.use("plain", (0.5, 0.2, 0.3), "lit")
                kit.disc(0.47, 0.0, 18)
            kit.use("plain", IRON)
            for k in range(3):
                with kit.at(0.0, eye, 0.045, roll=k * 60):
                    kit.box((-0.46, -0.02, -0.01), (0.46, 0.02, 0.02), 0.0)
    coping(walls, kit, half, eave, ridge, tint=tint, by=by)
    if lamp:
        with kit.at(0.0, 4.35 if kind != "window" else 3.1, 0.06, 0.0) if kind != "window" \
                else kit.at(side, 3.2, 0.06), kit.light(0.0):
            hung_lamp(kit, 0.62)
    if kind == "open":
        lit_roof(kit, half, eave, ridge, -0.3, -deep)
    else:
        b.roof(kit, half, eave, ridge, -0.45, -deep, over=0.0, density=3.0)
    monitor(kit, ridge, -3.0, -deep + 2.5)
    with walls.light(1.5):
        with walls.at(0.0, 0.0, -deep, turn=180):
            b.wall(walls, -half, half, 0.0, eave, paint=tint, by=by, gable=ridge - eave)


def lit_roof(kit, half, eave, ridge, front, back, lights=5, low=0.3, high=0.72):
    """A roof with windows in both slopes through which the sun falls into the
    hall. They have bars and no glass: a pane would keep the light out while
    it is baked, and from outside nobody can tell."""
    slope = lambda s, t, drop=0.0: (s * half * (1 - t), eave + (ridge - eave) * t - drop)
    long = front - back
    gap = long / lights
    for s in (-1, 1):
        parts = [(0.0, low, front, back), (high, 1.0, front, back)]
        holes = []
        for i in range(lights):
            z = front - gap * (i + 0.5)
            holes.append((z + gap * 0.34, z - gap * 0.34))
            parts.append((low, high, front - gap * i, z + gap * 0.34))
            parts.append((low, high, z - gap * 0.34, front - gap * (i + 1)))
        for t0, t1, z0, z1 in parts:
            for drop, layer, paint in ((0.0, "slates", b.SLATE), (0.06, "timber", (0.86, 0.82, 0.74))):
                with kit.light(2.5 if drop == 0.0 else 1.5):
                    kit.use(layer, paint)
                    rows = [[(*slope(s, t, drop), z0), (*slope(s, t, drop), z1)] for t in (t0, t1)]
                    kit.surface(rows, flip=(s < 0) == (drop == 0.0))
        with kit.light(0.0):
            for z0, z1 in holes:
                kit.use("steel", (0.62, 0.66, 0.66))
                for z in np.linspace(z0, z1, 5):
                    bar(kit, (*slope(s, low - 0.01), z), (*slope(s, high + 0.01), z), 0.06, 0.1)
                for t in (low, (low + high) / 2, high):
                    bar(kit, (*slope(s, t), z0), (*slope(s, t), z1), 0.06, 0.08)
    with kit.light(0.0):
        kit.use("slates", tuple(c * 0.85 for c in b.SLATE))
        kit.tube([(0.0, ridge, front), (0.0, ridge, back)], 0.1, 6)


def clock(kit, x, y, z, radius=0.72):
    """A clock in a ring of stone: strokes instead of numbers."""
    with kit.light(0.0):
        with kit.at(x, y, z, tilt=90):
            kit.use("concrete", COPING)
            kit.turned([(radius + 0.16, -0.04), (radius + 0.16, 0.09), (radius, 0.09), (radius, 0.0)], 24)
            kit.use("plain", (0.95, 0.93, 0.86))
            kit.disc(radius + 0.01, 0.03, 24)
        kit.use("plain", (0.12, 0.13, 0.14))
        for k in range(12):
            with kit.at(x, y, z + 0.034, roll=-30.0 * k):
                long, wide = (0.2, 0.06) if k % 3 == 0 else (0.13, 0.035)
                kit.box((-wide / 2, radius * 0.92 - long, 0.0), (wide / 2, radius * 0.92, 0.008), 0.0)
        for turn, long, wide in ((-305.0, 0.56, 0.07), (-60.0, 0.84, 0.045)):
            with kit.at(x, y, z + 0.045, roll=turn):
                kit.box((-wide / 2, -0.1, 0.0), (wide / 2, radius * long, 0.01), 0.0)


def painted_sign(kit, x, y, wide, high, z=0.012):
    """A field painted on a wall long ago: a wheel with teeth between two
    bands, and no words."""
    with kit.light(6.0):
        kit.use("plaster", (0.84, 0.81, 0.72))
        kit.box((x - wide / 2, y, z - 0.03), (x + wide / 2, y + high, z), 0.0, 0)
    with kit.light(0.0):
        kit.use("plaster", (0.9, 0.9, 0.9), by="accent")
        t = high * 0.09
        for low in (y + t * 0.6, y + high - t * 1.6):
            kit.box((x - wide / 2 + t * 0.6, low, z - 0.01), (x + wide / 2 - t * 0.6, low + t, z + 0.004), 0.0, 0)
        r = high * 0.27
        with kit.at(x, y + high / 2, z, tilt=90):
            kit.turned([(r, 0.004), (r * 0.66, 0.004)], 26)
            kit.turned([(r * 0.26, 0.004), (0.0, 0.004)], 14)
            for k in range(13):
                with kit.at(turn=k * 360.0 / 13):
                    kit.box((-r * 0.11, 0.0, r * 0.97), (r * 0.11, 0.004, r * 1.2), 0.0)
            for k in range(5):
                with kit.at(turn=k * 72.0):
                    kit.box((-r * 0.07, 0.0, r * 0.2), (r * 0.07, 0.004, r * 0.7), 0.0)
        for s in (-1, 1):
            for k in range(3):
                kit.box((x + s * (r * 1.5 + k * r * 0.55) - r * 0.13, y + high / 2 - r * 0.13, z - 0.01),
                        (x + s * (r * 1.5 + k * r * 0.55) + r * 0.13, y + high / 2 + r * 0.13, z + 0.004), 0.0)


def _tall_gable(walls, half, eave, ridge, holes, tint, by):
    """A gable with one opening that reaches up into its pointed part."""
    big = holes[0]
    arched(walls, -half, half, 0.0, big[3], holes, paint=tint, by=by, gable=0.0)
    # What stands out over the slope of the roof is cut away below by drawing
    # the pointed part on its own: the wall ends at the eaves at both sides.
    walls.use("brick", tint, by)
    y = big[3]
    x = half * (ridge - y) / (ridge - eave)
    walls.add([(-x, y, 0.0), (x, y, 0.0), (0.0, ridge, 0.0)], [[0, 1, 2]], [(-x, y), (x, y), (0.0, ridge)],
              [(0.0, 0.0), (2 * x, 0.0), (x, ridge - y)], [0], [(2 * x, ridge - y)])


def small_door(kit, h, by="accent", z=-0.12):
    """A door of boards with a light over it, in an arched opening."""
    a, _, c, top, rise = h
    with kit.light(0.0):
        b.dark(kit, a, 0.0, c, top, z - 0.04)
        iron_window(kit, (a, 2.12, c, top, rise), z=z + 0.02, across=3, up=1, paint=(1, 1, 1), by=by, thin=0.05)
        for i in range(6):
            w = (c - a - 0.1) / 6
            kit.use("timber", (1, 1, 1), by).shade(0.08)
            kit.box((a + 0.05 + i * w + 0.003, 0.14, z - 0.03), (a + 0.05 + (i + 1) * w - 0.003, 2.06, z + 0.01), 0.0,
                    1)
        kit.use("timber", (0.84, 0.84, 0.84), by)
        for y in (0.32, 1.1, 1.8):
            kit.box((a + 0.08, y, z + 0.01), (c - 0.08, y + 0.11, z + 0.035), 0.0, 0)
        kit.box((a, 2.06, z - 0.03), (c, 2.15, z + 0.06), 0.0, 0)
        kit.use("iron")
        kit.block((c - 0.17, 1.06, z + 0.03), (0.05, 0.18, 0.02), 0.0)
        kit.tube([(c - 0.17, 1.06, z + 0.03), (c - 0.17, 1.06, z + 0.08), (c - 0.3, 1.06, z + 0.08)], 0.012, 5)
        kit.use("concrete", b.STONE)
        kit.box((a - 0.12, 0.0, z), (c + 0.12, 0.14, 0.3), 0.015, 0)


def saw_shop(walls, kit, wide, teeth_=4, low=4.35, high=7.25, deep=18.0, dense=7.0, near=True, tint=b.BRICK[0],
             rear=True):
    """A shop under a saw-tooth roof: one slope of slates after the other, the
    steep sides of glass, looking towards positive x."""
    half, bay = wide / 2, wide / teeth_
    lean = 0.7
    holes, windows = [], []
    for i in range(teeth_):
        x = -half + (i + 0.5) * bay
        if near and i == teeth_ - 2:
            holes.append((x - 1.5, 0.0, x + 1.5, 3.4, 0.4))
        else:
            w = (x - 1.55, 1.1, x + 1.55, 3.6, 0.4)
            holes.append(w)
            windows.append(w)
    with walls.light(dense):
        arched(walls, -half, half, 0.0, low, holes, paint=tint)
        # The teeth of the front wall.
        points, faces, uv, light = [], [], [], []
        for i in range(teeth_):
            x0, x1 = -half + i * bay, -half + (i + 1) * bay
            ring = [(x0, low), (x1, low), (x1 - lean, high), (x1 - lean - 0.25, high)]
            faces.append([len(points) + k for k in range(4)])
            points += [(x, y, 0.0) for x, y in ring]
            uv += ring
            light += [(x + half, y - low) for x, y in ring]
        walls.add(points, faces, uv, light, [0] * teeth_, [(wide, high - low)])
    with walls.light(1.5):
        for s, turn in ((1, 90), (-1, -90)):
            with walls.at(s * half, 0.0, -deep / 2, turn=turn):
                b.wall(walls, -deep / 2, deep / 2, 0.0, low, paint=tint)
        if rear:
            with walls.at(0.0, 0.0, -deep, turn=180):
                b.wall(walls, -half, half, 0.0, low, paint=tint)
    for i in range(teeth_ + 1):
        pier(walls, -half + i * bay, 0.0, low - 0.1, 0.62, tint=tint)
    foot(walls, -half + 0.3, half - 0.3, holes)
    with walls.light(0.0), kit.light(0.0):
        for h in holes:
            walls.use("brick", PALE)
            hood(walls, h, wide=0.24, out=0.045, parts=6)
        walls.use("brick", tint)
        for i in range(teeth_):
            x0, x1 = -half + i * bay + 0.31, -half + (i + 1) * bay - 0.31
            walls.box((x0, low - 0.3, -0.04), (x1, low - 0.1, 0.09), 0.0, 0)
            if near:
                teeth(walls, x0, x1, low - 0.48, round((x1 - x0) / 0.42), 0.18, 0.07)
        for w in windows:
            sill(kit, w)
            iron_window(kit, w, across=7, up=5, paint=IRON, whole=near, thin=0.04)
        if near:
            h = next(h for h in holes if h[1] == 0.0)
            b.dark(kit, h[0] - 0.1, 0.0, h[2] + 0.1, h[3] + 0.05, -0.05)
            slide(kit, h[0], h[2], 0.0, 3.4, reach=0.9)
            with kit.at((h[0] + h[2]) / 2, 3.9, 0.06):
                hung_lamp(kit, 0.6)
    for i in range(teeth_):
        x0, x1 = -half + i * bay, -half + (i + 1) * bay
        top = (x1 - lean - 0.12, high + 0.03)
        # The slope, its stone at the front, the glass.
        with kit.light(2.0):
            kit.use("slates", b.SLATE)
            kit.surface([[(x0, low + 0.03, -0.3), (x0, low + 0.03, -deep)][::-1],
                         [(*top, -0.3), (*top, -deep)][::-1]], flip=False)
        with kit.light(0.0):
            kit.use("concrete", COPING)
            _slanted(kit, (x0, low), (top[0] + 0.16, high + 0.07), -0.36, 0.14)
            _slanted(kit, (x1 - lean, high + 0.05), (x1 + 0.02, low), -0.36, 0.14)
            glass = [(x1 - 0.06, low + 0.35, -0.5), (x1 - 0.06, low + 0.35, -deep + 0.3),
                     (x1 - lean + 0.02, high - 0.1, -deep + 0.3), (x1 - lean + 0.02, high - 0.1, -0.5)]
            count = 6 if near else 3
            for k in range(count):
                u, v = k / count, (k + 1) / count
                lie = lambda t, e: tuple(np.array(glass[0 if e == 0 else 3]) * (1 - t)
                                         + np.array(glass[1 if e == 0 else 2]) * t)
                kit.use("plain", (kit.between(0.1, 1.0), 0.25 * kit.between(0, 1), kit.between(0, 1)), "lit")
                kit.add([lie(u, 0), lie(v, 0), lie(v, 1), lie(u, 1)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])
            kit.use("steel", (0.72, 0.75, 0.74))
            for t in np.linspace(0.0, 1.0, 19 if near else 7):
                a = np.array(glass[0]) * (1 - t) + np.array(glass[1]) * t
                c = np.array(glass[3]) * (1 - t) + np.array(glass[2]) * t
                bar(kit, a + (0.02, 0, 0), c + (0.02, 0, 0), 0.07, 0.05)
            bar(kit, (np.array(glass[0]) + glass[3]) / 2 + (0.03, 0, 0),
                (np.array(glass[1]) + glass[2]) / 2 + (0.03, 0, 0),
                0.05)
            kit.use("steel", GUTTER)
            kit.box((x1 - 0.1, low + 0.02, -deep), (x1 + 0.12, low + 0.32, -0.36), 0.0, 2)


def _slanted(kit, a, c, z0, z1, high=0.13):
    """Stone on a sloping edge from a to c (x, y)."""
    (ax, ay), (cx, cy) = a, c
    points = [(ax, ay, z0), (cx, cy, z0), (cx, cy + high, z0), (ax, ay + high, z0),
              (ax, ay, z1), (cx, cy, z1), (cx, cy + high, z1), (ax, ay + high, z1)]
    kit.solid(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 0.0, 0)


# --- the store ------------------------------------------------------------------------------

def store(walls, kit, wide, dock, dock_deep, dock_x, deep=18.0, dense=9.0):
    """Two storeys under a slate roof: loading doors on a dock under a canopy
    of iron and sheet, a door with a hoist above, and an iron stair outside.
    `dock_x` are the ends of the dock, seen from the middle of the store."""
    half, eave, tint = wide / 2, 7.15, (0.7, 0.44, 0.34)
    bays = 5
    bay = wide / bays
    xs = [-half + (i + 0.5) * bay for i in range(bays)]
    low = [(x - 1.15, dock, x + 1.15, dock + 2.6, 0.3) for x in xs[:3]]
    low += [(xs[3] - 0.7, 1.35, xs[3] + 0.7, 3.5, 0.3), (xs[4] - 0.62, 0.0, xs[4] + 0.62, 2.8, 0.34)]
    upper = [(x - 0.62, 4.75, x + 0.62, 6.45, 0.28) for x in xs]
    upper[1] = (xs[1] - 0.8, 4.62, xs[1] + 0.8, 6.6, 0.3)
    upper[4] = (xs[4] - 0.55, 4.62, xs[4] + 0.55, 6.6, 0.3)
    with walls.light(dense):
        arched(walls, -half, half, 0.0, eave, low + upper, paint=tint)
    with walls.light(2.5):
        for s, turn in ((1, 90), (-1, -90)):
            with walls.at(s * half, 0.0, -deep / 2, turn=turn):
                b.wall(walls, -deep / 2, deep / 2, 0.0, eave, gable=3.0, paint=tint)
    for i in range(bays + 1):
        pier(walls, -half + i * bay, 0.0, eave - 0.45, 0.5, 0.1, tint)
    foot(walls, dock_x[1], half, low)
    with walls.light(0.0), kit.light(0.0):
        for h in low + upper:
            walls.use("brick", PALE)
            hood(walls, h, wide=0.22, out=0.04, parts=6)
        walls.use("brick", tint)
        walls.box((-half, 4.12, -0.04), (half, 4.28, 0.07), 0.0, 0)
        walls.box((-half - 0.06, eave - 0.45, -0.05), (half + 0.06, eave - 0.05, 0.16), 0.0, 0)
        teeth(walls, -half, half, eave - 0.66, round(wide / 0.44), 0.22, 0.13)
        for i, h in enumerate(upper):
            if i in (1, 4):
                continue
            sill(kit, h)
            iron_window(kit, h, across=3, up=4, paint=IRON, whole=True)
        sill(kit, low[3])
        iron_window(kit, low[3], across=4, up=5, paint=IRON, whole=True)
        small_door(kit, low[4], z=-0.12)
        with kit.at(xs[4], 3.3, 0.06):
            hung_lamp(kit, 0.55)
        # Loading doors: one shut, one half open with goods behind it, one shut.
        for i, h in enumerate(low[:3]):
            if i != 1:
                b.dark(kit, h[0] - 0.1, dock, h[2] + 0.1, h[3] + 0.05, -0.05)
            slide(kit, h[0], h[2], dock, h[3], open_=0.94 if i == 1 else 0.0, leaves=1, reach=2.1 if i == 1 else 0.3,
                  glazed=i != 1)
    with kit.at(xs[1], dock, -0.16):
        works_inside.store(kit)
    _dock(walls, kit, dock, dock_deep, *dock_x)
    _canopy(kit, dock_x[0] - 0.1, dock_x[1] + 0.3, 4.35, dock_deep + 0.9, dock)
    _hoist_door(kit, upper[1])
    _iron_stair(kit, upper[4], low[4])
    _long_roof(kit, half, eave, 3.0, deep)


def _long_roof(kit, half, eave, rise, deep, over=0.25, density=2.5, paint=b.SLATE):
    """A saddle roof whose ridge runs along the front."""
    mid = -deep / 2
    for s, front in ((1, 0.25), (-1, -deep - 0.25)):
        y = eave - rise * 0.25 / (deep / 2)
        with kit.light(density):
            kit.use("slates", paint)
            kit.surface([[(-half - over, y, front), (half + over, y, front)],
                         [(-half - over, eave + rise, mid), (half + over, eave + rise, mid)]], flip=s < 0)
        with kit.light(0.0):
            kit.use("steel", GUTTER)
            kit.tube([(-half - over, y - 0.02, front + s * 0.06), (half + over, y - 0.02, front + s * 0.06)], 0.08, 6)
    with kit.light(0.0):
        kit.use("slates", tuple(c * 0.85 for c in paint))
        kit.tube([(-half - over, eave + rise, mid), (half + over, eave + rise, mid)], 0.11, 6)
        kit.use("steel", GUTTER)
        for x in (-half + 0.34, half - 0.34):
            kit.tube([(x, eave - 0.1, 0.31), (x, eave - 0.5, 0.2), (x, 0.1, 0.17)], 0.05, 6)


def _dock(walls, kit, high, deep, x0, x1):
    """The loading dock: brick, a worn edge of concrete and iron, steps."""
    with walls.light(5.0):
        b.wall(walls, x0, x1, 0.0, high - 0.16, z=deep, paint=FOOT)
        for s, x in ((-1, x0), (1, x1)):
            with walls.at(x, 0.0, deep / 2, turn=90 * s):
                b.wall(walls, -deep / 2, deep / 2, 0.0, high - 0.16, paint=FOOT)
    with kit.light(7.0):
        kit.use("concrete", (0.84, 0.82, 0.78))
        kit.box((x0 - 0.05, high - 0.16, 0.0), (x1 + 0.05, high, deep + 0.07), 0.02, 0)
    with kit.light(0.0):
        kit.use("iron", (0.85, 0.8, 0.75))
        kit.box((x0 - 0.05, high - 0.1, deep + 0.06), (x1 + 0.05, high + 0.006, deep + 0.1), 0.0, 0)
        kit.use("rubber")
        for x in np.arange(x0 + 0.8, x1 - 0.4, 1.75):
            kit.box((x - 0.13, 0.35, deep), (x + 0.13, high - 0.2, deep + 0.14), 0.02, 1)
        kit.use("concrete", (0.8, 0.78, 0.74))
        for i in range(5):
            kit.box((x1 + 0.05 + i * 0.3, 0.0, 0.3), (x1 + 0.35 + i * 0.3, high - (i + 1) * high / 6, 1.7), 0.012, 2)
        kit.use("steel", (0.36, 0.4, 0.4))
        rail(kit, [(x1 + 0.1, high, 1.66), (x1 + 1.55, 0.2, 1.66)], 0.95, 0.9, 0.04)


def _canopy(kit, x0, x1, y, out, dock):
    """A roof of sheet over the dock on brackets of cast iron."""
    drop = 0.42
    with kit.light(5.0):
        kit.use("sheet", (0.68, 0.72, 0.71))
        kit.surface([[(x0, y - drop, out), (x1, y - drop, out)], [(x0, y, 0.0), (x1, y, 0.0)]])
    with kit.light(0.0):
        kit.use("timber", (0.96, 0.95, 0.9))
        kit.surface([[(x0, y - drop - 0.05, out), (x1, y - drop - 0.05, out)],
                     [(x0, y - 0.05, 0.0), (x1, y - 0.05, 0.0)]],
                    flip=True)
        kit.use("timber", (1, 1, 1), "accent")
        # A valance with teeth, as stations have.
        count = round((x1 - x0) / 0.24)
        step = (x1 - x0) / count
        points, faces, uv = [], [], []
        for i in range(count):
            a, c = x0 + i * step, x0 + (i + 1) * step
            k = len(points)
            ring = [(a, y - drop - 0.28), ((a + c) / 2, y - drop - 0.4), (c, y - drop - 0.28), (c, y - drop + 0.03),
                    (a, y - drop + 0.03)]
            points += [(px, py, out + 0.02) for px, py in ring]
            uv += [(py, px) for px, py in ring]
            faces.append([k, k + 1, k + 2, k + 3, k + 4])
        kit.add(points, faces, uv)
        kit.box((x0, y - drop - 0.05, out - 0.06), (x1, y - drop + 0.06, out + 0.01), 0.0, 0)
        kit.use("steel", (0.36, 0.4, 0.4))
        for x in np.linspace(x0 + 0.25, x1 - 0.25, 5):
            bar(kit, (x, y - 0.1, 0.02), (x, y - drop - 0.1, out - 0.05), 0.08, 0.14)
            bar(kit, (x, y - 1.35, 0.03), (x, y - drop * 0.6 - 0.15, out * 0.62), 0.06, 0.08)
            kit.box((x - 0.05, y - 1.5, 0.0), (x + 0.05, y - 0.05, 0.07), 0.0, 1)
            curl = [(x, y - 0.55 + 0.26 * math.sin(a),
                     out * 0.24 + 0.26 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 9)]
            kit.tube(curl[:-1], 0.022, 4, closed=True)
        for x in np.linspace(x0 + 1.9, x1 - 1.9, 3):
            with kit.at(x, y - drop - 0.25, out * 0.55):
                kit.use("plain", (0.24, 0.36, 0.33))
                kit.turned([(0.24, -0.06), (0.22, -0.03), (0.08, 0.05), (0.03, 0.3), (0.0, 0.3)], 10)
                kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
                kit.turned([(0.0, -0.13), (0.06, -0.09), (0.07, -0.03), (0.0, 0.03)], 8)


def _hoist_door(kit, h):
    """The door upstairs with a beam over it and a load on its rope."""
    a, y, c, top, rise = h
    x = (a + c) / 2
    with kit.light(0.0):
        b.dark(kit, a, y, c, top, -0.15)
        for i in range(8):
            w = (c - a) / 8
            kit.use("timber", (1, 1, 1), "accent").shade(0.08)
            kit.box((a + i * w + 0.003, y + 0.04, -0.13), (a + (i + 1) * w - 0.003, top, -0.09), 0.0, 1)
        kit.use("timber", (0.84, 0.84, 0.84), "accent")
        for at in (y + 0.25, y + 1.0, y + 1.6):
            kit.box((a + 0.04, at, -0.09), (c - 0.04, at + 0.12, -0.06), 0.0, 0)
        kit.use("concrete", b.STONE)
        kit.box((a - 0.12, y - 0.12, -0.13), (c + 0.12, y + 0.02, 0.2), 0.012, 0)
        kit.use("iron", (0.75, 0.72, 0.7))
        kit.box((x - 0.07, top + 0.22, -0.3), (x + 0.07, top + 0.4, 4.1), 0.01, 2)
        kit.box((x - 0.14, top + 0.38, -0.3), (x + 0.14, top + 0.42, 4.1), 0.0, 2)
        bar(kit, (x, top - 0.5, 0.05), (x, top + 0.24, 2.1), 0.07)
        with kit.at(x, top + 0.08, 3.8, roll=90):
            kit.turned([(0.0, -0.05), (0.14, -0.05), (0.11, 0.0), (0.14, 0.05), (0.0, 0.05)], 10)


def _iron_stair(kit, door, below):
    """An iron stair along the wall up to a door of its own."""
    a, y, c, top, rise = door
    x = (a + c) / 2
    small_door(_Raised(kit, y - 0.14), (a, 0.0, c, top - y + 0.14, rise))
    grey = (0.4, 0.44, 0.44)
    deep = 1.15
    with kit.light(0.0):
        kit.use("steel", grey)
        kit.box((a - 0.35, y - 0.12, 0.0), (c + 0.45, y, deep), 0.01, 0)
        rail(kit, [(c + 0.42, y, 0.04), (c + 0.42, y, deep - 0.03), (a - 0.3, y, deep - 0.03)], 1.0, 0.8, 0.04)
        for px in (a - 0.28, c + 0.38):
            bar(kit, (px, 0.0, deep - 0.06), (px, y - 0.1, deep - 0.06), 0.08)
        # It comes down towards the dock, in front of the window there.
        foot_x, head_x = a - 0.35 - y * 1.0, a - 0.35
        for z in (0.3, deep):
            bar(kit, (foot_x, 0.0, z), (head_x, y - 0.08, z), 0.05, 0.2)
        steps = 17
        for i in range(steps):
            t = (i + 0.6) / steps
            px, py = foot_x + (head_x - foot_x) * t, (y - 0.05) * t
            kit.box((px - 0.14, py - 0.02, 0.3), (px + 0.14, py + 0.02, deep), 0.0, 2)
        rail(kit, [(foot_x, 0.0, deep), (head_x, y, deep)], 1.0, 0.95, 0.04)


class _Raised:
    """A kit that writes `up` metres higher, for a door that is not at the
    foot of its wall."""

    def __init__(self, kit, up):
        self._kit, self._up = kit, up

    def light(self, density):
        return self._kit.light(density)

    def __getattr__(self, name):
        found = getattr(self._kit, name)
        if name not in ("box", "tube", "block", "add"):
            return found

        def raised(*args, **more):
            with self._kit.at(0.0, self._up, 0.0):
                return found(*args, **more)
        return raised


# --- further away ---------------------------------------------------------------------------

def long_hall(walls, kit, wide, seed, eave=5.2, rise=2.6, deep=14.0, dense=3.0, near=False, doors=(), tint=None,
              glass=True):
    """A hall with its ridge along the front: a tall window between every two
    pillars, a large door at each bay of `doors`."""
    rng = np.random.default_rng(seed)
    half = wide / 2
    bays = max(2, round(wide / 4.0))
    bay = wide / bays
    tint = tint or b.BRICK[int(rng.integers(0, 2))]
    holes = []
    for i in range(bays):
        x = -half + (i + 0.5) * bay
        if i in doors:
            holes.append((x - 1.35, 0.0, x + 1.35, 3.5, 0.4))
        else:
            holes.append((x - 1.0, 1.2, x + 1.0, eave - 1.1, 0.35))
    with walls.light(dense):
        arched(walls, -half, half, 0.0, eave, holes, paint=tint, parts=6)
    with walls.light(min(dense, 1.5)):
        for s, turn in ((1, 90), (-1, -90)):
            with walls.at(s * half, 0.0, -deep / 2, turn=turn):
                b.wall(walls, -deep / 2, deep / 2, 0.0, eave, gable=rise, paint=tint)
        with walls.at(0.0, 0.0, -deep, turn=180):
            b.wall(walls, -half, half, 0.0, eave, paint=tint)
    with walls.light(0.0), kit.light(0.0):
        walls.use("brick", tint)
        for i in range(bays + 1):
            x = -half + i * bay
            walls.box((x - 0.24, 0.0, -0.05), (x + 0.24, eave - 0.35, 0.1), 0.0, 1)
        walls.box((-half - 0.05, eave - 0.35, -0.05), (half + 0.05, eave - 0.04, 0.14), 0.0, 0)
        for h in holes:
            if near:
                walls.use("brick", PALE)
                hood(walls, h, wide=0.22, out=0.04, parts=6)
            if h[1] > 0.0:
                iron_window(kit, h, across=4, up=5, paint=IRON, whole=False, thin=0.05)
                kit.use("concrete", COPING)
                kit.box((h[0] - 0.1, h[1] - 0.14, -0.1), (h[2] + 0.1, h[1], 0.09), 0.0, 0)
            else:
                b.dark(kit, h[0] - 0.1, 0.0, h[2] + 0.1, h[3] + 0.05, -0.05)
                slide(kit, h[0], h[2], 0.0, 3.5, reach=0.3, near=near)
                with kit.at((h[0] + h[2]) / 2, 3.95, 0.06):
                    hung_lamp(kit, 0.6)
    _long_roof(kit, half, eave, rise, deep, density=1.5)
    if glass:
        # Windows in the slope towards the yard.
        slope = math.degrees(math.atan2(rise, deep / 2))
        for i in range(bays):
            x = -half + (i + 0.5) * bay
            with kit.at(x, eave + rise * 0.5, -deep * 0.25, tilt=slope - 90.0), kit.light(0.0):
                kit.use("steel", GUTTER)
                kit.box((-0.75, -1.1, 0.0), (0.75, 1.1, 0.08), 0.0, 1)
                b.pane(kit, -0.66, -1.0, 0.66, 1.0, 0.09)


def stacked(kit, what, x, z, turn=0.0, y=0.0):
    """Goods on the dock and elsewhere."""
    with kit.at(x, y, z, turn=turn):
        if what == "crates":
            cargo.crate(kit, (1.1, 0.8, 0.8))
            with kit.at(0.05, 0.8, 0.0, turn=7):
                cargo.crate(kit, (0.8, 0.6, 0.6), 0.86)
        elif what == "sacks":
            cargo.sacks(kit)
        elif what == "barrels":
            for k, (dx, dz) in enumerate(((-0.36, 0.0), (0.36, 0.06), (0.0, -0.55))):
                with kit.at(dx, 0.0, dz, turn=k * 50):
                    cargo.barrel(kit, 0.9 + 0.1 * k)
        elif what == "cart":
            cargo.handcart(kit)
        elif what == "pallets":
            cargo.pallets(kit, 6)


# --- where the workers live -----------------------------------------------------------------

DOORS = [(0.5, 0.68, 0.62), (0.72, 0.36, 0.3), (0.44, 0.58, 0.74), (0.95, 0.84, 0.56), (0.46, 0.5, 0.54),
         (0.84, 0.66, 0.5)]


def cottages(walls, kit, x0, x1, seed, near=True, wide=4.7, deep=8.0, dense=2.5):
    """A row of small houses under one roof, all alike but for their doors,
    with a shared chimney on every second wall."""
    rng = np.random.default_rng(seed)
    count = max(2, round((x1 - x0) / wide))
    wide = (x1 - x0) / count
    eave, ridge = 5.3, 7.7
    tint = [(0.8, 0.5, 0.38), (0.84, 0.66, 0.5), (0.7, 0.43, 0.33)][seed % 3]
    holes, doors, panes = [], [], []
    for i in range(count):
        side = 1 if i % 2 else -1
        x = x0 + (i + 0.5) * wide
        doors.append((x - side * wide * 0.27, i))
        d = x - side * wide * 0.27
        holes.append((d - 0.48, 0.0, d + 0.48, 2.5, 0.3))
        for u, y, w, h in ((x + side * wide * 0.2, 0.85, 1.3, 1.5), (x + side * wide * 0.2, 3.35, 1.05, 1.4),
                           (x - side * wide * 0.27, 3.35, 0.8, 1.4)):
            holes.append((u - w / 2, y, u + w / 2, y + h, 0.16))
            panes.append((u, y, w, h))
    middle = (x0 + x1) / 2
    with walls.light(dense):
        arched(walls, x0, x1, 0.0, eave, holes if near else (), paint=tint, parts=4, deep=0.12)
    with walls.light(0.8):
        for x, turn in ((x1, 90), (x0, -90)):
            with walls.at(x, 0.0, -deep / 2, turn=turn):
                b.wall(walls, -deep / 2, deep / 2, 0.0, eave, gable=ridge - eave, paint=tint)
        with walls.at(middle, 0.0, -deep, turn=180):
            b.wall(walls, x0 - middle, x1 - middle, 0.0, eave, paint=tint)
    with walls.light(0.0), kit.light(0.0):
        walls.use("brick", PALE)
        walls.box((x0, 2.92, -0.03), (x1, 3.07, 0.035), 0.0, 0)
        walls.box((x0, eave - 0.2, -0.03), (x1, eave - 0.06, 0.07), 0.0, 0)
        walls.use("brick", FOOT)
        for i, (d, _) in enumerate(doors):
            a = x0 if i == 0 else doors[i - 1][0] + 0.48
            walls.box((a, 0.0, -0.03), (d - 0.48, 0.45, 0.04), 0.0, 0)
        walls.box((doors[-1][0] + 0.48, 0.0, -0.03), (x1, 0.45, 0.04), 0.0, 0)
        for u, y, w, h in panes:
            if near:
                walls.use("brick", PALE)
                hood(walls, (u - w / 2, y, u + w / 2, y + h, 0.16), wide=0.18, out=0.02, parts=4)
            b.window(kit, u, y, w, h, z=-0.1 if near else 0.015, across=2, up=2, paint=(0.9, 0.89, 0.84), plain=True,
                     stone=near)
        for d, i in doors:
            tone = DOORS[int(rng.integers(len(DOORS)))]
            z = -0.1 if near else 0.015
            kit.use("timber", tone)
            kit.box((d - 0.48, 0.05, z - 0.03), (d + 0.48, 2.05, z + 0.01), 0.0, 1)
            b.pane(kit, d - 0.48, 2.1, d + 0.48, 2.5, z)
            if near:
                walls.use("brick", PALE)
                hood(walls, (d - 0.48, 0.0, d + 0.48, 2.5, 0.3), wide=0.2, out=0.03, parts=6)
                kit.use("plain", (0.9, 0.89, 0.84))
                kit.box((d - 0.48, 2.03, z - 0.02), (d + 0.48, 2.1, z + 0.05), 0.0, 0)
                kit.use("timber", tuple(c * 0.8 for c in tone))
                for dx in (-0.22, 0.22):
                    for y, h in ((0.25, 0.6), (1.0, 0.85)):
                        kit.box((d + dx - 0.15, y, z + 0.01), (d + dx + 0.15, y + h, z + 0.02), 0.0, 1)
                kit.use("concrete", b.STONE)
                kit.box((d - 0.6, 0.0, -0.1), (d + 0.6, 0.14, 0.32), 0.0, 0)
        for i in range(count + 1):
            if i % 2 == 0 or i == count:
                x = min(max(x0 + i * wide, x0 + 0.5), x1 - 0.5)
                walls.use("brick", tint)
                walls.box((x - 0.5, ridge - 0.9, -deep / 2 - 0.32), (x + 0.5, ridge + 1.05, -deep / 2 + 0.32), 0.0, 1)
                walls.box((x - 0.56, ridge + 1.05, -deep / 2 - 0.38), (x + 0.56, ridge + 1.2, -deep / 2 + 0.38), 0.0, 0)
                kit.use("plaster", (0.74, 0.46, 0.33))
                for dx in (-0.33, -0.11, 0.11, 0.33):
                    with kit.at(x + dx, ridge + 1.2, -deep / 2):
                        kit.turned([(0.1, 0.0), (0.075, 0.34), (0.0, 0.34)], 6)
            elif near:
                kit.use("steel", GUTTER)
                x = x0 + i * wide
                kit.tube([(x, eave - 0.1, 0.1), (x, 0.1, 0.07)], 0.045, 5, caps=False)
    with kit.at(middle, 0.0, 0.0):
        _long_roof(kit, (x1 - x0) / 2, eave, ridge - eave, deep, over=0.15, density=0.8)
