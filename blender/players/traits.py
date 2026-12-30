# SPDX-License-Identifier: GPL-2.0-or-later
"""What makes one face different from another: some fifty ways to bend the head
that `head.py` sculpts. Each is a trait like "nose_wide" with a strength from
-1 to 1, where 1 is as much as is seen on real people now and then. The game
mixes them, a different mixture for everybody (godot/match/face_maker.gd).

A trait says how far points move, in metres. Points are given as they are on
the head: x from the middle to the left, height above `MIDDLE`, z forward. All
but the last few traits are the same on both sides."""
import numpy as np

from fields import smoothstep, unit
from hair import beard_area, hairline
from head import EYE, EYE_RADIUS, UP


class Points:
    """Points on the head, with what the traits ask about them."""

    def __init__(self, p):
        p = np.asarray(p, float) - UP
        self.x, self.y, self.z = p.T
        self.ax = np.abs(self.x)
        # Which side: it changes over smoothly in the middle.
        self.side = self.x / (self.ax + .0025)
        # Hair hides what is above its line and has to fit: nothing moves there.
        self.face = smoothstep(.002, -.016, hairline(p + UP, .064, .003, -.010, -.036))
        # The neck ends in the collar, which is the same for everybody.
        self.above_collar = smoothstep(-.125, -.070, self.y + .5 * self.z)

    def near(self, at, size):
        """1 at a place, fading out over about `size` to all sides."""
        return np.exp(-((self.ax - at[0]) / size[0]) ** 2 - ((self.y - at[1]) / size[1]) ** 2
                      - ((self.z - at[2]) / size[2]) ** 2)

    def eye(self, wide=2.1):
        """1 on the eye and its lids, 0 outside `wide` times their size."""
        r = np.hypot((self.ax - EYE[0]) / .0165, (self.y - EYE[1]) / .0130)
        return smoothstep(wide, 1.0, r) * smoothstep(.030, .050, self.z)

    def lower(self, start, end):
        """0 above `start`, 1 from `end` down to the chin, 0 again at the
        bottom of the neck."""
        return smoothstep(start, end, self.y) * smoothstep(-.185, -.112, self.y)

    def ear(self):
        return (smoothstep(.0665, .0730, self.ax) * smoothstep(.048, .034, np.abs(self.y + .002))
                * smoothstep(.034, .022, np.abs(self.z + .012)))


def _move(x=0.0, y=0.0, z=0.0):
    return x, y, z


## Traits of the skull: hair moves with them.
SKULL = {
    'head_wide': lambda q: _move(x=q.x * .055 * smoothstep(-.115, -.045, q.y)),
    'head_deep': lambda q: _move(z=q.z * .080 * smoothstep(.0, -.05, q.z)
                                 * smoothstep(-.075, -.010, q.y)),
    'head_high': lambda q: _move(y=np.maximum(q.y - .030, 0) * .095),
    'head_flat': lambda q: _move(y=-.0050 * smoothstep(.060, .115, q.y) * smoothstep(.02, -.06, q.z),
                                 z=.0050 * smoothstep(-.050, -.095, q.z) * smoothstep(-.02, .03, q.y)),
    'forehead_back': lambda q: _move(z=-.0075 * smoothstep(.028, .090, q.y)
                                     * smoothstep(.0, .055, q.z)),
}


def _nose_ball(q):
    k = .20 * q.near([0, -.0225, .1000], [.0120, .0100, .0130])
    return _move(q.x * k, (q.y + .0225) * k, (q.z - .0985) * k)


def _eye_size(q):
    k = .12 * q.eye(2.0)
    return _move((q.ax - EYE[0]) * k * q.side, (q.y - EYE[1]) * k)


def _mouth_wide(q):
    k = .16 * smoothstep(.044, .024, q.ax) * np.exp(-((q.y + .0565) / .0120) ** 2)
    return _move(x=q.x * k * smoothstep(.045, .060, q.z))


def _ear_size(q):
    k = .17 * q.ear()
    return _move((q.ax - .070) * k * q.side, (q.y + .004) * k, (q.z + .008) * k)


def _neck_wide(q):
    k = .055 * smoothstep(-.070, -.110, q.y - .3 * q.z) * smoothstep(-.150, -.105, q.y + .45 * q.z)
    return _move(q.x * k, 0 * k, (q.z + .026) * k)


FACE = {
    # The outline.
    'face_long': lambda q: _move(y=-.0065 * q.lower(.002, -.100)),
    'nose_long': lambda q: _move(y=-.0038 * q.lower(.006, -.028) * smoothstep(.0, .045, q.z)),
    'chin_long': lambda q: _move(y=-.0055 * q.lower(-.064, -.100)),
    'chin_out': lambda q: _move(z=.0050 * q.near([0, -.096, .078], [.028, .020, .035])),
    'chin_wide': lambda q: _move(x=.0055 * q.side * q.near([.022, -.099, .068], [.017, .017, .030])),
    'jaw_wide': lambda q: _move(x=.0062 * q.side * q.near([.056, -.066, .006], [.030, .028, .042])),
    'jaw_low': lambda q: _move(y=-.0060 * q.near([.054, -.072, .008], [.020, .019, .030])),
    'cheekbones': lambda q: _move(.0034 * q.side * (k := q.near([.056, -.013, .046],
                                                               [.017, .013, .028])), 0 * k, .0024 * k),
    'cheeks': lambda q: _move(.0046 * q.side * (k := q.near([.049, -.047, .052],
                                                           [.018, .020, .028])), 0 * k, .0030 * k),
    'under_chin': lambda q: _move(0 * q.x, -.0060 * (k := q.near([0, -.112, .042], [.036, .020, .032])),
                                  .0030 * k),
    'temples': lambda q: _move(x=.0032 * q.side * q.face * q.near([.064, .030, .036],
                                                                 [.02, .020, .026])),
    'forehead_round': lambda q: _move(z=.0040 * q.face * q.near([0, .046, .082], [.034, .017, .03])),
    # Brows and eyes.
    'brow_ridge': lambda q: _move(z=.0032 * q.near([.020, .0195, .082], [.030, .0085, .022])),
    'brow_high': lambda q: _move(y=.0034 * q.face * q.near([.030, .0215, .078], [.030, .0078, .03])),
    'brow_tilt': lambda q: _move(y=.0028 * np.clip((q.ax - .029) / .016, -1.2, 1.2)
                                 * q.near([.030, .0215, .078], [.030, .0078, .03])),
    'eyes_apart': lambda q: _move(x=.0023 * q.side * q.eye(1.9)),
    'eyes_high': lambda q: _move(y=.0017 * q.eye()),
    'eyes_deep': lambda q: _move(z=-.0024 * q.eye(2.0)),
    'eye_size': _eye_size,
    'eye_open': lambda q: _move(y=(q.y - EYE[1]) * .26 * smoothstep(.0135, .0060, np.abs(q.y - EYE[1]))
                                * q.eye(1.8)),
    'eye_tilt': lambda q: _move(y=.0021 * np.clip((q.ax - EYE[0]) / .0146, -1.2, 1.2) * q.eye(1.9)),
    'lid_heavy': lambda q: _move(0 * q.x, -.0028 * (k := q.near([.036, .0155, .074],
                                                              [.015, .0040, .02])), .0012 * k),
    'bags': lambda q: _move(z=.0018 * q.near([.029, -.0085, .073], [.012, .0042, .016])),
    # The nose.
    'nose_wide': lambda q: _move(x=.0042 * q.side * q.near([.0140, -.0275, .0900],
                                                          [.0085, .0090, .0170])),
    'nose_bridge': lambda q: _move(x=.0030 * q.side * q.near([.0085, -.0020, .0860],
                                                            [.0075, .0170, .0190])),
    'nose_out': lambda q: _move(z=.0058 * q.near([0, -.0185, .1010], [.0145, .0170, .0260])),
    'nose_root': lambda q: _move(z=.0034 * q.near([0, .0100, .0850], [.0100, .0095, .0260])),
    'nose_up': lambda q: _move(0 * q.x, .0042 * (k := q.near([0, -.0250, .1050],
                                                           [.0125, .0095, .0190])), 0 * k),
    'nose_hump': lambda q: _move(z=.0038 * q.near([0, -.0045, .0940], [.0085, .0080, .0300])),
    'nose_ball': _nose_ball,
    # The mouth.
    'mouth_wide': _mouth_wide,
    'lip_upper': lambda q: _move(0 * q.x, .0026 * (k := q.near([0, -.0500, .0890], [.0200, .0036, .013])),
                                 .0018 * k),
    'lip_lower': lambda q: _move(0 * q.x, -.0030 * (k := q.near([0, -.0650, .0880], [.0180, .0040, .013])),
                                 .0018 * k),
    'mouth_corners': lambda q: _move(y=.0026 * q.near([.0235, -.0555, .0790], [.0070, .0060, .0130])),
    'mouth_high': lambda q: _move(y=.0028 * q.near([0, -.0560, .0850], [.0320, .0130, .0260])),
    'mouth_out': lambda q: _move(z=.0040 * q.near([0, -.0560, .0880], [.0250, .0145, .0220])),
    # Ears and neck.
    'ear_size': _ear_size,
    'ear_out': lambda q: _move(x=.0075 * q.side * q.ear() * smoothstep(.004, -.026, q.z)),
    'neck_wide': _neck_wide,
    'throat': lambda q: _move(z=.0042 * q.near([0, -.1470, .0330], [.0110, .0120, .0200])),
    # No face is the same on both sides.
    'nose_bent': lambda q: _move(x=.0030 * q.near([0, -.0130, .0980], [.0150, .0135, .0280])),
    'jaw_aside': lambda q: _move(x=.0034 * q.lower(-.030, -.100) * smoothstep(-.02, .05, q.z)),
    'uneven': lambda q: _move(y=.0013 * q.x / .031 * np.exp(-((q.ax - .031) / .024) ** 2)
                              * (np.exp(-((q.y - .013) / .017) ** 2)
                                 - .7 * np.exp(-((q.y + .0560) / .010) ** 2)) * smoothstep(.03, .05, q.z)),
}


def _old(q):
    """The skin gives way: cheeks and jaws hang, lids and the tip of the nose
    come down, ears grow."""
    hang = q.near([.046, -.056, .052], [.019, .022, .032])
    jowl = q.near([.042, -.088, .044], [.015, .012, .026])
    lids = q.near([.037, .0150, .0740], [.0140, .0045, .0200])
    tip = q.near([0, -.0250, .1010], [.0120, .0090, .0140])
    ear = q.ear() * smoothstep(-.005, -.030, q.y)
    hollow = q.near([.058, -.036, .040], [.012, .016, .022])
    return _move(q.side * (.0026 * jowl - .0022 * hollow),
                 -.0030 * hang - .0026 * jowl - .0018 * lids - .0014 * tip - .0030 * ear,
                 .0010 * hang)


## These go from 0 to 1 only.
ONE_WAY = {'old': _old}
EVERY = {**SKULL, **FACE, **ONE_WAY, 'beard': None}


def _shift(name, p, normal=None):
    q = Points(p)
    if name == 'beard':
        # A full beard stands off the skin, most below the chin.
        dense = beard_area(q.x, q.y, q.z)
        return normal * (dense * (.0030 + .0045 * smoothstep(-.060, -.100, q.y)))[:, None]
    move = EVERY[name](q)
    d = np.stack([np.broadcast_to(np.asarray(a, float), q.x.shape) for a in move], 1)
    if name in SKULL:
        return d
    return d * q.above_collar[:, None]


def _eye_centre(side):
    return EYE * [side, 1, 1] + UP


def eye_shift(name, side):
    """How far a trait moves a whole eyeball."""
    if name in ('eye_size', 'eye_open', 'eye_tilt', 'beard'):
        return np.zeros(3)
    c = _eye_centre(side)
    return _shift(name, (c + [0, 0, EYE_RADIUS])[None])[0]


def shift(name, p, normal):
    """How far points of the skin, or of the lashes, move with a trait at full
    strength. The lids slide over the eyeball and never into it."""
    d = _shift(name, p, normal)
    for side in (1, -1):
        c = _eye_centre(side)
        away = np.linalg.norm(p - c, axis=1)
        k = smoothstep(EYE_RADIUS + .0055, EYE_RADIUS + .0022, away) * (np.sign(p[:, 0]) == side)
        if not k.any():
            continue
        carried = eye_shift(name, side)
        now = p + d - c - carried
        on_ball = c + carried + unit(now) * away[:, None]
        d += k[:, None] * (on_ball - p - d)
    return d


def hair_shift(name, p):
    """The same for points of the hair, which only the skull moves."""
    return _shift(name, p)
