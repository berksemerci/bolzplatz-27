# SPDX-License-Identifier: GPL-2.0-or-later
class_name SwatchButton
extends Button
## One colour of a palette, to press: a small plate filled with it. The one
## that is in use has a chalk edge.

var colour := Color.WHITE
## True for the colour that is in use.
var current := false:
	set(value):
		if current != value:
			current = value
			_dress()


func _init(shown := Color.WHITE, name_of_colour := "") -> void:
	colour = shown
	tooltip_text = name_of_colour
	custom_minimum_size = Vector2(34.0, 30.0)
	_dress()


func _dress() -> void:
	var dark := colour.get_luminance() < 0.2
	var plain := UiTheme.plate(colour, 7, 2, Color(UiTheme.CHALK, 0.35) if dark
			else Color(UiTheme.TAR, 0.8))
	if current:
		plain = UiTheme.plate(colour, 7, 4, UiTheme.CHALK)
		plain.set_expand_margin_all(2.0)
	var lit := UiTheme.plate(colour, 7, 4, UiTheme.accent)
	lit.set_expand_margin_all(4.0)
	var held := UiTheme.plate(colour, 7, 4, UiTheme.CHALK)
	held.set_expand_margin_all(5.0)
	add_theme_stylebox_override(&"normal", plain)
	add_theme_stylebox_override(&"disabled", plain)
	var pale := UiTheme.plate(colour, 7, 4, UiTheme.DUST)
	pale.set_expand_margin_all(3.0)
	add_theme_stylebox_override(&"hover", pale)
	add_theme_stylebox_override(&"focus", lit)
	add_theme_stylebox_override(&"pressed", held)
	add_theme_stylebox_override(&"hover_pressed", held)
