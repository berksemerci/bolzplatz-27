# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerRow
extends Button
## One saved career in the list: its name, the team it is played with, how
## far it has come and when it was saved. The one that is chosen has a yellow
## edge.

var career_name := ""
## True for the career the buttons act on.
var current := false:
	set(value):
		current = value
		queue_redraw()
var title: FitLabel
var where: Label
var saved: Label

var _texts: HBoxContainer


## `entry` is one of CareerStore.list().
func _init(entry := {}) -> void:
	career_name = entry.get("name", "")
	custom_minimum_size.y = 58.0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texts = Ui.row(14)
	_texts.set_anchors_preset(Control.PRESET_FULL_RECT)
	_texts.offset_left = 18.0
	_texts.offset_right = -16.0
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texts)
	var left := Ui.column(0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.add_child(left)
	title = FitLabel.new(career_name, UiTheme.SIZE_BUTTON)
	left.add_child(title)
	var team: String = entry.get("team", "")
	where = Ui.label("%s  ·  %s" % [team if team != "" else "no team", stand(entry)],
			UiTheme.SMALL)
	where.clip_text = true
	left.add_child(where)
	saved = Ui.label(CareerText.moment(entry.get("saved", 0)), UiTheme.SMALL)
	saved.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_texts.add_child(saved)


## How far a career has come: "season 3", or "season 3, summer".
static func stand(entry: Dictionary) -> String:
	var number: int = entry.get("season", 1)
	return "season %d" % number if entry.get("stage", 0) == Career.Stage.SEASON \
			else "season %d, summer" % number


func _draw() -> void:
	var lit := has_focus() or get_draw_mode() != DRAW_NORMAL
	_texts.modulate = TeamRow.ON_LIGHT if lit else Color.WHITE
	if current and not lit:
		draw_rect(Rect2(0.0, 0.0, 6.0, size.y), UiTheme.SIGNAL)
