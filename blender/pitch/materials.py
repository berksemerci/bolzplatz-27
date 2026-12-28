# SPDX-License-Identifier: GPL-2.0-or-later
"""The stuff the cage and the goals are made of: painted steel, painted
planks and cast concrete, as textures that repeat every two metres.

    blender -b --factory-startup -P blender/pitch/materials.py

Writes to godot/art/models/pitch/, for each of steel, planks and concrete,
NAME_normal.webp and NAME_surface.webp. The surface has its tone in red (0.5
leaves a colour as it is), its roughness in green, and in blue where there
is still paint on it.
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import texture_kit as kit  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
SIZE = 1024
TILE = 2.0
SHAPE = (SIZE, SIZE)


def _write(name, height, tone, rough, cover):
    kit.save(os.path.join(OUT, name + "_normal.webp"), kit.normal_map(height, TILE / SIZE), 88)
    kit.save(os.path.join(OUT, name + "_surface.webp"), np.stack([tone, rough, cover], -1), 90)


def steel():
    """Brushed-on enamel over old coats, chipped to the rust."""
    brush = kit.clouds(SHAPE, 30, 1, 1.2, stretch=(1.0, 9.0))
    dents = kit.clouds(SHAPE, 130, 2, 2.2)
    chips = kit.clouds(SHAPE, 34, 3, 1.55) * 0.7 + kit.clouds(SHAPE, 300, 4, 1.8) * 0.45
    cover = 1.0 - kit.smoothstep(0.725, 0.745, chips)
    near = kit.blur(1.0 - cover, 5.0)
    pits = kit.clouds(SHAPE, 9, 5, 0.9)
    height = cover * 0.0011 + brush * 0.0005 + dents * 0.0022 + (1.0 - cover) * pits * 0.0011
    run = kit.clouds(SHAPE, 50, 6, 1.5, stretch=(1.0, 6.0))
    tone = 0.5 + (brush - 0.5) * 0.08 + (dents - 0.5) * 0.12 - near * 0.5 * cover
    tone = np.where(cover > 0.5, tone, 0.30 + 0.5 * pits)
    rough = np.where(cover > 0.5, 0.42 + 0.26 * run + near * 0.5, 0.9)
    _write("steel", height, tone, rough, cover)


def planks():
    """Sawn softwood, painted some summers ago. The grain runs along x."""
    y = (np.arange(SIZE)[:, None] + 0.5) / SIZE
    warp = (kit.clouds(SHAPE, 260, 11, 2.2, stretch=(1.0, 5.0)) - 0.5) * 0.09
    # Knots push the rings aside.
    near, _, owner = kit.grains(SHAPE, (7, 3), 12)
    there = np.random.default_rng(13).random(21)[owner] > 0.45
    knot = np.where(there, np.exp(-(near / 0.085) ** 2), 0.0)
    rings = 0.5 + 0.5 * np.sin((y + warp + knot * 0.05) * 2 * np.pi * 46)
    fibre = kit.clouds(SHAPE, 14, 14, 1.0, stretch=(1.0, 26.0))
    grain = np.clip(rings ** 2.2 * 0.6 + fibre * 0.55, 0.0, 1.0)
    split = kit.smoothstep(0.80, 0.86, kit.clouds(SHAPE, 26, 15, 1.2, stretch=(1.0, 22.0)))
    peel = kit.clouds(SHAPE, 90, 16, 1.6, stretch=(1.0, 3.5)) * 0.72 + grain * 0.24 + split * 0.2
    cover = 1.0 - kit.smoothstep(0.665, 0.69, peel)
    height = grain * 0.0011 + cover * 0.0007 - split * 0.0026 - knot * 0.0006
    soil = kit.clouds(SHAPE, 200, 17, 1.8)
    tone = np.where(cover > 0.5, 0.5 + (grain - 0.4) * 0.09 - soil * 0.10 + 0.04,
                    0.30 + grain * 0.42 - knot * 0.2)
    tone = tone - split * 0.32 - kit.blur(1.0 - cover, 4.0) * 0.12 * cover
    rough = np.where(cover > 0.5, 0.62 + 0.18 * soil, 0.92)
    _write("planks", height, tone, rough, cover)


def concrete():
    """Cast kerbstones: sand, air holes and rain streaks."""
    sand = kit.clouds(SHAPE, 6, 21, 0.7)
    wide = kit.clouds(SHAPE, 260, 22, 1.8)
    mid = kit.clouds(SHAPE, 48, 23, 1.5)
    near, _, owner = kit.grains(SHAPE, (60, 60), 24)
    size = np.random.default_rng(25).random(3600)[owner] ** 3 * 0.26
    holes = 1.0 - kit.smoothstep(size * 0.6, size + 0.02, near)
    height = sand * 0.0012 + mid * 0.0030 + wide * 0.003 - holes * 0.0042
    tone = 0.5 + (sand - 0.5) * 0.16 + (wide - 0.5) * 0.22 + (mid - 0.5) * 0.14 - holes * 0.2
    rough = 0.9 - (mid - 0.5) * 0.1
    _write("concrete", height, tone, rough, np.ones(SHAPE))


if __name__ == "__main__":
    steel()
    planks()
    concrete()
