# SPDX-License-Identifier: GPL-2.0-or-later
class_name StepPips
extends Control
## How far a part of the ground has been built up: a slanted block for every
## step, chalk for those that are there, yellow for those that are picked.

const SLANT := 4.0
const GAP := 3.0
const BLOCK := 12.0

var steps := 1
var built := 0
var picked := 0


func _init(count := 1) -> void:
	steps = maxi(count, 1)
	custom_minimum_size = Vector2(steps * (BLOCK + GAP) - GAP + SLANT, 14.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func show_steps(there: int, wanted: int) -> void:
	built = there
	picked = wanted
	queue_redraw()


func _draw() -> void:
	for i in steps:
		var left := i * (BLOCK + GAP)
		var colour := Color(UiTheme.FENCE, 0.45)
		if i < built:
			colour = UiTheme.CHALK
		elif i < picked:
			colour = UiTheme.SIGNAL
		draw_colored_polygon([Vector2(left + SLANT, 0.0), Vector2(left + SLANT + BLOCK, 0.0),
				Vector2(left + BLOCK, size.y), Vector2(left, size.y)], colour)
