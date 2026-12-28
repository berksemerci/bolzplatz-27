# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the skies of the game as panoramas, without the disc of the sun.

    blender -b --factory-startup -P blender/sky/build.py -- [day|evening|night|all]

Options: --size N      pixels across (4096 by day, else 2048)
         --samples N   rays for a pixel of the clouds (96)
         --out FOLDER  where the pictures go (godot/art/sky)

The air is Blender's own model of the sky. The clouds are volumes: a few
heaps of cumulus are grown here from balls and noise, written as OpenVDB
grids to blender/build/sky/ and hung over the harbour at the height and in
the distances real ones have. Haze, high thin clouds and far hills are laid
over that. The night is drawn from the clouds of the day, which have to be
there. The picture has up at its top; its middle looks towards positive
z of the game, both of its ends towards negative z, where the far shore is.
"""
import argparse
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "blender", "harbour"))

import bpy  # noqa: E402
import mathutils  # noqa: E402
import numpy as np  # noqa: E402
import openvdb  # noqa: E402

import bake  # noqa: E402
import noise as n  # noqa: E402
import plan  # noqa: E402
import textures  # noqa: E402

BUILD = os.path.join(ROOT, "blender", "build", "sky")
OUT = os.path.join(ROOT, "godot", "art", "sky")
VOXEL = 13.0
GRID = (208, 140, 92)

## For each time of day: strength of the clouds' sun and its colour, how thick
## the haze is, and the light of the finished picture as a factor.
AIR = {
    "day": {"sun": 8.0, "tint": (1.0, 0.95, 0.88), "haze": 0.045, "gain": 0.86, "dust": 1.0,
            "rim": 0.5, "balance": (0.95, 1.02, 1.0), "mist": (0.9, 1.0, 1.12)},
    "evening": {"sun": 9.0, "tint": (1.0, 0.55, 0.3), "haze": 0.06, "gain": 0.8, "dust": 1.6, "sinks": 3.5,
                "rim": 0.35, "balance": (1.12, 0.95, 0.88), "mist": (1.3, 0.84, 0.58)},
}


def fractal_3d(shape, seed, low, fall):
    rng = np.random.default_rng(seed)
    f = np.sqrt(sum(np.square(g) for g in np.meshgrid(
        *[np.fft.fftfreq(s) * s for s in shape[:2]], np.fft.rfftfreq(shape[2]) * shape[2],
        indexing="ij")))
    gain = np.where(f > 0, np.maximum(f, 1e-6) ** -(fall + 1.5), 0.0)
    gain /= 1.0 + (low / np.maximum(f, 1e-6)) ** 8
    field = np.fft.irfftn(np.fft.rfftn(rng.standard_normal(shape)) * gain, shape, axes=(0, 1, 2))
    return field / field.std()


def grow_cloud(seed, width, deep, tall):
    """A bank of cumulus: towers of balls on a flat floor, frayed by noise.
    Returns how dense it is on a grid of VOXEL metres."""
    rng = np.random.default_rng(seed)
    size = np.array(GRID) * VOXEL
    balls = []
    towers = [(rng.uniform(-0.42, 0.42) * width, rng.uniform(-0.42, 0.42) * deep,
               rng.uniform(0.35, 1.0)) for _ in range(7)]
    towers[0] = (0.08 * width, 0.0, 1.0)
    for x, y, high in towers:
        top = tall * high * (1.0 - 0.7 * abs(x) / width)
        z = 0.0
        while z < top:
            r = rng.uniform(0.5, 0.8) * tall * (0.42 - 0.2 * z / tall)
            for _ in range(3):
                balls.append((x + rng.normal() * r * 0.8, y + rng.normal() * r * 0.7, z + r * 0.4, r))
            z += r * 0.7
    for level in range(2):
        for x, y, z, r in list(balls):
            for _ in range(2):
                a = rng.uniform(0, 2 * math.pi)
                up = rng.uniform(0.0, 1.4)
                balls.append((x + math.cos(a) * math.cos(up) * r * 0.9,
                              y + math.sin(a) * math.cos(up) * r * 0.9,
                              z + math.sin(up) * r * 0.9, r * rng.uniform(0.35, 0.6)))
    balls = [b for b in balls if b[3] > 1.2 * VOXEL][:520]
    gx, gy, gz = [((np.arange(s) + 0.5) * VOXEL).astype(np.float32) for s in GRID]
    gx, gy, gz = gx - size[0] / 2, gy - size[1] / 2, gz - 120.0
    field = np.full(GRID, 400.0, dtype=np.float32)
    for x, y, z, r in balls:
        # Only where the ball can matter.
        reach = r + 160.0
        i, j, k = (np.flatnonzero(np.abs(g - at) < reach) for g, at in ((gx, x), (gy, y), (gz, z)))
        if not len(i) or not len(j) or not len(k):
            continue
        part = np.ix_(i, j, k)
        far = np.sqrt((gx[i][:, None, None] - x) ** 2 + (gy[j][None, :, None] - y) ** 2
                      + (gz[k][None, None, :] - z) ** 2) - r
        field[part] = np.minimum(field[part], far)
    billow = np.abs(fractal_3d(GRID, seed + 1, 10, 0.6)) * 62.0
    fray = np.abs(fractal_3d(GRID, seed + 2, 28, 0.35)) * 22.0
    wisp = fractal_3d(GRID, seed + 3, 6, 0.9)
    field = field + billow + fray + 14.0 * wisp - 46.0
    height = gz[None, None, :] + 16.0 * wisp
    dense = n.step(10.0, -90.0, field) * n.step(-30.0, 60.0, height)
    for axis, count in enumerate(GRID):
        at = np.minimum(np.arange(count), np.arange(count)[::-1])
        dense *= n.step(1.0, 7.0, at).reshape([-1 if i == axis else 1 for i in range(3)])
    return dense.astype(np.float32)


def write_clouds():
    os.makedirs(BUILD, exist_ok=True)
    kinds = [(11, 2000, 900, 620), (23, 2300, 1100, 760), (37, 1500, 900, 380),
             (41, 2300, 1000, 460), (59, 1000, 700, 300), (83, 1700, 900, 860)]
    paths = []
    for kind in kinds:
        path = os.path.join(BUILD, "cloud_%d_%d_%d_%d.vdb" % kind)
        if not os.path.exists(path):
            grid = openvdb.FloatGrid()
            dense = grow_cloud(*kind)
            grid.copyFromArray(dense, tolerance=0.004)
            grid.name = "density"
            grid.transform = openvdb.createLinearTransform(VOXEL)
            openvdb.write(path, grids=[grid])
            print("grew", path, "%.0f%% filled" % (100 * (dense > 0.01).mean()))
        paths.append(path)
    return paths


def cloud_material():
    material = bpy.data.materials.new("cloud")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    volume = nodes.new("ShaderNodeVolumePrincipled")
    volume.inputs["Color"].default_value = (0.985, 0.988, 0.99, 1.0)
    volume.inputs["Density"].default_value = 0.035
    volume.inputs["Anisotropy"].default_value = 0.45
    links.new(volume.outputs["Volume"], out.inputs["Volume"])
    return material


def hang_clouds(paths, seed=4):
    """Hangs clouds over the land, thinner overhead than far away."""
    rng = np.random.default_rng(seed)
    material = cloud_material()
    kinds = []
    for path in paths:
        data = bpy.data.volumes.new(os.path.basename(path))
        data.filepath = path
        data.materials.append(material)
        kinds.append(data)
    # (distance in km, bearing in degrees from the far shore to the right,
    # size, kind) for the ones that are seen most; the others by chance.
    chosen = [(8.5, -31, 1.0, 1), (9.5, 11, 1.1, 0), (7.2, 44, 0.95, 5), (13.0, -8, 1.2, 1),
              (12.0, -57, 1.2, 5), (14.5, 29, 1.2, 1), (5.4, 82, 0.8, 2), (6.4, -92, 0.9, 3),
              (17.0, 2, 1.3, 5), (16.0, -20, 1.2, 0), (18.0, 60, 1.4, 1), (6.2, 158, 1.0, 0),
              (8.5, -160, 1.0, 1), (9.0, 118, 1.0, 5), (4.6, 23, 0.55, 4), (5.0, -62, 0.6, 4),
              (21.0, 17, 1.4, 1), (22.0, -38, 1.4, 5), (20.0, 47, 1.3, 0)]
    for _ in range(110):
        chosen.append((rng.uniform(13.0, 42.0), rng.uniform(-180, 180), rng.uniform(0.9, 1.7),
                       int(rng.integers(0, len(kinds)))))
    for km, bearing, scale, kind in chosen:
        km *= 0.68
        thing = bpy.data.objects.new("cloud", kinds[kind])
        bpy.context.scene.collection.objects.link(thing)
        a = math.radians(bearing)
        # Their long side mostly across the view.
        spin = -a + rng.uniform(-0.6, 0.6) + (math.pi if rng.random() < 0.5 else 0.0)
        middle = mathutils.Vector((math.sin(a) * km * 1000.0, math.cos(a) * km * 1000.0,
                                   1200.0 + rng.uniform(-60, 120)))
        turn = mathutils.Matrix.Rotation(spin, 3, "Z")
        corner = mathutils.Vector((GRID[0] * VOXEL * scale / 2, GRID[1] * VOXEL * scale / 2, 0.0))
        thing.rotation_euler = (0.0, 0.0, spin)
        thing.scale = (scale, scale, scale * rng.uniform(0.85, 1.15))
        thing.location = middle - turn @ corner


def render(path, size, samples, clouds):
    scene = bpy.context.scene
    bake.use_gpu()
    scene.render.resolution_x, scene.render.resolution_y = size, size // 2
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = clouds
    scene.view_settings.view_transform = "Raw"
    scene.render.image_settings.file_format = "OPEN_EXR"
    scene.render.image_settings.color_depth = "16"
    scene.render.image_settings.color_mode = "RGBA"
    c = scene.cycles
    c.samples = samples
    c.use_denoising = clouds
    c.volume_bounces = 14
    c.max_bounces = 16
    c.use_adaptive_sampling = clouds
    c.adaptive_threshold = 0.03
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(path)
    image.colorspace_settings.name = "Non-Color"
    pixels = np.empty(size * (size // 2) * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(size // 2, size, 4)[::-1].astype(np.float64)


def directions(size):
    """Bearing from the far shore to the right (-pi to pi) and height over the
    horizon for every pixel."""
    v = (np.arange(size // 2) + 0.5) / (size // 2)
    u = (np.arange(size) + 0.5) / size
    high = (0.5 - v) * math.pi
    bearing = (u * 2.0 * math.pi + math.pi) % (2.0 * math.pi) - math.pi
    return np.meshgrid(bearing, high)


def thin_clouds(bearing, high, seed=77):
    """High veils and streaks of ice, drawn out by the wind."""
    size = 1024
    streaks = n.fractal(size, seed, 2, 120, 0.75, stretch=(5.0, 1.0))
    wide = n.fractal(size, seed + 1, 1, 8, 1.0)
    dx = n.fractal(size, seed + 2, 2, 20, 1.1) * 30
    streaks = n.shift(streaks, dx, dx * 0.6)
    veil = n.step(0.2, 2.6, streaks + 0.9 * wide)
    lift = np.maximum(high, 0.02)
    away = 1.0 / np.tan(lift + 0.03)
    x = (np.sin(bearing + 0.5) * away * 0.09) % 1.0
    y = (np.cos(bearing + 0.5) * away * 0.09) % 1.0
    xi, yi = (x * size).astype(int) % size, (y * size).astype(int) % size
    return veil[yi, xi] * n.step(0.06, 0.3, high)


def make(time, size, samples, out):
    air = AIR[time]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    back = bake.sky_world(time, 1.0)
    for node in scene.world.node_tree.nodes:
        if node.type == "HUE_SAT":
            node.inputs["Saturation"].default_value = 1.0
        if node.type == "TEX_SKY":
            node.aerosol_density = air["dust"]
            # The colours of an evening come later than its long shadows.
            if "sinks" in air:
                node.sun_elevation = math.radians(air["sinks"])
    camera = bpy.data.cameras.new("eye")
    camera.type = "PANO"
    camera.panorama_type = "EQUIRECTANGULAR"
    camera.clip_end = 100000.0
    eye = bpy.data.objects.new("eye", camera)
    eye.rotation_euler = (math.pi / 2, 0.0, math.pi)
    eye.location = (0.0, 0.0, 20.0)
    scene.collection.objects.link(eye)
    scene.camera = eye
    os.makedirs(BUILD, exist_ok=True)
    clear = render(os.path.join(BUILD, time + "_clear.exr"), 1024, 16, False)[..., :3]

    # The strength of the sun that lights the clouds follows from the sky.
    bearing, high = directions(1024)
    blue = clear[(high > 0.6) & (high < 1.2)].mean(0)
    lamp = bpy.data.lights.new("sun", "SUN")
    lamp.angle = math.radians(0.5)
    lamp.color = air["tint"]
    lamp.energy = float(blue.mean()) * math.pi * air["sun"]
    sun = bpy.data.objects.new("sun", lamp)
    sun.rotation_mode = "QUATERNION"
    sun.rotation_quaternion = bake.sun_shines(time).to_track_quat("-Z", "Y")
    scene.collection.objects.link(sun)
    hang_clouds(write_clouds())
    heaps = render(os.path.join(BUILD, time + "_clouds.exr"), size, samples, True)
    np.savez(os.path.join(BUILD, time + ".npz"), clear=clear, heaps=heaps.astype(np.float32))
    finish(time, size, clear, heaps, out)


def finish(time, size, clear, heaps, out):
    """Puts sky, clouds, haze and hills together."""
    air = AIR[time]
    step = size // clear.shape[1]
    rows = (np.arange(size // 2) + 0.5) / step - 0.5
    cols = (np.arange(size) + 0.5) / step - 0.5
    r0 = np.clip(np.floor(rows).astype(int), 0, clear.shape[0] - 1)
    r1 = np.clip(r0 + 1, 0, clear.shape[0] - 1)
    c0 = np.floor(cols).astype(int) % clear.shape[1]
    c1 = (c0 + 1) % clear.shape[1]
    tr, tc = (rows - np.floor(rows))[:, None, None], (cols - np.floor(cols))[None, :, None]
    # Nothing under the horizon may leak into the last row above it.
    level = clear.shape[0] // 2 - 1
    r0, r1 = np.minimum(r0, level), np.minimum(r1, level)
    sky = (clear[r0][:, c0] * (1 - tc) + clear[r0][:, c1] * tc) * (1 - tr) \
        + (clear[r1][:, c0] * (1 - tc) + clear[r1][:, c1] * tc) * tr

    bearing, high = directions(size)
    dull = np.array((0.2126, 0.7152, 0.0722))
    rim = clear[level - 5:level + 1].mean(0)
    rim = np.stack([np.interp(cols % clear.shape[1], np.arange(clear.shape[1]), rim[:, k])
                    for k in range(3)], -1)[None]
    # Haze is paler than the sky at its rim.
    haze = rim * 0.62 + (rim @ dull)[..., None] * np.array(air["mist"]) * 0.25
    veil = thin_clouds(bearing, high) * 0.3
    bright = float((clear[(directions(clear.shape[1])[1] > 0.3)] @ dull).mean())
    ice = bright * 1.5 * np.array(air["tint"])
    sky = sky * (1 - 0.4 * veil[..., None]) + ice * veil[..., None]
    alpha = np.clip(heaps[..., 3:4], 0.0, 1.0)
    through = np.exp(-air["haze"] / np.maximum(np.sin(np.maximum(high, 0.004)), 0.004) * 1.0)
    through = through[..., None]
    # Light that wanders about in a cloud and that the render leaves out.
    lit = heaps[..., :3] * 1.12 + alpha * np.array(air["mist"]) * bright * 0.42
    picture = sky * (1 - alpha) + lit * through + alpha * haze * (1 - through)
    low = np.exp(-np.maximum(high, 0.0) / math.radians(3.2))[..., None]
    picture = picture * (1 - 0.5 * low) + haze * 0.5 * low

    # Far hills behind the shore.
    turn = (bearing[0] / (2 * math.pi)) % 1.0
    for seed, most, depth in ((5, 0.95, 0.24), (6, 0.6, 0.4)):
        rng = np.random.default_rng(seed)
        ridge = np.zeros(size)
        for k in range(2, 90):
            ridge += np.sin(2 * math.pi * (k * turn + rng.random())) * rng.normal() / k ** 1.25
        ridge = np.clip(0.42 + 0.5 * ridge, 0.0, None) * math.radians(most)
        edge = np.clip((ridge[None, :] - high) / (math.pi / (size // 2)) + 0.5, 0.0, 1.0)
        edge = (edge * (high > -0.02))[..., None]
        dark = haze * (1 - depth) + haze @ dull[:, None] * depth * np.array((0.3, 0.42, 0.46))
        picture = picture * (1 - edge) + dark * edge

    # Below the horizon: ground in the light of the day.
    ground = float((haze @ dull).mean()) * np.array((0.3, 0.28, 0.25))
    deep = n.step(0.0, math.radians(7.0), -high)[..., None]
    under = haze * (1 - deep) + ground * deep
    picture = np.where((high < 0.0)[..., None], under, picture)

    scale = air["gain"] * 0.46 / float((sky[(high > 0.25) & (high < 0.9)] @ dull).mean())
    # The rim of the sky is far brighter than its middle. An eye evens that
    # out; so does this, or the horizon would be white.
    rim_down = 1.0 - air["rim"] * np.exp(-np.maximum(high, 0.0) / math.radians(9.0))
    picture = picture * (scale * rim_down)[..., None] * np.array(air["balance"])
    print("brightest", np.percentile(picture @ dull, [50, 90, 99, 99.9]))
    # What is too bright for the picture rolls off and gets paler, without
    # changing its hue.
    light = np.maximum(picture @ dull, 1e-6)
    held = np.where(light > 0.55, 0.55 + 0.42 * (1 - np.exp(-(light - 0.55) / 0.42)), light)
    soft = picture * (held / light)[..., None]
    pale = np.clip((light - 0.75) / 1.6, 0.0, 1.0)[..., None]
    soft = np.minimum(soft * (1 - pale) + held[..., None] * pale, 1.0)
    # Grain finer than a step of the file keeps the blue from banding.
    grain = np.random.default_rng(1).random((*light.shape, 1)) - 0.5
    shown = np.clip(textures.encode(soft) + grain * 1.6 / 255.0, 0.0, 1.0)
    textures.save(shown.astype(np.float32), os.path.join(out, time + ".webp"), 94)


def night(out):
    """A clear night: stars, a last trace of blue, the glow of a town, and
    the clouds of the day as dark shapes with a little light on them."""
    kept = np.load(os.path.join(BUILD, "day.npz"))["heaps"].astype(np.float64)
    size = kept.shape[1] // 2
    kept = (kept[::2, ::2] + kept[1::2, ::2] + kept[::2, 1::2] + kept[1::2, 1::2]) / 4
    bearing, high = directions(size)
    up = np.clip(np.sin(np.maximum(high, 0.0)), 0.0, 1.0)[..., None]
    picture = np.array((0.0052, 0.0088, 0.022)) * (1 - up) ** 0.6 * 2.6 + np.array((0.0035, 0.006, 0.0155))
    town = np.exp(-np.maximum(high, 0) / math.radians(7.0)) * (0.65 + 0.35 * np.cos(bearing))
    picture = picture + town[..., None] * np.array((0.05, 0.032, 0.02))
    rng = np.random.default_rng(99)
    stars = np.zeros((size // 2, size, 3))
    count = 2600
    z = rng.uniform(0.04, 1.0, count)
    rows = ((0.5 - np.arcsin(z) / math.pi) * (size // 2)).astype(int)
    cols = rng.integers(0, size, count)
    power = 0.02 * rng.pareto(1.5, count) + 0.012
    hue = rng.uniform(-1, 1, count)[:, None]
    tint = 1.0 + hue * np.array((0.16, 0.0, -0.2))
    for r, c, p, t in zip(rows, cols, np.minimum(power, 0.55), tint):
        stars[r, c] += p * t
        if p > 0.12:
            for dr, dc in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                stars[min(r + dr, size // 2 - 1), (c + dc) % size] += p * t * 0.22
    clear = np.clip(np.sin(np.maximum(high, 0.0)) * 5.0, 0.0, 1.0)[..., None]
    alpha = np.clip(kept[..., 3:4], 0, 1)
    dull = np.array((0.2126, 0.7152, 0.0722))
    shape = (kept[..., :3] @ dull) / max(float(np.percentile(kept[..., :3] @ dull, 99.5)), 1e-6)
    clouds = shape[..., None] * np.array((0.03, 0.037, 0.056)) \
        + alpha * town[..., None] * np.array((0.045, 0.03, 0.02))
    picture = (picture + stars * clear) * (1 - alpha * 0.93) + clouds
    ground = np.array((0.012, 0.012, 0.014))
    deep = n.step(0.0, math.radians(4.0), -high)[..., None]
    picture = picture * (1 - deep) + ground * deep
    grain = np.random.default_rng(2).random((*high.shape, 1)) - 0.5
    shown = np.clip(textures.encode(np.minimum(picture, 1.0)) + grain * 1.6 / 255.0, 0.0, 1.0)
    textures.save(shown.astype(np.float32), os.path.join(out, "night.webp"), 94)


def main():
    given = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="build.py")
    parser.add_argument("what", nargs="?", default="all", choices=["day", "evening", "night", "all"])
    parser.add_argument("--size", type=int, default=0)
    parser.add_argument("--samples", type=int, default=96)
    parser.add_argument("--out", default=OUT)
    parser.add_argument("--finish", action="store_true", help="only lay the picture together again")
    o = parser.parse_args(given)
    for time in ("day", "evening"):
        if o.what in (time, "all"):
            if o.finish:
                kept = np.load(os.path.join(BUILD, time + ".npz"))
                finish(time, kept["heaps"].shape[1], kept["clear"], kept["heaps"].astype(np.float64),
                       o.out)
            else:
                make(time, o.size or (4096 if time == "day" else 2048), o.samples, o.out)
    if o.what in ("night", "all"):
        night(o.out)


if __name__ == "__main__":
    main()
