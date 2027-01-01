# SPDX-License-Identifier: GPL-2.0-or-later
"""The houses around the depot, where those who work there live: brick, three
and four storeys, with bands of stone, balconies of iron and shops below. A
house faces positive z. Imported by depot_all.py."""
import numpy as np

import backs
import buildings as b
import fronts
import homes

## Walls: the material, who paints it, how.
LOOKS = [("brick", "wall", (1.0, 1.0, 1.0)), ("brick", "wall_2", (1.0, 1.0, 1.0)), ("brick", "own", b.BRICK[2]),
         ("plaster", "wall", (1.0, 1.0, 1.0)), ("brick", "wall", (0.92, 0.9, 0.9)), ("brick", "own", b.BRICK[0]),
         ("plaster", "own", (0.86, 0.8, 0.69))]
TRIM = (0.84, 0.81, 0.74)
GROUND, STOREY = 3.6, 3.05


def tenement(walls, kit, wide, storeys, seed, near=True, density=5.0, deep=11.0, shop=False, look=0, ends=()):
    """One house of a street. `near`: frames, curtains and balconies; `shop`:
    wide windows under an awning below; `ends`: -1 and 1 for the sides that
    stand free."""
    rng = np.random.default_rng(seed)
    layer, by, paint = LOOKS[look % len(LOOKS)]
    surface = walls if layer == "brick" else kit
    half = wide / 2
    bays = max(2, round(wide / 2.5))
    bay = wide / bays
    eave = GROUND + storeys * STOREY - STOREY + 0.5
    door = int(rng.integers(bays))
    holes, panes = [], []
    for i in range(bays):
        x = -half + (i + 0.5) * bay
        if i == door:
            holes.append((x - 0.55, 0.0, x + 0.55, 2.7))
        elif shop:
            holes.append((x - bay / 2 + 0.18, 0.55, x + bay / 2 - 0.18, 2.75))
            panes.append((x, 0.55, bay - 0.36, 2.2, 2, 1))
        else:
            holes.append((x - 0.55, 0.95, x + 0.55, 2.7))
            panes.append((x, 0.95, 1.1, 1.75, 2, 2))
        for s in range(1, storeys):
            y = GROUND + (s - 1) * STOREY + 0.7
            holes.append((x - 0.52, y, x + 0.52, y + 1.75))
            panes.append((x, y, 1.04, 1.75, 2, 2))
    with surface.light(density):
        b.wall(surface, -half, half, 0.0, eave, holes if near else (), layer=layer, by=by, paint=paint, deep=0.15)
    with surface.light(min(density, 1.2)):
        for s in ends:
            with surface.at(s * half, 0.0, -deep / 2, turn=90 * s):
                b.wall(surface, -deep / 2, deep / 2, 0.0, eave, layer=layer, by=by, paint=paint, gable=3.0)
        if near:
            with surface.at(0.0, 0.0, -deep, turn=180):
                b.wall(surface, -half, half, 0.0, eave, layer=layer, by=by, paint=paint)
    for x, y, w, h, across, up in panes:
        if not near:
            backs._far_window(kit, x, y, w, h, density > 1.6)
            continue
        b.window(kit, x, y, w, h, across=across, up=up, plain=True, paint=b.FRAME)
        if near and y > 1.0:
            with kit.light(0.0):
                homes.curtains(kit, x, y, w, h, -0.14)
    with kit.light(0.0):
        x = -half + (door + 0.5) * bay
        with kit.at(0.0, 0.0, 0.0 if near else 0.13):
            homes.door(kit, x, *homes.DOORS[int(rng.integers(len(homes.DOORS)))], kind=1, near=near, high=2.15)
        kit.use("concrete", TRIM)
        kit.box((-half, GROUND - 0.45, -0.05), (half, GROUND - 0.22, 0.08), 0.0, 0)
        kit.box((-half, eave - 0.25, -0.05), (half, eave + 0.05, 0.25), 0.0, 0)
        kit.box((-half, eave - 0.45, -0.05), (half, eave - 0.25, 0.1), 0.0, 0)
        if not shop:
            kit.use("concrete", (0.68, 0.66, 0.62))
            kit.box((-half, 0.0, -0.05), (x - 0.72, 0.6, 0.06), 0.0, 0)
            kit.box((x + 0.72, 0.0, -0.05), (half, 0.6, 0.06), 0.0, 0)
        if near:
            kit.use("steel", (0.36, 0.38, 0.37))
            kit.tube([(half - 0.15, eave - 0.3, 0.1), (half - 0.15, 0.1, 0.1)], 0.05, 5, caps=False)
            # Lintels with a stone in the middle, and balconies on some bays.
            for x, y, w, h, _, _ in panes:
                if y > 1.0:
                    kit.use("concrete", TRIM)
                    kit.box((x - w / 2 - 0.12, y + h, -0.05), (x + w / 2 + 0.12, y + h + 0.2, 0.035), 0.0, 0)
            on = int(rng.integers(bays))
            if on != door and rng.random() < 0.8:
                at = -half + (on + 0.5) * bay
                for s in range(1, storeys):
                    balcony(kit, at, GROUND + (s - 1) * STOREY + 0.55, seed + s)
    if shop and near:
        side = (-half + 0.15, x_door(half, bay, door) - 0.65), (x_door(half, bay, door) + 0.65, half - 0.15)
        for a, c in side:
            if c - a > 1.5:
                with kit.light(0.0):
                    fronts.awning(kit, a, c, 2.95, 1.2, 0.5)
    rise = 3.0
    tint = b.SLATE if rng.random() < 0.6 else b.TILE
    backs.slope(kit, -half - 0.03, half + 0.03, eave, eave + rise, 0.0, -deep / 2, paint=tint, density=1.0)
    backs.slope(kit, -half - 0.03, half + 0.03, eave, eave + rise, -deep, -deep / 2, paint=tint, density=0.3)
    backs.chimney(walls, kit, half - 0.5, -deep / 2, eave + rise + 0.9, 0.95, 3 if near else 2)
    if near:
        with kit.light(0.0):
            for i in range(0, bays, 2):
                homes.dormer(kit, -half + (i + 0.5) * bay, eave - 0.1, False, tint)


def x_door(half, bay, door):
    return -half + (door + 0.5) * bay


def balcony(kit, x, y, seed):
    kit.use("concrete", TRIM)
    kit.box((x - 0.85, y - 0.12, 0.0), (x + 0.85, y, 0.85), 0.0, 0)
    kit.use("iron", (0.4, 0.44, 0.43))
    kit.box((x - 0.85, y + 0.86, 0.81), (x + 0.85, y + 0.9, 0.85), 0.0, 0)
    for s in (-1, 1):
        kit.box((x + s * 0.83 - 0.02, y + 0.86, 0.0), (x + s * 0.83 + 0.02, y + 0.9, 0.83), 0.0, 2)
    for i in range(12):
        u = x - 0.83 + 1.66 * i / 11
        kit.box((u - 0.01, y, 0.82), (u + 0.01, y + 0.86, 0.84), 0.0, 1)
    if seed % 3 == 0:
        with kit.at(x, y + 0.62, 0.92):
            fronts.blooms(kit, 1.3, 10)


def row(walls, kit, x0, x1, seed, near=True, density=5.0, storeys=(3, 4), first=0, shops=(), ends=(-1, 1)):
    """Houses wall to wall between two places along x."""
    rng = np.random.default_rng(seed)
    widths = []
    while sum(widths) < x1 - x0 - 4.0:
        widths.append(float(rng.choice([7.5, 8.6, 9.8, 11.0])))
    grow = (x1 - x0) / sum(widths)
    x = x0
    for i, wide in enumerate(widths):
        wide *= grow
        high = int(rng.choice(storeys))
        with b.both(walls, kit, x + wide / 2):
            sides = tuple(s for s in (-1, 1) if (s < 0 and (i == 0 and -1 in ends or i > 0))
                          or (s > 0 and (i == len(widths) - 1 and 1 in ends or i < len(widths) - 1)))
            tenement(walls, kit, wide, high, seed * 31 + i, near, density, shop=i in shops, look=first + i, ends=sides)
        x += wide
