# SPDX-License-Identifier: GPL-2.0-or-later
"""The heads of the people who watch: the faces and hair styles of the players,
other hair and hats on top, seen from far enough to need only a few dozen
triangles."""
import json
import os
import struct

import bpy
import numpy as np

import frame as K
from clothes import bell, folds, near_surface, rough
from fields import F32, Field, capsule, ellipsoid, smoothstep
from shell import Solid

PLAYERS = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(
    __file__)))), 'godot', 'art', 'models', 'players')
TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def read_glb(name, shape=None):
    """The channels of the one mesh in a file of the players, in our axes, with
    its shapes at the strengths that `shape` names."""
    with open(os.path.join(PLAYERS, name + '.glb'), 'rb') as f:
        data = f.read()
    size = struct.unpack('<I', data[12:16])[0]
    j, blob = json.loads(data[20:20 + size]), data[28 + size:]

    def numbers(a, count, component, width):
        kind = np.dtype(TYPES[component])
        view = j['bufferViews'][a['bufferView']]
        q = np.frombuffer(blob, kind, count * width,
                          view.get('byteOffset', 0) + a.get('byteOffset', 0))
        return q.reshape(-1, width)

    def read(i):
        a = j['accessors'][i]
        width = WIDTH[a['type']]
        if 'sparse' in a:
            few = a['sparse']
            q = np.zeros((a['count'], width))
            where = numbers(few['indices'], few['count'], few['indices']['componentType'], 1)
            q[where[:, 0]] = numbers(few['values'], few['count'], a['componentType'], width)
            return q
        q = numbers(a, a['count'], a['componentType'], width).astype(float)
        return q / np.iinfo(TYPES[a['componentType']]).max if a.get('normalized') else q

    mesh = j['meshes'][0]
    p = mesh['primitives'][0]
    out = {k: read(i) for k, i in p['attributes'].items()}
    shapes = dict(zip(mesh.get('extras', {}).get('targetNames', []), p.get('targets', [])))
    for name, strength in (shape or {}).items():
        out['POSITION'] += strength * read(shapes[name]['POSITION'])
    turned = np.array([-1.0, 1, -1])
    out['POSITION'] = out['POSITION'] * turned
    out['NORMAL'] = out['NORMAL'] * turned
    return out, read(p['indices']).astype(int).reshape(-1, 3)


def picture(name):
    """A picture of the players, first row at the top."""
    i = bpy.data.images.load(os.path.join(PLAYERS, name + '.webp'))
    i.colorspace_settings.name = 'Non-Color'
    i.alpha_mode = 'CHANNEL_PACKED'
    a = np.empty(i.size[0] * i.size[1] * 4, np.float32)
    i.pixels.foreach_get(a)
    return a.reshape(i.size[1], i.size[0], 4)[::-1]


def look_up(a, uv):
    h, w = a.shape[:2]
    x, y = np.clip(uv[:, 0] * w - .5, 0, w - 1.01), np.clip(uv[:, 1] * h - .5, 0, h - 1.01)
    i, j = x.astype(int), y.astype(int)
    u, v = (x - i)[:, None], (y - j)[:, None]
    return ((a[j, i] * (1 - u) + a[j, i + 1] * u) * (1 - v)
            + (a[j + 1, i] * (1 - u) + a[j + 1, i + 1] * u) * v)


## Where things are on the head of a player, in metres above the floor.
CHIN, MOUTH, EYES, BROW, TOP = 1.553, 1.600, 1.668, 1.690, 1.789
LASH, EYE = 8, 7
IRIS = .0059


class Source:
    """A surface with a colour: who hits it asks for its paint."""

    def __init__(self, v, t, paint):
        self.v, self.t, self.paint = v, t, paint


## The faces in the crowd: the head of the players with some of its traits (see
## blender/players/traits.py), how thick the brows are, and how much beard there
## is above the lip, on the chin and at the sides.
SOFT = dict(jaw_wide=-1.3, jaw_low=1.0, chin_wide=-1.2, brow_ridge=-1.4, brow_high=1.1, throat=-1.2,
            neck_wide=-1.4, nose_wide=-1.0, nose_bridge=-1.0, nose_out=-.7, eye_size=1.1,
            eye_open=.8, chin_long=-.6)
FACES = {
    'young': (dict(face_long=-.5, chin_long=-.5, jaw_wide=-.8, cheeks=-.4, nose_up=.8, ear_size=.8,
                   brow_ridge=-.5), .5, (0, 0, 0)),
    'bearded': (dict(head_wide=.6, jaw_wide=1.0, nose_wide=1.1, lip_lower=.8, brow_ridge=.6,
                     beard=1.0), 1.0, (1, 1, 1)),
    'old': (dict(old=1.0, chin_long=.8, nose_hump=1.0, nose_out=.8, nose_up=-.8, cheekbones=.8,
                 cheeks=-.8, lip_upper=-.7), 1.0, (0, 0, 0)),
    'round': (dict(SOFT, cheeks=1.2, face_long=-.8, nose_up=.9, lip_lower=.6), .3, (0, 0, 0)),
    'slim': (dict(SOFT, cheekbones=1.2, cheeks=-.8, face_long=.4, lip_upper=.9, lip_lower=1.0,
                  eye_tilt=1.0), .3, (0, 0, 0)),
}


def face(name):
    """One of the faces with skin, brows, beard and eyes."""
    shape, brows, beard = FACES[name]
    c, t = read_glb('head', shape)
    kind = np.round(c['COLOR_0'][:, 0] * 15).astype(int)
    look, hairs, areas = (picture('head_' + k) for k in ('skin', 'hairs', 'areas'))
    uv, eye = c['TEXCOORD_0'], c['TEXCOORD_1']

    def paint(i, k):
        """Colours at triangles `i`, whose corners count as `k` says."""
        def at(a):
            return (a[t[i]] * k[..., None]).sum(1)
        where = at(uv)
        tint, hair_, area = (look_up(a, where) for a in (look, hairs, areas))
        edge = .93 - .43 * brows
        cover = np.maximum(hair_[:, 0] * smoothstep(edge - .05, edge + .09, area[:, 3]),
                           np.clip(area[:, :3] @ np.array(beard, float), 0, 1))
        skin = tint[:, :3] ** 2.2 * 1.25
        # Seen from further away, brows, lips and lids need a little help.
        out = np.c_[skin * (1 - cover[:, None]) + .62 * cover[:, None], 1 - cover]
        which = kind[t[i, 0]]
        r = np.linalg.norm(at(eye), axis=1)
        e = which == EYE
        dark = smoothstep(IRIS + .0008, IRIS - .0004, r)[:, None]
        # What is painted here is seen through the colour of the skin.
        white = np.array([.88, 1.36, 1.55])
        out[e, :3] = (white * (1 - dark) + .10 * dark)[e]
        out[e, 3] = 1
        out[which == LASH] = [.14, .10, .09, 1]
        return out

    return Source(c['POSITION'], t, paint)


def hair(name):
    c, t = read_glb('hair_' + name)
    look = picture('hair_' + name)
    uv = c['TEXCOORD_0']
    inside = (c['COLOR_0'][:, 1] - .5) * .04
    t = t[inside[t].mean(1) > .0022]

    def paint(i, k):
        a = look_up(look, (uv[t[i]] * k[..., None]).sum(1))
        light = (a[:, 2] * 1.7) ** 2
        return np.c_[np.repeat(np.clip(light, .1, 1.45)[:, None], 3, 1), np.zeros(len(i))]

    return Source(c['POSITION'], t, paint)


def sculpted(g, colour):
    """A sculpted surface whose paint is a function of the place."""
    v, f = g.mesh()
    s = Solid(v, f)

    def paint(i, k):
        p = (v[s.t[i]] * k[..., None]).sum(1)
        n = (s.n[s.t[i]] * k[..., None]).sum(1)
        return colour(p, n)

    return Source(v, s.t, paint)


def long_hair():
    """Hair down to the shoulders, parted on one side."""
    g = Field([-.17, 1.40, -.20], [.17, 1.84, .14], .0022)
    g.add(ellipsoid([0, 1.705, -.012], [.101, .110, .126]), 0, .05)
    for s in (1, -1):
        g.add(capsule([s * .066, 1.70, -.020], [s * .080, 1.50, .000], .046, .036), .05, .05)
        g.add(capsule([s * .080, 1.50, .000], [s * .078, 1.435, .022], .036, .022), .03, .05)
        g.add(capsule([s * .040, 1.68, -.070], [s * .046, 1.46, -.066], .056, .046), .05, .05)
    g.add(capsule([0, 1.68, -.075], [0, 1.46, -.076], .056, .046), .05, .05)
    g.soften(4)

    # The face looks out between the two sides.
    def open_(x, y, z):
        part = x - .022
        line = 1.742 - np.abs(part) * .42
        wide = .058 - .16 * np.maximum(0, y - 1.68) - .10 * np.maximum(0, 1.60 - y)
        return np.maximum(np.maximum(np.abs(x) - wide, y - line), .012 - z)

    g.cut(open_, .018)
    g.add(ellipsoid([0, 1.70, -.018], [.086, .095, .108]), .004, .03)

    def lock(q):
        x, y, z = q.T
        a = np.arctan2(x, z + .02)
        bend = .5 * np.sin(y * 24 + 2.5 * rough(q, .1, 3))
        top = smoothstep(1.70, 1.77, y)
        # On top the hair runs away from the parting.
        lie = (1 - top) * (a * 7.5 + bend) + top * (z * 62 + bend)
        big = np.abs(np.sin(lie + 1.4 * rough(q * [1, .25, 1], .035, 5))) ** .7 - .6
        fine = np.abs(np.sin(lie * 3.1 + 2.0 * rough(q * [1, .25, 1], .02, 6))) - .6
        part = -.0060 * bell(x - .022, .0045) * smoothstep(1.735, 1.755, y) * (z > -.07)
        return .0075 * big + .0030 * fine + part

    near_surface(g, lock, .015)

    def colour(p, n):
        x, y, z = p.T
        a = np.arctan2(x, z + .02)
        light = .92 + .42 * (rough(np.c_[a * .5, y * .16, 0 * y], .035, 8) - .5)
        light *= 1 - .45 * bell(x - .022, .004) * (y > 1.745) * (z > -.07)
        light *= .80 + .30 * smoothstep(1.76, 1.48, y)
        return np.c_[np.repeat(light[:, None], 3, 1), np.zeros(len(p))]

    return sculpted(g, colour)


def woolly_hat():
    """A knitted hat with a turned-up brim and a bobble."""
    g = Field([-.14, 1.66, -.17], [.14, 1.93, .14], .0022)
    g.add(ellipsoid([0, 1.732, -.012], [.101, .130, .125]), 0, .05)
    g.cut(lambda x, y, z: y - (1.722 - .10 * (z + .012) * -.55), .004)
    g.soften(2)

    def band(q):
        return q[:, 1] - 1.722 - .055 * (q[:, 2] + .012)

    def knit(q):
        up = band(q)
        a = np.arctan2(q[:, 0], q[:, 2] + .012)
        ribs = np.abs(np.sin(a * 17)) - .5
        slack = folds(up * 1.0, a, q, .040, .4, 6, across=.1) * smoothstep(.05, .09, up)
        return .0075 * smoothstep(.046, .040, up) + .0022 * ribs + .0055 * slack

    near_surface(g, knit, .02)
    bobble = [0, 1.886, -.020]
    g.add(ellipsoid(bobble, [.034, .032, .034]), .004, .03)

    def tuft(q):
        r = np.linalg.norm(q - bobble, axis=1)
        return .008 * (rough(q, .009, 2) - .5) * (r < .05)

    near_surface(g, tuft, .02)

    def colour(p, n):
        up = band(p)
        light = .94 + .22 * (rough(p, .012, 4) - .5)
        own = np.ones(len(p))
        light_band = np.maximum(smoothstep(.046, .042, up) * 0,
                                smoothstep(.070, .073, up) * smoothstep(.095, .092, up))
        ball = np.linalg.norm(p - bobble, axis=1) < .040
        pale = np.maximum(light_band, ball)
        rgb = np.repeat(light[:, None], 3, 1)
        rgb = np.where(pale[:, None] > .5, light[:, None] * [.86, .84, .79], rgb)
        own = np.where(pale > .5, 0, own)
        return np.c_[rgb, own]

    return sculpted(g, colour), bobble


def flat_cap():
    """A flat cap of tweed with a short peak."""
    g = Field([-.15, 1.66, -.17], [.15, 1.84, .21], .0022)
    g.add(ellipsoid([0, 1.733, .002], [.113, .062, .139]), 0, .05)
    g.add(ellipsoid([0, 1.752, .040], [.100, .040, .100]), .04, .05)
    g.cut(lambda x, y, z: y - (1.724 - .06 * z), .004)
    g.add(ellipsoid([0, 1.716, .118], [.078, .012, .060], K.pitch(.20)), .006, .03)
    g.soften(2)

    def seams(q):
        x, y, z = q.T
        a = np.arctan2(x, z)
        on = smoothstep(1.745, 1.76, y)
        out = -.0025 * (bell(x, .0025) + bell(np.abs(x) - .055, .0025)) * on
        out += .0045 * folds(z, 0 * a, q, .07, 0, 9) * on
        return out - .0035 * bell(y - 1.728 + .06 * (z - .02), .004) * (z > .06)

    near_surface(g, seams, .015)

    def colour(p, n):
        check = .5 + .25 * np.sign(np.sin(p[:, 0] * 260)) + .25 * np.sign(np.sin(p[:, 2] * 260))
        light = .86 + .16 * check + .20 * (rough(p, .010, 7) - .5)
        return np.c_[np.repeat(light[:, None], 3, 1), np.ones(len(p))]

    return sculpted(g, colour)


class Many:
    """Several surfaces as one: a `Solid` to lay triangles on, and the paint
    of whatever is hit."""

    def __init__(self, sources):
        self.sources = sources
        v, t, start = [], [], 0
        self.first = [0]
        for s in sources:
            v.append(s.v)
            t.append(s.t + start)
            start += len(s.v)
            self.first.append(self.first[-1] + len(s.t))
        self.solid = Solid(np.concatenate(v), np.concatenate(t))

    def paint(self, i, p):
        k = self.solid.share(i, p)
        out = np.zeros((len(i), 4))
        for n, s in enumerate(self.sources):
            m = (i >= self.first[n]) & (i < self.first[n + 1])
            if m.any():
                out[m] = s.paint(i[m] - self.first[n], k[m])
        return out
