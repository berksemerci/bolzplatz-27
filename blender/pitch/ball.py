# SPDX-License-Identifier: GPL-2.0-or-later
"""The ball: thirty-two sewn panels, blown up tight, and a season old.

    blender -b --factory-startup -P blender/pitch/ball.py

A ball with every seam and stitch is modelled with 1.2 million triangles
and baked onto a light one. Writes to godot/art/models/pitch/ ball.glb, ball_colour.webp and ball_normal.webp.
"""

import os
import sys

import bmesh
import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import scene_kit as scene  # noqa: E402
import texture_kit as kit  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
SIZE = 1024
# A tenth larger than the ball of the game, so that it is found more easily.
RADIUS = 0.11 * 1.1
WHITE = kit.to_linear(kit.colour("e9e6dc"))
BLACK = kit.to_linear(kit.colour("23262d"))
THREAD = kit.to_linear(kit.colour("c9c4b4"))
DIRT = kit.to_linear(kit.colour("7d7566"))


def panels():
    """The middles of the 12 pentagons and of the 20 hexagons."""
    phi = (1.0 + 5.0 ** 0.5) / 2.0
    five = []
    for a in (-1.0, 1.0):
        for b in (-phi, phi):
            five += [(0.0, a, b), (a, b, 0.0), (b, 0.0, a)]
    five = np.array(five)
    five /= np.linalg.norm(five, axis=1, keepdims=True)
    six = []
    for i in range(12):
        for j in range(i + 1, 12):
            for k in range(j + 1, 12):
                if min(five[i] @ five[j], five[j] @ five[k], five[i] @ five[k]) > 0.4:
                    middle = five[i] + five[j] + five[k]
                    six.append(middle / np.linalg.norm(middle))
    return five, np.array(six)


def noise3(p, scale, seed):
    """Smooth noise in space, from sums of waves in all directions."""
    rng = np.random.default_rng(seed)
    total = np.zeros(len(p))
    for _ in range(40):
        way = rng.standard_normal(3)
        way *= scale * rng.uniform(0.5, 1.8) / np.linalg.norm(way)
        total += np.sin(p @ way + rng.uniform(0, 6.283))
    return np.clip(0.5 + total / 40 ** 0.5 / 3.0, 0.0, 1.0)


def sewn(directions):
    """How far out the leather is for each direction, and its colour."""
    five, six = panels()
    middles = np.concatenate([five, six])
    # The plane of a panel lies at this distance: the seams are where the
    # planes of two neighbours meet.
    distance = np.concatenate([np.full(12, 0.9393), np.full(20, 0.9149)])
    reach = (directions @ middles.T) / distance
    order = np.argsort(-reach, axis=1)
    rows = np.arange(len(directions))
    first, second = order[:, 0], order[:, 1]
    gap = reach[rows, first] - reach[rows, second]
    between = np.linalg.norm(middles[first] / distance[first][:, None]
                             - middles[second] / distance[second][:, None], axis=1)
    from_seam = gap / between
    seam = 1.0 - kit.smoothstep(0.0, 0.030, from_seam)
    groove = np.exp(-(from_seam / 0.011) ** 2)
    swell = kit.smoothstep(0.0, 0.16, from_seam)
    out = 1.0 - groove * 0.026 - seam * 0.010 + swell * 0.006
    # Stitches: short raised threads across the seam.
    across = middles[first] - middles[second]
    along = np.cross(across, directions)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    middle_of_edge = middles[first] + middles[second]
    middle_of_edge /= np.linalg.norm(middle_of_edge, axis=1, keepdims=True)
    # Neighbours have to agree which way along the seam is forward.
    along *= np.where(first < second, 1.0, -1.0)[:, None]
    place = np.einsum("ij,ij->i", directions - middle_of_edge, along)
    wave = np.abs(((place / 0.026) % 1.0) - 0.5) * 2.0
    stitch = kit.smoothstep(0.62, 0.86, wave) * np.exp(-(from_seam / 0.013) ** 2)
    out += stitch * 0.018
    grain = noise3(directions, 170.0, 3)
    out += (grain - 0.5) * 0.0022 * swell

    dark = first < 12
    colour = np.where(dark[:, None], BLACK, WHITE)
    # Scuffs take the shine and some of the colour away, dirt sits in the
    # seams and on the panels that have rolled through it.
    rubbed = kit.smoothstep(0.56, 0.78, noise3(directions, 9.0, 5) * 0.55
                            + noise3(directions, 46.0, 6) * 0.45)
    colour = colour * (1.0 - 0.35 * rubbed[:, None] * dark[:, None]) \
        + 0.10 * rubbed[:, None] * dark[:, None]
    soiled = 0.10 + 0.34 * kit.smoothstep(0.4, 0.8, noise3(directions, 5.0, 7)
                                         * 0.6 + noise3(directions, 27.0, 8) * 0.4)
    soiled = np.clip(soiled + 0.62 * groove + 0.12 * seam, 0.0, 0.9)
    colour = colour * (1.0 - soiled[:, None]) + DIRT * soiled[:, None]
    colour = colour * (1.0 - stitch[:, None] * 0.8) + THREAD * stitch[:, None] * 0.8
    return out, colour


def ball(name, cuts, with_map):
    """A cube blown up to a ball: even triangles, and six square charts."""
    shape = bmesh.new()
    bmesh.ops.create_cube(shape, size=2.0)
    bmesh.ops.subdivide_edges(shape, edges=shape.edges[:], cuts=cuts, use_grid_fill=True)
    mesh = bpy.data.meshes.new(name)
    if with_map:
        layer = shape.loops.layers.uv.new("UVMap")
        for face in shape.faces:
            n = face.normal
            axis = max(range(3), key=lambda i: abs(n[i]))
            chart = axis * 2 + (1 if n[axis] > 0 else 0)
            others = [i for i in range(3) if i != axis]
            for loop in face.loops:
                p = loop.vert.co
                # Even out the squares the way the ball below does it.
                u = np.arctan(p[others[0]]) / (np.pi / 4) * 0.5 + 0.5
                v = np.arctan(p[others[1]]) / (np.pi / 4) * 0.5 + 0.5
                edge = 0.012
                u, v = edge + u * (1 - 2 * edge), edge + v * (1 - 2 * edge)
                if (n[axis] > 0) == (axis == 1):
                    u = 1.0 - u
                loop[layer].uv = ((chart % 3 + u) / 3.0, (chart // 3 + v) / 2.0)
    shape.to_mesh(mesh)
    shape.free()
    co = scene.coordinates(mesh)
    if with_map:
        co = np.tan(co * np.pi / 4)
        layer = mesh.uv_layers[0]
        # The map was made for the plain grid; now the points move to the
        # places the map gave them.
        uv = np.empty(len(layer.data) * 2)
        layer.data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2)
        chart = np.floor(uv * [3.0, 2.0])
        inside = (uv * [3.0, 2.0] - chart - 0.012) / 0.976 * 2.0 - 1.0
        flat = np.tan(inside * np.pi / 4)
        inside = flat * 0.5 + 0.5
        layer.data.foreach_set("uv", ((chart + 0.012 + inside * 0.976) / [3.0, 2.0]).ravel())
    else:
        co = np.tan(co * np.pi / 4)
    co /= np.linalg.norm(co, axis=1, keepdims=True)
    mesh.vertices.foreach_set("co", co.ravel())
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), bool))
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    return thing, co


def main():
    scene.empty_scene()
    high, directions = ball("sewn", 319, False)
    out, colour = sewn(directions)
    high.data.vertices.foreach_set("co", (directions * out[:, None]).ravel())
    high.data.update()
    scene.set_point_colours(high.data, "colour", colour)
    high.data.materials.append(scene.attribute_material("sewn", "colour"))
    low, _ = ball("Ball", 9, True)
    size = (SIZE * 3 // 2, SIZE)
    paint = scene.bake(low, "DIFFUSE", size, [high], 0.06, 4)
    shade = scene.bake(low, "AO", size, [high], 0.06, 64)
    normal = scene.bake(low, "NORMAL", size, [high], 0.06, 4)
    kit.save(os.path.join(OUT, "ball_colour.webp"),
             kit.to_srgb(paint * (0.35 + 0.65 * np.clip(shade, 0, 1) ** 1.5)), 92)
    kit.save(os.path.join(OUT, "ball_normal.webp"), normal, 90)
    low.data.vertices.foreach_set("co", (scene.coordinates(low.data) * RADIUS).ravel())
    low.data.update()
    scene.write_glb(os.path.join(OUT, "ball.glb"), [low])


if __name__ == "__main__":
    main()
