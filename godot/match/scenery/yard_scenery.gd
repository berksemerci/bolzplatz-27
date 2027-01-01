# SPDX-License-Identifier: GPL-2.0-or-later
class_name YardScenery
extends GroundScenery
## A works yard: the cage stands between workshops of brick with large doors,
## among a narrow track, a loading dock and what a gasworks or a brickyard
## stores. All of that was made in Blender; YardModels puts it up and paints
## it.

const APRON := Color(0.5, 0.49, 0.46)


func build(view: StadiumView) -> void:
	put_up(view, YardModels.new(), APRON)
