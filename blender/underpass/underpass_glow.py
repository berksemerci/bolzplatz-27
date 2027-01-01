# SPDX-License-Identifier: GPL-2.0-or-later
"""Lamps of more than one colour. The bake hangs the same warm light into
every lamp; below a bridge tubes are cold and the lamps at the piers orange.
Imported by build.py."""
import contextlib
import math

import bpy
import mathutils
import numpy as np

import bake

COLD, WARM, ORANGE = (0.72, 0.95, 1.0), (1.0, 0.78, 0.5), (1.0, 0.52, 0.17)


@contextlib.contextmanager
def coloured():
    """Inside, a lamp may be (place, power, colour) instead of (place, power),
    and (place, power, colour, aim) for one that shines at some place."""
    usual = bake._bake_night

    def night(things, lamps, shoot, side):
        hung = []
        for lamp in lamps:
            at, power, colour, aim = (*lamp, *(None,) * (4 - len(lamp)))
            light = bpy.data.lights.new("lamp", "SPOT")
            light.energy, light.color = 1000.0 * power, colour or bake.LAMP_LIGHT
            light.shadow_soft_size = 0.12
            light.spot_size = math.radians(158.0 if aim is None else 96.0)
            light.spot_blend = 0.7 if aim is None else 0.9
            thing = bpy.data.objects.new("lamp", light)
            thing.location = (at[0], -at[2], at[1])
            if aim is not None:
                way = np.subtract((aim[0], -aim[2], aim[1]), thing.location)
                thing.rotation_mode = "QUATERNION"
                thing.rotation_quaternion = mathutils.Vector(way).to_track_quat("-Z", "Y")
            bpy.context.scene.collection.objects.link(thing)
            hung.append(thing)
        # The usual way with no lamps of its own.
        found = usual(things, (), shoot, side)
        for thing in hung:
            bpy.data.objects.remove(thing)
        return found

    bake._bake_night = night
    try:
        yield
    finally:
        bake._bake_night = usual


@contextlib.contextmanager
def open_sky(path):
    """Inside, the light of the sky by day is saved once more by itself. Rain
    and snow fall where that gets to, whatever lamps shine there too. The
    little that comes in below the deck from the side is left out."""
    usual = bake.bake

    def saved(things, time, *more):
        found = usual(things, time, *more)
        if time == "day" and found is not None:
            bake.write_map(np.maximum(found[0] - 0.06, 0.0) * 1.35, found[1], path)
        return found

    bake.bake = saved
    try:
        yield
    finally:
        bake.bake = usual
