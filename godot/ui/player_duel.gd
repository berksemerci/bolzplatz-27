# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerDuel
extends Control
## Two players side by side: what each is rated for everything, with bars
## that grow from the middle outwards, green for the better of the two. It is
## there for whoever has to choose between them.

const HEADER := 66.0
const TALLEST_LINE := 30.0
const VALUE_WIDTH := 34.0

## The players, on the left and on the right; either can be null.
var players: Array[CareerPlayer] = [null, null]
## A word or two above each of them.
var tags: PackedStringArray = ["", ""]
## The lines from the top down: "name", "values" (two texts), "shares" (how
## far each bar reaches, from 0 to 1, or -1 for no bar) and "better" (0, 1, or
## -1 if neither is).
var lines: Array[Dictionary] = []


func _init() -> void:
	custom_minimum_size = Vector2(320.0, 250.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_pair(left: CareerPlayer, right: CareerPlayer, left_tag := "", right_tag := "") -> void:
	players = [left, right]
	tags = [left_tag, right_tag]
	lines.clear()
	if left != null or right != null:
		_add_rating("Overall", _of(func(one: CareerPlayer) -> float: return one.rating()))
		_add_rating("Worth", _of(func(one: CareerPlayer) -> float: return one.value()))
		for i in PlayerAttributes.NAMES.size():
			var rating := PlayerAttributes.NAMES[i]
			if rating == &"handling" and not _any_keeper():
				continue
			_add_rating(PlayerScreen.RATING_NAMES[i], _of(func(one: CareerPlayer) -> float:
				return one.data.attributes.get(rating)))
	queue_redraw()


## The line with this name, or an empty dictionary.
func line(called: String) -> Dictionary:
	for one in lines:
		if one["name"] == called:
			return one
	return {}


func _of(what: Callable) -> Array[float]:
	var result: Array[float] = []
	for one in players:
		result.append(what.call(one) if one != null else -1.0)
	return result


func _any_keeper() -> bool:
	for one in players:
		if one != null and one.data.is_keeper():
			return true
	return false


## Two ratings that are the same in points count as the same.
func _add_rating(called: String, values: Array[float]) -> void:
	var texts := PackedStringArray()
	for value in values:
		texts.append(CareerText.points(value) if value >= 0.0 else "")
	var better := -1
	if texts[0] != texts[1] and texts[0] != "" and texts[1] != "":
		better = 0 if values[0] > values[1] else 1
	lines.append({"name": called, "values": texts, "better": better,
			"shares": [clampf(values[0], 0.0, 1.0), clampf(values[1], 0.0, 1.0)]})


func _draw() -> void:
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	var half := size.x * 0.5
	for side in 2:
		var one := players[side]
		var box := Rect2(0.0 if side == 0 else half + 8.0, 0.0, half - 8.0, 20.0)
		var align := HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		UiDraw.text(self, strong, box, Ui.caps(tags[side]), UiTheme.SIZE_SMALL - 2, UiTheme.DUST,
				align)
		if one == null:
			continue
		box.position.y = 18.0
		box.size.y = 26.0
		UiDraw.text(self, strong, box, one.data.name, UiTheme.SIZE_BODY, UiTheme.CHALK, align)
		box.position.y = 42.0
		box.size.y = 20.0
		UiDraw.text(self, plain, box, CareerText.about(one), UiTheme.SIZE_SMALL, UiTheme.DUST,
				align)
	if lines.is_empty():
		return
	var line_height := minf((size.y - HEADER) / lines.size(), TALLEST_LINE)
	var letters := clampi(roundi(line_height * 0.62), UiDraw.SMALLEST, UiTheme.SIZE_SMALL + 1)
	var name_width := minf(108.0, size.x * 0.28)
	var room := half - name_width * 0.5 - VALUE_WIDTH - 12.0
	var height := clampf(line_height * 0.4, 6.0, 11.0)
	for i in lines.size():
		var shown := lines[i]
		var top := HEADER + line_height * i
		if i % 2 == 0:
			UiDraw.plate(self, Rect2(0.0, top + 1.0, size.x, line_height - 2.0),
					Color(UiTheme.KERB, 0.55))
		UiDraw.text(self, strong if i < 2 else plain, Rect2(half - name_width * 0.5, top,
				name_width, line_height), shown["name"], letters,
				UiTheme.CHALK if i < 2 else UiTheme.DUST, HORIZONTAL_ALIGNMENT_CENTER)
		for side in 2:
			if players[side] == null:
				continue
			var better: bool = shown["better"] == side
			UiDraw.text(self, strong, Rect2(4.0 if side == 0 else size.x - VALUE_WIDTH - 4.0, top,
					VALUE_WIDTH, line_height), shown["values"][side], letters + 1,
					CareerText.UP if better else UiTheme.CHALK, HORIZONTAL_ALIGNMENT_LEFT
					if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
			var long: float = room * shown["shares"][side]
			var from := half - name_width * 0.5 - 4.0
			var bar_top := top + (line_height - height) * 0.5
			if side == 0:
				draw_rect(Rect2(from - room, bar_top, room, height), Color(UiTheme.FENCE, 0.3))
				draw_rect(Rect2(from - long, bar_top, long, height),
						UiTheme.COURT if better else UiTheme.DUST)
			else:
				from = half + name_width * 0.5 + 4.0
				draw_rect(Rect2(from, bar_top, room, height), Color(UiTheme.FENCE, 0.3))
				draw_rect(Rect2(from, bar_top, long, height),
						UiTheme.COURT if better else UiTheme.DUST)
