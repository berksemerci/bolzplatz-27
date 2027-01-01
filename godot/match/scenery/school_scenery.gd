# SPDX-License-Identifier: GPL-2.0-or-later
class_name SchoolScenery
extends GroundScenery
## A schoolyard: the cage stands on the yard between a long school with its
## rows of large windows, its gym and a street. All of that was made in
## Blender; SchoolModels puts it up and paints it.

const APRON := Color(0.52, 0.52, 0.51)


func build(view: StadiumView) -> void:
	put_up(view, SchoolModels.new(), APRON)
