# SPDX-License-Identifier: GPL-2.0-or-later
"""Two more nets for the frame of cage.py: one that has seen better days and
one that will see many.

    blender -b --factory-startup -P blender/pitch/nets.py

Writes godot/art/models/pitch/nets.glb.

    PatchedNet    hangs in bags from too few hooks, has holes, some of them
                  mended with twine of another colour, and loose ends
    StrongNet     taut, tied at every knot

One face is one mesh of the netting. The colours of the points are what
the twine is dyed in, as it is written; white leaves it as it is.
"""

import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
sys.path.insert(0, os.path.join(ROOT, "blender", "pitch"))
import cage  # noqa: E402
import scene_kit as scene  # noqa: E402

# Width of a mesh in the game (match/pitch_view.gd), in metres.
CELL = 0.105
BLUE, ORANGE = (0.20, 0.42, 0.72), (0.90, 0.42, 0.16)

Y, TOP = cage.GOAL_HALF_WIDTH + cage.POST_RADIUS, cage.GOAL_HEIGHT + cage.POST_RADIUS
BACK = cage.GOAL_DEPTH
# Holes and patches: a point of the net and how far each reaches along x, y
# and z.
HOLES = [((BACK, -0.95, 0.62), (0.05, 0.42, 0.27)), ((BACK, 1.30, 1.38), (0.05, 0.22, 0.36)),
         ((0.62, Y, 0.95), (0.27, 0.05, 0.34)), ((0.72, 0.35, TOP), (0.27, 0.34, 0.05)),
         ((0.50, -Y, 0.12), (0.30, 0.05, 0.20))]
PATCHES = [((BACK, 0.42, 0.92), (0.05, 0.36, 0.30), BLUE),
           ((BACK, -1.55, 1.55), (0.05, 0.25, 0.22), ORANGE),
           ((0.55, -1.05, TOP), (0.26, 0.30, 0.05), ORANGE),
           ((0.70, -Y, 1.30), (0.28, 0.05, 0.30), BLUE)]


def _near(p, place, reach):
    """Below 1 inside of a ragged oval."""
    away = [(p[i] - place[i]) / reach[i] for i in range(3)]
    return sum(a * a for a in away) + 0.35 * np.sin(p[1] * 37.0 + p[2] * 23.0 + p[0] * 31.0) * 0.8


def _torn(p):
    return any(_near(p, place, reach) < 1.0 for place, reach in HOLES)


def _paint(thing, flat):
    """Dyes the meshes of the patches; `flat` are where the middles of the
    faces were before the net was hung."""
    mesh = thing.data
    colours = np.ones((len(mesh.loops), 4), np.float32)
    for polygon, middle in zip(mesh.polygons, flat):
        for place, reach, dye in PATCHES:
            if _near(middle, place, reach) < 1.0:
                for corner in polygon.loop_indices:
                    colours[corner, :3] = dye
    layer = mesh.color_attributes.new("dye", "FLOAT_COLOR", "CORNER")
    layer.data.foreach_set("color", colours.ravel())
    mesh.color_attributes.active_color = layer


def _loose_ends(thing, seed):
    """Twine that hangs from the edges of the holes. A strip whose place on
    the texture never leaves a strand is all twine."""
    rng = np.random.default_rng(seed)
    mesh = bmesh.new()
    mesh.from_mesh(thing.data)
    uv = mesh.loops.layers.uv.active
    dye = mesh.loops.layers.float_color.active
    torn = [v for v in mesh.verts if any(e.is_boundary for e in v.link_edges)
            and any(_near(v.co, place, [r + 0.16 for r in reach]) < 1.6 for place, reach in HOLES)]
    for v in torn:
        if rng.random() > 0.42:
            continue
        length, half = rng.uniform(0.05, 0.17), 0.0042
        side = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)).normalized()
        drift = Vector((rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), 0))
        colour = (*ORANGE, 1) if rng.random() < 0.2 else (1, 1, 1, 1)
        rows = []
        for t in (0.0, 0.35, 0.7, 1.0):
            at = v.co + drift * (length * t) + side * (0.02 * np.sin(t * 4.0))
            at.z -= length * t
            at.z = max(at.z, 0.004)
            rows.append([mesh.verts.new(at - side * half), mesh.verts.new(at + side * half)])
        for i in range(3):
            face = mesh.faces.new((rows[i][0], rows[i][1], rows[i + 1][1], rows[i + 1][0]))
            face.smooth = True
            for loop, down in zip(face.loops, (i, i, i + 1, i + 1)):
                loop[uv].uv = (0.0, down * 0.05)
                loop[dye] = colour
    mesh.to_mesh(thing.data)
    mesh.free()


def patched():
    flat = []

    def cut(middle):
        gone = _torn(middle)
        if not gone:
            flat.append(tuple(middle))
        return gone

    thing = cage.net("PatchedNet", 0.05, 7, 0.12, 2.0, CELL, cut)
    _paint(thing, flat)
    _loose_ends(thing, 71)
    return thing


def strong():
    return cage.net("StrongNet", -0.012, 1, 1.0, 0.6, CELL)


def main():
    scene.empty_scene()
    things = [patched(), strong()]
    for thing in things:
        co = scene.coordinates(thing.data)
        print("%-11s %5d triangles, x %.2f to %.2f, y up to %.2f, z %.2f to %.2f" % (
            thing.name, sum(len(p.vertices) - 2 for p in thing.data.polygons), co[:, 0].min(),
            co[:, 0].max(), np.abs(co[:, 1]).max(), co[:, 2].min(), co[:, 2].max()))
    scene.write_glb(os.path.join(cage.OUT, "nets.glb"), things)


if __name__ == "__main__":
    main()
