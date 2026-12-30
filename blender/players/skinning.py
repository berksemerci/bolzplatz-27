# SPDX-License-Identifier: GPL-2.0-or-later
"""How the figure hangs on its bones.

The first thirteen bones are those the poses of the game are made of. The
others are helpers that the game puts halfway between two of them: a joint
that is shared out over three bones keeps its thickness when it bends, which
two bones alone cannot do. A hand that turns over takes the forearm along,
halfway in its middle (TWIST) and all the way at the wrist (WRIST), as the two
bones in there do. `PlayerMesh` in the game lists the same bones in
the same order.
"""
import numpy as np

import anatomy as A
from fields import smoothstep

BONES = ['HIPS', 'CHEST', 'HEAD', 'ARM_L', 'FOREARM_L', 'ARM_R', 'FOREARM_R', 'THIGH_L', 'SHIN_L',
         'FOOT_L', 'THIGH_R', 'SHIN_R', 'FOOT_R', 'WAIST', 'NECK', 'SHOULDER_L', 'SHOULDER_R',
         'ELBOW_L', 'ELBOW_R', 'HAND_L', 'HAND_R', 'GROIN_L', 'GROIN_R', 'KNEE_L', 'KNEE_R',
         'TOES_L', 'TOES_R', 'TWIST_L', 'TWIST_R', 'WRIST_L', 'WRIST_R']
INDEX = {name: i for i, name in enumerate(BONES)}


def bind_pose(name):
    """Where a bone is while the mesh is bound, as a 4x4 matrix in the axes of
    the game. Only the arms are turned: they are held away from the body."""
    limb, side = (name[:-2], name[-1]) if name[-2:] in ('_L', '_R') else (name, 'L')
    down = np.array([0, -1.0, 0])
    at = {'HIPS': A.HIPS, 'CHEST': A.CHEST, 'WAIST': A.CHEST, 'HEAD': A.HEAD, 'NECK': A.HEAD,
          'SHOULDER': A.SHOULDER, 'ARM': A.SHOULDER,
          'FOREARM': A.arm_out(down * A.UPPER_ARM), 'ELBOW': A.arm_out(down * A.UPPER_ARM),
          'TWIST': A.arm_out(down * A.UPPER_ARM),
          'HAND': A.arm_out(down * (A.UPPER_ARM + A.FOREARM)),
          'WRIST': A.arm_out(down * (A.UPPER_ARM + A.FOREARM)),
          'THIGH': A.HIP, 'GROIN': A.HIP, 'SHIN': A.HIP + down * A.THIGH,
          'KNEE': A.HIP + down * A.THIGH, 'FOOT': A.HIP + down * (A.THIGH + A.SHIN),
          'TOES': A.TOE_AT}[limb]
    at = A.to_game(at) * ([1, 1, 1] if side == 'L' else [-1, 1, 1])
    m = np.eye(4)
    m[:3, 3] = at
    if limb in ('ARM', 'FOREARM', 'ELBOW', 'HAND', 'TWIST', 'WRIST'):
        # The left arm points to -x in the game.
        a = -A.ARM if side == 'L' else A.ARM
        m[:2, :2] = [[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]]
    return m


class Weights:
    """Shares of the bones for a number of points."""

    def __init__(self, count):
        self.w = np.zeros((count, len(BONES)))

    def take(self, bone, amount):
        """Gives a share to a bone, or to the one of a pair on whose side each
        point is."""
        if isinstance(bone, str):
            self.w[:, INDEX[bone]] += amount
        else:
            left, right, is_left = bone
            self.w[:, INDEX[left]] += amount * is_left
            self.w[:, INDEX[right]] += amount * ~is_left

    def best_four(self):
        """(bones, weights), four for each point."""
        i = np.argsort(-self.w, 1)[:, :4]
        w = np.take_along_axis(self.w, i, 1)
        w = w / w.sum(1, keepdims=True)
        w = np.where(w < .004, 0, w)
        w = w / w.sum(1, keepdims=True)
        return np.where(w > 0, i, 0), w


def _pair(name, left):
    return name + '_L', name + '_R', left


def _legs(out, share, p, left, follow=1.0, middle=.050, parted=False):
    """Hips, thigh, shin and foot for points of a leg or of a garment on it.
    `follow` is how far something loose goes along with the thigh, `middle`
    how far from the centre it takes to belong to one leg. Below the crotch
    what is `parted` belongs to one leg however near the centre it is."""
    x, y, z = p.T
    ax = np.abs(x)
    # The crease in front is where the thigh folds against the belly; at the
    # back the seat stays with the hips for longer.
    crease = .905 - .035 * smoothstep(.01, -.07, z) + .20 * np.maximum(0, ax - .10)
    one_leg = smoothstep(-.012, middle, ax)
    if parted:
        one_leg = np.maximum(one_leg, smoothstep(.785, .720, y))
    down = smoothstep(crease + .095, crease - .085, y) * one_leg * follow
    end = np.maximum(0, 2 * down - 1)
    begin = np.maximum(0, 1 - 2 * down)
    out.take('HIPS', share * begin)
    out.take(_pair('GROIN', left), share * (1 - begin - end))
    thigh = share * end
    knee = smoothstep(A.KNEE_Y + .062, A.KNEE_Y - .058, y)
    foot = smoothstep(.155, .085, y)
    on_shin = np.maximum(0, 2 * knee - 1)
    out.take(_pair('THIGH', left), thigh * np.maximum(0, 1 - 2 * knee))
    out.take(_pair('KNEE', left), thigh * (1 - np.maximum(0, 1 - 2 * knee) - on_shin))
    out.take(_pair('SHIN', left), thigh * on_shin * (1 - foot))
    out.take(_pair('FOOT', left), thigh * on_shin * foot)


def _arm(out, share, along, left):
    """Upper arm, forearm and hand by the distance from the shoulder."""
    elbow = smoothstep(A.UPPER_ARM - .062, A.UPPER_ARM + .062, along)
    on_forearm = np.maximum(0, 2 * elbow - 1)
    hand = smoothstep(-A.WRIST - .030, -A.WRIST + .012, along)
    out.take(_pair('ARM', left), share * np.maximum(0, 1 - 2 * elbow))
    out.take(_pair('ELBOW', left), share * (1 - np.maximum(0, 1 - 2 * elbow) - on_forearm))
    rest = share * on_forearm * (1 - hand)
    turn = np.clip((along - A.UPPER_ARM - .045) / (A.FOREARM - .075), 0, 1)
    out.take(_pair('FOREARM', left), rest * np.maximum(0, 1 - 2 * turn))
    out.take(_pair('TWIST', left), rest * (1 - np.abs(1 - 2 * turn)))
    out.take(_pair('WRIST', left), rest * np.maximum(0, 2 * turn - 1))
    out.take(_pair('HAND', left), share * on_forearm * hand)


def weights(part, rest):
    """(bones, weights) for the points of a part, given where they are in the
    pose the mesh is bound in."""
    p = np.asarray(rest, float)
    x, y, z = p.T
    left = x >= 0
    one = np.ones(len(p))
    out = Weights(len(p))
    if part in ('jersey', 'jersey_long'):
        a = A.arm_in(p)
        along, off = -a[:, 1], np.hypot(a[:, 0], a[:, 2])
        reach = smoothstep(-.050, .125, along) * smoothstep(.122, .070, off)
        end = np.maximum(0, 2 * reach - 1)
        begin = np.maximum(0, 1 - 2 * reach)
        out.take(_pair('SHOULDER', left), 1 - begin - end)
        _arm(out, end, along, left)
        up = smoothstep(.985, 1.255, y)
        legs = np.maximum(0, 1 - 2 * up)
        out.take('WAIST', begin * (1 - legs - np.maximum(0, 2 * up - 1)))
        out.take('CHEST', begin * np.maximum(0, 2 * up - 1))
        _legs(out, begin * legs, p, left, .88 - .33 * smoothstep(.0, -.07, z), .100)
    elif part == 'collar':
        out.take('CHEST', one)
    elif part == 'arm':
        _arm(out, one, -A.arm_in(p)[:, 1], left)
    elif part == 'glove':
        # The cuff turns with the hand, but bends with the sleeve inside it.
        hand = smoothstep(-A.WRIST - .050, -A.WRIST + .004, -A.arm_in(p)[:, 1])
        out.take(_pair('WRIST', left), 1 - hand)
        out.take(_pair('HAND', left), hand)
    elif part in ('shorts', 'leg', 'sock'):
        _legs(out, one, p, left, parted=True)
    elif part == 'boot':
        toes = smoothstep(.088, .128, z)
        out.take(_pair('FOOT', left), 1 - toes)
        out.take(_pair('TOES', left), toes)
    elif part == 'neck':
        # What the collar hides stays with the shirt, or it comes through it
        # when the player leans over.
        up = smoothstep(-.004, .110, A.collar_height(y, z) - A.COLLAR)
        out.take('CHEST', np.maximum(0, 1 - 2 * up))
        out.take('NECK', 1 - np.maximum(0, 1 - 2 * up) - np.maximum(0, 2 * up - 1))
        out.take('HEAD', np.maximum(0, 2 * up - 1))
    else:
        out.take('HEAD', one)
    return out.best_four()
