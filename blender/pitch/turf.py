# SPDX-License-Identifier: GPL-2.0-or-later
"""Artificial turf: rows of tufts of flat green yarn that all lean one way,
with sand and crumbs of rubber between them. A piece of it is modelled blade
by blade and baked from above into a texture that repeats.

    blender -b --factory-startup -P blender/pitch/turf.py

Writes to godot/art/models/pitch/:
    turf_normal.webp   the blades, which lean towards the top of the picture
    turf_surface.webp  red: tone, green: where sand and rubber show, blue:
                       how high it stands
"""

import os
import sys

import bpy
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import scene_kit as scene  # noqa: E402
import texture_kit as kit  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
# In metres: the piece, and how far the yarn stands out of the infill.
TILE = 1.5
PILE = 0.024
SIZE = 1024
# Rows are stitched 19 millimetres apart, with a tuft every 14 or so.
ROWS, TUFTS, BLADES = 80, 104, 8
WIDTH = 0.0027
RINGS = 5
GROUND = 640


def _yarn(rng):
    """All blades at once: their points, and tone and height of each point."""
    row, tuft, _ = np.meshgrid(np.arange(ROWS), np.arange(TUFTS), np.arange(BLADES), indexing="ij")
    row, tuft = row.ravel(), tuft.ravel()
    count = len(row)
    # Every tuft leans and stands a little otherwise; its blades spread out.
    own = rng.standard_normal((ROWS, TUFTS, 4))[row, tuft]
    x = (row + 0.5) / ROWS * TILE + own[:, 0] * 0.0014 + rng.normal(0, 0.0022, count)
    y = (tuft + 0.5 * (row % 2)) / TUFTS * TILE + own[:, 1] * 0.002 + rng.normal(0, 0.0022, count)
    length = PILE * np.clip(1.34 + own[:, 2] * 0.07 + rng.normal(0, 0.14, count), 0.6, 1.8)
    # Which way it falls, 0 being the way of the pile, and how far over.
    way = own[:, 3] * 0.22 + rng.normal(0, 0.50, count)
    start = np.clip(rng.normal(0.30, 0.16, count), 0.0, 0.9)
    curl = np.clip(rng.normal(0.78, 0.24, count), 0.1, 1.35)
    twist = way + rng.normal(0, 0.45, count)
    wide = WIDTH * rng.uniform(0.75, 1.15, count) * 0.5
    points = np.zeros((count, RINGS, 2, 3))
    shades = np.zeros((count, RINGS, 2, 3))
    centre = np.stack([x, y, np.full(count, -0.003)], -1)
    # A few are of a paler yarn, and some are nearly olive.
    tone = np.clip(0.50 + rng.normal(0, 0.055, count) + (rng.random(count) > 0.90) * 0.10, 0.2, 0.9)
    step = (length + 0.003) / (RINGS - 1)
    for ring in range(RINGS):
        t = ring / (RINGS - 1)
        side = np.stack([np.cos(twist), -np.sin(twist), np.zeros(count)], -1)
        half = (wide * (1.0 - 0.55 * t ** 3))[:, None]
        for i, sign in enumerate((-1.0, 1.0)):
            points[:, ring, i] = centre + side * half * sign
            # Blades are folded along their middle: one half is lighter.
            shades[:, ring, i, 0] = tone + sign * 0.030 + 0.05 * (t - 0.5)
            shades[:, ring, i, 1] = np.clip(centre[:, 2] / PILE, 0.0, 1.0)
        over = start + curl * (t + 0.5 / RINGS)
        centre = centre + np.stack([np.sin(way) * np.sin(over), np.cos(way) * np.sin(over),
                                    np.cos(over)], -1) * step[:, None]
    return points, shades


def _repeat(points, shades):
    """Whatever sticks out on one side comes in again on the other."""
    low, high = points[..., :2].min((1, 2)), points[..., :2].max((1, 2))
    all_points, all_shades = [points], [shades]
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            if dx == 0 and dy == 0:
                continue
            shift = np.array([dx, dy]) * TILE
            seen = np.all((high + shift > -0.01) & (low + shift < TILE + 0.01), -1)
            all_points.append(points[seen] + np.array([*shift, 0.0]))
            all_shades.append(shades[seen])
    return np.concatenate(all_points), np.concatenate(all_shades)


def _mesh(name, vertices, quads, colours):
    mesh = bpy.data.meshes.new(name)
    mesh.vertices.add(len(vertices))
    mesh.vertices.foreach_set("co", vertices.astype(np.float32).ravel())
    mesh.loops.add(quads.size)
    mesh.loops.foreach_set("vertex_index", quads.astype(np.int32).ravel())
    mesh.polygons.add(len(quads))
    mesh.polygons.foreach_set("loop_start", np.arange(0, quads.size, 4, dtype=np.int32))
    mesh.update(calc_edges=True)
    scene.set_point_colours(mesh, "Look", colours)
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    mesh.materials.append(scene.attribute_material(name, "Look"))
    return thing


def _infill():
    """Sand, and on it the crumbs of rubber that feet have not worked in yet."""
    shape = (GROUND, GROUND)
    grain = kit.clouds(shape, 4, 31, 0.5)
    drift = kit.clouds(shape, 60, 32, 1.4)
    near, _, owner = kit.grains(shape, (300, 300), 33)
    size = np.random.default_rng(34).random(90000)[owner]
    crumb = (size > 0.42 + 0.35 * (1.0 - drift)) * np.clip(1.0 - (near / 0.62) ** 2, 0.0, 1.0)
    height = -0.0035 + (drift - 0.5) * 0.004 + grain * 0.0008 + crumb * 0.0018
    tone = np.where(crumb > 0.05, 0.13 + 0.16 * crumb, 0.62 + 0.36 * (grain - 0.5))
    colours = np.stack([tone, np.zeros(shape), np.ones(shape)], -1)
    # One more row and column than there are pixels, equal to the first.
    height, colours = np.pad(height, (0, 1), "wrap"), np.pad(
        colours, ((0, 1), (0, 1), (0, 0)), "wrap")
    y, x = np.mgrid[0:GROUND + 1, 0:GROUND + 1] * (TILE / GROUND)
    number = np.arange((GROUND + 1) ** 2).reshape(GROUND + 1, GROUND + 1)
    quads = np.stack([number[:-1, :-1], number[:-1, 1:], number[1:, 1:], number[1:, :-1]], -1)
    return _mesh("Infill", np.stack([x, y, height], -1).reshape(-1, 3), quads.reshape(-1, 4),
                 colours.reshape(-1, 3))


def _half(picture):
    h, w = picture.shape[:2]
    return picture.reshape(h // 2, 2, w // 2, 2, -1).mean((1, 3))


def main():
    scene.empty_scene(16)
    points, shades = _repeat(*_yarn(np.random.default_rng(7)))
    count = len(points)
    first = np.arange(count)[:, None] * RINGS * 2 + np.arange(RINGS - 1)[None, :] * 2
    quads = np.stack([first, first + 1, first + 3, first + 2], -1).reshape(-1, 4)
    yarn = _mesh("Yarn", points.reshape(-1, 3), quads, shades.reshape(-1, 3))
    ground = _infill()
    print("%d blades" % count)

    flat = scene.mesh_object("Flat", [(0, 0, 0), (TILE, 0, 0), (TILE, TILE, 0), (0, TILE, 0)],
                             [(0, 1, 2, 3)], smooth=False)
    layer = flat.data.uv_layers.new(name="UV")
    layer.data.foreach_set("uv", [0, 0, 1, 0, 1, 1, 0, 1])
    world = bpy.data.worlds.new("Sky")
    bpy.context.scene.world = world
    world.light_settings.distance = 0.03
    options = dict(size=SIZE * 2, sources=(yarn, ground), reach=0.06, margin=0)
    look = _half(scene.bake(flat, "DIFFUSE", samples=4, **options))
    shade = _half(scene.bake(flat, "AO", samples=48, **options))[..., 0]
    normal = _half(scene.bake(flat, "NORMAL", samples=4, **options)) * 2.0 - 1.0
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True) + 1e-9
    # Seen from above a blade that hangs over is nearly flat; the light on the
    # ones that stand would make every pixel another.
    normal[..., :2] *= 0.8
    normal[..., 2] = np.sqrt(np.clip(1.0 - (normal[..., :2] ** 2).sum(-1), 0.05, 1.0))
    kit.save(os.path.join(OUT, "turf_normal.webp"), normal * 0.5 + 0.5, 72)

    bare = np.clip(look[..., 2], 0.0, 1.0)
    shade = shade / shade.mean()
    tone = look[..., 0] * (0.45 + 0.55 * np.clip(shade, 0.0, 1.5))
    yarn_only = tone[bare < 0.5].mean()
    # Yarn has a tone of a half on the whole, whatever its shadows take.
    tone = np.where(bare < 0.5, tone * 0.5 / yarn_only, tone)
    print("yarn %.3f, bare %.3f, lean %.3f %.3f" % (
        yarn_only, bare.mean(), normal[..., 0].mean(), normal[..., 1].mean()))
    kit.save(os.path.join(OUT, "turf_surface.webp"),
             np.stack([tone, bare, look[..., 1]], -1), 74)


if __name__ == "__main__":
    main()
