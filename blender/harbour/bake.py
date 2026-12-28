# SPDX-License-Identifier: GPL-2.0-or-later
"""Computes the light of the harbour in Cycles. Imported by build.py.

What is baked is light and never colour, so that the game can paint things as
a ground wants them: the light of the sky and everything that is thrown back
by other surfaces, as a share of what the bare sun would give a surface that
faces it, and how much of the sun a point sees.

Large surfaces have a place on one light map (`light_<time>.webp`: RGB the
root of the light, A the sun). Everything small carries its light in its
corners instead, in the UV set of that time: x = 1 + light, y = sun.

At night there is no sun; that map holds the light of the lamps as it is.
"""
import math
import os

import bpy
import mathutils
import numpy as np

import kit as k
import plan
import textures

## The light of the open sky on level ground, as a share of the sun's.
SKY = {"day": 0.27, "evening": 0.42, "night": 0.03}
LAMP_LIGHT = (1.0, 0.72, 0.4)
## RGB on the light map is the root of light / BRIGHTEST.
BRIGHTEST = 0.8
CELL = 4

## Paints that the game chooses, as they usually are, for the light they
## throw back.
USUAL = {"accent": (0.62, 0.24, 0.18), "wall": (0.6, 0.35, 0.28), "wall_2": (0.56, 0.36, 0.3),
         "first": (0.25, 0.38, 0.5), "second": (0.82, 0.8, 0.74), "third": (0.32, 0.46, 0.4),
         "copy": (0.6, 0.6, 0.6)}


def use_gpu():
    """Cycles on the graphics card if there is one."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    settings = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA", "HIP", "METAL", "ONEAPI"):
        try:
            settings.compute_device_type = kind
        except TypeError:
            continue
        settings.get_devices()
        found = [d for d in settings.devices if d.type == kind]
        if found:
            for d in settings.devices:
                d.use = d.type == kind
            scene.cycles.device = "GPU"
            print("rendering with", kind, found[0].name)
            return
    print("rendering on the processor")


def sun_shines(time):
    """The way sunlight travels, in Blender's axes."""
    high, bearing = (math.radians(a) for a in plan.SUN[time])
    x, y, z = 0.0, -math.sin(high), -math.cos(high)
    x, z = z * math.sin(bearing), z * math.cos(bearing)
    return mathutils.Vector((x, -z, y))


def _bounce_colours(thing, means):
    """What colour of light every face throws back."""
    mesh = thing.data
    count = len(mesh.polygons)
    starts = np.empty(count, dtype=np.int32)
    mesh.polygons.foreach_get("loop_start", starts)
    look = np.empty(len(mesh.loops) * 4, dtype=np.float32)
    mesh.color_attributes["Look"].data.foreach_get("color", look)
    look = look.reshape(-1, 4)[starts]
    names = textures.GROUND if thing["set"] == "ground" else textures.THINGS
    table = np.array([means[n] for n, _ in names])
    code = np.round(look[:, 3] * 255.0).astype(int)
    layer, by = code % 16, code // 16
    paint = look[:, :3] ** 2
    for name, colour in USUAL.items():
        mine = by == k.PAINTS.index(name)
        paint[mine] *= textures.c(*colour)
    paint[by >= k.PAINTS.index("glass")] = 0.05
    mean = table[layer]
    mask = mean[:, 3:4]
    colours = mean[:, :3] * (paint * mask + (1.0 - mask))
    full = np.ones((count, 4), dtype=np.float32)
    full[:, :3] = colours
    layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE") \
        if "Bounce" not in mesh.attributes else mesh.attributes["Bounce"]
    layer.data.foreach_set("color", full.ravel())


def _material(name, image):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    diffuse = nodes.new("ShaderNodeBsdfDiffuse")
    colour = nodes.new("ShaderNodeAttribute")
    colour.attribute_name = "Bounce"
    picture = nodes.new("ShaderNodeTexImage")
    picture.image = image
    nodes.active = picture
    material.node_tree.links.new(colour.outputs["Color"], diffuse.inputs["Color"])
    material.node_tree.links.new(diffuse.outputs["BSDF"], out.inputs["Surface"])
    return material


def sky_world(time, strength):
    """The sky without its sun, a little paler than on a day without clouds."""
    world = bpy.data.worlds.new("sky")
    bpy.context.scene.world = world
    world.use_nodes = True
    nodes = world.node_tree.nodes
    nodes.clear()
    sky = nodes.new("ShaderNodeTexSky")
    sky.sky_type = "MULTIPLE_SCATTERING"
    sky.sun_disc = False
    travel = sun_shines(time)
    sky.sun_elevation = math.radians(plan.SUN[time][0])
    sky.sun_rotation = math.atan2(-travel.x, -travel.y)
    sky.air_density, sky.aerosol_density = 1.0, 1.6
    paler = nodes.new("ShaderNodeHueSaturation")
    paler.inputs["Saturation"].default_value = 0.62
    back = nodes.new("ShaderNodeBackground")
    back.inputs["Strength"].default_value = strength
    out = nodes.new("ShaderNodeOutputWorld")
    links = world.node_tree.links
    links.new(sky.outputs["Color"], paler.inputs["Color"])
    links.new(paler.outputs["Color"], back.inputs["Color"])
    links.new(back.outputs["Background"], out.inputs["Surface"])
    return back


# --- the light map ----------------------------------------------------------------------

def pack(things, size):
    """Gives every chart its place on a map of `size` pixels, in shelves, and
    writes it into the UV set Light. Shrinks everything a little until it
    fits."""
    charts = []
    for t in things:
        for w, h, d in t["charts"]:
            charts.append((w, h, d))
    want = np.array(charts)
    order = None
    shrink = 1.0
    while True:
        w = np.minimum(np.ceil(want[:, 0] * want[:, 2] * shrink), size - 6).astype(int) + 1
        h = np.minimum(np.ceil(want[:, 1] * want[:, 2] * shrink), size - 6).astype(int) + 1
        lie = h > w
        a, b = np.where(lie, h, w) + 4, np.where(lie, w, h) + 4
        order = np.argsort(-b * 10000 - a)
        x = y = shelf = 0
        shelves = []
        place = np.zeros((len(a), 2), dtype=int)
        fits = True
        for i in order:
            for s in shelves:
                if s[1] + a[i] <= size and b[i] <= s[2]:
                    place[i] = (s[1], s[0])
                    s[1] += a[i]
                    break
            else:
                top = shelves[-1][0] + shelves[-1][2] if shelves else 0
                if top + b[i] > size:
                    fits = False
                    break
                shelves.append([top, a[i], b[i]])
                place[i] = (0, top)
        if fits:
            break
        shrink *= 0.97
    print("light map: %d charts, density x %.2f" % (len(charts), shrink))
    first = 0
    for t in things:
        mesh = t["thing"].data
        loops = len(mesh.loops)
        chart = np.empty(len(mesh.polygons), dtype=np.int32)
        mesh.attributes["chart"].data.foreach_get("value", chart)
        sizes = np.empty(len(mesh.polygons), dtype=np.int32)
        mesh.polygons.foreach_get("loop_total", sizes)
        mine = np.repeat(chart, sizes)
        uv = np.empty(loops * 2, dtype=np.float32)
        mesh.uv_layers["Light"].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2).astype(np.float64)
        on = mine >= 0
        c = mine[on] + first
        share = uv[on] / want[c, :2]
        share = np.where(lie[c][:, None], share[:, ::-1], share)
        # Half a pixel inside the chart, so that no pixel beyond it is read.
        px = place[c] + 2.5 + np.clip(share, 0.0, 1.0) * (np.stack([a[c], b[c]], -1) - 5)
        uv[on] = px / size
        mesh.uv_layers["Light"].data.foreach_set("uv", uv.astype(np.float32).ravel())
        first += len(t["charts"])


def _spread_faces(things):
    """Gives every face without a chart its own small square."""
    total = 0
    for t in things:
        chart = np.empty(len(t["thing"].data.polygons), dtype=np.int32)
        t["thing"].data.attributes["chart"].data.foreach_get("value", chart)
        t["free"] = np.flatnonzero(chart < 0)
        total += len(t["free"])
    side = max(1, math.ceil(math.sqrt(total)))
    first = 0
    for t in things:
        mesh = t["thing"].data
        sizes = np.empty(len(mesh.polygons), dtype=np.int32)
        starts = np.empty(len(mesh.polygons), dtype=np.int32)
        mesh.polygons.foreach_get("loop_total", sizes)
        mesh.polygons.foreach_get("loop_start", starts)
        uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
        mesh.uv_layers["Light"].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2)
        free = t["free"]
        number = np.arange(len(free)) + first
        loop = np.concatenate([np.arange(s, s + n) for s, n in zip(starts[free], sizes[free])]) \
            if len(free) else np.zeros(0, dtype=int)
        turn = np.concatenate([np.arange(n) / n for n in sizes[free]]) if len(free) else loop
        cell = np.repeat(number, sizes[free])
        a = turn * 2 * math.pi + math.pi / 4
        uv[loop, 0] = ((cell % side) + 0.5 + 0.46 * np.cos(a)) / side
        uv[loop, 1] = ((cell // side) + 0.5 + 0.46 * np.sin(a)) / side
        mesh.uv_layers["Light"].data.foreach_set("uv", uv.ravel())
        t.update(cells=number, loop=loop, sizes=sizes)
        first += len(free)
    return side


def _read(image):
    w, h = image.size
    pixels = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(h, w, 4)[..., :3].copy()


def _normals_seen(things, travel):
    """How directly the sun would meet each face."""
    out = []
    for t in things:
        mesh = t["thing"].data
        normal = np.empty(len(mesh.polygons) * 3, dtype=np.float32)
        mesh.polygons.foreach_get("normal", normal)
        out.append(normal.reshape(-1, 3) @ -np.array(travel))
    return out


def bake(things, time, size, samples, folder, others=(), again=False, lamps=()):
    """Bakes the light of all `things` (dictionaries of a Blender object and
    its charts) and returns the light map, RGB and sun; the light of small
    things is written into their meshes. `others` cast light and shadow but
    are not baked. `again`: the charts keep the places an earlier bake gave
    them. `lamps`: where lamps hang, for the night."""
    scene = bpy.context.scene
    night = time == "night"
    use_gpu()
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 5
    scene.cycles.diffuse_bounces = 4
    scene.cycles.sample_clamp_indirect = 4.0
    scene.render.use_persistent_data = True
    travel = sun_shines("day" if night else time)

    has_map = any(len(t["charts"]) for t in things)
    if has_map and not again:
        pack(things, size)
    side = _spread_faces(things) * CELL
    maps = bpy.data.images.new("map", size if has_map else 8, size if has_map else 8,
                               alpha=False, float_buffer=True)
    faces = bpy.data.images.new("faces", side, side, alpha=False, float_buffer=True)
    materials = [_material("mapped", maps), _material("small", faces)]
    for t in things:
        mesh = t["thing"].data
        mesh.materials.clear()
        for m in materials:
            mesh.materials.append(m)
        chart = np.empty(len(mesh.polygons), dtype=np.int32)
        mesh.attributes["chart"].data.foreach_get("value", chart)
        mesh.polygons.foreach_set("material_index", (chart < 0).astype(np.int32))
        mesh.uv_layers.active = mesh.uv_layers["Light"]
        mesh.update()
    for o in others:
        o.data.materials.clear()
        o.data.materials.append(materials[0])

    lamp = bpy.data.lights.new("sun", "SUN")
    lamp.angle = math.radians(0.9)
    sun = bpy.data.objects.new("sun", lamp)
    sun.rotation_mode = "QUATERNION"
    sun.rotation_quaternion = travel.to_track_quat("-Z", "Y")
    scene.collection.objects.link(sun)
    back = sky_world("day" if night else time, 1.0)

    for o in scene.objects:
        o.select_set(False)
    settings = scene.render.bake
    settings.margin = 2
    settings.margin_type = "EXTEND"
    settings.use_pass_color = False
    settings.use_clear = True

    def shoot(kind, **passes):
        for name, on in passes.items():
            setattr(settings, "use_pass_" + name, on)
        bpy.ops.object.bake(type=kind)
        return _read(maps), _read(faces)

    # How bright this sky is on open ground, to scale it.
    probe = bpy.data.meshes.new("probe")
    probe.from_pydata([(-1, -1, 900), (1, -1, 900), (1, 1, 900), (-1, 1, 900)], [], [(0, 1, 2, 3)])
    probe.uv_layers.new(name="Light").data.foreach_set("uv", [0, 0, 1, 0, 1, 1, 0, 1])
    probe.attributes.new("Bounce", "FLOAT_COLOR", "FACE").data.foreach_set("color", [0.5] * 4)
    small = bpy.data.images.new("probe", 4, 4, float_buffer=True)
    probe.materials.append(_material("probe", small))
    flat = bpy.data.objects.new("probe", probe)
    scene.collection.objects.link(flat)
    flat.select_set(True)
    bpy.context.view_layer.objects.active = flat
    lamp.energy = 0.0
    settings.use_pass_direct, settings.use_pass_indirect = True, True
    scene.cycles.samples = 2048
    bpy.ops.object.bake(type="DIFFUSE")
    open_sky = _read(small).reshape(-1, 3).mean(0)
    print("open sky", open_sky, "scaled to", SKY[time])
    strength = SKY[time] / float(open_sky @ (0.2126, 0.7152, 0.0722))
    bpy.data.objects.remove(flat)
    scene.cycles.samples = samples

    for t in things:
        t["thing"].select_set(True)
    bpy.context.view_layer.objects.active = things[0]["thing"]
    back.inputs["Strength"].default_value = strength
    if night:
        for node in scene.world.node_tree.nodes:
            if node.type == "HUE_SAT":
                node.inputs["Saturation"].default_value = 1.4
        found = _bake_night(things, lamps, shoot, side)
        _tidy(sun, faces, maps, materials)
        return found
    sky_map, sky_face = shoot("DIFFUSE", direct=True, indirect=True)
    print("baked the sky")
    back.inputs["Strength"].default_value = 0.0
    lamp.energy = math.pi
    for t in things:
        # See place.TALL.
        t["thing"].visible_shadow = not (time == "evening" and t.get("tall"))
    back_map, back_face = shoot("DIFFUSE", direct=False, indirect=True)
    print("baked what is thrown back")
    scene.cycles.samples = max(16, samples // 4)
    sun_map, sun_face = shoot("DIFFUSE", direct=True, indirect=False)
    scene.cycles.samples = 4
    way_map, _ = shoot("NORMAL")
    print("baked the sun")

    # How much of the sun is seen, whatever way the surface looks.
    way = way_map * 2.0 - 1.0
    meets = way @ -np.array(travel)
    seen = np.where(meets > 0.03, sun_map.mean(-1) / np.maximum(meets, 0.03), 0.0)
    light = sky_map + back_map
    facing = _normals_seen(things, travel)
    for t, meets in zip(things, facing):
        _to_corners(t, sky_face + back_face, sun_face.mean(-1), meets, side)

    for t in things:
        t["thing"].visible_shadow = True
    _tidy(sun, faces, maps, materials)
    if not has_map:
        return None
    os.makedirs(folder, exist_ok=True)
    np.savez_compressed(os.path.join(folder, "light_%s.npz" % time), light=light.astype(np.float16),
                        seen=seen.astype(np.float16))
    return light, seen


def _tidy(sun, *data):
    bpy.data.objects.remove(sun)
    for block in data:
        for one in block if isinstance(block, list) else [block]:
            (bpy.data.images if isinstance(one, bpy.types.Image) else bpy.data.materials).remove(one)


def _bake_night(things, lamps, shoot, side):
    """The light of a night: a little from the sky, and pools under lamps."""
    hung = []
    for at, power in lamps:
        light = bpy.data.lights.new("lamp", "SPOT")
        light.energy = 1000.0 * power
        light.color = LAMP_LIGHT
        light.shadow_soft_size = 0.12
        light.spot_size, light.spot_blend = math.radians(158.0), 0.7
        thing = bpy.data.objects.new("lamp", light)
        thing.location = (at[0], -at[2], at[1])
        bpy.context.scene.collection.objects.link(thing)
        hung.append(thing)
    found, small = shoot("DIFFUSE", direct=True, indirect=True)
    print("baked the night", np.percentile(found.mean(-1), [50, 90, 99, 99.9]))
    for t in things:
        _to_corners(t, small, np.ones(small.shape[:2]), np.ones(len(t["thing"].data.polygons)), side)
    for thing in hung:
        bpy.data.objects.remove(thing)
    return found, np.ones(found.shape[:2])


def _to_corners(t, light, sun, meets, side):
    """Takes the light of the small faces from their squares to their corners,
    evened out where the surface is smooth."""
    if not len(t["free"]):
        return
    mesh = t["thing"].data
    across = side // CELL
    faces = t["free"]
    per = np.repeat(np.arange(len(faces)), t["sizes"][faces])
    # Every corner looks at the part of its square that lies towards it.
    turn = np.concatenate([np.arange(n) / n for n in t["sizes"][faces]]) * 2 * math.pi + math.pi / 4
    x = (t["cells"][per] % across) * CELL + np.floor(CELL * (0.5 + 0.22 * np.cos(turn))).astype(int)
    y = (t["cells"][per] // across) * CELL + np.floor(CELL * (0.5 + 0.22 * np.sin(turn))).astype(int)
    value = light[y, x] @ np.array((0.2126, 0.7152, 0.0722))
    meets = meets[faces][per]
    lit = meets > 0.05
    seen = np.where(lit, sun[y, x] / np.maximum(meets, 0.05), 0.0)
    corner = np.empty(len(mesh.loops) * 3, dtype=np.float32)
    mesh.corner_normals.foreach_get("vector", corner)
    corner = np.round(corner.reshape(-1, 3)[t["loop"]] * 4.0).astype(np.int64)
    vertex = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", vertex)
    vertex = vertex[t["loop"]].astype(np.int64)
    key = ((vertex * 16 + corner[:, 0] + 8) * 16 + corner[:, 1] + 8) * 16 + corner[:, 2] + 8
    _, group = np.unique(key, return_inverse=True)
    area = np.empty(len(mesh.polygons), dtype=np.float32)
    mesh.polygons.foreach_get("area", area)
    weight = np.maximum(area[faces][per], 1e-7)
    count = np.bincount(group, weight)
    mean = np.bincount(group, weight * value) / count
    w_sun = weight * lit + 1e-12
    sun_mean = np.bincount(group, w_sun * seen) / np.bincount(group, w_sun)
    uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
    mesh.uv_layers["Light"].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    uv[t["loop"], 0] = 1.004 + np.clip(mean[group], 0.0, 0.99)
    uv[t["loop"], 1] = np.clip(sun_mean[group], 0.0, 1.0)
    mesh.uv_layers["Light"].data.foreach_set("uv", uv.ravel())


def corners(thing):
    """The light in the corners of a mesh, to put it back later."""
    uv = np.empty(len(thing.data.loops) * 2, dtype=np.float32)
    thing.data.uv_layers["Light"].data.foreach_get("uv", uv)
    return uv


def light_simply(thing, open_=None):
    """Light for a tree that may stand anywhere: `open_` says for every face
    how much of the sky it sees; without it there is some shade all over."""
    mesh = thing.data
    sizes = np.empty(len(mesh.polygons), dtype=np.int32)
    mesh.polygons.foreach_get("loop_total", sizes)
    open_ = np.full(len(sizes), 0.45) if open_ is None else np.asarray(open_)
    uv = np.empty((len(mesh.loops), 2), dtype=np.float32)
    uv[:, 0] = 1.004 + np.repeat(open_, sizes) * SKY["day"]
    uv[:, 1] = np.repeat(np.clip(open_ * 1.3, 0.0, 1.0), sizes)
    mesh.uv_layers["Light"].data.foreach_set("uv", uv.ravel())


def write_map(light, seen, path, smaller=1):
    """The light map as the game reads it, `smaller` times as small."""
    if smaller > 1:
        h, w = seen.shape[0] // smaller, seen.shape[1] // smaller
        light = light.reshape(h, smaller, w, smaller, 3).mean((1, 3))
        seen = seen.reshape(h, smaller, w, smaller).mean((1, 3))
    full = np.zeros((*seen.shape, 4), dtype=np.float32)
    full[..., :3] = np.sqrt(np.clip(light / BRIGHTEST, 0.0, 1.0))
    full[..., 3] = 16 / 255 + np.clip(seen, 0.0, 1.0) * (1 - 16 / 255)
    textures.save(full[::-1], path, 95)
