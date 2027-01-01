# SPDX-License-Identifier: GPL-2.0-or-later
class_name RooftopScenery
extends GroundScenery
## On the roof of a tower: the cage stands on felt and slabs among
## ventilators, skylights, a water tank and the corner the people of the house
## have made their own. Around it lies the city, its streets far below, with
## a bridge and a hill behind it. All of that was made in Blender;
## RooftopModels puts it up and paints it.

## How far below the roof the land lies; the streets of the models lie a
## little above that, at RooftopModels.STREET.
const DROP := 42.0
const APRON := Color(0.5, 0.5, 0.52)


func build(view: StadiumView) -> void:
	view.ground_drop = DROP
	put_up(view, RooftopModels.new(), APRON)
