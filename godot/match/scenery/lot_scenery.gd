# SPDX-License-Identifier: GPL-2.0-or-later
class_name LotScenery
extends GroundScenery
## An empty lot between the houses of a town: trodden earth, weeds and what
## people have left there. It lies open on all sides. All of it was made in
## Blender; LotModels puts it up and paints it.


func build(view: StadiumView) -> void:
	# The models bring the ground, also what lies under the pitch.
	view.painted_ground = Rect2(-0.5, -0.5, 1.0, 1.0)
	view.streets = [false, false, false, false]
	view.add_models(LotModels.new())
