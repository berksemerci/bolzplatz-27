# SPDX-License-Identifier: GPL-2.0-or-later
class_name DepotScenery
extends GroundScenery
## A tram depot: where the far street would be, two tracks run past the cage
## under their wires, with trams on them and a stop. Behind them lies the car
## shed with a gate for every track that curves into it, beside it the
## workshop with its turntable and the offices. All of that was made in
## Blender; DepotModels puts it up and paints it.

const APRON := Color(0.57, 0.55, 0.51)


func build(view: StadiumView) -> void:
	put_up(view, DepotModels.new(), APRON)
