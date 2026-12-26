# SPDX-License-Identifier: GPL-2.0-or-later
class_name FactsTable
extends Control
## Draws a plain table: a line of headings and lines of text below it. The
## columns share the width as they are told. The letters are as large as the
## height of a line and the longest text allow, the same in every column.

const TALLEST_LINE := 34.0
const GAP := 12.0
const EDGE := 8.0
const SMALLEST := 11

## For each column its heading, its share of the width, and how it is
## aligned.
var columns: Array[Array] = []
## The lines from the top down: "cells" (a text for each column), and if it is
## wanted "own" (true for a line that is marked) and "colours" (a colour for
## the cell of a column, by its place).
var lines: Array[Dictionary] = []
## What is shown if there are no lines.
var empty_text := ""


func _init() -> void:
	custom_minimum_size = Vector2(300.0, 160.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_table(headings: Array[Array], shown: Array[Dictionary], nothing := "") -> void:
	columns = headings
	lines = shown
	empty_text = nothing
	queue_redraw()


func _draw() -> void:
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	if lines.is_empty():
		var box := Rect2(0.0, 4.0, size.x, 24.0)
		UiDraw.text(self, plain, box, empty_text, UiTheme.SIZE_SMALL + 1, UiTheme.DUST)
		return
	var line_height := minf(size.y / (lines.size() + 1), TALLEST_LINE)
	var letters := clampi(roundi(line_height * 0.52), UiDraw.SMALLEST, UiTheme.SIZE_SMALL + 2)
	var shares := 0.0
	for column in columns:
		shares += column[1]
	var unit := (size.x - EDGE * 2.0 - GAP * (columns.size() - 1)) / maxf(shares, 0.01)
	var cells: Array[PackedStringArray] = []
	var small := UiTheme.SIZE_SMALL - 2
	for c in columns.size():
		small = UiDraw.fitted_size(strong, Ui.caps(columns[c][0]), columns[c][1] * unit, small)
		var texts := PackedStringArray()
		for shown in lines:
			texts.append(shown["cells"][c])
		cells.append(texts)
		letters = UiDraw.common_size(strong, texts, columns[c][1] * unit, letters, SMALLEST)
	for i in lines.size():
		var band := Rect2(0.0, line_height * (i + 1) + 1.0, size.x, line_height - 2.0)
		if lines[i].get("own", false):
			UiDraw.plate(self, band, Color(UiTheme.CHALK, 0.16))
		elif i % 2 == 0:
			UiDraw.plate(self, band, Color(UiTheme.KERB, 0.55))
	var x := EDGE
	for c in columns.size():
		var width: float = columns[c][1] * unit
		var align: HorizontalAlignment = columns[c][2]
		UiDraw.text(self, strong, Rect2(x, 0.0, width, line_height), Ui.caps(columns[c][0]),
				small, UiTheme.DUST, align)
		for i in lines.size():
			var colours: Dictionary = lines[i].get("colours", {})
			UiDraw.text(self, strong if lines[i].get("own", false) else plain,
					Rect2(x, line_height * (i + 1), width, line_height), cells[c][i], letters,
					colours.get(c, UiTheme.CHALK), align)
		x += width + GAP
