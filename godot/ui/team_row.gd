# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamRow
extends Button
## One team in a list, as a button: its kit, its name, whose it is, its three
## letters and how good it is. The row that is chosen keeps a mark while the
## focus is elsewhere.

const HEIGHT := 46.0
## What the text is multiplied with on a row that is lit, where the ground is
## yellow.
const ON_LIGHT := Color(0.08, 0.09, 0.1)

var team: TeamData
## True for the row the buttons of the screen act on.
var current := false:
	set(value):
		current = value
		queue_redraw()
var kit := KitView.new(17.0)
var title: FitLabel
var tag: Label
var short: Label
var figure: Label
var bar := RatingBar.new(64.0, 10.0)

var _texts: HBoxContainer


func _init(shown: TeamData = null, note := "") -> void:
	custom_minimum_size.y = HEIGHT
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := Ui.row(12)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 16.0
	line.offset_right = -16.0
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	kit.custom_minimum_size = Vector2(17.0, 34.0)
	kit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(kit)
	_texts = Ui.row(12)
	_texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_texts)
	title = FitLabel.new("", UiTheme.SIZE_BUTTON)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_texts.add_child(title)
	tag = Ui.label("", UiTheme.CAPTION)
	_texts.add_child(tag)
	short = Ui.label("", UiTheme.CAPTION)
	short.custom_minimum_size.x = 40.0
	_texts.add_child(short)
	figure = Ui.label("", UiTheme.STRONG)
	figure.custom_minimum_size.x = 26.0
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_texts.add_child(figure)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_texts.add_child(bar)
	if shown != null:
		show_team(shown, note)


## Shows a team; `note` says in a word or two whose it is.
func show_team(shown: TeamData, note := "") -> void:
	team = shown
	kit.show_kit(KitPalette.kit_of(shown))
	title.text = shown.name
	tag.text = Ui.caps(note)
	tag.visible = note != ""
	short.text = shown.short_name
	figure.text = str(roundi(shown.rating() * 100.0))
	bar.rating = shown.rating()


func _draw() -> void:
	var lit := has_focus() or get_draw_mode() != DRAW_NORMAL
	_texts.modulate = ON_LIGHT if lit else Color.WHITE
	if current and not lit:
		draw_rect(Rect2(0.0, 0.0, 6.0, size.y), UiTheme.SIGNAL)
