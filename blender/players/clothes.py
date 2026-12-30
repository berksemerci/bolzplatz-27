# SPDX-License-Identifier: GPL-2.0-or-later
"""The jersey and the shorts. They are cut as loose shells around the body
and settled on it by Blender's cloth simulation, which makes their folds; the
seams and hems are embossed afterwards.

Every point of a garment keeps two places: `rest`, where it was cut, and
where it came to lie. The rest place is what seams, stripes and bones refer
to, because it is smooth and even on both sides.
"""
import bmesh
import bpy
import numpy as np

import anatomy as A
from fields import Field, bump, capsule, ellipsoid, smoothstep
from scene import faces_of, load, mesh_object, place, positions, save, subdivide

HEM = .825
SHORTS_TOP, SHORTS_HEM = 1.005, .598
SLEEVE, LONG_SLEEVE = .218, .522
## How the cloth of the shirt behaves: how much wider than the body it is cut,
## how it holds out against being bent, and its mass.
CLOTH = dict(slack=.012, stiffness=30, mass=.25)
## How much room there is below the chest, in metres on every side.
EASE = .007


def _rod(g, a, b, r0, r1, k):
    g.add(capsule(a, b, r0, r1), k, .03)


def _jersey_shape(cell, long):
    g = Field([0, .74, -.24], [.70, 1.56, .24], cell, True)

    def lump(c, r, k):
        g.add(ellipsoid(c, r), k, .03)

    _rod(g, [.052, .70, -.006], [.047, 1.02, -.004], .152, .138, 0)
    lump([0, 1.09, .000], [.166, .20, .122], .06)
    lump([0, 1.270, -.002], [.180, .195, .130], .06)
    lump([.066, 1.31, .054], [.094, .080, .064], .05)
    _rod(g, [0, 1.418, -.022], [.134, 1.390, -.014], .068, .060, .05)
    _rod(g, [.03, 1.482, -.038], [.138, 1.434, -.022], .040, .037, .040)
    _rod(g, [0, 1.42, -.030], [0, 1.68, -.022], .074, .074, .03)

    def sleeve(a, b, r0, r1, k):
        _rod(g, A.arm_out([0, -a, 0]), A.arm_out([0, -b, 0]), r0, r1, k)

    if long:
        sleeve(0, A.UPPER_ARM, .0660, .0580, .045)
        sleeve(A.UPPER_ARM, .58, .0580, .0340, .02)
    else:
        sleeve(0, .33, .0660, .0730, .045)
    _, y, _ = g.grid()
    g.d -= (EASE * smoothstep(1.41, 1.25, y)).astype(g.d.dtype)
    return g


def _shorts_shape(cell):
    g = Field([0, .50, -.22], [.32, 1.08, .22], cell, True)

    def lump(c, r, k):
        g.add(ellipsoid(c, r), k, .03)

    _rod(g, [.040, .95, -.004], [.036, 1.12, -.004], .112, .105, 0)
    lump([0, .945, -.004], [.170, .110, .118], .03)
    lump([.066, .900, -.050], [.094, .100, .090], .035)
    # The legs are cut apart from below the crotch.
    lump([0, .850, -.006], [.060, .078, .084], .03)
    _rod(g, [.101, .90, .000], [.119, .50, .006], .0935, .1105, .008)
    return g


def _cut(name, g, unwanted, planes):
    """The surface of a field as an open shell. `planes` are functions that
    give the distance to a cut and its direction; the raw edges are laid flat
    on them."""
    v, f = g.mesh()
    f = f[~unwanted(v[f].mean(1))]
    used = np.unique(f)
    index = np.full(len(v), -1)
    index[used] = np.arange(len(used))
    o = mesh_object(name, v[used], index[f])
    b = bmesh.new()
    b.from_mesh(o.data)
    edge = [q.index for q in b.verts if q.is_boundary]
    b.free()
    q = positions(o)
    e = q[edge]
    d = np.stack([distance(e) for distance, _ in planes], 1)
    nearest = np.abs(d).argmin(1)
    for k, (_, direction) in enumerate(planes):
        m = nearest == k
        e[m] -= direction(e[m]) * d[m, k][:, None]
    q[edge] = e
    place(o, q)
    return o


def _level(y):
    return (lambda q: q[:, 1] - y, lambda q: np.tile([0, 1., 0], (len(q), 1)))


def _drape(o, held, frames, slack, stiffness, mass):
    """Lets a shell fall on the body. `held` says for each point how firmly
    it is kept in place (0 to 1), `slack` how much wider than the body the
    cloth is cut: the folds come from it."""
    rest = positions(o)
    group = o.vertex_groups.new(name='held')
    for i, w in enumerate(held(rest)):
        if w > 0:
            group.add([i], float(w), 'REPLACE')
    m = o.modifiers.new('cloth', 'CLOTH')
    c, k = m.settings, m.collision_settings
    c.quality = 7
    c.mass = mass
    c.tension_stiffness = c.compression_stiffness = 20
    c.shear_stiffness = 8
    c.bending_stiffness = stiffness
    c.tension_damping = c.compression_damping = 10
    c.bending_damping = 0.6
    c.air_damping = 2.0
    c.vertex_group_mass = 'held'
    c.pin_stiffness = 1
    c.shrink_min = c.shrink_max = -slack
    k.distance_min = 0.003
    k.use_self_collision = True
    k.self_distance_min = 0.0028
    k.collision_quality = 3
    m.point_cache.frame_end = frames
    s = bpy.context.scene
    s.frame_end = frames
    s.gravity = (0, -9.81, 0)
    for i in range(1, frames + 1):
        s.frame_set(i)
    d = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    q = np.empty(len(d.vertices) * 3)
    d.vertices.foreach_get('co', q)
    o.modifiers.clear()
    o.vertex_groups.clear()
    return rest, q.reshape(-1, 3)


def _body(over_shorts):
    # A coarse body is enough to lie on, and much faster.
    g = A.body(.0065)
    if over_shorts:
        g.add(ellipsoid([0, .935, -.004], [.170, .105, .120]), .02, .02)
        g.add(ellipsoid([.066, .895, -.050], [.092, .100, .090]), .03, .02)
        g.add(capsule([.094, .92, 0], [.100, .60, .002], .099, .108), .03, .02)
    o = mesh_object('body', *g.mesh())
    o.modifiers.new('c', 'COLLISION')
    o.collision.thickness_outer = 0.003
    o.collision.cloth_friction = 3
    return o


def drape_jersey(long, cell=.0085, frames=60):
    _body(True)
    end = LONG_SLEEVE if long else SLEEVE

    def past_sleeve(q):
        past = -A.arm_in(q)[:, 1] - end
        return np.where(np.abs(q[:, 0]) > .235, past, -1.0)

    def along_arm(q):
        d = np.tile(A.arm_out([0, -1, 0]) - A.SHOULDER, (len(q), 1))
        d[:, 0] *= np.sign(q[:, 0])
        return d

    def above_neck(q):
        # The neckline is lower in front, like the collar that is sewn to it.
        return (A.collar_height(q[:, 1], q[:, 2]) - A.COLLAR) / np.hypot(1, A.LEAN)

    def around_neck(q):
        return np.hypot(q[:, 0], q[:, 2] - A.NECK_Z)

    o = _cut('jersey', _jersey_shape(cell, long),
             lambda q: (q[:, 1] < HEM) | (past_sleeve(q) > 0)
             | ((above_neck(q) > 0) & (around_neck(q) < .105)),
             [_level(HEM), (past_sleeve, along_arm),
              (lambda q: np.where(around_neck(q) < .12, above_neck(q), 1),
               lambda q: np.tile(np.array([0, 1, A.LEAN]) / np.hypot(1, A.LEAN), (len(q), 1)))])

    def held(q):
        neck = smoothstep(-.022, -.008, above_neck(q)) * (around_neck(q) < .105)
        return np.maximum(neck, smoothstep(-.045, -.015, past_sleeve(q)) if long else 0)

    rest, now = _drape(o, held, frames, **CLOTH)
    save('jersey_long' if long else 'jersey', now, faces_of(o), rest=rest)


def drape_shorts(cell=.0080, frames=50):
    _body(False)
    o = _cut('shorts', _shorts_shape(cell),
             lambda q: (q[:, 1] < SHORTS_HEM) | (q[:, 1] > SHORTS_TOP),
             [_level(SHORTS_HEM), _level(SHORTS_TOP)])
    rest, now = _drape(o, lambda q: smoothstep(.975, .995, q[:, 1]), frames, .022, 18, .28)
    save('shorts', now, faces_of(o), rest=rest)


# --- where the seams and stripes are -------------------------------------------

def side_line(rest):
    """Distance from the line down the side of the body, front to back."""
    y, z = rest[:, 1], rest[:, 2]
    return np.abs(z + .004)


def armhole(rest):
    """Positive on the sleeve, negative on the body of the shirt, in metres
    from the seam that joins them."""
    ax, y = np.abs(rest[:, 0]), rest[:, 1]
    return ax - (.170 + (1.44 - y) * .085)


def jersey_relief(rest, long):
    """How far seams and hems stand out of the cloth."""
    x, y, z = rest.T
    ax = np.abs(x)
    a = A.arm_in(rest)
    along = -a[:, 1]
    seam = armhole(rest)
    on_arm = smoothstep(-.002, .002, seam) * (along > -.05)
    d = 0 * x
    d -= .0010 * bump(seam, .0015) * (y > 1.15)
    d += .0006 * bump(np.abs(seam) - .0045, .0011) * (y > 1.15)
    # The hem: turned over and stitched twice.
    d += .0007 * smoothstep(HEM + .0215, HEM + .0205, y) * (1 - on_arm)
    for line in (.0180, .0215):
        d -= .0008 * bump(y - HEM - line, .0008) * (1 - on_arm)
    end = LONG_SLEEVE if long else SLEEVE
    if long:
        d += .0008 * smoothstep(end - .044, end - .043, along) * on_arm
    else:
        d += .0008 * smoothstep(end - .0195, end - .0185, along) * on_arm
        d -= .0008 * bump(along - end + .0165, .0008) * on_arm
    # The seams of the side panel.
    panel = side_line(rest) - panel_width(rest)
    d += .0009 * bump(panel, .0018) * (1 - on_arm)
    return d


def panel_width(rest):
    """Half the width of the panel under the arm: a slim wedge that opens
    towards the hem."""
    y = rest[:, 1]
    return .022 + .026 * smoothstep(1.10, .82, y) + .012 * smoothstep(1.20, 1.36, y)


def shorts_relief(rest):
    x, y, z = rest.T
    out = smoothstep(.02, .05, np.abs(x) - .092)
    d = .0007 * smoothstep(SHORTS_HEM + .0205, SHORTS_HEM + .0195, y)
    for line in (.0170, .0205):
        d -= .0008 * bump(y - SHORTS_HEM - line, .0008)
    d -= .0010 * bump(x, .0014) * (y > .78)
    d += .0009 * bump(np.abs(z + .002) - stripe_width(rest), .0016) * out
    d -= .0010 * bump(z + .002, .0014) * smoothstep(-.02, -.05, np.abs(x) - .092)
    return d


def stripe_width(rest):
    """Half the width of the stripe down the side of the shorts."""
    return .011 + .016 * smoothstep(.80, SHORTS_HEM, rest[:, 1])


def hem(name, rest):
    """How near a point is to a hem: 1 on it, 0 a hand's breadth away."""
    if name == 'shorts':
        return smoothstep(SHORTS_HEM + .060, SHORTS_HEM + .010, rest[:, 1])
    end = LONG_SLEEVE if name == 'jersey_long' else SLEEVE
    along = -A.arm_in(rest)[:, 1]
    sleeve = smoothstep(end - .060, end - .012, along) * (armhole(rest) > 0)
    return np.maximum(sleeve, .8 * smoothstep(HEM + .050, HEM + .008, rest[:, 1]))


def settled(name, rounds=4):
    """What the simulation left: (vertices, rest places, faces). The finest
    wrinkles are smoothed away and the large folds kept."""
    q, f, d = load(name)
    rest = d['rest']
    move = q - rest
    edges = np.concatenate([np.array([(p[i], p[(i + 1) % len(p)]) for i in range(len(p))])
                            for p in f])
    a, b = edges.T
    n = np.bincount(a, minlength=len(q)) + np.bincount(b, minlength=len(q))
    low = move.copy()
    for step in range(rounds):
        low = .35 * low + .65 * np.stack(
            [(np.bincount(a, low[b, i], len(q)) + np.bincount(b, low[a, i], len(q))) / n
             for i in range(3)], 1)
    # A hem is sewn double: it runs evenly where the cloth above it creases.
    even = low.copy()
    for step in range(24):
        even = .5 * even + .5 * np.stack(
            [(np.bincount(a, even[b, i], len(q)) + np.bincount(b, even[a, i], len(q))) / n
             for i in range(3)], 1)
    low += (even - low) * hem(name, rest)[:, None]
    q = rest + low
    if name.startswith('jersey'):
        # The neck goes under the collar.
        r = np.hypot(q[:, 0], q[:, 2] - A.NECK_Z)
        up = smoothstep(-.026, -.003, A.collar_height(rest[:, 1], rest[:, 2]) - A.COLLAR)
        m = 1 + up * (r < .13) * (.0735 / np.maximum(r, .05) - 1)
        q[:, 0] *= m
        q[:, 2] = A.NECK_Z + (q[:, 2] - A.NECK_Z) * m
        if name == 'jersey_long':
            # The end of the sleeve fits into the cuff of the glove.
            a = A.arm_in(q)
            along = -A.arm_in(rest)[:, 1]
            r = np.hypot(a[:, 0], a[:, 2])
            up = (smoothstep(LONG_SLEEVE - .050, LONG_SLEEVE - .015, along)
                  * (armhole(rest) > 0))
            m = 1 + up * (np.minimum(r, .0310) / np.maximum(r, .001) - 1)
            side = np.where(q[:, 0] < 0, -1.0, 1.0)
            q = A.arm_out(a * np.stack([m, 0 * m + 1, m], 1))
            q[:, 0] *= side
    else:
        # The waistband hides under the shirt.
        k = .14 * smoothstep(.865, .905, rest[:, 1])
        q[:, 0] *= 1 - k
        q[:, 2] = -.004 + (q[:, 2] + .004) * (1 - k)
    return q, rest, f


def detailed(name):
    """The garment in full detail: (vertices, faces, rest places)."""
    q, rest, f = settled(name)
    fine, normals, g = subdivide(q, f, 2)
    r, _, _ = subdivide(rest, f, 2)
    if name == 'shorts':
        relief = shorts_relief(r)
    else:
        relief = jersey_relief(r, name == 'jersey_long')
    return fine + normals * relief[:, None], g, r
