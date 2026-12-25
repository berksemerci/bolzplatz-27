# SPDX-License-Identifier: GPL-2.0-or-later
class_name RatingBar
extends Control
## Shows how good a team or a player is as a row of ten slanted blocks, as
## many of them chalked in as the rating says.

const BLOCKS := 10
const SLANT := 5.0

## From 0 to 1.
var rating := 0.0:
	set(value):
		rating = clampf(value, 0.0, 1.0)
		queue_redraw()
var colour := UiTheme.CHALK


func _init(width := 170.0, height := 16.0) -> void:
	custom_minimum_size = Vector2(width, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var gap := 3.0
	var width := (size.x - SLANT - gap * (BLOCKS - 1)) / BLOCKS
	for i in BLOCKS:
		var left := i * (width + gap)
		var filled := clampf(rating * BLOCKS - i, 0.0, 1.0)
		draw_colored_polygon(_block(left, width), Color(UiTheme.FENCE, 0.45))
		if filled > 0.0:
			draw_colored_polygon(_block(left, width * filled), colour)


func _block(left: float, width: float) -> PackedVector2Array:
	return [Vector2(left + SLANT, 0.0), Vector2(left + SLANT + width, 0.0),
			Vector2(left + width, size.y), Vector2(left, size.y)]
