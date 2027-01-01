# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamTile
extends BaseButton
## A team to pick from a board of teams: its kit, its name and how good it
## is. A tile is a button that stays down once it is pressed, to show that
## its team has been picked. A low tile has the figure beside the name
## instead of below it.

## A name has to be smaller than this on one line before it takes two.
const LEAST_LETTERS := 13
## A tile lower than this puts everything side by side, and one of a large
## board may be as low as LEAST.
const LOW := 58.0
const LEAST := 36.0

## The team on the tile.
var team: TeamData
## False where it does not matter how good the team is.
var rated := true:
	set(value):
		rated = value
		queue_redraw()
## A word or two in the corner of a tile that is down: what its team has
## been picked as.
var tag := "":
	set(value):
		tag = value
		queue_redraw()

var _kit := KitView.new(30.0)


func _init(shown: TeamData = null) -> void:
	team = shown
	toggle_mode = true
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(120.0, 62.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_kit.custom_minimum_size = Vector2.ZERO
	add_child(_kit)
	if team != null:
		_kit.show_kit({"shirt": team.shirt, "shorts": team.shorts, "socks": team.socks})
	toggled.connect(queue_redraw.unbind(1))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		var height := maxf(minf(size.y - (8.0 if size.y < LOW else 14.0), size.x * 0.38), 10.0)
		_kit.position = Vector2(8.0, (size.y - height) * 0.5)
		_kit.size = Vector2(height * 0.5, height)


func _draw() -> void:
	if team == null:
		return
	var box := Rect2(Vector2.ZERO, size)
	var hovered := is_hovered() and not disabled
	var lit := has_focus() or hovered
	var ink := UiTheme.CHALK
	if lit:
		UiDraw.plate(self, box.grow(2.0) if has_focus() else box,
				UiTheme.accent if has_focus() else UiTheme.DUST)
		ink = UiTheme.TAR
	elif button_pressed:
		UiDraw.plate(self, box, UiTheme.KERB.lightened(0.12))
		UiDraw.plate(self, box, UiTheme.CHALK, 2.5)
	else:
		UiDraw.plate(self, box, Color(UiTheme.KERB, 0.7))
		UiDraw.plate(self, box, Color(UiTheme.FENCE, 0.35), 1.0)
	var strong := UiTheme.heading_font()
	var left := 8.0 + _kit.size.x + 7.0
	var width := size.x - left - 7.0
	if size.y < LOW:
		_draw_low(strong, left, width, ink)
		return
	var letters := clampi(roundi(size.y * 0.3), LEAST_LETTERS, 16)
	letters = UiDraw.fitted_size(strong, team.name, width, letters, LEAST_LETTERS)
	var name_lines := _two_lines(strong, team.name, width, letters)
	letters = UiDraw.common_size(strong, name_lines, width, letters)
	var line_height := strong.get_height(letters) + 1.0
	var bottom_height := 20.0
	var top := maxf((size.y - bottom_height - line_height * name_lines.size()) * 0.5, 4.0)
	for i in name_lines.size():
		UiDraw.text(self, strong, Rect2(left, top + line_height * i, width, line_height),
				name_lines[i], letters, ink, HORIZONTAL_ALIGNMENT_LEFT, letters)
	var foot := Rect2(left, size.y - bottom_height - 5.0, width, bottom_height)
	var figure := _figure()
	UiDraw.text(self, strong, foot, figure, UiTheme.SIZE_SMALL, ink)
	if button_pressed and tag != "":
		var taken := UiDraw.width_of(strong, figure, UiTheme.SIZE_SMALL) + 6.0
		foot = Rect2(foot.position.x + taken, foot.position.y, foot.size.x - taken, foot.size.y)
		UiDraw.text(self, strong, foot, tag, UiTheme.SIZE_SMALL - 3,
				UiTheme.TAR if lit else UiTheme.CHALK, HORIZONTAL_ALIGNMENT_RIGHT)


## The name with the figure to the right of it, and under the figure the tag.
func _draw_low(strong: Font, left: float, width: float, ink: Color) -> void:
	var tagged := button_pressed and tag != ""
	var figure := _figure()
	var side := 0.0
	if tagged:
		side = UiDraw.width_of(strong, tag, 10) + 5.0
	if figure != "":
		side = maxf(side, UiDraw.width_of(strong, figure, UiTheme.SIZE_SMALL) + 5.0)
	var letters := clampi(roundi(size.y * 0.42), LEAST_LETTERS, 16)
	letters = UiDraw.fitted_size(strong, team.name, width - side, letters, LEAST_LETTERS)
	var name_lines := _two_lines(strong, team.name, width - side, letters)
	letters = UiDraw.common_size(strong, name_lines, width - side, letters)
	var line_height := minf(strong.get_height(letters), (size.y - 4.0) / name_lines.size())
	var top := (size.y - line_height * name_lines.size()) * 0.5
	for i in name_lines.size():
		UiDraw.text(self, strong, Rect2(left, top + line_height * i, width - side, line_height),
				name_lines[i], letters, ink, HORIZONTAL_ALIGNMENT_LEFT, letters)
	var column := Rect2(left + width - side, 2.0, side, size.y - 4.0)
	if tagged and figure != "":
		column.size.y *= 0.5
	if figure != "":
		UiDraw.text(self, strong, column, figure, UiTheme.SIZE_SMALL, ink,
				HORIZONTAL_ALIGNMENT_RIGHT)
		column.position.y += column.size.y
	if tagged:
		UiDraw.text(self, strong, column, tag, 10, ink, HORIZONTAL_ALIGNMENT_RIGHT)


func _figure() -> String:
	return str(roundi(team.rating() * 100.0)) if rated else ""


## A name on one line, or broken into two where one is not wide enough.
static func _two_lines(font: Font, text: String, width: float, letters: int) -> PackedStringArray:
	if UiDraw.width_of(font, text, letters) <= width:
		return PackedStringArray([text])
	var words := text.split(" ", false)
	var best := PackedStringArray([text])
	var narrowest := INF
	for cut in range(1, words.size()):
		var first := " ".join(words.slice(0, cut))
		var second := " ".join(words.slice(cut))
		var widest := maxf(UiDraw.width_of(font, first, letters),
				UiDraw.width_of(font, second, letters))
		if widest < narrowest:
			narrowest = widest
			best = PackedStringArray([first, second])
	return best
