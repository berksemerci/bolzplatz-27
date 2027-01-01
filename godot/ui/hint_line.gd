# SPDX-License-Identifier: GPL-2.0-or-later
class_name HintLine
extends Label
## The line at the lower right that says what the keys do. Its text is written
## as a sentence, "Enter or A: choose   ·   Escape or B: back"; what it shows is
## the key in a frame and what it does, and only the keys of what is in use,
## the keyboard or a gamepad. Text without keys it knows is shown as it is.

const GROUP := &"hints"
const BETWEEN := "   ·   "
## The keys by the names the sentences give them, as they stand in the frame.
const ON_KEYBOARD := {"Enter": "Enter", "Escape": "Esc", "Right": "Right",
	"Page up and down": "Page up/down", "Page up/down": "Page up/down",
	"Left and right": "Left/right", "Up and down": "Up/down"}
const ON_PAD := {"A": "A", "B": "B", "X": "X", "Y": "Y", "Start": "Start", "LB and RB": "LB/RB",
	"LB/RB": "LB/RB"}
const LETTERS := 15
const KEY_ROOM := 8.0
const KEY_GAP := 8.0
const PART_GAP := 26.0

## Whether a gamepad was used last. UiHost says so.
static var pad_in_use := false


func _init(shown := "") -> void:
	text = shown
	theme_type_variation = UiTheme.SMALL
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_to_group(GROUP)


## What a sentence says: for each part the key to be framed and what it does.
## What only a gamepad can do is left out at the keyboard, unless there is
## nothing else. Empty if there is a part without a key in it.
static func parts_of(sentence: String, on_pad: bool) -> Array[PackedStringArray]:
	var parts: Array[PackedStringArray] = []
	var pad_only: Array[PackedStringArray] = []
	for part in sentence.split(BETWEEN, false):
		var at := part.find(": ")
		if at < 0:
			return []
		var keys := PackedStringArray()
		var pads := PackedStringArray()
		for called in part.left(at).replace(", ", " or ").split(" or ", false):
			called = called.trim_prefix("or ").strip_edges()
			if ON_KEYBOARD.has(called):
				keys.append(ON_KEYBOARD[called])
			elif ON_PAD.has(called):
				pads.append(ON_PAD[called])
			elif called != "":
				return []
		if keys.is_empty() and pads.is_empty():
			return []
		# What is the same on both, as the arrows are, has only one name.
		var key := pads[0] if keys.is_empty() or (on_pad and not pads.is_empty()) else keys[0]
		var found := PackedStringArray([key, part.substr(at + 2)])
		if keys.is_empty() and not on_pad:
			pad_only.append(found)
		else:
			parts.append(found)
	return parts if not parts.is_empty() else pad_only


func _draw() -> void:
	var parts := parts_of(text, pad_in_use)
	var hidden := 0 if not parts.is_empty() else -1
	if visible_characters != hidden:
		# Too late for this picture: the next one has it.
		set_deferred(&"visible_characters", hidden)
		return
	if parts.is_empty():
		return
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	var colour := get_theme_color(&"font_color")
	var right := size.x
	for i in range(parts.size() - 1, -1, -1):
		var key := parts[i][0]
		var does := parts[i][1]
		var key_width := maxf(UiDraw.width_of(strong, key, LETTERS) + KEY_ROOM * 2.0, size.y)
		var does_width := UiDraw.width_of(plain, does, UiTheme.SIZE_SMALL)
		var left := right - does_width - KEY_GAP - key_width
		if left < 0.0 and i < parts.size() - 1:
			return
		var box := Rect2(left, 0.0, key_width, size.y)
		UiDraw.plate(self, box, Color(colour, 0.75), 2.0)
		UiDraw.text(self, strong, box, key, LETTERS, colour, HORIZONTAL_ALIGNMENT_CENTER)
		UiDraw.text(self, plain, Rect2(left + key_width + KEY_GAP, 0.0, does_width + 2.0, size.y),
				does, UiTheme.SIZE_SMALL, colour)
		right = left - PART_GAP
