# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase

## The tests save here, never in the file of the game.
const TEST_FILE := "user://test_controls.json"

const XBOX_GUID := "030000005e040000130b000011050000"
const PLAYSTATION_GUID := "030000004c050000e60c000011810000"
const NINTENDO_GUID := "030000007e0500000920000011810000"
const OTHER_GUID := "03000000c82d00000161000000010000"

const REFUSE := ControlScheme.Conflict.REFUSE
const TAKE_OVER := ControlScheme.Conflict.TAKE_OVER
const DONE := ControlScheme.Outcome.DONE
const CANCELLED := ControlScheme.Outcome.CANCELLED
const IN_USE := ControlScheme.Outcome.IN_USE
const RESERVED := ControlScheme.Outcome.RESERVED
const NOT_POSSIBLE := ControlScheme.Outcome.NOT_POSSIBLE


func _remove_test_file() -> void:
	if FileAccess.file_exists(TEST_FILE):
		DirAccess.remove_absolute(TEST_FILE)


func _write_test_file(content: String) -> void:
	var file := FileAccess.open(TEST_FILE, FileAccess.WRITE)
	file.store_string(content)
	file.close()


## The file the game keeps its controls in, which no test may write.
func _game_file() -> String:
	var script: GDScript = load("res://input/input_actions.gd")
	return script.get_script_constant_map()["SAVE_PATH"]


## Whether that file is there, when it was written and what is in it.
func _game_file_state() -> String:
	if not FileAccess.file_exists(_game_file()):
		return "none"
	return "%d %s" % [FileAccess.get_modified_time(_game_file()), FileAccess.get_md5(_game_file())]


## A scheme as the game starts with, written into the input map.
func _new_scheme() -> ControlScheme:
	var scheme := ControlScheme.new()
	scheme.apply()
	return scheme


func _key(physical_keycode: Key) -> String:
	return ControlInput.key(physical_keycode)


func _button(index: JoyButton) -> String:
	return ControlInput.button(index)


func _key_event(physical_keycode: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode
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


## Lets Godot see an event as if a device had sent it.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Where a slot wants to move, read the way HumanInput reads it.
func _stick(slot: String) -> Vector2:
	return Input.get_vector(slot + "_left", slot + "_right", slot + "_up", slot + "_down")


## The inputs of the events an input action has, with the device of each.
func _mapped(action: String) -> Array[String]:
	var mapped: Array[String] = []
	for event in InputMap.action_get_events(action):
		var motion := event as InputEventJoypadMotion
		var input := ControlInput.from_event(event)
		if motion != null:
			input = ControlInput.axis(motion.axis, motion.axis_value > 0.0)
		mapped.append("%s@%d" % [input, event.device])
	return mapped


## Checks what must always hold: every action has a key in each layout and a
## button in each slot, no key is used twice on the keyboard, no button twice
## in a slot, and nothing that is kept for something else is bound.
func _check_rules(scheme: ControlScheme, when: String) -> void:
	var data := scheme.to_dict()
	var problems := PackedStringArray()
	var keys := {}
	for table: Dictionary in data["keyboards"]:
		for action in ControlScheme.ACTIONS:
			var inputs: Array = table.get(action, [])
			if inputs.is_empty():
				problems.append("%s has no key" % action)
			for input: String in inputs:
				if keys.has(input) or not ControlInput.is_key(input) \
						or ControlScheme.RESERVED.has(input):
					problems.append("%s is bound wrongly" % input)
				keys[input] = true
	for slot in ControlScheme.SLOTS:
		var buttons := {}
		for action in ControlScheme.ACTIONS:
			var inputs: Array = data["slots"][slot]["buttons"].get(action, [])
			if inputs.is_empty():
				problems.append("%s of %s has no button" % [action, slot])
			for input: String in inputs:
				if buttons.has(input) or ControlInput.is_key(input) \
						or ControlScheme.RESERVED.has(input):
					problems.append("%s of %s is bound wrongly" % [input, slot])
				buttons[input] = true
	check(problems.is_empty(), "%s the bindings are in order (%s)" % [when, ", ".join(problems)])


func test_the_first_two_slots_start_on_the_keyboard() -> void:
	var scheme := _new_scheme()
	check(ControlScheme.SLOTS.size() == 4, "there are four slots")
	check(scheme.keyboard_of("p1") == ControlScheme.FIRST_KEYBOARD
			and scheme.keyboard_of("p2") == ControlScheme.SECOND_KEYBOARD,
			"the first two slots hold the two keyboard layouts")
	check(scheme.keyboard_of("p3") == ControlScheme.NO_KEYBOARD
			and scheme.keyboard_of("p4") == ControlScheme.NO_KEYBOARD,
			"the other two hold none")
	check(scheme.slot_of_keyboard(ControlScheme.SECOND_KEYBOARD) == "p2"
			and scheme.slot_of_keyboard(ControlScheme.NO_KEYBOARD) == "",
			"a layout knows its slot")
	check(scheme.has_working_device("p1") and scheme.has_working_device("p2"),
			"so the first two can play")
	check(not scheme.has_working_device("p3") and not scheme.has_working_device("p4")
			and not scheme.has_working_device("") and not scheme.has_working_device("p9"),
			"and the others, and slots there are not, cannot")
	for slot in ControlScheme.SLOTS:
		check(scheme.gamepad_of(slot) == ControlScheme.NO_GAMEPAD and scheme.takes_gamepads(slot),
				"%s has no gamepad yet but would take one" % slot)
		check(is_equal_approx(scheme.stick_dead_zone(slot), ControlScheme.DEFAULT_DEAD_ZONE),
				"%s has the usual dead zone" % slot)
	check(scheme.is_rumble_enabled(), "the rumble is on")
	check(scheme.keys_of("p1", "pass") == [_key(KEY_J)]
			and scheme.keys_of("p1", "sprint") == [_key(KEY_L), _key(KEY_SHIFT)]
			and scheme.keys_of("p1", "up") == [_key(KEY_W)],
			"player 1 has W A S D with J K L")
	check(scheme.keys_of("p2", "pass") == [_key(KEY_KP_1)]
			and scheme.keys_of("p2", "left") == [_key(KEY_LEFT)],
			"player 2 has the arrow keys and the number pad")
	check(scheme.keys_of("p3", "pass").is_empty(), "a slot without a layout has no keys")
	check(scheme.buttons_of("p3", "pass") == [_button(JOY_BUTTON_A)]
			and scheme.buttons_of("p1", "sprint") == [_button(JOY_BUTTON_RIGHT_SHOULDER),
			ControlInput.axis(JOY_AXIS_TRIGGER_RIGHT, true)],
			"every slot has buttons, gamepad or not")
	check(scheme.device_text("p1") == "Keyboard, first layout"
			and scheme.device_text("p4") == "No keyboard and no gamepad",
			"a slot says what it plays with")
	_check_rules(scheme, "at the start")


func test_the_input_map_has_every_action_human_input_reads() -> void:
	_new_scheme()
	var source := FileAccess.get_file_as_string("res://match/human_input.gd")
	var pattern := RegEx.new()
	pattern.compile("prefix \\+ \"_(\\w+)\"")
	var read := {}
	for found in pattern.search_all(source):
		read[found.get_string(1)] = true
	check(read.size() == ControlScheme.ACTIONS.size(),
			"HumanInput reads as many actions as a slot has (%s)" % [read.keys()])
	for action: String in read:
		check(ControlScheme.ACTIONS.has(action), "the scheme knows the action %s" % action)
		for slot in ControlScheme.SLOTS:
			check(InputMap.has_action(ControlScheme.input_action(slot, action)),
					"the input map has %s for %s" % [action, slot])
	check(ControlScheme.input_action("p3", "pass") == "p3_pass", "under the name HumanInput uses")
	for match_action: String in ControlScheme.MATCH_KEYS:
		var expected: Array[String] = ["%s@-1" % _key(ControlScheme.MATCH_KEYS[match_action])]
		if ControlScheme.MATCH_BUTTONS.has(match_action):
			expected.append("%s@-1" % _button(ControlScheme.MATCH_BUTTONS[match_action]))
		check(_mapped(match_action) == expected,
				"%s has its key, and its button if it has one" % match_action)
	check(_mapped("p1_pass") == ["%s@-1" % _key(KEY_J)], "pass of player 1 is J")
	check(_mapped("p2_up") == ["%s@-1" % _key(KEY_UP)], "up of player 2 is the up arrow")
	check(_mapped("p3_pass").is_empty(), "a slot without a device has actions nothing triggers")


func test_the_pause_button_is_kept_with_the_keys_of_the_match() -> void:
	# Nobody but the scheme makes the action: without it, there is none.
	if InputMap.has_action(Ui.PAUSE_ACTION):
		InputMap.erase_action(Ui.PAUSE_ACTION)
	var scheme := _new_scheme()
	var action := String(Ui.PAUSE_ACTION)
	check(ControlScheme.MATCH_KEYS.get(action) == KEY_ESCAPE
			and ControlScheme.MATCH_BUTTONS.get(action) == JOY_BUTTON_START,
			"the action the interface pauses with is Escape and Start in the scheme")
	check(_mapped(action) == ["%s@-1" % _key(KEY_ESCAPE), "%s@-1" % _button(JOY_BUTTON_START)],
			"the scheme writes it into the input map, the button for every gamepad")
	check(ControlScheme.match_key_text(action) == "Escape", "and names its key")
	_send(_key_event(KEY_ESCAPE))
	check(Input.is_action_pressed(Ui.PAUSE_ACTION), "Escape pauses")
	_send(_key_event(KEY_ESCAPE, false))
	# A gamepad nobody holds, and one that the scheme has never heard of.
	scheme.gamepad_connected(46, "Some Gamepad", OTHER_GUID)
	for slot in ControlScheme.SLOTS:
		scheme.set_gamepad(slot, ControlScheme.NO_GAMEPAD)
	for device: int in [46, 47]:
		_send(_button_event(device, JOY_BUTTON_START))
		check(Input.is_action_pressed(Ui.PAUSE_ACTION),
				"Start pauses on gamepad %d, which no player holds" % device)
		_send(_button_event(device, JOY_BUTTON_START, false))
		check(not Input.is_action_pressed(Ui.PAUSE_ACTION), "until it is let go")
	for input: String in [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)]:
		check(ControlScheme.RESERVED.has(input)
				and scheme.bind("p1", "pass", input, TAKE_OVER).outcome == RESERVED,
				"%s is kept for it and cannot be bound" % input)
	scheme.bind("p1", "pass", _key(KEY_P))
	scheme.reset_all()
	check(_mapped(action).size() == 2, "whatever is changed, the pause button stays")


func test_a_gamepad_chooses_and_goes_back_in_the_menus() -> void:
	var scheme := _new_scheme()
	for menu_action: String in ControlScheme.MENU_BUTTONS:
		var wanted := "%s@-1" % _button(ControlScheme.MENU_BUTTONS[menu_action])
		check(_mapped(menu_action).count(wanted) == 1,
				"%s has its button, for every gamepad" % menu_action)
		check(_mapped(menu_action).size() > 1, "and keeps the keys Godot gives it")
	scheme.apply()
	scheme.reset_all()
	check(_mapped("ui_accept").count("%s@-1" % _button(JOY_BUTTON_A)) == 1,
			"the button is added once, however often the bindings are written")
	# A gamepad no player holds, as the first one is before anybody chose it.
	for slot in ControlScheme.SLOTS:
		scheme.set_gamepad(slot, ControlScheme.NO_GAMEPAD)
	var press := _button_event(48, JOY_BUTTON_A)
	var back := _button_event(48, JOY_BUTTON_B)
	check(press.is_action_pressed(&"ui_accept") and back.is_action_pressed(&"ui_cancel"),
			"A chooses and B goes back on a gamepad nobody holds")
	check(not _button_event(48, JOY_BUTTON_X).is_action(&"ui_accept"), "X does not")
	check(scheme.bind("p1", "pass", _button(JOY_BUTTON_B), TAKE_OVER).outcome == DONE,
			"both can still be bound to something in the match")


func test_a_key_or_button_reaches_the_action_of_its_slot() -> void:
	var scheme := _new_scheme()
	scheme.gamepad_connected(41, "Some Gamepad", OTHER_GUID)
	scheme.gamepad_connected(42, "Another Gamepad", OTHER_GUID)
	_send(_key_event(KEY_J))
	check(Input.is_action_pressed("p1_pass") and not Input.is_action_pressed("p2_pass"),
			"J is pass for player 1 only")
	_send(_key_event(KEY_J, false))
	check(not Input.is_action_pressed("p1_pass"), "until it is let go")
	_send(_key_event(KEY_D))
	_send(_key_event(KEY_UP))
	check(_stick("p1").is_equal_approx(Vector2.RIGHT), "D moves player 1 to the right")
	check(_stick("p2").is_equal_approx(Vector2.UP), "the up arrow moves player 2 up")
	_send(_key_event(KEY_D, false))
	_send(_key_event(KEY_UP, false))
	_send(_button_event(42, JOY_BUTTON_A))
	check(Input.is_action_pressed("p2_pass") and not Input.is_action_pressed("p1_pass"),
			"a button of the second gamepad is for player 2 only")
	_send(_button_event(42, JOY_BUTTON_A, false))
	_send(_axis_event(41, JOY_AXIS_LEFT_X, -1.0))
	check(_stick("p1").is_equal_approx(Vector2.LEFT),
			"the stick of the first gamepad moves player 1")
	_send(_axis_event(41, JOY_AXIS_LEFT_X, 0.15))
	check(_stick("p1") == Vector2.ZERO, "but not inside the dead zone")
	_send(_axis_event(41, JOY_AXIS_LEFT_X, 0.0))
	scheme.bind("p1", "pass", _key(KEY_P))
	_send(_key_event(KEY_J))
	check(not Input.is_action_pressed("p1_pass"), "a key that was replaced does nothing any more")
	_send(_key_event(KEY_J, false))
	_send(_key_event(KEY_P))
	check(Input.is_action_pressed("p1_pass"), "and the new one does")
	_send(_key_event(KEY_P, false))


func test_a_person_plays_a_team_with_the_controls_of_any_slot() -> void:
	var scheme := _new_scheme()
	scheme.gamepad_connected(44, "Some Gamepad", OTHER_GUID)
	scheme.set_gamepad("p3", 44)
	var setup := MatchSetup.friendly(TeamDatabase.new())
	setup.seed_value = 4
	setup.controls = ["p1", "p3"]
	var sim := setup.create_sim()
	var inputs: Array[HumanInput] = [HumanInput.new("p1", 0), HumanInput.new("p3", 1)]
	_send(_key_event(KEY_D))
	_send(_key_event(KEY_L))
	_send(_axis_event(44, JOY_AXIS_LEFT_Y, 1.0))
	for input in inputs:
		input.apply(sim)
	var first := sim.players[sim.human_player[0]].command
	var second := sim.players[sim.human_player[1]].command
	check(first.move.is_equal_approx(Vector3(1.0, 0.0, 0.0)) and first.sprint,
			"the keys of player 1 move and sprint the player he controls")
	check(second.move.is_equal_approx(Vector3(0.0, 0.0, 1.0)) and not second.sprint,
			"the gamepad of player 3 moves the player of the other team")
	_send(_key_event(KEY_D, false))
	_send(_key_event(KEY_L, false))
	_send(_axis_event(44, JOY_AXIS_LEFT_Y, 0.0))
	scheme.gamepad_disconnected(44)
	for input in inputs:
		input.apply(sim)
	check(first.move == Vector3.ZERO and second.move == Vector3.ZERO and not first.sprint,
			"and nobody moves once the keys are let go and the gamepad is gone")
	check(not scheme.has_working_device(setup.controls[1])
			and scheme.has_working_device(setup.controls[0]),
			"the match can ask who can still play")


func test_keys_and_buttons_have_names_a_player_knows() -> void:
	var names := {
		_key(KEY_J): "J", _key(KEY_SPACE): "Space", _key(KEY_SHIFT): "Shift",
		_key(KEY_KP_1): "Num 1", _key(KEY_KP_ENTER): "Num Enter", _key(KEY_UP): "Up arrow",
		_key(KEY_5): "5", _key(KEY_COMMA): ",", _key(KEY_F5): "F5", _key(KEY_ENTER): "Enter",
		_button(JOY_BUTTON_DPAD_LEFT): "D-pad left",
		ControlInput.axis(JOY_AXIS_LEFT_Y, false): "Left stick up",
		ControlInput.axis(JOY_AXIS_RIGHT_X, true): "Right stick right",
		"button:40": "Button 41", "axis:8:-": "Axis 9 -",
	}
	for input: String in names:
		check(ControlInput.text(input) == names[input],
				"%s is called %s (%s)" % [input, names[input], ControlInput.text(input)])
	# The bottom, right, left and top button, a shoulder button and a trigger.
	var inputs: Array[String] = [_button(JOY_BUTTON_A), _button(JOY_BUTTON_B),
			_button(JOY_BUTTON_X), _button(JOY_BUTTON_Y), _button(JOY_BUTTON_RIGHT_SHOULDER),
			ControlInput.axis(JOY_AXIS_TRIGGER_LEFT, true)]
	var by_style := {
		ControlInput.Style.NEUTRAL: ["Bottom button", "Right button", "Left button", "Top button",
				"Right shoulder", "Left trigger"],
		ControlInput.Style.XBOX: ["A button", "B button", "X button", "Y button", "RB", "LT"],
		ControlInput.Style.PLAYSTATION: ["Cross", "Circle", "Square", "Triangle", "R1", "L2"],
		ControlInput.Style.NINTENDO: ["B button", "A button", "Y button", "X button", "R button",
				"ZL"],
	}
	for style: ControlInput.Style in by_style:
		var texts := []
		for input in inputs:
			texts.append(ControlInput.text(input, style))
		check(texts == by_style[style], "style %d names its buttons %s" % [style, texts])
	check(ControlInput.texts([_key(KEY_L), _key(KEY_SHIFT)]) == "L or Shift",
			"two keys for one action are joined")
	check(ControlInput.text(_button(JOY_BUTTON_A), ControlInput.Style.XBOX, true) == "A"
			and ControlInput.texts([_button(JOY_BUTTON_B), _button(JOY_BUTTON_LEFT_SHOULDER)],
			ControlInput.Style.NINTENDO, true) == "A or L",
			"where room is tight, a button with a letter is that letter")
	check(ControlInput.text(_button(JOY_BUTTON_A), ControlInput.Style.NEUTRAL, true)
			== "Bottom button" and ControlInput.text(_button(JOY_BUTTON_LEFT_STICK),
			ControlInput.Style.NINTENDO, true) == "Left stick button"
			and ControlInput.text(_key(KEY_J), ControlInput.Style.XBOX, true) == "J",
			"and everything else keeps its name")
	check(ControlInput.text("nonsense") == "?" and ControlInput.text("key:x") == "?",
			"what is no input has no name")

	var styles := {
		"Xbox Series Controller": ControlInput.Style.XBOX,
		"XInput Gamepad": ControlInput.Style.XBOX,
		"PS5 Controller": ControlInput.Style.PLAYSTATION,
		"DualSense Wireless Controller": ControlInput.Style.PLAYSTATION,
		"Nintendo Switch Pro Controller": ControlInput.Style.NINTENDO,
		"Twin USB Joystick": ControlInput.Style.NEUTRAL,
		"": ControlInput.Style.NEUTRAL,
	}
	for gamepad_name: String in styles:
		check(ControlInput.style_of(gamepad_name) == styles[gamepad_name],
				"the name \"%s\" gives the right style" % gamepad_name)
	check(ControlInput.style_of("Wireless Controller", PLAYSTATION_GUID)
			== ControlInput.Style.PLAYSTATION
			and ControlInput.style_of("Controller", XBOX_GUID) == ControlInput.Style.XBOX
			and ControlInput.style_of("Pro Controller", NINTENDO_GUID)
			== ControlInput.Style.NINTENDO
			and ControlInput.style_of("Controller", OTHER_GUID) == ControlInput.Style.NEUTRAL
			and ControlInput.style_of("Controller", "not an id") == ControlInput.Style.NEUTRAL,
			"and so does the maker in the id of a gamepad")


func test_inputs_are_made_from_events_and_back() -> void:
	check(ControlInput.from_event(_key_event(KEY_J)) == "key:74", "a key is its position")
	check(ControlInput.from_event(_button_event(3, JOY_BUTTON_X)) == "button:2",
			"a button is its number")
	check(ControlInput.from_event(_axis_event(3, JOY_AXIS_TRIGGER_RIGHT, 0.9)) == "axis:5:+"
			and ControlInput.from_event(_axis_event(3, JOY_AXIS_LEFT_X, -0.8)) == "axis:0:-",
			"an axis is its number and its direction")
	check(ControlInput.from_event(_axis_event(3, JOY_AXIS_LEFT_X, 0.4)) == ""
			and ControlInput.from_event(InputEventMouseButton.new()) == ""
			and ControlInput.from_event(InputEventKey.new()) == "",
			"an axis that is hardly pushed, a mouse button and a key without a place are none")
	for input: String in ["key:74", "button:0", "button:127", "axis:0:-", "axis:9:+"]:
		check(ControlInput.is_valid(input), "%s is an input" % input)
		var back := ControlInput.to_event(input, 6)
		var motion := back as InputEventJoypadMotion
		if motion != null:
			motion.axis_value *= 0.9
		check(ControlInput.from_event(back) == input, "%s survives as an event" % input)
		check(back.device == (-1 if ControlInput.is_key(input) else 6),
				"%s answers to the right device" % input)
	for input: String in ["", "key", "key:", "key:0", "key:-4", "key:1:2", "key:99999999999",
			"button:128", "button:-1", "button:1.5", "axis:0", "axis:10:+", "axis:1:up",
			"mouse:1", "Key:74"]:
		check(not ControlInput.is_valid(input), "\"%s\" is no input" % input)


func test_a_slot_lists_its_actions_with_names() -> void:
	var scheme := _new_scheme()
	var rows := scheme.actions_of("p1")
	var names: Array[String] = []
	var actions: Array[String] = []
	for row in rows:
		names.append(row["name"])
		actions.append(row["action"])
	check(actions == ControlScheme.ACTIONS, "the list has every action in order")
	check(names == ["Move up", "Move down", "Move left", "Move right", "Pass",
			"Shoot / slide tackle", "Sprint", "Switch player"], "under names a player reads")
	check(rows[4]["keyboard"] == "J" and rows[6]["keyboard"] == "L or Shift"
			and rows[7]["keyboard"] == "Space", "with its keys as text")
	check(rows[0]["gamepad"] == "Left stick up or D-pad up"
			and rows[4]["gamepad"] == "Bottom button"
			and rows[6]["gamepad"] == "Right shoulder or Right trigger",
			"and its buttons, by where they are as long as no gamepad is known")
	check(scheme.actions_of("p3")[4]["keyboard"] == "" and scheme.actions_of("p3").size() == 8,
			"a slot without a layout lists no keys")
	check(scheme.actions_of("p7").is_empty(), "a slot there is not lists nothing")
	scheme.gamepad_connected(51, "PS4 Controller", PLAYSTATION_GUID)
	check(scheme.actions_of("p1")[4]["gamepad"] == "Cross"
			and scheme.actions_of("p1")[5]["gamepad"] == "Circle or Square"
			and scheme.actions_of("p1")[6]["gamepad"] == "R1 or R2",
			"buttons are named the way the gamepad of the slot names them")
	check(scheme.actions_of("p2")[4]["gamepad"] == "Bottom button",
			"which says nothing about the buttons of another slot")
	check(scheme.input_text("p1", _button(JOY_BUTTON_Y)) == "Triangle"
			and scheme.input_text("p2", _button(JOY_BUTTON_Y)) == "Top button"
			and scheme.input_text("p1", _key(KEY_K)) == "K", "one input can be asked for as well")
	check(ControlScheme.slot_name("p3") == "Player 3" and ControlScheme.action_name("shoot")
			== "Shoot / slide tackle" and ControlScheme.match_key_text("match_help") == "F1",
			"slots, actions and the keys of the match have names too")


func test_binding_gives_an_action_a_new_key() -> void:
	var scheme := _new_scheme()
	var changes := []
	scheme.bindings_changed.connect(func() -> void: changes.append("bindings"))
	var result := scheme.bind("p1", "pass", _key(KEY_P))
	check(result.outcome == DONE and result.is_done(), "a free key is bound")
	check(result.slot == "p1" and result.action == "pass" and result.input == _key(KEY_P)
			and result.input_text == "P" and result.other_action == "",
			"the result says what was bound")
	check(result.message == "Pass is now P.", "in a sentence too (%s)" % result.message)
	check(scheme.keys_of("p1", "pass") == [_key(KEY_P)], "the action has the new key")
	check(_mapped("p1_pass") == ["%s@-1" % _key(KEY_P)], "and so has the input map")
	check(changes == ["bindings"], "the change is announced once")
	scheme.bind("p1", "sprint", _key(KEY_O))
	check(scheme.keys_of("p1", "sprint") == [_key(KEY_O)],
			"a new key takes the place of all the keys an action had")
	result = scheme.bind("p1", "sprint", _key(KEY_O))
	check(result.outcome == DONE and scheme.keys_of("p1", "sprint") == [_key(KEY_O)],
			"binding the key an action has already changes nothing")
	check(scheme.keys_of("p2", "pass") == [_key(KEY_KP_1)], "the other layout is left alone")
	_check_rules(scheme, "after binding")


func test_a_key_that_is_in_use_is_refused() -> void:
	var scheme := _new_scheme()
	var changes := []
	scheme.bindings_changed.connect(func() -> void: changes.append("bindings"))
	var before := JSON.stringify(scheme.to_dict())
	var result := scheme.bind("p1", "pass", _key(KEY_K))
	check(result.outcome == IN_USE and not result.is_done(), "a key of the same slot is refused")
	check(result.other_slot == "p1" and result.other_action == "shoot",
			"the result says which action has it")
	check(result.message == "K is already used for Shoot / slide tackle.",
			"in a sentence too (%s)" % result.message)
	result = scheme.bind("p1", "pass", _key(KEY_KP_3), REFUSE)
	check(result.outcome == IN_USE and result.other_slot == "p2"
			and result.other_action == "sprint",
			"a key of the slot with the other layout is refused as well")
	check(result.message == "Num 3 is already used for Sprint of Player 2.",
			"and the sentence names the player (%s)" % result.message)
	result = scheme.bind("p2", "up", _key(KEY_SHIFT))
	check(result.outcome == IN_USE and result.other_slot == "p1"
			and result.other_action == "sprint",
			"the second key of an action counts too")
	scheme.set_keyboard("p2", ControlScheme.NO_KEYBOARD)
	result = scheme.bind("p1", "pass", _key(KEY_KP_3))
	check(result.outcome == IN_USE and result.other_slot == "",
			"a key of a layout nobody holds stays taken")
	check(result.message == "Num 3 is already used for Sprint of the other keyboard layout.",
			"and the sentence says whose it is (%s)" % result.message)
	scheme.set_keyboard("p2", ControlScheme.SECOND_KEYBOARD)
	check(JSON.stringify(scheme.to_dict()) == before and changes.is_empty(),
			"nothing was changed and nothing announced")


func test_taking_a_key_over_swaps_the_two_actions() -> void:
	var scheme := _new_scheme()
	var result := scheme.bind("p1", "pass", _key(KEY_K), TAKE_OVER)
	check(result.outcome == DONE and result.other_slot == "p1" and result.other_action == "shoot"
			and result.other_input == _key(KEY_J), "the key is taken from the action that had it")
	check(scheme.keys_of("p1", "pass") == [_key(KEY_K)]
			and scheme.keys_of("p1", "shoot") == [_key(KEY_J)], "and that action gets the old key")
	check(result.message == "Pass is now K, and Shoot / slide tackle is now J.",
			"the sentence says both (%s)" % result.message)
	_check_rules(scheme, "after a swap")

	result = scheme.bind("p1", "switch", _key(KEY_KP_0), TAKE_OVER)
	check(result.outcome == DONE and result.other_slot == "p2" and result.other_action == "switch",
			"a key can be taken from the other layout")
	check(scheme.keys_of("p1", "switch") == [_key(KEY_KP_0)]
			and scheme.keys_of("p2", "switch") == [_key(KEY_SPACE)], "which gets the old key too")
	check(result.message == "Switch player is now Num 0, and Switch player of "
			+ "Player 2 is now Space.",
			"the sentence names the player (%s)" % result.message)
	check(_mapped("p2_switch") == ["%s@-1" % _key(KEY_SPACE)], "the input map follows")
	_check_rules(scheme, "after a swap between the layouts")

	result = scheme.bind("p1", "up", _key(KEY_SHIFT), TAKE_OVER)
	check(result.outcome == DONE and result.other_action == "sprint" and result.other_input == "",
			"an action with two keys can lose one of them")
	check(scheme.keys_of("p1", "up") == [_key(KEY_SHIFT)]
			and scheme.keys_of("p1", "sprint") == [_key(KEY_L)], "and keeps the other one")
	check(result.message == "Move up is now Shift. Sprint keeps L.",
			"the sentence says so (%s)" % result.message)
	_check_rules(scheme, "after taking one of two keys")


func test_some_keys_and_buttons_cannot_be_bound() -> void:
	var scheme := _new_scheme()
	var before := JSON.stringify(scheme.to_dict())
	var reserved := {
		_key(KEY_R): "R cannot be used: it starts a new match.",
		_key(KEY_F1): "F1 cannot be used: it shows the list of controls.",
		_key(KEY_F2): "F2 cannot be used: it lets a second player join or leave.",
		_key(KEY_ESCAPE): "Escape cannot be used: it stops a change of the controls.",
		_button(JOY_BUTTON_START): "Start cannot be used: it is kept for the menu.",
		_button(JOY_BUTTON_GUIDE): "Home button cannot be used: it belongs to the system.",
	}
	for input: String in reserved:
		var result := scheme.bind("p1", "pass", input, TAKE_OVER)
		check(result.outcome == RESERVED and result.message == reserved[input],
				"%s is kept for something else (%s)" % [input, result.message])
	for match_action: String in ControlScheme.MATCH_KEYS:
		check(scheme.bind("p2", "pass", _key(ControlScheme.MATCH_KEYS[match_action])).outcome
				== RESERVED, "the key for %s cannot be bound" % match_action)
	var result := scheme.bind("p3", "pass", _key(KEY_P))
	check(result.outcome == NOT_POSSIBLE and result.message == "Player 3 has no keyboard.",
			"a slot without a keyboard layout cannot be given a key")
	check(scheme.bind("p5", "pass", _key(KEY_P)).outcome == NOT_POSSIBLE
			and scheme.bind("p1", "jump", _key(KEY_P)).outcome == NOT_POSSIBLE
			and scheme.bind("p1", "pass", "key:zero").outcome == NOT_POSSIBLE
			and scheme.bind("p1", "pass", "").outcome == NOT_POSSIBLE,
			"nor is there a slot, an action or an input that does not exist")
	check(JSON.stringify(scheme.to_dict()) == before, "nothing was changed")


func test_buttons_only_clash_within_a_slot() -> void:
	var scheme := _new_scheme()
	var result := scheme.bind("p1", "pass", _button(JOY_BUTTON_B))
	check(result.outcome == IN_USE and result.other_slot == "p1" and result.other_action == "shoot",
			"a button another action of the slot has is refused")
	check(result.message == "Right button is already used for Shoot / slide tackle.",
			"with a sentence (%s)" % result.message)
	result = scheme.bind("p1", "pass", _button(JOY_BUTTON_B), TAKE_OVER)
	check(result.outcome == DONE and scheme.buttons_of("p1", "pass") == [_button(JOY_BUTTON_B)]
			and scheme.buttons_of("p1", "shoot") == [_button(JOY_BUTTON_X)],
			"or taken, and an action with two buttons keeps the other")
	result = scheme.bind("p1", "shoot", _button(JOY_BUTTON_B), TAKE_OVER)
	check(result.outcome == DONE and scheme.buttons_of("p1", "shoot") == [_button(JOY_BUTTON_B)]
			and scheme.buttons_of("p1", "pass") == [_button(JOY_BUTTON_X)],
			"and two actions with one button each swap")
	check(scheme.buttons_of("p2", "pass") == [_button(JOY_BUTTON_A)]
			and scheme.buttons_of("p2", "shoot") == [_button(JOY_BUTTON_B), _button(JOY_BUTTON_X)],
			"the buttons of another slot stay as they are")
	result = scheme.bind("p3", "sprint", ControlInput.axis(JOY_AXIS_TRIGGER_LEFT, true))
	check(result.outcome == DONE and result.message == "Sprint is now Left trigger."
			and scheme.buttons_of("p3", "sprint") 
			== [ControlInput.axis(JOY_AXIS_TRIGGER_LEFT, true)],
			"a slot can be given buttons before it has a gamepad")
	check(scheme.keys_of("p1", "pass") == [_key(KEY_J)], "binding buttons leaves the keys alone")
	scheme.gamepad_connected(61, "Xbox Controller", XBOX_GUID)
	check(_mapped("p1_pass") == ["%s@-1" % _key(KEY_J), "%s@61" % _button(JOY_BUTTON_X)],
			"the input map has the key and the button, the button for the slot's gamepad only")
	_check_rules(scheme, "after binding buttons")


func test_the_next_key_a_player_presses_is_taken() -> void:
	var scheme := _new_scheme()
	var started := []
	var finished: Array[ControlScheme.BindResult] = []
	scheme.rebinding_started.connect(
			func(slot: String, action: String) -> void: started.append(slot + " " + action))
	scheme.rebinding_finished.connect(
			func(result: ControlScheme.BindResult) -> void: finished.append(result))
	check(not scheme.is_rebinding() and not scheme.handle_event(_key_event(KEY_P)),
			"as long as nobody is asked, events are left alone")
	check(scheme.start_rebinding("p1", "pass"), "a player can be asked for a key")
	check(scheme.is_rebinding() and scheme.rebinding_slot() == "p1"
			and scheme.rebinding_action() == "pass" and started == ["p1 pass"],
			"the scheme says whom it is waiting for")
	check(not scheme.handle_event(_key_event(KEY_ENTER, false)),
			"a key that is let go is not meant")
	check(scheme.handle_event(_key_event(KEY_ENTER, true, true)) and scheme.is_rebinding(),
			"a key that repeats is swallowed but not taken")
	check(not scheme.handle_event(InputEventMouseButton.new()) and scheme.is_rebinding(),
			"the mouse is left alone")
	check(scheme.handle_event(_key_event(KEY_P)), "the next key that goes down is used up")
	check(not scheme.is_rebinding() and scheme.rebinding_slot() == "", "and ends the wait")
	check(finished.size() == 1 and finished[0].outcome == DONE and finished[0].action == "pass"
			and finished[0].input == _key(KEY_P), "the result is announced")
	check(scheme.keys_of("p1", "pass") == [_key(KEY_P)], "and the key is bound")

	scheme.start_rebinding("p1", "shoot")
	check(scheme.handle_event(_key_event(KEY_ESCAPE)) and not scheme.is_rebinding(),
			"Escape gives up")
	check(finished.size() == 2 and finished[1].outcome == CANCELLED
			and finished[1].action == "shoot" and scheme.keys_of("p1", "shoot") == [_key(KEY_K)],
			"which is announced and changes nothing")

	scheme.start_rebinding("p1", "shoot")
	scheme.handle_event(_key_event(KEY_P))
	check(finished.size() == 3 and finished[2].outcome == IN_USE
			and finished[2].other_action == "pass" and not scheme.is_rebinding(),
			"a key that is in use ends the wait with a refusal")
	scheme.start_rebinding("p1", "shoot", ControlScheme.Source.ANY, TAKE_OVER)
	scheme.handle_event(_key_event(KEY_P))
	check(finished.size() == 4 and finished[3].outcome == DONE
			and scheme.keys_of("p1", "shoot") == [_key(KEY_P)]
			and scheme.keys_of("p1", "pass") == [_key(KEY_K)],
			"unless it was to be taken over")
	scheme.start_rebinding("p1", "pass")
	scheme.handle_event(_key_event(KEY_F1))
	check(finished.size() == 5 and finished[4].outcome == RESERVED, "a key of the match is refused")

	scheme.start_rebinding("p1", "pass")
	scheme.start_rebinding("p2", "sprint")
	check(finished.size() == 6 and finished[5].outcome == CANCELLED and finished[5].slot == "p1"
			and scheme.rebinding_slot() == "p2", "asking again gives up the first question")
	scheme.cancel_rebinding()
	check(finished.size() == 7 and not scheme.is_rebinding(), "the screen can give up as well")
	scheme.cancel_rebinding()
	check(finished.size() == 7, "giving up twice announces nothing")
	_check_rules(scheme, "after asking for keys")


func test_the_next_button_of_the_slots_own_gamepad_is_taken() -> void:
	var scheme := _new_scheme()
	scheme.gamepad_connected(71, "Xbox Controller", XBOX_GUID)
	scheme.gamepad_connected(72, "PS5 Controller", PLAYSTATION_GUID)
	var finished: Array[ControlScheme.BindResult] = []
	scheme.rebinding_finished.connect(
			func(result: ControlScheme.BindResult) -> void: finished.append(result))
	scheme.start_rebinding("p2", "shoot")
	check(scheme.handle_event(_button_event(71, JOY_BUTTON_LEFT_STICK)) and scheme.is_rebinding(),
			"a button of somebody else's gamepad is swallowed but not taken")
	check(not scheme.handle_event(_button_event(72, JOY_BUTTON_LEFT_STICK, false)),
			"a button that is let go is not meant")
	check(scheme.handle_event(_button_event(72, JOY_BUTTON_LEFT_STICK))
			and not scheme.is_rebinding(),
			"a button of the slot's own gamepad is taken")
	check(finished.size() == 1 and finished[0].outcome == DONE
			and finished[0].input == _button(JOY_BUTTON_LEFT_STICK)
			and finished[0].message == "Shoot / slide tackle is now L3.",
			"and announced by the name the gamepad gives it")
	check(scheme.buttons_of("p2", "shoot") == [_button(JOY_BUTTON_LEFT_STICK)]
			and _mapped("p2_shoot") == ["%s@-1" % _key(KEY_KP_2),
			"%s@72" % _button(JOY_BUTTON_LEFT_STICK)], "the button is bound for that gamepad")
	check(scheme.buttons_of("p1", "shoot") == [_button(JOY_BUTTON_B), _button(JOY_BUTTON_X)],
			"and for nobody else")

	scheme.start_rebinding("p2", "pass")
	scheme.handle_event(_button_event(72, JOY_BUTTON_START))
	check(finished.size() == 2 and finished[1].outcome == CANCELLED, "Start gives up")
	scheme.start_rebinding("p2", "pass")
	scheme.handle_event(_button_event(72, JOY_BUTTON_Y))
	check(finished.size() == 3 and finished[2].outcome == IN_USE
			and finished[2].other_action == "switch"
			and finished[2].message == "Triangle is already used for Switch player.",
			"a button that is in use is refused")
	scheme.start_rebinding("p2", "pass")
	check(scheme.handle_event(_key_event(KEY_M)) and finished.size() == 4
			and scheme.keys_of("p2", "pass") == [_key(KEY_M)]
			and scheme.buttons_of("p2", "pass") == [_button(JOY_BUTTON_A)],
			"a slot with both devices can press a key instead, which leaves its buttons alone")
	_check_rules(scheme, "after asking for buttons")


func test_a_stick_counts_once_it_has_been_at_rest() -> void:
	var scheme := _new_scheme()
	scheme.gamepad_connected(81, "Some Gamepad", OTHER_GUID)
	var finished: Array[ControlScheme.BindResult] = []
	scheme.rebinding_finished.connect(
			func(result: ControlScheme.BindResult) -> void: finished.append(result))
	scheme.start_rebinding("p1", "switch")
	check(scheme.handle_event(_axis_event(81, JOY_AXIS_RIGHT_X, 0.5)) and scheme.is_rebinding(),
			"a stick that is pushed half way is not taken yet")
	check(scheme.handle_event(_axis_event(82, JOY_AXIS_RIGHT_X, 1.0)) and scheme.is_rebinding(),
			"nor is the stick of another gamepad")
	scheme.handle_event(_axis_event(81, JOY_AXIS_RIGHT_X, 0.9))
	check(finished.size() == 1 and finished[0].outcome == DONE
			and finished[0].input == ControlInput.axis(JOY_AXIS_RIGHT_X, true)
			and finished[0].input_text == "Right stick right", "pushed all the way, it is")
	check(_mapped("p1_switch") == ["%s@-1" % _key(KEY_SPACE),
			"%s@81" % ControlInput.axis(JOY_AXIS_RIGHT_X, true)], "and bound")
	check(is_equal_approx(InputMap.action_get_deadzone("p1_switch"),
			ControlScheme.BUTTON_THRESHOLD),
			"as a button it has to be pushed half way")

	# The player still holds the stick he chose the line of the list with.
	_send(_axis_event(81, JOY_AXIS_LEFT_Y, 1.0))
	scheme.start_rebinding("p1", "pass")
	scheme.handle_event(_axis_event(81, JOY_AXIS_LEFT_Y, 0.95))
	check(scheme.is_rebinding(), "a stick that was pushed before the question does not answer it")
	scheme.handle_event(_axis_event(81, JOY_AXIS_LEFT_Y, 0.1))
	check(scheme.is_rebinding(), "letting it go does not either")
	scheme.handle_event(_axis_event(81, JOY_AXIS_TRIGGER_LEFT, 1.0))
	check(finished.size() == 2 and finished[1].outcome == DONE
			and finished[1].input == ControlInput.axis(JOY_AXIS_TRIGGER_LEFT, true),
			"but another axis does")
	scheme.start_rebinding("p1", "sprint")
	scheme.handle_event(_axis_event(81, JOY_AXIS_LEFT_Y, 0.2))
	scheme.handle_event(_axis_event(81, JOY_AXIS_LEFT_Y, -1.0))
	check(finished.size() == 3 and finished[2].outcome == IN_USE
			and finished[2].other_action == "up", "and the first one does once it has been let go")
	_send(_axis_event(81, JOY_AXIS_LEFT_Y, 0.0))
	_check_rules(scheme, "after asking for a stick")


func test_a_question_can_be_for_one_device_only() -> void:
	var scheme := _new_scheme()
	scheme.gamepad_connected(91, "Some Gamepad", OTHER_GUID)
	scheme.gamepad_connected(92, "Some Gamepad", OTHER_GUID)
	scheme.gamepad_connected(93, "Some Gamepad", OTHER_GUID)
	check(scheme.start_rebinding("p1", "pass", ControlScheme.Source.GAMEPAD),
			"a player can be asked for a button only")
	check(scheme.handle_event(_key_event(KEY_P)) and scheme.is_rebinding()
			and scheme.keys_of("p1", "pass") == [_key(KEY_J)],
			"then a key is swallowed but not taken")
	check(scheme.handle_event(_button_event(91, JOY_BUTTON_BACK)) and not scheme.is_rebinding()
			and scheme.buttons_of("p1", "pass") == [_button(JOY_BUTTON_BACK)],
			"and a button is taken")
	check(scheme.start_rebinding("p1", "pass", ControlScheme.Source.KEYBOARD),
			"or for a key only")
	check(scheme.handle_event(_button_event(91, JOY_BUTTON_MISC1)) and scheme.is_rebinding()
			and scheme.handle_event(_axis_event(91, JOY_AXIS_RIGHT_Y, 1.0))
			and scheme.is_rebinding(),
			"then buttons and sticks are swallowed but not taken")
	check(scheme.handle_event(_key_event(KEY_P)) and not scheme.is_rebinding()
			and scheme.keys_of("p1", "pass") == [_key(KEY_P)], "and a key is taken")
	check(scheme.start_rebinding("p3", "pass") and scheme.handle_event(_key_event(KEY_U))
			and scheme.is_rebinding(), "a slot with a gamepad only does not take keys")
	check(scheme.handle_event(_key_event(KEY_ESCAPE)) and not scheme.is_rebinding(),
			"but Escape still gives up")
	check(not scheme.start_rebinding("p3", "pass", ControlScheme.Source.KEYBOARD),
			"a slot without a keyboard layout cannot be asked for a key")
	check(not scheme.start_rebinding("p4", "pass") and not scheme.is_rebinding(),
			"a slot without any device cannot be asked at all")
	scheme.gamepad_disconnected(91)
	check(not scheme.start_rebinding("p1", "pass", ControlScheme.Source.GAMEPAD)
			and scheme.start_rebinding("p1", "pass"),
			"a slot whose gamepad is gone can only be asked for a key")
	scheme.cancel_rebinding()
	check(not scheme.start_rebinding("p6", "pass") and not scheme.start_rebinding("p1", "jump"),
			"and there must be such a slot and such an action")


func test_a_slot_can_be_reset() -> void:
	var scheme := _new_scheme()
	var fresh := ControlScheme.new().to_dict()
	scheme.bind("p1", "pass", _key(KEY_P))
	scheme.bind("p1", "pass", _button(JOY_BUTTON_BACK))
	scheme.set_stick_dead_zone("p1", 0.4)
	scheme.bind("p2", "shoot", _key(KEY_M))
	scheme.bind("p2", "shoot", _button(JOY_BUTTON_BACK))
	scheme.set_stick_dead_zone("p2", 0.5)
	var changes := []
	scheme.bindings_changed.connect(func() -> void: changes.append("bindings"))
	scheme.reset_slot("p1")
	var data := scheme.to_dict()
	check(data["keyboards"][0] == fresh["keyboards"][0]
			and data["slots"]["p1"] == fresh["slots"]["p1"],
			"the slot has its keys, its buttons and its dead zone back")
	check(_mapped("p1_pass") == ["%s@-1" % _key(KEY_J)], "and so has the input map")
	check(scheme.keys_of("p2", "shoot") == [_key(KEY_M)]
			and scheme.buttons_of("p2", "shoot") == [_button(JOY_BUTTON_BACK)]
			and is_equal_approx(scheme.stick_dead_zone("p2"), 0.5), "the other slot keeps its own")
	check(changes == ["bindings"], "the change is announced")

	# Player 2 takes J and Num 1 from player 1, who then wants his keys back.
	scheme.bind("p2", "pass", _key(KEY_J), TAKE_OVER)
	scheme.bind("p2", "shoot", _key(KEY_KP_1), TAKE_OVER)
	check(scheme.keys_of("p1", "pass") == [_key(KEY_M)] and scheme.keys_of("p2", "pass")
			== [_key(KEY_J)] and scheme.keys_of("p2", "shoot") == [_key(KEY_KP_1)],
			"two take-overs leave the keys of both layouts mixed up")
	scheme.bind("p2", "sprint", _key(KEY_N))
	scheme.reset_slot("p1")
	check(scheme.keys_of("p1", "pass") == [_key(KEY_J)], "the slot gets J back")
	check(scheme.keys_of("p2", "pass") == [_key(KEY_KP_1)]
			and scheme.keys_of("p2", "shoot") == [_key(KEY_KP_2)],
			"the actions of the other layout that stood in the way get their own keys back")
	check(scheme.keys_of("p2", "sprint") == [_key(KEY_N)], "and its other actions keep theirs")
	_check_rules(scheme, "after resetting a slot")
	scheme.reset_slot("p3")
	scheme.reset_slot("p8")
	_check_rules(scheme, "after resetting a slot without a keyboard")


func test_everything_can_be_reset() -> void:
	var scheme := _new_scheme()
	scheme.gamepad_connected(101, "Xbox Controller", XBOX_GUID)
	scheme.gamepad_connected(102, "PS5 Controller", PLAYSTATION_GUID)
	var fresh := JSON.stringify(ControlScheme.new().to_dict())
	scheme.bind("p1", "pass", _key(KEY_KP_1), TAKE_OVER)
	scheme.bind("p2", "pass", _button(JOY_BUTTON_Y), TAKE_OVER)
	scheme.set_keyboard("p4", ControlScheme.FIRST_KEYBOARD)
	scheme.set_gamepad("p3", 101)
	scheme.set_gamepad("p2", ControlScheme.NO_GAMEPAD)
	scheme.set_stick_dead_zone("p3", 0.5)
	scheme.set_rumble_enabled(false)
	check(JSON.stringify(scheme.to_dict()) != fresh, "a lot was changed")
	var changes := []
	scheme.bindings_changed.connect(func() -> void: changes.append("bindings"))
	scheme.devices_changed.connect(func() -> void: changes.append("devices"))
	scheme.settings_changed.connect(func() -> void: changes.append("settings"))
	scheme.reset_all()
	check(JSON.stringify(scheme.to_dict()) == fresh, "afterwards everything is as at the start")
	check(scheme.gamepad_of("p1") == 101 and scheme.gamepad_of("p2") == 102
			and scheme.gamepad_of("p3") == ControlScheme.NO_GAMEPAD,
			"and the gamepads are handed out anew")
	check(_mapped("p1_pass") == ["%s@-1" % _key(KEY_J), "%s@101" % _button(JOY_BUTTON_A)]
			and _mapped("p4_pass").is_empty(), "the input map follows")
	check(changes == ["bindings", "devices", "settings"], "all of it is announced")


func test_a_keyboard_layout_is_held_by_one_slot() -> void:
	var scheme := _new_scheme()
	var changes := []
	scheme.devices_changed.connect(func() -> void: changes.append("devices"))
	scheme.bind("p1", "pass", _key(KEY_P))
	scheme.set_keyboard("p3", ControlScheme.FIRST_KEYBOARD)
	check(scheme.keyboard_of("p3") == ControlScheme.FIRST_KEYBOARD
			and scheme.keyboard_of("p1") == ControlScheme.NO_KEYBOARD,
			"a slot that is given a layout takes it from the slot that held it")
	check(scheme.keys_of("p3", "pass") == [_key(KEY_P)] and scheme.keys_of("p1", "pass").is_empty(),
			"the keys go with the layout")
	check(_mapped("p3_pass") == ["%s@-1" % _key(KEY_P)] and _mapped("p1_pass").is_empty(),
			"in the input map too")
	check(scheme.has_working_device("p3") and not scheme.has_working_device("p1"),
			"so the one can play now and the other cannot")
	check(changes == ["devices"], "the change is announced")
	scheme.set_keyboard("p3", ControlScheme.SECOND_KEYBOARD)
	check(scheme.keyboard_of("p3") == ControlScheme.SECOND_KEYBOARD
			and scheme.keyboard_of("p2") == ControlScheme.NO_KEYBOARD
			and scheme.slot_of_keyboard(ControlScheme.FIRST_KEYBOARD) == "",
			"a slot holds one layout at a time")
	scheme.set_keyboard("p3", ControlScheme.NO_KEYBOARD)
	check(scheme.slot_of_keyboard(ControlScheme.SECOND_KEYBOARD) == "", "or none")
	scheme.set_keyboard("p3", 2)
	scheme.set_keyboard("p9", ControlScheme.FIRST_KEYBOARD)
	check(scheme.keyboard_of("p3") == ControlScheme.NO_KEYBOARD and changes.size() == 3,
			"a layout or a slot there is not changes nothing")
	_check_rules(scheme, "after moving the layouts")


func test_gamepads_go_to_the_first_slots_that_have_none() -> void:
	var scheme := _new_scheme()
	var changes := []
	scheme.devices_changed.connect(func() -> void: changes.append("devices"))
	scheme.gamepad_connected(24, "Xbox Controller", XBOX_GUID)
	check(scheme.gamepad_of("p1") == 24 and scheme.slot_of_gamepad(24) == "p1",
			"the first gamepad goes to player 1, who keeps his keys")
	check(scheme.keyboard_of("p1") == ControlScheme.FIRST_KEYBOARD
			and scheme.device_text("p1") == "Keyboard, first layout and Xbox Controller",
			"and it is named in what he plays with")
	scheme.gamepad_connected(21, "PS5 Controller", PLAYSTATION_GUID)
	scheme.gamepad_connected(23, "", OTHER_GUID)
	scheme.gamepad_connected(22, "Nintendo Switch Pro Controller", NINTENDO_GUID)
	scheme.gamepad_connected(25, "Fifth Gamepad", OTHER_GUID)
	check(scheme.gamepad_of("p2") == 21 and scheme.gamepad_of("p3") == 23
			and scheme.gamepad_of("p4") == 22,
			"the next ones go to the next slots, in the order in which they appear")
	check(scheme.slot_of_gamepad(25) == "" and scheme.gamepads() == [24, 21, 23, 22, 25],
			"a fifth one is known but nobody holds it")
	check(scheme.has_working_device("p3") and scheme.has_working_device("p4"),
			"a slot with a gamepad can play")
	check(scheme.gamepad_name(21) == "PS5 Controller" and scheme.gamepad_name(23) == "Gamepad"
			and scheme.gamepad_name(99) == "Gamepad", "a gamepad has the name it reports, if any")
	check(scheme.gamepad_style(24) == ControlInput.Style.XBOX
			and scheme.gamepad_style(22) == ControlInput.Style.NINTENDO
			and scheme.gamepad_style(99) == ControlInput.Style.NEUTRAL, "and a style")
	check(_mapped("p3_pass") == ["%s@23" % _button(JOY_BUTTON_A)]
			and _mapped("p1_pass") == ["%s@-1" % _key(KEY_J), "%s@24" % _button(JOY_BUTTON_A)]
			and _mapped("p4_up") == ["%s@22" % ControlInput.axis(JOY_AXIS_LEFT_Y, false),
			"%s@22" % _button(JOY_BUTTON_DPAD_UP)],
			"each slot's buttons answer to its own gamepad")
	check(changes.size() == 5, "every arrival is announced")
	scheme.gamepad_connected(25, "Fifth Gamepad", OTHER_GUID)
	check(changes.size() == 5 and scheme.gamepads().size() == 5,
			"a gamepad that is known already is not news")

	var together := _new_scheme()
	var pads: Array[Dictionary] = [
		{"device": 3, "name": "Xbox Controller", "guid": XBOX_GUID},
		{"device": 1, "name": "PS5 Controller", "guid": PLAYSTATION_GUID},
		{"device": 3, "name": "Twice", "guid": OTHER_GUID},
		{"name": "Without a number", "guid": OTHER_GUID},
	]
	together.set_gamepads(pads)
	check(together.gamepads() == [3, 1] and together.gamepad_of("p1") == 3
			and together.gamepad_of("p2") == 1,
			"several gamepads can be reported at once; what makes no sense is left out")


func test_a_slot_whose_gamepad_is_pulled_out_waits_for_it() -> void:
	var scheme := _new_scheme()
	scheme.gamepad_connected(31, "Xbox Controller", XBOX_GUID)
	scheme.gamepad_connected(32, "PS5 Controller", PLAYSTATION_GUID)
	scheme.gamepad_connected(33, "Nintendo Switch Pro Controller", NINTENDO_GUID)
	var changes := []
	scheme.devices_changed.connect(func() -> void: changes.append("devices"))
	scheme.gamepad_disconnected(33)
	check(scheme.gamepad_of("p3") == ControlScheme.NO_GAMEPAD
			and not scheme.has_working_device("p3") and scheme.gamepads() == [31, 32],
			"a slot whose only device is pulled out cannot play")
	check(_mapped("p3_pass").is_empty() and scheme.help_lines("p3")
			== PackedStringArray(["Player 3:  no keyboard and no gamepad"]),
			"its actions are triggered by nothing")
	check(scheme.takes_gamepads("p3") and changes == ["devices"], "the loss is announced")
	scheme.gamepad_disconnected(33)
	check(changes == ["devices"], "once")
	scheme.gamepad_connected(37, "Nintendo Switch Pro Controller", NINTENDO_GUID)
	check(scheme.gamepad_of("p3") == 37 and scheme.has_working_device("p3")
			and _mapped("p3_pass") == ["%s@37" % _button(JOY_BUTTON_A)],
			"when it returns, under whatever number, the slot plays again")

	scheme.gamepad_disconnected(31)
	scheme.gamepad_disconnected(32)
	check(scheme.has_working_device("p1") and scheme.gamepad_of("p1") == ControlScheme.NO_GAMEPAD
			and _mapped("p1_pass") == ["%s@-1" % _key(KEY_J)],
			"a slot that also holds a keyboard layout plays on with that")
	scheme.gamepad_connected(38, "PS5 Controller", PLAYSTATION_GUID)
	check(scheme.gamepad_of("p2") == 38 and scheme.gamepad_of("p1") == ControlScheme.NO_GAMEPAD,
			"a gamepad that returns goes to the slot it had, not to the first empty one")
	scheme.gamepad_connected(39, "Unknown Gamepad", OTHER_GUID)
	check(scheme.gamepad_of("p1") == 39,
			"a gamepad nobody had goes to the first slot that waits for one")
	scheme.gamepad_connected(40, "Xbox Controller", XBOX_GUID)
	check(scheme.gamepad_of("p4") == 40 and scheme.gamepad_of("p1") == 39,
			"and the one that slot had before then has to go elsewhere")

	var same := _new_scheme()
	same.gamepad_connected(1, "Xbox Controller", XBOX_GUID)
	same.gamepad_connected(2, "Xbox Controller", XBOX_GUID)
	same.gamepad_disconnected(2)
	same.gamepad_connected(5, "Xbox Controller", XBOX_GUID)
	check(same.gamepad_of("p1") == 1 and same.gamepad_of("p2") == 5,
			"of two gamepads of the same kind, the one that returns goes to the empty slot")
	var pads: Array[Dictionary] = [
		{"device": 5, "name": "PS5 Controller", "guid": PLAYSTATION_GUID}]
	same.set_gamepads(pads)
	check(same.gamepad_of("p1") == 5 and same.gamepad_of("p2") == ControlScheme.NO_GAMEPAD
			and same.gamepad_style(5) == ControlInput.Style.PLAYSTATION,
			"a number that now stands for another gamepad is a new gamepad")


func test_a_player_can_give_a_slot_another_gamepad() -> void:
	var scheme := _new_scheme()
	scheme.gamepad_connected(51, "Xbox Controller", XBOX_GUID)
	var changes := []
	scheme.devices_changed.connect(func() -> void: changes.append("devices"))
	scheme.set_gamepad("p2", 51)
	check(scheme.gamepad_of("p2") == 51 and scheme.gamepad_of("p1") == ControlScheme.NO_GAMEPAD,
			"a gamepad that is given to a slot is taken from the one that held it")
	check(_mapped("p1_pass") == ["%s@-1" % _key(KEY_J)]
			and _mapped("p2_pass") == ["%s@-1" % _key(KEY_KP_1), "%s@51" % _button(JOY_BUTTON_A)],
			"and the input map follows")
	check(changes == ["devices"], "the change is announced")
	scheme.gamepad_connected(52, "PS5 Controller", PLAYSTATION_GUID)
	check(scheme.gamepad_of("p1") == 52, "the slot that lost it takes the next one")
	scheme.set_gamepad("p1", 51)
	check(scheme.gamepad_of("p1") == 51 and scheme.gamepad_of("p2") == 52,
			"two slots that each hold one swap")
	scheme.gamepad_disconnected(51)
	scheme.gamepad_disconnected(52)
	scheme.gamepad_connected(53, "PS5 Controller", PLAYSTATION_GUID)
	scheme.gamepad_connected(54, "Xbox Controller", XBOX_GUID)
	check(scheme.gamepad_of("p1") == 54 and scheme.gamepad_of("p2") == 53,
			"and each gets its own back after both were pulled out")

	scheme.set_gamepad("p1", ControlScheme.NO_GAMEPAD)
	check(not scheme.takes_gamepads("p1") and scheme.gamepad_of("p1") == ControlScheme.NO_GAMEPAD
			and scheme.gamepad_of("p3") == 54,
			"a slot that shall have none gives its gamepad to the next slot")
	scheme.gamepad_connected(55, "Another Gamepad", OTHER_GUID)
	check(scheme.gamepad_of("p1") == ControlScheme.NO_GAMEPAD and scheme.gamepad_of("p4") == 55,
			"and takes none that appears")
	scheme.gamepad_connected(56, "Yet Another Gamepad", OTHER_GUID)
	scheme.set_gamepad("p1", ControlScheme.ANY_GAMEPAD)
	check(scheme.takes_gamepads("p1") and scheme.gamepad_of("p1") == 56,
			"until it may again, and gets one nobody holds")
	var count := changes.size()
	scheme.set_gamepad("p1", 77)
	scheme.set_gamepad("p9", 56)
	check(scheme.gamepad_of("p1") == 56 and changes.size() == count,
			"a gamepad or a slot there is not changes nothing")


func test_dead_zones_and_rumble_are_settings() -> void:
	var scheme := _new_scheme()
	var changes := []
	scheme.settings_changed.connect(func() -> void: changes.append("settings"))
	scheme.set_stick_dead_zone("p1", 0.4)
	check(is_equal_approx(scheme.stick_dead_zone("p1"), 0.4)
			and is_equal_approx(scheme.stick_dead_zone("p2"), ControlScheme.DEFAULT_DEAD_ZONE),
			"a slot has its own dead zone")
	for move in ControlScheme.MOVES:
		check(is_equal_approx(InputMap.action_get_deadzone("p1_" + move), 0.4)
				and is_equal_approx(InputMap.action_get_deadzone("p2_" + move), 0.25),
				"which the input map uses for moving %s" % move)
	check(is_equal_approx(InputMap.action_get_deadzone("p1_sprint"),
			ControlScheme.BUTTON_THRESHOLD),
			"but not for buttons")
	scheme.set_stick_dead_zone("p1", 3.0)
	check(is_equal_approx(scheme.stick_dead_zone("p1"), ControlScheme.MAX_DEAD_ZONE),
			"it cannot be so large that the stick does nothing")
	scheme.set_stick_dead_zone("p1", -1.0)
	check(is_equal_approx(scheme.stick_dead_zone("p1"), ControlScheme.MIN_DEAD_ZONE),
			"nor so small that the stick drifts")
	check(changes.size() == 3, "each change is announced")

	check(not scheme.rumble("p1", ControlScheme.Rumble.GOAL), "without a gamepad nothing rumbles")
	scheme.gamepad_connected(63, "Some Gamepad", OTHER_GUID)
	for occasion: ControlScheme.Rumble in ControlScheme.Rumble.values():
		Input.stop_joy_vibration(63)
		check(scheme.rumble("p1", occasion),
				"the gamepad of the slot rumbles on occasion %d" % occasion)
		check(Input.get_joy_vibration_strength(63) != Vector2.ZERO
				and Input.get_joy_vibration_duration(63) > 0.05
				and Input.get_joy_vibration_duration(63) < 0.5, "noticeably, and for a moment")
	check(not scheme.rumble("p2", ControlScheme.Rumble.FOUL)
			and not scheme.rumble("", ControlScheme.Rumble.GOAL)
			and not scheme.rumble("p9", ControlScheme.Rumble.FOUL),
			"a slot without a gamepad, the computer and a slot there is not do not rumble")
	scheme.set_rumble_enabled(false)
	check(not scheme.is_rumble_enabled() and Input.get_joy_vibration_strength(63) == Vector2.ZERO,
			"switching the rumble off stops it")
	check(not scheme.rumble("p1", ControlScheme.Rumble.TACKLE)
			and Input.get_joy_vibration_strength(63) == Vector2.ZERO, "and keeps it off")
	scheme.set_rumble_enabled(true)
	check(scheme.rumble("p1", ControlScheme.Rumble.TACKLE), "until it is switched on again")
	Input.stop_joy_vibration(63)
	check(changes.size() == 5, "which is announced too")


func test_the_help_shows_what_is_bound_now() -> void:
	var scheme := _new_scheme()
	check(scheme.help_lines("p1") == PackedStringArray(["Player 1, keyboard:  move W A S D  ·  "
			+ "pass J  ·  shoot K  ·  sprint L or Shift  ·  switch Space"]),
			"player 1 reads his keys (%s)" % scheme.help_lines("p1"))
	check(scheme.help_lines("p2") == PackedStringArray(["Player 2, keyboard:  move Arrow keys  ·  "
			+ "pass Num 1  ·  shoot Num 2  ·  sprint Num 3  ·  switch Num 0"]),
			"player 2 reads his (%s)" % scheme.help_lines("p2"))
	check(scheme.help_lines("p3") == PackedStringArray(["Player 3:  no keyboard and no gamepad"]),
			"a slot without a device says so")
	check(scheme.help_lines("p5").is_empty(), "a slot there is not says nothing")
	scheme.bind("p1", "pass", _key(KEY_K), TAKE_OVER)
	scheme.bind("p1", "up", _key(KEY_T))
	check(scheme.help_lines("p1")[0] == "Player 1, keyboard:  move T A S D  ·  pass K  ·  shoot J"
			+ "  ·  sprint L or Shift  ·  switch Space",
			"keys that were changed are shown as they are now (%s)" % scheme.help_lines("p1"))
	scheme.gamepad_connected(73, "Xbox Controller", XBOX_GUID)
	check(scheme.help_lines("p1").size() == 2 and scheme.help_lines("p1")[1]
			== "Player 1, gamepad:  move Left stick or D-pad  ·  pass A  ·  shoot B or X"
			+ "  ·  sprint RB or RT  ·  switch LB or Y",
			"a gamepad adds a line in its own words (%s)" % scheme.help_lines("p1"))
	for line in scheme.help_lines("p1"):
		check(line.split(ControlScheme.HELP_DOT).size() == 5,
				"a line can be broken between its five parts")
	scheme.gamepad_connected(74, "PS5 Controller", PLAYSTATION_GUID)
	scheme.set_gamepad("p3", 74)
	scheme.bind("p3", "left", ControlInput.axis(JOY_AXIS_RIGHT_X, false))
	check(scheme.help_lines("p3") == PackedStringArray(["Player 3, gamepad:  move up Left stick "
			+ "up or D-pad up, down Left stick down or D-pad down, left Right stick left, right "
			+ "Left stick right or D-pad right  ·  pass Cross  ·  shoot Circle or Square  ·  "
			+ "sprint R1 or R2  ·  switch L1 or Triangle"]),
			"directions that do not make a stick are listed one by one (%s)"
			% scheme.help_lines("p3"))
	for move: String in ["up", "down", "left", "right"]:
		scheme.bind("p3", move, ControlInput.axis(
				JOY_AXIS_RIGHT_Y if move in ["up", "down"] else JOY_AXIS_RIGHT_X,
				move in ["down", "right"]))
	check(scheme.help_lines("p3")[0].begins_with("Player 3, gamepad:  move Right stick  ·  pass"),
			"four directions of one stick are that stick (%s)" % scheme.help_lines("p3"))


func test_changes_are_saved_and_read_again() -> void:
	_remove_test_file()
	var game_file := _game_file_state()
	var scheme := _new_scheme()
	check(scheme.save_path == "", "a new scheme saves nowhere")
	scheme.bind("p1", "pass", _key(KEY_P))
	check(not FileAccess.file_exists(TEST_FILE), "so changing it writes no file")
	check(not scheme.load_from(TEST_FILE), "a file that is not there is not read")
	check(scheme.save_path == TEST_FILE and scheme.keys_of("p1", "pass") == [_key(KEY_J)],
			"which leaves the scheme as at the start")
	check(not FileAccess.file_exists(TEST_FILE), "reading writes nothing")
	scheme.gamepad_connected(81, "Xbox Controller", XBOX_GUID)
	scheme.gamepad_connected(82, "PS5 Controller", PLAYSTATION_GUID)
	check(not FileAccess.file_exists(TEST_FILE), "nor does a gamepad that is plugged in")
	scheme.bind("p1", "pass", _key(KEY_P))
	check(FileAccess.file_exists(TEST_FILE), "the first change is saved at once")
	scheme.bind("p1", "shoot", _key(KEY_KP_2), TAKE_OVER)
	scheme.bind("p2", "sprint", _button(JOY_BUTTON_B), TAKE_OVER)
	scheme.bind("p3", "switch", ControlInput.axis(JOY_AXIS_TRIGGER_LEFT, true))
	scheme.set_keyboard("p4", ControlScheme.SECOND_KEYBOARD)
	scheme.set_gamepad("p3", 82)
	scheme.set_gamepad("p4", ControlScheme.NO_GAMEPAD)
	scheme.set_stick_dead_zone("p2", 0.35)
	scheme.set_rumble_enabled(false)
	_check_rules(scheme, "before saving")

	var again := ControlScheme.new()
	check(again.load_from(TEST_FILE), "another scheme reads the file")
	check(JSON.stringify(again.to_dict()) == JSON.stringify(scheme.to_dict()),
			"and is the same as the one that wrote it")
	check(again.keys_of("p1", "pass") == [_key(KEY_P)]
			and again.keys_of("p1", "shoot") == [_key(KEY_KP_2)]
			and again.keys_of("p4", "shoot") == [_key(KEY_K)]
			and again.buttons_of("p2", "sprint") == [_button(JOY_BUTTON_B)]
			and again.buttons_of("p3", "switch") 
			== [ControlInput.axis(JOY_AXIS_TRIGGER_LEFT, true)],
			"keys and buttons are back")
	check(again.keyboard_of("p4") == ControlScheme.SECOND_KEYBOARD
			and again.keyboard_of("p2") == ControlScheme.NO_KEYBOARD
			and not again.takes_gamepads("p4") and again.takes_gamepads("p3"),
			"and so is who holds what")
	check(is_equal_approx(again.stick_dead_zone("p2"), 0.35) and not again.is_rumble_enabled(),
			"and the settings")
	check(_mapped("p1_pass") == ["%s@-1" % _key(KEY_P)]
			and _mapped("p4_shoot") == ["%s@-1" % _key(KEY_K)] and _mapped("p2_shoot").is_empty(),
			"the input map has what was read")
	_check_rules(again, "after reading")

	# The next time the game runs, the gamepads appear the other way round.
	again.gamepad_connected(0, "PS5 Controller", PLAYSTATION_GUID)
	again.gamepad_connected(1, "Xbox Controller", XBOX_GUID)
	check(again.gamepad_of("p3") == 0 and again.gamepad_of("p1") == 1
			and again.gamepad_of("p4") == ControlScheme.NO_GAMEPAD,
			"a slot gets the gamepad the player chose for it, the others what is left")
	var first_in_frame := ControlScheme.new()
	var pads: Array[Dictionary] = [
		{"device": 0, "name": "Xbox Controller", "guid": XBOX_GUID},
		{"device": 1, "name": "PS5 Controller", "guid": PLAYSTATION_GUID}]
	first_in_frame.set_gamepads(pads)
	first_in_frame.load_from(TEST_FILE)
	check(first_in_frame.gamepad_of("p3") == 1 and first_in_frame.gamepad_of("p1") == 0,
			"also if the gamepads were there before the file was read")

	# A gamepad that reports no id is known by its name, whatever is in it.
	again.gamepad_connected(7, "Manette \"sans fil\" №2 é", "")
	again.set_gamepad("p2", 7)
	var later := ControlScheme.new()
	check(later.load_from(TEST_FILE), "a file with the name of a gamepad in it is read")
	later.gamepad_connected(4, "Manette sans fil", "")
	later.gamepad_connected(5, "Manette \"sans fil\" №2 é", "")
	check(later.gamepad_of("p2") == 5 and later.gamepad_of("p1") == 4
			and later.gamepad_name(5) == "Manette \"sans fil\" №2 é",
			"and the gamepad of that name goes to the slot it was chosen for")
	check(_game_file_state() == game_file and _game_file() != TEST_FILE,
			"none of this touched the file of the game")
	_remove_test_file()


func test_a_file_that_cannot_be_read_gives_the_controls_of_the_start() -> void:
	var fresh := JSON.stringify(ControlScheme.new().to_dict())
	var good := ControlScheme.new().to_dict()
	good["rumble"] = false
	var older := good.duplicate(true)
	older["version"] = ControlScheme.VERSION - 1
	var newer := good.duplicate(true)
	newer["version"] = ControlScheme.VERSION + 1
	var unnumbered := good.duplicate(true)
	unnumbered.erase("version")
	var misnumbered := good.duplicate(true)
	misnumbered["version"] = [1]
	var contents := {
		"an empty file": "",
		"a file that was cut off": JSON.stringify(good).left(200),
		"a file with something else in it": "[controls]\nrumble=false\n",
		"a list": "[1, 2, 3]",
		"a number": "1",
		"a file of an older version": JSON.stringify(older),
		"a file of a newer version": JSON.stringify(newer),
		"a file without a version": JSON.stringify(unnumbered),
		"a file with a list for a version": JSON.stringify(misnumbered),
	}
	for what: String in contents:
		_write_test_file(contents[what])
		var scheme := ControlScheme.new()
		check(not scheme.load_from(TEST_FILE), "%s is not read" % what)
		check(JSON.stringify(scheme.to_dict()) == fresh,
				"after %s everything is as at the start" % what)
		check(FileAccess.get_file_as_string(TEST_FILE) == contents[what],
				"%s is left as it is" % what)

	var bytes := PackedByteArray()
	for index in 600:
		bytes.append((index * 37 + 200) % 256)
	for what: String in ["bytes of all kinds", "text that is not ASCII"]:
		var file := FileAccess.open(TEST_FILE, FileAccess.WRITE)
		if what == "bytes of all kinds":
			file.store_buffer(bytes)
		else:
			file.store_string(JSON.stringify(good).replace("rumble", "rümble"))
		file.close()
		var scheme := ControlScheme.new()
		check(not scheme.load_from(TEST_FILE), "%s are not read" % what)
		check(JSON.stringify(scheme.to_dict()) == fresh,
				"after %s everything is as at the start" % what)

	_write_test_file(JSON.stringify(good))
	var scheme := ControlScheme.new()
	check(scheme.load_from(TEST_FILE) and not scheme.is_rumble_enabled(),
			"the same file in one piece and of this version is read")
	scheme.load_from("user://test_controls_that_are_not_there.json")
	check(scheme.is_rumble_enabled(), "and reading a file that is not there forgets it again")
	_remove_test_file()


func test_a_file_that_cannot_be_read_is_said_and_kept() -> void:
	var kept_as := SavedFile.aside(TEST_FILE)
	check(kept_as.get_file() == "test_controls.damaged.json", "nothing is left of earlier tests")
	var scheme := ControlScheme.new()
	_remove_test_file()
	check(not scheme.load_from(TEST_FILE) and scheme.problem == "",
			"that there is no file yet is no problem")
	var cut := JSON.stringify(scheme.to_dict()).left(200)
	_write_test_file(cut)
	scheme.load_from(TEST_FILE)
	check(scheme.problem == ControlScheme.UNREADABLE % kept_as.get_file(),
			"a file that cannot be read is one (%s)" % scheme.problem)
	scheme.set_rumble_enabled(false)
	check(scheme.problem == "" and FileAccess.get_file_as_string(kept_as) == cut,
			"with the first change it is kept under another name")
	var again := ControlScheme.new()
	check(again.load_from(TEST_FILE) and not again.is_rumble_enabled() and again.problem == "",
			"and the change is saved in its place")
	DirAccess.remove_absolute(kept_as)
	_remove_test_file()


func test_controls_that_cannot_be_saved_say_so() -> void:
	var scheme := ControlScheme.new()
	_remove_test_file()
	scheme.load_from(TEST_FILE)
	scheme.set_stick_dead_zone("p1", 0.4)
	# A folder where the draft should go keeps it from being written.
	DirAccess.make_dir_absolute(TEST_FILE + SavedFile.DRAFT)
	scheme.set_rumble_enabled(false)
	check(scheme.problem == ControlScheme.NOT_SAVED and not scheme.is_rumble_enabled(),
			"a change that cannot be saved counts all the same, but the scheme knows")
	var again := ControlScheme.new()
	check(again.load_from(TEST_FILE) and again.is_rumble_enabled()
			and is_equal_approx(again.stick_dead_zone("p1"), 0.4),
			"what was saved before is still there")
	DirAccess.remove_absolute(TEST_FILE + SavedFile.DRAFT)
	scheme.set_stick_dead_zone("p1", 0.3)
	check(scheme.problem == "" and again.load_from(TEST_FILE) and not again.is_rumble_enabled(),
			"the next change saves everything")
	_remove_test_file()


func test_a_file_that_is_partly_wrong_keeps_what_makes_sense() -> void:
	var fresh := ControlScheme.new().to_dict()
	var data := ControlScheme.new().to_dict()
	data["rumble"] = "no"
	data["keyboards"][0]["pass"] = [_key(KEY_P)]
	data["slots"]["p1"]["dead_zone"] = 0.4
	data["slots"]["p1"]["buttons"].erase("pass")
	data["slots"]["p2"]["keyboard"] = "first"
	data["slots"]["p2"]["dead_zone"] = 7
	data["slots"]["p2"]["buttons"]["pass"] = [_button(JOY_BUTTON_Y)]
	data["slots"]["p3"] = "nothing"
	data["slots"]["p4"]["keyboard"] = "third"
	data["slots"]["p4"]["gamepad"] = "chosen"
	data["slots"]["p4"]["dead_zone"] = "wide"
	data["slots"]["p4"]["buttons"]["pass"] = [_button(JOY_BUTTON_BACK)]
	data["slots"]["p5"] = data["slots"]["p1"]
	data["something"] = "else"
	_write_test_file(JSON.stringify(data))
	var scheme := ControlScheme.new()
	check(scheme.load_from(TEST_FILE), "a file of this version is read")
	check(scheme.is_rumble_enabled(), "a setting that is no setting stays as at the start")
	check(scheme.keys_of("p1", "pass") == [_key(KEY_P)], "keys that make sense are taken over")
	check(is_equal_approx(scheme.stick_dead_zone("p1"), 0.4)
			and scheme.to_dict()["slots"]["p1"]["buttons"] == fresh["slots"]["p1"]["buttons"],
			"a slot keeps its dead zone even if its buttons are incomplete and start anew")
	check(scheme.keyboard_of("p1") == ControlScheme.FIRST_KEYBOARD
			and scheme.keyboard_of("p2") == ControlScheme.NO_KEYBOARD,
			"a layout two slots claim stays with the first")
	check(is_equal_approx(scheme.stick_dead_zone("p2"), ControlScheme.MAX_DEAD_ZONE),
			"a dead zone that is too large is cut down")
	check(scheme.to_dict()["slots"]["p2"]["buttons"] == fresh["slots"]["p2"]["buttons"],
			"buttons of which one is used twice start anew")
	check(scheme.to_dict()["slots"]["p3"] == fresh["slots"]["p3"],
			"a slot that is no slot starts anew")
	check(scheme.keyboard_of("p4") == ControlScheme.NO_KEYBOARD and scheme.takes_gamepads("p4")
			and scheme.to_dict()["slots"]["p4"]["gamepad"] == "any"
			and is_equal_approx(scheme.stick_dead_zone("p4"), ControlScheme.DEFAULT_DEAD_ZONE)
			and scheme.buttons_of("p4", "pass") == [_button(JOY_BUTTON_BACK)],
			"each thing a slot says is judged by itself")
	_check_rules(scheme, "after reading a file that is partly wrong")

	var wrong_keys := {
		"a key that is used twice": [_key(KEY_K)],
		"a key of the other layout": [_key(KEY_KP_1)],
		"a key of the match": [_key(KEY_F1)],
		"a button among the keys": [_button(JOY_BUTTON_A)],
		"an action without a key": [],
		"too many keys": [_key(KEY_1), _key(KEY_2), _key(KEY_3), _key(KEY_4), _key(KEY_5)],
		"a key that is no input": ["key:pass"],
		"a key that is a number": [74],
		"keys that are no list": "key:74",
	}
	for what: String in wrong_keys:
		data = ControlScheme.new().to_dict()
		data["keyboards"][1]["shoot"] = [_key(KEY_M)]
		data["keyboards"][0]["pass"] = wrong_keys[what]
		_write_test_file(JSON.stringify(data))
		scheme = ControlScheme.new()
		check(scheme.load_from(TEST_FILE)
				and scheme.to_dict()["keyboards"] == fresh["keyboards"],
				"with %s, both layouts start anew" % what)
	for keyboards: Variant in [[], [fresh["keyboards"][0]], "none", [1, 2]]:
		data = ControlScheme.new().to_dict()
		data["keyboards"] = keyboards
		data["slots"] = [1, 2]
		_write_test_file(JSON.stringify(data))
		scheme = ControlScheme.new()
		check(scheme.load_from(TEST_FILE) and JSON.stringify(scheme.to_dict())
				== JSON.stringify(fresh),
				"layouts and slots that are none start anew (%s)" % [keyboards])
	_remove_test_file()


func test_the_game_reads_its_controls_when_it_starts() -> void:
	var saved := ControlScheme.new()
	saved.save_path = TEST_FILE
	saved.bind("p1", "pass", _key(KEY_P))
	saved.set_rumble_enabled(false)
	var script: GDScript = load("res://input/input_actions.gd")
	check(_game_file() == "user://controls.json" and _game_file() != TEST_FILE,
			"the game keeps its controls in a file of its own")
	var actions: Node = script.new()
	actions.save_path = TEST_FILE
	actions._ready()
	var scheme: ControlScheme = actions.scheme
	check(scheme.save_path == TEST_FILE and scheme.keys_of("p1", "pass") == [_key(KEY_P)]
			and not scheme.is_rumble_enabled(), "what was saved is there when the game starts")
	# A gamepad that is plugged into the machine of the tests adds its buttons.
	check(_mapped("p1_pass").has("%s@-1" % _key(KEY_P))
			and not _mapped("p1_pass").has("%s@-1" % _key(KEY_J))
			and InputMap.has_action("match_restart") and InputMap.has_action("p4_switch"),
			"and in the input map")
	check(Input.joy_connection_changed.is_connected(actions._on_joy_connection_changed),
			"and the game hears of gamepads that come and go")
	actions.free()
	_remove_test_file()
	var fresh := ControlScheme.new()
	fresh.apply()
	check(_mapped("p1_pass") == ["%s@-1" % _key(KEY_J)], "a new scheme can take the input map over")


func test_the_match_can_be_loaded_before_the_singletons_are_there() -> void:
	# The tests run before the game's singletons exist. A script that names
	# InputActions instead of looking it up does not compile then.
	for path: String in ["res://match/match_hud.gd", "res://match/match_scene.gd"]:
		var script: GDScript = load(path)
		check(script != null and script.can_instantiate(), "%s can be loaded" % path)
