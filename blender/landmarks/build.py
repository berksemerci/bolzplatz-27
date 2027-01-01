# SPDX-License-Identifier: GPL-2.0-or-later
"""Makes the tall things a ground can have behind its houses: chimneys with
their boiler house, a gas holder, a crane, a water tower, a clock tower.

    blender -b --factory-startup -P blender/landmarks/build.py

writes godot/art/models/landmarks/landmarks.glb. It uses the kit, the
materials and the bake of the harbour (blender/harbour/). The windmill is that
of the terraces (blender/terraces/mill.py). For a quick look, one time of day
with little light:

    blender -b --factory-startup -P blender/landmarks/build.py -- --time day --samples 32
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "harbour"))
sys.path.insert(0, HERE)

import making  # noqa: E402
import tall_brick  # noqa: E402
import tall_iron  # noqa: E402
import tall_kit  # noqa: E402
from kit import Kit  # noqa: E402


def groups():
    """What stands together, and the lamps near it at night."""
    chimney, house_walls, house = Kit("ChimneyWalls", seed=3), Kit("BoilerHouseWalls", seed=5), \
        Kit("BoilerHouse", seed=7)
    tall_brick.chimney(chimney)
    house.asleep = 0.25
    tall_brick.boiler_house(house_walls, house)
    bell_walls, bell = Kit("GasHolderWalls", seed=9), Kit("GasHolder", seed=11)
    tall_iron.gas_holder(bell_walls, bell)
    crane = Kit("TallCrane", seed=13)
    crane.asleep = 0.2
    tall_iron.crane(crane)
    water_walls, water = Kit("WaterTowerWalls", seed=15), Kit("WaterTower", seed=17)
    water.asleep = 0.3
    tall_brick.water_tower(water_walls, water)
    clock_walls, clock = Kit("ClockTowerWalls", seed=19), Kit("ClockTower", seed=21)
    clock.asleep = 0.2
    tall_brick.clock_tower(clock_walls, clock)
    hand = Kit("ClockHand", seed=23)
    tall_brick.hand(hand)
    return [([(chimney, "ground")], tall_brick.chimney_lamps()),
            ([(house_walls, "ground"), (house, "things")], tall_brick.boiler_lamps()),
            ([(bell_walls, "ground"), (bell, "things")], tall_iron.holder_lamps()),
            ([(crane, "things")], tall_iron.crane_lamps()),
            ([(water_walls, "ground"), (water, "things")], tall_brick.water_lamps()),
            ([(clock_walls, "ground"), (clock, "things")], tall_brick.clock_lamps()),
            ([(hand, "things")], [])]


if __name__ == "__main__":
    tall_kit.make_groups(making.options("landmarks"), groups(), "landmarks")
