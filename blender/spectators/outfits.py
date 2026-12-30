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
TOP, BOTTOM, SHOE, SKIN, HEAD, HAT, SCARF, GOODS = range(8)

Z, X = np.array([0, 0, 1.0]), np.array([1.0, 0, 0])


def turn(n, first=0.0):
    """`n` even steps all around, from the back over the left side."""
    return [np.pi * (2 * k / n - 1) + first for k in range(n + 1)]


## Slices of a torso: height, half as wide, half as deep, how far forward, how
## square. The first is the hem.
MAN = [(.850, .168, .122, -.006, 2.4), (.930, .172, .128, -.006, 2.4), (1.03, .166, .124, .002, 2.3),
       (1.12, .166, .124, .006, 2.3), (1.24, .176, .130, .004, 2.4), (1.32, .164, .122, -.002, 2.3),
       (1.40, .110, .085, -.012, 2.2)]
STOUT = [(.850, .186, .140, .000, 2.3), (.930, .196, .152, .010, 2.3), (1.03, .200, .166, .024, 2.2),
         (1.12, .194, .160, .022, 2.2), (1.24, .186, .142, .008, 2.3), (1.32, .168, .126, -.002, 2.3),
         (1.40, .112, .086, -.012, 2.2)]
COAT = [(.780, .196, .148, .012, 2.3), (.880, .190, .142, .002, 2.3), (1.03, .180, .138, .002, 2.3),
        (1.12, .180, .138, .004, 2.3), (1.24, .186, .140, .004, 2.4), (1.32, .168, .130, -.002, 2.3),
        (1.40, .116, .090, -.012, 2.2)]
WOMAN = [(.860, .164, .122, -.006, 2.3), (.930, .166, .124, -.008, 2.3), (1.03, .146, .110, -.002, 2.2),
         (1.12, .142, .108, .002, 2.2), (1.24, .158, .132, .014, 2.2), (1.32, .148, .114, .000, 2.3),
         (1.40, .098, .080, -.012, 2.2)]
OLDER = [(.855, .176, .130, -.004, 2.3), (.930, .178, .134, .000, 2.3), (1.03, .168, .130, .008, 2.2),
         (1.12, .164, .130, .010, 2.2), (1.24, .170, .140, .014, 2.2), (1.32, .150, .118, .000, 2.3),
         (1.40, .102, .082, -.014, 2.2)]
SMALL = [(.585, .134, .108, -.002, 2.3), (.660, .136, .110, .000, 2.3), (.735, .132, .106, .006, 2.2),
         (.800, .130, .102, .006, 2.2), (.880, .130, .100, .002, 2.3), (.935, .114, .092, -.004, 2.3),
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
    waist = f.chest[1] - .06 * size
    top = f.shoulder[1]

    def torso(p):
        """The hem goes with the hips, a long one also with the thighs; the
        ends of the shoulders go a little with the arms."""
        x, y, z = p
        side = 'L' if x > 0 else 'R'
        up = C.smoothstep(waist - .11 * size, waist + .11 * size, y)
        if long and y < f.hip[1] and z > -.06:
            k = C.smoothstep(-.06, .08, z) * .8 * C.smoothstep(f.hip[1], f.hip[1] - .10, y)
            return [('THIGH_' + side, k), ('PELVIS', 1 - k)]
        out = .38 * C.smoothstep(.11 * size, .19 * size, abs(x)) \
            * C.smoothstep(top - .11 * size, top, y)
        if out > 0:
            return [('CHEST', 1 - out), ('ARM_' + side, out)]
        return [('CHEST', up), ('PELVIS', 1 - up)]

    chest = top - .120 * size
    s = Shell('torso', TOP, solids['torso'][0], (.004, .556, .992, .440))
    rings = []
    for y, v, main in ((hem + .004, 0, 2), ((hem + waist) / 2, 0, 0), (waist, .28, 1),
                       (waist * .5 + chest * .5, 0, 0), (chest, .56, 2),
                       (top - .045 * size, 0, 0), (top + .006 * size, .78, 2),
                       (top + .036 * size, .88, 1), (neck - .022 * size, 1, 2)):
        rings.append((s.ring([0, y, -.004], Z * .72, X, turn(16, np.pi / 8), v, torso,
                             1.02 if y <= chest else 1.0), main))
    s.tube(rings)
    # Nobody can look into the collar.
    s.close(rings[-1][0], [0, neck - .040 * size, -.012 * size], .99, [('CHEST', 1)],
            False)
    shells.append((s.finish(), 'torso'))

    at, elbow, wrist = f.at('ARM_L'), f.at('FOREARM_L'), f.at('HAND_L')
    d, e = K.unit(elbow - at), K.unit(wrist - elbow)
    around8 = turn(8, np.pi / 4)

    def square(axis):
        front = K.unit(np.array([0, .4, 1]) - axis * np.dot([0, .4, 1], axis))
        return front, np.cross(axis, front)

    def between(one, two, k):
        return [(one, 1 - k), (two, k)]

    # Arms with four sides far away, which is enough for something so thin.
    s = Shell('sleeve', TOP, solids['sleeve'][0], (.352, .004, .255, .545))
    m, n = f.arm, f.forearm
    rings = []
    for p, axis, v, w, swell, main in (
            (at + np.array([-.018, -.006, 0]) * size, K.unit(d + [1.1, .2, 0]), .06,
             between('CHEST', 'ARM_L', .30), .84, 2),
            (at + d * .030 * size, K.unit(d + [.35, 0, 0]), 0, between('CHEST', 'ARM_L', .70), .91, 0),
            (at + d * .085 * size, d, 0, between('CHEST', 'ARM_L', .92), .98, 0),
            (at + d * m * .55, d, .30, [('ARM_L', 1)], 1.04, 1),
            (elbow - d * .050 * size, d, 0, between('ARM_L', 'FOREARM_L', .15), 1.03, 0),
            (elbow, K.unit(d + e), .53, between('ARM_L', 'FOREARM_L', .5), 1.06, 2),
            (elbow + e * .050 * size, e, 0, between('ARM_L', 'FOREARM_L', .85), 1.03, 0),
            (elbow + e * n * .60, e, 0, [('FOREARM_L', 1)], 1.03, 0),
            (wrist - e * .004, e, 1, [('FOREARM_L', 1)], 1.05, 2)):
        rings.append((s.ring(p, *square(axis), around8, v, w, swell), main))
    s.tube(rings)
    # The top of the shoulder is a point inside the body.
    s.close(rings[0][0], at + np.array([-.060, .006, 0]) * size, 0,
            between('CHEST', 'ARM_L', .2), False)
    shells.append((s.finish(), 'sleeve'))

    s = Shell('hand', SKIN, solids['hand'][0], (.616, .004, .18, .26))
    k = f.bind['HAND_L'][0]
    down, front, side = -k[:, 1], k[:, 2], k[:, 0]
    rings = []
    for p, v, w, main in ((-e * .020, 0, [('FOREARM_L', 1)], 2),
                          (down * .018 + front * .002, 0, between('FOREARM_L', 'HAND_L', .7), 0),
                          (down * .050 + front * .010, 0, [('HAND_L', 1)], 0),
                          (down * .085 + front * .008, .5, [('HAND_L', 1)], 2),
                          (down * .118 + front * .004, 0, [('HAND_L', 1)], 0),
                          (down * .146 - side * .008 + front * .004, .92, [('HAND_L', 1)], 1)):
        rings.append((s.ring(wrist + p * size, front, side, around8, v, w, 1.05), main))
    s.tube(rings)
    s.close(rings[-1][0], wrist + (down * .164 - side * .012 + front * .004) * size, 1,
            [('HAND_L', 1)])
    shells.append((s.finish(), 'hand'))

    hip, knee, ankle = f.at('THIGH_L'), f.at('SHIN_L'), f.at('FOOT_L')
    d, e = K.unit(knee - hip), K.unit(ankle - knee)
    if plan['legs']:
        solids['leg'] = C.leg(plan['legs'], f, seed + 23, around)
        s = Shell('leg', BOTTOM, solids['leg'][0], (.004, .004, .340, .545))
        rings = []
        for p, axis, v, w, swell, main in (
                (hip + d * .02, d, 1, between('THIGH_L', 'PELVIS', .2), 1.03, 2),
                (hip + d * f.thigh * .5, d, 0, [('THIGH_L', 1)], 1.02, 0),
                (knee - d * .065 * size, d, 0, between('THIGH_L', 'SHIN_L', .15), 1.02, 0),
                (knee, K.unit(d + e), .49, between('THIGH_L', 'SHIN_L', .5), 1.05, 2),
                (knee + e * .065 * size, e, 0, between('THIGH_L', 'SHIN_L', .85), 1.02, 0),
                (knee + e * f.shin * .55, e, 0, [('SHIN_L', 1)], 1.03, 0),
                (ankle + [0, .016, 0], e, 0, between('SHIN_L', 'FOOT_L', .2), 1.05, 2)):
            rings.append((s.ring(p, *square(axis), turn(10), v, w, swell), main))
        s.tube(rings, [0, 3, 5, 7, 10])
        shells.append((s.finish(), 'leg'))
    else:
        cloth, paint, end = C.skirt(f, seed + 23)
        solids['skirt'] = (cloth, paint)
        s = Shell('skirt', BOTTOM, cloth, (.004, .150, .340, .399))

        def shared(p):
            """The lap goes with both legs, the hem with both shins."""
            down = C.smoothstep(hip[1] - .06, hip[1] - .16, p[1])
            low = p[1] < knee[1] - .03
            k = np.clip(.5 + p[0] / (.20 if low else .14), .08, .92)
            if down < 1:
                return [('THIGH_L' if p[0] > 0 else 'THIGH_R', down), ('PELVIS', 1 - down)]
            return between('SHIN_R', 'SHIN_L', k) if low else between('THIGH_R', 'THIGH_L', k)

        rings = []
        for p, v, main in (([0, hip[1] - .02, .01], 1, 2),
                           ([0, (hip[1] + knee[1]) / 2, knee[2] * .5], 0, 0),
                           ([0, knee[1] + .01, knee[2] - .02], .5, 2),
                           ([0, knee[1] * .55 + end[1] * .45, knee[2] - .02], 0, 0),
                           (end * [0, 1, 1] + [0, .004, -.01], 0, 2)):
            front = [0, 0, 1.0] if p[1] < knee[1] - .02 else K.unit([0, .5, 1])
            rings.append((s.ring(p, np.array(front) * .8, X, turn(16), v, shared, 1.03), main))
        s.tube(rings)
        shells.append((s.finish(), 'skirt'))
        solids['leg'] = C.leg('chinos', f, seed + 23, (.060, .050, .040))
        s = Shell('stocking', SHOE, solids['leg'][0], (.004, .004, .340, .140))
        s.tube([(s.ring(end + [0, .05, 0], *square(e), turn(8), 1, [('SHIN_L', 1)], 1.08), 2),
                (s.ring(ankle + [0, .02, 0], *square(e), turn(8), 0,
                        between('SHIN_L', 'FOOT_L', .3), 1.08), 2)])
        shells.append((s.finish(), 'leg'))

    s = Shell('shoe', SHOE, solids['shoe'][0], (.616, .280, .380, .269))
    arch = [-2.02, -1.37, -.72, 0, .72, 1.37, 2.02]
    rings = [(s.ring(ankle + np.array([0, -.040, z]) * size, [0, 1, 0], X, arch, v,
                     [('FOOT_L', 1)], 1.03), main)
             for z, v, main in ((-.070, 0, 2), (-.045, 0, 0), (.020, 0, 0), (.070, .60, 1),
                                (.115, 0, 0), (.150, .97, 2))]
    s.tube(rings)
    for a in (rings[0][0], rings[-1][0]):
        s.quad(a[0], a[2], a[4], a[6], s.far)
        s.t += [[a[0], a[1], a[2]], [a[4], a[5], a[6]], [a[2], a[3], a[4]]]
        s.quad(a[0], a[2], a[4], a[6])
    a = rings[-1][0]
    s.quad(a[0], a[2], a[4], a[6], s.least)
    shells.append((s.finish(), 'shoe'))

    for s, of in list(shells):
        if s.name not in ('torso', 'skirt'):
            shells.append((mirror(s), None))
    return shells, solids


# --- heads ----------------------------------------------------------------------

HEADS = [
    dict(name='short', face='young', hair='short'),
    dict(name='beard', face='bearded', hair='cropped'),
    dict(name='cap', face='old', hair='cropped', hat='cap'),
    dict(name='long', face='round', hair='long'),
    dict(name='curls', face='slim', hair='curls'),
    dict(name='woolly', face='young', hair='cropped', hat='woolly'),
]
## A head sits lower on somebody who watches than on somebody who plays, and a
## little further forward; and it is a little bigger, to be seen from afar.
BIGGER, LOWER = 1.06, np.array([0, -.026, .010])


def seated(p):
    """Where a point of a player's head is on a person who watches."""
    n = K.ADULT.neck
    return n + (p - n) * BIGGER + LOWER * C.smoothstep(1.455, 1.53, p[:, 1])[:, None]


def neck_share(p):
    k = C.smoothstep(1.47, 1.54, p[1])
    return [('HEAD', k), ('CHEST', 1 - k)]


def head(plan):
    """(strips, surfaces) of one head."""
    sources = [H.face(plan['face'])]
    sources.append(H.long_hair() if plan['hair'] == 'long' else H.hair(plan['hair']))
    whole = H.Many(sources)
    solids = {'head': (whole.solid, whole)}
    hat = plan.get('hat')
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
    wide = turn(16)
    long = plan['hair'] == 'long'

    def level(y, tilt, v, main, z=-.012):
        """The face takes most of the room across the picture."""
        front = np.array([0, -np.sin(tilt), np.cos(tilt)]) * 1.2
        w = neck_share
        if long:
            w = [('HEAD', .5), ('CHEST', .5)] if y < 1.5 else on
        return s.ring([0, y, z], front, X, wide, v, w, 1.0 if y > 1.70 else 1.02), main

    if hat:
        rows = [(1.462, 0, 0, 2), (1.515, .10, 0, 0), (1.548, .24, 0, 0), (1.575, .20, .34, 2),
                (1.602, .08, 0, 0), (1.638, 0, .66, 1), (1.672, 0, 0, 0), (1.735, 0, 1, 2)]
    else:
        rows = [(1.462, 0, 0, 2), (1.515, .10, 0, 0), (1.548, .24, 0, 0), (1.575, .20, .24, 2),
                (1.602, .08, 0, 0), (1.638, 0, .46, 1), (1.672, 0, 0, 0), (1.704, 0, .68, 1),
                (1.738, 0, 0, 3), (1.766, 0, .90, 1)]
    if long:
        rows[0] = (1.450, 0, 0, 2)
    rings = [level(*r) for r in rows]
    s.tube(rings)
    if not hat:
        p = whole.solid.outermost(np.array([0, 1.70, -.015]), np.array([0, 1.0, 0]))
        s.close(rings[-1][0], p, .97, on, False)
        # The least have one point fewer on the way to the top.
        last = rings[-2][0]
        s.least += [[last[k], last[k + 2], s.point(p, [(k + 1) / 16, .97], on)]
                    for k in range(0, 16, 2)]
    shells.append((s.finish(), 'head'))
    if hat:
        solid = cover.solid
        s = Shell('hat', HAT, solid, (.006, .656, .988, .338))
        if hat == 'woolly':
            m = np.array([0, 1.728, -.012])
            rings = [(s.ring(m + [0, y, 0], [0, .055 * k, 1], X, wide, v, on, 1.01), main)
                     for y, k, v, main in ((.000, 1, .02, 2), (.022, 1, 0, 0), (.044, 1, .28, 1),
                                           (.062, .8, 0, 0), (.090, .4, .50, 1),
                                           (.112, 0, .66, 2))]
            s.tube(rings)
            s.close(rings[-1][0], np.array([0, 1.862, -.018]), .74, on)
            ball = np.array(bobble)
            rings = [(s.ring(ball + [0, y, 0], Z, X, turn(8), v, on, 1.0), main)
                     for y, v, main in ((-.026, .78, 1), (-.008, .84, 1), (.012, .92, 2))]
            s.tube(rings)
            s.close(rings[-1][0], ball + [0, .036, 0], 1, on)
        else:
            m = np.array([0, 1.728, -.002])
            rings = [(s.ring(m + [0, y, z], [0, -.10 * k, 1], X, wide, v, on, 1.01), main)
                     for y, z, k, v, main in ((0, 0, 1, .02, 2), (.014, 0, .6, 0, 0),
                                              (.030, .008, 0, .40, 2), (.046, .010, 0, .62, 1))]
            s.tube(rings)
            p = solid.outermost(np.array([0, 1.74, .01]), np.array([0, 1.0, 0]))
            s.close(rings[-1][0], p, .97, on, False)
            last = rings[2][0]
            s.least += [[last[k], last[k + 2], s.point(p, [(k + 1) / 16, .97], on)]
                        for k in range(0, 16, 2)]
        shells.append((s.finish(), 'hat'))
    return shells, solids


def scarf():
    """One scarf for everybody, on the shoulders of an adult."""
    solid, paint = C.scarf(K.ADULT)
    n = K.ADULT.neck
    s = Shell('scarf', SCARF, solid, (.006, .006, .988, .600))
    w = [('CHEST', 1)]

    def band(y, v, main, swell, size=None):
        return s.ring(n + [0, y, .004], [0, -.28, 1], X, turn(12, np.pi / 6), v, w, swell,
                      size), main

    s.tube([band(-.070, 0, 2, 1.0), band(-.052, 0, 0, 1.02), band(-.034, .55, 1, 1.03),
            band(-.016, 0, 0, 1.02), band(-.004, 1, 2, 1.0, .060)], [0, 2, 5, 7, 10, 12])
    out = [(s.finish(), 'scarf')]
    s = Shell('ends', SCARF, solid, (.006, .630, .988, .364))
    for i, (x, low) in enumerate(((.036, -.312), (-.033, -.262))):
        rows = []
        for v in (0, .2, .4, .6, .8, 1):
            y, row = -.075 + (low + .075) * v, []
            for k, dx in enumerate((-.037, -.031, 0, .031, .037)):
                p = solid.outermost(n + [x + dx, y, .06], Z)
                p = n + [x + dx, y, .125] if p is None or p[2] < n[2] + .09 else p
                # The edges bend back to the cloth below.
                p = p + [0, 0, .002 if k in (1, 2, 3) else -.018]
                row.append(s.point(p, [i * .5 + .02 + .115 * k, v], w))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            s.join(a, b)
        for a, b in ((0, 2), (2, 5)):
            s.join(rows[a][1:4:2], rows[b][1:4:2], s.far)
        s.join(rows[0][1:4:2], rows[5][1:4:2], s.least)
    out.append((s.finish(), 'scarf'))
    return out, {'scarf': (solid, paint)}
