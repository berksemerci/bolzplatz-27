# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetNoticeScreen
extends UiScreen
## A few words over a match that cannot go on, and the one way out. Leaving
## it by its button or by Escape sends `closed`.

var title := ""
var text := ""
var button: Button


func _init(notice_title := "", notice_text := "") -> void:
	super()
	over_a_match = true
	title = notice_title
	text = notice_text


func build() -> void:
	hint.text = "Enter or A: back to the menu"
	var centre := CenterContainer.new()
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(centre)
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	centre.add_child(card)
	var column := Ui.column(10)
	column.custom_minimum_size.x = 460.0
	card.add_child(column)
	column.add_child(Ui.label(Ui.caps(title), UiTheme.HEADING))
	column.add_child(HSeparator.new())
	column.add_child(Ui.paragraph(text))
	button = Ui.button("Back to the menu", close, UiTheme.PRIMARY)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(button)
	var buttons: Array[Control] = [button]
	Ui.close_sides(buttons)


func first_focus() -> Control:
	return button
