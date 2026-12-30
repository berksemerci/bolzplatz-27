# SPDX-License-Identifier: GPL-2.0-or-later
"""The bones of the people who watch, and how to pose them.

A person looks along +z with y up and the left side at +x, like Seating in
the game wants it: the origin is on the floor, under the middle of the seat or
between the feet of who stands.

The meshes are bound half way between sitting and standing, hips and knees
bent by 45 degrees, so that neither is far from how they were made. `Figure`
says where the joints of an adult and of a child are and works out where the
bones go when hands and feet are sent somewhere.
"""
import numpy as np

BONES = ['PELVIS', 'CHEST', 'HEAD', 'ARM_L', 'ARM_R', 'FOREARM_L', 'FOREARM_R', 'HAND_L',
         'HAND_R', 'THIGH_L', 'THIGH_R', 'SHIN_L', 'SHIN_R', 'FOOT_L', 'FOOT_R']
INDEX = {name: i for i, name in enumerate(BONES)}
## As Seating.SEAT_HEIGHT.
SEAT = 0.44


def rot(axis, angle):
    """A rotation about an axis, as a 3x3 matrix."""
    a = np.array(axis, float)
    a /= np.linalg.norm(a)
    k = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k


def pitch(a):
    """Leaning forward by `a` radians."""
    return rot([1, 0, 0], a)


def yaw(a):
    """Turning to the left by `a` radians."""
    return rot([0, 1, 0], a)


def roll(a):
    """Tilting to the right by `a` radians."""
    return rot([0, 0, 1], a)


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def limb(along, front):
    """The turn of a bone that points along `along` (its own -y) and whose
    front (+z) is as near to `front` as that allows."""
    y = -unit(along)
    z = np.asarray(front, float) - y * np.dot(front, y)
    if np.linalg.norm(z) < 1e-4:
        z = np.array([0, 0, 1.0]) - y * y[2]
    z = unit(z)
    return np.stack([np.cross(y, z), y, z], 1)


def bend(root, target, first, second, pole):
    """Where the joint between two bones goes when the end is sent to
    `target`; `pole` says to which side it bends. Returns (joint, end)."""
    root, target = np.asarray(root, float), np.asarray(target, float)
    d = target - root
    far = np.linalg.norm(d)
    reach = np.clip(far, abs(first - second) + .01, (first + second) * .998)
    d = d / max(far, 1e-9)
    a = (first ** 2 - second ** 2 + reach ** 2) / (2 * reach)
    h = np.sqrt(max(first ** 2 - a ** 2, 0))
    p = np.asarray(pole, float) - d * np.dot(pole, d)
    p = unit(p)
    return root + d * a + p * h, root + d * reach


class Figure:
    """The joints of one kind of person."""

    def __init__(self, hip, chest, neck, shoulder, arm, forearm, thigh, shin, ankle):
        ## Half the width of the hips and how high they are when standing, the
        ## heights of the joints of the spine, where the shoulders are, and
        ## how long everything is.
        self.hip = np.array(hip, float)
        self.chest = np.array(chest, float)
        self.neck = np.array(neck, float)
        self.shoulder = np.array(shoulder, float)
        self.arm, self.forearm = arm, forearm
        self.thigh, self.shin, self.ankle = thigh, shin, ankle
        self.bind = self.pose(self._bound())

    def _bound(self):
        k = np.sin(np.pi / 4) * self.thigh
        knee = [self.hip[0] + .012, self.hip[1] - k, k]
        foot = [knee[0], knee[1] - self.shin, knee[2]]
        out = rot([0, 0, 1], .62) @ pitch(-.22)
        elbow = self.shoulder + out @ [0, -self.arm, 0]
        hand = elbow + rot([0, 0, 1], .50) @ pitch(-.75) @ [0, -self.forearm, 0]
        return dict(pelvis=[0, self.hip[1], 0], feet=[foot, self._other(foot)],
                    hands=[hand, self._other(hand)], elbows=[[.6, -.2, -1], [-.6, -.2, -1]],
                    space='world', flat=1.0)

    @staticmethod
    def _other(p):
        return [-p[0], p[1], p[2]]

    def pose(self, p):
        """Turns and places of all bones. `p` may say:

        pelvis      where the middle between the hips is
        lean, turn, tilt
                    of the pelvis; `spine` the same three of the chest on top
                    of that, `head` those of the head (seen from the chest)
        hands       where the wrists are, seen from `space`: 'world', 'pelvis',
                    'chest' or 'head', one for both or one each
        elbows      to which side the elbows bend, seen from the chest
        palms       which way the thumbs' side of the hands points
        wrists      where the fingers point, or None to go on like the forearm
        feet        where the ankles are
        knees       to which side the knees bend
        toes        how far each foot is turned out
        heels       how far each heel is lifted, in radians
        """
        hips = yaw(p.get('turn', 0)) @ pitch(p.get('lean', 0)) @ roll(p.get('tilt', 0))
        pelvis = np.array(p['pelvis'], float)
        s = p.get('spine', (0, 0, 0))
        chest = hips @ yaw(s[1]) @ pitch(s[0]) @ roll(s[2])
        middle = np.array([0, self.hip[1], 0])
        at_chest = pelvis + hips @ (self.chest - middle)
        h = p.get('head', (0, 0, 0))
        head = chest @ yaw(h[1]) @ pitch(h[0]) @ roll(h[2])
        at_neck = at_chest + chest @ (self.neck - self.chest)
        out = {'PELVIS': (hips, pelvis, middle), 'CHEST': (chest, at_chest, self.chest),
               'HEAD': (head, at_neck, self.neck)}
        spaces = {'world': (np.eye(3), np.zeros(3)), 'pelvis': (hips, pelvis),
                  'chest': (chest, at_chest), 'head': (head, at_neck)}
        joints = {}
        for i, side in enumerate('LR'):
            sign = 1 - 2 * i
            space = p.get('space', 'world')
            turn_, at = spaces[space if isinstance(space, str) else space[i]]
            shoulder = self.shoulder * [sign, 1, 1]
            up = p.get('shrug', 0)
            up = up if np.isscalar(up) else up[i]
            root = at_chest + chest @ (shoulder - self.chest + [0, up, 0])
            goal = at + turn_ @ np.array(p['hands'][i], float)
            pole = chest @ np.array(p.get('elbows', [[.5, -.6, -1], [-.5, -.6, -1]])[i], float)
            elbow, wrist = bend(root, goal, self.arm, self.forearm, pole)
            side_of = chest @ np.array([0, 0, 1.0])
            # The front of the upper arm is where the elbow does not point.
            front = unit(unit(wrist - elbow) + unit(root - elbow) * .3)
            a = limb(elbow - root, front if np.linalg.norm(
                np.cross(front, elbow - root)) > .02 else side_of)
            thumb = p.get('palms')
            thumb = chest @ np.array(thumb[i], float) if thumb is not None else a[:, 2]
            f = limb(wrist - elbow, thumb)
            point = p.get('wrists')
            point = point[i] if point is not None else None
            if point is None:
                w = f
            else:
                w = limb(turn_ @ np.array(point, float), thumb)
            joints[side] = (root, elbow, wrist)
            out['ARM_' + side] = (a, root, None)
            out['FOREARM_' + side] = (f, elbow, None)
            out['HAND_' + side] = (w, wrist, None)

            root = pelvis + hips @ [sign * self.hip[0], 0, 0]
            ankle = np.array(p['feet'][i], float)
            pole = p.get('knees', [[.12, .2, 1], [-.12, .2, 1]])[i]
            knee, ankle = bend(root, ankle, self.thigh, self.shin, pole)
            t = limb(knee - root, np.array([0, .5, 1.0]) if abs(knee[1] - root[1]) < .3
                     else np.array([0, 0, 1.0]))
            n = limb(ankle - knee, [sign * .1, 0, 1])
            toes = p.get('toes', (.16, .16))[i]
            heel = p.get('heels', (0, 0))[i]
            out['THIGH_' + side] = (t, root, None)
            out['SHIN_' + side] = (n, knee, None)
            out['FOOT_' + side] = (yaw(sign * toes) @ pitch(heel), ankle, None)
        self.last = joints
        return out

    def matrices(self, p):
        """How each bone moves the mesh out of the pose it is bound in, as
        (turn, move) with x -> turn x + move."""
        now = self.pose(p)
        found = []
        for name in BONES:
            r0, a0, _ = self.bind[name]
            r1, a1, _ = now[name]
            r = r1 @ r0.T
            found.append((r, a1 - r @ a0))
        return found

    def at(self, name):
        """Where a joint is in the pose the mesh is bound in."""
        return self.bind[name][1]


def quaternion(r):
    """(x, y, z, w) of a rotation matrix."""
    k = np.array([
        [r[0, 0] - r[1, 1] - r[2, 2], 0, 0, 0],
        [r[0, 1] + r[1, 0], r[1, 1] - r[0, 0] - r[2, 2], 0, 0],
        [r[0, 2] + r[2, 0], r[1, 2] + r[2, 1], r[2, 2] - r[0, 0] - r[1, 1], 0],
        [r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1], r[0, 0] + r[1, 1] + r[2, 2]]])
    values, vectors = np.linalg.eigh(k / 3)
    return vectors[:, values.argmax()]


ADULT = Figure(hip=[.095, .92, 0], chest=[0, 1.12, -.005], neck=[0, 1.49, -.012],
               shoulder=[.172, 1.385, -.012], arm=.285, forearm=.25, thigh=.425, shin=.41,
               ankle=.085)
## About eight years old: a big head on a slight body.
CHILD = Figure(hip=[.072, .655, 0], chest=[0, .80, -.004], neck=[0, 1.045, -.010],
               shoulder=[.122, .975, -.010], arm=.200, forearm=.175, thigh=.300, shin=.285,
               ankle=.070)
FIGURES = [ADULT, CHILD]
