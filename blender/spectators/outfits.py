# SPDX-License-Identifier: GPL-2.0-or-later
"""Who comes to watch: six bodies in their clothes, six heads and a scarf.
Any head goes on any body; colours and sizes come from the game.

Every one of them is a list of `Shell`s that share one square of the pictures.
"""
import numpy as np

import clothes as C
import frame as K
import heads as H
from shell import Shell, Solid, mirror

## What a strip of triangles is: the game picks its colour by this number.
TOP, BOTTOM, SHOE, SKIN, HEAD, HAT, SCARF = range(7)

Z, X = np.array([0, 0, 1.0]), np.array([1.0, 0, 0])


def turn(n, first=0.0):
    """`n` even steps all around, from the back over the left side."""
    return [np.pi * (2 * k / n - 1) + first for k in range(n + 1)]


## Slices of a torso: height, half as wide, half as deep, how far forward, how
## square. The first is the hem.
MAN = [(.850, .168, .122, -.006, 2.4), (.930, .172, .128, -.006, 2.4), (1.03, .166, .124, .002, 2.3),
       (1.12, .166, .124, .006, 2.3), (1.24, .176, .130, .004, 2.4), (1.32, .176, .122, -.002, 2.5),
       (1.40, .110, .085, -.012, 2.2)]
STOUT = [(.850, .186, .140, .000, 2.3), (.930, .196, .152, .010, 2.3), (1.03, .200, .166, .024, 2.2),
         (1.12, .194, .160, .022, 2.2), (1.24, .186, .142, .008, 2.3), (1.32, .180, .126, -.002, 2.5),
         (1.40, .112, .086, -.012, 2.2)]
COAT = [(.780, .196, .148, .012, 2.3), (.880, .190, .142, .002, 2.3), (1.03, .180, .138, .002, 2.3),
        (1.12, .180, .138, .004, 2.3), (1.24, .186, .140, .004, 2.4), (1.32, .180, .130, -.002, 2.5),
        (1.40, .116, .090, -.012, 2.2)]
WOMAN = [(.860, .164, .122, -.006, 2.3), (.930, .166, .124, -.008, 2.3), (1.03, .146, .110, -.002, 2.2),
         (1.12, .142, .108, .002, 2.2), (1.24, .158, .132, .014, 2.2), (1.32, .158, .114, .000, 2.4),
         (1.40, .098, .080, -.012, 2.2)]
OLDER = [(.855, .176, .130, -.004, 2.3), (.930, .178, .134, .000, 2.3), (1.03, .168, .130, .008, 2.2),
         (1.12, .164, .130, .010, 2.2), (1.24, .170, .140, .014, 2.2), (1.32, .162, .118, .000, 2.4),
         (1.40, .102, .082, -.014, 2.2)]
SMALL = [(.585, .134, .108, -.002, 2.3), (.660, .136, .110, .000, 2.3), (.735, .132, .106, .006, 2.2),
         (.800, .130, .102, .006, 2.2), (.880, .130, .100, .002, 2.3), (.935, .126, .092, -.004, 2.4),
         (.990, .080, .066, -.010, 2.2)]

BODIES = [
    dict(name='jacket', top='jacket', sleeve='jacket', rows=MAN, legs='jeans', shoe='trainer'),
    dict(name='jumper', top='knit', sleeve='knit', rows=STOUT, legs='chinos', shoe='trainer'),
    dict(name='puffer', top='puffer', sleeve='puffer', rows=COAT, legs='jeans', shoe='boot',
         thick=(.072, .062, .046)),
    dict(name='pullover', top='knit', sleeve='knit', rows=WOMAN, legs='jeans', shoe='trainer',
         thick=(.054, .045, .033), leg=(.086, .058, .044)),
    dict(name='skirt', top='cardigan', sleeve='cardigan', rows=OLDER, legs=None, shoe='boot',
         thick=(.058, .049, .036)),
    dict(name='child', top='hoodie', sleeve='hoodie', rows=SMALL, legs='jeans', shoe='trainer',
         thick=(.052, .043, .032), leg=(.070, .052, .044), child=True),
]


def body(plan, seed):
    """(strips, surfaces that shade them) of one outfit. A surface is a
    Solid with its paint; those worn on both sides come once."""
    child = plan.get('child', False)
    f = K.CHILD if child else K.ADULT
    size = .74 if child else 1.0
    thick = plan.get('thick', (.062, .052, .036))
    around = plan.get('leg', (.088, .064, .054))
    solids = {}
    solids['torso'] = C.torso(plan['top'], plan['rows'], f, seed,
                              .046 if child else .064 if plan['top'] == 'puffer' else .058)
    solids['sleeve'] = C.sleeve(plan['sleeve'], f, seed + 11, thick)
    solids['hand'] = C.hand(f, size)
    solids['shoe'] = C.shoe(plan['shoe'], f, size)
    shells = []

    rows = plan['rows']
    hem, neck = rows[0][0], f.neck[1]
    long = hem < f.hip[1] - .10

    def low(p):
        """The hem goes with the hips, a long one also with the thighs."""
        if not long:
            return [('PELVIS', 1)]
        k = C.smoothstep(-.06, .08, p[2]) * .8
        return [('THIGH_L' if p[0] > 0 else 'THIGH_R', k), ('PELVIS', 1 - k)]

    waist = f.chest[1] - .06 * size
    chest = f.shoulder[1] - .120 * size
    levels = [(hem + .004, 0, low), (waist, .30, [('PELVIS', .5), ('CHEST', .5)]),
              (chest, .62, [('CHEST', 1)]), (f.shoulder[1] + .004, .86, [('CHEST', 1)]),
              (neck - .022 * size, 1, [('CHEST', 1)])]
    s = Shell('torso', TOP, solids['torso'][0], (.004, .556, .992, .440))
    rings = []
    for n, (y, v, w) in enumerate(levels):
        rings.append(s.ring([0, y, -.002], Z * .72, X, turn(8, np.pi / 8), v, w,
                            1.03 if n < 3 else 1.0))
    for a, b in zip(rings, rings[1:]):
        s.join(a, b)
    shells.append((s.finish(), 'torso'))

    # Arms with four sides, which is enough for something so thin.
    at, elbow, wrist = f.at('ARM_L'), f.at('FOREARM_L'), f.at('HAND_L')
    d, e = K.unit(elbow - at), K.unit(wrist - elbow)
    around4 = turn(4, np.pi / 4)

    def square(axis):
        front = K.unit(np.array([0, .4, 1]) - axis * np.dot([0, .4, 1], axis))
        return front, np.cross(axis, front)

    s = Shell('sleeve', TOP, solids['sleeve'][0], (.352, .004, .255, .545))
    a = s.ring(at + d * .045 * size, *square(d), around4, .10, [('ARM_L', 1)], 1.10)
    # The top of the shoulder is a point inside the body.
    up = at + np.array([-.030, .034, 0]) * size
    tips = [s.point(up, [(k + .5) / 4, 0], [('CHEST', .6), ('ARM_L', .4)]) for k in range(4)]
    for k in range(4):
        s.t.append([a[k], a[k + 1], tips[k]])
    b = s.ring(elbow, *square(K.unit(d + e)), around4, .53, [('ARM_L', .5), ('FOREARM_L', .5)], 1.14)
    c = s.ring(wrist - e * .004, *square(e), around4, 1, [('FOREARM_L', 1)], 1.12)
    s.join(a, b)
    s.join(b, c)
    shells.append((s.finish(), 'sleeve'))
    s = Shell('hand', SKIN, solids['hand'][0], (.616, .004, .18, .26))
    k = f.bind['HAND_L'][0]
    down, front, side = -k[:, 1], k[:, 2], k[:, 0]
    a = s.ring(wrist - e * .020 * size, front, side, around4, 0, [('FOREARM_L', 1)], 1.08)
    b = s.ring(wrist + (down * .085 + front * .008) * size, front, side, around4, .5,
               [('HAND_L', 1)], 1.10)
    tip = wrist + (down * .160 - side * .012 + front * .006) * size
    c = [s.point(tip + (front * z + side * x) * size, [q / 4, 1], [('HAND_L', 1)])
         for q, (z, x) in enumerate([(-.026, .006), (.026, .006), (.026, -.006), (-.026, -.006),
                                     (-.026, .006)])]
    # Flat at the tips of the fingers: two of the four sides.
    s.join(a, b)
    s.quad(b[0], b[1], c[1], c[0])
    s.quad(b[2], b[3], c[3], c[2])
    s.t += [[b[1], b[2], c[1]], [b[3], b[4], c[3]]]
    s.v[c[2]], s.v[c[3]] = s.v[c[1]], s.v[c[0]]
    shells.append((s.finish(), 'hand'))

    hip, knee, ankle = f.at('THIGH_L'), f.at('SHIN_L'), f.at('FOOT_L')
    d, e = K.unit(knee - hip), K.unit(ankle - knee)
    around5 = turn(5)
    boxed = (.004, .004, .340, .545)
    if plan['legs']:
        solids['leg'] = C.leg(plan['legs'], f, seed + 23, around)
        s = Shell('leg', BOTTOM, solids['leg'][0], boxed)
        a = s.ring(hip + d * .02, *square(d), around5, 1, [('THIGH_L', .8), ('PELVIS', .2)], 1.05)
        b = s.ring(knee, *square(K.unit(d + e)), around5, .49, [('THIGH_L', .5), ('SHIN_L', .5)],
                   1.10)
        c = s.ring(ankle + [0, .016, 0], *square(e), around5, 0, [('SHIN_L', .8), ('FOOT_L', .2)],
                   1.08)
        s.join(a, b)
        s.join(b, c)
        shells.append((s.finish(), 'leg'))
    else:
        cloth, paint, end = C.skirt(f, seed + 23)
        solids['skirt'] = (cloth, paint)
        s = Shell('skirt', BOTTOM, cloth, (.004, .150, .340, .399))

        def shared(p):
            k = np.clip(.5 + p[0] / .14, .06, .94)
            return [('THIGH_L', k), ('THIGH_R', 1 - k)]

        def lower(p):
            k = np.clip(.5 + p[0] / .20, .12, .88)
            return [('SHIN_L', k), ('SHIN_R', 1 - k)]

        a = s.ring([0, hip[1] - .02, .01], Z * .8, X, turn(8), 1, [('PELVIS', 1)], 1.02)
        b = s.ring([0, knee[1] + .01, knee[2] - .02], K.unit([0, .5, 1]) * .8, X, turn(8), .5, shared,
                   1.05)
        c = s.ring(end * [0, 1, 1] + [0, .004, -.01], Z * .8, X, turn(8), 0, lower, 1.04)
        s.join(a, b)
        s.join(b, c)
        shells.append((s.finish(), 'skirt'))
        solids['leg'] = C.leg('chinos', f, seed + 23, (.060, .050, .040))
        s = Shell('stocking', SHOE, solids['leg'][0], (.004, .004, .340, .140))
        a = s.ring(end * [1, 1, 1] + [0, .05, 0], *square(e), turn(4), 1, [('SHIN_L', 1)], 1.12)
        b = s.ring(ankle + [0, .02, 0], *square(e), turn(4), 0, [('SHIN_L', .7), ('FOOT_L', .3)],
                   1.10)
        s.join(a, b)
        shells.append((s.finish(), 'leg'))

    s = Shell('shoe', SHOE, solids['shoe'][0], (.616, .280, .380, .269))
    arch = [-2.02, -.72, .72, 2.02]
    rings = [s.ring(ankle + np.array([0, -.040, z]) * size, [0, 1, 0], X, arch, v,
                    [('FOOT_L', 1)], 1.05)
             for z, v in ((-.066, 0), (.070, .60), (.148, .97))]
    for a, b in zip(rings, rings[1:]):
        s.join(a, b)
    for a in (rings[0], rings[-1]):
        s.quad(*a)
    shells.append((s.finish(), 'shoe'))

    for s, of in list(shells):
        if s.name not in ('torso', 'skirt'):
            shells.append((mirror(s), None))
    return shells, solids


# --- heads ----------------------------------------------------------------------

HEADS = [
    dict(name='short', face=0, hair='short'),
    dict(name='beard', face=2, hair='cropped'),
    dict(name='cap', face=4, hair='cropped', hat='cap'),
    dict(name='long', face=1, hair='long'),
    dict(name='curls', face=3, hair='curls'),
    dict(name='woolly', face=0, hair='cropped', hat='woolly'),
]


def neck_share(p):
    k = C.smoothstep(1.47, 1.53, p[1])
    return [('HEAD', k), ('CHEST', 1 - k)]


def head(plan):
    """(strips, surfaces) of one head."""
    sources = [H.face(plan['face'])]
    sources.append(H.long_hair() if plan['hair'] == 'long' else H.hair(plan['hair']))
    whole = H.Many(sources)
    solids = {'head': (whole.solid, whole)}
    hat, top = plan.get('hat'), None
    if hat == 'woolly':
        source, bobble = H.woolly_hat()
    elif hat == 'cap':
        source = H.flat_cap()
    if hat:
        cover = H.Many([source])
        solids['hat'] = (cover.solid, cover)
    shells = []
    s = Shell('head', HEAD, whole.solid, (.006, .006, .988, .640 if hat else .988))
    on = [('HEAD', 1)]
    eight, wide = turn(8), Z * 1.2
    long = plan['hair'] == 'long'

    def level(y, tilt, v, swell=1.04, weights=on, z=-.012, size=None):
        front = np.array([0, -np.sin(tilt), np.cos(tilt)]) * 1.2
        return s.ring([0, y, z], front, X, eight, v, weights, swell, size)

    # The face takes most of the room across the picture.
    if long:
        rings = [level(1.455, 0, 0, 1.03, lambda p: [('HEAD', .5), ('CHEST', .5)])]
    else:
        rings = [level(1.462, 0, 0, 1.03, neck_share)]
    if hat:
        rings += [level(1.575, .20, .34), level(1.638, 0, .66), level(1.735, 0, 1)]
    else:
        rings += [level(1.575, .20, .24), level(1.638, 0, .46), level(1.700, 0, .68),
                  level(1.765, 0, .90)]
    for a, b in zip(rings, rings[1:]):
        s.join(a, b)
    if not hat:
        p = whole.solid.outermost(np.array([0, 1.70, -.015]), np.array([0, 1.0, 0]))
        tips = [s.point(p, [(k + .5) / 8, 1], on) for k in range(8)]
        for k in range(8):
            s.t.append([rings[-1][k], rings[-1][k + 1], tips[k]])
    shells.append((s.finish(), 'head'))
    if hat:
        solid = cover.solid
        s = Shell('hat', HAT, solid, (.006, .656, .988, .338))
        if hat == 'woolly':
            middle = np.array([0, 1.735, -.012])
            rings = [s.ring(middle, [0, .055, 1], X, eight, .02, on, 1.05),
                     s.ring(middle + [0, .066, 0], Z, X, eight, .46, on, 1.05)]
            s.join(*rings)
            p = np.array([0, 1.862, -.018])
            tips = [s.point(p, [(k + .5) / 8, .72], on) for k in range(8)]
            for k in range(8):
                s.t.append([rings[-1][k], rings[-1][k + 1], tips[k]])
            low = s.ring(np.array(bobble) + [0, -.004, 0], Z, X, turn(4), .84, on, 1.22)
            tips = [s.point(np.array(bobble) + [0, .036, 0], [(k + .5) / 4, 1], on)
                    for k in range(4)]
            for k in range(4):
                s.t.append([low[k], low[k + 1], tips[k]])
        else:
            middle = np.array([0, 1.728, -.002])
            rings = [s.ring(middle, [0, -.10, 1], X, eight, .02, on, 1.02),
                     s.ring(middle + [0, .036, .010], Z, X, eight, .45, on, 1.04)]
            s.join(*rings)
            p = solid.outermost(np.array([0, 1.74, .01]), np.array([0, 1.0, 0]))
            tips = [s.point(p, [(k + .5) / 8, 1], on) for k in range(8)]
            for k in range(8):
                s.t.append([rings[-1][k], rings[-1][k + 1], tips[k]])
        shells.append((s.finish(), 'hat'))
    return shells, solids


def scarf():
    """One scarf for everybody, on the shoulders of an adult."""
    solid, paint = C.scarf(K.ADULT)
    n = K.ADULT.neck
    s = Shell('scarf', SCARF, solid, (.006, .006, .988, .600))
    w = [('CHEST', 1)]
    six = turn(6, np.pi / 6)

    def band(y, v, swell, size=None):
        return s.ring(n + [0, y, .004], [0, -.28, 1], X, six, v, w, swell, size)

    rings = [band(-.068, 0, 1.0), band(-.034, .55, 1.06), band(-.006, 1, 1.0, .060)]
    for a, b in zip(rings, rings[1:]):
        s.join(a, b)
    out = [(s.finish(), 'scarf')]
    s = Shell('ends', SCARF, solid, (.006, .630, .988, .364))
    for i, (x, low) in enumerate(((.036, -.312), (-.033, -.262))):
        rows = []
        for y, v in ((-.075, 0), (-.165, .4), (low, 1)):
            row = []
            for k, dx in enumerate((-.036, 0, .036)):
                p = solid.outermost(n + [x + dx, y, .06], Z)
                p = n + [x + dx, y, .125] if p is None else p
                row.append(s.point(p + [0, 0, .002], [i * .5 + .02 + .23 * k, v], w))
            rows.append([row[0], row[2]])
        for a, b in zip(rows, rows[1:]):
            s.join(a, b)
    out.append((s.finish(), 'scarf'))
    return out, {'scarf': (solid, paint)}
