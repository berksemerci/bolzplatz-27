# SPDX-License-Identifier: GPL-2.0-or-later
"""What the landmarks need besides the tool box of the harbour: walls with
arched openings, windows of cast iron, lattices of thin bars, and a way to
bake things that belong together but are made of both sets of materials.
Imported by the other scripts."""
import math
import os

import bpy
import numpy as np

import buildings as b
import making
from kit import unit

COPING = (0.86, 0.83, 0.77)
SOOT = (0.2, 0.19, 0.19)


# --- bars ---------------------------------------------------------------------------------

def bar(kit, start, end, wide, high=None, up=(0.0, 1.0, 0.0)):
    """A squared bar without its ends: lattices are made of many of these."""
    high = high or wide
    start, end = np.asarray(start, dtype=float), np.asarray(end, dtype=float)
    along = unit(end - start)
    up = np.asarray(up, dtype=float)
    if abs(along @ up) > 0.98:
        up = np.array([0.0, 0.0, 1.0]) if abs(along[2]) < 0.9 else np.array([1.0, 0.0, 0.0])
    side = unit(np.cross(along, up))
    up = np.cross(side, along)
    long = float(np.linalg.norm(end - start))
    before = kit.matrix
    m = np.eye(4)
    m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = along, up, side, start
    kit.matrix = before @ m
    h, w = high / 2, wide / 2
    points = [(x, y, z) for x in (0.0, long) for y, z in ((-h, -w), (h, -w), (h, w), (-h, w))]
    kit.faceted(points, [[k, k + 4, (k + 1) % 4 + 4, (k + 1) % 4][::-1] for k in range(4)], 0)
    kit.matrix = before


def round_(angle, radius, y):
    """A place on a circle around the upright axis; 0 degrees looks along z."""
    a = math.radians(angle)
    return np.array((math.sin(a) * radius, y, math.cos(a) * radius))


def rail(kit, path, high=1.05, gap=1.6, thick=0.045, rows=2):
    """A railing along `path`, a list of places it has its corners at."""
    path = [np.asarray(at, dtype=float) for at in path]
    up = np.array((0.0, 1.0, 0.0))
    for a, c in zip(path, path[1:]):
        for k in range(rows):
            y = up * high * (1.0 - k / rows)
            bar(kit, a + y, c + y, thick)
        count = max(1, round(float(np.linalg.norm(c - a)) / gap))
        for i in range(count):
            at = a + (c - a) * i / count
            bar(kit, at, at + up * high, thick)
    bar(kit, path[-1], path[-1] + up * high, thick)


def climb(kit, foot, top, wide=0.42, step=0.5, thick=0.04, out=(0.0, 0.0, 1.0)):
    """A ladder between two places; `out` is where somebody on it hangs."""
    foot, top = np.asarray(foot, dtype=float), np.asarray(top, dtype=float)
    side = unit(np.cross(top - foot, out)) * wide / 2
    for s in (-1, 1):
        bar(kit, foot + side * s, top + side * s, thick)
    count = max(1, int(np.linalg.norm(top - foot) / step))
    for i in range(count):
        at = foot + (top - foot) * (i + 0.5) / count
        bar(kit, at - side, at + side, thick * 0.7)


def lace(kit, a0, a1, c0, c1, bays, thick, cross=False):
    """Diagonals between two bars, from a0 to a1 and from c0 to c1."""
    a0, a1, c0, c1 = (np.asarray(v, dtype=float) for v in (a0, a1, c0, c1))
    for i in range(bays):
        t, u = i / bays, (i + 1) / bays
        p, q = a0 + (a1 - a0) * t, c0 + (c1 - c0) * u
        r, s = c0 + (c1 - c0) * t, a0 + (a1 - a0) * u
        if cross or i % 2 == 0:
            bar(kit, p, q, thick)
        if cross or i % 2:
            bar(kit, r, s, thick)


# --- walls --------------------------------------------------------------------------------

def arched(kit, x0, x1, y0, y1, holes=(), z=0.0, deep=0.2, layer="brick", paint=(1, 1, 1), by="own", gable=0.0,
           parts=8):
    """As buildings.wall, but the openings (x0, y0, x1, y1, rise) end in an
    arch that is `rise` metres high at its middle; without a rise they are
    square."""
    square = [h[:4] for h in holes]
    # The sides of an opening that `wall` makes look into the wall, so the
    # game never draws them: they are made here, and those are kept tiny.
    b.wall(kit, x0, x1, y0, y1, square, z, 0.002, layer, paint, by, gable)
    for h in holes:
        rise = h[4] if len(h) > 4 else 0.0
        _sides(kit, h[:4], rise, y0, z, deep)
        if rise > 0.0:
            _spandrels(kit, h, z, deep, parts)


def _sides(kit, h, rise, ground, z, deep):
    """The sides of an opening as far up as its arch begins, what it stands
    on, and the top of one without an arch."""
    a, low, c, top = h
    high = top - rise
    lines = [((a, high), (a, low)), ((c, low), (c, high))]
    if low > ground + 1e-6:
        lines.append(((a, low), (c, low)))
    if rise <= 0.0:
        lines.append(((c, high), (a, high)))
    for (px, py), (qx, qy) in lines:
        flat = (lambda x, y, d: (x, d)) if py == qy else (lambda x, y, d: (d, y))
        # Each catches another light.
        with kit.light(0.0):
            kit.add([(px, py, z), (qx, qy, z), (qx, qy, z - deep), (px, py, z - deep)], [[0, 1, 2, 3]],
                    [flat(px, py, 0.0), flat(qx, qy, 0.0), flat(qx, qy, deep), flat(px, py, deep)])


def arch_line(h, parts=8):
    """The under side of the arch of an opening, from left to right."""
    a, _, c, top, rise = h
    half, mid = (c - a) / 2, (a + c) / 2
    return [(mid - half * math.cos(t), top - rise + rise * math.sin(t)) for t in np.linspace(0.0, math.pi, parts + 1)]


def _spandrels(kit, h, z, deep, parts):
    """The wall above an arch and the under side of it."""
    top = h[3]
    line = arch_line(h, parts)
    points, faces, uv = [], [], []

    def face(ring, at):
        faces.append(list(range(len(points), len(points) + 4)))
        points.extend(ring)
        uv.extend(at)

    run = 0.0
    for (ax, ay), (cx, cy) in zip(line, line[1:]):
        flat = [(ax, ay), (cx, cy), (cx, top), (ax, top)]
        if cy > top - 1e-6:
            flat = [(ax, ay), (cx, cy), (ax, top), (ax, top)]
        elif ay > top - 1e-6:
            flat = [(ax, ay), (cx, cy), (cx, top), (cx, top)]
        face([(x, y, z) for x, y in flat], flat)
        long = math.hypot(cx - ax, cy - ay)
        face([(cx, cy, z), (ax, ay, z), (ax, ay, z - deep), (cx, cy, z - deep)],
             [(run + long, 0.0), (run, 0.0), (run, deep), (run + long, deep)])
        run += long
    # One small chart for all of it: the light hardly changes there.
    with kit.light(0.0):
        kit.add(points, faces, uv)


def hood(kit, h, z=0.0, wide=0.2, out=0.05, parts=8, feet=0.0):
    """Bricks or stone set around the arch of an opening."""
    a, _, c, top, rise = h
    mid = (a + c) / 2
    line = np.array(arch_line(h, parts))
    half = (c - a) / 2
    outer = np.array([(mid + (x - mid) * (half + wide) / half, top - rise + (y - top + rise) * (rise + wide)
                       / max(rise, 1e-6)) for x, y in line])
    if feet > 0.0:
        line = np.concatenate([line[:1] - (0.0, feet), line, line[-1:] - (0.0, feet)])
        outer = np.concatenate([outer[:1] - (0.0, feet), outer, outer[-1:] - (0.0, feet)])
    at = lambda row, d: [(x, y, d) for x, y in row]
    kit.surface([at(line, z + out), at(outer, z + out)])
    kit.surface([at(outer, z + out), at(outer, z - 0.02)])
    kit.surface([at(line, z - 0.02), at(line, z + out)])


def iron_window(kit, h, z=-0.14, across=4, up=6, paint=(0.34, 0.37, 0.37), by="own", thin=0.035, whole=False,
                glass="lit"):
    """Panes in a grid of cast iron behind an opening, square or arched: the
    bars are flat, or `whole` where one comes near them."""
    a, y, c, top = h[:4]
    rise = h[4] if len(h) > 4 else 0.0
    half, mid = (c - a) / 2, (a + c) / 2

    def roof(x):
        """How high the opening is at x."""
        if rise <= 0.0:
            return top
        return top - rise + rise * math.sqrt(max(0.0, 1.0 - ((x - mid) / half) ** 2))

    with kit.light(0.0):
        b.pane(kit, a, y, c, top, z, glass)
        kit.use("plain", paint, by)

        def strip(x0, y0, x1, y1):
            if whole:
                kit.box((x0, y0, z - 0.01), (x1, y1, z + 0.035), 0.0)
            else:
                kit.add([(x0, y0, z + 0.02), (x1, y0, z + 0.02), (x1, y1, z + 0.02), (x0, y1, z + 0.02)],
                        [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)])

        for i in range(across + 1):
            x = a + (c - a) * i / across
            wide = thin * (1.6 if i in (0, across) else 1.0)
            if roof(x) - y > 0.02:
                strip(max(x - wide / 2, a), y, min(x + wide / 2, c), roof(x))
        for i in range(up + 1):
            at = y + (top - y) * i / up
            reach = half
            if rise > 0.0 and at > top - rise:
                reach = half * math.sqrt(max(0.0, 1.0 - ((at - top + rise) / rise) ** 2))
            if reach > 0.05:
                strip(mid - reach, at - thin / 2, mid + reach, at + thin / 2)


def sill(kit, h, z=0.0, paint=COPING, high=0.14, out=0.1, over=0.12, deep=0.16, layer="concrete"):
    with kit.light(0.0):
        kit.use(layer, paint)
        kit.box((h[0] - over, h[1] - high, z - deep), (h[2] + over, h[1], z + out), 0.0, 0)


def teeth(kit, x0, x1, y, count, high=0.24, out=0.12, z=0.0, share=0.5):
    """A row of bricks that stand out under an eave."""
    step = (x1 - x0) / count
    for i in range(count):
        x = x0 + (i + 0.5) * step
        kit.box((x - step * share / 2, y, z - 0.02), (x + step * share / 2, y + high, z + out), 0.0, 1)


def hung_lamp(kit, out=0.55, size=1.0):
    """A lamp under an enamelled shade on a bent pipe, on a wall that looks
    along z."""
    kit.use("iron", (0.6, 0.63, 0.62))
    kit.tube([(0, 0, 0), (0, 0.22, 0.05), (0, 0.3, out * 0.5), (0, 0.2, out), (0, 0.05, out)], 0.022, 5)
    with kit.at(0.0, 0.0, out, scale=size):
        kit.use("plain", (0.24, 0.36, 0.33))
        kit.turned([(0.27, -0.06), (0.25, -0.03), (0.1, 0.06), (0.04, 0.1), (0.0, 0.1)], 12)
        kit.use("plain", (0.88, 0.88, 0.84))
        kit.turned([(0.0, 0.03), (0.1, 0.03), (0.27, -0.06)][::-1], 12)
        kit.use("plain", (1.0, 0.95, 0.85), by="lamp")
        kit.turned([(0.0, -0.13), (0.06, -0.09), (0.07, -0.03), (0.0, 0.03)], 8)


# --- to a file ----------------------------------------------------------------------------

def make_groups(o, groups, called):
    """Things the game puts up somewhere, as making.make_apart, but each of
    `groups` is (kits with the set of materials each uses, lamps near them):
    what is in one group stands together and throws shadows on the rest of
    it. All the light lies in the corners. Writes `called`.glb."""
    import bake
    colours = making.means(os.path.join(making.NOTES, "harbour"))
    making.start()
    things, lamps = [], []
    apart = 200.0
    for i, (kits, near) in enumerate(groups):
        for kit, which in kits:
            t = making.finish(kit, which)
            bake._bounce_colours(t["thing"], colours)
            t["thing"].location = (i * apart, 0.0, 0.0)
            things.append(t)
        lamps += [((at[0] + i * apart, at[1], at[2]), power) for at, power in near]
    bpy.ops.mesh.primitive_plane_add(size=20000.0, location=(0.0, 0.0, -0.03))
    ground = bpy.context.object
    ground.data.attributes.new("Bounce", "FLOAT_COLOR", "FACE").data[0].color = (0.2, 0.19, 0.18, 1.0)
    bpy.context.view_layer.update()
    found = {}
    for i, time in enumerate(o.times):
        bake.bake(things, time, o.size, o.samples, o.notes, [ground], i > 0, lamps)
        found[time] = [bake.corners(t["thing"]) for t in things]
    for time in making.TIMES:
        for t, uv in zip(things, found.get(time, found[o.times[0]])):
            layers = t["thing"].data.uv_layers
            name = "Light" if time == "day" else time
            layer = layers[name] if name in layers else layers.new(name=name)
            layer.data.foreach_set("uv", uv)
    bpy.data.objects.remove(ground)
    for t in things:
        t["thing"].location = (0.0, 0.0, 0.0)
        print("%-18s %7d triangles" % (t["thing"].name, t["triangles"]))
    making.export(things, os.path.join(o.out, called + ".glb"))
    making.compact(os.path.join(o.out, called + ".glb"))
    return things
