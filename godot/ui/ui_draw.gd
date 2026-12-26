# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiDraw
extends RefCounted
## What the controls that draw themselves have in common: text that is made
## to fit the room it has, and the few marks tables and trees are made of.

## Letters are not drawn smaller than this, whatever the room.
const SMALLEST := 10


## How wide a text is at this size.
static func width_of(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## The largest size up to `size` at which a text is no wider than `width`,
## but not less than `smallest`.
static func fitted_size(font: Font, text: String, width: float, size: int,
		smallest := SMALLEST) -> int:
	var fitted := size
	while fitted > smallest and width_of(font, text, fitted) > width:
		fitted -= 1
	return fitted


## The largest size up to `size` at which every one of these texts is no
## wider than `width`, but not less than `smallest`: one size for a whole
## list of names, so that they stand in even lines.
static func common_size(font: Font, texts: PackedStringArray, width: float, size: int,
		smallest := SMALLEST) -> int:
	var fitted := size
	for shown in texts:
		fitted = fitted_size(font, shown, width, fitted, smallest)
	return fitted


## A text cut short with an ellipsis until it is no wider than `width`.
static func trimmed(font: Font, text: String, width: float, size: int) -> String:
	if width_of(font, text, size) <= width:
		return text
	var shown := text
	while shown.length() > 1 and width_of(font, shown + "…", size) > width:
		shown = shown.left(shown.length() - 1)
	return shown.strip_edges() + "…"


## Draws one line of text in a box, in the middle of its height. A text that
## is too wide is set smaller, down to `smallest`, and cut short after that.
static func text(canvas: CanvasItem, font: Font, box: Rect2, shown: String, size: int,
		colour: Color, alignment := HORIZONTAL_ALIGNMENT_LEFT, smallest := SMALLEST) -> void:
	if shown == "" or box.size.x <= 1.0:
		return
	var fitted := fitted_size(font, shown, box.size.x, size, smallest)
	var line := trimmed(font, shown, box.size.x, fitted)
	var baseline := box.position.y + box.size.y * 0.5 \
			+ (font.get_ascent(fitted) - font.get_descent(fitted)) * 0.5
	canvas.draw_string(font, Vector2(box.position.x, baseline), line, alignment, box.size.x,
			fitted, colour)


## A small plate in the colour of a shirt, with an edge that sets it off from
## what lies under it.
static func chip(canvas: CanvasItem, box: Rect2, colour: Color) -> void:
	canvas.draw_rect(box, colour)
	var edge := Color(UiTheme.CHALK, 0.5) if colour.get_luminance() < 0.25 \
			else Color(UiTheme.TAR, 0.6)
	canvas.draw_rect(box, edge, false, 1.0)


## A plate with two corners cut off, as the theme has them, filled or as an
## outline.
static func plate(canvas: CanvasItem, box: Rect2, colour: Color, cut := 6.0,
		outline := 0.0) -> void:
	var c := minf(cut, minf(box.size.x, box.size.y) * 0.5)
	var points := PackedVector2Array([
			box.position + Vector2(c, 0.0), box.position + Vector2(box.size.x, 0.0),
			box.position + Vector2(box.size.x, box.size.y - c),
			box.position + Vector2(box.size.x - c, box.size.y),
			box.position + Vector2(0.0, box.size.y), box.position + Vector2(0.0, c)])
	if outline <= 0.0:
		canvas.draw_colored_polygon(points, colour)
		return
	points.append(points[0])
	canvas.draw_polyline(points, colour, outline, true)
