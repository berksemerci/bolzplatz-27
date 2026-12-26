# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundScenery
extends RefCounted
## Lays out what stands around the cage for one kind of surroundings (a
## GroundData.Setting). A scenery draws into the builders of the StadiumView
## it is given, paints its ground through it and uses its trees, lamps,
## benches and houses; the view turns all of it into a few meshes.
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


## Builds the surroundings of `view.place` into `view`.
func build(_view: StadiumView) -> void:
	pass
