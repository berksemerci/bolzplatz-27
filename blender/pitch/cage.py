# SPDX-License-Identifier: GPL-2.0-or-later
"""The cage and the goals, in the parts the game puts them together from.

    blender -b --factory-startup -P blender/pitch/cage.py

Writes godot/art/models/pitch/floor_light.webp, how much of the sky the floor
of the cage sees, and cage.glb with these objects. In the game's
axes a part of the fence runs along +x from the origin, with the pitch on
its +z side.

    Bay     one length of fence (3.3 m): planks, their steel edge, the post
            at its start, rails, and the footing they stand on
    End     what closes a side at its far end: the last post
    BraceFirst, BraceLast   the slanting bars in the bays next to a corner
    Kerb    one metre of kerbstone, all there is on the camera's side
    Goal    a goal whose line runs through the origin, open towards -x
    Net     its net, which hangs from it (settled by the cloth simulation)

The colours of the points are codes: red for the paint of the fence, green
for that of the boards, blue for the second paint of the place, white for
that of the goals, and black for stone and bare metal. Alpha is how much of the sky a point
sees.
"""

import os
import sys

import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import scene_kit as scene  # noqa: E402
import texture_kit as kit  # noqa: E402
from shape_kit import Parts, shade_points  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
MATERIALS = ["steel", "planks", "concrete"]
STEEL, PLANKS, CONCRETE = 0, 1, 2
FENCE, BOARD, ACCENT, BARE = (1, 0, 0), (0, 1, 0), (0, 0, 1), (0, 0, 0)
GOAL = (1, 1, 1)

# The measures of the game (sim/pitch.gd and match/pitch_view.gd), in metres.
BAY = 3.3
FENCE_HEIGHT = 4.0
BOARD_HEIGHT = 0.5
KERB_HEIGHT = 0.14
KERB_WIDTH = 0.2
GOAL_HALF_WIDTH, GOAL_HEIGHT, GOAL_DEPTH = 2.0, 2.0, 1.2
POST_RADIUS = 0.05

POST = 0.038
RAIL = 0.021
# How far behind the front of the boards the posts and the rails stand.
POST_OUT = 0.092
RAIL_OUT = 0.034
# Where the bolts through the planks of a bay are.
BOLTS_X = (0.05, BAY * 0.5 - 0.05, BAY * 0.5 + 0.05, BAY - 0.05)
BOLTS_Z = (0.106, 0.267, 0.419)


def rail_heights(height=FENCE_HEIGHT):
    """Where the rails of a fence run, from the top down. A low one has none
    in the middle."""
    middle = [height * 0.5] if height > 3.0 else [height * 0.6] if height > 2.0 else []
    return [height - 0.03] + middle + [BOARD_HEIGHT + 0.045]


def post(parts, x, radius=POST, height=FENCE_HEIGHT, rails=None, fine=True):
    """Whatever is not `fine` leaves out what only shows from close by."""
    rails = rail_heights(height) if rails is None else rails
    parts.slot, parts.colour = STEEL, FENCE
    joints = [z for z in (1.35, 2.7) if z < height - 0.3]
    parts.tube([(x, POST_OUT, z) for z in [0.02] + joints + [height + 0.02]], radius, 10, False)
    # A pressed cap keeps the rain out.
    parts.tube([(x, POST_OUT, height + 0.0), (x, POST_OUT, height + 0.035),
                (x, POST_OUT, height + 0.05), (x, POST_OUT, height + 0.056)],
               [radius * 1.13, radius * 1.13, radius * 0.8, radius * 0.25], 10)
    parts.box((x - 0.085, 0.052, 0.05), (x + 0.085, 0.19, 0.064), 0.003)
    parts.colour = BARE
    for dx in (-0.062, 0.062) if fine else ():
        parts.tube([(x + dx, 0.165, 0.064), (x + dx, 0.165, 0.074)], 0.011, 6)
    parts.colour = FENCE
    # Clips that hold the rails, and brackets that hold the planks.
    for z in rails:
        parts.tube([(x, POST_OUT, z - 0.022), (x, POST_OUT, z + 0.022)], radius * 1.12, 10,
                   fine)
        parts.box((x - 0.026, RAIL_OUT - 0.024, z - 0.02), (x + 0.026, POST_OUT, z + 0.02), 0.003)
    for z in (0.13, 0.38) if fine else ():
        parts.box((x - 0.05, 0.046, z - 0.022), (x + 0.05, 0.062, z + 0.022), 0.003)


def boards(parts, rng, fine=True):
    """The planks along the foot of a bay, with a steel edge on top."""
    parts.slot, parts.colour = PLANKS, BOARD
    for x0, x1 in ((0.0, BAY * 0.5), (BAY * 0.5, BAY)):
        for z0, z1 in ((0.03, 0.182), (0.192, 0.342), (0.352, 0.486)):
            back = rng.uniform(0.0, 0.0035)
            parts.box((x0 + 0.003, back, z0), (x1 - 0.003, 0.044 + back, z1), 0.005,
                      3 if fine else 1)
    # Coach bolts through the planks, heads a little rusty.
    parts.slot, parts.colour = STEEL, BARE
    for x in BOLTS_X:
        for z in BOLTS_Z:
            if not fine:
                continue
            parts.tube([(x, 0.006, z), (x, 0.0005, z)], [0.012, 0.007], 6)
    # The steel edge over the top plank.
    parts.colour = ACCENT
    parts.box((0.002, 0.0, 0.474), (BAY - 0.002, 0.05, BOARD_HEIGHT), 0.004,
              5 if fine else 2)


def footing(parts, cuts=4):
    parts.slot, parts.colour = CONCRETE, BARE
    parts.box((0.004, 0.0465, -0.02), (BAY - 0.004, 0.2, 0.05), 0.012, cuts)


def rails(parts, height=FENCE_HEIGHT, cuts=4):
    parts.slot, parts.colour = STEEL, FENCE
    for z in rail_heights(height):
        parts.tube([(BAY * i / cuts, RAIL_OUT, z) for i in range(cuts + 1)], RAIL, 7, False)
        parts.tube([(BAY * 0.62, RAIL_OUT, z), (BAY * 0.62 + 0.09, RAIL_OUT, z)], RAIL * 1.18, 8)


def bay():
    parts = Parts(seed=5)
    boards(parts, np.random.default_rng(6))
    post(parts, 0.0)
    rails(parts)
    footing(parts)
    return parts.build("Bay", MATERIALS)


def end(name="End", height=FENCE_HEIGHT):
    parts = Parts(seed=7)
    post(parts, 0.0, POST * 1.2, height)
    return parts.build(name, MATERIALS)


def brace(name, high_end, low_end, high=3.6, cuts=6):
    parts = Parts(seed=8)
    parts.slot, parts.colour = STEEL, FENCE
    top, foot = np.array([high_end, POST_OUT, high]), np.array([low_end, POST_OUT, 0.62])
    parts.tube([top + (foot - top) * i / cuts for i in range(cuts + 1)], RAIL, 10)
    for at in (top, foot):
        parts.tube([at - [0, 0, 0.05], at + [0, 0, 0.05]], POST * 1.16, 14)
    return parts.build(name, MATERIALS)


def kerb():
    parts = Parts(seed=9)
    parts.slot, parts.colour = CONCRETE, BARE
    parts.box((0.004, 0.0, -0.02), (0.996, KERB_WIDTH, KERB_HEIGHT), 0.016, 4)
    return parts.build("Kerb", MATERIALS)


def posts_and_bar(parts):
    r = POST_RADIUS
    y, top = GOAL_HALF_WIDTH + r, GOAL_HEIGHT + r
    # Posts and bar are one bent tube: a tight bend at each corner.
    bend = []
    for i in range(5):
        a = np.pi / 2 * i / 4
        bend.append((np.sin(a) * 0.02, np.cos(a) * 0.02))
    path = [(0, y, 0.0), (0, y, 0.7), (0, y, 1.4)]
    path += [(0, y - 0.02 + b, top - 0.02 + a) for a, b in bend]
    path += [(0, -y + 2 * y * t, top) for t in (0.8, 0.6, 0.4, 0.2)]
    path += [(0, -y + 0.02 - b, top - 0.02 + a) for a, b in bend[::-1]]
    path += [(0, -y, 1.4), (0, -y, 0.7), (0, -y, 0.0)]
    parts.tube(path, r, 20)


def goal():
    parts = Parts(seed=10)
    r, thin = POST_RADIUS, POST_RADIUS * 0.6
    y, top = GOAL_HALF_WIDTH + r, GOAL_HEIGHT + r
    back = GOAL_DEPTH
    parts.slot, parts.colour = STEEL, GOAL
    posts_and_bar(parts)
    for s in (-1, 1):
        parts.tube([(r * 0.8, s * y, top), (back * 0.5, s * y, top), (back, s * y, top)], thin, 12)
        parts.tube([(r * 0.8, s * y, thin), (back * 0.5, s * y, thin), (back, s * y, thin)],
                   thin, 12)
        parts.tube([(back, s * y, 0.0), (back, s * y, 1.0), (back, s * y, top)], thin, 12)
        parts.tube([(back, s * y, top - 0.55), (back - 0.5, s * y, top - 0.02)], thin * 0.62, 10)
        parts.ball((back, s * y, top), thin * 1.02, 12, 8)
        parts.weld((r * 1.02, s * y, top), (1, 0, 0), thin, 0.005)
        parts.weld((r * 1.02, s * y, thin), (1, 0, 0), thin, 0.005)
        parts.weld((back, s * y, 2 * thin), (0, 0, 1), thin, 0.005)
        # Pegged to the ground, so that nobody pulls it over.
        parts.box((0.42, s * y - 0.045, 0.0), (0.54, s * y + 0.045, 0.008), 0.002)
        parts.tube([(0.48, s * (y - thin - 0.012), 0.0), (0.48, s * (y - thin - 0.012), 0.05),
                    (0.48, s * y, 2 * thin + 0.012), (0.48, s * (y + thin + 0.012), 0.05),
                    (0.48, s * (y + thin + 0.012), 0.0)], 0.007, 6)
    for z in (top, thin):
        parts.tube([(back, -y + 2 * y * i / 6, z) for i in range(7)], thin, 12)
    # Hooks for the net.
    parts.colour = BARE
    for i in range(14):
        across = -1.9 + 3.8 * i / 13
        parts.tube([(r * 0.7, across, top + r * 0.7), (r + 0.022, across, top + 0.03),
                    (r + 0.026, across, top + 0.012)], 0.0045, 5)
    for s in (-1, 1):
        for i in range(6):
            z = 0.25 + i * 0.31
            parts.tube([(r * 0.8, s * (y + r * 0.6), z), (r + 0.024, s * (y + 0.012), z),
                        (r + 0.024, s * y, z + 0.012)], 0.0045, 5)
    return parts.build("Goal", MATERIALS)


def net(name="Net", large=0.02, tied=3, loose=0.6, breeze=3.0, cell=None, cut=None):
    """One piece of netting over the frame. It is cut a little `large` and then
    hangs under its own weight between the hooks that hold it, at every so
    many knots (`tied`), and somewhat (`loose`) by the knots between them. With a
    `cell` every face is one mesh of the netting, that many metres wide on the
    texture. `cut` says which faces are missing, by their middle."""
    r = POST_RADIUS
    y, top, back = GOAL_HALF_WIDTH + r, GOAL_HEIGHT + r, GOAL_DEPTH
    front = r
    step = 0.103
    vertices, faces, uvs, index = [], [], [], {}

    def point(p):
        key = tuple(np.round(p, 4))
        if key not in index:
            index[key] = len(vertices)
            vertices.append(p)
        return index[key]

    def panel(origin, right, up, inside_out):
        origin, right, up = (np.array(v, float) for v in (origin, right, up))
        nu = int(round(np.linalg.norm(right) / step))
        nv = int(round(np.linalg.norm(up) / step))
        for j in range(nv):
            for i in range(nu):
                corners = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                if cut and cut(origin + right * (i + 0.5) / nu + up * (j + 0.5) / nv):
                    continue
                if inside_out:
                    corners = corners[::-1]
                faces.append([point(origin + right * u / nu + up * v / nv) for u, v in corners])
                wide = nu * cell if cell else np.linalg.norm(right)
                high = nv * cell if cell else np.linalg.norm(up)
                uvs.append([(wide * u / nu, high * v / nv) for u, v in corners])

    panel((back, -y, 0.0), (0, 2 * y, 0), (0, 0, top), False)
    panel((front, -y, 0.0), (back - front, 0, 0), (0, 0, top), False)
    panel((front, y, 0.0), (back - front, 0, 0), (0, 0, top), True)
    panel((front, -y, top), (0, 2 * y, 0), (back - front, 0, 0), True)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    layer = mesh.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", np.array([c for uv in uvs for c in uv]).ravel())
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)

    held = thing.vertex_groups.new(name="held")
    for i, v in enumerate(vertices):
        x, across, z = v
        on_frame = sum(map(bool, (x < front + 0.01, x > back - 0.01, abs(across) > y - 0.01,
                                  z > top - 0.01, z < 0.01)))
        if on_frame < 2:
            continue
        # Tied to the frame at every third knot, and in every corner.
        k = int(round((across + y if abs(across) < y - 0.01 else
                       (z if 0.01 < z < top - 0.01 else x - front)) / step))
        held.add([i], 1.0 if on_frame >= 3 or k % tied == 0 else loose, "REPLACE")
    cloth = thing.modifiers.new("cloth", "CLOTH")
    settings = cloth.settings
    settings.quality = 8
    settings.mass = 0.12
    settings.tension_stiffness = settings.compression_stiffness = 80.0
    settings.shear_stiffness = 8.0
    settings.bending_stiffness = 0.02
    settings.air_damping = 4.0
    settings.vertex_group_mass = "held"
    settings.shrink_min = settings.shrink_max = -large
    current = bpy.context.scene
    current.frame_start, current.frame_end = 1, 90
    cloth.point_cache.frame_start, cloth.point_cache.frame_end = 1, 90
    # A light breeze from the pitch blows it out of the goal.
    bpy.ops.object.effector_add(type="WIND", location=(-3.0, 0.0, 1.0),
                                rotation=(0.0, np.pi / 2, 0.0))
    bpy.context.object.field.strength = breeze
    for frame in range(1, 91):
        current.frame_set(frame)
    settled = bpy.data.meshes.new_from_object(
        thing.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    settled.name = name
    bpy.data.objects.remove(bpy.context.object)
    thing.modifiers.clear()
    thing.data = settled
    co = scene.coordinates(settled)
    # It lies on the ground, not in it, and stays off the ball's side.
    co[:, 2] = np.maximum(co[:, 2], 0.004)
    settled.vertices.foreach_set("co", co.ravel())
    settled.polygons.foreach_set("use_smooth", np.ones(len(settled.polygons), bool))
    settled.materials.clear()
    settled.materials.append(bpy.data.materials.new("net"))
    moved = np.linalg.norm(co - np.array(vertices), axis=1)
    print("the net sags by up to %.2f m, by %.2f m on average" % (moved.max(), moved.mean()))
    return thing


def floor_light(things):
    """How much of the sky each spot of the floor sees, between the boards and
    under the goals, for the whole floor of the cage."""
    half = np.array([23.0, 13.0])
    parts = {thing.name: thing for thing in things}
    copies = []

    def put(name, at, turn):
        copy = bpy.data.objects.new("copy", parts[name].data)
        copy.location, copy.rotation_euler = at, (0.0, 0.0, turn)
        bpy.context.scene.collection.objects.link(copy)
        copies.append(copy)

    for i in range(14):
        put("Bay", (-half[0] + i * 46.0 / 14, half[1], 0.0), 0.0)
    for i in range(8):
        put("Bay", (half[0], half[1] - i * 26.0 / 8, 0.0), -np.pi / 2)
        put("Bay", (-half[0], -half[1] + i * 26.0 / 8, 0.0), np.pi / 2)
    for i in range(46):
        put("Kerb", (half[0] - i, -half[1], 0.0), np.pi)
    put("Goal", (20.0, 0.0, 0.0), 0.0)
    put("Goal", (-20.0, 0.0, 0.0), np.pi)
    for thing in things:
        thing.hide_render = True
    x, y = half
    floor = scene.mesh_object("floor", [(-x, -y, 0), (x, -y, 0), (x, y, 0), (-x, y, 0)],
                              [(0, 1, 2, 3)])
    layer = floor.data.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", [0, 0, 1, 0, 1, 1, 0, 1])
    bpy.context.scene.world.light_settings.distance = 8.0
    light = scene.bake(floor, "AO", (1024, 580), samples=512, margin=0)
    kit.save(os.path.join(OUT, "floor_light.webp"), np.clip(light, 0, 1), 95)
    for copy in copies + [floor]:
        bpy.data.objects.remove(copy)
    for thing in things:
        thing.hide_render = False


def main():
    scene.empty_scene()
    things = [bay(), end(), brace("BraceFirst", 0.0, BAY), brace("BraceLast", BAY, 0.0),
              kerb(), goal()]
    floor = scene.mesh_object("floor", [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)],
                              [(0, 1, 2, 3)])
    # Every part is shaded alone, between its neighbours, over the ground.
    for thing in things:
        for other in things:
            other.hide_render = other is not thing
        beside = []
        length = {"Bay": BAY, "Kerb": 1.0}.get(thing.name)
        if length:
            for i in (-1, 1):
                copy = bpy.data.objects.new("beside", thing.data)
                copy.location.x = i * length
                bpy.context.scene.collection.objects.link(copy)
                beside.append(copy)
        shade_points(thing, strength=0.9)
        for copy in beside:
            bpy.data.objects.remove(copy)
    for thing in things:
        thing.hide_render = False
    bpy.data.objects.remove(floor)
    floor_light(things)
    things.append(net())
    for thing in things:
        print("%-6s %6d triangles" % (thing.name, sum(len(p.vertices) - 2
                                                      for p in thing.data.polygons)))
    scene.write_glb(os.path.join(OUT, "cage.glb"), things)


if __name__ == "__main__":
    main()
