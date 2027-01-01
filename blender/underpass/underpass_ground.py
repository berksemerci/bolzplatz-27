# SPDX-License-Identifier: GPL-2.0-or-later
"""The ground around the cage of the underpass: slabs, asphalt with holes
where the puddles are, the streets and the land behind. Imported by
underpass_all.py."""
import math

import mathutils
import numpy as np

import ashore
import underpass_plan as p


def _with_holes(kit, chart, origin, box, layer, holes):
    """A level piece of ground around some outlines."""
    x0, x1, z0, z1 = box
    points = [mathutils.Vector(q) for q in ((x0, -z1), (x1, -z1), (x1, -z0), (x0, -z0))]
    rings = [[0, 1, 2, 3]]
    # Lines across keep its triangles from getting too long.
    lines = []
    for x in np.arange(x0 + 4.0, x1, 4.0):
        lines.append((len(points), len(points) + 1))
        points += [mathutils.Vector((x, -z1)), mathutils.Vector((x, -z0))]
    for hole in holes:
        rings.append(list(range(len(points), len(points) + len(hole))))
        points.extend(mathutils.Vector((x, -z)) for x, z in hole)
    found, _, faces, _, _, owners = mathutils.geometry.delaunay_2d_cdt(points, lines, rings, 1, 1e-4)
    kept = [f for f, owner in zip(faces, owners) if owner == [0]]
    kit.use(layer)
    corners = [(found[i].x, -found[i].y) for f in kept for i in f]
    kit.density = 1.0
    kit.add([(q.x, p.GROUND, -q.y) for q in found], kept, [(x, -z) for x, z in corners],
            [(x - origin[0], origin[1] - z) for x, z in corners], [chart - len(kit.charts)] * len(kept), [])


def ground(kit):
    """All that is paved, and the land as far as one can see."""
    x0, x1, z0, z1 = p.LIT
    here = ashore._chart(kit, x1 - x0, z1 - z0, 9.5)
    origin = (x0, z1)

    def lay(a, c, d, e, layer, **more):
        if c - a > 0.01 and e - d > 0.01:
            ashore._piece(kit, here, origin, (a, c, d, e), layer, **more)

    X, Z = p.CAGE_X - 0.3, p.CAGE_Z - 0.3
    edge = p.FRONT + 0.25
    _with_holes(kit, here, origin, (x0, x1, p.WALL, edge), "asphalt", [p.shore(q) for q in p.PUDDLES])
    # Behind the wall: streets that go on, and ground nobody cares for.
    inner, outer = p.EAST, p.EAST + p.STREET
    lay(x0, -outer, z0, p.WALL, "gravel", waves=0.05)
    lay(-inner, 18.0, z0, p.WALL, "gravel", waves=0.05)
    lay(18.0, inner, z0, -38.4, "gravel", waves=0.05)
    lay(18.0, inner, -38.4, p.WALL, "flags")
    lay(outer, x1, z0, p.WALL, "gravel", waves=0.05)
    for s in (-1, 1):
        a, c = sorted((s * inner, s * outer))
        lay(a, c, z0, p.WALL, "asphalt", waves=0.0)
        # The tunnels below the railway.
        on = ashore._chart(kit, c - a, 17.0, 4.0)
        ashore._piece(kit, on, (a, z0), (a, c, z0 - 17.0, z0), "asphalt", cell=4.0, waves=0.0)
    # Between the bridge and the cage, and round the cage.
    lay(-p.EAST, p.EAST, edge, -Z, "flags")
    for s in (-1, 1):
        a, c = sorted((s * X, s * p.EAST))
        lay(a, c, -Z, Z, "flags", turned=s > 0)
    lay(-p.EAST, p.EAST, Z, 15.8, "flags")
    for a, c in ((-p.EAST, -18.0), (-11.0, -2.5), (2.5, 11.0), (18.0, p.EAST)):
        lay(a, c, 15.8, p.NEAR - 0.5, "lawn", cell=1.3, high=lambda x, z: 0.035)
    for a, c in ((-18.0, -11.0), (-2.5, 2.5), (11.0, 18.0)):
        lay(a, c, 15.8, p.NEAR - 0.5, "flags")
    lay(-p.EAST, p.EAST, p.NEAR - 0.5, p.NEAR, "flags")
    for s in (-1, 1):
        def strip(u, v, layer, **more):
            u, v = sorted((s * u, s * v))
            lay(u, v, edge, p.NEAR, layer, **more)
        strip(inner, outer, "asphalt", y=p.ROAD, high=lambda x, z: 0.03)
        strip(outer, x1, "flags", y=0.02)
    near = ashore._chart(kit, 2 * 84.0, p.NEAR_FRONT - p.NEAR, 4.0)
    corner = (-84.0, p.NEAR_FRONT)
    curb = p.NEAR + p.STREET
    ashore._piece(kit, near, corner, (-84.0, 84.0, p.NEAR, curb), "asphalt", cell=4.0, y=p.ROAD)
    ashore._piece(kit, near, corner, (-84.0, 84.0, curb, p.NEAR_FRONT), "flags", cell=4.0, y=0.02)
    # As far as one can see.
    for a, c, d, e, layer in ((-420, 420, p.BANK[2] - 14.0, p.BANK[2] - 3.0, "lawn"),
                              (-420, 420, -420, p.BANK[2] - 14.0, "asphalt"),
                              (-420, 420, p.NEAR_FRONT, 420, "asphalt"), (-420, x0, p.WALL, p.NEAR_FRONT, "asphalt"),
                              (x1, 420, p.WALL, p.NEAR_FRONT, "asphalt"), (-420, x0, z0 - 1.0, p.WALL, "gravel"),
                              (x1, 420, z0 - 1.0, p.WALL, "gravel")):
        far = ashore._chart(kit, c - a, e - d, 0.3)
        ashore._piece(kit, far, (a, e), (a, c, d, e), layer, cell=60.0, y=-0.12)


def puddles(kit):
    """The water in the holes, flat, for the game to make clear."""
    kit.density = 0.0
    kit.use("plain", (0.1, 0.1, 0.1))
    for puddle in p.PUDDLES:
        outline = p.shore(puddle)
        x, z = puddle[:2]
        # A little wider than the hole, so that no gap shows.
        ring = [(x + (a - x) * 1.02, p.WATER, z + (c - z) * 1.02) for a, c in outline]
        kit.add(ring, [list(range(len(ring)))], [(a, -c) for a, _, c in ring])


def edges(kit):
    """Kerbs, and the channel in the ground below the edge of the deck."""
    kit.density = 0.0

    def kerb(a, c, across=False, top=0.03, edge=0.012):
        """Stones along x (or along z, if `across`), from one place to another."""
        long = math.dist(a, c)
        count = max(1, round(long / 2.0))
        for i in range(count):
            t, u = i / count, (i + 1) / count
            p0 = [a[k] + (c[k] - a[k]) * t for k in (0, 1)]
            p1 = [a[k] + (c[k] - a[k]) * u for k in (0, 1)]
            kit.use("concrete", (0.72, 0.71, 0.68)).shade(0.08)
            if across:
                kit.box((a[0] - 0.08, -0.2, p0[1] + 0.006), (a[0] + 0.08, top, p1[1] - 0.006), edge, 2)
            else:
                kit.box((p0[0] + 0.006, -0.2, a[1] - 0.08), (p1[0] - 0.006, top, a[1] + 0.08), edge, 0)

    for s in (-1, 1):
        kerb((s * p.EAST, p.FRONT + 0.6), (s * p.EAST, p.NEAR), True)
        kerb((s * (p.EAST + p.STREET), p.FRONT + 0.6), (s * (p.EAST + p.STREET), p.NEAR), True, edge=0.0)
    kerb((-p.EAST, p.NEAR), (p.EAST, p.NEAR), edge=0.0)
    kerb((-60.0, p.NEAR + p.STREET), (60.0, p.NEAR + p.STREET), edge=0.0)
    # The channel with its grating.
    kit.use("concrete", (0.66, 0.65, 0.62))
    z = p.FRONT + 0.3
    kit.box((-p.EAST, -0.2, z - 0.16), (p.EAST, -0.022, z + 0.16), 0.0, 0)
    kit.use("iron", (0.62, 0.62, 0.62))
    kit.box((-p.EAST, -0.05, z - 0.1), (p.EAST, -0.016, z + 0.1), 0.0, 0)


def lines(kit):
    """Painted places for cars, and the middle of the streets."""
    kit.density = 0.0
    kit.use("plain", (0.72, 0.72, 0.68))

    def strip(x0, x1, z0, z1, y=p.GROUND + 0.008):
        kit.add([(x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0)], [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])

    for x in (19.6, 22.1, 24.6, 27.1, 29.6):
        strip(x - 0.05, x + 0.05, -32.6, -28.0)
    for s in (-1, 1):
        for z in np.arange(-15.0, 18.0, 6.0):
            strip(s * (p.EAST + p.STREET / 2) - 0.06, s * (p.EAST + p.STREET / 2) + 0.06, z, z + 2.6, p.ROAD + 0.045)
    for x in np.arange(-60.0, 60.0, 6.0):
        strip(x, x + 2.6, p.NEAR + p.STREET / 2 - 0.06, p.NEAR + p.STREET / 2 + 0.06, p.ROAD + 0.012)
