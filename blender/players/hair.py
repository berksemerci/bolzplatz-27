# SPDX-License-Identifier: GPL-2.0-or-later
"""Hair: locks that grow out of the scalp and run along it. Each style says
where its locks start, which way they go, how long they are and how far they
stand off. The colour is left to the game; what is kept is how light or dark
each lock is.

One set of hair fits every head, because all of them share the same skull.
"""
import numpy as np

from fields import F32, Field, noise, smoothstep, spline, unit
from head import MIDDLE, UP

## Where the hair of a bun or a pony tail is tied together.
TIE = np.array([0, .034, -.100])


def grow(head, roots, direction, length, height, steps=20, tight=True, pull=0.0):
    """The paths of locks. `direction(p, t)` is where they head for and
    `height(t)` how far they are off the scalp, for `t` from root to tip. A
    lock that is not `tight` hangs freely and only stays out of the head."""
    p = head.drop(roots, height(0))
    path = [p]
    for k in range(1, steps):
        t = k / (steps - 1)
        p = p + unit(direction(p, t)) * (length / (steps - 1))[:, None]
        for _ in range(2):
            up = height(t) - head.at(p)
            up = up if tight else np.where(up > 0, up, up * pull)
            p = p + head.normals(p) * up[:, None]
        path.append(p)
    return np.stack(path, 1)


def locks(head, paths, width, thickness, rng, ridges=4, around=12, tip=.12, middle=None,
          shade=1.0):
    """Meshes along the paths: flat, grooved, thinner towards the tip.
    `middle(paths)` gives what they lie around, if that is not the head.
    Returns (vertices, faces, shade)."""
    m, n, _ = paths.shape
    t = np.linspace(0, 1, n)
    along = unit(np.gradient(paths, axis=1))
    if middle is None:
        up = head.normals(paths.reshape(-1, 3)).reshape(m, n, 3)
    else:
        up = unit(paths - middle(paths))
    up = unit(up - along * (up * along).sum(2, keepdims=True))
    across = np.cross(along, up)
    shape = np.interp(t, [0, .25, .65, .9, 1], [.30, 1, .92, .5, tip])[None, :, None]
    a = np.arange(around) / around * 2 * np.pi
    phase = rng.uniform(0, 6.28, (m, 1, 1))
    size = rng.uniform(.8, 1.25, (m, 1, 1))
    twist = a[None, None] + rng.uniform(-.5, .5, (m, 1, 1)) * t[None, :, None]
    groove = (1 + .13 * np.sin(a[None, None] * ridges + phase)
              + .07 * np.sin(a[None, None] * (ridges + 3) + phase * 2 + t[None, :, None] * 3))
    x = np.cos(twist) * (width[:, None, None] * shape * groove * size)
    y = np.sin(twist) * (thickness[:, None, None] * shape * groove)
    v = paths[:, :, None] + across[:, :, None] * x[..., None] + up[:, :, None] * y[..., None]
    i = np.arange(m * n * around).reshape(m, n, around)
    j = np.roll(i, -1, 2)
    f = np.stack([i[:, :-1], j[:, :-1], j[:, 1:], i[:, 1:]], -1).reshape(-1, 4)
    light = (rng.uniform(.74, 1.22, (m, 1, 1))
             * np.interp(t, [0, .3, .8, 1], [.62, .95, 1.10, 1.22])[None, :, None]
             * (1 + .16 * np.sin(a[None, None] * ridges + phase + 1.2))
             * np.interp(np.sin(twist), [-1, .2], [.7, 1]))
    return v.reshape(-1, 3), f, np.clip(light, .3, 1.7).reshape(-1) * shade


def together(parts):
    v, f, c, o = [], [], [], 0
    for a, b, s in parts:
        v.append(a)
        f.append(np.asarray(b) + o)
        c.append(s)
        o += len(a)
    return np.concatenate(v), np.concatenate(f), np.concatenate(c)


def scatter(head, count, rng, area):
    """Evenly spread places on the scalp where `area` is positive."""
    i = np.arange(count) + .5
    f = np.arccos(1 - 2 * i / count)
    a = np.pi * (1 + 5 ** .5) * i
    q = np.stack([np.cos(a) * np.sin(f), np.cos(f), np.sin(a) * np.sin(f)], 1)
    q = (q + rng.normal(0, .5 / np.sqrt(count), (count, 3))) * [.074, .085, .094]
    q = head.drop(q + [0, MIDDLE + .028, -.012])
    return q[area(q) > 0]


def hairline(q, front, temple, side, neck):
    """Positive where hair grows. `front` is its height over the forehead,
    `temple` how far it draws back there, `side` how low it comes in front of
    the ear and `neck` how low at the back."""
    x, y, z = np.abs(q[:, 0]), q[:, 1] - MIDDLE, q[:, 2]
    a = np.arctan2(x, z + .015)
    line = np.interp(a, [0, .35, .75, 1.00, 1.12, 1.36, 1.46, 1.72, 2.0, 3.2],
                     [front, front - .001, front - .004 + temple, front - .024 + temple * .5,
                      side, side, .022, .020, -.016, neck])
    uneven = noise(q[:, 0] * 95 + 5, a * 0 + 1.5, a * 0 + 2.5, 17) - .5
    return y - line - .0042 * uneven * (a < 1.02)


def as_channel(m):
    """How far inside the hairline a point is, for a vertex colour: two
    centimetres to either side of one half."""
    return np.clip(.5 + m / .04, 0, 1)


def fringe(v):
    """The same for the skin of the forehead: small hairs grow a little way out
    of every hairline, the shader draws them. Not beside the ears."""
    a = np.arctan2(np.abs(v[:, 0]), v[:, 2] + .015)
    m = hairline(v, .064, .003, -.010, -.036)
    return as_channel(np.where(v[:, 1] > MIDDLE, m, -.02) - .03 * smoothstep(.92, 1.06, a))


def undercoat(head, area, thick, shade=.55, streaks=0.0):
    """The short, dark layer below the locks, as a shell on the scalp."""
    g = Field([0, MIDDLE - .10, -.125], [.1, 1.800, .13], .0016, True)
    x, y, z = g.grid()
    q = np.stack([np.broadcast_to(a, g.d.shape).ravel() for a in (x, y, z)], 1)
    d = head.at(q)
    m = area(q)
    grain = 0
    if streaks:
        a = q[:, 2] + (q[:, 1] - MIDDLE) * .35
        grain = streaks * (noise(a * 900, q[:, 1] * 130, q[:, 0] * 260, 31) - .5)
    shell = np.maximum(d - thick * smoothstep(-.002, .010, m) - grain + .0012, -m * .7 - .0005)
    g.d = np.maximum(shell, -(d + .004)).reshape(g.d.shape).astype(F32)
    v, f = g.mesh()
    light = np.full(len(v), shade)
    if streaks:
        a = v[:, 2] + (v[:, 1] - MIDDLE) * .35
        light = shade * (.70 + .60 * noise(a * 1500, v[:, 1] * 130, v[:, 0] * 300, 33))
    return v, f, light


# --- styles ---------------------------------------------------------------------------

AREA = {
    'short': lambda q: hairline(q, .066, .005, -.012, -.040),
    'cropped': lambda q: hairline(q, .064, .004, -.010, -.036),
    'curls': lambda q: hairline(q, .062, .002, -.004, -.040),
    'bun': lambda q: hairline(q, .064, .001, .004, -.036),
    'long': lambda q: hairline(q, .064, .001, .004, -.036),
    'parted': lambda q: hairline(q, .065, .006, -.014, -.040),
    'afro': lambda q: hairline(q, .062, .001, -.002, -.038),
}


def cropped(head, rng):
    """Clipped to a few millimetres, a little longer on top."""
    area = AREA['cropped']
    parts = [undercoat(head, area, .0046, .80, .0012)]
    q = scatter(head, 5200, rng, area)
    n = len(q)
    h = q[:, 1] - MIDDLE
    top = smoothstep(.030, .085, h)
    lean = rng.normal(0, .30, (n, 3))
    side = np.sign(q[:, 0])
    paths = grow(head, q, lambda p, t: np.stack(
        [.25 * side * top, -.45 * (1 - top), .55 * top - .75 * (1 - top)], 1) + lean,
        np.interp(h, [-.04, .03, .09], [.0050, .0075, .0120]) * rng.uniform(.8, 1.2, n),
        lambda t: (.0012 + .0030 * top) * (.5 + 1.2 * t) + .0016, 5)
    parts.append(locks(head, paths, np.full(n, .0014), np.full(n, .0009), rng, 3, 6, .2))
    return together(parts)


def _short_sides(head, rng, q):
    """The clipped hair at the sides and at the back."""
    n = len(q)
    h = q[:, 1] - MIDDLE
    length = np.interp(h, [-.04, 0, .05, .075], [.007, .010, .017, .026]) * rng.uniform(.8, 1.2, n)
    lean = rng.normal(0, .20, (n, 3))
    up = np.interp(h, [-.04, .02, .075], [.0008, .0022, .0052])
    paths = grow(head, q, lambda p, t: np.array([0, -.55, -.80]) + lean, length,
                 lambda t: up * (1.6 * t - .15), 7)
    return locks(head, paths, np.full(n, .0024), np.full(n, .0011), rng, 3, 8, .10, None, .92)


def short(head, rng):
    """Short at the sides, longer on top and brushed up to one side."""
    area = AREA['short']
    q = scatter(head, 3400, rng, area)
    angle = np.abs(np.arctan2(q[:, 0], q[:, 2] + .015))
    h = q[:, 1] - MIDDLE
    top = smoothstep(.052, .074, h) * (rng.uniform(0, 1, len(q)) < .34)
    parts = [undercoat(head, area, .0032),
             _short_sides(head, rng, q[(top < .5) & (h < .078) & (angle > 1.02)])]
    crown = q[top >= .5]
    for share, stand, length in ((1, .0055, .044), (.8, .0095, .054), (.5, .0130, .058)):
        p0 = crown[rng.permutation(len(crown))[:int(len(crown) * share)]]
        n = len(p0)
        front = smoothstep(-.03, .055, p0[:, 2])
        lean = rng.normal(0, .15, (n, 3))
        phase = rng.uniform(0, 6.28, n)
        speed = rng.uniform(4, 6.5, n)

        def way(p, t):
            wave = .30 * np.sin(phase + t * speed)
            return np.stack([.62 + wave * .55 - .15 * t, .70 * front * (1 - t) - .25 * t,
                             -.70 + .25 * wave - .1 * front], 1) + lean

        up = stand * (.55 + .75 * front) * rng.uniform(.8, 1.2, n)
        paths = grow(head, p0, way, length * rng.uniform(.75, 1.15, n),
                     lambda t: -.0010 + (.0025 + up) * np.sin(np.pi * min(1, t * .90)), 20)
        parts.append(locks(head, paths, rng.uniform(.0030, .0054, n), rng.uniform(.0014, .0022, n),
                           rng, 4, 12, .10))
    return together(parts)


def parted(head, rng):
    """Combed to both sides of a parting, clipped at the sides."""
    area = AREA['parted']
    q = scatter(head, 3400, rng, area)
    angle = np.abs(np.arctan2(q[:, 0], q[:, 2] + .015))
    h = q[:, 1] - MIDDLE
    on_top = h > .060
    parts = [undercoat(head, area, .0030),
             _short_sides(head, rng, q[~on_top & (angle > 1.02)])]
    crown = q[on_top]
    crown = crown[rng.uniform(0, 1, len(crown)) < .62]
    for share, stand, length in ((1, .0040, .046), (.75, .0072, .058), (.45, .0098, .062)):
        p0 = crown[rng.permutation(len(crown))[:int(len(crown) * share)]]
        n = len(p0)
        # The parting runs back over the left eye and ends at the crown.
        off = p0[:, 0] - .033
        side = np.where(off > 0, 1.0, -1.0)
        there = smoothstep(-.055, -.020, p0[:, 2])
        front = smoothstep(.000, .060, p0[:, 2])
        lean = rng.normal(0, .07, (n, 3))
        phase = rng.uniform(0, 6.28, n)

        def way(p, t):
            wave = .10 * np.sin(phase + 4 * t)
            return np.stack([side * there * (1.0 - .25 * t) + wave,
                             (.30 * front - .55 * t) * there,
                             -.30 - .55 * (1 - there) - .35 * t + wave], 1) + lean

        close = smoothstep(.001, .016, np.abs(off))
        up = stand * (.30 + .70 * close) * (.8 + .5 * front * (side < 0)) * rng.uniform(.85, 1.15,
                                                                                        n)
        reach = np.where(side > 0, .55, 1.0) * length * rng.uniform(.8, 1.1, n)
        paths = grow(head, p0, way, reach,
                     lambda t: -.0010 + (.0022 + up) * np.sin(np.pi * min(1, .12 + t * .80)), 20)
        parts.append(locks(head, paths, rng.uniform(.0028, .0046, n), rng.uniform(.0011, .0018, n),
                           rng, 4, 12, .12))
    return together(parts)


def afro(head, rng):
    """A round, even head of tight curls."""
    area = AREA['afro']
    middle, size = np.array([0, MIDDLE + .034, -.014]), np.array([.097, .104, .115])
    g = Field(middle - size - .01, middle + size + .01, .0018)
    x, y, z = g.grid()
    q = np.stack([np.broadcast_to(a, g.d.shape).ravel() for a in (x, y, z)], 1)
    ball = (np.linalg.norm((q - middle) / size, axis=1) - 1) * .108
    edge = -.8 * area(q)
    # The ball of hair is rounded off where it meets the hairline.
    k = .030
    h = np.clip(.5 + .5 * (ball - edge) / k, 0, 1)
    whole = edge * (1 - h) + ball * h + k * h * (1 - h)
    g.d = whole.reshape(g.d.shape).astype(F32)
    v, f = g.mesh()
    parts = [undercoat(head, area, .0046, .70), (v, f, np.full(len(v), .70))]
    n = 3600
    steps = 16
    start = v[rng.permutation(len(v))[:n]]
    n = len(start)
    up = unit((start - middle) / size ** 2)
    t = np.linspace(0, 1, steps)
    side = unit(np.cross(up, rng.normal(0, 1, (n, 3))))
    other = np.cross(up, side)
    a = rng.uniform(0, 6.28, (n, 1)) + rng.uniform(1.0, 1.7, (n, 1)) * 2 * np.pi * t[None]
    r = rng.uniform(.0026, .0050, (n, 1)) * np.interp(t, [0, .3, 1], [.7, 1, .5])[None]
    out = rng.uniform(.0010, .0060, (n, 1)) * np.sin(np.pi * t)[None] - .001
    paths = (start[:, None] + up[:, None] * out[..., None]
             + side[:, None] * (np.cos(a) * r)[..., None]
             + other[:, None] * (np.sin(a) * r)[..., None])
    parts.append(locks(head, paths, np.full(n, .0019), np.full(n, .0016), rng, 3, 8, .4,
                       lambda p: np.repeat(start[:, None], steps, 1)))
    return together(parts)


def curls(head, rng):
    """A round head of curls, short at the neck."""
    area = AREA['curls']
    parts = [undercoat(head, area, .0060)]
    for count, length, stand, coil in ((620, .038, .008, .0042), (560, .050, .016, .0050),
                                       (360, .052, .024, .0056)):
        q = scatter(head, count, rng, area)
        n = len(q)
        h = q[:, 1] - MIDDLE
        size = np.interp(h, [-.04, .01, .06, .10], [.30, .60, .95, 1.10]) * rng.uniform(.8, 1.2, n)
        lean = rng.normal(0, .55, (n, 3)) + [0, -.45, 0]
        steps = 34
        up = stand * size
        centre = grow(head, q, lambda p, t: lean + head.normals(p) * (.9 - 1.3 * t), length * size,
                      lambda t: -.001 + up * float(smoothstep(0, .5, t)), steps)
        t = np.linspace(0, 1, steps)
        along = unit(np.gradient(centre, axis=1))
        side = unit(np.cross(along, [.31, .87, .39]))
        other = np.cross(along, side)
        turns = rng.uniform(2.2, 3.4, (n, 1)) * rng.choice([-1, 1], (n, 1))
        a = rng.uniform(0, 6.28, (n, 1)) + turns * 2 * np.pi * t[None]
        r = coil * size[:, None] * np.interp(t, [0, .2, .8, 1], [.2, 1, 1, .5])[None]
        paths = centre + side * (np.cos(a) * r)[..., None] + other * (np.sin(a) * r)[..., None]
        parts.append(locks(head, paths, .0026 * np.sqrt(size), .0021 * np.sqrt(size), rng, 3, 8,
                           .3, lambda q, c=centre: c))
    return together(parts)


def _gathered(head, rng, area):
    """Hair combed back to where it is tied."""
    tie = TIE + UP
    q = scatter(head, 1500, rng, area)
    n = len(q)
    far = np.linalg.norm(tie - q, axis=1)
    lean = rng.normal(0, .06, (n, 3))
    stand = rng.uniform(.0020, .0042, n)
    paths = grow(head, q, lambda p, t: unit(tie - p) + lean * (1 - t), far * 1.06,
                 lambda t: (-.0012 + (stand + .0026) * smoothstep(0, .22, t)
                            + .0050 * smoothstep(.75, 1, t)), 20)
    return [undercoat(head, area, .0036),
            locks(head, paths, rng.uniform(.0026, .0044, n), rng.uniform(.0011, .0016, n), rng, 5,
                  12, .45)]


def _band(at, radius, thick, tilt=0.0):
    """The band the hair is tied with."""
    a, h = np.meshgrid(np.linspace(0, 2 * np.pi, 33)[:-1], np.linspace(0, 2 * np.pi, 13)[:-1],
                       indexing='ij')
    r = radius + thick * .8 * np.cos(h)
    v = np.stack([r * np.cos(a), r * np.sin(a), thick * np.sin(h)], -1).reshape(-1, 3)
    c, s = np.cos(tilt), np.sin(tilt)
    v = v @ np.array([[1, 0, 0], [0, c, s], [0, -s, c]]) + at
    i = np.arange(32 * 12).reshape(32, 12)
    j = np.roll(i, -1, 0)
    f = np.stack([i, np.roll(i, -1, 1), np.roll(j, -1, 1), j], -1).reshape(-1, 4)
    return v, f, np.full(len(v), .30)


def bun(head, rng):
    """Tied up into a knot high on the back of the head."""
    global TIE
    keep, TIE = TIE, np.array([0, .070, -.086])
    parts = _gathered(head, rng, AREA['bun'])
    out = unit(np.array([0, .62, -.78]))
    middle = TIE + UP + out * .024
    TIE = keep
    side = np.array([1.0, 0, 0])
    up = np.cross(out, side)
    # Strands wound around the knot, in rings that tilt against each other.
    n = 150
    steps = 40
    t = np.linspace(0, 1, steps)
    a = rng.uniform(0, 6.28, (n, 1)) + rng.uniform(.8, 1.35, (n, 1)) * 2 * np.pi * t[None]
    level = rng.uniform(-1, 1, (n, 1)) + .35 * np.sin(a + rng.uniform(0, 6.28, (n, 1)))
    level = np.clip(level, -1, 1)
    r = .0300 * np.sqrt(np.maximum(1 - (level * .80) ** 2, .05)) * rng.uniform(.86, 1.05, (n, 1))
    paths = (middle + side * (np.cos(a) * r)[..., None] + up * (np.sin(a) * r)[..., None]
             + out * (level * .0225)[..., None])
    parts.append(locks(head, paths, rng.uniform(.0030, .0052, n), rng.uniform(.0018, .0028, n),
                       rng, 5, 12, .3, lambda p: np.broadcast_to(middle, p.shape)))
    g = Field(middle - .035, middle + .035, .0018)
    x, y, z = g.grid()
    g.d = (np.sqrt((x - middle[0]) ** 2 + (y - middle[1]) ** 2 + (z - middle[2]) ** 2)
           - .0235).astype(F32)
    v, f = g.mesh()
    parts.append((v, f, np.full(len(v), .5)))
    parts.append(_band(middle - out * .020, .0185, .0040, .67))
    return together(parts)


def long(head, rng):
    """Combed back into a pony tail."""
    parts = _gathered(head, rng, AREA['long'])
    curve = spline(np.array([[0, .034, -.096, .0120], [0, .040, -.114, .0135],
                             [0, .026, -.142, .0200], [0, -.040, -.160, .0235],
                             [0, -.100, -.152, .0190], [0, -.150, -.138, .0060]]), 8)
    steps = 34
    t = np.linspace(0, 1, steps)
    line = np.stack([np.interp(t, np.linspace(0, 1, len(curve)), curve[:, i]) for i in range(4)], 1)
    along = unit(np.gradient(line[:, :3], axis=0))
    side = np.array([1.0, 0, 0])
    up = unit(np.cross(along, side))
    n = 190
    a0 = rng.uniform(0, 2 * np.pi, n)
    r0 = np.sqrt(rng.uniform(.05, 1, n))
    end = rng.uniform(.72, 1.0, n)
    phase = rng.uniform(0, 6.28, n)
    paths, middles = np.empty((n, steps, 3)), np.empty((n, steps, 3))
    for i in range(n):
        s = t * end[i]
        c = np.stack([np.interp(s, t, line[:, k]) for k in range(4)], 1)
        w = np.stack([np.interp(s, t, up[:, k]) for k in range(3)], 1)
        a = a0[i] + .175 * np.sin(s * 5 + phase[i])
        r = c[:, 3] * r0[i] * (1 + .10 * np.sin(s * 11 + phase[i]))
        middles[i] = c[:, :3] + UP
        paths[i] = middles[i] + side * (np.cos(a) * r)[:, None] + w * (np.sin(a) * r)[:, None]
    parts.append(locks(head, paths, rng.uniform(.0036, .0060, n), rng.uniform(.0018, .0028, n),
                       rng, 5, 12, .10, lambda p: middles, 1.05))
    parts.append(_band(TIE + UP + [0, .004, -.004], .0128, .0038))
    return together(parts)


STYLES = {'short': short, 'cropped': cropped, 'curls': curls, 'bun': bun, 'long': long,
          'parted': parted, 'afro': afro}


# --- beard ------------------------------------------------------------------------------

def beard_area(x, y, z):
    """How densely a beard grows at a point, from 0 to 1."""
    ax = np.abs(x)
    upper = np.interp(z, [.004, .016, .030, .048, .064, .076],
                      [.030, .012, -.018, -.036, -.044, -.0475])
    cheek = smoothstep(.0035, -.0035, y - upper) * smoothstep(.002, .010, z) * (ax > .024)
    chin = smoothstep(-.066, -.072, y) * (ax < .034) * smoothstep(.01, .03, z)
    moustache = (smoothstep(-.0368, -.0402, y + .32 * np.maximum(0, ax - .012))
                 * smoothstep(-.0480, -.0462, y + .20 * ax) * smoothstep(.036, .030, ax)
                 * np.maximum(.55, smoothstep(.0010, .0030, ax)) * (z > .05))
    bridge = (smoothstep(.0240, .0285, ax) * smoothstep(-.043, -.050, y) * (ax < .05) * (z > .045))
    around_lips = 1 - smoothstep(1.12, .94, np.sqrt((ax / .0268) ** 2
                                                    + ((y + .0570) / .0128) ** 2)) * (z > .05)
    throat = smoothstep(-.017, -.007, y + .0635 + .54 * z) * smoothstep(-.006, .012, z)
    return (np.maximum.reduce([cheek, chin, bridge, moustache])
            * np.where(moustache > .3, 1, around_lips) * throat)


def beard_parts(x, y, z):
    """The same, split into what is shaved or left to grow by itself:
    moustache, chin with the bridge to the moustache, and the sides."""
    ax = np.abs(x)
    whole = beard_area(x, y, z)
    lip = smoothstep(-.0535, -.0495, y) * smoothstep(.0385, .0335, ax) * smoothstep(.045, .055, z)
    chin = smoothstep(.0390, .0315, ax + .25 * np.maximum(0, -.092 - y)) * smoothstep(.030, .045, z)
    return np.stack([whole * lip, whole * (1 - lip) * chin, whole * (1 - lip) * (1 - chin)], -1)


def beard_hairs(head, rng, count=26000):
    """Single hairs of a short beard: (root, middle, tip, thickness)."""
    q = np.stack([rng.uniform(-.078, .078, count * 3), MIDDLE + rng.uniform(-.128, .032, count * 3),
                  rng.uniform(0, .100, count * 3)], 1)
    q = head.drop(q, 0, 14)
    q = q[np.abs(head.at(q)) < .0006]
    dense = beard_area(q[:, 0], q[:, 1] - MIDDLE, q[:, 2])
    q = q[rng.uniform(0, 1, len(q)) < dense ** .8][:count]
    n = len(q)
    normal = head.normals(q)
    s, ax, h = np.sign(q[:, 0]), np.abs(q[:, 0]), q[:, 1] - MIDDLE
    lip = (h > -.052) & (ax < .034) & (q[:, 2] > .055)
    d = np.stack([np.where(lip, s * .9, -s * .05), np.where(lip, -.75, -1),
                  np.where(lip, -.2, .28)], 1) + rng.normal(0, .42, (n, 3))
    d = unit(d - normal * (d * normal).sum(1)[:, None])
    length = rng.uniform(.0030, .0052, n) * np.where(h > -.02, .7, 1)
    curl = unit(np.cross(d, normal)) * rng.normal(0, .0011, (n, 1))
    a = q - normal * .0003
    b = q + d * (length * .5)[:, None] + normal * rng.uniform(.0008, .0018, (n, 1)) + curl
    c = q + d * length[:, None] + normal * rng.uniform(.0006, .0020, (n, 1)) - curl * .5
    return [(a[i], b[i], c[i], .00016) for i in range(n)]
