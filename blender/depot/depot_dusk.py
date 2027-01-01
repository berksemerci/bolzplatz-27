# SPDX-License-Identifier: GPL-2.0-or-later
"""The lamps of a place whose lights are on before it is dark. The bake knows
lamps only at night; here a time of day is computed once more by the light of
its lamps alone, and that is added, so that a hall with its gates open glows
while the sun goes down. Imported by build.py, and by other places like this."""
import contextlib

import numpy as np

import bake


@contextlib.contextmanager
def more_light(plan):
    """Inside, every bake gets more light. `plan` says for a time of day which
    lamps are on, as places and powers, and how strong they are beside the sun
    (`share` of what they are at night). `most` is a limit for what has to
    stay dry: rain and snow take every place that is bright by day for one
    under the open sky. With a limit the light is that of a dull skylight. A
    fourth number is a limit of its own for what lies on the map, for a place
    that tells the game in another way what is dry."""
    usual = bake.bake

    def both(things, time, size, samples, folder, others=(), again=False, hung=()):
        found = usual(things, time, size, samples, folder, others, again, hung)
        if time not in plan:
            return found
        lamps, share, most, *rest = plan[time]
        before = [bake.corners(t["thing"]) for t in things]
        more = usual(things, "night", size, samples, folder, others, True, lamps)
        for t, uv in zip(things, before):
            # What lies on the map keeps its place there; what carries light
            # in its corners has x = 1.004 + light.
            own = uv[0::2] > 1.001
            glow = np.clip((bake.corners(t["thing"])[0::2] - 1.004) * share, 0.0, most)
            uv[0::2] = np.where(own, np.minimum(uv[0::2] + glow, 1.99), uv[0::2])
            t["thing"].data.uv_layers["Light"].data.foreach_set("uv", uv)
        if found is None:
            return None
        glow = more[0] * share
        if rest:
            glow = np.minimum(glow, rest[0])
        elif most < 1.0:
            glow = np.repeat(np.minimum(glow.mean(-1, keepdims=True), most), 3, -1)
        return found[0] + glow, found[1]

    bake.bake = both
    try:
        yield
    finally:
        bake.bake = usual
