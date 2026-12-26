# SPDX-License-Identifier: GPL-2.0-or-later
class_name DevelopmentRow
extends Button
## One player in the list of who gained and who lost over a season: his
## name, a bar from the middle outwards, by how much he changed, his rating
## now, and the ratings that changed most.

const SPOT := 26.0
const AGE := 62.0
const CHANGE := 54.0
const NOW := 52.0
const GAP := 12
## Room on the left and the right of the row.
const EDGE := 14.0
const SHARES: Array[float] = [1.0, 1.05, 1.15]

var member: CareerPlayer
var bar: ChangeBar
var change: Label
var details: Label

var _texts: HBoxContainer


## `most` is the largest change in the list: that one fills its half of the
## bar.
func _init(shown: CareerPlayer = null, most := 0.0) -> void:
	member = shown
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texts = Ui.row(GAP)
	_texts.set_anchors_preset(Control.PRESET_FULL_RECT)
	_texts.offset_left = EDGE
	_texts.offset_right = -EDGE
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texts)
	if shown == null:
		return
	var by := shown.rating_change()
	_label(TeamDraft.KIND_SHORT[int(shown.group())], UiTheme.CAPTION, SPOT)
	var title := FitLabel.new(shown.data.name, UiTheme.SIZE_BODY)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.size_flags_stretch_ratio = SHARES[0]
	_texts.add_child(title)
	_label("%d years" % shown.age, UiTheme.SMALL, AGE)
	bar = ChangeBar.new(by / most if most > 0.0 else 0.0)
	bar.size_flags_stretch_ratio = SHARES[1]
	_texts.add_child(bar)
	change = _label(CareerText.change(by), UiTheme.STRONG, CHANGE)
	change.add_theme_color_override(&"font_color", CareerText.change_colour(by))
	_label(CareerText.points(shown.rating()), UiTheme.STRONG, NOW)
	details = _label(biggest_changes(shown), UiTheme.SMALL, 0.0)
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_stretch_ratio = SHARES[2]
	details.clip_text = true


## The two ratings that changed most, by name: "Passing +4, Pace +3".
static func biggest_changes(shown: CareerPlayer) -> String:
	var found: Array[Array] = []
	for i in PlayerAttributes.NAMES.size():
		var by: float = shown.changes.get(String(PlayerAttributes.NAMES[i]), 0.0)
		if roundi(absf(by) * 100.0) > 0:
			found.append([PlayerScreen.RATING_NAMES[i], roundi(by * 100.0)])
	found.sort_custom(func(a: Array, b: Array) -> bool:
		return absi(a[1]) > absi(b[1]) or (absi(a[1]) == absi(b[1]) and a[0] < b[0]))
	var parts := PackedStringArray()
	for entry in found.slice(0, 2):
		parts.append("%s %+d" % entry)
	return ", ".join(parts)


## The line above a list of these rows.
static func headings() -> HBoxContainer:
	var line := Ui.row(GAP)
	line.add_child(_space(EDGE - GAP))
	line.add_child(_heading("", SPOT))
	for column: Array in [["Player", 0.0, SHARES[0]], ["Age", AGE, 0.0],
			["Lost  ·  gained", 0.0, SHARES[1]], ["Change", CHANGE, 0.0], ["Now", NOW, 0.0],
			["Most of all", 0.0, SHARES[2]]]:
		var word := _heading(column[0], column[1])
		if column[2] > 0.0:
			word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			word.size_flags_stretch_ratio = column[2]
			word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER \
					if column[2] == SHARES[1] else HORIZONTAL_ALIGNMENT_LEFT
		line.add_child(word)
	line.add_child(_space(EDGE - GAP))
	return line


func _draw() -> void:
	var lit := has_focus() or get_draw_mode() != DRAW_NORMAL
	_texts.modulate = TeamRow.ON_LIGHT if lit else Color.WHITE


func _label(text: String, kind: StringName, width: float) -> Label:
	var label := Ui.label(text, kind)
	label.custom_minimum_size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if width > SPOT \
			else HORIZONTAL_ALIGNMENT_LEFT
	_texts.add_child(label)
	return label


static func _heading(text: String, width: float) -> Label:
	var word := Ui.label(text, UiTheme.SMALL)
	word.custom_minimum_size.x = width
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	word.clip_text = width <= 0.0
	return word


static func _space(width: float) -> Control:
	var space := Control.new()
	space.custom_minimum_size.x = width
	return space
