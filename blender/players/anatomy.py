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

from fields import Field, bump, capsule, ellipsoid, noise, smax, smoothstep, tube, turn

HIPS = np.array([0.0, 0.96, 0.0])
CHEST = np.array([0.0, 1.12, 0.0])
HEAD = np.array([0.0, 1.50, -0.012])
SHOULDER = np.array([0.174, 1.388, -0.012])
UPPER_ARM, FOREARM = 0.285, 0.25
HIP = np.array([0.095, 0.92, 0.0])
THIGH, SHIN = 0.425, 0.41
ANKLE = 0.085
KNEE_Y = HIP[1] - THIGH
TOE_AT = np.array([0.105, 0.03, 0.105])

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
    """Broad shoulders, a lean waist, chest and shoulder blades."""
    def lump(c, r, k, rotation=None):
        g.add(ellipsoid(c, r, rotation), k, 0.04)

    def rod(a, b, r0, r1, k):
        g.add(capsule(a, b, r0, r1), k, 0.04)

    lump([0, 0.945, -0.004], [0.142, 0.095, 0.100], 0)
    lump([0, 1.060, 0.000], [0.128, 0.150, 0.094], 0.06)
    lump([0, 1.230, -0.004], [0.152, 0.180, 0.108], 0.06)
    lump([0.074, 1.305, 0.050], [0.086, 0.060, 0.048], 0.06)
    lump([0.072, 1.270, -0.048], [0.082, 0.130, 0.054], 0.06)
    lump([0.110, 1.250, -0.020], [0.052, 0.110, 0.070], 0.05)
    rod([0, 1.405, -0.022], [0.138, 1.374, -0.014], 0.060, 0.050, 0.05)
    rod([0, 1.40, -0.022], [0, 1.52, -0.022], 0.052, 0.050, 0.04)
    rod([0.02, 1.475, -0.03], [0.122, 1.406, -0.020], 0.036, 0.034, 0.03)
    # The seat.
    lump([0.066, 0.905, -0.052], [0.078, 0.088, 0.070], 0.03)


def leg(g, x=0.0):
    """The bare left leg from the hip to the ankle."""
    def lump(c, r, k, rotation=None):
        g.add(ellipsoid(c, r, rotation), k, 0.02)

    g.add(capsule([.093, .92, -.006], [.095, KNEE_Y, -.002], .079, .049), .03, .03)
    lump([.123, .710, .012], [.040, .150, .046], .03)
    lump([.097, .725, .034], [.042, .160, .040], .03)
    lump([.070, .588, .026], [.028, .060, .030], .018)
    lump([.122, .605, .022], [.025, .058, .028], .018)
    lump([.108, .700, -.036], [.036, .150, .038], .025)
    lump([.076, .705, -.036], [.036, .145, .038], .025)
    lump([.064, .800, -.006], [.045, .110, .058], .03)
    # Knee: the block of the joint, the cap, the lump below it, the hollows
    # beside the cap and the tendons behind.
    lump([.095, KNEE_Y - .004, -.002], [.0465, .056, .0470], .02)
    lump([.095, KNEE_Y + .004, .0360], [.0235, .0280, .0150], .012)
    lump([.095, .443, .0315], [.0150, .0220, .0130], .012)
    for s in (-1, 1):
        g.brush([.095 + s * .029, KNEE_Y + .010, .036], [.010, .022, .014], -.0038)
        g.brush([.095 + s * .024, KNEE_Y - .030, .036], [.010, .012, .012], -.0025)
        g.groove([[.095 + s * .032, .545, -.034, .002], [.095 + s * .029, .495, -.036, .003],
                  [.095 + s * .026, .450, -.034, .001]], .010)
    g.brush([.095, KNEE_Y - .005, -.050], [.016, .035, .014], -.0050)
    # Lower leg.
    g.add(capsule([.095, KNEE_Y - .02, -.004], [.095, ANKLE, -.008], .0440, .0300), .02, .03)
    lump([.0785, .365, -.028], [.0340, .090, .0390], .022)
    lump([.1115, .380, -.026], [.0310, .085, .0360], .022)
    g.groove([[.090, .43, .040, .0015], [.089, .30, .036, .0030], [.091, .16, .026, .0020]], .010)
    g.groove([[.095, .22, -.040, -.001], [.095, .13, -.044, .004], [.095, .08, -.050, .003]], .010)
    for s, y in ((-1, .098), (1, .088)):
        lump([.095 + s * .0290, y, -.002], [.0110, .0150, .0130], .010)


def body(cell=0.004):
    """The whole body in the pose the clothes are draped in."""
    g = Field([0, 0.0, -0.2], [0.72, 1.6, 0.2], cell, True)
    torso(g)
    leg(g)

    def rod(a, b, r0, r1, k):
        a, b = arm_out(np.array(a)), arm_out(np.array(b))
        g.add(capsule(a, b, r0, r1), k, 0.02)

    g.add(ellipsoid(SHOULDER + [.010, -.012, .002], [.056, .066, .060]), .03, .02)
    rod([0, 0, 0], [0, -UPPER_ARM, 0], .046, .038, .03)
    rod([0, -.09, .012], [0, -.21, .012], .036, .033, .03)
    rod([0, -.08, -.014], [0, -.20, -.014], .036, .033, .03)
    rod([0, -UPPER_ARM, 0], [0, -UPPER_ARM - FOREARM, 0], .037, .026, .02)
    return g


# --- arms and hands -----------------------------------------------------------

## The fingers from the index to the little one: where they start across the
## hand, how long they are, how thick, and how far each joint bends.
FINGERS = [(.0300, .0735, .0086, .30), (.0102, .0800, .0088, .36),
           (-.0100, .0745, .0084, .44), (-.0288, .0590, .0074, .52)]
WRIST = -UPPER_ARM - FOREARM
KNUCKLES = WRIST - .092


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


THUMB = [[-.0040, WRIST - .022, .0190, .0150], [-.0125, WRIST - .048, .0375, .0135],
         [-.0205, WRIST - .078, .0500, .0108], [-.0265, WRIST - .108, .0530, .0082]]


def arm(cell=0.0011):
    """The bare left arm with its hand, hanging down."""
    g = Field([-.085, WRIST - .185, -.075], [.075, .075, .080], cell)

    def lump(c, r, k, rotation=None):
        g.add(ellipsoid(c, r, rotation), k, .012)

    def rod(a, b, r0, r1, k):
        g.add(capsule(a, b, r0, r1), k, .012)

    e = -UPPER_ARM
    g.add(tube([[.004, .010, 0, .046], [.005, -.060, 0, .0475], [.003, -.120, 0, .0440],
                [.001, -.200, -.001, .0405], [0, e + .02, -.002, .0365], [0, e - .02, 0, .0368],
                [.002, e - .065, .002, .0385], [.002, e - .120, .002, .0345],
                [.001, e - .175, .001, .0275], [0, WRIST + .025, 0, .0225],
                [0, WRIST - .005, 0, .0205]], 8), 0, .012)
    lump([.012, -.050, .002], [.044, .095, .052], .025)
    lump([-.003, -.165, .0165], [.0320, .090, .0290], .025)
    lump([.003, -.140, -.0195], [.0330, .100, .0290], .025)
    lump([.0, e + .010, -.0240], [.016, .036, .0130], .018)
    lump([.0, e - .006, -.0290], [.0110, .0150, .0095], .012)
    lump([.0120, e - .055, .0135], [.0260, .090, .0270], .025)
    lump([-.0110, e - .068, -.0040], [.0260, .095, .0300], .025)
    g.soften(6)
    # Grooves between the muscles, the tendons above the wrist, a vein.
    g.groove([[.030, -.09, .012, 0], [.034, -.17, -.001, -.0022], [.031, -.24, -.002, -.001]], .009)
    g.groove([[-.030, -.10, -.002, 0], [-.032, -.19, .002, -.0022], [-.026, -.26, .008, 0]], .009)
    g.groove([[.024, e - .02, .024, 0], [.022, e - .10, .020, .0009], [.0145, e - .17, .017, .0012],
              [.0125, WRIST, .013, .0008]], .0032)
    for z in (-.004, .005):
        g.groove([[-.022, WRIST + .075, z, 0], [-.0190, WRIST + .030, z, .0014],
                  [-.0170, WRIST + .004, z, .0008]], .0032)
    lump([0, WRIST + .010, 0], [.0195, .040, .0280], .012)
    lump([.0125, WRIST + .016, -.0180], [.0080, .0110, .0085], .008)

    # The back of the hand and the palm with its two cushions.
    for z in (-.0265, -.0090, .0090, .0265):
        rod([0, WRIST - .012, z * .62], [.0015, KNUCKLES + .004, z], .0128, .0108, .011)
    lump([-.0100, WRIST - .040, .0200], [.0130, .0330, .0165], .011)
    lump([-.0090, WRIST - .044, -.0190], [.0115, .0380, .0140], .011)
    g.brush([-.0190, WRIST - .058, .001], [.010, .024, .012], -.0024)
    for z, length, radius, bend in FINGERS:
        g.add(tube(finger(z, length, radius, bend), 6), .0045, .012)
        g.groove([[.0140, WRIST - .020, z * .55, .0], [.0140, WRIST - .055, z * .8, .0011],
                  [.0128, KNUCKLES + .008, z, .0012]], .0028)
        g.brush([.0125, KNUCKLES + .001, z], [.006, .007, .006], .0016)
        joints = finger(z, length, radius, bend)
        for k in (2, 3):
            c = np.array(joints[k][:3]) + [radius * .8, 0, 0]
            g.brush(c, [.004, .004, .005], .0006)
            for s in (-1, 1):
                g.groove([[c[0] + .001, c[1] + s * .0016, z - .005, -.0004],
                          [c[0] + .002, c[1] + s * .0018, z, -.0006],
                          [c[0] + .001, c[1] + s * .0016, z + .005, -.0004]], .0009)
        nail(g, joints[-2][:3], joints[-1][:3], radius, np.array([1.0, 0, 0]))
    g.add(tube(THUMB, 6), .0080, .012)
    lump([-.0080, WRIST - .040, .0280], [.0120, .0280, .0130], .012)
    nail(g, THUMB[-2][:3], THUMB[-1][:3], .0098, np.array([.45, -.05, .9]))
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


# --- the shape of a woman ------------------------------------------------------

def womanly(p):
    """The same figure with a woman's build: narrower shoulders and waist,
    a softer chest, a rounder hip, slimmer limbs. The joints stay where they
    are, so both hang on the same bones."""
    p = np.asarray(p, float)
    x, y, z = p.T
    side = np.where(x < 0, -1.0, 1.0)
    ax = np.abs(x)
    a = arm_in(p)
    along = -a[:, 1]
    on_arm = smoothstep(-.030, .030, ax - (.150 + (1.42 - y) * .2)) * (along > -.09) * (ax > .13)
    levels = [.0, .78, .88, .97, 1.04, 1.11, 1.20, 1.30, 1.40, 1.45, 1.60]
    wide = np.interp(y, levels, [1, 1.0, 1.035, 1.010, .935, .900, .920, .942, .952, .930, .930])
    deep = np.interp(y, levels, [1, 1.0, 1.02, .985, .915, .885, .900, .915, .920, .930, .930])
    g = np.stack([x * wide, y, -.012 + (z + .012) * deep], 1)
    g[:, 2] += (.0215 * np.exp(-((y - 1.268) / .062) ** 2 - (np.maximum(0, ax - .040) / .058) ** 2)
                * smoothstep(.0, .055, z))
    g[:, 2] -= .006 * bump(y - 1.16, .05) * -smoothstep(.02, .07, z) * -1
    g[:, 2] -= .008 * bump(y - .915, .055) * smoothstep(-.02, -.07, z)

    # Arms get thinner about their bone, and the shoulder comes in a little.
    k = np.interp(along, [-.08, 0, .10, .285, .42, .52, .56, .75],
                  [.90, .885, .86, .86, .86, .87, .90, .91])
    b = np.stack([a[:, 0] * k, a[:, 1], a[:, 2] * k], 1)
    b = arm_out(b)
    b[:, 0] = side * (b[:, 0] - .006 * smoothstep(.10, -.02, along))
    q = g * (1 - on_arm)[:, None] + b * on_arm[:, None]

    on_leg = smoothstep(.86, .74, y) * (ax < .32)
    m = np.interp(y, [0, .06, .14, .30, .50, .74, .86], [.93, .93, .92, .92, .915, .95, 1])
    middle = side * HIP[0]
    q[:, 0] += on_leg * (middle + (x - middle) * m - q[:, 0])
    q[:, 2] += on_leg * (z * m - q[:, 2])
    return q
