# SPDX-License-Identifier: GPL-2.0-or-later
"""What those carry who sell things in front of the stands: an apron, a tray on
a strap with cups of tea and buns, and a cup in the right hand to hold out.
Guests at the kiosk have such a cup, too.

All of it belongs to a mesh that others wear as well (`WITH` in build.py): the
game hides it on whoever has nothing to sell.
"""
import numpy as np

import clothes as C
import frame as K
from fields import Field, capsule, smoothstep
from outfits import GOODS, MAN, X, Z, turn
from shell import Shell, Solid

F = K.ADULT
WHITE, PAPER = [.86, .85, .81], [.84, .80, .70]
## The tray: half as wide and deep, how high; and the middle of its floor.
WIDE, DEEP, HIGH = .235, .135, .062
MIDDLE = np.array([0, 1.055, .325])
CHEST = [('CHEST', 1)]


def plain(colour, own=0.0):
    """One colour everywhere: its own, or as bright as this in the game's."""
    def paint(p, n):
        return np.tile(np.r_[colour, own], (len(p), 1))
    return paint


def lathe(rows, n=24):
    """A Solid that is round about the upright axis: rows of (radius, height)."""
    a = np.arange(n) / n * 2 * np.pi
    v = np.concatenate([np.c_[r * np.sin(a), np.full(n, y), r * np.cos(a)] for r, y in rows])
    f = [[i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k]
         for i in range(len(rows) - 1) for k in range(n)]
    return Solid(v, f)


def moved(shell, turned, by, weights, least=True):
    """The same strip somewhere else, with the same picture."""
    other = Shell(shell.name, shell.part, shell.solid, shell.box)
    other.v, other.n = shell.v @ turned.T + by, shell.n @ turned.T
    other.tangent, other.sign = shell.tangent @ turned.T, shell.sign
    other.uv, other.t, other.far = shell.uv, shell.t, shell.far
    other.least = shell.least if least else shell.least[:0]
    other.bones = [weights] * len(shell.v)
    return other


def cup():
    """A paper cup on the origin with tea in it, and a band in our colour."""
    solid = lathe([(.0005, 0), (.027, 0), (.037, .096), (.0385, .098), (.034, .098),
                   (.033, .084), (.0005, .084)])

    def paint(p, n):
        r = np.hypot(p[:, 0], p[:, 2])
        tea = (r < .0335) & (p[:, 1] > .08)
        band = smoothstep(.028, .030, p[:, 1]) * smoothstep(.066, .064, p[:, 1])
        out = np.c_[np.tile(WHITE, (len(p), 1)), band]
        out[tea] = [.36, .17, .07, 0]
        return out

    s = Shell('cup', GOODS, solid, (.810, .010, .180, .230))
    rings = [(s.ring([0, y, 0], Z, X, turn(8), v, CHEST, size=r), main)
             for y, r, v, main in ((.001, .028, 0, 2), (.097, .0385, .70, 2), (.0965, .034, .76, 0),
                                   (.084, .033, .84, 1))]
    s.tube(rings)
    s.close(rings[-1][0], np.array([0, .084, 0]), 1, CHEST, False)
    # The least of it is closed at the rim.
    rim = rings[1][0]
    s.least += [[rim[k], rim[k + 2], s.point([0, .096, 0], [(k + 1) / 8, 1], CHEST)]
                for k in range(0, 8, 2)]
    rounder(s, rings[0][0], rim, [0, .092, 0])
    return s.finish(), (solid, paint)


def bun():
    solid = lathe([(.0005, 0), (.036, 0), (.044, .012), (.040, .030), (.024, .043), (.0005, .047)])

    def paint(p, n):
        light = 1 + .25 * (C.rough(p, .012, 3) - .5)
        top = smoothstep(.010, .032, p[:, 1])[:, None]
        rgb = (np.array([.86, .62, .32]) * (1 - top) + np.array([.62, .30, .10]) * top)
        return np.c_[rgb * light[:, None], np.zeros(len(p))]

    s = Shell('bun', GOODS, solid, (.810, .260, .180, .120))
    rings = [(s.ring([0, y, 0], Z, X, turn(8), v, CHEST, size=r), main)
             for y, r, v, main in ((.001, .037, 0, 2), (.013, .0445, .3, 0), (.030, .0405, .65, 1))]
    s.tube(rings)
    s.close(rings[-1][0], np.array([0, .048, 0]), 1, CHEST, False)
    rounder(s, rings[0][0], rings[2][0], [0, .048, 0])
    return s.finish(), (solid, paint)


def rounder(s, low, high, top):
    """From further away a cup and a bun are still round: two rings with all
    their points and a flat top."""
    s.far = []
    s.join(low, high, s.far)
    s.far += [[high[k], high[k + 1], s.point(top, [(k + .5) / 8, 1], CHEST)] for k in range(8)]


def held(shell):
    """The cup in the right hand of whoever holds it, upright when the thumb
    points up."""
    turned, at, _ = F.bind['HAND_R']
    # From standing on the floor to standing along the thumb.
    up = turned @ K.rot([1, 0, 0], np.pi / 2)
    return moved(shell, up, at + turned @ np.array([.040, -.082, -.030]), [('HAND_R', 1)])


def tray():
    """An open box: every side a piece of its own, so that its edges are sharp."""
    w, d, h, e = WIDE, DEEP, HIGH, .007
    m = MIDDLE
    s = Shell('tray', GOODS, None, (.010, .010, .780, .370))
    triangles, points = [], []

    def side(a, b, c, d_, box, least=True):
        """A flat piece whose corners run round it as seen from outside. `box`:
        where it is in the picture of the tray."""
        x, y, u, v = box
        i = [s.point(m + p, [x + u * j, y + v * k], CHEST)
             for p, (j, k) in zip((a, b, c, d_), ((0, 0), (1, 0), (1, 1), (0, 1)))]
        s.quad(*i)
        s.quad(*i, s.far)
        if least:
            s.quad(*i, s.least)
        points.extend(m + np.array(p, float) for p in (a, b, c, d_))
        k = len(points) - 4
        triangles.extend([[k, k + 1, k + 2], [k, k + 2, k + 3]])

    for k, (x, z) in enumerate(((0, 1), (1, 0), (0, -1), (-1, 0))):
        # Along the side, seen from outside, and out of it.
        out, along = np.array([x, 0, z]), np.array([z, 0, -x])
        half, far = (w, d) if x == 0 else (d, w)
        o, i, up = out * far, out * (far - e), np.array([0, h, 0])
        a, b = along * half, along * (half - e)
        row = (0, k * .10, .48, .09)
        side(o - a, o + a, o + a + up, o - a + up, row)
        side(i + b, i - b, i - b + up, i + b + up, (.52, k * .10, .48, .09), False)
        side(o - a + up, o + a + up, i + b + up, i - b + up, (0, .40 + k * .02, .48, .015), False)
    floor = np.array([0, .006, 0])
    side(floor + [-w, 0, d], floor + [w, 0, d], floor + [w, 0, -d], floor + [-w, 0, -d],
         (0, .52, 1, .48))
    side([-w, 0, -d], [w, 0, -d], [w, 0, d], [-w, 0, d], (.52, .42, .48, .08), False)
    solid = Solid(points, triangles)

    def paint(p, n):
        q = p - m
        light = .96 + .12 * (C.rough(p * [1, 4, 1], .03, 5) - .5)
        inside = (np.abs(q[:, 0]) < w - e * .5) & (np.abs(q[:, 2]) < d - e * .5) & (q[:, 1] < h - .001)
        # A sheet of paper lies in it. Outside there is a light line.
        line = C.bell(q[:, 1] - h * .5, .007) > .5
        rgb = np.where((line & ~inside)[:, None], WHITE, np.repeat(light[:, None], 3, 1))
        rgb = np.where((inside & (q[:, 1] < .008))[:, None], np.array(PAPER) * light[:, None], rgb)
        own = np.where(inside | line, 0, 1)
        return np.c_[np.where((inside & (q[:, 1] >= .008))[:, None],
                              np.array([.62, .46, .28]) * light[:, None], rgb), own]

    s.solid = solid
    return s.finish(), (solid, paint)


def apron(body):
    """From the chest over the lap, with a band around the waist whose ends are
    tied behind. `body` is the surface of who wears it."""
    hip, knee = F.at('THIGH_L'), F.at('SHIN_L')
    g = Field([-.30, .55, -.24], [.30, 1.42, .52], .0035)
    rows = [(y, a + .012, b + .012, c, e) for y, a, b, c, e in MAN]
    g.d[:] = np.minimum(g.d, C.lofted(rows)(*g.grid()).astype(np.float32))
    for x in (1, -1):
        g.add(capsule(hip * [x, 1, 1], knee * [x, 1, 1], .104, .084), .06, .05)
    g.add(capsule([0, hip[1], .02], [0, knee[1], knee[2]], .10, .080), .06, .05)
    g.soften(4)

    def worn(p):
        x, y, z = p.T
        low = smoothstep(1.0, .8, y)
        hang = np.abs(np.sin(x * 26 + 1.4 * C.rough(p, .1, 8))) ** .8 - .6
        belt = C.folds(x, 0 * x, p * [1, .3, 1], .035, 0, 4) * C.bell(y - .97, .05)
        return .008 * hang * low + .006 * belt

    C.near_surface(g, worn, .02)
    solid = C.solid_of(g)
    waist = 1.035

    def paint(p, n):
        x, y, z = p.T
        light = .97 + .14 * (C.rough(p, .06, 9) - .5) + .06 * (C.rough(p, .012, 2) - .5)
        pocket = np.maximum(np.abs(x) - .10, np.abs(y - .86) - .055)
        light = light * (1 - .35 * C.bell(pocket, .0025))
        light = light * (1 - .30 * C.bell(y - waist - .022, .002) - .30 * C.bell(y - waist + .022, .002))
        # A light border along the top.
        edge = (y > 1.287) & (y < 1.308)
        rgb = np.where(edge[:, None], WHITE, np.repeat(light[:, None], 3, 1))
        return np.c_[rgb, np.where(edge, 0, 1)]

    def weights(p):
        x, y, z = p
        up = smoothstep(.95, 1.17, y)
        if y > hip[1] - .02:
            return [('CHEST', up), ('PELVIS', 1 - up)]
        # In front it hangs from the hips, further down it goes with the legs.
        down = smoothstep(hip[1] - .02, hip[1] - .14, y)
        k = np.clip(.5 + x / .16, .06, .94)
        return [('THIGH_L', k * down), ('THIGH_R', (1 - k) * down), ('PELVIS', 1 - down)]

    s = Shell('apron', GOODS, solid, (.010, .400, .780, .590))
    path = ((np.array([0, 1.315, -.004]), Z, .56, 1, 2),
            # The chest would come through without this one.
            (np.array([0, 1.225, -.004]), Z, .66, .84, 1),
            (np.array([0, 1.14, -.004]), Z, .80, 0, 0),
            (np.array([0, waist + .03, -.004]), Z, 1.05, .62, 1),
            (np.array([0, .97, -.004]), Z, 1.30, 0, 0),
            (np.array([0, .89, .03]), K.unit([0, .45, 1]), 1.25, .36, 2),
            (np.array([0, .80, .12]), K.unit([0, .8, 1]), 1.20, 0, 0),
            (np.array([0, .72, .20]), K.unit([0, 1, 1]), 1.20, 0, 2))
    rings = [(s.ring(p, front, X, np.linspace(-wide, wide, 9), v, weights, 1.012), main)
             for p, front, wide, v, main in path]
    s.tube(rings, [0, 2, 6, 8])
    front = s.finish()

    band = Shell('band', GOODS, solid, (.810, .400, .180, .200))
    rings = [(band.ring([0, waist + y, -.004], Z, X, turn(12), v, weights, 1.015), main)
             for y, v, main in ((-.022, 0, 2), (.022, 1, 2))]
    band.tube(rings)
    # With half of its points it would stand off the back.
    band.far = [t[:] for t in band.t]
    # The bow: two loops and two ends that lie on the back.
    for x, y in ((-.075, .020), (.075, .020), (-.045, -.105), (.045, -.105)):
        a = solid.outermost(np.array([0, waist, -.004]), -Z) + [0, 0, -.008]
        b = a + [x, y, -.014]
        c = K.unit(np.cross(b - a, [0, 0, 1])) * .020
        band.quad(*[band.point(p, uv, [('PELVIS', .5), ('CHEST', .5)]) for p, uv in (
            (a - c * .4, [.1, .2]), (b - c, [.9, .2]), (b + c, [.9, .8]), (a + c * .4, [.1, .8]))])
        band.far += [t[:] for t in band.t[-2:]]
    return [front, band.finish()], (solid, paint)


def strap(body):
    """From the sides of the tray up to the shoulders and around the neck."""
    s = Shell('strap', GOODS, body, (.810, .620, .180, .370))
    rim = MIDDLE + [WIDE - .02, HIGH, -DEEP + .03]
    # Where it lies on the body: from which point inside, seen which way.
    on = [body.outermost(np.array(p), np.array(d, float)) + K.unit(d) * .015 for p, d in (
        ([.105, 1.27, 0], [.1, 0, 1]), ([.115, 1.36, 0], [.1, .5, 1]),
        ([.105, 1.36, -.01], [.1, 1, .1]), ([.080, 1.34, -.02], [0, .6, -1]),
        ([0, 1.30, -.02], [0, .25, -1]))]
    way = [rim, *on]
    way += [p * [-1, 1, 1] for p in way[-2::-1]]
    rows = []
    for k, p in enumerate(way):
        along = K.unit(way[min(k + 1, len(way) - 1)] - way[max(k - 1, 0)])
        middle = np.array([0, p[1] - .02, -.01])
        out = K.unit((p - middle) * [1, .4, 1]) if 0 < k < len(way) - 1 else np.array([0, .4, 1.0])
        across = K.unit(np.cross(along, out)) * .017
        rows.append([s.point(p + across * j, [k / (len(way) - 1), .5 + .5 * j], CHEST)
                     for j in (-1, 1)])
    for a, b in zip(rows, rows[1:]):
        for into in (s.t, s.far, s.least):
            s.quad(a[0], a[1], b[1], b[0], into)
    return s.finish(), (body, plain([.30, .24, .18]))


def everything():
    """(strips of who sells, strips of who only holds a cup, surfaces)."""
    body = C.torso('jacket', MAN, F, 5)[0]
    solids = {'body': (body, plain([.5, .5, .5]))}
    one, solids['cup'] = cup()
    other, solids['bun'] = bun()
    box, solids['tray'] = tray()
    cloth, solids['apron'] = apron(body)
    belt, solids['strap'] = strap(body)
    drawn = [(one, 'cup'), (other, 'bun'), (box, 'tray'), (cloth[0], 'apron'), (cloth[1], 'apron'),
             (belt, 'strap')]
    carried = [box, *cloth, belt, held(one)]
    on = MIDDLE + [0, .006, 0]
    # Cups on one half of the tray, buns on the other, some already sold.
    for k, (x, z) in enumerate(((-.190, .075), (-.105, .080), (-.020, .075), (-.185, -.010),
                                (-.100, -.005), (-.190, -.090), (-.020, -.010))):
        carried.append(moved(one, K.yaw(k * 1.3), on + [x, 0, z], CHEST, k == 2))
    for k, (x, z) in enumerate(((.075, .080), (.175, .075), (.080, -.015), (.180, -.020),
                                (.085, -.095))):
        carried.append(moved(other, K.yaw(k * 1.7), on + [x, 0, z], CHEST, k == 2))
    return drawn, carried, [held(one)], solids
