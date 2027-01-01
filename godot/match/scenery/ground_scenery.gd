# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundScenery
extends RefCounted
## Says which models stand around the cage for one kind of surroundings (a
## GroundData.Setting) and what the ground under the cage looks like.
##
## What a scenery has to keep to:
## - Nothing stands inside the cage (x within `view.cage.x`, z within
##   `view.cage.y`), and nothing taller than 1.5 m between the camera and
##   the pitch: z from the cage to 14 m beyond it on the near side, as long
##   as the cage.
## - Players who were sent off stand behind the far fence, 1.2 m from it, at
##   x -4.4, -3.2, 3.2 and 4.4. Half a metre around each stays free.
## - Whatever is left to chance comes from `view.rng`, so that a ground
##   looks the same every time.
## - How many trees, cars and benches there are follows the ground:
##   `view.some(view.place.trees, sites)` picks from all the places a tree
##   could stand in.
## - The floodlight masts at the corners of the cage are the view's.


## Puts up the surroundings of `view.place` in `view`.
func build(_view: StadiumView) -> void:
	pass


## Leaves only what lies under the cage to the shader of the ground, in the
## colour `apron`, and puts `models` up.
static func put_up(view: StadiumView, models: BakedPlace, apron: Color) -> void:
	var half := view.cage + Vector2(0.1, 0.1)
	view.painted_ground = Rect2(-half, half * 2.0)
	view.ground_colour = apron
	view.add_models(models)
