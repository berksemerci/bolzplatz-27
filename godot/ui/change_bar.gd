# SPDX-License-Identifier: GPL-2.0-or-later
class_name ChangeBar
extends Control
## A bar from the middle outwards: to the right and green for a gain, to the
## left and red for a loss.

const HEIGHT := 14.0

## From -1 to 1.
var share := 0.0:
	set(value):
		share = clampf(value, -1.0, 1.0)
		queue_redraw()


func _init(part := 0.0) -> void:
	share = part
	custom_minimum_size = Vector2(120.0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var middle := size.x * 0.5
	draw_rect(Rect2(0.0, size.y * 0.5 - 1.0, size.x, 2.0), Color(UiTheme.FENCE, 0.6))
	var long := absf(share) * (middle - 1.0)
	if long >= 1.0:
		draw_rect(Rect2(middle if share > 0.0 else middle - long, 0.0, long, size.y),
				UiTheme.COURT if share > 0.0 else UiTheme.BRICK)
	draw_rect(Rect2(middle - 1.0, -4.0, 2.0, size.y + 8.0), UiTheme.DUST)
