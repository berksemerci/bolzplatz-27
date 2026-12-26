# SPDX-License-Identifier: GPL-2.0-or-later
class_name SummerSteps
extends Control
## Draws the steps of the summer in a row, the one that is due on a light
## plate, the ones behind it dimmed with a tick, the ones to come dimmed.

const STEPS: Array[Career.Stage] = [
	Career.Stage.DEVELOPMENT, Career.Stage.RETIREMENTS, Career.Stage.NEWCOMERS,
	Career.Stage.OFFERS]
const ROOM := 13.0
const GAP := 18.0
const HEIGHT := 34.0

## The stage that is due.
var stage := Career.Stage.DEVELOPMENT:
	set(value):
		stage = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var width := GAP * (STEPS.size() - 1)
	for step in STEPS:
		width += _width(step)
	custom_minimum_size = Vector2(width, HEIGHT)


func _draw() -> void:
	var font := UiTheme.heading_font()
	var x := 0.0
	for i in STEPS.size():
		var step := STEPS[i]
		var width := _width(step)
		var top := (size.y - HEIGHT) * 0.5
		var due := step == stage
		if due:
			UiDraw.plate(self, Rect2(x, top, width, HEIGHT), UiTheme.CHALK)
		UiDraw.text(self, font, Rect2(x + ROOM, top, width - ROOM * 2.0, HEIGHT),
				Career.stage_title(step), UiTheme.SIZE_SMALL, UiTheme.TAR if due
				else (UiTheme.DUST if step > stage else UiTheme.FENCE.lightened(0.25)),
				HORIZONTAL_ALIGNMENT_CENTER)
		x += width
		if i < STEPS.size() - 1:
			var middle := Vector2(x + GAP * 0.5, size.y * 0.5)
			draw_colored_polygon([middle + Vector2(-3.5, -6.0), middle + Vector2(4.5, 0.0),
					middle + Vector2(-3.5, 6.0)], UiTheme.FENCE)
			x += GAP


func _width(step: Career.Stage) -> float:
	return UiDraw.width_of(UiTheme.heading_font(), Career.stage_title(step), UiTheme.SIZE_SMALL) \
			+ ROOM * 2.0 + 4.0
