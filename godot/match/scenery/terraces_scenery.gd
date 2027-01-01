# SPDX-License-Identifier: GPL-2.0-or-later
class_name TerracesScenery
extends GroundScenery
## Streets of terraced houses: two storeys under tiled roofs, wall to wall,
## behind small front gardens, with a baker's and a tea room; between them a
## green with lawns, low walls and trees, where the cage stands. All of that
## was made in Blender; TerracesModels puts it up and paints it.

const APRON := Color(0.6, 0.58, 0.54)


func build(view: StadiumView) -> void:
	put_up(view, TerracesModels.new(), APRON)
