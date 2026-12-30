# SPDX-License-Identifier: GPL-2.0-or-later
"""The rubbish bins that stand in for goal posts on an empty lot.

    blender -b --factory-startup -P blender/pitch/bins.py

Writes godot/art/models/pitch/bins.glb with two bins that stand on the
origin, both of ribbed sheet steel and as old as each other:

    BinPlain    bare zinc, its lid on
    BinPainted  painted in the second paint of the place, badly dented, its
                lid aslant with a stone on it so that the wind leaves it there

The colours of the points are the codes of cage.py.
"""

import os
import sys

import bpy
import numpy as np
from mathutils import Euler, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import scene_kit as scene  # noqa: E402
from shape_kit import Parts, shade_points  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
MATERIALS = ["steel", "concrete"]
STEEL, CONCRETE = 0, 1
BARE, ACCENT = (0, 0, 0), (0, 0, 1)

# The measures of the game (sim/pitch.gd), in metres.
RADIUS = 0.24
HEIGHT = 0.74
BODY = 0.655
FOOT_RADIUS, TOP_RADIUS = 0.196, 0.222
RIBS = 26
ROUND = RIBS * 4


def _turned(parts, rows, move=None, shut=(False, False)):
    """A sheet turned about the z axis. `rows` are (radius, z, ribs) from the
    foot up; `move` may push each point somewhere else."""
    angles = 2 * np.pi * np.arange(ROUND) / ROUND
    points = []
    for radius, z, ribs in rows:
        wave = np.cos(angles * RIBS)
        r = radius + ribs * np.sign(wave) * np.abs(wave) ** 0.6
        ring = np.stack([np.cos(angles) * r, np.sin(angles) * r, np.full(ROUND, z)], -1)
        points.append(move(ring) if move else ring)
    faces, uvs = [], []
    up = [0.0]
    for a, b in zip(rows[:-1], rows[1:]):
        up.append(up[-1] + np.hypot(b[0] - a[0], b[1] - a[1]))
    size = 2 * np.pi * RADIUS / ROUND
    for i in range(len(rows) - 1):
        for k in range(ROUND):
            n = (k + 1) % ROUND
            faces.append((i * ROUND + k, i * ROUND + n, (i + 1) * ROUND + n, (i + 1) * ROUND + k))
            uvs.append([(up[i], k * size), (up[i], (k + 1) * size),
                        (up[i + 1], (k + 1) * size), (up[i + 1], k * size)])
    for close, row, turn in ((shut[0], 0, True), (shut[1], len(rows) - 1, False)):
        if close:
            loop = [row * ROUND + k for k in range(ROUND)]
            flat = [(np.cos(a) * rows[row][0], np.sin(a) * rows[row][0]) for a in angles]
            faces.append(loop[::-1] if turn else loop)
            uvs.append(flat[::-1] if turn else flat)
    parts._add(np.concatenate(points), faces, uvs, True)


def _dents(places):
    """Pushes the sheet in at (angle, z, how wide, how deep)."""
    def move(ring):
        out = ring.copy()
        r = np.hypot(ring[:, 0], ring[:, 1])
        a = np.arctan2(ring[:, 1], ring[:, 0])
        for angle, z, wide, deep in places:
            off = (a - angle + np.pi) % (2 * np.pi) - np.pi
            far = ((off * RADIUS) ** 2 + (ring[:, 2] - z) ** 2) / wide ** 2
            push = deep * np.exp(-far * 1.4) - deep * 0.18 * np.exp(-(far - 1.6) ** 2)
            out[:, :2] -= ring[:, :2] / r[:, None] * push[:, None]
        return out
    return move


def _body(parts, dents):
    rows = [(FOOT_RADIUS - 0.004, 0.0, 0.0), (FOOT_RADIUS + 0.004, 0.002, 0.0),
            (FOOT_RADIUS + 0.004, 0.030, 0.0), (FOOT_RADIUS - 0.001, 0.036, 0.0)]
    low, high = 0.05, BODY - 0.07
    for i in range(19):
        t = i / 18.0
        z = low + (high - low) * t
        radius = FOOT_RADIUS + (TOP_RADIUS - FOOT_RADIUS) * z / BODY
        ribs = 0.0056 * min(1.0, min(t, 1.0 - t) * 14.0)
        rows.append((radius, z, ribs))
    # A hoop, and the rolled edge.
    top = TOP_RADIUS
    rows += [(top - 0.002, high + 0.012, 0.0), (top + 0.006, high + 0.018, 0.0),
             (top + 0.006, high + 0.028, 0.0), (top - 0.001, high + 0.034, 0.0),
             (top, BODY - 0.014, 0.0), (top + 0.007, BODY - 0.010, 0.0),
             (top + 0.009, BODY - 0.004, 0.0), (top + 0.004, BODY, 0.0),
             (top - 0.006, BODY - 0.003, 0.0), (top - 0.012, BODY - 0.08, 0.0),
             (0.10, BODY - 0.09, 0.0)]
    _turned(parts, rows, _dents(dents), (False, True))
    for side in (0.0, np.pi):
        way = Vector((np.cos(side), np.sin(side), 0.0))
        across = Vector((-np.sin(side), np.cos(side), 0.0))
        out = TOP_RADIUS - 0.002
        loop = [way * out + across * -0.062, way * (out + 0.022) + across * -0.060,
                way * (out + 0.036) + across * -0.040, way * (out + 0.038),
                way * (out + 0.036) + across * 0.040, way * (out + 0.022) + across * 0.060,
                way * out + across * 0.062]
        # The handle hangs a little.
        points = [p + Vector((0, 0, BODY - 0.115 - 0.9 * max(0.0, p.dot(way) - out)))
                  for p in loop]
        parts.tube(points, 0.0052, sides=8)
        for sign in (-1.0, 1.0):
            at = way * out + across * 0.062 * sign + Vector((0, 0, BODY - 0.115))
            parts.ball(at, 0.013, 8, 6, (1, 1, 1))


def _lid(parts, dents, tilt, lift, shift=(0.0, 0.0)):
    r = RADIUS - 0.004
    rows = [(r - 0.004, -0.030, 0.0), (r, -0.028, 0.0), (r + 0.001, -0.004, 0.0),
            (r - 0.004, 0.002, 0.0), (r - 0.024, 0.004, 0.0), (r - 0.032, 0.012, 0.0),
            (r - 0.058, 0.026, 0.0), (r - 0.066, 0.025, 0.0), (r - 0.10, 0.039, 0.0),
            (r - 0.15, 0.050, 0.0), (0.035, 0.056, 0.0), (0.004, 0.057, 0.0)]
    turn = Euler(tilt).to_matrix()
    push = _dents(dents) if dents else None
    place = Vector((shift[0], shift[1], BODY + lift))

    def move(ring):
        ring = push(ring) if push else ring
        return ring @ np.array(turn).T + np.array(place)

    _turned(parts, rows, move, (False, True))
    # The inside of the rim, seen where the lid stands off.
    grip = [Vector(p) for p in ((-0.055, 0, 0.050), (-0.050, 0, 0.074), (-0.026, 0, 0.083),
                                (0.026, 0, 0.083), (0.050, 0, 0.074), (0.055, 0, 0.050))]
    parts.tube([turn @ p + place for p in grip], 0.0062, sides=8)
    return turn, place


def plain():
    parts = Parts(seed=5)
    parts.slot, parts.colour = STEEL, BARE
    _body(parts, [(0.7, 0.30, 0.10, 0.030), (2.9, 0.46, 0.07, 0.018), (4.4, 0.18, 0.09, 0.024),
                  (5.4, 0.42, 0.06, 0.014)])
    _lid(parts, [], (0.02, -0.03, 0.4), 0.004)
    return parts.build("BinPlain", MATERIALS)


def painted():
    parts = Parts(seed=9)
    parts.slot, parts.colour = STEEL, ACCENT
    _body(parts, [(1.6, 0.36, 0.17, 0.058), (3.6, 0.22, 0.10, 0.032), (5.3, 0.44, 0.11, 0.036),
                  (0.3, 0.14, 0.07, 0.02)])
    parts.colour = BARE
    turn, place = _lid(parts, [(2.2, -0.01, 0.09, 0.014)], (0.10, 0.07, 1.1), 0.014,
                       (0.010, -0.012))
    parts.slot = CONCRETE
    at = turn @ Vector((0.07, -0.06, 0.066)) + place
    parts.ball(at, 0.055, 14, 10, (1.25, 0.95, 0.62))
    thing = parts.build("BinPainted", MATERIALS)
    # The stone is a stone, not an egg.
    rng = np.random.default_rng(3)
    for vertex in thing.data.vertices[-(14 * 10 + 20):]:
        if (vertex.co - at).length < 0.09:
            vertex.co += Vector(rng.uniform(-0.004, 0.004, 3))
    return thing


def main():
    scene.empty_scene()
    things = [plain(), painted()]
    floor = scene.mesh_object("floor", [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)],
                              [(0, 1, 2, 3)])
    for thing in things:
        for other in things:
            other.hide_render = other is not thing
        shade_points(thing, strength=0.95)
    bpy.data.objects.remove(floor)
    for thing in things:
        thing.hide_render = False
        co = scene.coordinates(thing.data)
        print("%-10s %6d triangles, up to %.3f m high and %.3f m from its middle" % (
            thing.name, sum(len(p.vertices) - 2 for p in thing.data.polygons),
            co[:, 2].max(), np.hypot(co[:, 0], co[:, 1]).max()))
    scene.write_glb(os.path.join(OUT, "bins.glb"), things)


if __name__ == "__main__":
    main()
