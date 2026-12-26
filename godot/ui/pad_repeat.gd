# SPDX-License-Identifier: GPL-2.0-or-later
class_name PadRepeat
extends Node
## Makes a direction that is held on a gamepad count again and again, the way
## a held key does on a keyboard: slowly at first, then quickly. Without it a
## rating would take seventy presses of the D-pad to get from one end to the
## other.
##
## A screen adds one of these, and it works for that screen and for all that
## lie over it. What it sends are arrow keys marked as repeats, so everything
## that listens to a held key listens to it.

const KEYS := {
	&"ui_left": KEY_LEFT, &"ui_right": KEY_RIGHT, &"ui_up": KEY_UP, &"ui_down": KEY_DOWN}
## Seconds a direction is held before it repeats.
const DELAY := 0.4
## Repeats a second at first, and after `PATIENCE` seconds.
const SLOW := 9.0
const FAST := 30.0
const PATIENCE := 1.3

var _held := &""
var _seconds := 0.0
var _due := 0.0


func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	for action: StringName in KEYS:
		if event.is_action_pressed(action) and _held != action:
			hold(action)


func _process(delta: float) -> void:
	if _held == &"":
		return
	if not Input.is_action_pressed(_held):
		hold(&"")
		return
	for repeat in advance(delta):
		get_viewport().push_input(repeat_of(_held))


## Says which direction is held down now, or &"" for none.
func hold(action: StringName) -> void:
	_held = action
	_seconds = 0.0
	_due = DELAY


## Lets time pass and returns how often the direction counts again in it.
func advance(delta: float) -> int:
	if _held == &"":
		return 0
	var repeats := 0
	_seconds += delta
	while _seconds >= _due:
		_due += 1.0 / (SLOW if _seconds < PATIENCE else FAST)
		repeats += 1
	return repeats


## The key that stands for a direction, held down.
static func repeat_of(action: StringName) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEYS[action]
	key.physical_keycode = KEYS[action]
	key.pressed = true
	key.echo = true
	return key
