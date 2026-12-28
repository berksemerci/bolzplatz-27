# SPDX-License-Identifier: GPL-2.0-or-later
"""Puts the harbour together: which thing stands where. Imported by build.py."""
import math

import bpy
import numpy as np

import boats
import cargo
import plan as p
import quay
from kit import Kit


def _quay():
    kit = Kit("Quay", seed=5)
    quay.edge(kit)
    quay.rails(kit)
    kit.density = 0.0
    for i in range(17):
        x = -60.0 + i * 7.5
        with kit.at(x, 0.0, p.EDGE + 0.95):
            quay.bollard(kit, 3 if abs(x) < 40 and i % 2 == 0 else 0)
    return kit


def _boats():
    kit = Kit("Boats", seed=7)
    with kit.at(-3.5, p.WATER, p.EDGE - 3.1):
        boats.barge(kit)
    with kit.at(-24.5, p.WATER, p.EDGE - 2.2, turn=180):
        boats.fishing_boat(kit)
    with kit.at(16.6, p.WATER, p.EDGE - 8.0, turn=-90):
        boats.launch(kit)
    with kit.at(21.6, p.WATER, p.EDGE - 11.0, turn=82):
        boats.rowing_boat(kit)
    with kit.at(19.3, 0.0, p.EDGE):
        quay.jetty(kit)
    kit.density = 0.0
    return kit


def build():
    """All kits with the set of materials each uses."""
    ground = Kit("Paving", seed=3)
    quay.paving(ground)
    cargo_kit = Kit("Cargo", seed=9)
    kinds = [lambda k: cargo.crate(k), lambda k: cargo.barrel(k), lambda k: cargo.drum(k),
             lambda k: cargo.fish_boxes(k), lambda k: cargo.coil(k), lambda k: cargo.net_heap(k),
             lambda k: cargo.pots(k), lambda k: cargo.sacks(k), lambda k: cargo.pallets(k, 4),
             lambda k: cargo.bin_(k), lambda k: cargo.life_ring(k), lambda k: cargo.handcart(k),
             lambda k: cargo.anchor(k), lambda k: cargo.gull(k), lambda k: quay.lamp(k)]
    for i, make in enumerate(kinds):
        with cargo_kit.at(-26 + i * 3.6, 0.0, -16.6):
            make(cargo_kit)
    cargo_kit.density = 9.0
    with cargo_kit.at(30.0, 0.0, -9.0, turn=90):
        cargo.container(cargo_kit)
    return [(ground, "ground"), (_quay(), "things"), (_boats(), "things"), (cargo_kit, "things")]


def stand_ins():
    """What throws light and shadow without being part of the harbour: the
    pitch, its boards, the water."""
    made = []

    def plate(name, x0, x1, z0, z1, y, colour):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(x0, -z1, y), (x1, -z1, y), (x1, -z0, y), (x0, -z0, y)], [],
                         [(0, 1, 2, 3)])
        layer = mesh.attributes.new("Bounce", "FLOAT_COLOR", "FACE")
        layer.data.foreach_set("color", [*colour, 1.0])
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        made.append(thing)

    plate("pitch", -p.CAGE_X, p.CAGE_X, -p.CAGE_Z, p.CAGE_Z, 0.0, (0.2, 0.23, 0.27))
    plate("water", -420.0, 420.0, p.FAR_EDGE, p.EDGE + 0.1, p.WATER, (0.03, 0.05, 0.05))
    return made
