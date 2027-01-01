# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The "Controls" tab of the settings and the controls help of the pause
## menu, as far as they can be tested without a window: what they show of a
## ControlScheme, what they change in it, and which input events the tab
## keeps to itself while it asks for a key.
##
## The tests run before there is a scene tree, so nothing here has the
## focus. What is checked instead is the answer the tab gives for each
## made-up event: kept, or passed on to the interface.

## The tests save here, never in the files of the game.
const CONTROLS_FILE := "user://test_controls_screen.json"
const SETTINGS_FILE := "user://test_controls_screen_settings.cfg"

const XBOX_GUID := "030000005e040000130b000011050000"
const PLAYSTATION_GUID := "030000004c050000e60c000011810000"
const OTHER_GUID := "03000000c82d00000161000000010000"

const KEYBOARD := ControlScheme.Source.KEYBOARD
const GAMEPAD := ControlScheme.Source.GAMEPAD
const NO_KEYBOARD := ControlScheme.NO_KEYBOARD
const FIRST_KEYBOARD := ControlScheme.FIRST_KEYBOARD
const SECOND_KEYBOARD := ControlScheme.SECOND_KEYBOARD
const NO_GAMEPAD := ControlScheme.NO_GAMEPAD
const ANY_GAMEPAD := ControlScheme.ANY_GAMEPAD
const SIDES: Array[Side] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]

var _controls_before: ControlScheme
var _settings_path_before := ""


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## A scheme as the game starts with, written into the input map, which saves
## to the file of the tests.
func _scheme() -> ControlScheme:
	_remove(CONTROLS_FILE)
	var scheme := ControlScheme.new()
	scheme.load_from(CONTROLS_FILE)
	ControlsTab.remembered_slot = "p1"
	return scheme


## The tab on its own, without the waits that are there for real hands.
func _tab(scheme: ControlScheme) -> ControlsTab:
	var tab := ControlsTab.new(scheme)
	tab.settle_msec = 0
	tab.click_grace_msec = 0
	return tab


## The settings with the tab in them, as the game fills it, open on it.
func _settings_screen(scheme: ControlScheme) -> SettingsScreen:
	_controls_before = Ui.controls
	_settings_path_before = Ui.settings.path
	Ui.controls = scheme
	Ui.settings.path = SETTINGS_FILE
	SettingsScreen.set_tab(SettingsScreen.CONTROLS, ControlsTab.fill)
	var screen := SettingsScreen.new()
	screen.settings = GameSettings.new()
	screen.settings.path = SETTINGS_FILE
	screen.ensure_built()
	Ui.show_tab(screen.tabs, SettingsScreen.tab_names().find(SettingsScreen.CONTROLS))
	var tab := _tab_of(screen)
	tab.settle_msec = 0
	tab.click_grace_msec = 0
	return screen


func _tab_of(screen: SettingsScreen) -> ControlsTab:
	var page := screen.pages[SettingsScreen.tab_names().find(SettingsScreen.CONTROLS)]
	return page.get_child(0) as ControlsTab


## Frees what a test made and puts back what it changed for everybody.
func _done(nodes: Array[Node]) -> void:
	for node in nodes:
		node.free()
	if _controls_before != null:
		Ui.controls = _controls_before
		Ui.settings.path = _settings_path_before
		SettingsScreen.set_tab(SettingsScreen.CONTROLS, Callable())
	_remove(CONTROLS_FILE)
	_remove(SETTINGS_FILE)
	ControlsTab.remembered_slot = "p1"
	ControlScheme.new().apply()


func _line(action: String) -> int:
	return ControlScheme.ACTIONS.find(action)


func _key(physical_keycode: Key) -> String:
	return ControlInput.key(physical_keycode)


## Everything the scheme holds, to see whether anything changed.
func _state(scheme: ControlScheme) -> String:
	return JSON.stringify(scheme.to_dict())


func _key_event(code: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	return event


func _button_event(device: int, index: JoyButton, pressed := true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = index
	event.pressed = pressed
	return event


func _axis_event(device: int, axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	return event


func _click(index := MOUSE_BUTTON_LEFT, pressed := true) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = pressed
	return event


## What a control of the card is called.
func _text(control: Control) -> String:
	return (control as Button).text


## The text of every label under a node.
func _labels(root: Node, found: PackedStringArray = []) -> PackedStringArray:
	if root is Label:
		found.append((root as Label).text)
	for child in root.get_children():
		_labels(child, found)
	return found


## What the help says in the line called `line` for the device in `column`.
func _cell(help: ControlsScreen, line: String, column: int) -> String:
	for row in help.table:
		if row[0] == line and column < row.size():
			return row[column]
	return "no such line"


func _file_state(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "none"
	return "%d %s" % [FileAccess.get_modified_time(path), FileAccess.get_md5(path)]


## The files the game keeps its controls and its settings in, which no test
## may write.
func _game_files_state() -> String:
	var script: GDScript = load("res://input/input_actions.gd")
	var controls: String = script.get_script_constant_map()["SAVE_PATH"]
	return "%s / %s" % [_file_state(controls), _file_state(GameSettings.new().path)]


func test_the_tab_lists_what_the_scheme_holds() -> void:
	var scheme := _scheme()
	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	var tab := _tab(scheme)
	check(tab.player.labels == PackedStringArray(["Player 1", "Player 2", "Player 3", "Player 4"])
			and tab.player.index == 0, "the four players can be chosen, and the first is shown")
	check(tab.key_buttons.size() == ControlScheme.ACTIONS.size()
			and tab.pad_buttons.size() == ControlScheme.ACTIONS.size(),
			"every action has a line with its keys and its buttons")
	var captions := _labels(tab)
	for slot in ControlScheme.SLOTS:
		tab.show_slot(slot)
		var rows := scheme.actions_of(slot)
		var wrong := PackedStringArray()
		for i in rows.size():
			var keys: String = rows[i]["keyboard"]
			if tab.key_buttons[i].text != (keys if keys != "" else ControlsTab.NOTHING) \
					or tab.pad_buttons[i].text != rows[i]["gamepad"] \
					or not captions.has(rows[i]["name"]):
				wrong.append(rows[i]["name"])
		check(wrong.is_empty(), "the lines of %s say what the scheme says (%s)"
				% [slot, ", ".join(wrong)])
		check(tab.slot == slot and tab.player.index == ControlScheme.SLOTS.find(slot)
				and is_equal_approx(tab.dead_zone.value, scheme.stick_dead_zone(slot)),
				"with the dead zone of %s" % slot)
	tab.show_slot("p1")
	check(tab.key_buttons[_line("pass")].text == "J"
			and tab.pad_buttons[_line("pass")].text == "A button",
			"pass of player 1 is J and the A button of his gamepad")
	check(tab.keyboard_button.text == ControlScheme.KEYBOARD_NAMES[FIRST_KEYBOARD]
			and tab.gamepad_button.text == "Automatic: Xbox Wireless Controller",
			"he plays with the first layout and the gamepad he was handed (%s)"
			% tab.gamepad_button.text)
	check(tab.rumble.button_pressed == scheme.is_rumble_enabled(), "the rumble is as it is")
	tab.show_slot("p3")
	check(tab.keyboard_button.text == ControlsTab.NO_KEYBOARD_TEXT
			and tab.key_buttons[0].text == ControlsTab.NOTHING
			and tab.gamepad_button.text == "Automatic: none is free",
			"player 3 has no keyboard and waits for a gamepad (%s)" % tab.gamepad_button.text)
	tab.show_slot("p9")
	check(tab.slot == "p3", "a player there is not is not shown")

	tab.show_slot("p1")
	tab.player.step(1)
	check(tab.slot == "p2" and tab.key_buttons[_line("pass")].text == "Num 1",
			"the chooser at the top changes the player")
	var again := _tab(scheme)
	check(again.slot == "p2", "and the tab comes back with the player it showed last")
	# A slider that is not in the scene tree does not say that it was moved.
	tab.dead_zone.value_changed.emit(0.4)
	var row := tab.dead_zone.get_parent().get_parent() as UiRow
	check(is_equal_approx(scheme.stick_dead_zone("p2"), 0.4)
			and is_equal_approx(tab.dead_zone.value, 0.4)
			and is_equal_approx(scheme.stick_dead_zone("p1"), ControlScheme.DEFAULT_DEAD_ZONE)
			and row.caption.text.contains("40 %"),
			"the slider sets the dead zone of that player alone (%s)" % row.caption.text)
	check(is_equal_approx(tab.dead_zone.min_value, ControlScheme.MIN_DEAD_ZONE)
			and is_equal_approx(tab.dead_zone.max_value, ControlScheme.MAX_DEAD_ZONE),
			"within what the scheme allows")
	tab.rumble.button_pressed = false
	check(not scheme.is_rumble_enabled(), "the switch sets the rumble")
	_done([tab, again])


func test_choosing_a_line_asks_for_a_key_and_the_next_key_is_it() -> void:
	var scheme := _scheme()
	var tab := _tab(scheme)
	var line := _line("pass")
	tab.key_buttons[line].pressed.emit()
	check(tab.is_asking() and tab.is_busy() and scheme.is_rebinding()
			and scheme.rebinding_slot() == "p1" and scheme.rebinding_action() == "pass",
			"choosing the key of a line asks player 1 for pass")
	check(tab.prompt.is_open() and tab.prompt.title.text == "Pass"
			and tab.prompt.text.text.contains("Press the key")
			and tab.prompt.note.text.contains("Escape") and tab.prompt.choices.is_empty(),
			"the card says so and how to give up (%s)" % tab.prompt.text.text)
	check(tab.take_event(_key_event(KEY_P)), "the next key is for the tab")
	check(not tab.is_asking() and not scheme.is_rebinding() and not tab.prompt.is_open(),
			"it ends the wait")
	var wanted: Array[String] = [_key(KEY_P)]
	check(tab.key_buttons[line].text == "P" and scheme.keys_of("p1", "pass") == wanted,
			"and shows in the line (%s)" % tab.key_buttons[line].text)
	check(tab.message == "Pass is now P.", "the tab says what was taken (%s)" % tab.message)
	check(_key_event(KEY_P).is_action("p1_pass") and not _key_event(KEY_J).is_action("p1_pass"),
			"the match plays with it")
	check(FileAccess.get_file_as_string(CONTROLS_FILE).contains(_key(KEY_P)),
			"and it is saved where the scheme saves")

	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	tab.pad_buttons[line].pressed.emit()
	check(tab.is_asking() and tab.prompt.text.text.contains("Xbox Wireless Controller"),
			"choosing the button of a line names the gamepad to press it on")
	check(tab.take_event(_key_event(KEY_Q)) and tab.is_asking()
			and scheme.keys_of("p1", "pass") == wanted,
			"a key is no answer to that, and goes nowhere")
	check(tab.take_event(_button_event(72, JOY_BUTTON_LEFT_STICK)) and tab.is_asking(),
			"nor is a button of another gamepad")
	check(tab.take_event(_button_event(71, JOY_BUTTON_LEFT_STICK)) and not tab.is_asking(),
			"a button of his own is")
	wanted = [ControlInput.button(JOY_BUTTON_LEFT_STICK)]
	check(scheme.buttons_of("p1", "pass") == wanted
			and tab.pad_buttons[line].text == scheme.actions_of("p1")[line]["gamepad"]
			and tab.pad_buttons[line].text != "A button",
			"and shows in the line (%s)" % tab.pad_buttons[line].text)
	tab.pad_buttons[_line("sprint")].pressed.emit()
	check(tab.take_event(_axis_event(71, JOY_AXIS_TRIGGER_LEFT, 0.1)) and tab.is_asking(),
			"a trigger that is hardly touched is no answer")
	check(tab.take_event(_axis_event(71, JOY_AXIS_TRIGGER_LEFT, 0.9)) and not tab.is_asking(),
			"one that is pulled is")
	wanted = [ControlInput.axis(JOY_AXIS_TRIGGER_LEFT, true)]
	check(scheme.buttons_of("p1", "sprint") == wanted, "and is sprint now (%s)" % tab.message)
	_done([tab])


func test_a_key_in_use_is_shown_and_can_be_swapped_or_left() -> void:
	var scheme := _scheme()
	var tab := _tab(scheme)
	var sprint := _line("sprint")
	var shoot := _line("shoot")
	var before := _state(scheme)
	var sentence := ControlScheme.new().bind("p1", "sprint", _key(KEY_K)).message
	tab.ask("sprint", KEYBOARD)
	check(tab.take_event(_key_event(KEY_K)) and not tab.is_asking() and tab.prompt.is_open(),
			"a key that another action has ends the wait with a question")
	check(tab.prompt.text.text == sentence and sentence.contains("already used for Shoot"),
			"in the scheme's own sentence (%s)" % tab.prompt.text.text)
	check(tab.prompt.choices.size() == 2 and _text(tab.prompt.choices[0]) == "Swap"
			and _text(tab.prompt.choices[1]) == "Leave it", "it offers to swap or to leave it")
	check(tab.prompt.note.text.contains("gets L in return"),
			"and says what shoot would get (%s)" % tab.prompt.note.text)
	var reached := Ui.reachable(tab.prompt.choices[0])
	check(reached.size() == 2 and reached.has(tab.prompt.choices[1]),
			"the focus can go from one to the other and nowhere else")
	check(_state(scheme) == before, "nothing has changed yet")
	(tab.prompt.choices[1] as Button).pressed.emit()
	check(not tab.prompt.is_open() and not tab.is_busy() and _state(scheme) == before
			and tab.message == ControlsTab.NOTHING_CHANGED, "leaving it changes nothing")
	check(tab.key_buttons[sprint].text == "L or Shift", "the line is as it was")

	tab.ask("sprint", KEYBOARD)
	tab.take_event(_key_event(KEY_K))
	(tab.prompt.choices[0] as Button).pressed.emit()
	check(not tab.prompt.is_open() and tab.key_buttons[sprint].text == "K"
			and tab.key_buttons[shoot].text == "L",
			"swapping gives sprint the key and shoot the one sprint had")
	check(tab.message.contains("Sprint is now K") and tab.message.contains("is now L"),
			"and the tab says so (%s)" % tab.message)

	scheme.reset_all()
	tab.ask("pass", KEYBOARD)
	tab.take_event(_key_event(KEY_SHIFT))
	check(tab.prompt.is_open() and _text(tab.prompt.choices[0]) == "Take it",
			"where the other action keeps a key, there is nothing to give it")
	tab.answer_conflict(true)
	check(tab.key_buttons[_line("pass")].text == "Shift" and tab.key_buttons[sprint].text == "L",
			"taking it leaves sprint its other key")

	scheme.reset_all()
	before = _state(scheme)
	tab.ask("pass", KEYBOARD)
	tab.take_event(_key_event(KEY_UP))
	check(tab.prompt.is_open() and tab.prompt.text.text.contains("Player 2")
			and tab.prompt.note.text.contains("Player 2"),
			"a key of the other layout is named with its player (%s)" % tab.prompt.text.text)
	check(tab.take_event(_key_event(KEY_ESCAPE)) and not tab.prompt.is_open()
			and _state(scheme) == before, "Escape leaves it")

	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	tab.ask("pass", GAMEPAD)
	tab.take_event(_button_event(71, JOY_BUTTON_B))
	check(tab.prompt.is_open() and tab.prompt.text.text.contains("B button"),
			"a button in use is asked about as well (%s)" % tab.prompt.text.text)
	tab.answer_conflict(true)
	check(tab.pad_buttons[_line("pass")].text == "B button"
			and tab.pad_buttons[shoot].text == "X button", "and can be taken")

	tab.ask("pass", KEYBOARD)
	check(tab.take_event(_key_event(KEY_F1)) and tab.is_asking() and scheme.is_rebinding()
			and tab.prompt.text.text.contains("cannot be used"),
			"a key that is kept for the game is refused, and the question stands (%s)"
			% tab.prompt.text.text)
	check(tab.take_event(_key_event(KEY_P)) and not tab.is_asking()
			and tab.key_buttons[_line("pass")].text == "P", "until another key answers it")
	_done([tab])


func test_the_key_that_answers_goes_no_further() -> void:
	var scheme := _scheme()
	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	var tab := _tab(scheme)
	check(not tab.take_event(_key_event(KEY_DOWN)) and not tab.take_event(_key_event(KEY_ENTER))
			and not tab.take_event(_key_event(KEY_ESCAPE))
			and not tab.take_event(_button_event(71, JOY_BUTTON_A)),
			"while nothing is asked, the tab keeps no key to itself")

	tab.ask("pass", KEYBOARD)
	check(tab.take_event(_key_event(KEY_TAB)) and not tab.is_asking()
			and tab.key_buttons[_line("pass")].text == "Tab",
			"a key that walks the focus is taken, and kept from the interface")
	check(tab.take_event(_key_event(KEY_TAB, true, true)), "so are its repeats while it is held")
	check(tab.take_event(_key_event(KEY_TAB, false)), "and its release")
	check(not tab.take_event(_key_event(KEY_TAB)), "pressed again, it is a key like any other")
	tab.ask("shoot", KEYBOARD)
	check(tab.take_event(_key_event(KEY_ENTER)) and tab.take_event(_key_event(KEY_ENTER, false))
			and not tab.is_busy() and tab.key_buttons[_line("shoot")].text == "Enter",
			"the key that presses buttons is taken and presses nothing")

	tab.ask("sprint", GAMEPAD)
	var kept := 0
	var events: Array[InputEvent] = [_key_event(KEY_DOWN), _key_event(KEY_DOWN, false),
			_key_event(KEY_PAGEDOWN), _key_event(KEY_ENTER), _button_event(72, JOY_BUTTON_A),
			_button_event(71, JOY_BUTTON_B, false), _axis_event(72, JOY_AXIS_LEFT_Y, 1.0),
			_click(MOUSE_BUTTON_WHEEL_DOWN)]
	for event in events:
		kept += int(tab.take_event(event))
	check(kept == events.size() and tab.is_asking(),
			"while it waits, every key, button, stick and wheel stops at the tab (%d of %d)"
			% [kept, events.size()])
	check(not tab.take_event(InputEventMouseMotion.new()), "the mouse may move")
	var before := _state(scheme)
	check(tab.take_event(_key_event(KEY_ESCAPE)) and not tab.is_busy()
			and _state(scheme) == before and tab.message == ControlsTab.NOTHING_CHANGED,
			"Escape gives up and changes nothing")
	check(tab.take_event(_key_event(KEY_ESCAPE, false)), "its release is kept too")
	check(not tab.take_event(_key_event(KEY_ESCAPE)),
			"pressed again, Escape leaves the screen as it always does")
	tab.ask("pass", KEYBOARD)
	check(tab.take_event(_button_event(79, JOY_BUTTON_START)) and not tab.is_busy()
			and tab.take_event(_button_event(79, JOY_BUTTON_START, false))
			and _state(scheme) == before, "Start gives up, on any gamepad")

	tab.click_grace_msec = 1000000
	tab.ask("pass", KEYBOARD)
	check(tab.take_event(_click()) and tab.is_asking(),
			"the second click of a double click on the line is kept and gives nothing up")
	tab.click_grace_msec = 0
	check(tab.take_event(_click()) and not tab.is_busy() and _state(scheme) == before,
			"a click after that gives up")

	tab.ask("pass", GAMEPAD)
	check(tab.take_event(_axis_event(71, JOY_AXIS_RIGHT_X, 1.0)) and not tab.is_asking(),
			"a stick answers")
	check(tab.take_event(_axis_event(71, JOY_AXIS_RIGHT_Y, 0.7))
			and tab.take_event(_axis_event(71, JOY_AXIS_RIGHT_X, 0.5)),
			"while it is still pushed, neither of its axes gets through")
	check(not tab.take_event(_axis_event(72, JOY_AXIS_LEFT_Y, 1.0)),
			"the stick of another gamepad does")
	check(tab.take_event(_axis_event(71, JOY_AXIS_RIGHT_X, 0.0))
			and tab.take_event(_axis_event(71, JOY_AXIS_RIGHT_Y, 0.1)), "until it is at rest")
	check(not tab.take_event(_axis_event(71, JOY_AXIS_LEFT_Y, 1.0)),
			"after that it walks the focus again")
	tab.ask("pass", GAMEPAD)
	check(tab.take_event(_button_event(71, JOY_BUTTON_A)) and not tab.is_busy()
			and tab.take_event(_button_event(71, JOY_BUTTON_A, false)),
			"the button that presses buttons is taken, and its release presses nothing")
	check(not tab.take_event(_button_event(71, JOY_BUTTON_A)), "pressed again, it does")

	tab.settle_msec = 1000000
	tab.ask("pass", KEYBOARD)
	tab.take_event(_key_event(KEY_P))
	check(tab.take_event(_key_event(KEY_DOWN)) and tab.take_event(_button_event(71, JOY_BUTTON_B))
			and tab.take_event(_axis_event(71, JOY_AXIS_LEFT_Y, 1.0)),
			"for a moment after the answer, nothing else that goes down gets through")
	tab.settle_msec = 0
	check(not tab.take_event(_key_event(KEY_DOWN))
			and not tab.take_event(_button_event(71, JOY_BUTTON_B)), "then it does")

	scheme.reset_all()
	before = _state(scheme)
	tab.ask("sprint", KEYBOARD)
	tab.take_event(_key_event(KEY_SPACE))
	check(tab.prompt.is_open() and tab.prompt.choices.size() == 2,
			"Space is in use, and it is also a key that presses buttons")
	check(tab.take_event(_key_event(KEY_SPACE, true, true))
			and tab.take_event(_key_event(KEY_SPACE, false)) and tab.prompt.is_open()
			and _state(scheme) == before, "the key that raised the question does not answer it")
	check(not tab.take_event(_key_event(KEY_DOWN)) and not tab.take_event(_key_event(KEY_ENTER))
			and not tab.take_event(_button_event(71, JOY_BUTTON_A))
			and not tab.take_event(_button_event(71, JOY_BUTTON_DPAD_DOWN)),
			"what moves the focus and presses a button gets through to the card")
	check(tab.take_event(_key_event(KEY_X)) and tab.take_event(_key_event(KEY_PAGEDOWN))
			and tab.take_event(_button_event(71, JOY_BUTTON_RIGHT_SHOULDER)),
			"every other key and button stops at it")
	check(tab.take_event(_button_event(71, JOY_BUTTON_B)) and not tab.is_busy()
			and tab.take_event(_button_event(71, JOY_BUTTON_B, false))
			and _state(scheme) == before, "B leaves the card and goes no further")
	tab.ask("sprint", KEYBOARD)
	tab.take_event(_key_event(KEY_SPACE))
	check(tab.take_event(_button_event(79, JOY_BUTTON_START)) and not tab.is_busy(),
			"so does Start")
	tab.open_keyboards()
	check(tab.take_event(_key_event(KEY_X)) and not tab.take_event(_key_event(KEY_UP))
			and tab.take_event(_key_event(KEY_ESCAPE)) and not tab.is_busy(),
			"a list of devices keeps the keys in the same way")
	_done([tab])


func test_devices_can_be_changed_and_what_is_not_possible_is_refused_with_a_reason() -> void:
	var scheme := _scheme()
	var tab := _tab(scheme)
	var line := _line("pass")
	tab.keyboard_button.pressed.emit()
	var choices := tab.prompt.choices
	check(tab.prompt.is_open() and choices.size() == 3
			and _text(choices[0]) == ControlsTab.NO_KEYBOARD_TEXT
			and _text(choices[1]) == ControlScheme.KEYBOARD_NAMES[FIRST_KEYBOARD],
			"the keyboard of a player is none or one of the two layouts")
	check(_text(choices[2]).begins_with(ControlScheme.KEYBOARD_NAMES[SECOND_KEYBOARD])
			and _text(choices[2]).contains("Player 2 has it")
			and not _text(choices[1]).contains("has it"),
			"a layout somebody else holds says so (%s)" % _text(choices[2]))
	check((choices[1] as CheckBox).button_pressed and not (choices[2] as CheckBox).button_pressed,
			"the one he holds is marked")
	check(Ui.reachable(choices[0]).size() == 3, "the focus walks the list and stays in it")
	(choices[2] as CheckBox).pressed.emit()
	check(not tab.is_busy() and scheme.keyboard_of("p1") == SECOND_KEYBOARD
			and scheme.keyboard_of("p2") == NO_KEYBOARD,
			"choosing it takes it from him, as the scheme does it")
	check(tab.keyboard_button.text == ControlScheme.KEYBOARD_NAMES[SECOND_KEYBOARD]
			and tab.key_buttons[line].text == "Num 1", "the lines show the keys of that layout")
	check(tab.message.contains("Player 1") and tab.message.contains("Player 2"),
			"and the tab says who plays with what now (%s)" % tab.message)
	check(not tab.choose_keyboard(7) and tab.message.contains("no such")
			and scheme.keyboard_of("p1") == SECOND_KEYBOARD,
			"a layout there is not is refused with a reason (%s)" % tab.message)
	check(tab.choose_keyboard(NO_KEYBOARD) and tab.keyboard_button.text == "No keyboard"
			and tab.key_buttons[line].text == ControlsTab.NOTHING
			and tab.key_buttons[line].modulate.a < 1.0, "a player can do without a keyboard")
	tab.key_buttons[line].pressed.emit()
	check(not tab.is_busy() and not scheme.is_rebinding()
			and tab.message.contains("has no keyboard"),
			"then no key can be asked for, and the tab says why (%s)" % tab.message)

	check(not tab.ask("pass", GAMEPAD) and not scheme.is_rebinding()
			and tab.message.contains("no gamepad plugged in"),
			"nor a button without a gamepad (%s)" % tab.message)
	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	scheme.gamepad_connected(72, "PS5 Controller", PLAYSTATION_GUID)
	check(scheme.gamepad_of("p1") == 71 and scheme.gamepad_of("p2") == 72,
			"two gamepads go to the first two players")
	tab.gamepad_button.pressed.emit()
	choices = tab.prompt.choices
	check(choices.size() == 4 and _text(choices[0]) == ControlsTab.NO_GAMEPAD_TEXT
			and _text(choices[1]).begins_with(ControlsTab.AUTOMATIC)
			and _text(choices[2]) == "Xbox Wireless Controller",
			"the gamepad of a player is none, automatic or one that is plugged in, by name")
	check(_text(choices[3]).begins_with("PS5 Controller")
			and _text(choices[3]).contains("Player 2 has it"),
			"one somebody else holds says so (%s)" % _text(choices[3]))
	check((choices[1] as CheckBox).button_pressed, "automatic is marked")
	(choices[3] as CheckBox).pressed.emit()
	check(not tab.is_busy() and scheme.gamepad_of("p1") == 72 and scheme.has_chosen_gamepad("p1")
			and scheme.gamepad_of("p2") != 72, "choosing it takes it from him")
	check(tab.gamepad_button.text == "PS5 Controller"
			and tab.pad_buttons[line].text == scheme.actions_of("p1")[line]["gamepad"]
			and tab.pad_buttons[line].text != "A button",
			"the lines name the buttons as that gamepad does (%s)" % tab.pad_buttons[line].text)
	check(tab.message.contains("Player 1") and tab.message.contains("Player 2"),
			"and the tab says who plays with what now (%s)" % tab.message)
	check(not tab.choose_gamepad(99) and tab.message.contains("not plugged in")
			and scheme.gamepad_of("p1") == 72,
			"a gamepad that is not plugged in is refused with a reason (%s)" % tab.message)
	tab.open_gamepads()
	scheme.gamepad_disconnected(71)
	check(tab.prompt.is_open() and tab.prompt.choices.size() == 3,
			"a gamepad that is pulled out leaves the list while it is open")
	check(not tab.choose_gamepad(71) and tab.prompt.is_open(), "and cannot be chosen any more")
	check(tab.choose_gamepad(NO_GAMEPAD) and not tab.is_busy()
			and tab.gamepad_button.text == ControlsTab.NO_GAMEPAD_TEXT
			and not scheme.takes_gamepads("p1"), "a player can do without a gamepad")
	check(not tab.ask("pass", GAMEPAD) and tab.message.contains("without a gamepad"),
			"then no button can be asked for, and the tab says why (%s)" % tab.message)
	check(tab.choose_gamepad(ANY_GAMEPAD) and scheme.takes_gamepads("p1")
			and tab.gamepad_button.text.begins_with(ControlsTab.AUTOMATIC),
			"or take the next one that is free (%s)" % tab.gamepad_button.text)
	scheme.gamepad_connected(73, "PS5 Controller", PLAYSTATION_GUID)
	tab.open_gamepads()
	var names := PackedStringArray()
	for choice in tab.prompt.choices:
		names.append(_text(choice).get_slice("  ", 0))
	check(names.has("PS5 Controller (1)") and names.has("PS5 Controller (2)"),
			"two gamepads of one name are told apart (%s)" % ", ".join(names))
	tab.take_event(_key_event(KEY_ESCAPE))

	tab.choose_keyboard(FIRST_KEYBOARD)
	var before := _state(scheme)
	tab.ask("pass", KEYBOARD)
	check(not tab.choose_keyboard(SECOND_KEYBOARD) and not tab.choose_gamepad(NO_GAMEPAD)
			and tab.is_asking() and _state(scheme) == before,
			"while a key is asked for, the devices stay as they are")
	tab.show_slot("p2")
	tab.restore_player()
	tab.restore_everything()
	check(tab.slot == "p1" and tab.is_asking() and _state(scheme) == before,
			"and so does everything else")
	tab.give_up()
	check(not tab.is_busy() and not scheme.is_rebinding(), "until the wait is given up")
	_done([tab])


func test_defaults_for_a_player_and_for_everything() -> void:
	var scheme := _scheme()
	var fresh := _state(scheme)
	var tab := _tab(scheme)
	var line := _line("pass")
	scheme.bind("p1", "pass", _key(KEY_P))
	scheme.bind("p2", "pass", _key(KEY_O))
	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	scheme.bind("p1", "pass", ControlInput.button(JOY_BUTTON_LEFT_STICK))
	scheme.set_stick_dead_zone("p1", 0.5)
	scheme.set_stick_dead_zone("p2", 0.45)
	scheme.set_rumble_enabled(false)
	scheme.gamepad_disconnected(71)
	check(tab.key_buttons[line].text == "P", "the tab shows what was changed")
	tab.reset_player.pressed.emit()
	var j: Array[String] = [_key(KEY_J)]
	var o: Array[String] = [_key(KEY_O)]
	var a: Array[String] = [ControlInput.button(JOY_BUTTON_A)]
	check(scheme.keys_of("p1", "pass") == j and scheme.buttons_of("p1", "pass") == a
			and is_equal_approx(scheme.stick_dead_zone("p1"), ControlScheme.DEFAULT_DEAD_ZONE),
			"Defaults for this player: his keys, buttons and dead zone are as at the start")
	check(scheme.keys_of("p2", "pass") == o and is_equal_approx(scheme.stick_dead_zone("p2"), 0.45)
			and not scheme.is_rumble_enabled(), "the other player and the rumble are left alone")
	check(tab.key_buttons[line].text == "J"
			and is_equal_approx(tab.dead_zone.value, ControlScheme.DEFAULT_DEAD_ZONE)
			and tab.message.contains("Player 1"), "the tab shows and says it (%s)" % tab.message)

	scheme.set_keyboard("p3", SECOND_KEYBOARD)
	tab.reset_all.pressed.emit()
	check(tab.reset_all.text == ControlsTab.RESET_ALL_SURE and scheme.keys_of("p3", "pass") == o,
			"Defaults for everything asks once more first")
	tab.reset_all.focus_exited.emit()
	check(tab.reset_all.text == ControlsTab.RESET_ALL, "going away takes the question back")
	tab.reset_all.pressed.emit()
	check(_state(scheme) != fresh, "so the next press only asks again")
	tab.reset_all.pressed.emit()
	check(_state(scheme) == fresh and tab.reset_all.text == ControlsTab.RESET_ALL,
			"the second press makes everything as at the start")
	check(tab.rumble.button_pressed and scheme.keyboard_of("p2") == SECOND_KEYBOARD
			and tab.message.contains("all players"),
			"keys, devices and rumble, and the tab says it (%s)" % tab.message)
	_done([tab])


func test_the_tab_follows_what_happens_meanwhile() -> void:
	var scheme := _scheme()
	var tab := _tab(scheme)
	var line := _line("pass")
	check(tab.gamepad_button.text == "Automatic: none is plugged in"
			and tab.pad_buttons[line].modulate.a < 1.0
			and is_equal_approx(tab.key_buttons[line].modulate.a, 1.0),
			"without a gamepad its buttons are there, but pale (%s)" % tab.gamepad_button.text)
	var neutral := tab.pad_buttons[line].text
	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	check(tab.gamepad_button.text == "Automatic: Xbox Wireless Controller"
			and tab.pad_buttons[line].text == "A button" and neutral != "A button"
			and is_equal_approx(tab.pad_buttons[line].modulate.a, 1.0),
			"a gamepad that is plugged in shows at once, with its own names for the buttons")
	tab.show_slot("p2")
	check(tab.gamepad_button.text == "Automatic: none is free", "player 2 has none yet")
	scheme.gamepad_connected(72, "PS5 Controller", PLAYSTATION_GUID)
	check(tab.gamepad_button.text == "Automatic: PS5 Controller", "the second one is his")
	scheme.gamepad_disconnected(72)
	check(tab.gamepad_button.text == "Automatic: none is free", "until it is pulled out")
	tab.show_slot("p1")
	scheme.gamepad_disconnected(71)
	check(tab.gamepad_button.text == "Automatic: none is plugged in"
			and tab.pad_buttons[line].text == neutral and tab.pad_buttons[line].modulate.a < 1.0,
			"and with the last one gone, the tab is as before")

	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	check(tab.ask("pass", GAMEPAD), "a button can be asked for now")
	scheme.gamepad_disconnected(71)
	check(not tab.is_busy() and not scheme.is_rebinding() and tab.message.contains("is gone"),
			"a gamepad that is pulled out while it is asked ends the wait (%s)" % tab.message)
	tab.open_gamepads()
	var offered := tab.prompt.choices.size()
	scheme.gamepad_connected(73, "Some Gamepad", OTHER_GUID)
	check(tab.prompt.is_open() and tab.prompt.choices.size() == offered + 1
			and _text(tab.prompt.choices[offered]).begins_with("Some Gamepad"),
			"one that is plugged in while the list is open joins it")
	tab.take_event(_key_event(KEY_ESCAPE))

	scheme.bind("p1", "pass", _key(KEY_P))
	check(tab.key_buttons[line].text == "P", "a key that is bound elsewhere shows in its line")
	scheme.set_stick_dead_zone("p1", 0.5)
	scheme.set_rumble_enabled(false)
	check(is_equal_approx(tab.dead_zone.value, 0.5) and not tab.rumble.button_pressed,
			"so do the dead zone and the rumble")
	scheme.set_keyboard("p1", NO_KEYBOARD)
	check(tab.keyboard_button.text == ControlsTab.NO_KEYBOARD_TEXT
			and tab.key_buttons[line].text == ControlsTab.NOTHING, "and a keyboard that is taken")
	scheme.set_keyboard("p1", FIRST_KEYBOARD)
	tab.ask("pass", KEYBOARD)
	scheme.set_keyboard("p1", NO_KEYBOARD)
	check(not tab.is_busy() and not scheme.is_rebinding(), "which ends a wait for a key")

	scheme.set_keyboard("p1", FIRST_KEYBOARD)
	tab.ask("pass", KEYBOARD)
	check(scheme.is_rebinding(), "the scheme waits for the tab")
	tab.free()
	check(not scheme.is_rebinding(), "and stops waiting when the tab goes")
	_done([])


func test_every_control_can_be_reached_by_keyboard() -> void:
	var scheme := _scheme()
	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	var screen := _settings_screen(scheme)
	var tab := _tab_of(screen)
	check(tab != null and tab.scheme == scheme and screen.first_focus() == tab.player,
			"the settings fill the tab as every tab is filled, and the focus starts in it")
	check(tab.prompt.get_parent() == screen and not tab.prompt.visible,
			"its card lies over the whole screen once it opens, so no click gets past it")
	var reached := Ui.reachable(screen.first_focus())
	var missed := PackedStringArray()
	for control in Ui.focusable(screen):
		if not reached.has(control):
			missed.append(control.get_class())
	check(missed.is_empty(), "every control of the screen can be got to with the keys (%s)"
			% ", ".join(missed))
	var own: Array[Control] = [tab.player, tab.keyboard_button, tab.gamepad_button,
			tab.dead_zone, tab.reset_player, tab.rumble, tab.reset_all]
	own.append_array(tab.key_buttons)
	own.append_array(tab.pad_buttons)
	var problems := PackedStringArray()
	for control in own:
		if control.focus_mode != Control.FOCUS_ALL or not reached.has(control):
			problems.append("%s cannot be reached" % control)
		for side in SIDES:
			if control.get_focus_neighbor(side).is_empty():
				problems.append("a side of %s leads nowhere" % control)
	check(problems.is_empty(), "among them each of the %d of the tab, and every side of each "
			% own.size() + "is set (%s)" % ", ".join(problems))

	var down: Array[Control] = [tab.player, tab.keyboard_button]
	down.append_array(tab.key_buttons)
	down.append_array([tab.dead_zone, tab.reset_player, tab.rumble, tab.reset_all, screen.leave])
	var walked: Array[Control] = []
	var at: Control = screen.tabs.get_tab_bar()
	for step in down.size():
		at = at.get_node(at.get_focus_neighbor(SIDE_BOTTOM))
		walked.append(at)
	check(walked == down, "Down goes from the tabs through every line to the buttons below")
	var beside := 0
	var below := 0
	var right: Array[Control] = [tab.gamepad_button]
	right.append_array(tab.pad_buttons)
	var left: Array[Control] = [tab.keyboard_button]
	left.append_array(tab.key_buttons)
	for i in right.size():
		beside += int(left[i].get_node(left[i].get_focus_neighbor(SIDE_RIGHT)) == right[i]
				and right[i].get_node(right[i].get_focus_neighbor(SIDE_LEFT)) == left[i])
		var next: Control = right[i + 1] if i + 1 < right.size() else tab.dead_zone
		below += int(right[i].get_node(right[i].get_focus_neighbor(SIDE_BOTTOM)) == next)
	check(beside == right.size() and below == right.size(),
			"Right goes to the gamepad's side of a line, Left back, and Down along it")
	check(tab.gamepad_button.get_node(tab.gamepad_button.get_focus_neighbor(SIDE_TOP))
			== tab.player, "Up from the top of that side goes to the player")

	tab.show_slot("p3")
	tab.key_buttons[0].pressed.emit()
	check(tab.message != "" and screen.hint.text == tab.message,
			"what the tab has to say stands in the small print of the screen (%s)"
			% screen.hint.text)
	tab.show_slot("p1")
	tab.open_gamepads()
	var listed := Ui.reachable(tab.prompt.choices[0])
	var outside := 0
	for control in listed:
		outside += int(not tab.prompt.choices.has(control))
	check(listed.size() == tab.prompt.choices.size() and outside == 0,
			"in a list of devices the keys reach every entry and nothing behind it")
	_done([screen])


func test_the_pause_help_shows_changed_bindings() -> void:
	var scheme := _scheme()
	var help := ControlsScreen.new()
	help.scheme = scheme
	help.ensure_built()
	check(help.table[0] == PackedStringArray(["", "Player 1, keyboard", "Player 2, keyboard"]),
			"the help has a column for the keyboard of each of the two (%s)" % [help.table[0]])
	check(_cell(help, "Move", 1) == "W A S D" and _cell(help, "Pass", 1) == "J"
			and _cell(help, "Pass", 2) == "Num 1" and _cell(help, "Pause", 1) == "Escape",
			"with the keys as the scheme has them")
	var lines := scheme.help_lines("p1")
	var agreed := 0
	for action: String in ControlScheme.SHORT_NAMES:
		var said := _cell(help, ControlScheme.action_name(action), 1)
		agreed += int(lines[0].contains("%s %s" % [ControlScheme.SHORT_NAMES[action], said]))
	check(agreed == ControlScheme.SHORT_NAMES.size(),
			"every action is there with what the scheme's line of help says for it")

	scheme.bind("p1", "pass", _key(KEY_P))
	check(_cell(help, "Pass", 1) == "P" and _labels(help).has("P")
			and not _labels(help).has("J"), "a key that is changed shows at once")
	scheme.gamepad_connected(71, "Xbox Wireless Controller", XBOX_GUID)
	check(help.table[0].size() == 4 and help.table[0][2] == "Player 1, gamepad"
			and _cell(help, "Pass", 2) == "A" and _labels(help).has("Player 1, gamepad"),
			"a gamepad that is plugged in gets its column (%s)" % [help.table[0]])
	check(_cell(help, "Pause", 2) == scheme.input_text("p1",
			ControlInput.button(ControlScheme.MATCH_BUTTONS["match_pause"]))
			and _cell(help, "Pause", 2) != "", "with the button that pauses")
	scheme.bind("p1", "pass", ControlInput.button(JOY_BUTTON_LEFT_STICK))
	check(_cell(help, "Pass", 2) != "A", "and follows its buttons (%s)" % _cell(help, "Pass", 2))
	scheme.set_keyboard("p2", NO_KEYBOARD)
	check(not help.table[0].has("Player 2, keyboard")
			and help.notes[0].contains("Player 2 has no keyboard and no gamepad"),
			"a player who has nothing to play with has a note instead (%s)" % help.notes[0])
	scheme.gamepad_disconnected(71)
	check(help.table[0].size() == 2, "a gamepad that is pulled out loses its column")

	var alone := ControlsScreen.new()
	alone.scheme = scheme
	alone.slots = ["p2"]
	alone.ensure_built()
	scheme.set_keyboard("p2", SECOND_KEYBOARD)
	check(alone.table[0] == PackedStringArray(["", "Player 2, keyboard"])
			and _cell(alone, "Pass", 1) == "Num 1", "the help shows who it is told plays")
	var nobody := ControlsScreen.new()
	nobody.scheme = scheme
	nobody.slots = []
	nobody.ensure_built()
	check(nobody.table[0].size() == 1 and nobody.notes[0] == ControlsScreen.NOBODY,
			"and says so when nobody does")
	check(Ui.reachable(help.first_focus()).has(help.leave), "it can be left with the keys")

	var menu := PauseMenu.new()
	menu.players = ["p2"]
	menu.ensure_built()
	for button: Button in menu.buttons:
		if button.text == "Controls":
			button.pressed.emit()
	var opened := menu.above() as ControlsScreen
	var wanted: Array[String] = ["p2"]
	check(opened != null and opened.slots == wanted,
			"the pause menu opens the help for the people it was told play")
	_done([help, alone, nobody, menu])


func test_the_pause_knows_who_plays() -> void:
	var setup := MatchSetup.new()
	var layer := PauseLayer.new(setup)
	var slots: Array[String] = []
	check(layer.players() == slots, "when the computer has both teams, nobody plays")
	setup.controls[0] = "p1"
	slots = ["p1"]
	check(layer.players() == slots, "player 1 plays the home team")
	setup.controls[0] = "p2"
	setup.controls[1] = "p1"
	slots = ["p2", "p1"]
	check(layer.players() == slots, "the home team's player comes first")
	var bare := PauseLayer.new()
	check(bare.players().is_empty(), "a layer without a match has nobody")
	_done([layer, bare])


func test_the_pause_lists_everybody_who_plays_the_match() -> void:
	# Who plays at the kick-off, and who does after somebody has joined or left
	# the away team.
	var matches: Array[Array] = [
		[["p1"], [], ["p1"], ["p1", "p2"]],
		[["p2"], [], ["p2"], ["p2", "p1"]],
		[["p1"], ["p2"], ["p1", "p2"], ["p1"]],
		[["p1", "p2"], [], ["p1", "p2"], ["p1", "p2", "p3"]],
		[["p1"], ["p2", "p3"], ["p1", "p2", "p3"], ["p1", "p3"]],
		[["p1", "p2"], ["p3", "p4"], ["p1", "p2", "p3", "p4"], ["p1", "p2", "p4"]],
		[["p4", "p2", "p1", "p3"], [], ["p4", "p2", "p1", "p3"], ["p4", "p2", "p1", "p3"]],
		[[], [], [], ["p2"]],
	]
	for case in matches:
		var what := "%s against %s" % [case[0], case[1]]
		var around: Node = load("res://match/match_scene.gd").new()
		around.setup = MatchSetup.friendly(TeamDatabase.new())
		around.setup.set_people(0, PackedStringArray(case[0]))
		around.setup.set_people(1, PackedStringArray(case[1]))
		around.sim = around.setup.create_sim()
		around._seat_people()
		var layer := PauseLayer.new(around.setup)
		around.add_child(layer)
		check(layer.players() == case[2], "%s: %s" % [what, layer.players()])
		if around._inputs[1].prefix != "":
			around.sim.set_human(1, not around.sim.human_team[1])
		check(layer.players() == case[3], "%s, after somebody has joined or left: %s" % [what,
				layer.players()])
		for part: Node in [around._ball_view, around._camera, around._hud, around._lighting,
				around._stadium, around._audio]:
			part.free()
		_done([around])


func test_the_tab_says_what_is_wrong_with_the_file() -> void:
	var scheme := _scheme()
	var file := FileAccess.open(CONTROLS_FILE, FileAccess.WRITE)
	file.store_string("{ cut off")
	file.close()
	scheme.load_from(CONTROLS_FILE)
	var kept_as := SavedFile.aside(CONTROLS_FILE)
	var screen := _settings_screen(scheme)
	var tab := _tab_of(screen)
	var usual := screen.hint.text
	tab._show_problem()
	check(screen.hint.text == ControlScheme.UNREADABLE % kept_as.get_file(),
			"the small print says that the controls could not be read (%s)" % screen.hint.text)
	tab.rumble.button_pressed = false
	check(screen.hint.text == usual, "after the first change it names the keys again")
	DirAccess.make_dir_absolute(CONTROLS_FILE + SavedFile.DRAFT)
	tab.dead_zone.value_changed.emit(0.4)
	check(screen.hint.text == ControlScheme.NOT_SAVED,
			"a change that cannot be saved is said (%s)" % screen.hint.text)
	DirAccess.remove_absolute(CONTROLS_FILE + SavedFile.DRAFT)
	tab.dead_zone.value_changed.emit(0.3)
	check(screen.hint.text == usual, "until one can")
	DirAccess.remove_absolute(kept_as)
	_done([screen])


func test_nothing_is_written_to_the_files_of_the_game() -> void:
	var before := _game_files_state()
	var scheme := _scheme()
	var screen := _settings_screen(scheme)
	var tab := _tab_of(screen)
	tab.ask("pass", KEYBOARD)
	tab.take_event(_key_event(KEY_P))
	tab.dead_zone.value_changed.emit(0.4)
	tab.rumble.button_pressed = false
	tab.choose_keyboard(SECOND_KEYBOARD)
	tab.restore_player()
	tab.show_slot("p2")
	tab.choose_keyboard(FIRST_KEYBOARD)
	tab.ask("pass", KEYBOARD)
	tab.take_event(_key_event(KEY_O))
	check(scheme.save_path == CONTROLS_FILE and FileAccess.file_exists(CONTROLS_FILE),
			"what the tab changes is saved where its scheme saves")
	var again := ControlScheme.new()
	var wanted: Array[String] = [_key(KEY_O)]
	check(again.load_from(CONTROLS_FILE) and again.keys_of("p2", "pass") == wanted
			and again.keyboard_of("p2") == FIRST_KEYBOARD and not again.is_rumble_enabled(),
			"and is there again the next time")
	check(Ui.settings.path == SETTINGS_FILE and screen.settings.path == SETTINGS_FILE,
			"the settings around the tab are those of the tests")
	check(_game_files_state() == before, "the files of the game itself are untouched")
	_done([screen])
