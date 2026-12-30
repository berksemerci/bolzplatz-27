# SPDX-License-Identifier: GPL-2.0-or-later
"""The body of a player: where the joints are, and the sculpted limbs.

The joints are those of `PlayerMesh` in the game (godot/match/player_mesh.gd);
a change here has to be made there as well.

Arms are sculpted hanging straight down with the shoulder at the origin, the
thumb to the front and the palm towards the body, exactly as the arm bones of
the game see them. `arm_out` swings them away from the body into the pose the
mesh is bound in, which leaves the armpit open for the shirt.
"""
import numpy as np

from fields import (Field, bump, capsule, ellipsoid, noise, pillar, smoothstep, tube,
                    turn)

HIPS = np.array([0.0, 0.96, 0.0])
CHEST = np.array([0.0, 1.12, 0.0])
HEAD = np.array([0.0, 1.50, -0.012])
SHOULDER = np.array([0.176, 1.405, -0.012])
UPPER_ARM, FOREARM = 0.295, 0.257
HIP = np.array([0.095, 0.92, 0.0])
THIGH, SHIN = 0.425, 0.41
ANKLE = 0.085
KNEE_Y = HIP[1] - THIGH
TOE_AT = np.array([0.105, 0.03, 0.105])

## The collar lies around the neck in a plane that leans forward: it is this
## high above the middle of the neck, and as much lower for each metre further
## forward.
COLLAR, LEAN = 1.505, 0.50
NECK_Z = -0.026


def collar_height(y, z):
    """The height of a point as the collar counts it."""
    return y + (z - NECK_Z) * LEAN


## How far the arms are away from the body in the pose of the mesh, in radians.
ARM = 0.66
_OUT = turn(0, 0, ARM)


def arm_out(p):
    """From the hanging left arm to its place in the pose of the mesh."""
    return np.asarray(p, float) @ _OUT.T + SHOULDER


def arm_in(p):
    """The way back: any point as the left arm sees it, mirrored if it is on
    the right."""
    q = np.asarray(p, float).copy()
    q[..., 0] = np.abs(q[..., 0])
    return (q - SHOULDER) @ _OUT


def to_game(p):
    """From the axes we sculpt in to those of the game: he looks along -z and
    his right hand is at +x."""
    return np.asarray(p, float) * [-1, 1, -1]


# --- what the clothes are draped over ----------------------------------------

def torso(g):
    """Broad shoulders that slope down from the neck, a lean waist, chest and
    shoulder blades."""
    def lump(c, r, k, rotation=None):
        g.add(ellipsoid(c, r, rotation), k, 0.04)

    def rod(a, b, r0, r1, k):
        g.add(capsule(a, b, r0, r1), k, 0.04)

    lump([0, 0.945, -0.004], [0.160, 0.110, 0.106], 0)
    lump([0, 1.060, 0.000], [0.134, 0.150, 0.098], 0.06)
    lump([0, 1.235, -0.004], [0.157, 0.185, 0.111], 0.06)
    lump([0.076, 1.318, 0.052], [0.088, 0.062, 0.048], 0.06)
    lump([0.074, 1.285, -0.050], [0.084, 0.130, 0.056], 0.06)
    lump([0.114, 1.265, -0.020], [0.054, 0.112, 0.072], 0.05)
    rod([0, 1.420, -0.022], [0.140, 1.392, -0.014], 0.060, 0.050, 0.05)
    # The neck, and the muscle that runs from it out to the shoulder.
    rod([0, 1.42, -0.030], [0, 1.60, -0.024], 0.064, 0.058, 0.04)
    rod([0.024, 1.520, -0.042], [0.148, 1.434, -0.026], 0.026, 0.026, 0.040)
    # The seat.
    lump([0.066, 0.905, -0.052], [0.080, 0.090, 0.074], 0.03)


## The left leg of somebody who plays football: height, how far the skin is
## from the bones towards the other leg, outwards, to the front and to the
## back, and how square it is there. Around the thigh that makes 52 cm, around
## the knee 37, the calf 38 and above the ankle 23.
LEG = [[.070, .0330, .0320, .0380, .0440, 2.0], [.100, .0320, .0310, .0370, .0440, 2.0],
       [.130, .0310, .0305, .0365, .0430, 2.1], [.160, .0325, .0320, .0370, .0435, 2.1],
       [.210, .0375, .0370, .0395, .0475, 2.05], [.260, .0460, .0450, .0425, .0560, 2.0],
       [.310, .0555, .0540, .0445, .0660, 2.0], [.350, .0590, .0590, .0460, .0705, 2.05],
       [.385, .0570, .0590, .0475, .0680, 2.1], [.420, .0525, .0545, .0500, .0610, 2.2],
       [.450, .0515, .0520, .0550, .0570, 2.25], [.475, .0530, .0525, .0590, .0570, 2.25],
       [.500, .0545, .0530, .0610, .0580, 2.2], [.525, .0560, .0535, .0610, .0590, 2.15],
       [.555, .0600, .0560, .0630, .0610, 2.1], [.600, .0655, .0620, .0710, .0660, 2.05],
       [.650, .0700, .0700, .0800, .0730, 2.0], [.710, .0750, .0770, .0870, .0800, 2.0],
       [.780, .0790, .0810, .0900, .0850, 2.0], [.850, .0800, .0820, .0880, .0900, 2.0],
       [.920, .0700, .0780, .0800, .0850, 2.0], [.975, .0300, .0300, .0300, .0300, 2.0]]


def leg(g, x=0.0):
    """The bare left leg from the hip to the ankle."""
    def lump(c, r, k, rotation=None):
        g.add(ellipsoid(c, r, rotation), k, 0.02)

    c = HIP[0]
    g.add(pillar(LEG, c), 0, .03)
    # The muscles above the knee: the inner one reaches further down.
    g.brush([c - .042, .562, .034], [.017, .032, .022], .0070)
    g.brush([c + .043, .604, .028], [.016, .038, .022], .0050)
    g.brush([c + .002, .552, .062], [.015, .022, .014], -.0036)
    g.groove([[c + .052, .72, .010, -.0012], [c + .052, .60, .004, -.0022],
              [c + .050, .53, -.004, -.0010]], .009)
    # The knee: the cap with a hollow on each side, the tendon below it and
    # the bone it ends on, the tendons of the back of the thigh.
    g.add(ellipsoid([c, KNEE_Y + .013, .0560], [.0200, .0235, .0115]), .014, .02)
    for s in (-1, 1):
        g.brush([c + s * .031, KNEE_Y + .010, .046], [.0095, .0220, .0140], -.0036)
        g.brush([c + s * .017, KNEE_Y - .022, .054], [.0090, .0100, .0110], .0014)
        g.groove([[c + s * .036, .560, -.046, .001], [c + s * .034, .505, -.048, .0030],
                  [c + s * .032, .460, -.044, .0010]], .009)
    g.groove([[c, KNEE_Y - .006, .060, .0004], [c, KNEE_Y - .030, .056, .0018],
              [c, KNEE_Y - .050, .053, .0030]], .0085)
    g.brush([c, KNEE_Y - .002, -.060], [.020, .036, .014], -.0040)
    # The edge of the shin, the two halves of the calf, the tendon of the heel.
    g.groove([[c - .004, .43, .048, .0010], [c - .006, .30, .042, .0022],
              [c - .004, .16, .036, .0012]], .010)
    g.groove([[c + .001, .42, -.062, -.0006], [c + .001, .36, -.071, -.0022],
              [c + .001, .29, -.064, -.0016]], .008)
    g.brush([c - .034, .345, -.040], [.018, .050, .024], .0030)
    g.brush([c + .032, .372, -.034], [.018, .046, .024], .0022)
    for s in (-1, 1):
        g.brush([c + s * .021, .125, -.034], [.0100, .0420, .0140], -.0045)
    for s, y in ((-1, .098), (1, .088)):
        lump([c + s * .0285, y, -.002], [.0100, .0140, .0120], .012)


## The left arm in the same way, hanging down with the thumb to the front:
## 31 cm around the middle of the upper arm, 27 below the elbow, 17 at the
## wrist. Heights are counted from the shoulder.
ARM_SECTIONS = [[-.600, .0060, .0060, .0120, .0120, 2.0], [-.576, .0170, .0170, .0260, .0250, 2.2],
                [-.552, .0205, .0210, .0290, .0280, 2.2],
                [-.530, .0215, .0220, .0290, .0275, 2.2], [-.500, .0245, .0255, .0305, .0285, 2.1],
                [-.460, .0300, .0320, .0345, .0310, 2.05], [-.420, .0355, .0385, .0385, .0340, 2.0],
                [-.380, .0395, .0435, .0415, .0365, 2.0], [-.345, .0405, .0445, .0415, .0385, 2.0],
                [-.315, .0400, .0425, .0395, .0400, 2.05], [-.290, .0400, .0405, .0385, .0410, 2.1],
                [-.260, .0390, .0390, .0400, .0425, 2.05], [-.220, .0400, .0405, .0460, .0455, 2.0],
                [-.180, .0420, .0430, .0510, .0485, 2.0], [-.140, .0430, .0455, .0520, .0505, 2.0],
                [-.100, .0440, .0530, .0520, .0525, 2.0], [-.060, .0460, .0600, .0540, .0545, 2.0],
                [-.020, .0480, .0610, .0560, .0555, 2.0], [.020, .0420, .0520, .0500, .0490, 2.0],
                [.050, .0150, .0200, .0200, .0200, 2.0]]


def in_arm(f):
    """A shape made for the hanging arm, in the pose the mesh is bound in."""
    c, s = _OUT[0, 0], _OUT[1, 0]

    def g(x, y, z):
        u, v = x - SHOULDER[0], y - SHOULDER[1]
        return f(u * c + v * s, v * c - u * s, z - SHOULDER[2])

    return g


def body(cell=0.004):
    """The whole body in the pose the clothes are draped in."""
    g = Field([0, 0.0, -0.2], [0.72, 1.66, 0.2], cell, True)
    torso(g)
    leg(g)
    g.add(ellipsoid(SHOULDER + [.012, -.014, .000], [.058, .064, .060]), .04, .02)
    g.add(in_arm(pillar(ARM_SECTIONS)), .03)
    return g


# --- arms and hands -----------------------------------------------------------

## The fingers from the index to the little one: where they start across the
## hand, how long they are, how thick, and how far each joint bends.
FINGERS = [(.0325, .0860, .0096, .30), (.0110, .0940, .0098, .36),
           (-.0110, .0875, .0094, .44), (-.0315, .0690, .0083, .52)]
WRIST = -UPPER_ARM - FOREARM
KNUCKLES = WRIST - .099


def finger(z, length, radius, bend, scale=1.0, spread=0.0, start=0.0):
    """Points along a finger that curls towards the palm (-x)."""
    parts = np.array([.0, .46, .74, 1.0]) * length
    angle, p = 0.0, np.array([.0015, KNUCKLES + .006 * abs(z) / .03 + start, z])
    points = [[*(p + [.002, .020, 0]), radius * 1.15 * scale]]
    for i in range(4):
        points.append([*p, radius * scale * (1.06, 1.0, .92, .80)[i]])
        if i == 3:
            break
        angle += bend * (.8, 1.25, .75)[i]
        step = parts[i + 1] - parts[i]
        p = p + step * np.array([-np.sin(angle), -np.cos(angle), spread * np.sign(z)])
    return points


THUMB = [[-.0040, WRIST - .022, .0200, .0165], [-.0130, WRIST - .050, .0400, .0148],
         [-.0220, WRIST - .084, .0540, .0120], [-.0285, WRIST - .116, .0575, .0092]]


def arm(cell=0.0011):
    """The bare left arm with its hand, hanging down."""
    g = Field([-.095, WRIST - .205, -.080], [.080, .020, .090], cell)

    def lump(c, r, k, rotation=None):
        g.add(ellipsoid(c, r, rotation), k, .012)

    def rod(a, b, r0, r1, k):
        g.add(capsule(a, b, r0, r1), k, .012)

    e = -UPPER_ARM
    g.add(pillar(ARM_SECTIONS), 0, .012)
    # Biceps and triceps with the lines between them, and where the muscle of
    # the shoulder ends.
    g.brush([-.004, -.175, .046], [.022, .055, .014], .0030)
    g.brush([.010, -.130, -.044], [.020, .060, .014], .0026)
    g.brush([.040, -.150, .004], [.012, .026, .022], -.0024)
    g.groove([[.040, -.12, .012, 0], [.042, -.18, -.002, -.0020], [.039, -.25, -.006, -.0014],
              [.038, -.29, -.010, 0]], .010)
    g.groove([[-.040, -.10, .004, 0], [-.041, -.19, .004, -.0020], [-.038, -.26, .008, -.0004]],
             .010)
    # The elbow: the point at the back, a knob on each side, the hollow in
    # front that the tendon of the biceps runs into.
    lump([.001, e + .004, -.0330], [.0130, .0220, .0110], .020)
    g.brush([-.0400, e + .010, -.0060], [.0100, .0160, .0140], .0034)
    g.brush([.0400, e + .006, -.0080], [.0100, .0150, .0140], .0024)
    for s in (-1, 1):
        g.brush([s * .018, e - .004, -.0370], [.0080, .0200, .0080], -.0022)
    g.brush([-.002, e - .010, .040], [.0170, .0240, .0120], -.0028)
    # The muscles of the forearm: the long one on the side of the thumb starts
    # above the elbow; the edge of the ulna runs down the back.
    g.groove([[.030, e + .050, .020, .0004], [.030, e - .010, .028, .0032],
              [.022, e - .080, .034, .0026], [.012, e - .150, .032, .0004]], .013)
    g.groove([[.036, e - .020, .002, 0], [.036, e - .080, -.004, -.0016],
              [.028, e - .150, -.006, -.0010]], .007)
    g.groove([[.004, e - .030, -.040, -.0006], [.006, e - .110, -.035, -.0016],
              [.008, e - .200, -.028, -.0006]], .007)
    # A vein, the tendons above the wrist, the knob of the ulna.
    g.groove([[.026, e - .02, .030, 0], [.026, e - .10, .024, .0009], [.0175, e - .18, .020, .0012],
              [.0140, WRIST, .014, .0008]], .0032)
    for z in (-.004, .006):
        g.groove([[-.024, WRIST + .075, z, 0], [-.0215, WRIST + .030, z, .0015],
                  [-.0190, WRIST + .004, z, .0008]], .0032)
    g.brush([.0160, WRIST + .020, -.0230], [.0085, .0110, .0085], .0042)

    # The back of the hand and the palm with its two cushions.
    for z in (-.0290, -.0098, .0098, .0290):
        rod([0, WRIST - .013, z * .64], [.0015, KNUCKLES + .004, z], .0138, .0117, .012)
    lump([-.0110, WRIST - .043, .0215], [.0142, .0360, .0180], .012)
    lump([-.0098, WRIST - .048, -.0205], [.0125, .0410, .0152], .012)
    g.brush([-.0205, WRIST - .063, .001], [.011, .026, .013], -.0026)
    for z, length, radius, bend in FINGERS:
        g.add(tube(finger(z, length, radius, bend), 6), .0045, .012)
        g.groove([[.0150, WRIST - .022, z * .55, .0], [.0150, WRIST - .060, z * .8, .0012],
                  [.0138, KNUCKLES + .009, z, .0013]], .0030)
        g.brush([.0135, KNUCKLES + .001, z], [.0065, .0075, .0065], .0018)
        joints = finger(z, length, radius, bend)
        for k in (2, 3):
            c = np.array(joints[k][:3]) + [radius * .8, 0, 0]
            g.brush(c, [.0045, .0045, .0055], .0007)
            for s in (-1, 1):
                g.groove([[c[0] + .001, c[1] + s * .0017, z - .0055, -.0004],
                          [c[0] + .002, c[1] + s * .0020, z, -.0006],
                          [c[0] + .001, c[1] + s * .0017, z + .0055, -.0004]], .0010)
        nail(g, joints[-2][:3], joints[-1][:3], radius, np.array([1.0, 0, 0]))
    g.add(tube(THUMB, 6), .0090, .012)
    lump([-.0088, WRIST - .044, .0300], [.0132, .0305, .0142], .013)
    nail(g, THUMB[-2][:3], THUMB[-1][:3], .0108, np.array([.45, -.05, .9]))
    x, y, z = g.grid()
    near = np.abs(g.d) < .004
    p = [np.broadcast_to(q, g.d.shape)[near] for q in (x, y, z)]
    g.d[near] -= (.0005 * (noise(*[q * 60 for q in p], 3) - .5)).astype(g.d.dtype)
    return g


def nail(g, a, b, radius, up):
    """A finger nail on the end of the finger that goes from `a` to `b`."""
    a, b = np.array(a), np.array(b)
    along = (b - a) / np.linalg.norm(b - a)
    up = up - along * (up @ along)
    up /= np.linalg.norm(up)
    side = np.cross(along, up)
    r = np.stack([side, along, up], 1)
    c = b - along * .0005 + up * radius * .50
    g.add(ellipsoid(c, [radius * .62, radius * .85, radius * .36], r), .0008, .006)


def lower_leg(cell=0.0013):
    """The bare left leg as it shows between the shorts and the sock."""
    g = Field([.015, .36, -.10], [.185, .86, .11], cell)
    leg(g)
    x, y, z = g.grid()
    near = np.abs(g.d) < .005
    p = [np.broadcast_to(q, g.d.shape)[near] for q in (x, y, z)]
    g.d[near] -= (.0010 * (noise(*[q * 38 for q in p], 5) - .5)).astype(g.d.dtype)
    return g
