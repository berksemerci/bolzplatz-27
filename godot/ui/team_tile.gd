# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamTile
extends BaseButton
## A team to pick from a board of teams: its kit, its name and how good it
## is. A tile is a button that stays down once it is pressed, to show that
## its team has been picked.

## The team on the tile.
var team: TeamData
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
		var height := maxf(minf(size.y - 14.0, size.x * 0.38), 10.0)
		_kit.position = Vector2(8.0, (size.y - height) * 0.5)
		_kit.size = Vector2(height * 0.5, height)


func _draw() -> void:
	if team == null:
		return
	var box := Rect2(Vector2.ZERO, size)
	var lit := has_focus() or (is_hovered() and not disabled)
	var ink := UiTheme.CHALK
	if lit:
		UiDraw.plate(self, box.grow(2.0), UiTheme.SIGNAL, 8.0)
		ink = UiTheme.TAR
	elif button_pressed:
		UiDraw.plate(self, box, UiTheme.KERB.lightened(0.12), 8.0)
		UiDraw.plate(self, box, UiTheme.CHALK, 8.0, 2.5)
	else:
		UiDraw.plate(self, box, Color(UiTheme.KERB, 0.7), 8.0)
		UiDraw.plate(self, box, Color(UiTheme.FENCE, 0.35), 8.0, 1.0)
	var strong := UiTheme.heading_font()
	var left := 8.0 + _kit.size.x + 7.0
	var width := size.x - left - 7.0
	var letters := clampi(roundi(size.y * 0.2), 11, 17)
	var name_lines := _two_lines(strong, team.name, width, letters)
	letters = UiDraw.common_size(strong, name_lines, width, letters)
	var line_height := strong.get_height(letters) + 1.0
	var bottom_height := 20.0
	var top := maxf((size.y - bottom_height - line_height * name_lines.size()) * 0.5, 4.0)
	for i in name_lines.size():
		UiDraw.text(self, strong, Rect2(left, top + line_height * i, width, line_height),
				name_lines[i], letters, ink, HORIZONTAL_ALIGNMENT_LEFT, letters)
	var foot := Rect2(left, size.y - bottom_height - 5.0, width, bottom_height)
	var figure := str(roundi(team.rating() * 100.0))
	UiDraw.text(self, strong, foot, figure, UiTheme.SIZE_SMALL, ink)
	if button_pressed and tag != "":
		var taken := UiDraw.width_of(strong, figure, UiTheme.SIZE_SMALL) + 6.0
		foot = Rect2(foot.position.x + taken, foot.position.y, foot.size.x - taken, foot.size.y)
		UiDraw.text(self, strong, foot, tag.to_upper(), UiTheme.SIZE_SMALL - 3,
				UiTheme.TAR if lit else UiTheme.CHALK, HORIZONTAL_ALIGNMENT_RIGHT)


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
