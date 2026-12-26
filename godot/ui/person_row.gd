# SPDX-License-Identifier: GPL-2.0-or-later
class_name PersonRow
extends Button
## One player to choose from a list: his position, his name, his age, how
## good he is and what he is worth, with the team he plays for where that is
## not always the same. The one that is chosen has a yellow edge.

const SPOT := 26.0
const AGE := 32.0
const NUMBER := 52.0
const GAP := 10
const EDGE := 14.0

var member: CareerPlayer
## True for the player the screen stands on.
var current := false:
	set(value):
		current = value
		queue_redraw()
var title: FitLabel

var _texts: HBoxContainer


## `team_name` is "" where all of them come from one place. With `faint`, he
## is shown as one who cannot be had.
func _init(shown: CareerPlayer = null, team_name := "", faint := false) -> void:
	member = shown
	custom_minimum_size.y = 36.0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texts = Ui.row(GAP)
	_texts.set_anchors_preset(Control.PRESET_FULL_RECT)
	_texts.offset_left = EDGE
	_texts.offset_right = -EDGE
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texts)
	if shown == null:
		return
	_label(TeamDraft.KIND_SHORT[int(shown.group())], UiTheme.CAPTION, SPOT,
			HORIZONTAL_ALIGNMENT_LEFT)
	title = FitLabel.new(shown.data.name, UiTheme.SIZE_BODY)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_texts.add_child(title)
	if team_name != "":
		var team := FitLabel.new(team_name, UiTheme.SIZE_SMALL - 2)
		team.colour = UiTheme.DUST
		team.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_texts.add_child(team)
	_label(str(shown.age), UiTheme.SMALL, AGE)
	_label(CareerText.points(shown.rating()), UiTheme.STRONG, NUMBER)
	_label(CareerText.points(shown.value()), UiTheme.SMALL, NUMBER)
	if faint:
		for part: CanvasItem in _texts.get_children():
			part.self_modulate.a = 0.55


## The line above a list of these rows.
static func headings(caption: String, with_team := false, room_after := 0.0) -> HBoxContainer:
	var line := Ui.row(GAP)
	var first := Ui.label(Ui.caps(caption), UiTheme.CAPTION)
	first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	first.clip_text = true
	line.add_child(first)
	if with_team:
		var team := Ui.label("Team", UiTheme.SMALL)
		team.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(team)
	var columns: Array[Array] = [["Age", AGE], ["Overall", NUMBER], ["Worth", NUMBER]]
	for column in columns:
		var word := Ui.label(column[0], UiTheme.SMALL)
		word.custom_minimum_size.x = column[1]
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		word.add_theme_font_size_override(&"font_size", UiTheme.SIZE_SMALL - 1)
		line.add_child(word)
	var space := Control.new()
	space.custom_minimum_size.x = EDGE - GAP + room_after
	line.add_child(space)
	return line


func _draw() -> void:
	var lit := has_focus() or get_draw_mode() != DRAW_NORMAL
	_texts.modulate = TeamRow.ON_LIGHT if lit else Color.WHITE
	if current and not lit:
		draw_rect(Rect2(0.0, 0.0, 6.0, size.y), UiTheme.SIGNAL)


func _label(text: String, kind: StringName, width: float,
		align := HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var label := Ui.label(text, kind)
	label.custom_minimum_size.x = width
	label.horizontal_alignment = align
	_texts.add_child(label)
	return label
