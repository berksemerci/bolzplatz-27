# SPDX-License-Identifier: GPL-2.0-or-later
class_name LineUpView
extends Control
## Draws the six who start on a small pitch, seen from above and attacking
## upwards: each at his place with his shirt, his number and his name, and
## below it how good he is there. A player who is out of his position has his
## rating in red.

## Where the six stand in every formation, by slot, as shares of the pitch from
## its top left corner.
const PLACES: Array[Array] = [
	[Vector2(0.5, 0.79), Vector2(0.24, 0.6), Vector2(0.76, 0.6),
	Vector2(0.5, 0.395), Vector2(0.26, 0.18), Vector2(0.74, 0.18)],
	[Vector2(0.5, 0.79), Vector2(0.22, 0.47), Vector2(0.78, 0.47),
	Vector2(0.5, 0.54), Vector2(0.28, 0.19), Vector2(0.72, 0.19)],
	[Vector2(0.5, 0.79), Vector2(0.26, 0.56), Vector2(0.74, 0.56),
	Vector2(0.5, 0.165), Vector2(0.22, 0.27), Vector2(0.78, 0.27)]]
## A pitch is no wider than this share of its length.
const SHAPE := 0.86

## The six, each with "name", "number", "rating" (at the place he has),
## "in_place" (true if it is his own position) and "keeper".
var six: Array[Dictionary] = []
var formation := Formation.Kind.TWO_ONE_TWO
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


## Shows the first six of a squad in a formation and in the kit of their
## team, as KitPalette.kit_of() gives it.
func show_six(squad: Array[CareerPlayer], colours: Dictionary,
		kind := Formation.Kind.TWO_ONE_TWO) -> void:
	kit = colours
	formation = kind
	six.clear()
	for place in mini(squad.size(), MatchSim.TEAM_SIZE):
		var member := squad[place]
		var role := Formation.role_at(formation, place)
		six.append({"name": _short_name(member.data.name), "number": member.data.number,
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
	for one in six:
		names.append(one["name"])
	letters = UiDraw.common_size(strong, names, pitch.size.x * 0.46, letters)
	for place in six.size():
		var one := six[place]
		var at := pitch.position + (PLACES[formation][place] as Vector2) * pitch.size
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
