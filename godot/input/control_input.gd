# SPDX-License-Identifier: GPL-2.0-or-later
class_name ControlInput
extends RefCounted
## One thing a player can press to trigger an action, written as a short text
## so that it can be compared and saved.
##
## "key:74" is a key, by its position on the keyboard. "button:0" is a button
## of a gamepad. "axis:5:+" is one direction of a stick or a trigger. This
## class makes such texts, turns them into input events and back, and names
## them the way a player would.

## How the buttons of a gamepad are named.
enum Style { NEUTRAL, XBOX, PLAYSTATION, NINTENDO }

## An axis has to be pushed this far to count as pressed when a player is
## asked for a new button.
const AXIS_PRESSED := 0.7

## Keys that are called the same on every keyboard layout.
const KEY_TEXTS := {
	KEY_UP: "Up arrow", KEY_DOWN: "Down arrow", KEY_LEFT: "Left arrow", KEY_RIGHT: "Right arrow",
	KEY_SPACE: "Space", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt",
	KEY_ENTER: "Enter", KEY_TAB: "Tab", KEY_BACKSPACE: "Backspace", KEY_ESCAPE: "Escape",
	KEY_CAPSLOCK: "Caps Lock", KEY_INSERT: "Insert", KEY_DELETE: "Delete", KEY_HOME: "Home",
	KEY_END: "End", KEY_PAGEUP: "Page Up", KEY_PAGEDOWN: "Page Down",
	KEY_KP_0: "Num 0", KEY_KP_1: "Num 1", KEY_KP_2: "Num 2", KEY_KP_3: "Num 3", KEY_KP_4: "Num 4",
	KEY_KP_5: "Num 5", KEY_KP_6: "Num 6", KEY_KP_7: "Num 7", KEY_KP_8: "Num 8", KEY_KP_9: "Num 9",
	KEY_KP_ENTER: "Num Enter", KEY_KP_ADD: "Num +", KEY_KP_SUBTRACT: "Num -",
	KEY_KP_MULTIPLY: "Num *", KEY_KP_DIVIDE: "Num /", KEY_KP_PERIOD: "Num .",
}

## Buttons that are called the same on every gamepad.
const BUTTON_TEXTS := {
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
	JOY_BUTTON_GUIDE: "Home button", JOY_BUTTON_PADDLE1: "Paddle 1", JOY_BUTTON_PADDLE2: "Paddle 2",
	JOY_BUTTON_PADDLE3: "Paddle 3", JOY_BUTTON_PADDLE4: "Paddle 4",
	JOY_BUTTON_TOUCHPAD: "Touch pad",
}

## The other buttons, by the style of the gamepad. Godot numbers the four
## buttons on the right by where they are: A is the bottom one, B the right
## one, X the left one and Y the top one, whatever is printed on them.
const STYLE_BUTTON_TEXTS := {
	Style.NEUTRAL: {
		JOY_BUTTON_A: "Bottom button", JOY_BUTTON_B: "Right button",
		JOY_BUTTON_X: "Left button", JOY_BUTTON_Y: "Top button",
		JOY_BUTTON_LEFT_SHOULDER: "Left shoulder", JOY_BUTTON_RIGHT_SHOULDER: "Right shoulder",
		JOY_BUTTON_LEFT_STICK: "Left stick button", JOY_BUTTON_RIGHT_STICK: "Right stick button",
		JOY_BUTTON_BACK: "Select", JOY_BUTTON_START: "Start",
	},
	Style.XBOX: {
		JOY_BUTTON_A: "A button", JOY_BUTTON_B: "B button",
		JOY_BUTTON_X: "X button", JOY_BUTTON_Y: "Y button",
		JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
		JOY_BUTTON_BACK: "View button", JOY_BUTTON_START: "Menu button",
		JOY_BUTTON_MISC1: "Share button",
	},
	Style.PLAYSTATION: {
		JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle",
		JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
		JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options",
	},
	Style.NINTENDO: {
		JOY_BUTTON_A: "B button", JOY_BUTTON_B: "A button",
		JOY_BUTTON_X: "Y button", JOY_BUTTON_Y: "X button",
		JOY_BUTTON_LEFT_SHOULDER: "L button", JOY_BUTTON_RIGHT_SHOULDER: "R button",
		JOY_BUTTON_LEFT_STICK: "Left stick button", JOY_BUTTON_RIGHT_STICK: "Right stick button",
		JOY_BUTTON_BACK: "Minus", JOY_BUTTON_START: "Plus",
		JOY_BUTTON_MISC1: "Capture button",
	},
}

## The two triggers, left and right, by the style of the gamepad.
const TRIGGER_TEXTS := {
	Style.NEUTRAL: ["Left trigger", "Right trigger"],
	Style.XBOX: ["LT", "RT"],
	Style.PLAYSTATION: ["L2", "R2"],
	Style.NINTENDO: ["ZL", "ZR"],
}

## Words in the name of a gamepad that give its style away.
const STYLE_WORDS := {
	Style.PLAYSTATION: ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"],
	Style.NINTENDO: ["nintendo", "switch pro", "joy-con", "joycon"],
	Style.XBOX: ["xbox", "x-box", "xinput", "microsoft"],
}

## USB vendor numbers of the makers of the three styles.
const STYLE_VENDORS := {
	0x045e: Style.XBOX, 0x054c: Style.PLAYSTATION, 0x057e: Style.NINTENDO,
}

## Display servers that can say what is printed on a key.
const SERVERS_WITH_KEY_LABELS: Array[String] = ["Windows", "macOS", "X11", "Wayland"]


static func key(physical_keycode: Key) -> String:
	return "key:%d" % physical_keycode


static func button(index: JoyButton) -> String:
	return "button:%d" % index


## One direction of an axis: `positive` is right or down for a stick, and
## pressed for a trigger.
static func axis(index: JoyAxis, positive: bool) -> String:
	return "axis:%d:%s" % [index, "+" if positive else "-"]


## True if the text names a key, a button or an axis there can be.
static func is_valid(input: String) -> bool:
	var parts := input.split(":")
	if parts.size() < 2 or not parts[1].is_valid_int() or parts[1].length() > 9:
		return false
	var value := parts[1].to_int()
	match parts[0]:
		"key":
			return parts.size() == 2 and value > 0
		"button":
			return parts.size() == 2 and value >= 0 and value < JOY_BUTTON_MAX
		"axis":
			return parts.size() == 3 and value >= 0 and value < JOY_AXIS_MAX \
					and (parts[2] == "+" or parts[2] == "-")
	return false


static func is_key(input: String) -> bool:
	return input.begins_with("key:")


static func is_button(input: String) -> bool:
	return input.begins_with("button:")


static func is_axis(input: String) -> bool:
	return input.begins_with("axis:")


## The number in the text: the key code, the button or the axis.
static func number(input: String) -> int:
	return input.get_slice(":", 1).to_int()


## For an axis, whether it is the direction right, down or pressed.
static func is_positive(input: String) -> bool:
	return input.get_slice(":", 2) == "+"


## The input an event stands for, or "" if it is none a player can be asked
## for: a key that goes down, a button that goes down, or an axis that is
## pushed most of the way.
static func from_event(event: InputEvent) -> String:
	if event is InputEventKey:
		var key_event: InputEventKey = event
		if key_event.physical_keycode != KEY_NONE:
			return key(key_event.physical_keycode)
	elif event is InputEventJoypadButton:
		var button_event: InputEventJoypadButton = event
		return button(button_event.button_index)
	elif event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		if absf(motion.axis_value) >= AXIS_PRESSED:
			return axis(motion.axis, motion.axis_value > 0.0)
	return ""


## The event to put into Godot's input map for this input. A key answers to
## every keyboard; a button or an axis only to the gamepad `device`.
static func to_event(input: String, device := -1) -> InputEvent:
	if is_key(input):
		var key_event := InputEventKey.new()
		key_event.device = -1
		key_event.physical_keycode = number(input) as Key
		return key_event
	if is_button(input):
		var button_event := InputEventJoypadButton.new()
		button_event.device = device
		button_event.button_index = number(input) as JoyButton
		return button_event
	var motion := InputEventJoypadMotion.new()
	motion.device = device
	motion.axis = number(input) as JoyAxis
	motion.axis_value = 1.0 if is_positive(input) else -1.0
	return motion


## What to call the input in front of a player: "J", "Space", "A button",
## "Left stick up". `style` only matters for the buttons of a gamepad. Where
## room is tight, `short` leaves a button that has a letter with the letter
## alone: "A".
static func text(input: String, style := Style.NEUTRAL, short := false) -> String:
	if not is_valid(input):
		return "?"
	if is_key(input):
		return _key_text(number(input) as Key)
	if is_button(input):
		var named := _button_text(number(input) as JoyButton, style)
		var letter := named.trim_suffix(" button")
		return letter if short and letter.length() == 1 else named
	return _axis_text(number(input) as JoyAxis, is_positive(input), style)


## Several inputs that do the same thing, as one text: "L or Shift".
static func texts(inputs: Array, style := Style.NEUTRAL, short := false) -> String:
	var parts := PackedStringArray()
	for input: String in inputs:
		parts.append(text(input, style, short))
	return " or ".join(parts)


## The style of a gamepad, from the name and the id Godot reports for it
## (Input.get_joy_name and Input.get_joy_guid).
static func style_of(gamepad_name: String, guid := "") -> Style:
	var lower := gamepad_name.to_lower()
	for style: Style in STYLE_WORDS:
		for word: String in STYLE_WORDS[style]:
			if lower.contains(word):
				return style
	return STYLE_VENDORS.get(_vendor_of(guid), Style.NEUTRAL)


## The vendor number inside an id of the kind SDL makes: 32 hexadecimal
## digits, of which the fifth and sixth byte are the vendor, low byte first.
static func _vendor_of(guid: String) -> int:
	if guid.length() != 32 or not guid.is_valid_hex_number():
		return 0
	return (guid.substr(10, 2) + guid.substr(8, 2)).hex_to_int()


static func _key_text(physical_keycode: Key) -> String:
	if KEY_TEXTS.has(physical_keycode):
		return KEY_TEXTS[physical_keycode]
	var label := physical_keycode
	# What is printed on the key in this place on the player's keyboard.
	if DisplayServer.get_name() in SERVERS_WITH_KEY_LABELS:
		var printed := DisplayServer.keyboard_get_label_from_physical(physical_keycode)
		if printed != KEY_NONE:
			label = printed
	if KEY_TEXTS.has(label):
		return KEY_TEXTS[label]
	# A letter, a digit or a sign: the key code is the character itself.
	if label > KEY_SPACE and label < 127:
		return String.chr(label)
	var named := OS.get_keycode_string(label)
	return named if named != "" else "Key %d" % physical_keycode


static func _button_text(index: JoyButton, style: Style) -> String:
	if BUTTON_TEXTS.has(index):
		return BUTTON_TEXTS[index]
	var by_style: Dictionary = STYLE_BUTTON_TEXTS[style]
	if by_style.has(index):
		return by_style[index]
	return "Button %d" % (index + 1)


static func _axis_text(index: JoyAxis, positive: bool, style: Style) -> String:
	match index:
		JOY_AXIS_LEFT_X:
			return "Left stick right" if positive else "Left stick left"
		JOY_AXIS_LEFT_Y:
			return "Left stick down" if positive else "Left stick up"
		JOY_AXIS_RIGHT_X:
			return "Right stick right" if positive else "Right stick left"
		JOY_AXIS_RIGHT_Y:
			return "Right stick down" if positive else "Right stick up"
		JOY_AXIS_TRIGGER_LEFT:
			return TRIGGER_TEXTS[style][0]
		JOY_AXIS_TRIGGER_RIGHT:
			return TRIGGER_TEXTS[style][1]
	return "Axis %d %s" % [index + 1, "+" if positive else "-"]
