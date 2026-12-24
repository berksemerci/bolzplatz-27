# SPDX-License-Identifier: GPL-2.0-or-later
extends Node
## Registers the default controls for two local players when the game starts.
##
## Keys are bound by their position on the keyboard, so the layout does not
## matter. Player 1 uses W A S D with J K L and Space, and the first gamepad.
## Player 2 uses the arrow keys with the number pad, and the second gamepad.

const DEADZONE := 0.25


func _ready() -> void:
	_bind_player("p1", 0, {
		"left": [KEY_A], "right": [KEY_D], "up": [KEY_W], "down": [KEY_S],
		"pass": [KEY_J], "shoot": [KEY_K], "sprint": [KEY_L, KEY_SHIFT],
		"switch": [KEY_SPACE],
	})
	_bind_player("p2", 1, {
		"left": [KEY_LEFT], "right": [KEY_RIGHT], "up": [KEY_UP], "down": [KEY_DOWN],
		"pass": [KEY_KP_1], "shoot": [KEY_KP_2], "sprint": [KEY_KP_3],
		"switch": [KEY_KP_0],
	})
	_add_keys("match_restart", [KEY_R])
	_add_keys("match_second_player", [KEY_F2])
	_add_keys("match_help", [KEY_F1])


func _bind_player(prefix: String, device: int, keys: Dictionary) -> void:
	for action: String in keys:
		_add_keys("%s_%s" % [prefix, action], keys[action])
	_add_axis(prefix + "_left", device, JOY_AXIS_LEFT_X, -1.0)
	_add_axis(prefix + "_right", device, JOY_AXIS_LEFT_X, 1.0)
	_add_axis(prefix + "_up", device, JOY_AXIS_LEFT_Y, -1.0)
	_add_axis(prefix + "_down", device, JOY_AXIS_LEFT_Y, 1.0)
	_add_buttons(prefix + "_left", device, [JOY_BUTTON_DPAD_LEFT])
	_add_buttons(prefix + "_right", device, [JOY_BUTTON_DPAD_RIGHT])
	_add_buttons(prefix + "_up", device, [JOY_BUTTON_DPAD_UP])
	_add_buttons(prefix + "_down", device, [JOY_BUTTON_DPAD_DOWN])
	_add_buttons(prefix + "_pass", device, [JOY_BUTTON_A])
	_add_buttons(prefix + "_shoot", device, [JOY_BUTTON_B, JOY_BUTTON_X])
	_add_buttons(prefix + "_sprint", device, [JOY_BUTTON_RIGHT_SHOULDER])
	_add_axis(prefix + "_sprint", device, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_buttons(prefix + "_switch", device, [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_Y])


func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, DEADZONE)


func _add_keys(action: String, keys: Array) -> void:
	_ensure(action)
	for key: Key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)


func _add_buttons(action: String, device: int, buttons: Array) -> void:
	_ensure(action)
	for button: JoyButton in buttons:
		var event := InputEventJoypadButton.new()
		event.device = device
		event.button_index = button
		InputMap.action_add_event(action, event)


func _add_axis(action: String, device: int, axis: JoyAxis, direction: float) -> void:
	_ensure(action)
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = direction
	InputMap.action_add_event(action, event)
