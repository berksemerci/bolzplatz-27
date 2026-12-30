# SPDX-License-Identifier: GPL-2.0-or-later
"""The green between the terraces and what stands on it and along its streets:
paving, lawns, low walls, a pump, what a baker puts out in front of the shop.
Imported by gathered.py."""
import math

import numpy as np

import ashore
import buildings as b
import homes
import lanes as p

WALL = (0.8, 0.62, 0.48)


# --- what lies flat -----------------------------------------------------------------------

def ground(kit):
    """The green, the streets around it, what lies under the houses, and the
    fields as far as one can see."""
    x0, x1, z0, z1 = p.LIT
    # The first chart: tufts of grass look their light up there.
    here = ashore._chart(kit, x1 - x0, z1 - z0, 11.0)
    origin = (x0, z1)

    def lay(a, c, d, e, layer, **more):
        if c - a > 0.01 and e - d > 0.01:
            ashore._piece(kit, here, origin, (a, c, d, e), layer, **more)

    grass = dict(cell=1.3, high=lambda x, z: 0.035)
    (fx0, fx1, fz0, fz1), (sx0, sx1, sz0, sz1), (nx0, nx1, nz0, nz1) = p.LAWNS
    X, Z = p.CAGE_X - 0.3, p.CAGE_Z - 0.3
    # Rows of ground from the far street to the near one.
    lay(-p.EAST, p.EAST, p.FAR, fz0, "flags")
    lay(-p.EAST, p.EAST, fz1, -Z, "flags")
    lay(-p.EAST, p.EAST, Z, nz0, "flags")
    lay(-p.EAST, p.EAST, nz1, p.NEAR, "flags")
    for s in (-1, 1):
        def span(u, v):
            return sorted((s * u, s * v))
        for x_in, x_out, a, c in ((fx0, fx1, fz0, fz1), (nx0, nx1, nz0, nz1)):
            lay(*span(x_in, x_out), a, c, "lawn", **grass)
            lay(*span(x_out, p.EAST), a, c, "flags")
        lay(*span(X, sx0), -Z, Z, "flags")
        lay(*span(sx0, sx1), sz0, sz1, "lawn", **grass)
        lay(*span(sx0, sx1), -Z, sz0, "flags")
        lay(*span(sx0, sx1), sz1, Z, "flags")
        lay(*span(sx1, p.EAST), -Z, Z, "flags")
    lay(-fx0, fx0, fz0, fz1, "clinker")
    lay(-nx0, nx0, nz0, nz1, "clinker")
    # The far street: setts along its gutters, asphalt between them; then the
    # pavement, the gardens and the floors nobody sees.
    curb = p.FAR - p.STREET
    lay(x0, x1, p.FAR - 2.2, p.FAR, "setts", y=p.ROAD)
    lay(x0, x1, curb + 2.2, p.FAR - 2.2, "asphalt", y=p.ROAD, high=lambda x, z: 0.03)
    lay(x0, x1, curb, curb + 2.2, "setts", y=p.ROAD)
    walk = curb - p.PAVEMENT
    lay(x0, x1, walk, curb, "clinker", y=0.02)
    lay(x0, p.PLOT[0], p.PLOT_BACK, walk, "clinker", y=0.02)
    lay(p.PLOT[0], p.PLOT[1], p.PLOT_BACK, walk, "lawn", cell=1.3, y=0.03)
    lay(p.PLOT[1], x1, p.FAR_FRONT - 0.4, walk, "clinker", y=0.025)
    lay(p.PLOT[1], x1, p.FAR_FRONT - p.DEEP - p.YARD, p.FAR_FRONT - 0.4, "lawn", cell=4.0, y=-0.02)
    # The streets at both ends, as long as the rows along them.
    for s in (-1, 1):
        a, c = sorted((s * p.EAST, s * (p.SIDE_FRONT + 0.4)))
        side = ashore._chart(kit, c - a, 62.0, 6.0)
        corner = (a, 30.0)

        def strip(u, v, layer, **more):
            u, v = sorted((s * u, s * v))
            ashore._piece(kit, side, corner, (u, v, -32.0, 30.0), layer, cell=2.0, **more)
        strip(p.EAST, p.EAST + 2.2, "setts", y=p.ROAD)
        strip(p.EAST + 2.2, p.EAST + p.STREET - 2.2, "asphalt", y=p.ROAD, high=lambda x, z: 0.03)
        strip(p.EAST + p.STREET - 2.2, p.EAST + p.STREET, "setts", y=p.ROAD)
        strip(p.EAST + p.STREET, p.SIDE_FRONT + 0.4, "clinker", y=0.02)
        # On from there: past the second far block.
        a, c = sorted((s * (p.SIDE_FRONT + 0.4), s * p.OUTER))
        for z_low, z_high in ((p.FAR_FRONT, p.FAR), (p.NEAR, p.NEAR_FRONT)):
            on = ashore._chart(kit, c - a, z_high - z_low, 3.0)
            far = z_low == p.FAR_FRONT
            curb_ = p.FAR - p.STREET if far else p.NEAR + p.STREET
            road = (curb_, p.FAR) if far else (p.NEAR, curb_)
            ashore._piece(kit, on, (a, z_high), (a, c, *road), "asphalt", cell=4.0, y=p.ROAD + 0.02)
            ashore._piece(kit, on, (a, z_high), (a, c, *((z_low, curb_) if far else (curb_, z_high))), "clinker",
                          cell=4.0, y=0.02)
    # Behind the camera.
    near = ashore._chart(kit, x1 - x0, p.NEAR_FRONT - p.NEAR, 6.0)
    corner = (x0, p.NEAR_FRONT)
    curb = p.NEAR + p.STREET
    for a, c, layer, y in ((p.NEAR, p.NEAR + 2.2, "setts", p.ROAD),
                           (p.NEAR + 2.2, curb - 2.2, "asphalt", p.ROAD + 0.03),
                           (curb - 2.2, curb, "setts", p.ROAD), (curb, p.NEAR_FRONT, "clinker", 0.02)):
        ashore._piece(kit, near, corner, (x0, x1, a, c), layer, y=y)
    # The next streets, alleys and gardens, then fields, each with something else.
    ends = p.OUTER + 10.0
    for box, layer, paint, y in (
            ((-ends, ends, -120.0, p.PLOT_BACK), "lawn", (0.9, 0.95, 0.85), -0.1),
            ((-ends, x0, p.PLOT_BACK, p.FAR_FRONT), "lawn", (0.9, 0.95, 0.85), -0.1),
            ((x1, ends, p.PLOT_BACK, p.FAR_FRONT), "lawn", (0.9, 0.95, 0.85), -0.1),
            ((-ends, ends, p.NEAR_FRONT, 90.0), "lawn", (0.9, 0.95, 0.85), -0.1),
            ((-ends, -p.SIDE_FRONT - 0.4, p.FAR, p.NEAR), "lawn", (0.9, 0.95, 0.85), -0.1),
            ((p.SIDE_FRONT + 0.4, ends, p.FAR, p.NEAR), "lawn", (0.9, 0.95, 0.85), -0.1),
            ((-ends, ends, p.SECOND - p.GARDEN - p.PAVEMENT - p.STREET - 2.0, p.SECOND - p.GARDEN), "asphalt",
             (1, 1, 1),
             -0.06),
            ((-420, 420, -420, -120.0), "lawn", (0.95, 0.9, 0.7), -0.14),
            ((-420, 420, 90.0, 420), "lawn", (0.95, 0.9, 0.7), -0.14),
            ((-420, -ends, -120.0, 90.0), "lawn", (1.0, 0.95, 0.66), -0.14),
            ((ends, 420, -120.0, 90.0), "lawn", (0.86, 0.95, 0.8), -0.14),
            ((-150, -40, -190, -128), "lawn", (1.0, 0.86, 0.5), -0.1),
            ((10, 130, -200, -130), "gravel", (0.72, 0.6, 0.48), -0.1),
            ((-210, -100, -70, 10), "gravel", (0.72, 0.6, 0.48), -0.1),
            ((100, 200, -60, 40), "lawn", (1.0, 0.86, 0.5), -0.1)):
        a, c, d, e = box
        far = ashore._chart(kit, c - a, e - d, 0.4 if c - a < 400 else 0.15)
        ashore._piece(kit, far, (a, e), box, layer, cell=40.0, y=y, paint=paint)


def _disc(kit, x, z, radius, y, layer, paint=(1, 1, 1)):
    """A round place in the grass."""
    with kit.light(9.0):
        kit.use(layer, paint)
        ring = [(x + math.sin(a) * radius, y, z + math.cos(a) * radius) for a in np.linspace(0, 2 * math.pi, 33)[:-1]]
        flat = [(q[0] - x + radius, q[2] - z + radius) for q in ring]
        kit.add(ring, [list(range(len(ring)))], [(q[0], -q[2]) for q in ring], flat, [0], [(2 * radius, 2 * radius)])


def plot(kit):
    """The round place in the plot, and the way there from the street."""
    x, z = p.MILL
    _disc(kit, x, z, 5.6, 0.05, "gravel")
    chart = ashore._chart(kit, 2.6, 6.0, 9.0)
    front = p.FAR_FRONT + p.GARDEN
    ashore._piece(kit, chart, (x - 1.3, front), (x - 1.3, x + 1.3, z + 5.0, front), "gravel", y=0.045, cell=1.0)


def edging(kit):
    """Kerbs of the streets and the edges of the lawns."""
    kit.density = 0.0
    strip = ashore._strip
    for x0, x1, z0, z1 in p.LAWNS:
        for s in (-1, 1):
            strip(kit, (s * x0, z0), (s * x1, z0))
            strip(kit, (s * x0, z1), (s * x1, z1), edge=0.014)
            strip(kit, (s * x0, z0), (s * x0, z1))
            strip(kit, (s * x1, z0), (s * x1, z1), long=1.5)
    for s in (-1, 1):
        strip(kit, (s * p.EAST, p.FAR), (s * p.EAST, p.NEAR), 0.0, 0.2, 1.6)
        strip(kit, (s * (p.EAST + p.STREET), p.FAR - p.STREET), (s * (p.EAST + p.STREET), p.NEAR + p.STREET),
              0.04, 0.2, 2.0)
    strip(kit, (-p.EAST, p.FAR), (p.EAST, p.FAR), 0.0, 0.2, 1.3)
    strip(kit, (-p.EAST - p.STREET, p.FAR - p.STREET), (p.EAST + p.STREET, p.FAR - p.STREET), 0.04, 0.2, 1.3)
    strip(kit, (-p.EAST, p.NEAR), (p.EAST, p.NEAR), 0.0, 0.2, 2.0)
    strip(kit, (-p.EAST, p.NEAR + p.STREET), (p.EAST, p.NEAR + p.STREET), 0.04, 0.2, 4.0)
    x, z = p.MILL
    for i in range(30):
        a = i * math.tau / 30
        kit.use("concrete", (0.86, 0.84, 0.79)).shade(0.1)
        with kit.at(x + math.sin(a) * 5.6, 0.0, z + math.cos(a) * 5.6, turn=math.degrees(a)):
            kit.box((-0.57, -0.1, -0.07), (0.57, 0.1, 0.07), 0.0, 0)


# --- walls ------------------------------------------------------------------------------------

def low_wall(walls, a, c, high=0.55, thick=0.26, dense=8.0, posts=True):
    """A wall of brick under coping stones from a to c, both (x, z)."""
    a, c = np.asarray(a, dtype=float), np.asarray(c, dtype=float)
    size = float(np.linalg.norm(c - a))
    turn = -math.degrees(math.atan2(c[1] - a[1], c[0] - a[0]))
    with walls.at(a[0], 0.0, a[1], turn=turn), walls.light(dense):
        walls.use("brick", WALL)
        walls.box((0.0, -0.15, -thick / 2), (size, high, thick / 2), 0.0, 0)
        count = max(1, round(size / 0.95))
        for i in range(count):
            walls.use("granite", (1.0, 0.97, 0.92)).shade(0.1)
            top = high + 0.1 + walls.between(-0.006, 0.006)
            walls.box((i * size / count + 0.004, high, -thick / 2 - 0.045), ((i + 1) * size / count - 0.004, top,
                                                                             thick / 2 + 0.045), 0.018, 0)
        if posts:
            for x in (0.0, size):
                walls.use("brick", WALL)
                walls.box((x - 0.22, -0.15, -0.22), (x + 0.22, high + 0.22, 0.22), 0.0, 1)
                walls.use("granite", (1.0, 0.97, 0.92))
                walls.box((x - 0.28, high + 0.22, -0.28), (x + 0.28, high + 0.33, 0.28), 0.025, 0)


def walls_of_green(walls):
    """Along the streets, open in the middle of each side and at the corners."""
    far, near, east = p.FAR + p.WALL_IN, p.NEAR - p.WALL_IN, p.EAST - p.WALL_IN
    for s in (-1, 1):
        low_wall(walls, (s * p.GAPS, far), (s * (east - 1.2), far))
        low_wall(walls, (s * (p.GAPS + 0.4), near), (s * (east - 1.2), near), dense=4.0)
        low_wall(walls, (s * east, far + 1.2), (s * east, -2.0), dense=6.0)
        low_wall(walls, (s * east, 2.0), (s * east, near - 1.2), dense=6.0)
    # Around the plot.
    front, x = p.FAR_FRONT + p.GARDEN - 0.2, p.MILL[0]
    low_wall(walls, (p.PLOT[0] + 0.2, front), (x - 1.6, front), 0.6)
    low_wall(walls, (x + 1.6, front), (p.PLOT[1] - 0.35, front), 0.6)
    low_wall(walls, (p.PLOT[0] + 0.2, p.PLOT_BACK), (p.PLOT[0] + 0.2, front - 0.3), 0.6, posts=False, dense=4.0)
    low_wall(walls, (p.PLOT[0] + 0.2, p.PLOT_BACK), (p.PLOT[1], p.PLOT_BACK), 1.5, posts=False, dense=3.0)
    low_wall(walls, (p.PLOT[1] - 0.2, p.PLOT_BACK), (p.PLOT[1] - 0.2, p.FAR_FRONT - p.DEEP), 1.5, posts=False,
             dense=3.0)


# --- things ------------------------------------------------------------------------------------

def pump(kit):
    """A village pump of cast iron over a trough of stone."""
    kit.density = 0.0
    kit.use("concrete", (0.86, 0.83, 0.77))
    kit.box((-0.95, -0.05, -0.8), (1.75, 0.12, 0.8), 0.03, 0)
    for low, high in (((0.25, 0.1, -0.42), (1.6, 0.6, -0.3)), ((0.25, 0.1, 0.3), (1.6, 0.6, 0.42)),
                      ((0.25, 0.1, -0.3), (0.37, 0.6, 0.3)), ((1.48, 0.1, -0.3), (1.6, 0.6, 0.3))):
        kit.box(low, high, 0.02)
    kit.use("plain", (0.1, 0.0, 0.0), "glass")
    kit.add([(0.36, 0.5, 0.31), (1.49, 0.5, 0.31), (1.49, 0.5, -0.31), (0.36, 0.5, -0.31)], [[0, 1, 2, 3]],
            [(0, 0), (1, 0), (1, 1), (0, 1)])
    kit.use("steel", (0.8, 0.85, 0.82), "accent")
    kit.turned([(0.24, 0.1), (0.24, 0.18), (0.15, 0.26), (0.13, 1.0), (0.17, 1.05), (0.17, 1.12), (0.13, 1.17),
                (0.12, 1.55), (0.18, 1.6), (0.18, 1.67), (0.1, 1.78), (0.05, 1.86), (0.07, 1.94), (0.0, 2.02)], 14)
    kit.tube([(0.1, 1.2, 0.0), (0.42, 1.24, 0.0), (0.58, 1.16, 0.0), (0.6, 0.98, 0.0)], [0.055, 0.05, 0.045, 0.05], 8)
    kit.use("iron")
    kit.tube([(0.0, 1.6, 0.16), (-0.12, 1.72, 0.22), (-0.5, 1.62, 0.24), (-0.68, 1.1, 0.24), (-0.66, 0.82, 0.24)],
             [0.025, 0.028, 0.028, 0.024, 0.034], 6)
    kit.use("steel", (0.75, 0.77, 0.78))
    with kit.at(0.72, 0.12, 0.62):
        kit.turned([(0.0, 0.0), (0.1, 0.0), (0.14, 0.27), (0.125, 0.27), (0.09, 0.03), (0.0, 0.03)], 12)
        kit.tube([(-0.135, 0.25, 0.0), (-0.1, 0.1, 0.13), (0.1, 0.1, 0.13), (0.135, 0.25, 0.0)], 0.006, 4)


def loaf(kit, long=0.3, round_=False):
    tone = (0.78, 0.5, 0.24)
    kit.use("plaster", tone).shade(0.14)
    if round_:
        kit.turned([(0.0, 0.0), (0.12, 0.01), (0.145, 0.05), (0.1, 0.11), (0.0, 0.13)], 9)
        return
    with kit.at(-long / 2, 0.05, 0.0, roll=-90):
        kit.turned([(0.0, 0.0), (0.04, 0.02), (0.052, long * 0.3), (0.052, long * 0.7), (0.04, long - 0.02),
                    (0.0, long)], 7)


def bread_table(kit):
    """What the baker puts out: a trestle with a cloth, baskets of loaves."""
    kit.density = 0.0
    for x in (-0.75, 0.75):
        for z in (-0.25, 0.25):
            kit.use("timber", (0.66, 0.52, 0.38))
            kit.beam((x, 0.72, z * 0.4), (x, 0.0, z), 0.05, 0.05, 0.0)
    kit.use("timber", (0.72, 0.58, 0.42))
    kit.box((-0.98, 0.72, -0.36), (0.98, 0.76, 0.36), 0.0, 0)
    kit.use("canvas", (1, 1, 1), "accent")
    kit.box((-0.6, 0.755, -0.38), (0.6, 0.772, 0.38), 0.0, 0)
    kit.box((-0.6, 0.44, 0.372), (0.6, 0.772, 0.384), 0.0, 0)
    for x, tilt in ((-0.62, 12), (0.0, 14), (0.62, 12)):
        with kit.at(x, 0.79, 0.0, tilt=tilt):
            kit.use("netting", (0.72, 0.54, 0.34))
            kit.box((-0.28, 0.0, -0.27), (0.28, 0.03, 0.27), 0.0, 0)
            for low, high in (((-0.29, 0, -0.28), (-0.26, 0.13, 0.28)), ((0.26, 0, -0.28), (0.29, 0.13, 0.28)),
                              ((-0.29, 0, 0.25), (0.29, 0.13, 0.28)), ((-0.29, 0, -0.28), (0.29, 0.13, -0.25))):
                kit.box(low, high, 0.0)
            for i in range(4 if x else 5):
                with kit.at(0.0 if x else kit.between(-0.12, 0.12), 0.06 + 0.03 * (i % 2), -0.18 + i * 0.11,
                            turn=kit.between(-9, 9)):
                    loaf(kit, 0.44 if x else 0.3, round_=x == 0.0)


def finger_post(kit):
    """A signpost whose arms have lost their words."""
    kit.density = 0.0
    kit.use("plain", homes.WHITE)
    kit.box((-0.06, -0.05, -0.06), (0.06, 2.75, 0.06), 0.012, 1)
    kit.use("plain", (1, 1, 1), "accent")
    kit.box((-0.08, 0.0, -0.08), (0.08, 0.35, 0.08), 0.012, 1)
    with kit.at(0.0, 2.75, 0.0):
        kit.turned([(0.1, 0.0), (0.1, 0.03), (0.04, 0.06), (0.07, 0.12), (0.0, 0.19)], 9)
    for y, turn in ((2.45, 20), (2.2, -70), (1.95, 160)):
        with kit.at(0.0, y, 0.0, turn=turn):
            kit.use("plain", homes.WHITE)
            kit.prism([(0.05, 0.0), (0.86, 0.0), (0.98, 0.09), (0.86, 0.18), (0.05, 0.18)], -0.014, 0.014, 0.0, 0)
            kit.use("plain", (0.2, 0.2, 0.2))
            for x0, x1 in ((0.14, 0.36), (0.42, 0.52), (0.57, 0.78)):
                for z0, z1 in ((0.014, 0.018), (-0.018, -0.014)):
                    kit.box((x0, 0.06, z0), (x1, 0.115, z1), 0.0, 0)


def scooter(kit):
    """A milk float of hand size: crates of bottles on two wheels."""
    import cargo
    kit.density = 0.0
    kit.use("timber", (0.62, 0.48, 0.34))
    kit.box((-0.5, 0.34, -0.32), (0.5, 0.4, 0.32), 0.01, 0)
    for z in (-0.36, 0.36):
        cargo.wheel(kit, (0.05, 0.26, z), 0.26, 8)
    kit.use("iron")
    kit.tube([(0.05, 0.26, -0.4), (0.05, 0.26, 0.4)], 0.015, 5)
    for z in (-0.28, 0.28):
        kit.tube([(-0.45, 0.37, z), (-0.95, 0.62, z), (-1.15, 0.88, z * 0.9)], 0.018, 5)
    kit.tube([(-1.15, 0.88, -0.25), (-1.15, 0.88, 0.25)], 0.02, 5)
    for x in (-0.24, 0.24):
        kit.use("steel", (0.7, 0.72, 0.73))
        kit.box((x - 0.21, 0.4, -0.28), (x + 0.21, 0.52, 0.28), 0.0, 0)
        for i in range(3):
            for k in range(4):
                with kit.at(x - 0.13 + i * 0.13, 0.42, -0.2 + k * 0.133):
                    kit.use("plain", (0.95, 0.95, 0.93))
                    kit.turned([(0.045, 0.0), (0.045, 0.15), (0.022, 0.21), (0.022, 0.25), (0.0, 0.25)], 6)


def bin_out(kit, paint=(0.24, 0.34, 0.3)):
    """A dustbin of zinc with its lid on."""
    kit.density = 0.0
    kit.use("steel", (0.66, 0.68, 0.69)).shade(0.1)
    kit.turned([(0.2, 0.0), (0.24, 0.62), (0.255, 0.62), (0.255, 0.67), (0.12, 0.74), (0.0, 0.75)], 12)
    kit.tube([(-0.07, 0.75, 0), (-0.05, 0.81, 0), (0.05, 0.81, 0), (0.07, 0.75, 0)], 0.012, 4)


def beds(kit):
    """Flowers along the walls of the green."""
    kit.density = 0.0
    for s in (-1, 1):
        for x in (6.0, 12.5, 19.0, 25.0):
            with kit.at(s * x, 0.0, p.FAR + 1.0):
                homes.bed(kit, 3.2, 0.42)
        for x in (8.0, 18.0):
            with kit.at(s * x, 0.0, p.NEAR - 1.05):
                homes.bed(kit, 3.2, 0.4, dense=0.8)
        for z in (-8.0, 8.0):
            with kit.at(s * 29.4, 0.0, z, turn=90):
                homes.bed(kit, 2.8, 0.4, dense=0.8)
