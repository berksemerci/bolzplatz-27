# SPDX-License-Identifier: GPL-2.0-or-later
class_name KitView
extends Control
## Draws what a player wears: shirt, shorts and socks in the colours given.

## The outline of each piece in a box 100 wide and 200 high.
const SHIRT: Array[Vector2] = [
	Vector2(30, 6), Vector2(42, 6), Vector2(50, 13), Vector2(58, 6), Vector2(70, 6),
	Vector2(97, 24), Vector2(87, 46), Vector2(74, 38), Vector2(74, 98), Vector2(26, 98),
	Vector2(26, 38), Vector2(13, 46), Vector2(3, 24)]
const SHORTS: Array[Vector2] = [
	Vector2(26, 104), Vector2(74, 104), Vector2(79, 146), Vector2(54, 146), Vector2(50, 122),
	Vector2(46, 146), Vector2(21, 146)]
const SOCKS: Array[Array] = [
	[Vector2(25, 158), Vector2(43, 158), Vector2(42, 190), Vector2(47, 196), Vector2(26, 196)],
	[Vector2(57, 158), Vector2(75, 158), Vector2(74, 196), Vector2(53, 196), Vector2(58, 190)]]

var shirt := Color.WHITE
var shorts := Color.WHITE
var socks := Color.WHITE


func _init(width := 60.0) -> void:
	custom_minimum_size = Vector2(width, width * 2.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the colours of a kit as MatchSetup.kits() gives it, the goalkeeper's
## if `keeper` is true.
func show_kit(kit: Dictionary, keeper := false) -> void:
	shirt = kit.get("keeper_shirt" if keeper else "shirt", Color.WHITE)
	shorts = kit.get("keeper_shorts" if keeper else "shorts", Color.WHITE)
	socks = kit.get("keeper_shirt" if keeper else "socks", Color.WHITE)
	queue_redraw()


func _draw() -> void:
	var scale_by := minf(size.x / 100.0, size.y / 200.0)
	var offset := (size - Vector2(100.0, 200.0) * scale_by) * 0.5
	_piece(SHIRT, shirt, scale_by, offset)
	_piece(SHORTS, shorts, scale_by, offset)
	for sock: Array in SOCKS:
		_piece(sock, socks, scale_by, offset)


func _piece(outline: Array, colour: Color, scale_by: float, offset: Vector2) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in outline:
		points.append(point * scale_by + offset)
	draw_colored_polygon(points, colour)
	points.append(points[0])
	# A dark shirt needs a light edge to stand out from the card, and a light
	# one a dark edge.
	var edge := Color(UiTheme.CHALK, 0.55) if colour.get_luminance() < 0.25 \
			else Color(UiTheme.TAR, 0.7)
	draw_polyline(points, edge, 1.5, true)
