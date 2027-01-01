# SPDX-License-Identifier: GPL-2.0-or-later
"""The life under the bridge: a place to skate, a stand with something warm to
eat, garages, a workshop, and what gathers in such a corner. Imported by
underpass_all.py."""
import contextlib
import math

import numpy as np

import buildings as b
import car as cars
import cargo
import fronts
import homes
import junk
import quay
import underpass_bridge as bridge
import underpass_murals as murals
import underpass_plan as p
from underpass_paint import ACCENT, BONE, CORAL, INK, OCHRE, PETROL, PLUM, SKY, TEAL, Picture

CONCRETE, STEEL = bridge.CONCRETE, (0.42, 0.44, 0.45)
RAW = (0.72, 0.71, 0.68)


def flat(kit, x0, y0, x1, y1, z):
    """A rectangle that looks forward."""
    kit.add([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 1, 2, 3]],
            [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], [(0, 0), (x1 - x0, 0), (x1 - x0, y1 - y0), (0, y1 - y0)], [0],
            [(x1 - x0, y1 - y0)])


@contextlib.contextmanager
def in_colour(kit, paint):
    """Inside, whatever takes the paint of one copy takes this one: a thing
    that the game puts up many times stands still here."""
    usual = kit.use

    def use(layer, tone=(1.0, 1.0, 1.0), by="own", size=1.0):
        return usual(layer, tuple(a * c for a, c in zip(tone, paint)), "own", size) if by == "copy" \
            else usual(layer, tone, by, size)

    kit.use = use
    yield
    del kit.use


# --- the walls at the back ----------------------------------------------------------------

def plain_wall(kit, x0, x1, high, deep=0.35, paint=CONCRETE):
    """A wall of cast concrete at z 0 with its joints and a coping."""
    with kit.light(12.0):
        kit.use("concrete", paint)
        flat(kit, x0, -0.1, x1, high, 0.0)
    with kit.light(1.5):
        kit.use("concrete", paint)
        for x, turn in ((x0, -90), (x1, 90)):
            with kit.at(x, 0.0, -deep / 2, turn=turn):
                flat(kit, -deep / 2, -0.1, deep / 2, high, 0.0)
        with kit.at(0.0, 0.0, -deep, turn=180):
            flat(kit, -x1, -0.1, -x0, high, 0.0)
    with kit.light(0.0):
        kit.use("concrete", RAW)
        kit.box((x0 - 0.04, high, -deep - 0.05), (x1 + 0.04, high + 0.12, 0.06), 0.012, 0)
        kit.use("plain", bridge.DARK)
        for x in np.arange(math.ceil(x0 / 4) * 4, x1, 4.0):
            flat(kit, x - 0.012, 0.0, x + 0.012, high, 0.004)


def shutter(kit, x, wide, high, lift=0.0, paint=(0.6, 0.62, 0.62), by="own", picture=None):
    """A roller shutter in an opening whose wall is at z 0; `lift`: how far it
    is up."""
    a, c = x - wide / 2, x + wide / 2
    y = high * lift
    z = -0.16
    with kit.light(10.0 if lift < 0.5 else 0.0):
        kit.use("sheet", paint, by, size=0.8)
        # The folds of the sheet lie across.
        kit.add([(a, y, z), (c, y, z), (c, high, z), (a, high, z)], [[0, 1, 2, 3]],
                [(y, -a), (y, -c), (high, -c), (high, -a)], [(0, 0), (wide, 0), (wide, high - y), (0, high - y)], [0],
                [(wide, high - y)])
    with kit.light(0.0):
        kit.use("steel", STEEL)
        for s in (a, c - 0.07):
            kit.box((s, 0.0, -0.2), (s + 0.07, high, -0.08), 0.0, 1)
        kit.box((a, y, z - 0.02), (c, y + 0.09, z + 0.035), 0.0, 0)
        kit.box((a - 0.05, high - 0.02, -0.2), (c + 0.05, high + 0.34, 0.07), 0.015, 0)
    if picture is not None:
        with kit.at(a + 0.08, 0.1, z):
            picture.lay(kit, density=10.0, proud=0.014)


def garages(kit, x0, x1, high, seed, plain=4):
    """Lock-ups in a wall of concrete. Every one of `plain` has nothing
    sprayed on its shutter."""
    rng = np.random.default_rng(seed)
    count = max(1, round((x1 - x0) / 3.7))
    step = (x1 - x0) / count
    wide, tall = step - 0.75, 2.75
    holes = [(x0 + step * (i + 0.5) - wide / 2, 0.0, x0 + step * (i + 0.5) + wide / 2, tall) for i in range(count)]
    with kit.light(9.0):
        b.wall(kit, x0, x1, 0.0, high, holes, layer="concrete", paint=CONCRETE, deep=0.2)
    tones = [(0.52, 0.58, 0.6), (0.62, 0.6, 0.54), (0.48, 0.42, 0.42), (0.6, 0.62, 0.62)]
    for i, (a, _, c, _) in enumerate(holes):
        picture = murals.throw_ups(wide - 0.16, tall - 0.2, int(rng.integers(900)), 1,
                                   0.95) if i % plain != plain // 2 else None
        by = "second" if i % 4 == 2 else "own"
        shutter(kit, (a + c) / 2, wide, tall, 0.0, tones[i % 4] if by == "own" else (0.9, 0.9, 0.9), by, picture)
        with kit.light(0.0):
            kit.use("plain", (0.86, 0.85, 0.8))
            kit.box(((a + c) / 2 - 0.16, tall + 0.5, 0.0), ((a + c) / 2 + 0.16, tall + 0.82, 0.015), 0.0)
            digits(kit, (a + c) / 2, tall + 0.66, 0.0165, str(i + 11), 0.2)
    with kit.light(0.0):
        kit.use("concrete", RAW)
        kit.box((x0 - 0.04, high, -0.35), (x1 + 0.04, high + 0.14, 0.16), 0.012, 0)
        kit.use("steel", bridge.GUTTER)
        kit.tube([(x0 + 0.1, high - 0.25, 0.1), (x1 - 0.1, high - 0.32, 0.1)], 0.05, 6)


SEGMENTS = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc",
            "8": "abcdefg", "9": "abcdfg"}


def digits(kit, x, y, z, what, high, paint=INK):
    """A number of straight strokes."""
    w, t = high * 0.48, high * 0.14
    bars = {"a": (0, 2, 1, 2), "g": (0, 1, 1, 1), "d": (0, 0, 1, 0), "b": (1, 1, 1, 2), "c": (1, 0, 1, 1),
            "f": (0, 1, 0, 2),
            "e": (0, 0, 0, 1)}
    kit.use("plain", paint)
    left = x - (len(what) * (w + high * 0.24) - high * 0.24) / 2
    for n, sign in enumerate(what):
        at = left + n * (w + high * 0.24)
        for key in SEGMENTS[sign]:
            x0, y0, x1, y1 = bars[key]
            flat(kit, at + x0 * w - (t / 2 if x0 == x1 else 0),
                 y - high / 2 + y0 * high / 2 - (t / 2 if y0 == y1 else 0),
                 at + x1 * w + (t / 2 if x0 == x1 else 0), y - high / 2 + y1 * high / 2 + (t / 2 if y0 == y1 else 0), z)


def workshop(kit, x0, x1, high):
    """A workshop for cars: one gate is up, and somebody works late."""
    gate_a, gate_b = (x0 + 0.75, x0 + 5.45), (x0 + 6.3, x0 + 9.5)
    door = (x0 + 10.15, x0 + 11.05)
    holes = [(gate_a[0], 0.0, gate_a[1], 3.6), (gate_b[0], 0.0, gate_b[1], 3.2), (door[0], 0.0, door[1], 2.15)]
    with kit.light(10.0):
        b.wall(kit, x0, x1, 0.0, high, holes, layer="plaster", paint=(0.8, 0.77, 0.7), deep=0.25)
    with kit.light(0.0):
        # A painted foot, as high as oil splashes.
        for a, c in ((x0, gate_a[0]), (gate_a[1], gate_b[0]), (gate_b[1], door[0]), (door[1], x1)):
            kit.use("plaster", (0.9, 0.9, 0.9), "third")
            flat(kit, a, 0.0, c, 1.0, 0.008)
        kit.use("concrete", RAW)
        kit.box((x0 - 0.04, high, -0.4), (x1 + 0.04, high + 0.16, 0.14), 0.012, 0)
    shutter(kit, sum(gate_a) / 2, gate_a[1] - gate_a[0], 3.6, 0.9, (0.6, 0.62, 0.62))
    picture = murals.throw_ups(gate_b[1] - gate_b[0] - 0.16, 2.9, 77, 1, 0.9)
    shutter(kit, sum(gate_b) / 2, gate_b[1] - gate_b[0], 3.2, 0.0, (0.56, 0.6, 0.58), picture=picture)
    with kit.light(0.0):
        kit.use("plain", (0.9, 0.9, 0.9), "third")
        kit.box((door[0], 0.0, -0.2), (door[1], 2.15, -0.14), 0.0, 1)
        b.pane(kit, door[0] + 0.14, 1.15, door[1] - 0.14, 1.95, -0.135)
        kit.use("iron")
        kit.box((door[0] + 0.07, 1.0, -0.14), (door[0] + 0.1, 1.14, -0.08), 0.0)
        # A sign without a word: a spanner across a wheel, with light behind.
        cx, cy = sum(gate_b) / 2, 3.92
        kit.use("steel", STEEL)
        kit.box((cx - 1.5, cy - 0.32, 0.0), (cx + 1.5, cy + 0.32, 0.16), 0.02, 0)
    sign = Picture(2.9, 0.56)
    sign.box(0.0, 0.0, 2.9, 0.56, BONE)
    sign.box(0.0, 0.0, 2.9, 0.07, CORAL)
    for x in (0.42, 2.48):
        sign.round(x, 0.31, 0.21, INK, 20)
        sign.round(x, 0.31, 0.12, BONE, 16)
        for k in range(5):
            a = math.radians(k * 72)
            sign.round(x + math.cos(a) * 0.075, 0.31 + math.sin(a) * 0.075, 0.016, INK, 6)
    sign.box(0.95, 0.27, 1.9, 0.35, INK)
    sign.round(0.95, 0.31, 0.13, INK, 14)
    sign.round(1.95, 0.31, 0.13, INK, 14)
    sign.fill([(0.78, 0.27), (0.95, 0.27), (0.95, 0.35), (0.78, 0.35)], BONE)
    sign.round(1.95, 0.31, 0.055, BONE, 6)
    with kit.at(cx - 1.45, cy - 0.28, 0.0):
        sign.lay(kit, "plain", 12.0, proud=0.162)
    _inside(kit, x0 + 0.3, x1 - 0.3, 4.2, 5.6)


def _inside(kit, x0, x1, high, deep):
    """The hall behind the open gate, seen from outside."""
    with kit.light(9.0):
        kit.use("concrete", (0.5, 0.53, 0.51))
        kit.add([(x0, 0.0, -0.25), (x1, 0.0, -0.25), (x1, 0.0, -deep), (x0, 0.0, -deep)], [[0, 1, 2, 3]],
                [(x0, 0), (x1, 0), (x1, deep), (x0, deep)], [(0, 0), (x1 - x0, 0), (x1 - x0, deep), (0, deep)], [0],
                [(x1 - x0, deep)])
        kit.use("plaster", (0.84, 0.82, 0.74))
        flat(kit, x0, 1.3, x1, high, -deep)
        kit.use("plaster", (0.9, 0.9, 0.9), "third")
        flat(kit, x0, 0.0, x1, 1.3, -deep)
        for x, turn in ((x0, 90), (x1, -90)):
            with kit.at(x, 0.0, -deep / 2 - 0.1, turn=turn):
                half = deep / 2 - 0.12
                kit.use("plaster", (0.84, 0.82, 0.74))
                flat(kit, -half, 0.0, half, high, 0.0)
        kit.use("concrete", (0.6, 0.6, 0.57))
        kit.add([(x0, high, -deep), (x1, high, -deep), (x1, high, -0.25), (x0, high, -0.25)], [[0, 1, 2, 3]],
                [(x0, deep), (x1, deep), (x1, 0), (x0, 0)], [(0, 0), (x1 - x0, 0), (x1 - x0, deep), (0, deep)], [0],
                [(x1 - x0, deep)])
    with kit.light(0.0):
        # The lift, and on it a car that lacks a wheel.
        cx = x0 + 2.75
        kit.use("plain", (0.24, 0.36, 0.48))
        for z in (-1.55, -4.35):
            kit.box((cx - 0.17, 0.0, z - 0.14), (cx + 0.17, 2.95, z + 0.14), 0.015, 1)
            kit.box((cx - 0.45, 0.0, z - 0.3), (cx + 0.45, 0.04, z + 0.3), 0.0)
            s = 1 if z < -3 else -1
            for d in (-0.95, 0.95):
                kit.beam((cx + d * 0.15, 1.46, z), (cx + d, 1.46, z + s * 0.75), 0.1, 0.09, 0.0)
        kit.box((cx - 0.12, 2.95, -4.35), (cx + 0.12, 3.08, -1.55), 0.0, 2)
    with kit.at(cx, 1.34, -2.95, turn=180), in_colour(kit, (0.72, 0.42, 0.32)):
        cars.car(kit)
    with kit.light(0.0):
        # Benches with tools along the back, a board with more of them.
        z = -deep
        kit.use("steel", (0.56, 0.3, 0.26))
        kit.box((x0 + 5.0, 0.0, z + 0.05), (x0 + 6.1, 1.05, z + 0.6), 0.015, 1)
        kit.use("plain", (0.2, 0.2, 0.21))
        for k in range(5):
            flat(kit, x0 + 5.06, 0.16 + k * 0.18, x0 + 6.04, 0.175 + k * 0.18, z + 0.605)
        kit.use("timber", (0.72, 0.58, 0.42))
        kit.box((x0 + 0.5, 0.84, z + 0.05), (x0 + 4.2, 0.92, z + 0.75), 0.01, 0)
        kit.use("steel", STEEL)
        for x in (x0 + 0.6, x0 + 2.3, x0 + 4.1):
            kit.box((x - 0.04, 0.0, z + 0.62), (x + 0.04, 0.84, z + 0.7), 0.0, 1)
        kit.use("plain", (0.36, 0.44, 0.44))
        flat(kit, x0 + 0.7, 1.35, x0 + 4.0, 2.5, z + 0.03)
        for k in range(16):
            x, y = x0 + 0.9 + (k % 8) * 0.4, 1.52 + (k // 8) * 0.5
            kit.use("plain", [(0.82, 0.82, 0.8), (0.78, 0.4, 0.3), (0.16, 0.16, 0.17), (0.82, 0.66, 0.3)][k % 4])
            long = kit.between(0.2, 0.36)
            flat(kit, x - 0.025, y, x + 0.025, y + long, z + 0.045)
            flat(kit, x - 0.06, y + long - 0.07, x + 0.06, y + long, z + 0.046)
        for k in range(3):
            with kit.at(x0 + 1.0 + k * 1.2, 0.92, z + 0.35, turn=kit.between(0, 90)):
                cargo.crate(kit, (0.4, 0.24, 0.3), 1.0, False)
    for k, (x, zz, many) in enumerate(((x0 + 0.5, -1.0, 4), (x0 + 6.6, -5.0, 3))):
        for i in range(many):
            with kit.at(x + kit.between(-0.03, 0.03), 0.1 + i * 0.2, zz + kit.between(-0.03, 0.03)):
                junk.tyre(kit, 0.3)
    with kit.at(x0 + 4.9, 0.0, -1.3):
        cargo.drum(kit, (0.34, 0.46, 0.52))
    for x in (x0 + 2.8, x0 + 8.4):
        with kit.at(x, high, -2.9):
            bridge.tube_case(kit, 2.6)


# --- the snack stand --------------------------------------------------------------------------

def stand(kit):
    """A stand of folded steel with its flap up: a counter, a hot plate, jars,
    and stools before it. It faces z and stands on the origin."""
    w, deep, high = 4.3, 2.3, 2.75
    with kit.light(12.0):
        b.wall(kit, -w / 2, w / 2, 0.16, high, [(-1.75, 1.08, 1.75, 2.28)], layer="sheet", paint=(0.9, 0.88, 0.8),
               deep=0.06)
        for s, turn in ((1, 90), (-1, -90)):
            with kit.at(s * w / 2, 0.0, -deep / 2, turn=turn):
                kit.use("sheet", (0.9, 0.88, 0.8))
                flat(kit, -deep / 2, 0.16, deep / 2, high, 0.0)
        with kit.at(0.0, 0.0, -deep, turn=180):
            kit.use("sheet", (0.9, 0.88, 0.8))
            flat(kit, -w / 2, 0.16, w / 2, high, 0.0)
        kit.use("plaster", (0.95, 0.9, 0.78))
        flat(kit, -w / 2 + 0.05, 0.2, w / 2 - 0.05, high - 0.05, -deep + 0.06)
        for s, turn in ((-1, 90), (1, -90)):
            with kit.at(s * (w / 2 - 0.05), 0.0, -deep / 2, turn=turn):
                flat(kit, -deep / 2 + 0.06, 0.2, deep / 2 - 0.06, high - 0.05, 0.0)
    with kit.light(0.0):
        kit.use("plain", (0.94, 0.94, 0.94), "accent")
        kit.box((-w / 2 - 0.01, 0.34, 0.0), (w / 2 + 0.01, 0.62, 0.015), 0.0)
        for s, turn in ((1, 90), (-1, -90)):
            with kit.at(s * (w / 2 + 0.006), 0.0, -deep / 2, turn=turn):
                flat(kit, -deep / 2, 0.34, deep / 2, 0.62, 0.0)
        kit.use("rubber")
        kit.box((-w / 2 + 0.1, -0.03, -deep + 0.1), (w / 2 - 0.1, 0.16, -0.1), 0.0)
        kit.use("steel", (0.5, 0.52, 0.52))
        kit.box((-w / 2 - 0.1, high - 0.02, -deep - 0.1), (w / 2 + 0.1, high + 0.12, 0.12), 0.015, 0)
        kit.use("timber", (0.74, 0.58, 0.4))
        kit.box((-1.9, 1.02, -0.3), (1.9, 1.08, 0.34), 0.01, 0)
        # What one sees inside: a hood, a plate, shelves with jars.
        kit.use("steel", (0.74, 0.75, 0.75))
        kit.box((-1.7, 1.06, -1.0), (-0.5, 1.22, -0.45), 0.01, 0)
        kit.solid([(-1.75, 1.9, -1.9), (-0.45, 1.9, -1.9), (-0.45, 1.9, -0.6), (-1.75, 1.9, -0.6), (-1.35, 2.4, -1.7),
                   (-0.85, 2.4, -1.7), (-0.85, 2.4, -1.2), (-1.35, 2.4, -1.2)],
                  [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]], 0.0)
        for i in range(6):
            kit.use("plain", (0.62, 0.34, 0.2)).shade(0.15)
            kit.tube([(-1.6 + i * 0.17, 1.25, -0.9), (-1.6 + i * 0.17, 1.26, -0.58)], 0.03, 6)
        for y in (1.5, 1.95):
            kit.use("timber", (0.74, 0.58, 0.4))
            kit.box((0.0, y, -deep + 0.08), (1.9, y + 0.03, -deep + 0.36), 0.0, 0)
            for i in range(9):
                tone = [(0.72, 0.26, 0.2), (0.86, 0.68, 0.24), (0.36, 0.5, 0.32), (0.84, 0.8, 0.7),
                        (0.3, 0.44, 0.52)][int(kit.rng.integers(5))]
                kit.use("plain", tone).shade(0.1)
                r, h = kit.between(0.045, 0.07), kit.between(0.14, 0.28)
                with kit.at(0.12 + i * 0.205, y + 0.03, -deep + 0.22):
                    kit.turned([(r, 0.0), (r, h * 0.75), (r * 0.45, h * 0.88), (r * 0.45, h), (0.0, h)], 8)
        for i, tone in enumerate(((0.72, 0.24, 0.18), (0.88, 0.7, 0.22), (0.9, 0.88, 0.82))):
            kit.use("plain", tone)
            with kit.at(1.1 + i * 0.16, 1.08, 0.16):
                kit.turned([(0.04, 0.0), (0.042, 0.15), (0.012, 0.2), (0.0, 0.24)], 9)
        kit.use("plain", (0.9, 0.88, 0.82))
        kit.box((0.2, 1.08, -0.1), (0.62, 1.12, 0.2), 0.0)
        kit.use("plain", (1.0, 0.9, 0.7), "lamp")
        kit.box((-1.5, high - 0.16, -1.15), (1.5, high - 0.12, -1.05), 0.0, 0)
    fronts.awning(kit, -1.95, 1.95, 2.6, 1.15, 0.34)
    # On the roof a big bun with something in it, cut out of board.
    bun = Picture(1.9, 0.95)
    bun.soft([(0.05, 0.42), (0.2, 0.8), (0.95, 0.93), (1.7, 0.8), (1.85, 0.42), (0.95, 0.36)], INK, 5)
    bun.soft([(0.11, 0.45), (0.24, 0.76), (0.95, 0.88), (1.66, 0.76), (1.79, 0.45), (0.95, 0.4)], OCHRE, 5)
    bun.soft([(0.0, 0.36), (0.1, 0.5), (0.95, 0.44), (1.8, 0.5), (1.9, 0.36), (1.8, 0.26), (0.95, 0.24), (0.1, 0.26)],
             INK, 4)
    bun.soft([(0.05, 0.36), (0.13, 0.45), (0.95, 0.4), (1.77, 0.45), (1.85, 0.36), (1.77, 0.3), (0.95, 0.28),
              (0.13, 0.3)], CORAL, 4)
    bun.soft([(0.1, 0.24), (0.3, 0.05), (0.95, 0.0), (1.6, 0.05), (1.8, 0.24), (0.95, 0.2)], INK, 5)
    bun.soft([(0.17, 0.22), (0.33, 0.09), (0.95, 0.04), (1.57, 0.09), (1.73, 0.22), (0.95, 0.17)], OCHRE, 5)
    bun.band([(0.2 + i * 0.125, 0.4 + 0.05 * (-1) ** i) for i in range(13)], 0.045, BONE, 3)
    for x, y in ((0.5, 0.68), (0.8, 0.77), (1.1, 0.72), (1.38, 0.68), (0.95, 0.62), (0.66, 0.58), (1.24, 0.6)):
        bun.round(x, y, 0.03, BONE, 6, 1.7)
    with kit.at(-0.95, high + 0.3, 0.1):
        bun.lay(kit, "plain", 14.0, proud=0.0)
    with kit.at(-0.95, high + 0.3, 0.09), kit.light(0.0):
        kit.use("steel", STEEL)
        for x in (0.5, 1.4):
            kit.box((x - 0.02, -0.25, -0.03), (x + 0.02, 0.5, -0.005), 0.0, 1)
    for i in range(4):
        with kit.at(-1.45 + i * 0.95 + kit.between(-0.08, 0.08), 0.0, 1.0 + kit.between(-0.12, 0.2)):
            stool(kit)


def stool(kit):
    kit.density = 0.0
    kit.use("steel", (0.62, 0.63, 0.62))
    for k in range(3):
        a = math.radians(k * 120 + 30)
        kit.tube([(math.sin(a) * 0.2, 0.0, math.cos(a) * 0.2), (math.sin(a) * 0.09, 0.7, math.cos(a) * 0.09)], 0.014, 5)
    kit.tube([(math.sin(a) * 0.155, 0.3, math.cos(a) * 0.155) for a in np.linspace(0, 2 * math.pi, 11)[:-1]], 0.01, 4,
             closed=True)
    kit.use("plain", (0.94, 0.94, 0.94), "accent")
    kit.turned([(0.0, 0.69), (0.16, 0.7), (0.17, 0.73), (0.15, 0.76), (0.0, 0.765)], 14)


def high_table(kit):
    """A table one stands at, with what somebody left on it."""
    kit.density = 0.0
    kit.use("steel", (0.5, 0.51, 0.51))
    kit.turned([(0.28, 0.0), (0.26, 0.03), (0.04, 0.06), (0.035, 1.06)], 12)
    kit.use("timber", (0.76, 0.6, 0.42))
    kit.turned([(0.0, 1.05), (0.33, 1.05), (0.34, 1.08), (0.33, 1.1), (0.0, 1.1)], 16)
    kit.use("plain", (0.94, 0.92, 0.86))
    with kit.at(0.1, 1.1, 0.05):
        kit.turned([(0.0, 0.0), (0.035, 0.0), (0.045, 0.11), (0.038, 0.11), (0.0, 0.08)], 8)
    kit.box((-0.2, 1.1, -0.1), (-0.02, 1.115, 0.06), 0.0)


def lights_on_a_string(kit, a, c, sag=0.55, gap=0.55):
    """Small bulbs on a wire between two places. Returns where they hang."""
    kit.density = 0.0
    count = max(4, round(math.dist(a, c) / gap))
    path = [tuple(float(v) for v in q) for q in quay.hang(a, c, sag, count + 1)]
    kit.use("plain", (0.12, 0.12, 0.13))
    kit.tube(path, 0.009, 3, caps=False)
    for i, (x, y, z) in enumerate(path[1:-1]):
        kit.use("plain", (0.12, 0.12, 0.13))
        kit.box((x - 0.018, y - 0.07, z - 0.018), (x + 0.018, y, z + 0.018), 0.0)
        kit.use("plain", [(1.0, 0.86, 0.6), (1.0, 0.72, 0.5), (1.0, 0.92, 0.7)][i % 3], "lamp")
        with kit.at(x, y - 0.12, z):
            kit.turned([(0.0, -0.05), (0.045, -0.02), (0.045, 0.02), (0.018, 0.055)], 7)
    return path


# --- the place to skate ------------------------------------------------------------------------

def skate_floor(x0, x1, z0, z1):
    """What is painted on the slab, seen from above; y grows away from the
    camera."""
    wide, deep = x1 - x0, z1 - z0
    pic = Picture(wide, deep)
    grey = (0.5, 0.5, 0.49)
    pic.box(0.0, 0.0, wide, deep, grey)
    tones = [PETROL, TEAL, SKY, PLUM]
    for k in range(5):
        pic.round(wide * 0.3, deep * 0.42, 3.1 - k * 0.55, tones[k % 4] if k % 2 == 0 else tuple(0.5 * (a + g) for a,
                                                                                                 g in zip(BONE,
                                                                                                          grey)), 36)
    pic.round(wide * 0.3, deep * 0.42, 0.5, ACCENT, 20)
    for k in range(4):
        x = wide * 0.62 + k * 0.62
        pic.fill([(x, 0.0), (x + 0.34, 0.0), (x + 2.1, deep), (x + 1.76, deep)], tones[k % 4] if k != 1 else ACCENT)
    return pic


def skate_spot(kit, x0, x1, z0, z1):
    """A slab with a quarter pipe, a block to grind and a rail."""
    y = 0.05
    with kit.light(0.0):
        kit.use("concrete", RAW)
        kit.box((x0, -0.1, z0), (x1, y - 0.006, z1), 0.01, 0)
    skate_floor(x0, x1, z0, z1).lay(kit, "concrete", 11.0, place=lambda u, v: (x0 + u, y, z1 - v))
    # The quarter pipe rises towards positive x, so that one sees its curve.
    radius, top = 2.0, math.radians(74)
    at, a, c = x1 - 3.1, z0 + 0.5, z1 - 1.2
    curve = [(at + radius * math.sin(t), y + radius * (1.0 - math.cos(t))) for t in np.linspace(0.0, top, 11)]
    ex, ey = curve[-1]
    back = ex + 1.05
    with kit.light(10.0):
        kit.use("timber", (0.74, 0.66, 0.54), size=1.6)
        kit.surface([[(x, h, c) for x, h in curve], [(x, h, a) for x, h in curve]], flip=False)
        kit.use("timber", (0.62, 0.54, 0.44), size=1.6)
        kit.box((ex - 0.02, ey - 0.05, a), (back, ey, c), 0.0, 2)
    side = Picture(back - at, ey - y + 0.1)
    outline = [(x - at, h - y) for x, h in curve] + [(back - at, ey - y), (back - at, 0.0)]
    side.fill(outline, PLUM)
    for k, tone in enumerate((CORAL, OCHRE, BONE)):
        off = 0.16 + k * 0.17
        side.fill([(x - at + off * 1.7, max(h - y - off, 0.0)) for x, h in curve if h - y > off]
                  + [(back - at, ey - y - off), (back - at, 0.0), (off * 5.0, 0.0)], tone)
    side.ball(back - at - 0.62, 0.48, 0.3, turn=12)
    with kit.at(at, y, c):
        side.lay(kit, "plaster", 12.0, proud=0.0)
    with kit.at(back, y, a, turn=180):
        kit.use("timber", (0.5, 0.44, 0.38))
        with kit.light(1.0):
            kit.add([(back - x, h - y, 0.0) for x, h in curve] + [(0.0, ey - y, 0.0), (0.0, 0.0, 0.0)],
                    [list(range(13))], [(x, h) for x, h in curve] + [(back, ey), (back, y)],
                    [(0, 0)] * 13, [0], [(2.0, 2.0)])
    with kit.at(back, 0.0, (a + c) / 2, turn=90), kit.light(5.0):
        kit.use("timber", (0.56, 0.5, 0.42))
        flat(kit, -(c - a) / 2, y, (c - a) / 2, ey, 0.0)
    with kit.light(0.0):
        kit.use("steel", (0.72, 0.73, 0.73))
        kit.tube([(ex, ey + 0.005, a - 0.03), (ex, ey + 0.005, c + 0.03)], 0.032, 8)
        for z in (a + 0.06, (a + c) / 2, c - 0.06):
            kit.tube([(back - 0.05, ey, z), (back - 0.05, ey + 0.95, z)], 0.022, 6)
        for h in (0.5, 0.95):
            kit.tube([(back - 0.05, ey + h, a + 0.06), (back - 0.05, ey + h, c - 0.06)], 0.022, 6)
    # A long block with edges of steel, waxed dark.
    bx, bz = x0 + 0.5, z1 - 1.7
    with kit.light(10.0):
        kit.use("concrete", (0.62, 0.61, 0.58))
        kit.box((bx, y, bz - 0.85), (bx + 3.3, y + 0.42, bz), 0.0, 0)
    block = Picture(3.3, 0.4)
    for k in range(12):
        x = -0.3 + k * 0.32
        block.fill([(x, 0.0), (x + 0.16, 0.0), (x + 0.46, 0.4), (x + 0.3, 0.4)], ACCENT if k % 3 == 0 else INK)
    with kit.at(bx, y, bz):
        block.lay(kit, "plaster", 10.0, proud=0.006)
    with kit.light(0.0):
        kit.use("steel", (0.56, 0.56, 0.55))
        for z in (bz, bz - 0.85):
            kit.box((bx - 0.01, y + 0.39, z - 0.03), (bx + 3.31, y + 0.43, z + 0.03), 0.0, 0)
        # The rail.
        rx, rz = x0 + 0.9, z0 + 1.9
        kit.use("plain", (0.94, 0.94, 0.94), "accent")
        kit.tube([(rx - 0.25, y, rz), (rx, y + 0.42, rz), (rx + 4.0, y + 0.42, rz), (rx + 4.25, y, rz)], 0.032, 8)
        for x in (rx + 1.35, rx + 2.7):
            kit.tube([(x, y, rz), (x, y + 0.42, rz)], 0.026, 6)
    with kit.at(bx + 2.3, y + 0.43, bz - 0.4, turn=18):
        board(kit)
    with kit.at(x0 + 4.4, y, z1 - 2.6, turn=-38):
        board(kit, CORAL)
    with kit.at(back + 0.14, 0.02, c - 0.5, turn=90, roll=0), kit.at(tilt=-72):
        board(kit, TEAL)


def board(kit, paint=OCHRE):
    """A skateboard that stands on its wheels along x."""
    kit.density = 0.0
    x = [-0.4, -0.36, -0.28, -0.2, 0.2, 0.28, 0.36, 0.4]
    wide = [0.02, 0.07, 0.1, 0.1, 0.1, 0.1, 0.07, 0.02]
    lift = [0.05, 0.035, 0.012, 0.0, 0.0, 0.012, 0.035, 0.05]
    rows = [[(a, 0.105 + h, -w) for a, w, h in zip(x, wide, lift)],
            [(a, 0.105 + h, w) for a, w, h in zip(x, wide, lift)]]
    kit.use("rubber", (0.5, 0.5, 0.5))
    kit.surface(rows, flip=True)
    kit.use("plain", paint)
    kit.surface([[(q[0], q[1] - 0.012, q[2]) for q in row] for row in rows])
    kit.use("plain", BONE)
    for s in (-1, 1):
        for d in (-1, 1):
            with kit.at(s * 0.24, 0.03, d * 0.085 - 0.017, tilt=90):
                kit.turned([(0.0, 0.0), (0.028, 0.0), (0.03, 0.017), (0.028, 0.034), (0.0, 0.034)], 8)
    kit.use("steel")
    for s in (-1, 1):
        kit.box((s * 0.24 - 0.02, 0.025, -0.06), (s * 0.24 + 0.02, 0.095, 0.06), 0.0)


# --- what gathers ------------------------------------------------------------------------------

def trolley(kit):
    """A shopping trolley that came a long way."""
    kit.density = 0.0
    wire = (0.68, 0.7, 0.71)
    kit.use("steel", wire)

    def corner(t, h):
        # The basket is narrower at its foot and at its nose.
        w = (0.24 + 0.05 * h) * (1.0 - 0.18 * t)
        return -0.42 + 0.84 * t + 0.05 * h * (1 if t > 0.5 else -1), 0.44 + 0.46 * h + 0.06 * (1 - t), w

    for h in (0.0, 0.33, 0.66, 1.0):
        loop = []
        for t, s in ((0, -1), (1, -1), (1, 1), (0, 1)):
            x, y, w = corner(t, h)
            loop.append((x, y, s * w))
        kit.tube(loop, 0.011 if h in (0.0, 1.0) else 0.007, 4, closed=True, caps=False)
    for t in np.linspace(0.0, 1.0, 8):
        ends = []
        for h in (1.0, 0.0):
            x, y, w = corner(t, h)
            ends.append((x, y, w))
        (ax, ay, aw), (bx, by, bw) = ends
        kit.tube([(ax, ay, -aw), (bx, by, -bw), (bx, by, bw), (ax, ay, aw)], 0.006, 3, caps=False)
    kit.tube([(-0.45, 0.48, -0.24), (-0.38, 0.14, -0.24), (0.42, 0.14, -0.2), (0.42, 0.14, 0.2), (-0.38, 0.14, 0.24),
              (-0.45, 0.48, 0.24)], 0.013, 5)
    for s in (-1, 1):
        kit.tube([(0.4, 0.14, s * 0.2), (0.44, 0.46, s * 0.2)], 0.013, 5)
    kit.use("plain", (0.94, 0.94, 0.94), "accent")
    kit.tube([(-0.58, 0.98, -0.28), (-0.58, 0.98, 0.28)], 0.018, 6)
    kit.use("steel", wire)
    for s in (-1, 1):
        kit.tube([(-0.47, 0.9, s * 0.28), (-0.58, 0.98, s * 0.28)], 0.012, 4)
    kit.use("rubber")
    for x, w in ((-0.38, 0.23), (0.4, 0.2)):
        for s in (-1, 1):
            with kit.at(x, 0.055, s * w - 0.014, tilt=90):
                kit.turned([(0.0, 0.0), (0.055, 0.0), (0.055, 0.028), (0.0, 0.028)], 9)


def jersey(kit, kind, long=2.4):
    """A barrier of concrete, painted by whoever came by."""
    half = [(-0.3, 0.0), (0.3, 0.0), (0.3, 0.1), (0.15, 0.34), (0.09, 0.84), (-0.09, 0.84), (-0.15, 0.34), (-0.3, 0.1)]
    with kit.light(8.0):
        kit.use("concrete", CONCRETE).shade(0.08)
        points = [(-long / 2, y, z) for z, y in half] + [(long / 2, y, z) for z, y in half]
        faces = [list(range(8)), list(range(8, 16))[::-1]] + [[i, i + 8, (i + 1) % 8 + 8,
                                                               (i + 1) % 8] for i in range(8)]
        kit.solid(points, faces, 0.0, 0)
    pic = murals.barrier(long - 0.2, 0.84, kind)

    def place(u, v):
        y = 0.02 + v * 0.95
        return u - long / 2 + 0.1, y, float(np.interp(y, [0.0, 0.1, 0.34, 0.84], [0.3, 0.3, 0.15, 0.09])) + 0.012

    pic.lay(kit, density=8.0, place=place)


def bollard(kit):
    kit.density = 0.0
    kit.use("steel", (0.34, 0.35, 0.37))
    kit.turned([(0.075, -0.05), (0.075, 0.62)], 10)
    kit.use("plain", (0.94, 0.94, 0.94), "accent")
    kit.turned([(0.0765, 0.62), (0.0765, 0.76)], 10)
    kit.use("steel", (0.34, 0.35, 0.37))
    kit.turned([(0.075, 0.76), (0.075, 0.9), (0.05, 0.94), (0.0, 0.95)], 10)


def container(kit, tone=(0.36, 0.44, 0.38)):
    """A big bin on wheels with a lid."""
    kit.density = 0.0
    kit.use("plain", tone)
    kit.solid([(-0.6, 0.2, -0.42), (0.6, 0.2, -0.42), (0.6, 0.2, 0.42), (-0.6, 0.2, 0.42), (-0.68, 1.12, -0.5),
               (0.68, 1.12, -0.5),
               (0.68, 1.12, 0.5), (-0.68, 1.12, 0.5)],
              [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]], 0.03, steps=2)
    for s in (-1, 1):
        kit.box((s * 0.3 - 0.03, 0.3, 0.42), (s * 0.3 + 0.03, 1.05, 0.5), 0.01, 1)
    kit.use("plain", tuple(c * 0.72 for c in tone))
    kit.surface([[(x, 1.13 + 0.17 * math.cos(z / 0.54 * math.pi / 2),
                   z) for x in (-0.71, 0.71)] for z in (0.54, 0.3, 0.0, -0.3, -0.54)])
    kit.box((-0.71, 1.09, -0.54), (0.71, 1.14, 0.54), 0.01, 0)
    kit.use("rubber")
    for x in (-0.5, 0.5):
        for z in (-0.32, 0.32):
            with kit.at(x, 0.1, z - 0.03, tilt=90):
                kit.turned([(0.0, 0.0), (0.1, 0.0), (0.1, 0.06), (0.0, 0.06)], 10)


def bag(kit, tone=(0.16, 0.17, 0.19)):
    """A full bag with its neck tied."""
    kit.density = 0.0
    kit.use("plain", tone)
    lean = kit.between(0.85, 1.1)
    kit.turned([(0.0, 0.0), (0.24 * lean, 0.02), (0.31, 0.16), (0.27, 0.34), (0.13, 0.48), (0.045, 0.53), (0.09, 0.61),
                (0.0, 0.58)], 9,
               squash=(1.0, kit.between(0.75, 1.0)))


def table_tennis(kit):
    """A table cast in concrete with a net of steel; it is long along x."""
    with kit.light(9.0):
        kit.use("concrete", (0.5, 0.62, 0.6))
        kit.box((-1.37, 0.68, -0.76), (1.37, 0.76, 0.76), 0.0, 0)
    with kit.light(0.0):
        kit.use("concrete", RAW)
        for s in (-1, 1):
            kit.solid([(s * 0.85 - 0.16, -0.05, -0.55), (s * 0.85 + 0.16, -0.05, -0.55), (s * 0.85 + 0.16, -0.05, 0.55),
                       (s * 0.85 - 0.16, -0.05, 0.55), (s * 0.85 - 0.11, 0.68, -0.38), (s * 0.85 + 0.11, 0.68, -0.38),
                       (s * 0.85 + 0.11, 0.68, 0.38), (s * 0.85 - 0.11, 0.68, 0.38)],
                      [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]], 0.012)
        kit.use("plain", BONE)
        for a, c in (((-1.37, -0.76), (1.37, -0.735)), ((-1.37, 0.735), (1.37, 0.76)), ((-1.37, -0.76), (-1.345, 0.76)),
                     ((1.345, -0.76), (1.37, 0.76)), ((-1.37, -0.008), (1.37, 0.008))):
            kit.add([(a[0], 0.764, c[1]), (c[0], 0.764, c[1]), (c[0], 0.764, a[1]), (a[0], 0.764, a[1])],
                    [[0, 1, 2, 3]],
                    [(0, 0), (1, 0), (1, 1), (0, 1)])
        kit.use("steel", (0.66, 0.68, 0.68))
        kit.box((-0.012, 0.76, -0.84), (0.012, 0.91, 0.84), 0.0, 2)


def nook(kit):
    """Where the same people sit every evening: a sofa, a drum for a table,
    crates, tyres, a rug."""
    kit.density = 0.0
    kit.use("canvas", (0.5, 0.3, 0.28), size=0.8)
    kit.add([(-1.3, 0.012, 1.55), (1.25, 0.012, 1.62), (1.3, 0.012, -0.5), (-1.25, 0.012, -0.55)], [[0, 1, 2, 3]],
            [(0, 0), (2.6, 0), (2.6, 2.1), (0, 2.1)])
    kit.use("canvas", (0.76, 0.64, 0.44), size=0.8)
    for k in range(3):
        r = 0.9 - k * 0.3
        kit.add([(-r * 1.1, 0.016 + k * 0.002, 0.55 + r * 0.9), (r * 1.1, 0.016 + k * 0.002, 0.55 + r * 0.9),
                 (r * 1.1, 0.016 + k * 0.002, 0.55 - r * 0.9), (-r * 1.1, 0.016 + k * 0.002, 0.55 - r * 0.9)],
                 [[0, 1, 2, 3]],
                [(0, 0), (1, 0), (1, 1), (0, 1)])
        kit.use("canvas", (0.34, 0.4, 0.44) if k == 0 else (0.5, 0.3, 0.28), size=0.8)
    with kit.at(0.0, 0.0, -0.3):
        junk.sofa(kit)
    with kit.at(0.2, 0.0, 1.0, scale=0.9):
        junk.spool(kit)
    with kit.at(-1.75, 0.0, 0.65, turn=24):
        cargo.crate(kit, (0.5, 0.42, 0.42), 0.95)
    with kit.at(1.75, 0.0, 0.8, turn=-15):
        cargo.crate(kit, (0.46, 0.44, 0.46), 1.05)
    with kit.at(-1.6, 0.0, -0.6):
        cargo.drum(kit, (0.56, 0.5, 0.36))
    with kit.at(1.55, 0.1, -0.55):
        junk.tyre(kit, 0.31)
    with kit.at(1.52, 0.3, -0.52):
        junk.tyre(kit, 0.3)


def ramp(kit, long=2.4, high=0.62, wide=2.4):
    """A wedge of boards: it rises towards positive x."""
    with kit.light(9.0):
        kit.use("timber", (0.7, 0.62, 0.5), size=1.5)
        kit.solid([(-long / 2, 0.0, -wide / 2), (long / 2, 0.0, -wide / 2), (long / 2, 0.0, wide / 2),
                   (-long / 2, 0.0, wide / 2),
                   (-long / 2, 0.02, -wide / 2), (long / 2, high, -wide / 2), (long / 2, high, wide / 2),
                   (-long / 2, 0.02, wide / 2)],
                  [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]], 0.0)


def planter(kit, long=2.2):
    """A box of concrete with a bush or two that nobody waters."""
    kit.density = 0.0
    kit.use("concrete", CONCRETE).shade(0.06)
    for z in (-0.38, 0.3):
        kit.box((-long / 2, 0.0, z), (long / 2, 0.5, z + 0.08), 0.012, 0)
    for s in (-1, 1):
        kit.box((s * (long / 2 - 0.04) - 0.04, 0.0, -0.3), (s * (long / 2 - 0.04) + 0.04, 0.5, 0.3), 0.012, 2)
    kit.use("bark", (0.5, 0.42, 0.34))
    kit.add([(-long / 2, 0.42, 0.34), (long / 2, 0.42, 0.34), (long / 2, 0.42, -0.34), (-long / 2, 0.42, -0.34)],
            [[0, 1, 2, 3]],
            [(0, 0), (long, 0), (long, 0.7), (0, 0.7)])
    for i in range(round(long / 0.7)):
        with kit.at(-long / 2 + 0.45 + i * 0.68, 0.42, kit.between(-0.08, 0.08)):
            homes.bush(kit, kit.between(0.26, 0.36), None, 12)
