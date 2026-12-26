# SPDX-License-Identifier: GPL-2.0-or-later
class_name ControlScheme
extends RefCounted
## Who plays with what: for each of up to four people at one machine (the
## slots "p1" to "p4") the keyboard layout and the gamepad he holds, and what
## he has to press for each action.
##
## There are two keyboard layouts, and each can be held by one slot. The keys
## belong to the layout, the buttons to the slot: a slot plays with the keys
## of the layout it holds and with its own buttons on whichever gamepad it
## holds. No key is used twice on the keyboard and no button twice in a slot,
## and every action always has a key in each layout and a button in each slot.
##
## The scheme writes all this into Godot's input map as the actions
## "<slot>_<action>", for example "p1_pass", which HumanInput reads. Every
## function that changes something does so at once and saves it. The scheme
## the game plays with is InputActions.scheme.
##
## An input is a text as ControlInput makes it: "key:74", "button:0",
## "axis:5:+".

## A key or a button was given to another action: draw lists of controls again.
signal bindings_changed
## A slot got or lost its keyboard layout or its gamepad, or a gamepad was
## plugged in or pulled out. The names of the buttons may have changed too.
signal devices_changed
## A dead zone or the rumble setting changed.
signal settings_changed
## The game waits for the player to press what `action` of `slot` shall be.
signal rebinding_started(slot: String, action: String)
## The wait is over: something was bound, refused or given up.
signal rebinding_finished(result: BindResult)

## What to do if the input a player wants is already used: leave everything
## as it is, or take it from the action that has it. An action that would be
## left with nothing gets what the other one gives up, so the two swap.
enum Conflict { REFUSE, TAKE_OVER }
## How an attempt to bind an input ended.
enum Outcome {
	## The action has its new input.
	DONE,
	## The player gave up; nothing changed.
	CANCELLED,
	## Another action has the input, and it was not to be taken from it.
	IN_USE,
	## The input is kept for something else and can never be bound.
	RESERVED,
	## There is no such slot, action or input, or the slot has no keyboard.
	NOT_POSSIBLE,
}
## Which of a slot's devices a player is asked to press something on.
enum Source { ANY, KEYBOARD, GAMEPAD }
## The occasions on which a gamepad rumbles.
enum Rumble { TACKLE, FOUL, GOAL }

## The newest form of the saved file. A file of another form is not read.
const VERSION := 1
const SLOTS: Array[String] = ["p1", "p2", "p3", "p4"]
## The actions of a slot, in the order to list them.
const ACTIONS: Array[String] = [
	"up", "down", "left", "right", "pass", "shoot", "sprint", "switch"]
const MOVES: Array[String] = ["up", "down", "left", "right"]
const ACTION_NAMES := {
	"up": "Move up", "down": "Move down", "left": "Move left", "right": "Move right",
	"pass": "Pass", "shoot": "Shoot / slide tackle", "sprint": "Sprint",
	"switch": "Switch player",
}
## What the actions other than moving are called in a line of help.
const SHORT_NAMES := {
	"pass": "pass", "shoot": "shoot", "sprint": "sprint", "switch": "switch",
}
## What stands between the parts of a line of help. A line that is too long
## for its place can be broken there.
const HELP_DOT := "  ·  "

const NO_KEYBOARD := -1
const FIRST_KEYBOARD := 0
const SECOND_KEYBOARD := 1
const KEYBOARD_NAMES: Array[String] = ["Keyboard, first layout", "Keyboard, second layout"]

## For set_gamepad(): the slot shall have no gamepad at all.
const NO_GAMEPAD := -1
## For set_gamepad(): the slot takes the next gamepad nobody holds.
const ANY_GAMEPAD := -2

const DEFAULT_DEAD_ZONE := 0.25
const MIN_DEAD_ZONE := 0.05
const MAX_DEAD_ZONE := 0.6
## How far a trigger, or a stick bound to something other than moving, has
## to be pushed to count as pressed.
const BUTTON_THRESHOLD := 0.5
## An axis that is closer to its middle than this is at rest.
const AXIS_AT_REST := 0.3

## Keys of the match itself. They cannot be bound to an action of a player.
## "match_pause" stops the match and brings up its menu.
const MATCH_KEYS := {
	"match_restart": KEY_R, "match_second_player": KEY_F2, "match_help": KEY_F1,
	"match_pause": KEY_ESCAPE,
}
## What triggers an action of the match on a gamepad as well, whichever slot
## holds it and even if none does. These cannot be bound either.
const MATCH_BUTTONS := {"match_pause": JOY_BUTTON_START}
## What a gamepad does in the menus, whichever slot holds it and even if
## none does: the button that presses what has the focus and the one that
## goes back. Godot has these two actions with keys alone, so apply() adds
## the buttons to them. In a match the same buttons are free to be bound.
const MENU_BUTTONS := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B}
## Why a key or a button cannot be bound, to end the sentence "... cannot be
## used: it ...".
const RESERVED := {
	"key:%d" % KEY_R: "starts a new match",
	"key:%d" % KEY_F2: "lets a second player join or leave",
	"key:%d" % KEY_F1: "shows the list of controls",
	"key:%d" % KEY_ESCAPE: "stops a change of the controls",
	"button:%d" % JOY_BUTTON_START: "is kept for the menu",
	"button:%d" % JOY_BUTTON_GUIDE: "belongs to the system",
}

## Weak motor, strong motor and seconds for each occasion to rumble.
const RUMBLES := {
	Rumble.TACKLE: [0.2, 0.7, 0.14],
	Rumble.FOUL: [0.5, 0.9, 0.28],
	Rumble.GOAL: [0.9, 0.5, 0.42],
}

const KEYBOARD_IDS: Array[String] = ["none", "first", "second"]
## An action cannot have more inputs of one kind than this in a saved file.
const MAX_INPUTS := 4
const MAX_FILE_BYTES := 65536
const UNREADABLE := "The saved controls cannot be read. A change leaves them as %s."
const NOT_SAVED := "The controls could not be saved."


## What an attempt to bind an input led to.
class BindResult:
	extends RefCounted
	var outcome := Outcome.NOT_POSSIBLE
	var slot := ""
	var action := ""
	## What was pressed, as an input for bind(), or "" if nothing was.
	var input := ""
	## The same as a player reads it: "K", "A button".
	var input_text := ""
	## The action that had the input before, or "" if none had.
	var other_action := ""
	## The slot of that action, or "" if it belongs to a keyboard layout that
	## no slot holds.
	var other_slot := ""
	## What that action has now, as an input, if the two swapped.
	var other_input := ""
	## A sentence for the player that says what happened.
	var message := ""

	func is_done() -> bool:
		return outcome == Outcome.DONE


## What the scheme knows about one slot.
class Slot:
	extends RefCounted
	var keyboard := -1
	## False if the player decided that the slot has no gamepad.
	var takes_gamepads := true
	## The device number of the gamepad it holds, or -1.
	var gamepad := -1
	## Which gamepad it holds or held last, to give it back when it returns.
	var gamepad_id := ""
	## True if the player gave it that gamepad himself; that is saved.
	var gamepad_chosen := false
	var buttons := {}
	var dead_zone := 0.25


## Where changes are saved, or "" to save nothing. load_from() sets it.
var save_path := ""
## A sentence for the player about the file of the controls if it could not be
## read or written the last time, or "".
var problem := ""

## The keys of the two layouts: for each action a list of inputs.
var _keys: Array[Dictionary] = []
var _slots := {}
## The gamepads that are plugged in, in the order in which they appeared.
var _gamepads: Array[int] = []
## For each of them a dictionary with "name", "id" and "style".
var _gamepad_info := {}
var _rumble := true
var _rebind_slot := ""
var _rebind_action := ""
var _rebind_source := Source.ANY
var _rebind_conflict := Conflict.REFUSE
## Axes that were at rest since the player was asked for an input. A stick
## that is already pushed then does not count until it has been let go.
var _rested_axes := {}


func _init() -> void:
	_set_defaults()


## The keys a layout comes with.
static func default_keys(keyboard: int) -> Dictionary:
	var keys := {
		"up": [KEY_W], "down": [KEY_S], "left": [KEY_A], "right": [KEY_D],
		"pass": [KEY_J], "shoot": [KEY_K], "sprint": [KEY_L, KEY_SHIFT], "switch": [KEY_SPACE],
	}
	if keyboard == SECOND_KEYBOARD:
		keys = {
			"up": [KEY_UP], "down": [KEY_DOWN], "left": [KEY_LEFT], "right": [KEY_RIGHT],
			"pass": [KEY_KP_1], "shoot": [KEY_KP_2], "sprint": [KEY_KP_3], "switch": [KEY_KP_0],
		}
	var table := {}
	for action: String in keys:
		var inputs := []
		for physical_keycode: Key in keys[action]:
			inputs.append(ControlInput.key(physical_keycode))
		table[action] = inputs
	return table


## The buttons a slot comes with.
static func default_buttons() -> Dictionary:
	return {
		"up": [ControlInput.axis(JOY_AXIS_LEFT_Y, false), ControlInput.button(JOY_BUTTON_DPAD_UP)],
		"down": [ControlInput.axis(JOY_AXIS_LEFT_Y, true),
				ControlInput.button(JOY_BUTTON_DPAD_DOWN)],
		"left": [ControlInput.axis(JOY_AXIS_LEFT_X, false),
				ControlInput.button(JOY_BUTTON_DPAD_LEFT)],
		"right": [ControlInput.axis(JOY_AXIS_LEFT_X, true),
				ControlInput.button(JOY_BUTTON_DPAD_RIGHT)],
		"pass": [ControlInput.button(JOY_BUTTON_A)],
		"shoot": [ControlInput.button(JOY_BUTTON_B), ControlInput.button(JOY_BUTTON_X)],
		"sprint": [ControlInput.button(JOY_BUTTON_RIGHT_SHOULDER),
				ControlInput.axis(JOY_AXIS_TRIGGER_RIGHT, true)],
		"switch": [ControlInput.button(JOY_BUTTON_LEFT_SHOULDER),
				ControlInput.button(JOY_BUTTON_Y)],
	}


## "Player 1" for "p1".
static func slot_name(slot: String) -> String:
	return "Player %d" % (SLOTS.find(slot) + 1)


## "Pass" for "pass".
static func action_name(action: String) -> String:
	return ACTION_NAMES.get(action, action)


## The key of the match itself that does this ("match_restart",
## "match_second_player", "match_help" or "match_pause"), as a player reads
## it.
static func match_key_text(match_action: String) -> String:
	return ControlInput.text(ControlInput.key(MATCH_KEYS[match_action]))


## The name of the input action HumanInput reads: "p1_pass".
static func input_action(slot: String, action: String) -> String:
	return "%s_%s" % [slot, action]


## The keyboard layout a slot holds: FIRST_KEYBOARD, SECOND_KEYBOARD or
## NO_KEYBOARD.
func keyboard_of(slot: String) -> int:
	var s := _slot(slot)
	return s.keyboard if s != null else NO_KEYBOARD


## The slot that holds a keyboard layout, or "".
func slot_of_keyboard(keyboard: int) -> String:
	for slot in SLOTS:
		if _slot(slot).keyboard == keyboard and keyboard != NO_KEYBOARD:
			return slot
	return ""


## The device numbers of the gamepads that are plugged in, in the order in
## which they appeared.
func gamepads() -> Array[int]:
	return _gamepads.duplicate()


## What a gamepad calls itself, or "Gamepad" if it does not say.
func gamepad_name(device: int) -> String:
	var info: Dictionary = _gamepad_info.get(device, {})
	var reported: String = info.get("name", "")
	return reported if reported != "" else "Gamepad"


## How the buttons of a gamepad are named: a ControlInput.Style.
func gamepad_style(device: int) -> ControlInput.Style:
	var info: Dictionary = _gamepad_info.get(device, {})
	return info.get("style", ControlInput.Style.NEUTRAL)


## The device number of the gamepad a slot holds, or NO_GAMEPAD. A slot whose
## gamepad was pulled out holds none until it is plugged in again.
func gamepad_of(slot: String) -> int:
	var s := _slot(slot)
	return s.gamepad if s != null else NO_GAMEPAD


## The slot that holds a gamepad, or "".
func slot_of_gamepad(device: int) -> String:
	for slot in SLOTS:
		if _slot(slot).gamepad == device and device != NO_GAMEPAD:
			return slot
	return ""


## False if the player decided that the slot has no gamepad; otherwise it is
## given one as soon as one is free.
func takes_gamepads(slot: String) -> bool:
	var s := _slot(slot)
	return s != null and s.takes_gamepads


## True if the slot holds a gamepad the player gave it himself, false if it
## holds none or one that was handed to it because nobody else had it.
func has_chosen_gamepad(slot: String) -> bool:
	var s := _slot(slot)
	return s != null and s.gamepad_chosen and s.gamepad != NO_GAMEPAD


## True if somebody can play with the slot right now: it holds a keyboard
## layout, or a gamepad that is plugged in.
func has_working_device(slot: String) -> bool:
	var s := _slot(slot)
	return s != null and (s.keyboard != NO_KEYBOARD or s.gamepad != NO_GAMEPAD)


## What a slot plays with, in words: "Keyboard, first layout and <name of the
## gamepad>".
func device_text(slot: String) -> String:
	var s := _slot(slot)
	var parts := PackedStringArray()
	if s != null and s.keyboard != NO_KEYBOARD:
		parts.append(KEYBOARD_NAMES[s.keyboard])
	if s != null and s.gamepad != NO_GAMEPAD:
		parts.append(gamepad_name(s.gamepad))
	return " and ".join(parts) if not parts.is_empty() else "No keyboard and no gamepad"


## The keys of an action in the layout the slot holds, as inputs. Empty if
## it holds none.
func keys_of(slot: String, action: String) -> Array[String]:
	var inputs: Array[String] = []
	var s := _slot(slot)
	if s != null and s.keyboard != NO_KEYBOARD and ACTIONS.has(action):
		inputs.assign(_keys[s.keyboard][action])
	return inputs


## The buttons of an action in a slot, as inputs. They are there whether a
## gamepad is plugged in or not.
func buttons_of(slot: String, action: String) -> Array[String]:
	var inputs: Array[String] = []
	var s := _slot(slot)
	if s != null and ACTIONS.has(action):
		inputs.assign(s.buttons[action])
	return inputs


## An input as the player of a slot reads it: buttons are named the way his
## gamepad names them.
func input_text(slot: String, input: String) -> String:
	return ControlInput.text(input, _style_of(_slot(slot)))


## The actions of a slot for a list of controls, in the order to show them.
## Each entry has "action" (what bind() and start_rebinding() take), "name"
## ("Pass"), "keyboard" (its keys as text, "" if the slot holds no layout)
## and "gamepad" (its buttons as text, named the way the slot's gamepad does).
func actions_of(slot: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var s := _slot(slot)
	if s == null:
		return rows
	for action in ACTIONS:
		rows.append({
			"action": action,
			"name": ACTION_NAMES[action],
			"keyboard": ControlInput.texts(_keys[s.keyboard][action]) \
					if s.keyboard != NO_KEYBOARD else "",
			"gamepad": ControlInput.texts(s.buttons[action], _style_of(s)),
		})
	return rows


## The controls of a slot in a few words, one line for each device it can be
## played with right now: "Player 1, keyboard:  move W A S D  ·  pass J ...".
## The parts of a line are joined by HELP_DOT.
func help_lines(slot: String) -> PackedStringArray:
	var lines := PackedStringArray()
	var s := _slot(slot)
	if s == null:
		return lines
	if s.keyboard != NO_KEYBOARD:
		lines.append("%s, keyboard:  %s" % [
				slot_name(slot), _summary(_keys[s.keyboard], ControlInput.Style.NEUTRAL)])
	if s.gamepad != NO_GAMEPAD:
		lines.append("%s, gamepad:  %s" % [slot_name(slot), _summary(s.buttons, _style_of(s))])
	if lines.is_empty():
		lines.append("%s:  no keyboard and no gamepad" % slot_name(slot))
	return lines


## How far a stick of the slot's gamepad has to be pushed before it counts.
func stick_dead_zone(slot: String) -> float:
	var s := _slot(slot)
	return s.dead_zone if s != null else DEFAULT_DEAD_ZONE


func is_rumble_enabled() -> bool:
	return _rumble


## Gives a slot a keyboard layout, or NO_KEYBOARD. A slot that held the
## layout before loses it.
func set_keyboard(slot: String, keyboard: int) -> void:
	var s := _slot(slot)
	if s == null or keyboard < NO_KEYBOARD or keyboard > SECOND_KEYBOARD:
		return
	var holder := _slot(slot_of_keyboard(keyboard))
	if holder != null:
		holder.keyboard = NO_KEYBOARD
	s.keyboard = keyboard
	_commit()
	devices_changed.emit()


## Gives a slot the gamepad with this device number, which a slot that held
## it before loses. NO_GAMEPAD leaves the slot without one for good, and
## ANY_GAMEPAD lets it take the next one that nobody holds.
func set_gamepad(slot: String, device: int) -> void:
	var s := _slot(slot)
	if s == null:
		return
	if device == ANY_GAMEPAD:
		s.takes_gamepads = true
		s.gamepad_chosen = false
	elif device == NO_GAMEPAD:
		s.takes_gamepads = false
		_take_gamepad_from(s)
	elif _gamepads.has(device):
		var holder := _slot(slot_of_gamepad(device))
		if holder != null:
			_take_gamepad_from(holder)
		s.takes_gamepads = true
		s.gamepad = device
		s.gamepad_id = _gamepad_info[device]["id"]
		s.gamepad_chosen = true
	else:
		return
	_assign_gamepads()
	_commit()
	devices_changed.emit()


## Sets how far a stick of the slot's gamepad has to be pushed before it
## counts, between MIN_DEAD_ZONE and MAX_DEAD_ZONE.
func set_stick_dead_zone(slot: String, dead_zone: float) -> void:
	var s := _slot(slot)
	if s == null:
		return
	s.dead_zone = clampf(dead_zone, MIN_DEAD_ZONE, MAX_DEAD_ZONE)
	_commit()
	settings_changed.emit()


func set_rumble_enabled(enabled: bool) -> void:
	_rumble = enabled
	if not enabled:
		for device in _gamepads:
			Input.stop_joy_vibration(device)
	_commit()
	settings_changed.emit()


## Makes `input` what triggers `action` of `slot`, in place of what it had: a
## key in the keyboard layout the slot holds, a button or an axis among the
## buttons of the slot. If another action of the slot, or of the slot with
## the other keyboard layout, has the input already, `on_conflict` decides;
## the result says which action that was.
func bind(slot: String, action: String, input: String,
		on_conflict := Conflict.REFUSE) -> BindResult:
	var result := BindResult.new()
	result.slot = slot
	result.action = action
	result.input = input
	var s := _slot(slot)
	if s == null or not ACTIONS.has(action) or not ControlInput.is_valid(input):
		result.message = "That cannot be bound."
		return result
	result.input_text = input_text(slot, input)
	var is_key := ControlInput.is_key(input)
	if is_key and s.keyboard == NO_KEYBOARD:
		result.message = "%s has no keyboard." % slot_name(slot)
		return result
	if RESERVED.has(input):
		result.outcome = Outcome.RESERVED
		result.message = "%s cannot be used: it %s." % [result.input_text, RESERVED[input]]
		return result

	# Keys are looked for in both layouts, buttons only in the slot's own.
	var tables: Array[Dictionary] = [s.buttons]
	var own_index := 0
	if is_key:
		tables = _keys
		own_index = s.keyboard
	var own := tables[own_index]
	var other_index := -1
	for index in tables.size():
		for candidate: String in tables[index]:
			if tables[index][candidate].has(input) \
					and not (index == own_index and candidate == action):
				other_index = index
				result.other_action = candidate
	if other_index >= 0:
		var other := tables[other_index]
		var same_slot := other_index == own_index
		result.other_slot = slot if same_slot else slot_of_keyboard(other_index)
		var holder := action_name(result.other_action)
		if not same_slot:
			holder += " of " + (slot_name(result.other_slot) if result.other_slot != "" \
					else "the other keyboard layout")
		if on_conflict == Conflict.REFUSE:
			result.outcome = Outcome.IN_USE
			result.message = "%s is already used for %s." % [result.input_text, holder]
			return result
		var given_up: String = own[action][0]
		other[result.other_action].erase(input)
		own[action] = [input]
		if other[result.other_action].is_empty():
			other[result.other_action] = [given_up]
			result.other_input = given_up
			result.message = "%s is now %s, and %s is now %s." % [action_name(action),
					result.input_text, holder, input_text(slot, given_up)]
		else:
			result.message = "%s is now %s. %s keeps %s." % [action_name(action),
					result.input_text, holder,
					ControlInput.texts(other[result.other_action], _style_of(s))]
	else:
		own[action] = [input]
		result.message = "%s is now %s." % [action_name(action), result.input_text]
	result.outcome = Outcome.DONE
	_commit()
	bindings_changed.emit()
	return result


## Waits for the player of `slot` to press what `action` shall be: the next
## key, if the slot holds a keyboard layout, or the next button or push of a
## stick on the gamepad it holds. `source` narrows that down to one of the
## two. The input is then bound as by bind(), and rebinding_finished tells
## how that went. Escape, or Start on the gamepad, gives up.
##
## Returns false, and waits for nothing, if the slot has no such device.
func start_rebinding(slot: String, action: String, source := Source.ANY,
		on_conflict := Conflict.REFUSE) -> bool:
	var s := _slot(slot)
	if s == null or not ACTIONS.has(action):
		return false
	var keyboard := s.keyboard != NO_KEYBOARD and source != Source.GAMEPAD
	var gamepad := s.gamepad != NO_GAMEPAD and source != Source.KEYBOARD
	if not keyboard and not gamepad:
		return false
	cancel_rebinding()
	_rebind_slot = slot
	_rebind_action = action
	_rebind_source = source
	_rebind_conflict = on_conflict
	_rested_axes.clear()
	if gamepad:
		for axis_index in JOY_AXIS_MAX:
			if absf(Input.get_joy_axis(s.gamepad, axis_index as JoyAxis)) < AXIS_AT_REST:
				_rested_axes[axis_index] = true
	rebinding_started.emit(slot, action)
	return true


func is_rebinding() -> bool:
	return _rebind_slot != ""


## The slot whose player is asked for an input, or "".
func rebinding_slot() -> String:
	return _rebind_slot


## The action he is asked for, or "".
func rebinding_action() -> String:
	return _rebind_action


## Stops waiting for an input. Nothing changes.
func cancel_rebinding() -> void:
	if not is_rebinding():
		return
	var result := BindResult.new()
	result.outcome = Outcome.CANCELLED
	result.slot = _rebind_slot
	result.action = _rebind_action
	result.message = "Nothing was changed."
	_rebind_slot = ""
	_rebind_action = ""
	rebinding_finished.emit(result)


## Looks at an input event while a player is asked for an input. Returns true
## if the event was meant for that and should go no further. InputActions
## passes every event of the game through here.
func handle_event(event: InputEvent) -> bool:
	if not is_rebinding():
		return false
	var s := _slot(_rebind_slot)
	if event is InputEventKey:
		var key_event: InputEventKey = event
		if not key_event.pressed:
			return false
		if key_event.echo:
			return true
		if key_event.physical_keycode == KEY_ESCAPE:
			cancel_rebinding()
		elif s.keyboard != NO_KEYBOARD and _rebind_source != Source.GAMEPAD:
			_finish_rebinding(ControlInput.from_event(event))
		return true
	if event is InputEventJoypadButton:
		var button_event: InputEventJoypadButton = event
		if not button_event.pressed:
			return false
		if button_event.device == s.gamepad and _rebind_source != Source.KEYBOARD:
			if button_event.button_index == JOY_BUTTON_START:
				cancel_rebinding()
			else:
				_finish_rebinding(ControlInput.from_event(event))
		return true
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		if motion.device == s.gamepad and _rebind_source != Source.KEYBOARD:
			if absf(motion.axis_value) < AXIS_AT_REST:
				_rested_axes[motion.axis] = true
			elif _rested_axes.has(motion.axis):
				_finish_rebinding(ControlInput.from_event(event))
		return true
	return false


## Gives a slot its buttons, its dead zone and the keys of the keyboard
## layout it holds as they were at the start. If the other layout uses one of
## those keys, the action that does gets its own first key back.
func reset_slot(slot: String) -> void:
	var s := _slot(slot)
	if s == null:
		return
	s.buttons = default_buttons()
	s.dead_zone = DEFAULT_DEAD_ZONE
	if s.keyboard != NO_KEYBOARD:
		_keys[s.keyboard] = default_keys(s.keyboard)
		_clear_keys_of_other_layout(s.keyboard)
	_commit()
	bindings_changed.emit()
	settings_changed.emit()


## Makes everything as it was at the start: keys, buttons, dead zones, the
## rumble, and who holds which keyboard layout and which gamepad.
func reset_all() -> void:
	_set_defaults()
	_assign_gamepads()
	_commit()
	bindings_changed.emit()
	devices_changed.emit()
	settings_changed.emit()


## Tells the scheme which gamepads are plugged in. Each entry has "device"
## (Godot's number for it), "name" (Input.get_joy_name) and "guid"
## (Input.get_joy_guid).
##
## A gamepad that nobody holds goes to the slot that held one of its kind
## last, or else to the first slot that has none and takes gamepads. A slot
## whose gamepad is gone holds none until then.
func set_gamepads(pads: Array[Dictionary]) -> void:
	var before := _device_state()
	var present: Array[int] = []
	for pad in pads:
		var device: int = pad.get("device", -1)
		if device < 0 or present.has(device):
			continue
		present.append(device)
		var reported: String = pad.get("name", "")
		var guid: String = pad.get("guid", "")
		var id := (guid if guid != "" else reported).uri_encode()
		var known: Dictionary = _gamepad_info.get(device, {})
		if known.get("id", id) != id:
			# Another gamepad got the number of one that is gone.
			_gamepads.erase(device)
		_gamepad_info[device] = {
			"name": reported, "guid": guid, "id": id,
			"style": ControlInput.style_of(reported, guid),
		}
	for device in _gamepads.duplicate():
		if not present.has(device):
			_gamepads.erase(device)
			_gamepad_info.erase(device)
	for slot in SLOTS:
		var s := _slot(slot)
		if s.gamepad != NO_GAMEPAD and not _gamepads.has(s.gamepad):
			s.gamepad = NO_GAMEPAD
	for device in present:
		if not _gamepads.has(device):
			_gamepads.append(device)
	_assign_gamepads()
	apply()
	if _device_state() != before:
		devices_changed.emit()


## Tells the scheme that one gamepad was plugged in.
func gamepad_connected(device: int, reported_name: String, guid := "") -> void:
	var pads := _gamepad_list()
	pads.append({"device": device, "name": reported_name, "guid": guid})
	set_gamepads(pads)


## Tells the scheme that one gamepad was pulled out.
func gamepad_disconnected(device: int) -> void:
	var pads: Array[Dictionary] = []
	for pad in _gamepad_list():
		if pad["device"] != device:
			pads.append(pad)
	set_gamepads(pads)


## Lets the gamepad of a slot rumble for a moment, if the slot holds one and
## rumbling is switched on. Returns whether it did.
func rumble(slot: String, occasion: Rumble) -> bool:
	var s := _slot(slot)
	if s == null or not _rumble or s.gamepad == NO_GAMEPAD:
		return false
	var strength: Array = RUMBLES[occasion]
	Input.start_joy_vibration(s.gamepad, strength[0], strength[1], strength[2])
	return true


## Writes the bindings into Godot's input map. Every function that changes
## something calls this, so it is only needed for a scheme that was just
## made and is to be played with as it is.
func apply() -> void:
	for match_action: String in MATCH_KEYS:
		var events: Array[InputEvent] = [
				ControlInput.to_event(ControlInput.key(MATCH_KEYS[match_action]))]
		if MATCH_BUTTONS.has(match_action):
			events.append(ControlInput.to_event(ControlInput.button(MATCH_BUTTONS[match_action])))
		_write_action(match_action, events, BUTTON_THRESHOLD)
	for menu_action: String in MENU_BUTTONS:
		_add_button(menu_action, MENU_BUTTONS[menu_action])
	for slot in SLOTS:
		var s := _slot(slot)
		for action in ACTIONS:
			var events: Array[InputEvent] = []
			if s.keyboard != NO_KEYBOARD:
				for input: String in _keys[s.keyboard][action]:
					events.append(ControlInput.to_event(input))
			if s.gamepad != NO_GAMEPAD:
				for input: String in s.buttons[action]:
					events.append(ControlInput.to_event(input, s.gamepad))
			_write_action(input_action(slot, action), events,
					s.dead_zone if MOVES.has(action) else BUTTON_THRESHOLD)


## Reads the saved controls from a file and saves later changes there. A
## file that is missing, damaged or of another version leaves everything as
## it is at the start; a part of the file that makes no sense leaves that
## part so. Returns true if the file was read. If one is there that cannot be
## read, `problem` says so; it is kept under another name when the controls
## are saved the next time (see SavedFile).
func load_from(path: String) -> bool:
	save_path = path
	_rebind_slot = ""
	_rebind_action = ""
	_set_defaults()
	var found: Variant = SavedFile.read(path, _values_in) if path != "" else null
	if found != null:
		_read(found)
	problem = UNREADABLE % SavedFile.aside(path).get_file() \
			if found == null and FileAccess.file_exists(path) else ""
	_assign_gamepads()
	apply()
	bindings_changed.emit()
	devices_changed.emit()
	settings_changed.emit()
	return found != null


## Writes the controls to `save_path`. Every function that changes something
## calls this.
func save() -> Error:
	if save_path == "":
		return OK
	var error := SavedFile.write(save_path, JSON.stringify(to_dict(), "\t"), _values_in)
	problem = "" if error == OK else NOT_SAVED
	return error


## Everything that is saved, as it goes into the file.
func to_dict() -> Dictionary:
	var slots := {}
	for slot in SLOTS:
		var s := _slot(slot)
		var entry := {
			"keyboard": KEYBOARD_IDS[s.keyboard + 1],
			"gamepad": "any",
			"dead_zone": s.dead_zone,
			"buttons": s.buttons.duplicate(true),
		}
		if not s.takes_gamepads:
			entry["gamepad"] = "none"
		elif s.gamepad_chosen:
			entry["gamepad"] = "chosen"
			entry["gamepad_id"] = s.gamepad_id
		slots[slot] = entry
	return {
		"version": VERSION,
		"rumble": _rumble,
		"keyboards": [_keys[0].duplicate(true), _keys[1].duplicate(true)],
		"slots": slots,
	}


func _slot(slot: String) -> Slot:
	return _slots.get(slot)


func _style_of(s: Slot) -> ControlInput.Style:
	if s == null or s.gamepad == NO_GAMEPAD:
		return ControlInput.Style.NEUTRAL
	return gamepad_style(s.gamepad)


func _set_defaults() -> void:
	_keys = [default_keys(FIRST_KEYBOARD), default_keys(SECOND_KEYBOARD)]
	_rumble = true
	_slots.clear()
	for index in SLOTS.size():
		var s := Slot.new()
		s.keyboard = index if index <= SECOND_KEYBOARD else NO_KEYBOARD
		s.buttons = default_buttons()
		s.dead_zone = DEFAULT_DEAD_ZONE
		_slots[SLOTS[index]] = s


## After something changed at the player's wish: play with it and save it.
func _commit() -> void:
	apply()
	save()


func _finish_rebinding(input: String) -> void:
	if input == "":
		return
	var slot := _rebind_slot
	var action := _rebind_action
	_rebind_slot = ""
	_rebind_action = ""
	rebinding_finished.emit(bind(slot, action, input, _rebind_conflict))


## After a layout got its first keys back: every action of the other layout
## that uses one of them gets its own first keys back too, and so does one
## that uses those, until no key is used twice.
func _clear_keys_of_other_layout(keyboard: int) -> void:
	var other: Dictionary = _keys[1 - keyboard]
	var defaults := default_keys(1 - keyboard)
	var taken := {}
	for action in ACTIONS:
		for input: String in _keys[keyboard][action]:
			taken[input] = true
	var restored := {}
	var again := true
	while again:
		again = false
		for action in ACTIONS:
			if restored.has(action):
				continue
			for input: String in other[action]:
				if taken.has(input):
					restored[action] = true
			if restored.has(action):
				other[action] = defaults[action]
				for input: String in defaults[action]:
					taken[input] = true
				again = true


func _take_gamepad_from(s: Slot) -> void:
	s.gamepad = NO_GAMEPAD
	s.gamepad_id = ""
	s.gamepad_chosen = false


## Hands out the gamepads that nobody holds: first to slots that held one of
## the same kind last, then to the first slots that have none.
func _assign_gamepads() -> void:
	var free: Array[int] = []
	for device in _gamepads:
		if slot_of_gamepad(device) == "":
			free.append(device)
	for device in free.duplicate():
		var id: String = _gamepad_info[device]["id"]
		for slot in SLOTS:
			var s := _slot(slot)
			if s.takes_gamepads and s.gamepad == NO_GAMEPAD and id != "" and s.gamepad_id == id:
				s.gamepad = device
				free.erase(device)
				break
	for device in free:
		for slot in SLOTS:
			var s := _slot(slot)
			if s.takes_gamepads and s.gamepad == NO_GAMEPAD:
				s.gamepad = device
				s.gamepad_id = _gamepad_info[device]["id"]
				s.gamepad_chosen = false
				break


func _gamepad_list() -> Array[Dictionary]:
	var pads: Array[Dictionary] = []
	for device in _gamepads:
		var info: Dictionary = _gamepad_info[device]
		pads.append({"device": device, "name": info["name"], "guid": info["guid"]})
	return pads


## Who holds what, to see whether it changed.
func _device_state() -> String:
	var state := str(_gamepads)
	for slot in SLOTS:
		var s := _slot(slot)
		state += " %d:%d" % [s.keyboard, s.gamepad]
		if s.gamepad != NO_GAMEPAD:
			state += str(_gamepad_info[s.gamepad]["id"])
	return state


## Gives an input action these events and this dead zone, unless it has them
## already: an action that is rewritten counts as released.
func _write_action(action: String, events: Array[InputEvent], dead_zone: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, dead_zone)
	elif not is_equal_approx(InputMap.action_get_deadzone(action), dead_zone):
		InputMap.action_set_deadzone(action, dead_zone)
	if _signature(events) == _signature(InputMap.action_get_events(action)):
		return
	InputMap.action_erase_events(action)
	for event in events:
		InputMap.action_add_event(action, event)


## Lets a button of every gamepad trigger an input action that is there
## already, and leaves what else triggers it alone.
func _add_button(action: String, index: JoyButton) -> void:
	if not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action):
		var button := event as InputEventJoypadButton
		if button != null and button.button_index == index and button.device == -1:
			return
	InputMap.action_add_event(action, ControlInput.to_event(ControlInput.button(index)))


func _signature(events: Array[InputEvent]) -> String:
	var parts := PackedStringArray()
	for event in events:
		var motion := event as InputEventJoypadMotion
		var input := ControlInput.axis(motion.axis, motion.axis_value > 0.0) if motion != null \
				else ControlInput.from_event(event)
		parts.append("%s@%d" % [input, event.device])
	return ",".join(parts)


## A table of keys or buttons in one line: "move W A S D  ·  pass J  ·
## shoot K  ·  sprint L or Shift  ·  switch Space".
func _summary(table: Dictionary, style: ControlInput.Style) -> String:
	var parts := PackedStringArray(["move " + _move_text(table, style)])
	for action: String in SHORT_NAMES:
		parts.append("%s %s" % [
				SHORT_NAMES[action], ControlInput.texts(table[action], style, true)])
	return HELP_DOT.join(parts)


## The four directions in as few words as possible: "W A S D", "Arrow keys",
## "Left stick or D-pad".
func _move_text(table: Dictionary, style: ControlInput.Style) -> String:
	var count: int = table["up"].size()
	var regular := true
	for move in MOVES:
		if table[move].size() != count:
			regular = false
	var parts := PackedStringArray()
	if regular:
		for index in count:
			parts.append(_group_text(table["up"][index], table["left"][index],
					table["down"][index], table["right"][index], style))
		return " or ".join(parts)
	for move in MOVES:
		parts.append("%s %s" % [move, ControlInput.texts(table[move], style, true)])
	return ", ".join(parts)


func _group_text(up: String, left: String, down: String, right: String,
		style: ControlInput.Style) -> String:
	var group := [up, left, down, right]
	var known := {
		"Arrow keys": [ControlInput.key(KEY_UP), ControlInput.key(KEY_LEFT),
				ControlInput.key(KEY_DOWN), ControlInput.key(KEY_RIGHT)],
		"D-pad": [ControlInput.button(JOY_BUTTON_DPAD_UP),
				ControlInput.button(JOY_BUTTON_DPAD_LEFT),
				ControlInput.button(JOY_BUTTON_DPAD_DOWN),
				ControlInput.button(JOY_BUTTON_DPAD_RIGHT)],
		"Left stick": [ControlInput.axis(JOY_AXIS_LEFT_Y, false),
				ControlInput.axis(JOY_AXIS_LEFT_X, false),
				ControlInput.axis(JOY_AXIS_LEFT_Y, true),
				ControlInput.axis(JOY_AXIS_LEFT_X, true)],
		"Right stick": [ControlInput.axis(JOY_AXIS_RIGHT_Y, false),
				ControlInput.axis(JOY_AXIS_RIGHT_X, false),
				ControlInput.axis(JOY_AXIS_RIGHT_Y, true),
				ControlInput.axis(JOY_AXIS_RIGHT_X, true)],
	}
	for text: String in known:
		if known[text] == group:
			return text
	var parts := PackedStringArray()
	for input: String in group:
		parts.append(ControlInput.text(input, style, true))
	return " ".join(parts) if ControlInput.is_key(up) else ", ".join(parts)


## What the bytes of a file say, or null if they are not controls of this
## version.
static func _values_in(bytes: PackedByteArray) -> Variant:
	if bytes.size() > MAX_FILE_BYTES:
		return null
	# The file is written in plain ASCII. Anything else in it is damage.
	for byte in bytes:
		if byte > 127:
			return null
	var values: Variant = SavedFile.json(bytes)
	if values == null or SavedValues.whole(values, "version", -1) != VERSION:
		return null
	return values


## Takes over what a saved file says, as far as it makes sense.
func _read(data: Dictionary) -> void:
	if data.get("rumble") is bool:
		_rumble = data["rumble"]
	var keyboards: Variant = data.get("keyboards")
	if keyboards is Array and keyboards.size() == 2:
		var used := {}
		var first := _read_table(keyboards[0], true, used)
		var second := _read_table(keyboards[1], true, used)
		if not first.is_empty() and not second.is_empty():
			_keys = [first, second]
	var slots: Variant = data.get("slots")
	if slots is Dictionary:
		for slot in SLOTS:
			if slots.get(slot) is Dictionary:
				_read_slot(_slot(slot), slots[slot])
	# A layout that two slots claim stays with the first of them.
	var held := {}
	for slot in SLOTS:
		var s := _slot(slot)
		if held.has(s.keyboard):
			s.keyboard = NO_KEYBOARD
		elif s.keyboard != NO_KEYBOARD:
			held[s.keyboard] = true


func _read_slot(s: Slot, entry: Dictionary) -> void:
	var keyboard: Variant = entry.get("keyboard")
	if keyboard is String and KEYBOARD_IDS.has(keyboard):
		s.keyboard = KEYBOARD_IDS.find(keyboard) - 1
	var gamepad: Variant = entry.get("gamepad")
	var gamepad_id: Variant = entry.get("gamepad_id")
	if gamepad is String and gamepad == "none":
		s.takes_gamepads = false
	elif gamepad is String and gamepad == "chosen" and gamepad_id is String \
			and gamepad_id != "" and gamepad_id.length() <= 256:
		s.gamepad_id = gamepad_id
		s.gamepad_chosen = true
	var dead_zone: Variant = entry.get("dead_zone")
	if dead_zone is float or dead_zone is int:
		s.dead_zone = clampf(dead_zone, MIN_DEAD_ZONE, MAX_DEAD_ZONE)
	var buttons := _read_table(entry.get("buttons"), false, {})
	if not buttons.is_empty():
		s.buttons = buttons


## A table of keys (`keys` true) or of buttons from a saved file, or an empty
## dictionary unless every action has at least one input of the right kind
## that can be bound and that is not in `used` yet.
func _read_table(value: Variant, keys: bool, used: Dictionary) -> Dictionary:
	if not value is Dictionary:
		return {}
	var source: Dictionary = value
	var table := {}
	for action in ACTIONS:
		var list: Variant = source.get(action)
		if not list is Array or list.is_empty() or list.size() > MAX_INPUTS:
			return {}
		var inputs := []
		for input: Variant in list:
			if not input is String or not ControlInput.is_valid(input) \
					or ControlInput.is_key(input) != keys or used.has(input) \
					or RESERVED.has(input):
				return {}
			used[input] = true
			inputs.append(input)
		table[action] = inputs
	return table
