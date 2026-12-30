# SPDX-License-Identifier: GPL-2.0-or-later
class_name PressShield
extends Node
## Keeps the second half of a double press or a double click from deciding
## something on what has just come up in the place of what was pressed: the
## next step of the summer, the hub after it, the result of a match.
##
## A screen makes one of these and closes it whenever it shows something
## else. The screens that lie over it use the same one (see UiScreen.open).
## While it is closed, no control gets a press of accept or a click. A
## PressGuard says how long that is.

var guard := PressGuard.new(PressGuard.MENU_SECONDS, PressGuard.MENU_PAUSE_SECONDS)


func _process(delta: float) -> void:
	guard.step(delta, Input.is_action_pressed(&"ui_accept")
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))


func _input(event: InputEvent) -> void:
	if refuses(event):
		get_viewport().set_input_as_handled()


## Something else is shown from now on: what was pressed before does not
## count for it.
func close() -> void:
	guard.start()


## To be asked once for every event. True for a press that does not count.
func refuses(event: InputEvent) -> bool:
	return _is_press(event) and guard.refuses()


static func _is_press(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click != null:
		return click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	return event.is_action_pressed(&"ui_accept")
