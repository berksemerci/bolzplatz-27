# SPDX-License-Identifier: GPL-2.0-or-later
class_name TextField
extends LineEdit
## One line of text to type into, for the keyboard, the mouse and a gamepad.
##
## With the focus on it, typing changes the text at once; up, down and Enter
## lead on to the next control, and Escape leaves the screen as it does
## everywhere else. On a gamepad, A opens a keyboard on the screen
## (KeyboardScreen) and X draws a text at random, if the field knows how.

## Sent when the text was changed: typed, taken from the keyboard on the
## screen, or drawn.
signal edited(text: String)

## What the keyboard on the screen says the text is for.
var caption := ""
## True for a field that holds capital letters only.
var capitals := false
## Returns a text made up at random; empty for a field that has none.
var roll := Callable()


func _init(what := "", longest := 0, only_capitals := false) -> void:
	caption = what
	max_length = longest
	capitals = only_capitals
	context_menu_enabled = false
	select_all_on_focus = true
	caret_blink = true
	custom_minimum_size = Vector2(220.0, 42.0)
	text_changed.connect(_on_typed)
	focus_entered.connect(_start_typing.call_deferred)


## Opens the keyboard on the screen over the screen this field stands on.
func open_keyboard() -> KeyboardScreen:
	var screen := _screen()
	if screen == null or not editable:
		return null
	var keyboard := KeyboardScreen.new(caption, text, max_length, capitals)
	keyboard.done.connect(take)
	screen.open(keyboard)
	return keyboard


## Puts a text into the field as if it had been typed.
func take(new_text: String) -> void:
	text = new_text.to_upper() if capitals else new_text
	edited.emit(text)


## Draws a text at random, if the field knows how.
func roll_text() -> void:
	if roll.is_valid() and editable:
		Ui.play(&"change")
		take(roll.call())


func _gui_input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if event.is_action_pressed(&"ui_cancel"):
		accept_event()
		var screen := _screen()
		if screen != null:
			screen.back()
	elif event.is_action_pressed(&"ui_up", true):
		_leave(SIDE_TOP)
	elif event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"ui_text_submit"):
		_leave(SIDE_BOTTOM)
	elif pad and event.is_action_pressed(&"ui_accept"):
		accept_event()
		open_keyboard()
	elif event is InputEventJoypadButton and event.pressed \
			and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X:
		accept_event()
		roll_text()
	elif event.is_action_pressed(&"ui_left", true):
		if pad or (caret_column == 0 and not has_selection()):
			_leave(SIDE_LEFT)
	elif event.is_action_pressed(&"ui_right", true):
		if pad or (caret_column == text.length() and not has_selection()):
			_leave(SIDE_RIGHT)


## Hands the focus to the neighbour on one side. Up and down never move the
## caret; left and right do unless there is a neighbour to go to.
func _leave(side: Side) -> void:
	var sideways := side == SIDE_LEFT or side == SIDE_RIGHT
	var path := get_focus_neighbor(side)
	if sideways and (path.is_empty() or get_node_or_null(path) == self):
		return
	accept_event()
	var next := find_valid_focus_neighbor(side)
	if next != null and next != self:
		next.grab_focus()


## The engine does not let anybody type into a line that was got to with the
## arrow keys until it is asked to.
func _start_typing() -> void:
	if has_focus() and editable and not is_editing():
		edit()


func _on_typed(new_text: String) -> void:
	if capitals and new_text != new_text.to_upper():
		var column := caret_column
		text = new_text.to_upper()
		caret_column = column
	edited.emit(text)


## The screen this field stands on.
func _screen() -> UiScreen:
	var node := get_parent()
	while node != null and not node is UiScreen:
		node = node.get_parent()
	return node as UiScreen
