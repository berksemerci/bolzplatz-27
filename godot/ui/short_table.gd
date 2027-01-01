# SPDX-License-Identifier: GPL-2.0-or-later
class_name ShortTable
extends Control
## The few lines of a table that matter to one team: who leads, and who is next
## to it. It is the live page of a season that shows it; all of a table is in
## LeagueTableView.

const LINES := 5
const LINE_HEIGHT := 25.0
const WIDTH := 370.0
const LETTERS := 19
const PLACE_WIDTH := 26.0
const FIGURE_WIDTH := 44.0

## As LeagueTableView has them, but fewer.
var lines: Array[Dictionary] = []


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, LINE_HEIGHT * LINES)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Takes from the lines of a whole table those that are shown.
func show_lines(whole: Array[Dictionary]) -> void:
	lines.clear()
	for index in picked(whole):
		lines.append(whole[index])
	queue_redraw()


## Which places are shown, counted from 0: the three at the top, and with one's
## own team the one above and the one below it.
static func picked(whole: Array[Dictionary]) -> Array[int]:
	var own := -1
	for i in whole.size():
		if whole[i]["own"]:
			own = i
	var wanted: Array[int] = []
	if own >= LINES - 1:
		var last := mini(own + 1, whole.size() - 1)
		for i in 3:
			wanted.append(i)
		wanted.append(last - 1)
		wanted.append(last)
		if last == own + 1 and own - 1 == 3:
			wanted = [0, 1, 3, 4, 5]
	else:
		for i in mini(LINES, whole.size()):
			wanted.append(i)
	return wanted


func _draw() -> void:
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	var top := size.y - LINE_HEIGHT * lines.size()
	for line in lines:
		var ink := UiTheme.accent.lightened(0.15) if line["own"] else UiTheme.CHALK
		var font := strong if line["own"] else plain
		UiDraw.text(self, strong, Rect2(0.0, top, PLACE_WIDTH, LINE_HEIGHT), str(line["place"]),
				LETTERS, ink if line["own"] else UiTheme.DUST, HORIZONTAL_ALIGNMENT_RIGHT)
		UiDraw.text(self, font, Rect2(PLACE_WIDTH + 12.0, top,
				size.x - PLACE_WIDTH - FIGURE_WIDTH * 2.0 - 16.0, LINE_HEIGHT), line["name"],
				LETTERS, ink)
		var figures: PackedStringArray = line["figures"]
		UiDraw.text(self, font, Rect2(size.x - FIGURE_WIDTH * 2.0, top, FIGURE_WIDTH,
				LINE_HEIGHT), figures[5], LETTERS, ink if line["own"] else UiTheme.DUST,
				HORIZONTAL_ALIGNMENT_RIGHT)
		UiDraw.text(self, strong, Rect2(size.x - FIGURE_WIDTH, top, FIGURE_WIDTH, LINE_HEIGHT),
				figures[6], LETTERS, ink, HORIZONTAL_ALIGNMENT_RIGHT)
		top += LINE_HEIGHT
