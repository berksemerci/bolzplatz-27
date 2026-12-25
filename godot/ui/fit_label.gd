# SPDX-License-Identifier: GPL-2.0-or-later
class_name FitLabel
extends Control
## One line of text in the heading font that gets smaller until it fits the
## room it has, for names nobody knows the length of.

var text := "":
	set(value):
		text = value
		queue_redraw()
## The size of the letters if there is room enough.
var font_size := UiTheme.SIZE_HEADING:
	set(value):
		font_size = value
		custom_minimum_size.y = ceilf(UiTheme.heading_font().get_height(font_size))
		queue_redraw()
var colour := UiTheme.CHALK:
	set(value):
		colour = value
		queue_redraw()
var alignment := HORIZONTAL_ALIGNMENT_LEFT


func _init(shown := "", size_of_letters := UiTheme.SIZE_HEADING,
		aligned := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	text = shown
	font_size = size_of_letters
	alignment = aligned
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var font := UiTheme.heading_font()
	var fitted := font_size
	while fitted > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x \
			> size.x:
		fitted -= 1
	var baseline := size.y * 0.5 + (font.get_ascent(fitted) - font.get_descent(fitted)) * 0.5
	draw_string(font, Vector2(0.0, baseline), text, alignment, size.x, fitted, colour)
