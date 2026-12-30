# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes heads and hair ready for the game.

`head_N.glb` is one person: skin, eyes and lashes in one mesh. Its textures:

    head_N_skin    colour of the skin relative to its tone, at four fifths;
                   alpha: 1 for bare skin, .05 where hair covers it (WebP throws
                   away colours where alpha is 0)
    head_N_shape   normals (red, green), shade of nearby things (blue)

`hair_STYLE.glb` is one hair style that fits every head. `hair_STYLE.webp`
holds its normals (red, green) and how light each lock is (blue).
"""
import os

import numpy as np

import anatomy as A
import glb
import hair as R
import head as H
from bake import (bake, corners, halve, image, in_draw_order, join,
                  lay_out, loops, cloth_places, pack, pixels, reduce, shape_maps, to_srgb, unfold, unwrap,
                  write_webp)
from fields import smoothstep
from people import PEOPLE
from scene import (OUT, clear, drop_crumbs, drop_faces, evaluated, faces_of, load, mesh_object,
                   paint, paint_vertices, positions)
from skinning import INDEX, weights

SIZE = 1024
SKIN, EYE, LASH = 4 / 15, 7 / 15, 8 / 15
HEAD_TRIANGLES = 4000
LARGER = 1.13
HAIR_TRIANGLES = {'short': 2600, 'cropped': 1500, 'curls': 4600, 'bun': 2500, 'long': 2600}


def _side(q):
    return (q > 0).astype(int)


def _keep(v):
    """Eyes, mouth and nose need the triangles most."""
    ax, y, z = np.abs(v[:, 0]), v[:, 1] - H.MIDDLE, v[:, 2]
    return np.clip(np.exp(-((ax - .0315) / .018) ** 2 - ((y - .004) / .011) ** 2) * (z > .05)
                   + .8 * np.exp(-(ax / .029) ** 2 - ((y + .056) / .013) ** 2) * (z > .05)
                   + .7 * np.exp(-(ax / .019) ** 2 - ((y + .026) / .016) ** 2) * (z > .06)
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
    """Heads are drawn a little larger than life, so that a face can be read
    from where the camera of a match is. The neck grows into it."""
    k = smoothstep(1.43, 1.55, p[:, 1] + 2 * np.maximum(0, -.075 - p[:, 2]))[:, None]
    base = np.array([0, 1.47, -.012])
    return p + k * ((p - base) * (LARGER - 1) - [0, .010, 0])


def _in_game(channels):
    channels['position'] = _larger(channels['position'])
    for k in ('position', 'normal'):
        channels[k] = A.to_game(channels[k])
    channels['tangent'] = np.c_[A.to_game(channels['tangent'][:, :3]), channels['tangent'][:, 3]]
    return channels


def _loose(v, n, uv2, kind):
    """Channels of a part that has no texture and moves with the head."""
    count = len(v)
    bones, share = np.zeros((count, 4), int), np.zeros((count, 4))
    bones[:, 0], share[:, 0] = INDEX['HEAD'], 1
    return dict(position=v, normal=n, tangent=np.tile([1.0, 0, 0, 1], (count, 1)),
                uv=np.zeros((count, 2)), uv2=uv2, bones=bones, weights=share,
                colour=np.tile([kind, 0, 0, 1], (count, 1)))


def build_head(number):
    person = PEOPLE[number]
    h = H.Head(person)
    v, f = h.sculpt().mesh()
    rng = np.random.default_rng(100 + number)
    tint, share = h.paint(v)
    hairs = h.brows(rng)
    if person['beard']:
        hairs += R.beard_hairs(h.bare, rng)
    clear()

    # Under the collar the neck draws in, or it lies on the back of the shirt
    # and shows through it.
    under = smoothstep(1.482, 1.462, v[:, 1] + .42 * (v[:, 2] + .020))
    away = np.c_[v[:, 0], np.zeros(len(v)), v[:, 2] + .025]
    v = v - away / np.maximum(np.linalg.norm(away, axis=1), 1e-6)[:, None] * under[:, None] * .013
    low = mesh_object('head', v, f)

    def hidden(c, _):
        # What is inside the eye socket, and below the collar.
        q = c - H.UP - h.eye * np.c_[np.sign(c[:, 0]), np.ones((len(c), 2))]
        inside = (np.linalg.norm(q, axis=1) < H.EYE_RADIUS + .0006) & (q[:, 2] < .0125)
        top, bottom = h.lids(np.abs(c[:, 0]) - h.eye[0])
        off = np.maximum(q[:, 1] - top, bottom - q[:, 1])
        return (inside & (off > .0016)) | (c[:, 1] + .42 * (c[:, 2] + .020) < 1.435)

    drop_faces(low, hidden)
    drop_crumbs(low, 400)
    reduce(low, HEAD_TRIANGLES, _keep)
    drop_crumbs(low, 12)
    unfold(low, v, f, lambda p: abs(p[0]) > .070)
    unwrap(low, _pieces, lambda q: q[:, 1])
    lay_out(low)
    pack([low], {'head': _room})

    high = mesh_object('high', v, f)
    fur = mesh_object('fur', *H.strands(hairs))
    paint(fur, (.5, .5, .5))
    fur.hide_render = True
    dress = _dressed(person['woman'])
    normal, shade = shape_maps([(low, [high])], SIZE * 2, {'head': .0032}, 48, {'head': [fur]})
    for o in dress:
        o.hide_render = True
    fur.hide_render = False
    low.hide_render = False
    paint_vertices(high, tint * .8, emission=True)
    fur.hide_render = True
    skin = image('skin', SIZE * 2, (.8, .8, .8, 1), True)
    bake('EMIT', skin, low, [high], .0032, 4)
    high.data.color_attributes.remove(high.data.color_attributes[0])
    paint_vertices(high, np.repeat(share[:, None], 3, 1), emission=True)
    fur.hide_render = False
    n = len(fur.data.vertices)
    paint_vertices(fur, np.full((n, 3), .95), emission=True)
    cover = image('cover', SIZE * 2, (0, 0, 0, 1), True)
    bake('EMIT', cover, low, [high, fur], .0032, 8)

    shape = np.dstack([normal[..., :2], shade[..., :1]])
    write_webp(os.path.join(OUT, 'head_%d_shape.webp' % number), halve(shape, SIZE), 88)
    both = np.dstack([halve(pixels(skin)[..., :3], SIZE),
                      1 - .95 * halve(pixels(cover)[..., :1], SIZE)])
    both[..., :3] = to_srgb(np.clip(both[..., :3], 0, 1))
    write_webp(os.path.join(OUT, 'head_%d_skin.webp' % number), both, 86)

    bones, share = weights('neck', positions(low))
    metres, turned = cloth_places(low)
    colour = np.zeros((len(turned), 4))
    colour[:, 0], colour[:, 2] = SKIN, turned
    colour[:, 1] = R.fringe(positions(low))[loops(low)[1]]
    parts = [corners(low, dict(bones=bones, weights=share), dict(uv2=metres, colour=colour))]
    ev, en, place, ef = H.eyeballs(h.eye)
    parts.append((_loose(ev, en, place, EYE), ef))
    for lower in (False, True):
        lv, lf = h.lashes(lower)
        n = np.tile([0, .3, .95], (len(lv), 1))
        parts.append((_loose(lv, n, np.zeros((len(lv), 2)), LASH), lf))
    _write('head_%d' % number, parts)


def _dressed(woman):
    """The collar and the shirt, so that they shade the neck."""
    import clothes
    out = []
    for name in ('collar', 'jersey'):
        if name == 'jersey':
            v, _, f = clothes.settled(name)
        else:
            v, f, _ = load(name)
        out.append(mesh_object('worn_' + name, A.womanly(v) if woman else v, f))
    return out


def _write(name, parts):
    channels, triangles = in_draw_order(*join(parts))
    size = glb.write(os.path.join(OUT, name + '.glb'), name, _in_game(channels), triangles)
    print('   %s: %d vertices, %d triangles, %d KB' % (
        name, len(channels['position']), len(triangles), size // 1024), flush=True)


def skull():
    """The scalp that all heads have in common: wherever one of them is."""
    all_of_them = []
    for person in PEOPLE:
        h = H.Head(person)
        h.sculpt(.0016)
        all_of_them.append(h.bare)
    first = all_of_them[0]
    return first.copy_of(np.min([g.d for g in all_of_them], 0))


def build_hair(style):
    scalp = skull()
    v, f, light = R.STYLES[style](scalp, np.random.default_rng(4))
    clear()
    # The locks melt into one hull, of which only the outside is kept.
    low = mesh_object('hair', v, f)
    m = low.modifiers.new('r', 'REMESH')
    m.mode = 'VOXEL'
    m.voxel_size = .0028 if style == 'curls' else .0016
    if style == 'curls':
        # Single curls are too much for few triangles: only tufts are left.
        m = low.modifiers.new('s', 'SMOOTH')
        m.factor, m.iterations = .5, 6
    evaluated(low)
    drop_crumbs(low, 2000)
    reduce(low, 60000)
    drop_faces(low, lambda c, n: scalp.at(c) < .0006)
    drop_crumbs(low, 200)
    whole_v, whole_f = positions(low).copy(), faces_of(low)
    reduce(low, HAIR_TRIANGLES[style])
    drop_crumbs(low, 12)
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
    reach = {'curls': .0060, 'cropped': .0030}.get(style, .0040)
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
    if style == 'curls':
        # Curls hang over their hairline at the sides.
        inside = np.maximum(inside, np.abs(np.arctan2(q[:, 0], q[:, 2] + .015)) > .8)
    colour = np.c_[swing, inside, np.zeros(n), np.ones(n)]
    across = np.arctan2(q[:, 0], q[:, 2] + .015) * .075
    place = np.c_[across, q[:, 1] - H.MIDDLE]
    _write('hair_' + style, [corners(low, dict(bones=bones, weights=share, colour=colour,
                                                  uv2=place))])
