# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiSwatches
extends UiChooser
## Picks one of a few colours. They lie side by side as swatches, in two
## rows, and the picked one stands out. Left and right go through them as
## with any chooser; the mouse picks the swatch it is pressed on.
##
## A colour that is not among the swatches can be shown all the same: it
## gets a swatch of its own after the last one, and keeps it until another
## colour is picked.

const ROWS := 2
## Two colours closer than this (see TeamData.colour_distance) are the same.
const SAME := 0.01

## The colours to pick from.
var palette: Array[Color] = []

## The swatches that are shown: the palette and, after it, the colour that
## is not in it, if that is the one picked.
var _shown: Array[Color] = []


func _init(colours: Array[Color] = [], picked := Color.WHITE, width := 264.0) -> void:
	super([], 0, width)
	palette = colours
	show_colour(picked)


## The colour that is picked.
func colour() -> Color:
	return _shown[index] if index < _shown.size() else Color.WHITE


## Shows this colour as the picked one, without saying so.
func show_colour(value: Color) -> void:
	_shown = palette.duplicate()
	var place := place_of(value)
	if place < 0:
		_shown.append(Color(value.r, value.g, value.b))
		place = _shown.size() - 1
	var names := PackedStringArray()
	for swatch in _shown:
		names.append(swatch.to_html(false))
	labels = names
	index = place


## Where this colour lies in the palette, or -1 if it is not in it.
func place_of(value: Color) -> int:
	for i in palette.size():
		if TeamData.colour_distance(palette[i], value) < SAME:
			return i
	return -1


## True while a colour is shown that is not in the palette.
func has_own_colour() -> bool:
	return _shown.size() > palette.size()


func step(by: int) -> void:
	if disabled or _shown.size() < 2:
		return
	var next := index + by
	if around:
		next = posmod(next, _shown.size())
	pick(clampi(next, 0, _shown.size() - 1))


## Picks the swatch at this place by hand, and says so.
func pick(place: int) -> void:
	if disabled or place < 0 or place >= _shown.size() or place == index:
		return
	show_colour(_shown[place])
	Ui.play(&"change")
	changed.emit(index)


## The swatch at this point of the control, or -1.
func swatch_at(point: Vector2) -> int:
	for i in _shown.size():
		if swatch_rect(i).has_point(point):
			return i
	return -1


## Where the swatch at this place is drawn.
func swatch_rect(place: int) -> Rect2:
	var columns := ceili(float(palette.size() + 1) / ROWS)
	var cell := Vector2(size.x / maxi(columns, 1), size.y / ROWS)
	return Rect2(Vector2(place % columns, floorf(float(place) / columns)) * cell, cell)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed and not disabled:
			pick(swatch_at(click.position))
		accept_event()
	elif motion != null and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not disabled:
		pick(swatch_at(motion.position))
		accept_event()
	else:
		super(event)


func _draw() -> void:
	var lit := has_focus() and not disabled
	var dim := 0.35 if disabled else 1.0
	for i in _shown.size():
		if i != index:
			draw_rect(swatch_rect(i).grow(-1.0), Color(_shown[i], dim))
	if index >= _shown.size():
		return
	# The picked one is larger, with an edge that shows on any colour.
	var picked := swatch_rect(index)
	draw_rect(picked.grow(4.0), UiTheme.accent if lit else UiTheme.CHALK)
	draw_rect(picked.grow(2.0), UiTheme.TAR)
	draw_rect(picked.grow(1.0), Color(_shown[index], dim))
