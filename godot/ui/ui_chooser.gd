# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiChooser
extends Control
## Picks one of a few values: an arrow, the value, an arrow. Left and right
## change it, on the keyboard, on a gamepad, with a click on either half or
## with the mouse wheel.

## Sent when another value has been picked by hand.
signal changed(index: int)

const HEIGHT := 40.0
const ARROW := 9.0

## What each value is called.
var labels: PackedStringArray = []:
	set(value):
		labels = value
		index = clampi(index, 0, maxi(labels.size() - 1, 0))
		queue_redraw()
## Which value is picked.
var index := 0:
	set(value):
		index = clampi(value, 0, maxi(labels.size() - 1, 0))
		queue_redraw()
## After the last value comes the first one again.
var around := true
## False for a chooser in a list that scrolls: the mouse wheel then moves the
## list and leaves the value alone.
var wheel := true
var disabled := false:
	set(value):
		disabled = value
		queue_redraw()


func _init(names: PackedStringArray = [], chosen := 0, width := 250.0) -> void:
	labels = names
	index = chosen
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(width, HEIGHT)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## What the picked value is called.
func text() -> String:
	return labels[index] if index < labels.size() else ""


## Goes on by `by` values and says so.
func step(by: int) -> void:
	if disabled or labels.size() < 2:
		return
	var next := index + by
	if around:
		next = posmod(next, labels.size())
	next = clampi(next, 0, labels.size() - 1)
	if next == index:
		return
	index = next
	Ui.play(&"change")
	changed.emit(index)


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	if event.is_action_pressed(&"ui_left", true):
		step(-1)
		accept_event()
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_accept"):
		step(1)
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		var click := event as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_LEFT:
			step(-1 if click.position.x < size.x * 0.5 else 1)
			accept_event()
		elif not wheel:
			return
		elif click.button_index == MOUSE_BUTTON_WHEEL_UP:
			step(-1)
			accept_event()
		elif click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step(1)
			accept_event()


func _draw() -> void:
	var lit := has_focus() and not disabled
	var colour := UiTheme.accent if lit else UiTheme.CHALK
	var arrows := UiTheme.accent if lit else UiTheme.DUST
	if disabled:
		colour = UiTheme.FENCE.lightened(0.15)
		arrows = Color(UiTheme.FENCE, 0.6)
	var middle := size.y * 0.5
	if labels.size() > 1:
		for side: float in [-1.0, 1.0]:
			var tip := size.x * 0.5 + side * (size.x * 0.5 - 4.0)
			draw_colored_polygon([Vector2(tip, middle),
					Vector2(tip - side * ARROW * 1.3, middle - ARROW),
					Vector2(tip - side * ARROW * 1.3, middle + ARROW)], arrows)
	var font := UiTheme.heading_font()
	var font_size := UiTheme.SIZE_BODY
	var room := size.x - 2.0 * (ARROW * 1.3 + 14.0)
	var shown := text()
	var width := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	while width > room and font_size > 11:
		font_size -= 1
		width = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := middle + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2((size.x - room) * 0.5, baseline), shown,
			HORIZONTAL_ALIGNMENT_CENTER, room, font_size, colour)
