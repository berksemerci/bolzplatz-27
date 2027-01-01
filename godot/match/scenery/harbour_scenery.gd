# SPDX-License-Identifier: GPL-2.0-or-later
class_name HarbourScenery
extends GroundScenery
## A harbour: the cage stands on a quay paved with setts. Where the far
## street would be there is the water of a basin, with a barge and boats along
## the quay, a jetty, and the quay of the other side far across it. Brick
## stores stand at one end, containers at the other, where the landmark
## stands. All of that was made in Blender; HarbourModels puts it up and
## paints it.

const APRON := Color(0.44, 0.43, 0.41)


func build(view: StadiumView) -> void:
	put_up(view, HarbourModels.new(), APRON)
