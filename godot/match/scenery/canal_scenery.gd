# SPDX-License-Identifier: GPL-2.0-or-later
class_name CanalScenery
extends GroundScenery
## Beside a canal: where the far street would be there is water between two
## banks, with narrow boats moored along them, a white drawbridge for people
## and a café on the other side, under a row of narrow houses with gables.
## The streets at both ends cross the canal on bridges of brick. All of that
## was made in Blender; CanalModels puts it up and paints it.

const APRON := Color(0.6, 0.58, 0.54)


func build(view: StadiumView) -> void:
	var half := view.cage + Vector2(0.1, 0.1)
	view.painted_ground = Rect2(-half, half * 2.0)
	view.island_floor = StadiumView.Floor.HARD
	view.island_colour = APRON
	view.streets = [false, false, false, false]
	view.add_models(CanalModels.new())
