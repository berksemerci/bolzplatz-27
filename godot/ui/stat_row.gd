# SPDX-License-Identifier: GPL-2.0-or-later
class_name StatRow
extends Control
## One figure of a match for both teams: the home team's on the left, the
## away team's on the right, what it counts in the middle, and between them
## two bars that show who had more of it.

const VALUE_WIDTH := 64.0
const NAME_WIDTH := 170.0

var caption := ""
var texts: Array[String] = ["", ""]
## How much of the bar each team fills, from 0 to 1.
var shares: Array[float] = [0.0, 0.0]
var colours: Array[Color] = [UiTheme.CHALK, UiTheme.CHALK]


func _init(what: String, home: float, away: float, home_colour: Color, away_colour: Color,
		percent := false) -> void:
	caption = what
	var values: Array[float] = [home, away]
	var most := maxf(maxf(home, away), 0.0001)
	for team in 2:
		texts[team] = "%d %%" % roundi(values[team] * 100.0) if percent \
				else str(roundi(values[team]))
		shares[team] = clampf(values[team] / (1.0 if percent else most), 0.0, 1.0)
	colours = [home_colour, away_colour]
	custom_minimum_size = Vector2(520.0, 34.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var strong := UiTheme.heading_font()
	var middle := size.y * 0.5
	var baseline := middle + (strong.get_ascent(UiTheme.SIZE_BODY)
			- strong.get_descent(UiTheme.SIZE_BODY)) * 0.5
	draw_string(strong, Vector2(0.0, baseline), texts[0], HORIZONTAL_ALIGNMENT_RIGHT,
			VALUE_WIDTH, UiTheme.SIZE_BODY, UiTheme.CHALK)
	draw_string(strong, Vector2(size.x - VALUE_WIDTH, baseline), texts[1],
			HORIZONTAL_ALIGNMENT_LEFT, VALUE_WIDTH, UiTheme.SIZE_BODY, UiTheme.CHALK)
	var small := UiTheme.SIZE_SMALL
	draw_string(strong, Vector2((size.x - NAME_WIDTH) * 0.5, middle
			+ (strong.get_ascent(small) - strong.get_descent(small)) * 0.5), caption.to_upper(),
			HORIZONTAL_ALIGNMENT_CENTER, NAME_WIDTH, small, UiTheme.DUST)
	var room := (size.x - NAME_WIDTH) * 0.5 - VALUE_WIDTH - 14.0
	if room <= 0.0:
		return
	var height := 10.0
	var top := middle - height * 0.5
	var left := VALUE_WIDTH + 14.0
	var right := size.x - VALUE_WIDTH - 14.0
	draw_rect(Rect2(left, top, room, height), Color(UiTheme.FENCE, 0.3))
	draw_rect(Rect2(right - room, top, room, height), Color(UiTheme.FENCE, 0.3))
	# Each bar grows from the middle outwards.
	draw_rect(Rect2(left + room * (1.0 - shares[0]), top, room * shares[0], height), colours[0])
	draw_rect(Rect2(right - room, top, room * shares[1], height), colours[1])
