# SPDX-License-Identifier: GPL-2.0-or-later
"""Everything that is built for those who watch at an empty lot.

    blender -b --factory-startup -P blender/stands/build.py [-- signs tiles models]

Writes to godot/art/models/stands/: the signs, the tiles, and stands.glb with
the parts match/stands_view.gd puts together. All measures are in plan.py and
those of godot/data/seating.gd; x runs along a side, -z away from the pitch.

    Planks, PlanksLeft, PlanksRight   a block of a stand with one tier, and what
                                      closes the stand at its ends
    Steel, SteelLeft, SteelRight      the same with two tiers
    Upper, UpperLeft, UpperRight      what a third one adds
    Seat                              one seat, its floor under the origin
    Bench1, Bench2, Bench3            benches
    Advert1 to Advert8, AdvertFeet    boards
    Kiosk1, Kiosk2, Kiosk3
"""

import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
sys.path.insert(0, os.path.join(ROOT, "blender", "stands"))
import kiosk  # noqa: E402
import kit  # noqa: E402
import plan  # noqa: E402
import planks  # noqa: E402
import signs  # noqa: E402
import small  # noqa: E402
import steel  # noqa: E402
import tiles  # noqa: E402
import upper  # noqa: E402

OUT = os.path.join(ROOT, "godot", "art", "models", "stands")


def seats(rows):
    """The seats of a block, to keep the light off what is around them."""
    one = steel.seat()
    all_ = kit.Shape()
    for y, z in rows:
        for x in plan.seat_places():
            all_.points.append(one.arrays()[0] + (x, y, z))
            all_.faces += [tuple(i + all_.count for i in f) for f in one.faces]
            all_.count += one.count
    return all_


def stand(parts, name, block, end, depth, under=None):
    """Shades a block between its neighbours and the ends of a stand, and lays
    their shade on the ground. `under` is what a block stands over."""
    middle, left, right = block(), end(False), end(True)
    wide = plan.BLOCK_WIDTH
    rest = [(under, 0.0)] if under else []
    beside = [(middle, -wide), (middle, wide)]
    kit.shade(middle, beside + rest)
    for shape, way in ((left, -1), (right, 1)):
        kit.shade(shape, [(middle, 0.0)] + rest)
    if not under:
        full = kit.tree([(middle, 0.0)] + beside)
        kit.shade_on_ground(middle, full, -plan.HALF, plan.HALF, 0.55, depth + plan.SHADE)
        for shape, way in ((left, -1), (right, 1)):
            closed = kit.tree([(middle, 0.0), (middle, -way * wide), (shape, 0.0)])
            x0, x1 = sorted((way * plan.HALF, way * (plan.HALF + plan.SHADE)))
            kit.shade_on_ground(shape, closed, x0, x1, 0.55, depth + plan.SHADE, 0.4)
    else:
        # The dark that the wall behind the upper tier adds to the ground.
        full = kit.tree([(middle, 0.0)] + beside + rest)
        kit.shade_on_ground(middle, full, -plan.HALF, plan.HALF, depth + plan.SHADE,
                            plan.STAND_DEPTH + 2.2, height=0.014)
    parts[name], parts[name + "Left"], parts[name + "Right"] = middle, left, right


def alone(parts, name, shape, room, step=0.25):
    kit.shade(shape)
    if room:
        kit.shade_on_ground(shape, kit.tree([(shape, 0.0)]), *room, step, 1.2, 0.6)
    parts[name] = shape


def models():
    parts = {}
    stand(parts, "Planks", planks.block, planks.end, 3.2)
    stand(parts, "Steel", steel.block, steel.end, 4.9)
    below = steel.block()
    stand(parts, "Upper", upper.block, upper.end, 4.9, below)
    seat = steel.seat()
    kit.shade(seat)
    parts["Seat"] = seat
    for i in range(2):
        alone(parts, "Bench%d" % (i + 1), small.bench(i), (-2.2, 2.2, -0.6, 0.6))
    alone(parts, "Bench3", small.good_bench(), (-2.2, 2.2, -0.6, 0.7))
    for i in range(len(signs.ADVERTS)):
        alone(parts, "Advert%d" % (i + 1), small.advert(i), None)
    alone(parts, "AdvertFeet", small.advert_feet(), None)
    for i, make in enumerate((kiosk.first, kiosk.second, kiosk.third)):
        alone(parts, "Kiosk%d" % (i + 1), make(), (-3.0, 3.0, -2.0, 2.2), 0.3)
    for name, shape in parts.items():
        kit.check(name, shape)
    kit.write(os.path.join(OUT, "stands.glb"), parts)


def main():
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["signs", "tiles", "models"]
    if "signs" in wanted:
        sys.argv = sys.argv[:1]
        signs.main()
    if "tiles" in wanted:
        tiles.main()
    if "models" in wanted:
        models()


if __name__ == "__main__":
    main()
