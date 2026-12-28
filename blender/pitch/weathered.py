# SPDX-License-Identifier: GPL-2.0-or-later
"""What the goals and boards of a poor ground are made of: timber of any age,
rust and zinc, as textures that repeat every two metres.

    blender -b --factory-startup -P blender/pitch/weathered.py

Writes to godot/art/models/pitch/ timber, rust and zinc, each as
NAME_normal.webp and NAME_surface.webp. The surfaces of rust and zinc are
read like those of materials.py. The surface of timber has the tone of its
grain in red (0.5 leaves a colour as it is), in green the order in which old
paint comes off (where it is low first), and in blue its cracks and knots.
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
import texture_kit as kit  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "pitch")
TILE = 2.0


def _write(name, height, red, green, blue, quality=(82, 82)):
    kit.save(os.path.join(OUT, name + "_normal.webp"), kit.normal_map(height, TILE / len(height)),
             quality[0])
    kit.save(os.path.join(OUT, name + "_surface.webp"), np.stack([red, green, blue], -1),
             quality[1])


def _ranks(a):
    """Every value replaced by its place among all of them, from 0 to 1, so
    that a third of the picture lies below a third."""
    order = np.empty(a.size)
    order[np.argsort(a, axis=None)] = np.linspace(0.0, 1.0, a.size)
    return order.reshape(a.shape)


def timber(size=1024):
    """Softwood that has stood in the rain. The grain runs along x."""
    shape = (size, size)
    y = (np.arange(size)[:, None] + 0.5) / size
    warp = (kit.clouds(shape, 300, 41, 2.3, stretch=(1.0, 5.0)) - 0.5) * 0.10
    near, _, owner = kit.grains(shape, (9, 4), 42)
    there = np.random.default_rng(43).random(36)[owner] > 0.55
    knot = np.where(there, np.exp(-(near / 0.075) ** 2), 0.0)
    rings = 0.5 + 0.5 * np.sin((y + warp + knot * 0.045) * 2 * np.pi * 38)
    fibre = kit.clouds(shape, 12, 44, 0.9, stretch=(1.0, 30.0))
    streak = kit.clouds(shape, 60, 45, 1.5, stretch=(1.0, 14.0))
    # Long cracks that follow the grain, a few of them wide.
    fine = kit.smoothstep(0.80, 0.87, kit.clouds(shape, 20, 46, 1.1, stretch=(1.0, 30.0)))
    wide = kit.smoothstep(0.86, 0.93, kit.clouds(shape, 44, 47, 1.5, stretch=(1.0, 20.0)))
    crack = np.maximum(fine * 0.6, wide)
    grain = np.clip(rings ** 1.8 * 0.55 + fibre * 0.6, 0.0, 1.0)
    tone = 0.50 + (grain - 0.5) * 0.30 + (streak - 0.5) * 0.36 - crack * 0.26 - knot * 0.16
    peel = (kit.clouds(shape, 130, 48, 1.7, stretch=(1.0, 2.6)) * 0.70 + (1.0 - grain) * 0.13
            + kit.clouds(shape, 22, 49, 1.3, stretch=(1.0, 4.0)) * 0.26 - crack * 0.25)
    height = grain * 0.0016 - crack * 0.0034 - knot * 0.0006 + streak * 0.0012
    _write("timber", height, tone, _ranks(peel), np.clip(np.maximum(crack, knot * 0.8), 0, 1))


def rust(size=512):
    """Steel tube that was painted once. Paint is left in scraps with a
    dark, lifted edge; the rust is orange where it is young, brown where it
    is old, and scaly."""
    shape = (size, size)
    wide = kit.clouds(shape, 85, 51, 1.8)
    mid = kit.clouds(shape, 20, 52, 1.4)
    fine = kit.clouds(shape, 4, 53, 0.8)
    run = kit.clouds(shape, 30, 54, 1.5, stretch=(1.0, 5.0))
    scraps = wide * 0.62 + mid * 0.34 + run * 0.12
    cover = kit.smoothstep(0.635, 0.655, scraps)
    near = kit.blur(cover, 2.5) * (1.0 - cover)
    scale = kit.smoothstep(0.52, 0.60, kit.clouds(shape, 13, 55, 1.2))
    rusty = np.clip(0.44 + (run - 0.5) * 0.7 + (mid - 0.5) * 0.45 + (fine - 0.5) * 0.35
                    - scale * 0.13, 0.05, 0.95)
    tone = np.where(cover > 0.5, 0.45 + (fine - 0.5) * 0.10 - (run - 0.4) * 0.22,
                    rusty - near * 0.12)
    height = cover * 0.0016 + scale * 0.0012 + fine * 0.0009 + mid * 0.0016
    _write("rust", height, tone, np.where(cover > 0.5, 0.66, 0.93), cover, (84, 88))


def zinc(size=512):
    """Hot-dip galvanised steel: crystals that catch the light each in its own
    way, and a dull bloom from the weather."""
    shape = (size, size)
    first, second, owner = kit.grains(shape, (84, 84), 61)
    rng = np.random.default_rng(62)
    # Each crystal is brushed in a direction of its own.
    way = rng.random(84 * 84)[owner] * np.pi
    y, x = np.mgrid[0:size, 0:size] / size
    feather = 0.5 + 0.5 * np.sin((x * np.cos(way) + y * np.sin(way)) * 2 * np.pi * 120)
    own = rng.random(84 * 84)[owner]
    edge = 1.0 - kit.smoothstep(0.0, 0.10, second - first)
    bloom = kit.clouds(shape, 75, 63, 1.8)
    tone = 0.50 + (own - 0.5) * 0.11 + (feather - 0.5) * 0.045 + edge * 0.03 + (bloom - 0.5) * 0.08
    rough = 0.36 + own * 0.20 + (bloom - 0.4) * 0.24
    height = own * 0.00022 + feather * 0.00008 + kit.clouds(shape, 45, 64, 2.0) * 0.0016
    _write("zinc", height, tone, np.clip(rough, 0.2, 0.9), np.ones(shape))


if __name__ == "__main__":
    timber()
    rust()
    zinc()
