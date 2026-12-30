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
    Foot1 to Foot4                    what is at the foot of the wall behind a third one
    PlanksBesideLeft, ...             what stands beside an end nothing is built on
    PlanksLong, PlanksShort, ...      the arms of a corner, at the right end of a stand
                                      along a touchline and behind a goal; at a left
                                      end they are turned round
    PlanksPost, ...                   what holds an arm where it begins
    PlanksWay, ...                    a long arm at a left end, with room for the way in
    PlanksTunnel, ...                 the way in
    PlanksAngular, PlanksRound, ...   the wedge of a corner
    UpperCut                          what closes a short arm whose wedge is hidden
    Yard                              what is around the kiosk behind a corner
    Seat                              one seat, its floor under the origin
    Bench1, Bench2, Bench3            benches
    Advert1 to Advert8, AdvertFeet    boards
    Kiosk1, Kiosk2, Kiosk3
"""

import os
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "blender", "common"))
sys.path.insert(0, os.path.join(ROOT, "blender", "stands"))
import corner  # noqa: E402
import entrance  # noqa: E402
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


## The second arm of a corner as its wedge sees it.
def _beyond(long):
    return np.array(((0.0, 1.0, 0.0, 0.0), (-1.0, 0.0, 0.0, -long), (0.0, 0.0, 1.0, 0.0),
                     (0.0, 0.0, 0.0, 1.0)))


def corners(parts, look, block, depth, under=None):
    """The arms and wedges of one look, and the way in. `under` is what the
    upper tier stands over: the name of the look that is below it."""
    wide, long = depth + plan.SHADE, plan.ARMS["Long"][0]
    block = block()
    wedges = [corner.wedge(look, round_) for round_ in (False, True)]
    arms = {name: corner.arm(look, name) for name in plan.ARMS}
    arms["Way"] = corner.arm(look, "Long", True)
    way_in = entrance.LOOKS[look]()
    low = {name: corner.arm(under, name.replace("Way", "Long"), name == "Way") for name in arms} \
        if under else {}
    low_wedges = [corner.wedge(under, round_) for round_ in (False, True)] if under else []
    for name, shape in arms.items():
        far = plan.ARMS["Long" if name == "Way" else name][0]
        beside = [(block, -plan.HALF), (wedges[0], far)]
        if under:
            beside += [(low[name], 0.0), (low_wedges[0], far)]
        if name == "Way":
            beside.append((way_in, 0.0))
        kit.shade(shape, beside)
        ends = far - (plan.TUNNEL_WIDTH if name == "Way" else 0.0)
        kit.shade_on_ground(shape, kit.tree([(shape, 0.0)] + beside), 0.0, ends,
                            wide if under else 0.55, plan.STAND_DEPTH + 2.2 if under else wide)
    for i, shape in enumerate(wedges):
        beside = [(arms["Long"], -long), (arms["Long"], _beyond(0.0) @ _flip(long))]
        if under:
            beside += [(low["Long"], -long), (low_wedges[i], 0.0),
                       (low["Long"], _beyond(0.0) @ _flip(long))]
        kit.shade(shape, beside)
        far = plan.STAND_DEPTH + 2.2 if under else wide
        kit.shade_on_ground(shape, kit.tree([(shape, 0.0)] + beside), 0.0, far, 0.0, far)
    beside = [(arms["Way"], 0.0), (wedges[0], long)]
    if under:
        beside += [(low["Way"], 0.0), (low_wedges[0], long)]
    # Light comes in at its mouths alone.
    kit.shade(way_in, beside, 5.0)
    for name, shape in arms.items():
        parts[look + name] = kit.mirrored(shape) if name == "Way" else shape
    parts[look + "Post"] = corner.post(look)
    kit.shade(parts[look + "Post"], [(arms["Long"], 0.0), (block, -plan.HALF)])
    parts[look + "Angular"], parts[look + "Round"] = wedges
    parts[look + "Tunnel"] = kit.mirrored(way_in)


def _flip(long):
    """An arm at a left end: grown from where the corner is towards its stand."""
    flip = np.eye(4)
    flip[0, 0], flip[0, 3] = -1.0, long
    return flip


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
    for right, name in enumerate(("Left", "Right")):
        for look, make in (("Planks", planks.things), ("Steel", steel.things)):
            shape = make(right)
            kit.shade(shape)
            parts[look + "Beside" + name] = shape
    corners(parts, "Planks", planks.block, 3.2)
    corners(parts, "Steel", steel.block, 4.9)
    corners(parts, "Upper", upper.block, 4.9, "Steel")
    for i in range(4):
        foot = upper.foot(i)
        kit.shade(foot, [(upper.block(), 0.0), (below, 0.0)])
        parts["Foot%d" % (i + 1)] = foot
    # It has the frame that a wedge would bring.
    cut = upper.end(True, flagged=False)
    kit.shade(cut, [(upper.block(), 0.0), (below, 0.0)])
    parts["UpperCut"] = cut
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
    yard = entrance.yard()
    kit.shade(yard, [(kiosk.second(), 0.0)])
    parts["Yard"] = yard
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
