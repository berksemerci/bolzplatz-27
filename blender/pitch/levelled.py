# SPDX-License-Identifier: GPL-2.0-or-later
"""The earth of the lot once its ruts are filled and somebody has gone over
it with a rake, one pull beside the other, and the same earth after a
roller: what they look like from close by, and what is where on the floor.

    blender -b --factory-startup -P blender/pitch/levelled.py

Writes to godot/art/models/pitch/:
    raked_normal.webp    one pull of the rake, 3.2 metres long and 1.6 wide:
                         the furrows of its teeth, and along both edges what
                         has run out past the last tooth
    raked_surface.webp   red: tone, green: stones, blue: how high it stands
    levelled_marks.webp  the whole floor. Red: where feet have trodden the
                         furrows flat again, green: weeds, blue: damp
    rolled_normal.webp   rolled earth, a texture that repeats every 3 metres
    rolled_surface.webp  red: tone, green: hairline cracks, blue: height
    packed_marks.webp    the whole floor. Red: trodden to a shine, green:
                         weeds, blue: where dust has settled
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import texture_kit as kit  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
# One pull of the rake: how long and how wide, in metres and in pixels.
PULL = (3.2, 1.6)
PULL_SIZE = (1024, 512)
TEETH = 53
TILE = 3.0
SIZE = 1024
# The whole floor in metres, and in pixels.
FLOOR = (46.0, 26.0)
MARKS = (1536, 868)


def _crumbs(shape, cells, rarity, largest, seed):
    """Crumbs that lie loose: how far each stands out, from 0 to 1, and which
    of them a pixel belongs to."""
    near, _, owner = kit.grains(shape, cells, seed)
    rng = np.random.default_rng(seed + 1)
    count = cells[0] * cells[1]
    size = (rng.random(count) ** rarity * largest)[owner]
    round_top = np.sqrt(np.clip(1.0 - (near / (size + 1e-3)) ** 2, 0.0, 1.0))
    return round_top * (size > 0.08), size, owner


def raked():
    w, h = PULL_SIZE
    shape = (h, w)
    metre = w / PULL[0]
    y = (np.mgrid[0:h, 0:w][0] + 0.5) / metre
    wide = kit.clouds(shape, 200, 1, 1.9)
    clods = kit.clouds(shape, 40, 2, 1.7)
    grit = kit.clouds(shape, 7, 3, 0.8)
    # No hand pulls quite straight, and every tooth jumps now and then.
    sway = (kit.clouds(shape, 300, 4, 2.4, stretch=(0.5, 2.0)) - 0.5) * 0.045
    pressed = kit.clouds(shape, 70, 5, 1.4, stretch=(0.5, 5.0))
    phase = (y + sway) / PULL[1] * TEETH
    tooth = np.abs(phase - np.floor(phase) - 0.5) * 2.0
    furrow = 1.0 - kit.smoothstep(0.0, 0.72, tooth)
    heaped = kit.smoothstep(0.62, 0.95, tooth)
    deep = 0.12 + 1.15 * kit.smoothstep(0.22, 0.8, pressed)
    height = (wide - 0.5) * 0.010 + (clods - 0.5) * 0.0034 + (grit - 0.5) * 0.0016
    height += deep * (heaped * 0.0004 - furrow * 0.0008)
    # Loose earth runs out past the last tooth on either side.
    side = np.minimum(y, PULL[1] - y)
    spill = np.exp(-(side / 0.055) ** 2) * (0.3 + 1.1 * kit.clouds(shape, 46, 6, 1.6))
    height += spill * 0.003
    lumps, size, _ = _crumbs(shape, (62, 124), 5.0, 0.46, 7)
    lumps = lumps * np.clip(0.35 + spill + heaped * 0.5, 0.0, 1.0)
    height += lumps * size * 0.016
    near, _, owner = kit.grains(shape, (15, 30), 9)
    rng = np.random.default_rng(10)
    size = np.where(rng.random(450) > 0.965, rng.uniform(0.09, 0.2, 450), 0.0)[owner]
    stones = np.sqrt(np.clip(1.0 - (near / (size + 1e-3)) ** 2, 0.0, 1.0)) * (size > 0)
    height = height * (1.0 - 0.7 * (stones > 0)) + stones * size * 0.05
    kit.save(os.path.join(OUT, "raked_normal.webp"), kit.normal_map(height, 1.0 / metre), 84)

    # On a scale of its own: stretched, even shallow furrows would look deep.
    stands = np.clip(0.5 + (height - kit.blur(height, 14.0)) / 0.012, 0.0, 1.0)
    tone = 0.5 + (stands - 0.5) * 0.15 + (clods - 0.5) * 0.07 + (grit - 0.5) * 0.07
    # What the teeth turn up is damper than what has lain in the sun.
    tone += deep * (heaped * 0.009 - furrow * 0.018) + spill * 0.010 + lumps * 0.03
    mask = kit.smoothstep(0.0, 0.25, stones)
    shade = rng.uniform(0.44, 0.66, 450)[owner]
    tone = tone * (1.0 - mask) + mask * (shade + (grit - 0.5) * 0.1)
    kit.save(os.path.join(OUT, "raked_surface.webp"), np.stack([tone, mask, stands], -1), 86)


def rolled():
    shape = (SIZE, SIZE)
    wide = kit.clouds(shape, 300, 21, 2.1)
    grit = kit.clouds(shape, 6, 22, 0.7)
    pores = kit.clouds(shape, 26, 23, 1.2)
    # Small stones that the roller has pressed in until they are flush.
    near, _, owner = kit.grains(shape, (110, 110), 24)
    rng = np.random.default_rng(25)
    size = np.where(rng.random(12100) > 0.80, rng.uniform(0.10, 0.36, 12100), 0.0)[owner]
    shade = rng.uniform(-0.08, 0.10, 12100)[owner]
    pressed_in = 1.0 - kit.smoothstep(size * 0.75, size + 0.04, near)
    pressed_in *= size > 0
    # Drying earth opens in hairlines that meet; most of them stay shut.
    warp = (kit.clouds(shape, 110, 26, 2.6) - 0.5) * 60
    warp_y = (kit.clouds(shape, 110, 27, 2.6) - 0.5) * 60
    rows, columns = np.mgrid[0:SIZE, 0:SIZE]
    near, second, _ = kit.grains(shape, (9, 9), 28)
    gap = second - near
    gap = gap[(rows + warp_y.astype(int)) % SIZE, (columns + warp.astype(int)) % SIZE]
    opened = kit.smoothstep(0.50, 0.72, kit.clouds(shape, 240, 29, 1.6))
    crack = (1.0 - kit.smoothstep(0.006, 0.024, gap)) * opened
    crack *= 0.45 + 0.8 * kit.clouds(shape, 40, 30, 1.3)
    # Its sides are rounded, and darker than the bright wall is wide: a sharp
    # one that catches the sun looks like a ridge.
    crack = np.clip(kit.blur(crack, 0.6) * 1.35, 0.0, 1.0)
    height = (wide - 0.5) * 0.006 + (grit - 0.5) * 0.0011 + (pores - 0.5) * 0.0018
    height += pressed_in * 0.0007 - kit.blur(crack, 0.8) * 0.0016
    kit.save(os.path.join(OUT, "rolled_normal.webp"), kit.normal_map(height, TILE / SIZE), 82)
    tone = 0.5 + (grit - 0.5) * 0.10 + (pores - 0.5) * 0.08 + (wide - 0.5) * 0.06
    tone += pressed_in * shade - crack * 0.17
    stands = kit.normalised(pores * 0.6 + grit * 0.4 + pressed_in * 0.15, 2.2)
    kit.save(os.path.join(OUT, "rolled_surface.webp"), np.stack([tone, crack, stands], -1), 84)


def floors():
    w, h = MARKS
    shape = (h, w)
    metre = w / FLOOR[0]
    y, x = np.mgrid[0:h, 0:w]
    x = (x + 0.5) / metre - FLOOR[0] * 0.5
    y = (y + 0.5) / metre - FLOOR[1] * 0.5
    ax = np.abs(x)

    def spot(cx, cy, rx, ry, strength):
        return strength * np.exp(-((ax - cx) / rx) ** 2 - ((y - cy) / ry) ** 2)

    broad = kit.clouds(shape, 320, 41, 1.8)
    fleck = kit.clouds(shape, 56, 42, 1.4)
    small = kit.clouds(shape, 12, 43, 1.1)
    out = np.maximum(ax - 20.0, np.abs(y) - 10.0)

    # Where a game has been played since the rake went over it.
    use = spot(18.7, 0.0, 1.9, 2.3, 1.0) + spot(15.6, 0.0, 3.4, 3.4, 0.55)
    use += spot(0.0, 0.0, 2.6, 2.1, 0.7) + spot(14.0, 0.0, 0.8, 0.8, 0.3)
    trodden = np.clip(use * (0.5 + 0.9 * fleck) + 0.35 * kit.smoothstep(0.6, 0.95, broad) * fleck,
                      0.0, 1.0)
    # Paths that people take to the ball that rolled away.
    weeds = kit.smoothstep(0.4, 3.0, out) * 0.55 * (0.3 + 1.1 * fleck)
    weeds += 0.30 * kit.smoothstep(0.80, 0.97, broad) * (out > -3.0)
    tufts = kit.smoothstep(1.06 - 0.6 * weeds, 1.16 - 0.6 * weeds, small * 0.65 + fleck * 0.5)
    weeds = np.clip(tufts * (0.5 + 0.6 * small), 0.0, 1.0) * kit.smoothstep(0.04, 0.2, weeds)
    # What fills the old ruts and hollows is fresh, and holds its damp.
    damp = kit.smoothstep(0.62, 0.34, kit.clouds(shape, 210, 44, 2.0)) * 0.7
    damp = np.clip(damp * (0.5 + 0.7 * fleck) * (1.0 - 0.8 * np.clip(use, 0, 1)), 0.0, 1.0)
    kit.save(os.path.join(OUT, "levelled_marks.webp"), np.stack([trodden, weeds, damp], -1), 84)

    # Feet polish rolled earth first where they turn: at the goals, at the
    # centre, and in two lanes along the wings.
    use = spot(18.7, 0.0, 2.1, 2.7, 1.0) + spot(15.4, 0.0, 3.6, 3.8, 0.55)
    use += spot(0.0, 0.0, 2.9, 2.5, 0.75) + spot(14.0, 0.0, 1.0, 1.0, 0.3)
    use += 0.35 * np.exp(-((np.abs(y) - 6.8) / 1.5) ** 2) * np.exp(-(ax / 15.0) ** 4)
    shine = np.clip(use * (0.6 + 0.7 * fleck), 0.0, 1.0)
    weeds = kit.smoothstep(1.4, 3.0, out) * 0.42 * (0.2 + 1.2 * fleck)
    tufts = kit.smoothstep(1.06 - 0.6 * weeds, 1.16 - 0.6 * weeds, small * 0.65 + fleck * 0.5)
    weeds = np.clip(tufts * (0.5 + 0.6 * small), 0.0, 1.0) * kit.smoothstep(0.04, 0.2, weeds)
    # Dust drifts in long flat tongues, and the wind leaves it at the rim.
    drift = kit.clouds(shape, 200, 46, 1.9, stretch=(0.6, 1.7))
    dust = kit.smoothstep(0.42, 0.8, drift) * 0.8 + kit.smoothstep(-0.5, 2.5, out) * 0.4
    dust = np.clip(dust * (0.6 + 0.6 * fleck) * (1.0 - 0.7 * np.clip(use, 0, 1)), 0.0, 1.0)
    kit.save(os.path.join(OUT, "packed_marks.webp"), np.stack([shine, weeds, dust], -1), 84)


if __name__ == "__main__":
    raked()
    rolled()
    floors()
