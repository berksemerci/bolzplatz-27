# SPDX-License-Identifier: GPL-2.0-or-later
class_name UnderpassScenery
extends GroundScenery
## Beside a raised road: it crosses on massive piers past the far side of the
## cage, and everything happens below it, a place to skate, a snack stand, a
## workshop that is open late, between walls with large pictures. A railway and
## blocks of flats lie behind. All of that was made in Blender; UnderpassModels
## puts it up and paints it.

const APRON := Color(0.58, 0.58, 0.56)
## What the deck keeps dry, as in blender/underpass/underpass_plan.py: how far
## the road goes on, its edges, and how high its beams hang.
const REACH := 330.0
const FRONT := -18.75
const BACK := -32.75
const CLEARANCE := 6.5


func build(view: StadiumView) -> void:
	view.shelter = AABB(Vector3(-REACH, 0.0, BACK), Vector3(REACH * 2.0, CLEARANCE, FRONT - BACK))
	put_up(view, UnderpassModels.new(), APRON)
