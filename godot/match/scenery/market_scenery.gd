# SPDX-License-Identifier: GPL-2.0-or-later
class_name MarketScenery
extends GroundScenery
## An old market square: two rows of stalls under striped canvas, a fountain,
## a town hall with a balcony, a café, tall houses of warm plaster and oak
## over arcades, and a plot for a tower. All of that was made in Blender;
## MarketModels puts it up and paints it.

const APRON := Color(0.62, 0.58, 0.52)


func build(view: StadiumView) -> void:
	put_up(view, MarketModels.new(), APRON)
