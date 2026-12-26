# SPDX-License-Identifier: GPL-2.0-or-later
class_name LineUpView
extends Control
## Draws the five who start on a small pitch, seen from above and attacking
## upwards: each at his place with his shirt, his number and his name, and
## below it how good he is there. A player who is out of his position has his
## rating in red.

## Where the five stand, in the order of PlayerSim.Role, as shares of the
## pitch from its top left corner.
const PLACES: Array[Vector2] = [
	Vector2(0.5, 0.815), Vector2(0.24, 0.58), Vector2(0.76, 0.58),
	Vector2(0.28, 0.22), Vector2(0.72, 0.22)]
## A pitch is no wider than this share of its length.
const SHAPE := 0.86

## The five, each with "name", "number", "rating" (at the place he has),
## "in_place" (true if it is his own position) and "keeper".
var five: Array[Dictionary] = []
## The place that is marked, or -1.
var marked := -1:
	set(value):
		marked = value
		queue_redraw()
var kit := {}


func _init() -> void:
	custom_minimum_size = Vector2(220.0, 240.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the first five of a squad in the kit of their team, as
## KitPalette.kit_of() gives it.
func show_five(squad: Array[CareerPlayer], colours: Dictionary) -> void:
	kit = colours
	five.clear()
	for place in mini(squad.size(), PLACES.size()):
		var member := squad[place]
		var role := place as PlayerSim.Role
		five.append({"name": _short_name(member.data.name), "number": member.data.number,
				"rating": member.data.rating_as(role),
				"in_place": CareerPlayer.group_of(role) == member.group(),
				"keeper": place == PlayerSim.Role.KEEPER})
	queue_redraw()


func _draw() -> void:
	var width := minf(size.x, size.y * SHAPE)
	var pitch := Rect2((size.x - width) * 0.5, 0.0, width, size.y)
	_draw_pitch(pitch)
	var strong := UiTheme.heading_font()
	var shirt_height := clampf(size.y * 0.115, 26.0, 46.0)
	var letters := 15 if size.y > 330.0 else 13
	var names := PackedStringArray()
	for one in five:
		names.append(one["name"])
	letters = UiDraw.common_size(strong, names, pitch.size.x * 0.46, letters)
	for place in five.size():
		var one := five[place]
		var at := pitch.position + PLACES[place] * pitch.size
		var colour: Color = kit.get("keeper_shirt" if one["keeper"] else "shirt", UiTheme.DUST)
		if place == marked:
			UiDraw.plate(self, Rect2(at.x - pitch.size.x * 0.23, at.y - shirt_height * 0.62,
					pitch.size.x * 0.46, shirt_height * 1.24 + letters * 2.5),
					Color(UiTheme.CHALK, 0.22))
		_draw_shirt(at, shirt_height, colour)
		var ink := UiTheme.TAR if colour.get_luminance() > 0.45 else UiTheme.CHALK
		UiDraw.text(self, strong, Rect2(at.x - shirt_height * 0.4, at.y - shirt_height * 0.3,
				shirt_height * 0.8, shirt_height * 0.75), str(one["number"]),
				roundi(shirt_height * 0.42), ink, HORIZONTAL_ALIGNMENT_CENTER)
		var line := letters * 1.3
		var top := at.y + shirt_height * 0.52
		UiDraw.text(self, strong, Rect2(at.x - pitch.size.x * 0.23, top, pitch.size.x * 0.46, line),
				one["name"], letters, UiTheme.CHALK, HORIZONTAL_ALIGNMENT_CENTER, letters)
		UiDraw.text(self, strong, Rect2(at.x - 30.0, top + line, 60.0, line),
				CareerText.points(one["rating"]), letters,
				UiTheme.DUST if one["in_place"] else CareerText.DOWN, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_pitch(pitch: Rect2) -> void:
	draw_rect(pitch, Color(UiTheme.COURT.darkened(0.62), 0.75))
	var line := Color(UiTheme.CHALK, 0.3)
	draw_rect(pitch.grow(-3.0), line, false, 2.0)
	var middle := pitch.get_center()
	draw_line(Vector2(pitch.position.x + 3.0, middle.y), Vector2(pitch.end.x - 3.0, middle.y),
			line, 2.0)
	draw_arc(middle, pitch.size.x * 0.16, 0.0, TAU, 40, line, 2.0, true)
	var area := Vector2(pitch.size.x * 0.5, pitch.size.y * 0.13)
	draw_rect(Rect2(middle.x - area.x * 0.5, pitch.position.y + 3.0, area.x, area.y), line, false,
			2.0)
	draw_rect(Rect2(middle.x - area.x * 0.5, pitch.end.y - 3.0 - area.y, area.x, area.y), line,
			false, 2.0)


## A shirt around a point, in the shape KitView gives it.
func _draw_shirt(at: Vector2, height: float, colour: Color) -> void:
	var scale_by := height / 92.0
	var points := PackedVector2Array()
	for point in KitView.SHIRT:
		points.append(at + (point - Vector2(50.0, 52.0)) * scale_by)
	draw_colored_polygon(points, colour)
	points.append(points[0])
	draw_polyline(points, Color(UiTheme.CHALK, 0.6) if colour.get_luminance() < 0.3
			else Color(UiTheme.TAR, 0.8), 1.5, true)


## The surname, which is all there is room for.
static func _short_name(full: String) -> String:
	var gap := full.find(" ")
	return full.substr(gap + 1) if gap > 0 and gap < full.length() - 1 else full
