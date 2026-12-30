# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the figure together from the neck down, as an outfield player and as
a goalkeeper. Both share one set of textures.

The textures carry no colour of a kit. `body_shape` holds the normals (red,
green) and the shade of nearby things (blue). `body_mask` says what is where:

part    red                     green                   blue
jersey  trim                    seams                   uneven wear
shorts  trim                    seams                   uneven wear
sock    trim                    seams                   uneven wear
skin    nails                   -                       redness
boot    second colour           sole and studs          laces
glove   strap and pads          latex of the palm       uneven wear
"""
import os

import numpy as np

import anatomy as A
import clothes as C
import gear as G
import glb
from bake import (carry, cloth_places, corners, in_draw_order, join, lay_out, mirrored,
                  pack, raster, reduce, shape_maps, spread, unfold, unwrap, write_webp)
from fields import bump, noise, smoothstep
from scene import (OUT, clear, drop_faces, faces_of, load, mesh_object, place, positions,
                   save)
from skinning import weights

SIZE = 2048
PARTS = ['jersey', 'collar', 'shorts', 'sock', 'skin', 'boot', 'glove', 'eye', 'lash']
PART_OF = {'jersey': 'jersey', 'jersey_long': 'jersey', 'collar': 'collar', 'shorts': 'shorts',
           'sock': 'sock', 'arm': 'skin', 'leg': 'skin', 'boot': 'boot', 'glove': 'glove'}
## Sculpted once, worn on both sides.
PAIRED = ('arm', 'leg', 'sock', 'boot', 'glove')
OUTFIELD = ('jersey', 'collar', 'shorts', 'arm', 'leg', 'sock', 'boot')
KEEPER = ('jersey_long', 'collar', 'shorts', 'glove', 'leg', 'sock', 'boot')

TRIANGLES = {'jersey': 3600, 'jersey_long': 4400, 'shorts': 2200, 'collar': 480, 'arm': 1500,
             'leg': 620, 'sock': 800, 'boot': 1250, 'glove': 1200}
ROOM = {'jersey': 1.0, 'jersey_long': .78, 'shorts': .80, 'collar': 1.1, 'arm': 1.05, 'leg': .85,
        'sock': .95, 'boot': 1.45, 'glove': .95}
REACH = {'jersey': .010, 'jersey_long': .010, 'shorts': .006, 'collar': .003, 'arm': .003,
         'leg': .004, 'sock': .004, 'boot': .0035, 'glove': .003}


def sculpt():
    """The parts that are sculpted rather than draped."""
    for name, make in (('arm', A.arm), ('leg', A.lower_leg), ('sock', G.sock), ('boot', G.boot),
                       ('glove', G.glove), ('collar', G.collar)):
        save(name, *make().mesh())


def in_place(name, v):
    """From the space a part is sculpted in to the pose the mesh is bound in."""
    return A.arm_out(v) if name in ('arm', 'glove') else v


def _trim_away(name, o):
    """Leaves out what the clothes always cover."""
    if name == 'arm':
        drop_faces(o, lambda c, n: c[:, 1] > -.115)
    elif name == 'leg':
        drop_faces(o, lambda c, n: (c[:, 1] > .815) | (c[:, 1] < .398))
    elif name == 'sock':
        drop_faces(o, lambda c, n: c[:, 1] < .058)
    elif name == 'shorts':
        drop_faces(o, lambda c, n: c[:, 1] > .955)
    elif name == 'boot':
        drop_faces(o, lambda c, n: (n[:, 1] > .8) & (c[:, 1] < .070) & (c[:, 1] > .062)
                   & (np.hypot(c[:, 0] - .0955, c[:, 2] + .012) < .030))


def _keep(name):
    """Where a part needs its triangles most."""
    if name == 'arm':
        return lambda v: np.maximum(smoothstep(A.WRIST - .02, A.KNUCKLES, v[:, 1]) * .5,
                                    .45 * bump(v[:, 1] + A.UPPER_ARM, .050))
    if name == 'glove':
        return lambda v: smoothstep(A.WRIST, A.KNUCKLES, v[:, 1]) * .4
    if name == 'boot':
        return lambda v: .6 * smoothstep(.030, .045, v[:, 1]) * (np.abs(v[:, 0] - .0985) < .022)
    if name.startswith('jersey'):
        end = C.LONG_SLEEVE if name.endswith('long') else C.SLEEVE
        return lambda v: np.maximum.reduce([
            .35 * smoothstep(1.35, 1.43, v[:, 1]), .6 * smoothstep(.850, .835, v[:, 1]),
            .6 * smoothstep(end - .05, end - .02, -A.arm_in(v)[:, 1]) * (C.armhole(v) > 0),
            .5 * bump(A.arm_in(v)[:, 1] + A.UPPER_ARM, .055) * (C.armhole(v) > 0)])
    if name == 'shorts':
        return lambda v: .7 * smoothstep(C.SHORTS_HEM + .025, C.SHORTS_HEM + .012, v[:, 1])
    if name == 'leg':
        return lambda v: .5 * bump(v[:, 1] - A.KNEE_Y, .040) * (v[:, 2] > 0)
    if name == 'sock':
        return lambda v: .8 * smoothstep(G.SOCK_TOP - .024, G.SOCK_TOP - .012, v[:, 1])
    return None


def _cuts(name):
    """Along which lines a part is cut open to lay it flat."""
    def side(q):
        return (q > 0).astype(int)

    if name.startswith('jersey'):
        return lambda c, n: np.where(C.armhole(c) > 0, 2 + side(c[:, 0]) * 2, 0) + side(c[:, 2])
    return {
        'shorts': lambda c, n: side(c[:, 0]) * 2 + side(c[:, 2] + .002),
        'collar': lambda c, n: side(n[:, 0] * c[:, 0] + n[:, 2] * (c[:, 2] - A.NECK_Z)),
        'arm': lambda c, n: side(n[:, 0] + .25 * n[:, 2] * (c[:, 1] < A.WRIST)),
        'glove': lambda c, n: side(n[:, 0] + .25 * n[:, 2] * (c[:, 1] < A.WRIST - .02)),
        'leg': lambda c, n: side(c[:, 2] + .004),
        'boot': lambda c, n: np.where((c[:, 1] < .024) & ((n[:, 1] < -.3) | (c[:, 1] < .008)), 0,
                                      1 + side(c[:, 0] - .0985)),
        'sock': lambda c, n: side(c[:, 2] + .004) + 2 * side(
            n[:, 0] * (c[:, 0] - .095) + n[:, 2] * (c[:, 2] + .004)),
    }.get(name)


def _up(name):
    if name.startswith('jersey'):
        return lambda v: np.where(C.armhole(v) > .01, A.arm_in(v)[:, 1], v[:, 1])
    return lambda v: v[:, 1] if name != 'boot' else v[:, 1] + .3 * v[:, 2]


def simple(name):
    """A part with few triangles, unwrapped. Returns (object, the place of
    each vertex where the part was cut or sculpted)."""
    if name in ('jersey', 'jersey_long', 'shorts'):
        q, rest, f = C.settled(name)
        o = mesh_object(name, q, f)
        _trim_away(name, o)
        reduce(o, TRIANGLES[name], _keep(name))
        rest = carry(o, q, f, rest)
        # Unwrap the pattern as it was cut, not the crumpled cloth.
        now = positions(o).copy()
        place(o, rest)
        unwrap(o, _cuts(name), _up(name))
        lay_out(o, lambda v: np.c_[-v[:, 0] * np.where(v[:, 2] < 0, 1, -1), v[:, 1]])
        place(o, now)
        return o, rest
    v, f, _ = load(name)
    o = mesh_object(name, v, f)
    _trim_away(name, o)
    reduce(o, TRIANGLES[name], _keep(name))
    if name not in ('boot',):
        unfold(o, v, f)
    unwrap(o, _cuts(name), _up(name))
    lay_out(o)
    return o, positions(o).copy()


# --- what is where -----------------------------------------------------------------

def _uneven(p, seed):
    """Soft blotches and a finer grain, around a half."""
    big = noise(*[p[:, i] * 11 for i in range(3)], seed)
    fine = noise(*[p[:, i] * 55 for i in range(3)], seed + 1)
    return .5 + .34 * (big - .5) + .16 * (fine - .5)


def _line(d, half=.0005, soft=.0006):
    return smoothstep(half + soft, half - soft * .5, np.abs(d))


def _within(d, soft=.0006):
    """1 where `d` is negative, with a soft edge."""
    return smoothstep(soft, -soft, d)


def paint_mask(name, p):
    """(red, green, blue) for points given where the part was cut or
    sculpted."""
    x, y, z = p.T
    ax = np.abs(x)
    red, green, blue = 0 * x, 0 * x, _uneven(p, 11)
    if name.startswith('jersey'):
        long = name == 'jersey_long'
        end = C.LONG_SLEEVE if long else C.SLEEVE
        along = -A.arm_in(p)[:, 1]
        sleeve = _within(-C.armhole(p)) * (y > .98)
        panel = C.side_line(p) - C.panel_width(p)
        panel = np.maximum(panel, (y - 1.315) * .3)
        red = np.maximum(_within(panel) * (1 - sleeve),
                         _within(end - (.043 if long else .019) - along) * sleeve)
        green = np.maximum.reduce([_line(C.armhole(p)) * (y > 1.1),
                                   _line(panel) * (1 - sleeve) * (y < 1.312),
                                   .6 * _line(y - C.HEM - .0180, .0003) * (1 - sleeve),
                                   .6 * _line(along - end + .0165, .0003) * sleeve])
    elif name == 'shorts':
        out = smoothstep(.02, .05, ax - .092)
        red = _within(np.abs(z + .002) - C.stripe_width(p)) * out
        green = np.maximum(_line(x) * (y > .78), .6 * _line(y - C.SHORTS_HEM - .017, .0003))
    elif name == 'sock':
        red = np.maximum(_within(np.abs(y - .3995) - .0050), _within(np.abs(y - .4225) - .0050))
        green = .8 * _line(y - .4085 - .0008 * np.sin(np.arctan2(x - .095, z) * 3), .0008)
    elif name == 'collar':
        red = 0 * x + 1
        green = .7 * _line(A.collar_height(y, z) - A.COLLAR + .0042, .0005)
    elif name in ('arm', 'leg'):
        blue = .5 + .5 * (_uneven(p, 23) - .5)
        if name == 'leg':
            knee = np.exp(-((x - .095) / .034) ** 2 - ((y - .492) / .038) ** 2) * (z > 0)
            blue += .30 * knee * (.7 + .6 * noise(x * 160, y * 160, z * 160, 5))
        else:
            hand = smoothstep(A.WRIST, A.KNUCKLES, y)
            blue += .16 * hand
            for at in A.FINGERS:
                q = A.finger(*at)
                for k in (1, 2, 3):
                    c = np.array(q[k][:3]) + [at[2], 0, 0]
                    blue += (.20, .20, .13)[k - 1] * np.exp(-((p - c) ** 2).sum(1) / .0065 ** 2)
                blue += .16 * np.exp(-((p - q[4][:3]) ** 2).sum(1) / .009 ** 2)
                red = np.maximum(red, _nail(p, q[3][:3], q[4][:3], at[2], [1, 0, 0]))
            red = np.maximum(red, _nail(p, A.THUMB[2][:3], A.THUMB[3][:3], .0098,
                                        [.45, -.05, .9]))
            elbow = np.exp(-((y + A.UPPER_ARM) / .030) ** 2 - ((z + .040) / .020) ** 2)
            blue += .28 * elbow
    elif name == 'boot':
        lift = G.STUD + .0060 * smoothstep(.130, .190, z) + .0015 * smoothstep(-.055, -.080, z)
        thick = .0052 + .0055 * smoothstep(.0, -.055, z) + .0030 * smoothstep(.150, .188, z)
        green = _within(y - lift - thick - .0004)
        heel = z + .046 - (y - .02) * .28
        flash = np.abs(z - .034 - (y - .03) * .95) - .0085 - .10 * np.maximum(0, y - .02)
        flash = np.maximum(flash, np.abs(np.abs(x - .0985) - .035) - .0140)
        red = np.maximum(_within(heel), _within(np.maximum(flash, y - .062)))
        blue = _within(np.min([s(x, y, z) for s in G.laces()], 0) - .0012, .0004)
    elif name == 'glove':
        t = y - A.WRIST
        strap = np.abs(t - .022) - .0165
        pad = np.maximum(np.maximum(np.abs(t + .055) - .022, np.abs(z) - .030), .005 - x)
        red = np.maximum(_within(strap), _within(pad))
        green = _within(x + .0045) * (t < .004)
    return np.stack([red, green, np.clip(blue, 0, 1)], 1)


def _nail(p, a, b, radius, up):
    a, b, up = np.array(a), np.array(b), np.array(up, float)
    along = (b - a) / np.linalg.norm(b - a)
    up -= along * (up @ along)
    up /= np.linalg.norm(up)
    side = np.cross(along, up)
    q = p - (b - along * .0005)
    d = np.sqrt((q @ side / (radius * .60)) ** 2 + (q @ along / (radius * .82)) ** 2)
    return smoothstep(1.05, .92, d) * (q @ up > radius * .35)


# --- the figure ----------------------------------------------------------------------

def build():
    clear()
    names = list(TRIANGLES)
    low, rest, high = {}, {}, {}
    for name in names:
        low[name], rest[name] = simple(name)
        print('  ', name, len(low[name].data.polygons), 'triangles', flush=True)
    pack(list(low.values()), ROOM)

    # Everything is baked where it is worn, so that a hem shades what is
    # under it.
    for name in names:
        if name in ('jersey', 'jersey_long', 'shorts'):
            v, f, _ = C.detailed(name)
        else:
            v, f, _ = load(name)
        o = high[name] = mesh_object('high_' + name, v, f)
        if name not in ('jersey', 'jersey_long', 'shorts'):
            _trim_away(name, o)
            v, f = in_place(name, positions(o)), faces_of(o)
            place(o, v)
        place(low[name], in_place(name, positions(low[name])))
        low[name].hide_render = True
        if name in PAIRED:
            other = mesh_object('other_' + name, v * [-1, 1, 1], [q[::-1] for q in f])
            high[name + ' right'] = other

    def shown(which):
        for key, o in high.items():
            o.hide_render = key.split(' ')[0] not in which

    maps = []
    # A glove is not shaded by the sleeve that ends in its cuff.
    for which, parts in ((OUTFIELD, OUTFIELD), (KEEPER, ('jersey_long',)), (('glove',),) * 2):
        shown(which)
        maps.append(shape_maps([(low[n], [high[n]]) for n in parts], SIZE, REACH))
    mask = np.zeros((SIZE, SIZE, 3), np.float32)
    covered = np.zeros((SIZE, SIZE), bool)
    own = np.zeros((SIZE, SIZE, 1), np.float32)
    for name in names:
        place_, there = raster(low[name], SIZE, rest[name])
        there &= ~covered
        mask[there] = paint_mask(name, place_[there].astype(float))
        covered |= there
        for i, late in ((1, 'jersey_long'), (2, 'glove')):
            if name == late:
                own[there] = i
    # Each part takes its place, and the rim around it, from its own pass.
    shapes = [np.dstack([n[..., :2], s[..., :1]]) for n, s in maps]
    own = spread(own, covered, 8)[..., 0]
    shape = shapes[0]
    for i in (1, 2):
        shape[own == i] = shapes[i][own == i]
    write_webp(os.path.join(OUT, 'body_shape.webp'), shape, 88)
    write_webp(os.path.join(OUT, 'body_mask.webp'), spread(mask, covered), 90)

    for figure, worn in (('player', OUTFIELD), ('keeper', KEEPER)):
        parts = []
        for name in worn:
            parts += _vertices(name, low[name], rest[name])
        channels, triangles = in_draw_order(*join(parts))
        size = glb.write(os.path.join(OUT, figure + '.glb'), figure, channels, triangles)
        print('   %s: %d vertices, %d triangles, %d KB' % (
            figure, len(channels['position']), len(triangles), size // 1024), flush=True)


def _tucked(name, p):
    """Skin under a hem is thinner than it looks, so that it does not come
    through the cloth when a joint bends."""
    if name == 'leg':
        k = 1 - .16 * smoothstep(C.SHORTS_HEM - .008, C.SHORTS_HEM + .026, p[:, 1])
        middle = np.array([A.HIP[0], 0, 0])
        p = middle + (p - middle) * np.stack([k, 1 + 0 * k, k], 1)
        # And where it goes into the sock.
        k = 1 - .12 * smoothstep(G.SOCK_TOP + .006, G.SOCK_TOP - .010, p[:, 1])
        near = np.abs(p[:, 1] - G.SOCK_TOP) < .02
        middle = np.array([p[near, 0].mean(), 0, p[near, 2].mean()])
        return middle + (p - middle) * np.stack([k, 1 + 0 * k, k], 1)
    if name == 'arm':
        q = p - A.SHOULDER
        out = A.arm_out([0, -1, 0]) - A.SHOULDER
        along = q @ out
        k = 1 - .13 * smoothstep(C.SLEEVE - .004, C.SLEEVE - .040, along)
        axis = along[:, None] * out
        return A.SHOULDER + axis + (q - axis) * k[:, None]
    return p


def _vertices(name, o, rest):
    """The vertices of one part, in the axes of the game; a part that is worn
    on both sides comes twice."""
    now = positions(o).copy()
    # Bones refer to where the cloth was cut: folds have no say in them.
    bones, share = weights(name, in_place(name, rest))
    place(o, _tucked(name, now))
    metres, turned = cloth_places(o)
    n = len(turned)
    colour = np.zeros((n, 4))
    colour[:, 0] = PARTS.index(PART_OF[name]) / 15
    colour[:, 2] = turned
    corner = np.empty(n, int)
    o.data.loops.foreach_get('vertex_index', corner)
    if name.startswith('jersey'):
        c = rest[corner].reshape(-1, 3, 3).mean(1).repeat(3, 0)
        body = C.armhole(c) <= 0
        colour[:, 1] = np.where(body, np.where(c[:, 2] > 0, .5, 1.0), 0)
    channels, triangles = corners(o, dict(bones=bones, weights=share),
                                  dict(uv2=metres, colour=colour))
    place(o, now)
    out = [(channels, triangles)]
    if name in PAIRED:
        c, t = mirrored(channels, triangles)
        swap = _other_side()
        c['bones'] = swap[c['bones']]
        out.append((c, t))
    for c, _ in out:
        for k in ('position', 'normal'):
            c[k] = A.to_game(c[k])
        c['tangent'] = np.c_[A.to_game(c['tangent'][:, :3]), c['tangent'][:, 3]]
    return out


def _other_side():
    from skinning import BONES
    return np.array([BONES.index(b[:-2] + '_R') if b.endswith('_L') else i
                     for i, b in enumerate(BONES)])
