# SPDX-License-Identifier: GPL-2.0-or-later
class_name LotScenery
extends GroundScenery
## An empty lot between the houses of a town: trodden earth, weeds and what
## people have left there. It lies open on all sides.


func build(view: StadiumView) -> void:
	view.island_floor = StadiumView.Floor.GRASS
	view.island_colour = StadiumView.LAWN
	view.outside_floor = StadiumView.Floor.GRASS
	view.outside_colour = StadiumView.LAWN
	view.streets = [false, false, false, false]
