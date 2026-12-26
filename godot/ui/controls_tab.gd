# SPDX-License-Identifier: GPL-2.0-or-later
class_name ControlsTab
extends VBoxContainer
## The "Controls" tab of the settings: for the player chosen at its top, the
## keyboard layout and the gamepad he holds, what every action is bound to on
## each of them and how far his stick has to be pushed; below that, what
## counts for everybody.
##
## Everything is read from a ControlScheme and changed through it, and the
## tab follows the scheme when it changes meanwhile: a gamepad that is
## plugged in or pulled out, a key that was bound elsewhere.
##
## Choosing a binding asks for the next key or button. While the tab waits
## for it, and for as long as its card is open with a question, the tab looks
## at every input event before the rest of the interface gets it (see
## `take_event`), so that the key that answers does not also move the focus,
## press a button or leave the screen.

const KEYBOARD := ControlScheme.Source.KEYBOARD
const GAMEPAD := ControlScheme.Source.GAMEPAD

const NO_KEYBOARD_TEXT := "No keyboard"
const NO_GAMEPAD_TEXT := "No gamepad"
const AUTOMATIC := "Automatic"
## What a binding button shows for an action that has nothing to show.
const NOTHING := "–"
const NOTHING_CHANGED := "Nothing was changed."
const RESET_ALL := "Defaults for everything"
const RESET_ALL_SURE := "Sure? Press again"
const ASK_HINT := "Escape, Start or a click: leave it as it is"
const CARD_HINT := "Escape or B: leave it as it is"
## What the keys do while the card offers a choice. Every other key and
## button stops at the card.
const CARD_ACTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right",
		&"ui_accept", &"ui_focus_next", &"ui_focus_prev"]
## How long the small print at the bottom of the screen shows what the tab
## had to say.
const MESSAGE_SECONDS := 8.0

## Which input the tab keeps swallowing after it ended a wait, until it has
## been let go.
enum Guard { NONE, KEY, BUTTON, AXIS }
## Which list of devices the card shows.
enum Devices { NONE, KEYBOARDS, GAMEPADS }

## The player the tab showed last, to show him again the next time.
static var remembered_slot := "p1"

## The controls that are shown and changed.
var scheme: ControlScheme
## The slot of the player who is shown: "p1" to "p4".
var slot := "p1"
var player: UiChooser
## Opens the list of keyboard layouts, and says which one the player holds.
var keyboard_button: FitButton
## The same for his gamepad.
var gamepad_button: FitButton
## For each action, in the order of ControlScheme.ACTIONS, the button with
## its keys and the one with its buttons on the gamepad.
var key_buttons: Array[FitButton] = []
var pad_buttons: Array[FitButton] = []
var dead_zone: HSlider
var rumble: CheckButton
var reset_player: Button
var reset_all: Button
## The card that asks for a key, shows a conflict or lists the devices.
var prompt: UiPrompt
## The controls of the left column from top to bottom. The settings screen
## links them for the focus; the right column hangs on them.
var column: Array[Control] = []
## What the tab said last: what was bound, or why something is not possible.
var message := ""
## A click gives up a wait only this long after it began, so that a double
## click on a binding does not ask and give up in one go.
var click_grace_msec := 350
## For this long after a wait has ended, no key or button that goes down
## and no stick gets through to the interface: a second button that was
## pressed together with the first one, a key that bounces.
var settle_msec := 200

var _dead_zone_row: UiRow
var _reset_player_row: UiRow
## True while the scheme waits for a key or a button on behalf of this tab.
var _asking := false
var _asked_action := ""
var _asked_source := KEYBOARD
var _asked_at := 0
## Set when the scheme ended the wait, to tell which event did it.
var _wait_ended := false
## The refusal the card asks about, or null.
var _conflict: ControlScheme.BindResult
var _devices := Devices.NONE
## Where the focus goes back to when the card closes.
var _return_focus: Control
var _guard := Guard.NONE
## The key or the button that is guarded, and the gamepad it is on.
var _guard_code := 0
var _guard_device := 0
## The axes of that gamepad that are known to be away from rest.
var _pushed := {}
## When the last wait ended, in the milliseconds of Time.get_ticks_msec.
var _ended_at := -1000000
## The small print of the screen the tab stands on, or null.
var _hint: Label
var _hint_text := ""
var _hint_borrowed := false
var _message_timer: Timer


## A button whose text gets smaller until it fits the room the button has.
class FitButton:
	extends Button

	const LARGEST := UiTheme.SIZE_BODY
	const SMALLEST := 12

	func _init() -> void:
		theme_type_variation = UiTheme.SLIM
		clip_text = true
		text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		custom_minimum_size.y = 38.0

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			fit()

	func show_text(shown: String) -> void:
		text = shown
		fit()

	func fit() -> void:
		var fitted := LARGEST
		if size.x > 0.0:
			var font := get_theme_font(&"font")
			var room := size.x - get_theme_stylebox(&"normal").get_minimum_size().x
			while fitted > SMALLEST and font.get_string_size(
					text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > room:
				fitted -= 1
		if fitted == LARGEST:
			remove_theme_font_size_override(&"font_size")
		elif get_theme_font_size(&"font_size") != fitted:
			add_theme_font_size_override(&"font_size", fitted)


## Fills the "Controls" page of the settings. This is what
## `SettingsScreen.set_tab` is given.
static func fill(page: SettingsPage) -> void:
	var tab := ControlsTab.new()
	page.add_child(tab)
	page.controls.append_array(tab.column)
	tab.attach()


func _init(from: ControlScheme = null) -> void:
	scheme = from if from != null else Ui.controls
	if ControlScheme.SLOTS.has(remembered_slot):
		slot = remembered_slot
	add_theme_constant_override(&"separation", 6)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build()
	_link_focus()
	_show_everything()
	scheme.bindings_changed.connect(_show_bindings)
	scheme.devices_changed.connect(_on_devices_changed)
	scheme.settings_changed.connect(_show_settings)
	for changed: Signal in [scheme.bindings_changed, scheme.devices_changed,
			scheme.settings_changed]:
		changed.connect(_show_problem)
	scheme.rebinding_finished.connect(_on_rebinding_finished)
	visibility_changed.connect(_on_visibility_changed)


func _exit_tree() -> void:
	_let_go()
	if is_instance_valid(prompt):
		prompt.close()
	_give_hint_back()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_let_go()
		if is_instance_valid(prompt) and prompt.get_parent() != self:
			prompt.queue_free()


func _input(event: InputEvent) -> void:
	if take_event(event):
		get_viewport().set_input_as_handled()


## Lays the card of the tab over the whole screen the tab stands on, so that
## the mouse reaches nothing of it while the card is open, and lets the tab
## say what it has to in the small print at the bottom of that screen.
func attach() -> void:
	var node := get_parent()
	while node != null and not node is UiScreen:
		node = node.get_parent()
	var screen := node as UiScreen
	if screen == null:
		return
	remove_child(prompt)
	prompt.top_level = false
	screen.add_child(prompt)
	_hint = screen.hint


## Shows another player.
func show_slot(chosen: String) -> void:
	if not ControlScheme.SLOTS.has(chosen) or is_busy():
		return
	slot = chosen
	remembered_slot = chosen
	_show_everything()


## True while the tab waits for a key or its card is open.
func is_busy() -> bool:
	return _asking or prompt.is_open()


## True while the tab waits for the player to press what an action shall be.
func is_asking() -> bool:
	return _asking


## Asks the player for the key (`source` KEYBOARD) or the button on his
## gamepad (GAMEPAD) that `action` shall be. Returns false, and says why in
## `message`, if he has no such device.
func ask(action: String, source: ControlScheme.Source) -> bool:
	if is_busy():
		return false
	if not scheme.start_rebinding(slot, action, source):
		_say(_why_not(source))
		return false
	_asking = true
	_asked_action = action
	_asked_source = source
	_asked_at = Time.get_ticks_msec()
	var index := ControlScheme.ACTIONS.find(action)
	_return_focus = key_buttons[index] if source == KEYBOARD else pad_buttons[index]
	prompt.open(ControlScheme.action_name(action), _question(), ASK_HINT)
	return true


## Stops waiting for a key. Nothing changes.
func give_up() -> void:
	if _asking:
		scheme.cancel_rebinding()


## Answers the question about a key that another action has: take it from
## that action, which gets the old key in return if it would be left with
## none, or leave everything as it is.
func answer_conflict(take_it: bool) -> void:
	var refused := _conflict
	if refused == null:
		return
	_close_card()
	if not take_it:
		_say(NOTHING_CHANGED)
		return
	var result := scheme.bind(refused.slot, refused.action, refused.input,
			ControlScheme.Conflict.TAKE_OVER)
	_say(result.message)


## Opens the list of keyboard layouts.
func open_keyboards() -> void:
	if is_busy():
		return
	_return_focus = keyboard_button
	_devices = Devices.KEYBOARDS
	_list_keyboards()


## Opens the list of gamepads.
func open_gamepads() -> void:
	if is_busy():
		return
	_return_focus = gamepad_button
	_devices = Devices.GAMEPADS
	_list_gamepads()


## Gives the player a keyboard layout, or ControlScheme.NO_KEYBOARD. A player
## who held it before loses it. Returns false, and says why in `message`, if
## that is not possible.
func choose_keyboard(keyboard: int) -> bool:
	if _asking:
		return false
	if keyboard < ControlScheme.NO_KEYBOARD or keyboard > ControlScheme.SECOND_KEYBOARD:
		_say("There is no such keyboard layout.")
		return false
	var holder := scheme.slot_of_keyboard(keyboard)
	_close_card()
	if keyboard == scheme.keyboard_of(slot):
		_say(NOTHING_CHANGED)
		return true
	scheme.set_keyboard(slot, keyboard)
	_say_devices(holder)
	return true


## Gives the player the gamepad with this device number, which a player who
## held it before loses; ControlScheme.NO_GAMEPAD for none at all, or
## ControlScheme.ANY_GAMEPAD for the next one nobody holds. Returns false, and
## says why in `message`, if that is not possible.
func choose_gamepad(device: int) -> bool:
	if _asking:
		return false
	var named := device != ControlScheme.NO_GAMEPAD and device != ControlScheme.ANY_GAMEPAD
	if named and not scheme.gamepads().has(device):
		_say("That gamepad is not plugged in any more.")
		if _devices == Devices.GAMEPADS:
			_list_gamepads()
		return false
	var holder := scheme.slot_of_gamepad(device) if named else ""
	_close_card()
	scheme.set_gamepad(slot, device)
	_say_devices(holder)
	return true


## Gives the player his keys, his buttons and his dead zone as they were at
## the start.
func restore_player() -> void:
	if is_busy():
		return
	scheme.reset_slot(slot)
	_say("%s has the keys, the buttons and the dead zone of the start again."
			% ControlScheme.slot_name(slot))


## Makes the controls of everybody as they were at the start. That takes two
## presses, so that it does not happen by mistake.
func restore_everything() -> void:
	if is_busy():
		return
	if reset_all.text == RESET_ALL:
		reset_all.text = RESET_ALL_SURE
		return
	reset_all.text = RESET_ALL
	scheme.reset_all()
	_say("The controls of all players are as at the start again.")


## Looks at an input event before the rest of the interface gets it. Returns
## true if the event was for the tab and must go no further.
##
## While the tab waits for a key, every event of a keyboard, a gamepad or a
## mouse button stops here. The event that ends the wait stops here as well,
## and so does what follows from the same key, button or stick until it has
## been let go: the repeats of a key that is held, a stick that is still
## pushed. For a moment after that (`settle_msec`), nothing else that goes
## down gets past either. While the card offers a choice, only the keys that
## move the focus and press a button get past.
func take_event(event: InputEvent) -> bool:
	var tail := _is_guarded(event)
	if _asking:
		return _take_while_asking(event)
	if tail:
		return true
	if prompt.is_open():
		return _take_while_choosing(event)
	return false


func _build() -> void:
	prompt = UiPrompt.new()
	prompt.top_level = true
	prompt.dismissed.connect(_on_prompt_dismissed)
	add_child(prompt)
	_message_timer = Timer.new()
	_message_timer.one_shot = true
	_message_timer.timeout.connect(_show_problem)
	add_child(_message_timer)

	var names := PackedStringArray()
	for each in ControlScheme.SLOTS:
		names.append(ControlScheme.slot_name(each))
	player = UiChooser.new(names, ControlScheme.SLOTS.find(slot))
	player.wheel = false
	player.changed.connect(func(index: int) -> void: show_slot(ControlScheme.SLOTS[index]))
	add_child(UiRow.new("Player", player))
	column.append(player)

	keyboard_button = FitButton.new()
	keyboard_button.pressed.connect(open_keyboards)
	gamepad_button = FitButton.new()
	gamepad_button.pressed.connect(open_gamepads)
	add_child(_pair("Plays with", keyboard_button, gamepad_button))
	column.append(keyboard_button)
	for action in ControlScheme.ACTIONS:
		var key := FitButton.new()
		key.pressed.connect(ask.bind(action, KEYBOARD))
		var pad := FitButton.new()
		pad.pressed.connect(ask.bind(action, GAMEPAD))
		add_child(_pair(ControlScheme.action_name(action), key, pad))
		key_buttons.append(key)
		pad_buttons.append(pad)
		column.append(key)

	dead_zone = HSlider.new()
	dead_zone.min_value = ControlScheme.MIN_DEAD_ZONE
	dead_zone.max_value = ControlScheme.MAX_DEAD_ZONE
	dead_zone.step = 0.05
	dead_zone.scrollable = false
	dead_zone.custom_minimum_size = Vector2(250.0, 30.0)
	dead_zone.value_changed.connect(
			func(value: float) -> void: scheme.set_stick_dead_zone(slot, value))
	_dead_zone_row = UiRow.new("", dead_zone)
	add_child(_dead_zone_row)
	column.append(dead_zone)
	reset_player = Ui.button("Defaults for this player", restore_player)
	_reset_player_row = UiRow.new("", reset_player)
	add_child(_reset_player_row)
	column.append(reset_player)

	var everybody := Ui.label(Ui.caps("For all players"), UiTheme.CAPTION)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override(&"margin_left", 18)
	inset.add_theme_constant_override(&"margin_top", 10)
	inset.add_child(everybody)
	add_child(inset)
	rumble = CheckButton.new()
	rumble.toggled.connect(func(on: bool) -> void: scheme.set_rumble_enabled(on))
	add_child(UiRow.new("Gamepads rumble at a goal, a foul and a tackle", rumble))
	column.append(rumble)
	reset_all = Ui.button(RESET_ALL, restore_everything, UiTheme.DANGER)
	reset_all.focus_exited.connect(func() -> void: reset_all.text = RESET_ALL)
	add_child(UiRow.new("Keys, buttons, devices and rumble of all four players", reset_all))
	column.append(reset_all)
	for line in get_children():
		if line is PanelContainer:
			for field in Ui.focusable(line):
				field.focus_entered.connect(_show_line.bind(line))


## One line with two buttons: what it is about on the left, the keyboard in
## the middle, the gamepad on the right. The line lights up while either of
## the two has the focus.
func _pair(text: String, left: Control, right: Control) -> PanelContainer:
	var row := PanelContainer.new()
	row.theme_type_variation = UiTheme.ROW
	var line := Ui.row(12)
	row.add_child(line)
	var caption := Ui.label(text)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(caption)
	var shares := {left: 0.9, right: 1.45}
	for field: Control in shares:
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.size_flags_stretch_ratio = shares[field]
		field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(field)
		field.focus_entered.connect(_light.bind(row, caption, true))
		field.focus_exited.connect(_light.bind(row, caption, false))
	return row


func _light(row: PanelContainer, caption: Label, lit: bool) -> void:
	row.theme_type_variation = UiTheme.ROW_FOCUS if lit else UiTheme.ROW
	caption.modulate = UiTheme.SIGNAL if lit else Color.WHITE


## Brings the whole line of the control that got the focus into view. The
## list the tab stands in only looks after the control itself, which would
## leave the edge of the first and of the last line cut off.
func _show_line(line: Control) -> void:
	var node := get_parent()
	while node != null and not node is ScrollContainer:
		node = node.get_parent()
	if node != null:
		(node as ScrollContainer).ensure_control_visible.call_deferred(line)


## Up and down walk through the left column, which the settings screen ties
## to its tabs and its buttons, and through the right one beside it; left and
## right change between the two. Every side leads somewhere that is set
## here, so that the focus never jumps to what happens to lie in a direction.
func _link_focus() -> void:
	Ui.link_column(column)
	var lefts: Array[Control] = [keyboard_button]
	var rights: Array[Control] = [gamepad_button]
	for index in key_buttons.size():
		lefts.append(key_buttons[index])
		rights.append(pad_buttons[index])
	Ui.link_column(rights, false)
	for index in rights.size():
		Ui.link(lefts[index], SIDE_RIGHT, rights[index])
		Ui.link(rights[index], SIDE_LEFT, lefts[index])
	var first := rights[0]
	var last := rights[rights.size() - 1]
	Ui.link(first, SIDE_TOP, player)
	first.focus_previous = first.get_path_to(player)
	Ui.link(last, SIDE_BOTTOM, dead_zone)
	last.focus_next = last.get_path_to(dead_zone)
	Ui.close_sides(column)
	Ui.close_sides(rights)


func _show_everything() -> void:
	player.index = ControlScheme.SLOTS.find(slot)
	reset_all.text = RESET_ALL
	_reset_player_row.caption.text = "Keys, buttons and dead zone of %s" \
			% ControlScheme.slot_name(slot)
	_show_devices()
	_show_bindings()
	_show_settings()


func _show_devices() -> void:
	var keyboard := scheme.keyboard_of(slot)
	keyboard_button.show_text(_keyboard_text(keyboard))
	gamepad_button.show_text(_gamepad_text())
	# Bindings of a device the player does not have are there, but pale.
	var with_keys := keyboard != ControlScheme.NO_KEYBOARD
	var with_pad := scheme.gamepad_of(slot) != ControlScheme.NO_GAMEPAD
	for index in key_buttons.size():
		key_buttons[index].modulate.a = 1.0 if with_keys else 0.5
		pad_buttons[index].modulate.a = 1.0 if with_pad else 0.5


func _show_bindings() -> void:
	var rows := scheme.actions_of(slot)
	for index in mini(rows.size(), key_buttons.size()):
		var keys: String = rows[index]["keyboard"]
		key_buttons[index].show_text(keys if keys != "" else NOTHING)
		pad_buttons[index].show_text(rows[index]["gamepad"])


func _show_settings() -> void:
	var zone := scheme.stick_dead_zone(slot)
	dead_zone.set_value_no_signal(zone)
	_dead_zone_row.caption.text = "Stick dead zone  ·  %d %%" % roundi(zone * 100.0)
	rumble.set_pressed_no_signal(scheme.is_rumble_enabled())


func _keyboard_text(keyboard: int) -> String:
	if keyboard == ControlScheme.NO_KEYBOARD:
		return NO_KEYBOARD_TEXT
	return ControlScheme.KEYBOARD_NAMES[keyboard]


## What the player has for a gamepad: none because he wants none, the one he
## was given, or the one he chose.
func _gamepad_text() -> String:
	if not scheme.takes_gamepads(slot):
		return NO_GAMEPAD_TEXT
	var device := scheme.gamepad_of(slot)
	if device == ControlScheme.NO_GAMEPAD:
		return "%s: %s" % [AUTOMATIC,
				"none is plugged in" if scheme.gamepads().is_empty() else "none is free"]
	if scheme.has_chosen_gamepad(slot):
		return _gamepad_name(device)
	return "%s: %s" % [AUTOMATIC, _gamepad_name(device)]


## The name of a gamepad, with a number where two of that name are plugged
## in.
func _gamepad_name(device: int) -> String:
	var reported := scheme.gamepad_name(device)
	var alike := 0
	var number := 0
	for other in scheme.gamepads():
		if scheme.gamepad_name(other) == reported:
			alike += 1
			if other == device:
				number = alike
	return reported if alike < 2 else "%s (%d)" % [reported, number]


## What the scheme says about a device somebody else holds, for a line of a
## list of devices.
func _held_by(holder: String) -> String:
	if holder == "" or holder == slot:
		return ""
	return "  ·  %s has it" % ControlScheme.slot_name(holder)


func _radio(text: String, group: ButtonGroup, chosen: bool) -> CheckBox:
	var box := CheckBox.new()
	box.text = text
	box.button_group = group
	box.set_pressed_no_signal(chosen)
	return box


func _list_keyboards() -> void:
	var current := scheme.keyboard_of(slot)
	var group := ButtonGroup.new()
	var offered: Array[Control] = []
	var focused: Control
	for keyboard: int in [ControlScheme.NO_KEYBOARD, ControlScheme.FIRST_KEYBOARD,
			ControlScheme.SECOND_KEYBOARD]:
		var box := _radio(_keyboard_text(keyboard) + _held_by(scheme.slot_of_keyboard(keyboard)),
				group, keyboard == current)
		box.pressed.connect(choose_keyboard.bind(keyboard))
		offered.append(box)
		if keyboard == current:
			focused = box
	prompt.open("Keyboard of %s" % ControlScheme.slot_name(slot),
			"A layout is a set of keys. Each of the two can be held by one player; "
			+ "taking one from another player leaves him without.", CARD_HINT, offered, focused)


func _list_gamepads() -> void:
	var current := ControlScheme.ANY_GAMEPAD
	if not scheme.takes_gamepads(slot):
		current = ControlScheme.NO_GAMEPAD
	elif scheme.has_chosen_gamepad(slot):
		current = scheme.gamepad_of(slot)
	var devices: Array[int] = [ControlScheme.NO_GAMEPAD, ControlScheme.ANY_GAMEPAD]
	devices.append_array(scheme.gamepads())
	var group := ButtonGroup.new()
	var offered: Array[Control] = []
	var focused: Control
	for device in devices:
		var text := NO_GAMEPAD_TEXT
		if device == ControlScheme.ANY_GAMEPAD:
			text = "%s: the next one nobody holds" % AUTOMATIC
		elif device != ControlScheme.NO_GAMEPAD:
			text = _gamepad_name(device) + _held_by(scheme.slot_of_gamepad(device))
		var box := _radio(text, group, device == current)
		box.pressed.connect(choose_gamepad.bind(device))
		offered.append(box)
		if device == current:
			focused = box
	var sentence := "A gamepad can be held by one player; taking one from another player " \
			+ "leaves him the next that is free."
	if scheme.gamepads().is_empty():
		sentence = "No gamepad is plugged in."
	prompt.open("Gamepad of %s" % ControlScheme.slot_name(slot), sentence, CARD_HINT,
			offered, focused)


## What the card says while the tab waits for a key or a button.
func _question() -> String:
	var who := ControlScheme.slot_name(slot)
	if _asked_source == KEYBOARD:
		return "Press the key %s shall use for it." % who
	return "Press the button %s shall use for it on %s, or push a stick or a trigger." \
			% [who, _gamepad_name(scheme.gamepad_of(slot))]


## Why the player cannot be asked for a key or a button.
func _why_not(source: ControlScheme.Source) -> String:
	var who := ControlScheme.slot_name(slot)
	if source == KEYBOARD and scheme.keyboard_of(slot) == ControlScheme.NO_KEYBOARD:
		return "%s has no keyboard. Give him a layout in the line \"Plays with\" first." % who
	if source == GAMEPAD and not scheme.takes_gamepads(slot):
		return "%s plays without a gamepad. Give him one in the line \"Plays with\" first." % who
	if source == GAMEPAD and scheme.gamepad_of(slot) == ControlScheme.NO_GAMEPAD:
		return "%s has no gamepad plugged in. Its buttons can be changed once one is." % who
	return "That cannot be changed."


func _on_rebinding_finished(result: ControlScheme.BindResult) -> void:
	if not _asking:
		return
	_asking = false
	_wait_ended = true
	match result.outcome:
		ControlScheme.Outcome.IN_USE:
			_show_conflict(result)
		ControlScheme.Outcome.RESERVED:
			# That one is not his to give. The question stands.
			if scheme.start_rebinding(result.slot, result.action, _asked_source):
				_asking = true
				prompt.say("%s Press another one." % result.message, ASK_HINT)
			else:
				_close_card()
				_say(result.message)
		_:
			_close_card()
			_say(result.message)


## The key is in use: says so in the scheme's own sentence and offers to
## take it or to leave it.
func _show_conflict(result: ControlScheme.BindResult) -> void:
	_conflict = result
	var in_return := _given_in_return(result)
	var take := Ui.button("Swap" if in_return != "" else "Take it",
			answer_conflict.bind(true), UiTheme.SLIM)
	var leave := Ui.button("Leave it", answer_conflict.bind(false), UiTheme.SLIM)
	var offered: Array[Control] = [take, leave]
	var small_print := CARD_HINT
	if in_return != "":
		var holder := ControlScheme.action_name(result.other_action)
		if result.other_slot != result.slot:
			holder += " of " + (ControlScheme.slot_name(result.other_slot)
					if result.other_slot != "" else "the other keyboard layout")
		small_print = "Swap: %s gets %s in return.\n%s" % [holder, in_return, CARD_HINT]
	prompt.open(ControlScheme.action_name(result.action), result.message, small_print,
			offered, take)


## What the action that has the key would get for it, as text, or "" if it
## has another key and keeps that.
func _given_in_return(result: ControlScheme.BindResult) -> String:
	var is_key := ControlInput.is_key(result.input)
	var saved := scheme.to_dict()
	var tables: Array = saved["keyboards"] if is_key \
			else [saved["slots"][result.slot]["buttons"]]
	for table: Dictionary in tables:
		var inputs: Array = table[result.other_action]
		if inputs.has(result.input) and inputs.size() > 1:
			return ""
	var own := scheme.keys_of(result.slot, result.action) if is_key \
			else scheme.buttons_of(result.slot, result.action)
	return scheme.input_text(result.slot, own[0]) if not own.is_empty() else ""


func _on_devices_changed() -> void:
	_show_devices()
	_show_bindings()
	if _guard != Guard.KEY and _guard != Guard.NONE \
			and not scheme.gamepads().has(_guard_device):
		_guard = Guard.NONE
	if _asking and not _can_ask(_asked_source):
		scheme.cancel_rebinding()
		_say("The device to press it on is gone. %s" % NOTHING_CHANGED)
	elif _asking:
		# He may have been handed another gamepad to press it on.
		prompt.say(_question(), ASK_HINT)
	elif _devices == Devices.KEYBOARDS:
		_list_keyboards()
	elif _devices == Devices.GAMEPADS:
		_list_gamepads()


func _can_ask(source: ControlScheme.Source) -> bool:
	if source == KEYBOARD:
		return scheme.keyboard_of(slot) != ControlScheme.NO_KEYBOARD
	return scheme.gamepad_of(slot) != ControlScheme.NO_GAMEPAD


## A click beside the card.
func _on_prompt_dismissed() -> void:
	if _asking:
		give_up()
	else:
		_cancel_card()


## Leaves the card without a choice.
func _cancel_card() -> void:
	if _conflict != null:
		answer_conflict(false)
	elif prompt.is_open():
		_close_card()
		_say(NOTHING_CHANGED)


func _close_card() -> void:
	_conflict = null
	_devices = Devices.NONE
	prompt.close()
	if is_instance_valid(_return_focus):
		Ui.focus(_return_focus)


func _take_while_asking(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click != null:
		var buttons: Array[MouseButton] = [
				MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
		if click.pressed and buttons.has(click.button_index) \
				and Time.get_ticks_msec() - _asked_at >= click_grace_msec:
			give_up()
		return true
	if not (event is InputEventKey or event is InputEventJoypadButton
			or event is InputEventJoypadMotion):
		return false
	_wait_ended = false
	if _is_start(event):
		# Start gives up on whichever gamepad it is pressed, not only on the
		# player's own.
		scheme.cancel_rebinding()
	else:
		scheme.handle_event(event)
	if _wait_ended:
		_guard_tail_of(event)
	return true


func _take_while_choosing(event: InputEvent) -> bool:
	if not (event is InputEventKey or event is InputEventJoypadButton
			or event is InputEventJoypadMotion):
		return false
	if event.is_action_pressed(&"ui_cancel") or _is_start(event):
		_guard_tail_of(event)
		_cancel_card()
		return true
	for action in CARD_ACTIONS:
		if event.is_action(action):
			return false
	return true


func _is_start(event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	return button != null and button.pressed \
			and button.button_index == ControlScheme.MATCH_BUTTONS["match_pause"]


## Remembers the key, the button or the stick of an event, to keep what
## follows from it away from the interface until it has been let go.
func _guard_tail_of(event: InputEvent) -> void:
	_ended_at = Time.get_ticks_msec()
	_guard = Guard.NONE
	_guard_device = event.device
	if event is InputEventKey:
		_guard = Guard.KEY
		_guard_code = (event as InputEventKey).physical_keycode
	elif event is InputEventJoypadButton:
		_guard = Guard.BUTTON
		_guard_code = (event as InputEventJoypadButton).button_index
	elif event is InputEventJoypadMotion:
		_guard = Guard.AXIS
		_pushed = {(event as InputEventJoypadMotion).axis: true}


## True if the event follows from the input that ended a wait: a repeat of
## the key, its release, the stick on its way back, and with it the other
## axes of that gamepad, since a stick is seldom pushed along one alone. A
## key or a button that goes down anew was let go in between, and is an
## event like any other, unless the wait has only just ended (`settle_msec`).
func _is_guarded(event: InputEvent) -> bool:
	var settling := Time.get_ticks_msec() - _ended_at < settle_msec
	match _guard:
		Guard.KEY:
			var key := event as InputEventKey
			if key != null and key.physical_keycode == _guard_code:
				if key.pressed and (key.echo or settling):
					return true
				_guard = Guard.NONE
				return not key.pressed
		Guard.BUTTON:
			var button := event as InputEventJoypadButton
			if button != null and button.device == _guard_device \
					and button.button_index == _guard_code:
				if button.pressed and settling:
					return true
				_guard = Guard.NONE
				return not button.pressed
		Guard.AXIS:
			var motion := event as InputEventJoypadMotion
			if motion != null and motion.device == _guard_device:
				if absf(motion.axis_value) < ControlScheme.AXIS_AT_REST:
					_pushed.erase(motion.axis)
				else:
					_pushed[motion.axis] = true
				if _pushed.is_empty():
					_guard = Guard.NONE
				return true
	if not settling:
		return false
	if event is InputEventKey or event is InputEventJoypadButton:
		return event.is_pressed()
	return event is InputEventJoypadMotion


## Before the tab goes: the scheme must not go on waiting for a key nobody
## is asked for any more.
func _let_go() -> void:
	_guard = Guard.NONE
	_conflict = null
	_devices = Devices.NONE
	if _asking:
		_asking = false
		scheme.cancel_rebinding()


func _say_devices(holder_before: String) -> void:
	var said := "%s: %s." % [ControlScheme.slot_name(slot), scheme.device_text(slot)]
	if holder_before != "" and holder_before != slot:
		said += "  %s: %s." % [ControlScheme.slot_name(holder_before),
				scheme.device_text(holder_before)]
	_say(said)


## Says something to the player: in `message`, and in the small print at the
## bottom of the screen, which gets its own text back after a while.
func _say(text: String) -> void:
	message = text
	if not is_instance_valid(_hint):
		return
	_borrow_hint(text, UiTheme.CHALK)
	if is_inside_tree():
		_hint.modulate = UiTheme.SIGNAL
		create_tween().tween_property(_hint, ^"modulate", Color.WHITE, 0.8)
		_message_timer.start(MESSAGE_SECONDS)


## As long as the controls cannot be read or saved, the small print says so
## whenever the tab has nothing else to say.
func _show_problem() -> void:
	if not is_instance_valid(_hint) or not _message_timer.is_stopped() \
			or (is_inside_tree() and not is_visible_in_tree()):
		return
	_give_hint_back()
	if scheme.problem != "":
		_borrow_hint(scheme.problem, UiTheme.BRICK.lightened(0.3))


func _borrow_hint(text: String, colour: Color) -> void:
	if not _hint_borrowed:
		_hint_borrowed = true
		_hint_text = _hint.text
	_hint.text = text
	_hint.add_theme_color_override(&"font_color", colour)


func _give_hint_back() -> void:
	if not _hint_borrowed or not is_instance_valid(_hint):
		return
	_hint_borrowed = false
	_hint.text = _hint_text
	_hint.remove_theme_color_override(&"font_color")
	_hint.modulate = Color.WHITE


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_show_problem()
	else:
		_give_hint_back()
