# SPDX-License-Identifier: GPL-2.0-or-later
class_name FlatsScenery
extends GroundScenery
## A street between blocks of flats with shops on the ground floor, a square
## with a fountain and a kiosk on the corner: where nearly everybody in this
## town lives, and what is around a ground unless it says otherwise. All of
## that was made in Blender; FlatsModels puts it up and paints it.

const APRON := Color(0.6, 0.58, 0.54)


func build(view: StadiumView) -> void:
	put_up(view, FlatsModels.new(), APRON)
