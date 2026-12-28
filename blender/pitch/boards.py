# SPDX-License-Identifier: GPL-2.0-or-later
"""What keeps the ball in before there is a cage: boards, and two fences that
are lower than that of the cage.

    blender -b --factory-startup -P blender/pitch/boards.py

Writes godot/art/models/pitch/boards.glb. All parts run along +x from the origin
with the pitch on their -y side, as in cage.py, whose measures, codes and planks
these share. A bay is 3.3 m long.

    LooseA to LooseE     second-hand boards nailed to pegs, 0.4 m high. Their
                         left ends stand in front of the right ends of the next
    BracedA to BracedD   matched planks on posts with struts, 0.5 m high
    BracedEnd            the post that closes a side of them
    SolidBoards          the boards of the cage alone, on their footing, and
    SolidPost            the short post at the start and the end of a bay
    LowRails, LowEnd     what makes a fence of 1.5 m of them: a post and rails
    HighRails, HighEnd   the same for one of 2.6 m, with
    HighBraceFirst, HighBraceLast   its slanting bars next to a corner
"""

import os
import sys

import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
sys.path.insert(0, os.path.join(ROOT, "blender", "pitch"))
import cage  # noqa: E402
import scene_kit as scene  # noqa: E402
from carpentry import BARE, BOARD, STEEL, TIMBER, Carpenter  # noqa: E402
from shape_kit import Parts, shade_points  # noqa: E402

BAY = cage.BAY
LOW, HIGH = 1.5, 2.6
INWARDS = (0, -1, 0)
# Old paints, and how much of each is left: from doors, crates, a boat, a shed.
SAGE, BLUE = ((0.50, 0.60, 0.47), 0.66), ((0.36, 0.51, 0.62), 0.58)
OCHRE, RED = ((0.80, 0.62, 0.30), 0.55), ((0.60, 0.25, 0.19), 0.62)
WHITE, TEAL = ((0.87, 0.86, 0.81), 0.68), ((0.25, 0.47, 0.47), 0.80)
GREY, BROWN = (BARE, 0.0), ((0.36, 0.25, 0.17), 0.85)

# The boards of each bay: (left end, right end, height of the middle at the
# left, at the right, width, paint). Whatever reaches past the ends of the bay
# overlaps with the next one.
LOOSE = {
    "LooseA": [(-0.05, 2.02, 0.105, 0.100, 0.185, GREY), (1.94, 3.35, 0.112, 0.104, 0.165, SAGE),
               (-0.06, 1.28, 0.300, 0.292, 0.170, BLUE), (1.36, 3.36, 0.296, 0.312, 0.190, GREY)],
    "LooseB": [(-0.06, 3.36, 0.092, 0.098, 0.150, RED), (-0.05, 1.52, 0.232, 0.240, 0.110, GREY),
               (1.46, 3.35, 0.226, 0.236, 0.120, WHITE), (-0.04, 2.30, 0.352, 0.338, 0.115, GREY),
               (2.44, 3.36, 0.356, 0.350, 0.095, OCHRE)],
    "LooseC": [(-0.05, 1.18, 0.120, 0.112, 0.210, GREY), (-0.06, 1.14, 0.318, 0.322, 0.160, OCHRE),
               (2.16, 3.36, 0.104, 0.110, 0.180, GREY), (2.12, 3.35, 0.296, 0.306, 0.175, RED)],
    "LooseD": [(-0.05, 1.70, 0.118, 0.110, 0.200, WHITE), (1.62, 3.36, 0.104, 0.108, 0.170, BROWN),
               (-0.06, 2.62, 0.302, 0.322, 0.140, GREY), (2.70, 3.35, 0.286, 0.280, 0.165, BLUE)],
    "LooseE": [(-0.06, 1.05, 0.108, 0.112, 0.180, BROWN), (0.98, 3.36, 0.098, 0.102, 0.160, GREY),
               (-0.05, 1.90, 0.288, 0.268, 0.155, SAGE), (1.98, 3.35, 0.292, 0.300, 0.200, TEAL)],
}


def _peg(parts, x, height, lean, width=0.058):
    """A stake behind the boards, its head bruised from the hammer."""
    parts.slot, parts.colour, parts.wood = TIMBER, BARE, (0.0, parts.rng.uniform(0.0, 0.35))
    parts.timber((x, 0.082, -0.06), (x + lean, 0.080 + parts.rng.uniform(0.0, 0.03), height), width,
                 0.044, INWARDS, 2, 0.007, 0.0, 0.12, 0.003, (0.0, 0.012), 2, (0.0, 0.01))


def loose(name, seed):
    parts = Carpenter(seed=seed)
    rng = np.random.default_rng(seed + 100)
    spots = sorted({0.16, 1.12, 2.24, 3.02} if name != "LooseC" else {0.18, 1.04, 2.26, 3.04})
    for x in spots:
        _peg(parts, x, rng.uniform(0.33, 0.50), rng.uniform(-0.05, 0.05))
    for left, right, low, high, width, (paint, share) in LOOSE[name]:
        parts.slot = TIMBER
        parts.colour = paint
        parts.wood = (share, rng.uniform(0.0, 0.25))
        # Behind the one before it at its right end, in front of the next at its left.
        ends = (0.016 + rng.uniform(0.0, 0.004), 0.043 - rng.uniform(0.0, 0.003))
        torn = rng.uniform(0.0, 0.035, 2)
        parts.timber((left, ends[0], low), (right, ends[1], high), width, 0.024, INWARDS,
                     max(3, int((right - left) / 0.42)), 0.0035, rng.uniform(0.0, 0.006),
                     rng.uniform(-0.06, 0.06), 0.0045, tuple(torn), 3,
                     tuple(rng.uniform(-0.02, 0.02, 2)))
        for x in spots:
            if left + 0.03 < x < right - 0.03:
                t = (x - left) / (right - left)
                face = ends[0] + (ends[1] - ends[0]) * t - 0.012
                z = low + (high - low) * t
                for dz in (-0.28, 0.24):
                    parts.nail((x + rng.uniform(-0.012, 0.012), face - 0.004, z + dz * width),
                               INWARDS, 0.0065)
    if name == "LooseC":
        _cupboard_door(parts, 1.16, 2.14)
    if name == "LooseE":
        # A split board, held by a scrap across it.
        parts.colour, parts.wood = BARE, (0.0, 0.75)
        parts.timber((1.52, -0.0005, 0.05), (1.50, 0.0015, 0.355), 0.085, 0.018, INWARDS, 1, 0.003)
        for z in (0.10, 0.27):
            parts.nail((1.51, -0.011, z), INWARDS, 0.0065)
    return parts.build(name)


def _cupboard_door(parts, x0, x1):
    """The door of a cupboard, on its side, with the hole of its handle."""
    parts.slot, parts.colour, parts.wood = TIMBER, TEAL[0], (0.80, 0.1)
    low, high, tilt = 0.022, 0.405, 0.012
    parts.timber((x0, 0.026, (low + high) / 2 + tilt), (x1, 0.028, (low + high) / 2 - tilt),
                 high - low, 0.016, INWARDS, 2, 0.002)
    for z in (low + 0.033, high - 0.033):
        parts.timber((x0, 0.012, z + tilt), (x1, 0.014, z - tilt), 0.066, 0.014, INWARDS, 2, 0.003)
    for x in (x0 + 0.035, x1 - 0.035):
        parts.timber((x, 0.0125, low + 0.066), (x, 0.0125, high - 0.066), 0.068, 0.0135, INWARDS, 1,
                     0.003)
    parts.slot = STEEL
    parts.tube([(x1 - 0.036, 0.006, 0.20), (x1 - 0.036, -0.0005, 0.20)], [0.016, 0.013], 8)


def braced(name, seed, fresh):
    """`fresh` are the planks that were put in later: (row, half or None)."""
    parts = Carpenter(seed=seed)
    rng = np.random.default_rng(seed + 100)
    for x in (0.0, BAY * 0.5):
        _braced_post(parts, x, rng)
    # Matched planks, 16 cm wide, that meet at the posts.
    for row, (z0, z1) in enumerate(((0.025, 0.178), (0.184, 0.336), (0.342, 0.496))):
        halves = [(0.0, BAY)] if (row + seed) % 3 == 0 else [(0.0, BAY * 0.5), (BAY * 0.5, BAY)]
        for half, (x0, x1) in enumerate(halves):
            new = (row, half) in fresh
            parts.slot, parts.colour = TIMBER, BARE if new else BOARD
            if new:
                parts.wood = (0.0, rng.uniform(0.85, 1.0))
            else:
                parts.wood = (rng.uniform(0.30, 0.62), rng.uniform(0.0, 0.3))
            back = rng.uniform(0.0, 0.004)
            parts.timber((x0 + 0.002, 0.0155 + back, (z0 + z1) / 2 + rng.uniform(-0.002, 0.002)),
                         (x1 - 0.002, 0.0155 + back, (z0 + z1) / 2 + rng.uniform(-0.002, 0.002)),
                         z1 - z0, 0.027, INWARDS, 6 if x1 - x0 > 2 else 3, 0.0045, 0.0,
                         rng.uniform(-0.02, 0.02), 0.0008)
            for x in (x0 + 0.03, x1 - 0.03) + ((BAY * 0.5,) if x1 - x0 > 2 else ()):
                for dz in (0.036, 0.114):
                    parts.nail((x, 0.001 + back, z0 + dz), INWARDS, 0.006)
    return parts.build(name)


def _braced_post(parts, x, rng):
    parts.slot, parts.colour, parts.wood = TIMBER, BARE, (0.0, rng.uniform(0.35, 0.6))
    parts.timber((x, 0.068, -0.05), (x, 0.068, 0.525 + rng.uniform(-0.01, 0.01)), 0.074, 0.070,
                 INWARDS, 2, 0.005, slant=(0.0, 0.012))
    # A strut to a stake further out.
    parts.wood = (0.0, rng.uniform(0.45, 0.7))
    parts.timber((x + 0.052, 0.075, 0.43), (x + 0.052, 0.50, 0.015), 0.062, 0.030,
                 (1, 0, 0), 2, 0.004)
    parts.timber((x + 0.010, 0.475, -0.08), (x + 0.012, 0.485, 0.17), 0.046, 0.046,
                 INWARDS, 1, 0.005)
    parts.nail((x + 0.068, 0.10, 0.405), (1, 0, 0), 0.0065)


def braced_end():
    parts = Carpenter(seed=77)
    _braced_post(parts, 0.0, np.random.default_rng(78))
    return parts.build("BracedEnd")


def solid_boards():
    parts = Carpenter(seed=5)
    cage.boards(parts, np.random.default_rng(6), False)
    for x in cage.BOLTS_X:
        for z in cage.BOLTS_Z:
            parts.nail((x, 0.0015, z), INWARDS, 0.012)
    cage.footing(parts, 2)
    return parts.build("SolidBoards", cage.MATERIALS)


def solid_post():
    parts = Parts(seed=7)
    cage.post(parts, 0.0, cage.POST, 0.425, (), False)
    return parts.build("SolidPost", cage.MATERIALS)


def rails(name, height):
    parts = Parts(seed=8)
    cage.post(parts, 0.0, height=height, fine=False)
    cage.rails(parts, height, 2)
    return parts.build(name, cage.MATERIALS)


def main():
    scene.empty_scene()
    things = [loose(name, 50 + i) for i, name in enumerate(LOOSE)]
    things += [braced("BracedA", 60, {(2, 1), (0, 0)}), braced("BracedB", 61, {(0, 0), (1, 1)}),
               braced("BracedC", 62, {(2, 0)}), braced("BracedD", 63, {(1, 0)}), braced_end(),
               solid_boards(), solid_post(), rails("LowRails", LOW), cage.end("LowEnd", LOW),
               rails("HighRails", HIGH), cage.end("HighEnd", HIGH),
               cage.brace("HighBraceFirst", 0.0, BAY, HIGH - 0.3, 2),
               cage.brace("HighBraceLast", BAY, 0.0, HIGH - 0.3, 2)]
    floor = scene.mesh_object("floor", [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)],
                              [(0, 1, 2, 3)])
    # Every part is shaded alone, between its neighbours, over the ground.
    for thing in things:
        for other in things:
            other.hide_render = other is not thing
        beside = []
        co = scene.coordinates(thing.data)
        if co[:, 0].max() > BAY - 0.1:
            for i in (-1, 1):
                copy = bpy.data.objects.new("beside", thing.data)
                copy.location.x = i * BAY
                bpy.context.scene.collection.objects.link(copy)
                beside.append(copy)
        shade_points(thing, strength=0.9)
        for copy in beside:
            bpy.data.objects.remove(copy)
    bpy.data.objects.remove(floor)
    for thing in things:
        thing.hide_render = False
        co = scene.coordinates(thing.data)
        print("%-14s %5d triangles, front at %.3f, %.2f m high" % (
            thing.name, sum(len(p.vertices) - 2 for p in thing.data.polygons), co[:, 1].min(),
            co[:, 2].max()))
    scene.write_glb(os.path.join(cage.OUT, "boards.glb"), things)


if __name__ == "__main__":
    main()
