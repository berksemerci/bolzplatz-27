# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the head and the hair ready for the game.

`head.glb` is the head everybody has: skin, eyes and lashes in one mesh, and
for every trait in `traits.py` how the mesh moves with it. Its textures:

    head_skin     colour of the skin relative to its tone, at four fifths;
                  alpha: .05 on a freckle, 1 elsewhere (WebP throws away
                  colours where alpha is 0)
    head_shape    normals (red, green), shade of nearby things (blue)
    head_old      the same with the lines of an old man
    head_hairs    single hairs: brows (red), full beard (green), and the dots
                  of a shaved one (blue)
    head_areas    where a moustache (red), a beard on the chin (green) and one
                  at the sides (blue) grow; alpha: 1 in the middle of a brow,
                  .5 at the edge of a thick one

`hair_STYLE.glb` is one hair style that fits this head. `hair_STYLE.webp`
holds its normals (red, green) and how light each lock is (blue).
"""
import os

import numpy as np

import anatomy as A
import glb
import hair as R
import head as H
import traits
from bake import (bake, cloth_places, corners, halve, image, in_draw_order, join, lay_out, loops,
                  pack, pixels, raster, reduce, shape_maps, spread, to_srgb, unfold, unwrap,
                  write_webp)
from fields import noise, smoothstep, unit
from scene import (OUT, clear, drop_crumbs, drop_faces, evaluated, faces_of, load, mesh_object,
                   paint, paint_vertices, positions)
from skinning import INDEX, weights

SIZE = 1024
SKIN, EYE, LASH = 4 / 15, 7 / 15, 8 / 15
HEAD_TRIANGLES = 4600
LARGER = 1.05
HAIR_TRIANGLES = {'short': 2600, 'cropped': 1500, 'curls': 4600, 'bun': 2500, 'long': 2600,
                  'parted': 2600, 'afro': 3000}
## Styles of single curls, which are too much for few triangles: only tufts are
## left of them.
CURLY = ('curls', 'afro')


def _side(q):
    return (q > 0).astype(int)


def _keep(v):
    """Eyes, mouth and nose need the triangles most."""
    ax, y, z = np.abs(v[:, 0]), v[:, 1] - H.MIDDLE, v[:, 2]
    return np.clip(np.exp(-((ax - .0315) / .018) ** 2 - ((y - .004) / .011) ** 2) * (z > .05)
                   + .8 * np.exp(-(ax / .029) ** 2 - ((y + .056) / .013) ** 2) * (z > .05)
                   + .9 * np.exp(-(ax / .018) ** 2 - ((y + .017) / .022) ** 2) * (z > .06)
                   + .25 * (ax > .069) * (np.abs(y) < .04) + .40 * (y > .055)
                   + .45 * (z > .0) * (y > -.115) * (y < -.050 - .3 * np.maximum(0, .05 - z)), 0, 1)


def _pieces(c, n):
    """Cuts between face, back of the head, neck and ears."""
    x, y, z = c[:, 0], c[:, 1] - H.MIDDLE, c[:, 2]
    ear = (np.abs(x) > .0705) & (z < .006) & (np.abs(y) < .045)
    front = (np.abs(np.arctan2(x, z + .02)) < 1.70) & (y < .066 - .3 * np.maximum(0, .03 - z))
    neck = y < np.maximum(-.072 - .54 * z, -.128)
    return np.where(ear, 4 + _side(x) * 2 + _side(n[:, 2]), front + 2 * neck)


def _room(c):
    """The face is looked at most, the neck least."""
    if c[1] < H.MIDDLE - .10:
        return .6
    return 1.5 if c[2] > .02 else 1


def _larger(p):
    """Heads are sculpted a little too small: the face of a grown-up is 15 cm
    wide and 23 high. The neck grows into it."""
    k = smoothstep(1.50, 1.60, p[:, 1] + 2 * np.maximum(0, -.075 - p[:, 2]))[:, None]
    base = np.array([0, 1.50, -.020])
    return p + k * ((p - base) * (LARGER - 1) - [0, .004, 0])


def _in_game(channels):
    p = channels['position']
    channels['position'] = _larger(p)
    for k in channels:
        if k.startswith('move:'):
            channels[k] = _larger(p + channels[k]) - channels['position']
    for k in channels:
        if k in ('position', 'normal') or k[:5] in ('move:', 'turn:'):
            channels[k] = A.to_game(channels[k])
    channels['tangent'] = np.c_[A.to_game(channels['tangent'][:, :3]), channels['tangent'][:, 3]]
    return channels


def _loose(v, n, uv2, kind, moves):
    """Channels of a part that has no texture and moves with the head.
    `moves` gives how far its points go with each trait."""
    count = len(v)
    bones, share = np.zeros((count, 4), int), np.zeros((count, 4))
    bones[:, 0], share[:, 0] = INDEX['HEAD'], 1
    out = dict(position=v, normal=n, tangent=np.tile([1.0, 0, 0, 1], (count, 1)),
               uv=np.zeros((count, 2)), uv2=uv2, bones=bones, weights=share,
               colour=np.tile([kind, 0, 0, 1], (count, 1)))
    for name in traits.EVERY:
        out['move:' + name] = moves(name)
        out['turn:' + name] = np.zeros((count, 3))
    return out


def vertex_normals(v, f):
    """Normals of a surface of triangles, each face counted by its angle."""
    n = np.zeros_like(v)
    for k in range(3):
        a, b, c = v[f[:, k]], v[f[:, (k + 1) % 3]], v[f[:, (k + 2) % 3]]
        angle = np.arccos(np.clip((unit(b - a) * unit(c - a)).sum(1), -1, 1))
        np.add.at(n, f[:, k], unit(np.cross(b - a, c - a)) * angle[:, None])
    return unit(n)


## Moves and turns too small to be seen are left out of the file.
LEAST_MOVE, LEAST_TURN = .00002, .004


def _shapes(o, names, shift):
    """How the points of a mesh and their normals go with each trait."""
    v, f = positions(o), np.array(faces_of(o))
    n = vertex_normals(v, f)
    out = {}
    for name in names:
        d = shift(name, v, n)
        turned = vertex_normals(v + d, f) - n
        d[np.linalg.norm(d, axis=1) < LEAST_MOVE] = 0
        turned[np.linalg.norm(turned, axis=1) < LEAST_TURN] = 0
        out['move:' + name], out['turn:' + name] = d, turned
    return out


def _tucked(v):
    """Under the collar the neck draws in, or it lies on the back of the shirt
    and shows through it."""
    under = smoothstep(.008, -.012, A.collar_height(v[:, 1], v[:, 2]) - A.COLLAR)
    away = np.c_[v[:, 0], np.zeros(len(v)), v[:, 2] - A.NECK_Z]
    return v - unit(away) * under[:, None] * .013


def build_head():
    young, old = H.Head(), H.Head(age=1.0)
    v, f = young.field.mesh()
    rng = np.random.default_rng(100)
    tint = H.paint(v)
    brows, beard = H.brows(young, rng), R.beard_hairs(young.bare, rng)
    clear()
    v = _tucked(v)
    low = mesh_object('head', v, f)

    def hidden(c, _):
        # What is inside the eye socket, and below the collar.
        q = c - H.UP - H.EYE * np.c_[np.sign(c[:, 0]), np.ones((len(c), 2))]
        inside = (np.linalg.norm(q, axis=1) < H.EYE_RADIUS + .0006) & (q[:, 2] < .0125)
        top, bottom = H.lids(np.abs(c[:, 0]) - H.EYE[0])
        off = np.maximum(q[:, 1] - top, bottom - q[:, 1])
        return (inside & (off > .0016)) | (A.collar_height(c[:, 1], c[:, 2]) < A.COLLAR - .032)

    drop_faces(low, hidden)
    drop_crumbs(low, 400)
    reduce(low, HEAD_TRIANGLES, _keep)
    drop_crumbs(low, 12)
    unfold(low, v, f, lambda p: abs(p[0]) > .070)
    unwrap(low, _pieces, lambda q: q[:, 1])
    lay_out(low)
    pack([low], {'head': _room})

    high = mesh_object('high', v, f)
    dress = _dressed()
    normal, shade = shape_maps([(low, [high])], SIZE * 2, {'head': .0032}, 48)
    both = np.dstack([normal[..., :2], shade[..., :1]])
    write_webp(os.path.join(OUT, 'head_shape.webp'), halve(both, SIZE), 88)
    high.hide_render = True
    w, g = old.field.mesh()
    lined = mesh_object('lined', _tucked(w), g)
    normal, shade = shape_maps([(low, [lined])], SIZE * 2, {'head': .0045}, 48)
    both = np.dstack([normal[..., :2], shade[..., :1]])
    write_webp(os.path.join(OUT, 'head_old.webp'), halve(both, SIZE), 88)
    for o in dress + [lined]:
        o.hide_render = True
    high.hide_render = low.hide_render = False

    paint_vertices(high, tint * .8, emission=True)
    skin = image('skin', SIZE * 2, (.8, .8, .8, 1), True)
    bake('EMIT', skin, low, [high], .0032, 4)
    high.data.color_attributes.remove(high.data.color_attributes[0])
    paint_vertices(high, np.zeros((len(v), 3)), emission=True)
    furs = []
    for name, hairs, colour in (('brows', brows, [1, 0, 0]), ('beard', beard, [0, 1, 0])):
        fur = mesh_object(name, *H.strands(hairs))
        paint_vertices(fur, np.tile(colour, (len(fur.data.vertices), 1)), emission=True)
        furs.append(fur)
    cover = image('cover', SIZE * 2, (0, 0, 0, 1), True)
    bake('EMIT', cover, low, [high] + furs, .0032, 8)

    # The rest follows from where on the head each pixel is.
    at, there = raster(low, SIZE * 2, positions(low))
    q = at[there].astype(float)
    x, y, z = q[:, 0], q[:, 1] - H.MIDDLE, q[:, 2]
    dots = smoothstep(.56, .70, noise(*(q * 1500).T, 41)) * R.beard_area(x, y, z)
    u, w = H.brow_place(q)
    brow = (1 - .5 * np.clip(np.abs(w), 0, 1.9)) * smoothstep(-.06, .02, u) * smoothstep(1.10,
                                                                                         .98, u)
    brow = brow * (z > .03)

    def picture(*columns):
        out = np.zeros((SIZE * 2, SIZE * 2, len(columns)), np.float32)
        out[there] = np.stack(columns, 1)
        return halve(spread(out, there), SIZE)

    both = np.dstack([halve(pixels(skin)[..., :3], SIZE), 1 - .95 * picture(H.freckles(q))])
    both[..., :3] = to_srgb(np.clip(both[..., :3], 0, 1))
    write_webp(os.path.join(OUT, 'head_skin.webp'), both, 86)
    both = np.dstack([halve(pixels(cover)[..., :2], SIZE), picture(dots)])
    write_webp(os.path.join(OUT, 'head_hairs.webp'), both, 88)
    parts = R.beard_parts(x, y, z)
    both = halve(picture(*parts.T, .05 + .95 * brow), SIZE // 2)
    write_webp(os.path.join(OUT, 'head_areas.webp'), both, 90)

    bones, share = weights('neck', positions(low))
    metres, turned = cloth_places(low)
    colour = np.zeros((len(turned), 4))
    colour[:, 0], colour[:, 2] = SKIN, turned
    colour[:, 1] = R.fringe(positions(low))[loops(low)[1]]
    shapes = _shapes(low, traits.EVERY, traits.shift)
    parts = [corners(low, dict(bones=bones, weights=share, **shapes),
                     dict(uv2=metres, colour=colour))]
    ev, en, place, ef = H.eyeballs()

    def carried(name):
        d = np.zeros_like(ev)
        for side in (1, -1):
            d[np.sign(ev[:, 0] - 0) == side] = traits.eye_shift(name, side)
        return d

    parts.append((_loose(ev, en, place, EYE, carried), ef))
    for lower in (False, True):
        lv, lf = H.lashes(lower)
        n = np.tile([0, .3, .95], (len(lv), 1))
        parts.append((_loose(lv, n, np.zeros((len(lv), 2)), LASH,
                             lambda name: traits.shift(name, lv, n * 0)), lf))
    _write('head', parts)


def _dressed():
    """The collar and the shirt, so that they shade the neck."""
    import clothes
    v, f, _ = load('collar')
    w, _, g = clothes.settled('jersey')
    return [mesh_object('worn_collar', v, f), mesh_object('worn_jersey', w, g)]


def _write(name, parts):
    channels, triangles = in_draw_order(*join(parts))
    size = glb.write(os.path.join(OUT, name + '.glb'), name, _in_game(channels), triangles)
    print('   %s: %d vertices, %d triangles, %d KB' % (
        name, len(channels['position']), len(triangles), size // 1024), flush=True)


def build_hair(style):
    scalp = H.Head(.0016).bare
    v, f, light = R.STYLES[style](scalp, np.random.default_rng(4))
    clear()
    # The locks melt into one hull, of which only the outside is kept.
    low = mesh_object('hair', v, f)
    m = low.modifiers.new('r', 'REMESH')
    m.mode = 'VOXEL'
    m.voxel_size = {'curls': .0032, 'afro': .0028}.get(style, .0016)
    if style in CURLY:
        m = low.modifiers.new('s', 'SMOOTH')
        m.factor, m.iterations = .5, 10
    evaluated(low)
    drop_crumbs(low, 2000)
    reduce(low, 60000)
    drop_faces(low, lambda c, n: scalp.at(c) < .0006)
    # No tip of a curl touches the forehead.
    drop_faces(low, lambda c, n: ((scalp.at(c) < .0045) & (R.AREA[style](c) < -.006)
                                  & (c[:, 2] > .04)))
    drop_crumbs(low, 200)
    whole_v, whole_f = positions(low).copy(), faces_of(low)
    reduce(low, HAIR_TRIANGLES[style])
    drop_crumbs(low, 60 if style in CURLY else 12)
    unfold(low, whole_v, whole_f)
    tail = style == 'long'

    def pieces(c, n):
        quarter = _side(c[:, 0]) + 2 * _side(c[:, 2] + .02) + 4 * _side(c[:, 1] - 1.725)
        if tail:
            return np.where(c[:, 2] < -.108, 8 + _side(c[:, 0]), quarter)
        if style == 'bun':
            knot = np.linalg.norm(c - [0, 1.730, -.105], axis=1) < .034
            return np.where(knot, 8 + _side(c[:, 0]), quarter)
        return quarter

    unwrap(low, pieces, lambda q: q[:, 1])
    pack([low], {})
    high = mesh_object('high', v, f)
    reach = {'curls': .0060, 'afro': .0060, 'cropped': .0030}.get(style, .0040)
    normal, shade = shape_maps([(low, [high])], SIZE * 2, {'hair': reach}, 48)
    low.hide_render = False
    paint_vertices(high, np.repeat(light[:, None] / 1.7, 3, 1), emission=True)
    lit = image('light', SIZE * 2, (.5, .5, .5, 1), True)
    bake('EMIT', lit, low, [high], reach, 4)
    out = np.dstack([normal[..., :2], pixels(lit)[..., :1] * (.35 + .65 * shade[..., :1])])
    write_webp(os.path.join(OUT, 'hair_%s.webp' % style), halve(out, SIZE), 86)

    n = len(low.data.vertices)
    bones, share = np.zeros((n, 4), int), np.zeros((n, 4))
    bones[:, 0], share[:, 0] = INDEX['HEAD'], 1
    q = positions(low)
    # The tail swings a little: how far each point may go.
    swing = smoothstep(1.64, 1.49, q[:, 1]) * (q[:, 2] < -.09) if tail else np.zeros(n)
    # How far inside the hairline: there the shader lets the hair thin out.
    inside = R.as_channel(R.AREA[style](q))
    inside = np.maximum(inside, smoothstep(.004, .010, scalp.at(q)))
    if style in CURLY:
        # Curls hang over their hairline at the sides.
        inside = np.maximum(inside, np.abs(np.arctan2(q[:, 0], q[:, 2] + .015)) > .8)
    colour = np.c_[swing, inside, np.zeros(n), np.ones(n)]
    across = np.arctan2(q[:, 0], q[:, 2] + .015) * .075
    place = np.c_[across, q[:, 1] - H.MIDDLE]
    shapes = _shapes(low, traits.SKULL, lambda name, v, _: traits.hair_shift(name, v))
    shapes.update(_more_or_less(low, scalp))
    _write('hair_' + style, [corners(low, dict(bones=bones, weights=share, colour=colour,
                                               uv2=place, **shapes))])


def _more_or_less(o, scalp):
    """Two shapes that only hair has: more of it all over, and a higher top."""
    v, f = positions(o), np.array(faces_of(o))
    n = vertex_normals(v, f)
    off = np.maximum(scalp.at(v), 0)[:, None]
    out = scalp.normals(v)
    y = v[:, 1:2] - H.MIDDLE
    ways = {'hair_full': out * np.minimum(off * .32, .0070),
            'hair_top': out * np.minimum(off * .55, .0110) * smoothstep(.045, .095, y)}
    shapes = {}
    for name, d in ways.items():
        shapes['move:' + name] = d
        shapes['turn:' + name] = vertex_normals(v + d, f) - n
    return shapes
