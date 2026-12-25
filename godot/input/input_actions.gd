# SPDX-License-Identifier: GPL-2.0-or-later
extends Node
## The controls the game plays with, loaded with the game under the name
## "InputActions".
##
## It owns the ControlScheme, reads it from the player's file when the game
## starts, tells it which gamepads are plugged in, and shows it the input
## events while it waits for a player to press a new key or button.
## Everything a settings screen or a match wants to know or change is in the
## scheme: `InputActions.scheme`.

const SAVE_PATH := "user://controls.json"

## Where the controls are saved. To use another file, set this before the
## node enters the tree.
var save_path := SAVE_PATH
var scheme := ControlScheme.new()

var _gamepads_changed := false


func _ready() -> void:
	# A player can be asked for a new key while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	scheme.load_from(save_path)
	scheme.set_gamepads(_connected_gamepads())
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _input(event: InputEvent) -> void:
	if scheme.handle_event(event):
		get_viewport().set_input_as_handled()


## Gamepads that appear or go in the same frame are handed out together, so
## that each can go back to the slot that had it.
func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	if not _gamepads_changed:
		_gamepads_changed = true
		_update_gamepads.call_deferred()


func _update_gamepads() -> void:
	_gamepads_changed = false
	scheme.set_gamepads(_connected_gamepads())


func _connected_gamepads() -> Array[Dictionary]:
	var pads: Array[Dictionary] = []
	for device in Input.get_connected_joypads():
		pads.append({
			"device": device,
			"name": Input.get_joy_name(device),
			"guid": Input.get_joy_guid(device),
		})
	return pads
