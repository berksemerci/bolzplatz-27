# SPDX-License-Identifier: GPL-2.0-or-later
class_name PauseMenu
extends UiScreen
## The menu over a paused match: go on, start again, look up the controls,
## change the settings, or give up.

signal restart_chosen
signal leave_chosen

const LEAVE := "Give up and leave"
const LEAVE_SURE := "Sure? Press again to leave"

## False for a match somebody is waiting for: it cannot be started again.
var restart_allowed := true
## The slots of the controls of the people who play the match ("p1" to
## "p4"), for the page that shows what they press.
var players: Array[String] = ["p1", "p2"]
var buttons: Array[Control] = []
var leave: Button


func _init() -> void:
	super()
	over_a_match = true


func build() -> void:
	hint.text = "Escape, B or Start: back to the match"
	var centre := CenterContainer.new()
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(centre)
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	centre.add_child(card)
	var column := Ui.column(6)
	column.custom_minimum_size.x = 380.0
	card.add_child(column)
	column.add_child(Ui.label(Ui.caps("Paused"), UiTheme.HEADING))
	column.add_child(HSeparator.new())
	buttons.append(Ui.button("Back to the match", close))
	if restart_allowed:
		buttons.append(Ui.button("Start again", restart_chosen.emit))
	buttons.append(Ui.button("Controls", _open_controls))
	buttons.append(Ui.button("Settings", _open_settings))
	leave = Ui.button(LEAVE, _on_leave_pressed, UiTheme.DANGER)
	leave.focus_exited.connect(func() -> void: leave.text = LEAVE)
	buttons.append(leave)
	for button: Button in buttons:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		column.add_child(button)
	Ui.link_column(buttons)
	Ui.close_sides(buttons)


func first_focus() -> Control:
	return buttons[0]


func _open_controls() -> void:
	var screen := ControlsScreen.new()
	screen.slots = players
	open(screen)


func _open_settings() -> void:
	open(SettingsScreen.new())


## Giving up takes two presses, so that it does not happen by mistake.
func _on_leave_pressed() -> void:
	if leave.text == LEAVE:
		leave.text = LEAVE_SURE
	else:
		leave_chosen.emit()
