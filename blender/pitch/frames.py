# SPDX-License-Identifier: GPL-2.0-or-later
"""The goals a ground has before it can pay for proper ones, and after.

    blender -b --factory-startup -P blender/pitch/frames.py

Writes godot/art/models/pitch/frames.glb. Every goal has its line through the
origin and is open towards -x, as in cage.py, whose measures and codes these
share. No net hangs in them, and nothing of them stands in the mouth.

    OldGoal, OtherOldGoal   two old fence posts each, and planks nailed across
    BracedGoal    squared timber with braces outside of the posts
    PlanedGoal    planed beams in the paint of the goals, in metal shoes
    OpenGoal      steel posts and a bar, propped up from behind
    Mended        what holds a rusty goal together: a splint and some wire
    Clamps        what holds a galvanised one together
    BackClamps    the same for the frame behind it that carries a net
    NetWeights    blocks on the rail behind a net, so that it stays down
    Peg           a peg with a turn of rope around it, for lines of rope
"""

import os
import sys

import bpy
import numpy as np
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
sys.path.insert(0, os.path.join(ROOT, "blender", "pitch"))
import cage  # noqa: E402
import scene_kit as scene  # noqa: E402
from carpentry import (BARE, CONCRETE, FENCE, GOAL, ROPE, RUST, STEEL, TIMBER,  # noqa: E402
                       Carpenter)
from shape_kit import shade_points  # noqa: E402

R = cage.POST_RADIUS
SIDE = cage.GOAL_HALF_WIDTH + R
TOP = cage.GOAL_HEIGHT + R
BACK = cage.GOAL_DEPTH
GREY = (0.0, 0.0)


def _box(parts, a, b, bevel):
    """A box between any two of its opposite corners."""
    parts.box(np.minimum(a, b), np.maximum(a, b), bevel)


def _stone(parts, at, size, squash):
    first = len(parts.vertices)
    parts.slot, parts.colour = CONCRETE, BARE
    parts.ball(at, size, 9, 6, squash)
    lumps = parts.rng.uniform(0.80, 1.12, 9 * 7)
    for i in range(9 * 7):
        # The points at both ends of the ball stay together.
        row = i // 9
        lump = 1.0 if row in (0, 6) else float(lumps[i])
        parts.vertices[first + i] = Vector(at) + (parts.vertices[first + i] - Vector(at)) * lump


def _old_post(parts, side, top, lean, seed_paint):
    parts.slot, parts.colour, parts.wood = TIMBER, seed_paint[0], seed_paint[1]
    y = side * (SIDE + 0.004)
    first = len(parts.vertices)
    path = [(0.0, y, -0.06), (0.002, y + side * 0.002, 0.35), (-0.003, y + side * 0.004, 0.8),
            (0.004, y, 1.25), (0.0, y + side * 0.003, 1.7), (0.003, y + side * lean * 0.6, 2.0),
            (0.004, y + side * lean, top)]
    parts.pole(path, [0.054, 0.053, 0.050, 0.052, 0.050, 0.049, 0.046], 9, 0.10)
    # Its head was cut with an axe, aslant, long ago.
    for i in range(first + 6 * 9, first + 7 * 9):
        p = parts.vertices[i]
        p.z += (p.y - y) * side * -0.55 + p.x * 0.4


def _wire_curl(parts, at, way, seed):
    """The end of a wire that once ran along the fence."""
    rng = np.random.default_rng(seed)
    parts.slot, parts.colour = RUST, BARE
    at, way = Vector(at), Vector(way)
    points = []
    for i in range(15):
        t = i / 14.0
        a = t * 8.5 + rng.uniform(-0.1, 0.1)
        points.append(at + way * (0.13 * t - 0.012)
                      + Vector((np.sin(a), 0.3 * np.cos(a * 0.8), np.cos(a))) * 0.045 * t
                      - Vector((0, 0, 0.10)) * t * t)
    parts.tube(points, 0.003, 4)


def old_goal(name, seed, tops, paints, bar):
    """`bar` is the height of the bar's middle at its left end, where the two
    planks meet, and at its right end."""
    parts = Carpenter(seed=seed)
    for side, top, lean, paint in zip((-1, 1), tops, (0.012, 0.02), paints):
        _old_post(parts, side, top, lean, paint)
    parts.slot, parts.wood = TIMBER, GREY
    front = -R - 0.012
    left, middle, right = bar
    # Two planks, neither of them long enough, nailed to each other.
    parts.colour = (0.62, 0.70, 0.66)
    parts.wood = (0.16, 0.05)
    parts.timber((front, -SIDE - 0.21, left), (front, 0.62, middle), 0.118, 0.027, (-1, 0, 0), 8,
                 0.003, 0.010, 0.05, 0.004, (0.045, 0.075), 6)
    parts.wood = (0.0, 0.12)
    parts.timber((front + 0.029, -0.10, middle + 0.008), (front - 0.004, SIDE + 0.29, right), 0.112,
                 0.025, (-1, 0, 0), 8, 0.003, 0.0, -0.06, 0.005, (0.09, 0.05), 6)
    for y, z in ((-SIDE - 0.018, left + 0.03), (-SIDE + 0.016, left - 0.028),
                 (SIDE + 0.014, right + 0.03), (SIDE - 0.018, right - 0.03),
                 (-0.02, middle + 0.03), (0.13, middle - 0.02), (0.33, middle + 0.026),
                 (0.50, middle - 0.018)):
        parts.nail((front - 0.014, y, z), (-1, 0, 0), 0.0075)
    # Rope around one joint, crosswise.
    parts.slot, parts.colour, parts.wood = TIMBER, ROPE, (1.0, 0.5)
    for lean, spread in ((0.055, 0.017), (-0.055, 0.017)):
        parts.lashing((-0.013, -SIDE - 0.003, left), (0, 0, 1), (0.079, 0.070), 4, 0.0078, spread,
                      lean)
    end = Vector((-0.03, -SIDE - 0.075, left - 0.05))
    parts.rope([end, end + Vector((-0.012, -0.012, -0.06)), end + Vector((-0.004, -0.018, -0.15)),
                end + Vector((-0.014, -0.012, -0.23))], [0.0078, 0.0075, 0.0072, 0.011], 5)
    # Wire around the others.
    parts.slot, parts.colour = RUST, BARE
    parts.lashing((-0.013, SIDE + 0.006, right), (0, 0, 1), (0.077, 0.066), 5, 0.0030, 0.009,
                  0.062, 4)
    parts.lashing((front + 0.012, 0.24, middle), (0, 1, 0), (0.034, 0.068), 6, 0.0028, 0.008,
                  0.006, 4, 10)
    _wire_curl(parts, (0.0, SIDE + 0.05, 1.32), (0.0, 1.0, 0.1), seed)
    _wire_curl(parts, (0.0, -SIDE - 0.05, 0.86), (0.1, -1.0, 0.0), seed + 1)
    # Wedged in with what lay around.
    rng = np.random.default_rng(seed)
    for side in (-1, 1):
        for angle in (0.3, 1.5, 2.7):
            a = angle + rng.uniform(-0.3, 0.3)
            size = rng.uniform(0.045, 0.075)
            _stone(parts, (np.cos(a) * 0.115, side * (SIDE + np.sin(a) * 0.115), size * 0.35), size,
                   (1.15, 0.9, 0.75))
    return parts.build(name)


def braced_goal():
    parts = Carpenter(seed=31)
    parts.slot = TIMBER
    half, reach = 0.048, 0.47
    # Posts and bar are oiled against the rain; what props them up is not.
    oil = (0.49, 0.32, 0.19)
    parts.colour, parts.wood = oil, (0.84, 0.82)
    parts.timber((0, -SIDE - reach, TOP), (0, SIDE + reach, TOP), 0.10, 0.096, (-1, 0, 0), 10,
                 0.006,
                 0.0, 0.01, 0.0015)
    for s in (-1, 1):
        y = s * SIDE
        parts.colour, parts.wood = oil, (0.80, 0.70)
        parts.timber((0, y, -0.05), (0, y, 2.0), 0.096, 0.096, (-1, 0, 0), 6, 0.006, 0, 0.02,
                     0.0015)
        # The brace, outside of the post, let into the bar and the post.
        parts.colour, parts.wood = BARE, (0.0, 0.92)
        parts.timber((0, y + s * (reach - 0.05), TOP - 0.03), (0, y + s * 0.03, TOP - 0.50), 0.072,
                     0.052, (-1, 0, 0), 3, 0.005)
        # Propped up from behind, on a sill with a stake at its end.
        parts.wood = (0.0, 0.62)
        parts.timber((0.02, y + s * 0.012, 1.62), (1.12, y + s * 0.012, 0.03), 0.072, 0.046,
                     (0, s, 0), 4, 0.005)
        parts.wood = (0.0, 0.55)
        parts.timber((0.035, y + s * 0.056, 0.045), (1.27, y + s * 0.056, 0.030), 0.074, 0.040,
                     (0, s, 0), 4, 0.005)
        parts.timber((1.17, y + s * 0.104, -0.08), (1.19, y + s * 0.106, 0.24), 0.05, 0.045,
                     (0, s, 0), 2, 0.004)
        for x, dy, z in ((0.03, 0.036, 1.60), (0.05, 0.036, 1.56), (1.05, 0.077, 0.05),
                         (0.02, 0.077, 0.055)):
            parts.nail((x, y + s * dy, z), (0, s, 0), 0.007)
        for at in ((y + s * 0.045, TOP - 0.47), (y + s * 0.072, TOP - 0.43),
                   (y + s * (reach - 0.09), TOP - 0.075), (y + s * (reach - 0.12), TOP - 0.115)):
            parts.nail((-0.027, at[0], at[1]), (-1, 0, 0), 0.007)
        # Two coach screws hold the bar on its post.
        parts.slot, parts.colour = STEEL, BARE
        for dy in (-0.018, 0.022):
            parts.screw((-half - 0.0005, y + dy, TOP + 0.022 * np.sign(dy)), (-1, 0, 0), 0.013)
        parts.slot = TIMBER
    return parts.build("BracedGoal")


def planed_goal():
    parts = Carpenter(seed=33)
    half = 0.049
    for s in (-1, 1):
        y = s * SIDE
        parts.slot, parts.colour, parts.wood = TIMBER, GOAL, (0.965, 0.75)
        parts.timber((0, y, 0.02), (0, y, 1.998), 0.098, 0.098, (-1, 0, 0), 6, 0.014)
        parts.timber((0.03, y, 1.80), (1.06, y, 0.075), 0.068, 0.068, (0, s, 0), 4, 0.010)
        # Plates at the corner, front and back, out of the way of the ball.
        parts.slot, parts.colour = STEEL, FENCE
        for x0, x1, way in ((-half - 0.0065, -half + 0.001, -1), (half - 0.001, half + 0.0065, 1)):
            _box(parts, (x0, y - 0.049, 1.80), (x1, y + 0.049, TOP + 0.045), 0.002)
            _box(parts, (x0, y - s * 0.30, TOP - 0.046), (x1, y - s * 0.048, TOP + 0.045), 0.002)
        # The shoe of the post, on a pad of concrete let into the ground.
        parts.box((-0.056, y - 0.056, 0.012), (0.056, y + 0.056, 0.17), 0.004)
        _box(parts, (-0.085, y - s * 0.056, 0.010), (0.085, y + s * 0.12, 0.020), 0.003)
        parts.box((1.00, y - 0.045, 0.012), (1.13, y + 0.045, 0.115), 0.004)
        parts.box((0.035, y - 0.040, 1.70), (0.062, y + 0.040, 1.90), 0.003)
        parts.colour = BARE
        for z in (0.055, 0.125):
            parts.screw((-0.056, y + s * (0.02 if z > 0.1 else -0.02), z), (-1, 0, 0), 0.011)
        for way in (-1, 1):
            face = way * (half + 0.0065)
            for across, z in ((-0.02, 1.84), (0.02, 1.92), (0.0, TOP + 0.005), (-0.13, TOP + 0.018),
                              (-0.25, TOP - 0.018)):
                parts.screw((face, y + s * across, z), (way, 0, 0), 0.0105)
        for x in (-0.055, 0.055):
            parts.screw((x, y + s * 0.092, 0.020), (0, 0, 1), 0.010)
        parts.screw((1.065, y + s * 0.045, 0.065), (0, s, 0), 0.011)
        parts.slot, parts.colour = CONCRETE, BARE
        _box(parts, (-0.14, y - s * 0.049, -0.05), (0.14, y + s * 0.20, 0.011), 0.006)
        parts.box((0.93, y - 0.12, -0.05), (1.20, y + 0.12, 0.013), 0.006)
    parts.slot, parts.colour, parts.wood = TIMBER, GOAL, (0.965, 0.75)
    parts.timber((0, -SIDE - 0.065, TOP), (0, SIDE + 0.065, TOP), 0.098, 0.098, (-1, 0, 0), 8,
                 0.014)
    return parts.build("PlanedGoal")


def open_goal():
    parts = Carpenter(seed=35)
    parts.slot, parts.colour = STEEL, GOAL
    cage.posts_and_bar(parts)
    for s in (-1, 1):
        y = s * SIDE
        parts.colour = GOAL
        parts.tube([(R * 0.7, y, 1.80), (0.40, y, 1.20), (0.75, y, 0.62), (1.10, y, 0.03)], 0.027,
                   12)
        parts.weld((R * 0.72 + 0.01, y, 1.775), (0.52, 0, -0.85), 0.030, 0.006)
        parts.tube([(R * 0.7, y, 0.32), (0.50, y, 0.32), (0.93, y, 0.32)], 0.017, 10)
        parts.box((1.02, y - 0.06, 0.0), (1.19, y + 0.06, 0.010), 0.003)
        parts.colour = BARE
        for dy in (-0.038, 0.038):
            parts.screw((1.15, y + dy, 0.010), (0, 0, 1), 0.010)
    return parts.build("OpenGoal")


def mended():
    parts = Carpenter(seed=36)
    parts.slot, parts.colour = STEEL, BARE
    # Half a pipe over the place where a post has nearly rusted through.
    y = -SIDE
    parts.tube([(-0.004, y, 0.86), (-0.004, y, 1.02), (-0.004, y, 1.18)], R + 0.0055, 16)
    for z in (0.90, 1.02, 1.14):
        parts.tube([(-0.004, y, z - 0.008), (-0.004, y, z + 0.008)], R + 0.009, 16)
        parts.box((-0.018, y - R - 0.036, z - 0.009), (0.018, y - R - 0.004, z + 0.009), 0.002)
        parts.tube([(-0.028, y - R - 0.024, z), (0.030, y - R - 0.024, z)], 0.0045, 6)
    parts.slot = RUST
    parts.lashing((0.0, SIDE, 1.76), (0, 0, 1), (0.056, 0.056), 7, 0.0034, 0.0085, 0.002, 4, 14)
    parts.tube([(0.0, SIDE + 0.056, 1.74), (0.01, SIDE + 0.09, 1.76), (0.02, SIDE + 0.10, 1.71)],
               0.0030, 4)
    return parts.build("Mended")


def _collar(parts, a, b, radius, ear):
    """A clamp around a tube from `a` to `b`, with its bolt on the side `ear`."""
    a, b, ear = Vector(a), Vector(b), Vector(ear).normalized()
    along = (b - a).normalized()
    parts.tube([a, a + along * 0.004, b - along * 0.004, b],
               [radius + 0.004, radius + 0.0085, radius + 0.0085, radius + 0.004], 12, False)
    middle = a.lerp(b, 0.5) + ear * (radius + 0.018)
    cross = along.cross(ear)
    half = along * (b - a).length * 0.42 + ear * 0.016 + cross * 0.012
    _box(parts, middle - half, middle + half, 0.003)
    parts.screw(middle + cross * 0.012 + ear * 0.003, cross, 0.012)


def clamps():
    parts = Carpenter(seed=37)
    parts.slot, parts.colour = STEEL, BARE
    for s in (-1, 1):
        y = s * SIDE
        _collar(parts, (0, y, 1.84), (0, y, 1.90), R, (0, s, 0))
        _collar(parts, (0, y - s * 0.21, TOP), (0, y - s * 0.15, TOP), R, (0, 0, 1))
        _collar(parts, (0, y, 0.10), (0, y, 0.15), R, (0, s, 0))
        _box(parts, (-0.08, y - s * 0.05, 0.0), (0.08, y + s * 0.13, 0.009), 0.003)
        for x in (-0.05, 0.05):
            parts.screw((x, y + s * 0.10, 0.009), (0, 0, 1), 0.010)
    return parts.build("Clamps")


def back_clamps():
    parts = Carpenter(seed=38)
    parts.slot, parts.colour = STEEL, BARE
    thin = R * 0.6
    for s in (-1, 1):
        y = s * SIDE
        for z in (TOP, thin):
            _collar(parts, (BACK - 0.11, y, z), (BACK - 0.06, y, z), thin, (0, s, 0))
        _collar(parts, (BACK, y, 1.80), (BACK, y, 1.85), thin, (0, s, 0))
    return parts.build("BackClamps")


def net_weights():
    parts = Carpenter(seed=39)
    thin = R * 0.6
    for y in (-1.45, 0.0, 1.45):
        parts.slot, parts.colour = CONCRETE, BARE
        turn = parts.rng.uniform(-0.05, 0.05)
        parts.box((BACK + 0.045, y - 0.21, -0.01), (BACK + 0.225, y + 0.21, 0.15), 0.014, 3,
                  ((np.cos(turn), -np.sin(turn), 0), (np.sin(turn), np.cos(turn), 0), (0, 0, 1)), 1)
        parts.slot = STEEL
        # An iron hook from the block over the rail.
        for dy in (-0.11, 0.11):
            parts.tube([(BACK + 0.13, y + dy, 0.13), (BACK + 0.13, y + dy, 0.18),
                        (BACK + 0.10, y + dy, 0.195), (BACK + 0.02, y + dy, 0.14),
                        (BACK - thin - 0.008, y + dy, thin + 0.03),
                        (BACK - thin - 0.010, y + dy, thin - 0.01)], 0.008, 7)
    # A chain would be too much to draw: a heavy rope along the foot of the net.
    parts.slot, parts.colour, parts.wood = TIMBER, (0.80, 0.80, 0.76), (1.0, 0.5)
    points = [(BACK + 0.035 + 0.010 * np.sin(i * 2.1), -SIDE + 2 * SIDE * i / 26,
               0.024) for i in range(27)]
    parts.rope(points, 0.021, 7)
    return parts.build("NetWeights")


def peg():
    parts = Carpenter(seed=40)
    parts.slot, parts.colour, parts.wood = TIMBER, BARE, (0.0, 0.62)
    first = len(parts.vertices)
    parts.pole([(-0.010, 0, -0.03), (-0.002, 0.002, 0.05), (0.006, 0.003, 0.11),
                (0.012, 0.004, 0.155),
                (0.013, 0.004, 0.170)], [0.033, 0.035, 0.036, 0.037, 0.030], 9, 0.07)
    # The head is bruised from the hammer.
    for i in range(first + 27, first + 45):
        p = parts.vertices[i]
        p.z += float(parts.rng.uniform(-0.005, 0.005))
    parts.colour, parts.wood = ROPE, (1.0, 0.5)
    parts.lashing((0.0, 0.002, 0.062), (0, 0, 1), (0.050, 0.050), 3, 0.0135, 0.025, 0.004, 6, 12)
    parts.rope([(0.045, -0.02, 0.085), (0.075, -0.045, 0.060), (0.095, -0.075, 0.018),
                (0.125, -0.095, 0.012)], [0.0125, 0.012, 0.012, 0.016], 6)
    return parts.build("Peg")


def main():
    scene.empty_scene()
    things = [
        old_goal("OldGoal", 21, (2.23, 2.31), (((0.86, 0.85, 0.80), (0.22, 0.0)), (BARE, GREY)),
                 (2.072, 2.056, 2.092)),
        old_goal("OtherOldGoal", 24, (2.34, 2.20), ((BARE, GREY),
                                                    ((0.45, 0.56, 0.50), (0.30, 0.0))),
                 (2.098, 2.052, 2.068)),
        braced_goal(), planed_goal(), open_goal(), mended(), clamps(), back_clamps(), net_weights(),
        peg()]
    floor = scene.mesh_object("floor", [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)],
                              [(0, 1, 2, 3)])
    # What belongs on another part is shaded by itself: the difference is small.
    for thing in things:
        for other in things:
            other.hide_render = other is not thing
        shade_points(thing, strength=0.9)
    bpy.data.objects.remove(floor)
    for thing in things:
        thing.hide_render = False
        co = scene.coordinates(thing.data)
        print("%-13s %6d triangles, x %.2f to %.2f, y up to %.2f, up to %.2f m high" % (
            thing.name, sum(len(p.vertices) - 2 for p in thing.data.polygons), co[:, 0].min(),
            co[:, 0].max(), np.abs(co[:, 1]).max(), co[:, 2].max()))
    scene.write_glb(os.path.join(cage.OUT, "frames.glb"), things)

if __name__ == "__main__":
    main()
