# SPDX-License-Identifier: GPL-2.0-or-later
class_name GardensScenery
extends GroundScenery
## Allotments: behind the far fence lie eight plots side by side, each with
## somebody else's idea of a garden, from a bee-keeper's meadow to two
## greenhouses full of tomatoes. Beyond the lane at their back stand the
## backs of the terraces with their yards, a church between them, and more
## plots go on past both ends and behind the camera. All of that was made in
## Blender; GardensModels puts it up and paints it.

const MEADOW := Color(0.4, 0.56, 0.3)


func build(view: StadiumView) -> void:
	put_up(view, GardensModels.new(), MEADOW)
