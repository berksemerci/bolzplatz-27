# SPDX-License-Identifier: GPL-2.0-or-later
class_name ControlsScreen
extends UiScreen
## The controls of a match on one page: what the people who play it press for
## what, as their keys and buttons are bound at the moment.
##
## There is a column for each device somebody plays with: his keyboard
## layout, his gamepad. The page is written from the ControlScheme and again
## whenever that changes, so a gamepad that is plugged in while the page is
## open gets its column.

const NOTES: Array[String] = [
	"Hold pass or shoot longer for more power; the kick happens on release.",
	"A pass goes to the team-mate in the direction you hold.",
	"Without the ball, pass switches to the player nearest to it and shoot is a slide tackle.",
	"At a penalty, hold a direction to pick a corner. No direction shoots down the middle.",
]
## The last note, and what stands before it where a second player can join on
## the way; the gap is for the name of a key.
const CHANGE_NOTE := "Keys, buttons and gamepads are changed in the settings, under \"Controls\"."
const JOIN_NOTE := "%s lets a second player join or leave. "
const NOBODY := "Nobody plays this match: the computer has both teams."
## What the first line of the table is called, and the word its part of a
## line of help from the scheme starts with.
const MOVE := "Move"
const MOVE_WORD := "move"
const PAUSE := "Pause"
## With more devices than this, the table is set in smaller letters where
## room is short.
const DEVICES_AT_FULL_SIZE := 2
const SCROLL_HINT := "Up and down: more   ·   Escape or B: back"
const SCROLL_SPEED := 520.0

## The slots of the people who play ("p1" to "p4"), in the order to show
## them. Set it before the screen is built.
var slots: Array[String] = ["p1", "p2"]
## False for a match no second player can join or leave. Set it before the
## screen is built.
var joining := true
## The controls that are shown. Set it before the screen is built, or leave
## it at the game's own.
var scheme: ControlScheme
## What the table says, line by line: what to do, then what to press for it
## on each device. The first line holds the names of the devices.
var table: Array[PackedStringArray] = []
## What stands below the table, line by line.
var notes: Array[String] = []
var leave: Button

var _scroll: ScrollContainer
var _grid: GridContainer
var _notes: VBoxContainer


func _init() -> void:
	super()
	heading = "Controls"


func build() -> void:
	if scheme == null:
		scheme = Ui.controls
	# With four devices and long names, the page can be longer than the
	# screen. Then it scrolls.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_scroll)
	var sheet := Ui.column(10)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(sheet)
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	sheet.add_child(slab)
	_grid = GridContainer.new()
	slab.add_child(_grid)
	_notes = Ui.column(4)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override(&"margin_left", 18)
	inset.add_theme_constant_override(&"margin_top", 6)
	inset.add_child(_notes)
	sheet.add_child(inset)
	leave = add_footer_button("Back", back)
	var only: Array[Control] = [leave]
	Ui.close_sides(only)
	write()
	scheme.bindings_changed.connect(write)
	scheme.devices_changed.connect(write)
	_scroll.get_v_scroll_bar().changed.connect(_show_hint)


func first_focus() -> Control:
	return leave


## While up or down is held, a page that is longer than the screen runs.
func _process(delta: float) -> void:
	var direction := Input.get_axis(&"ui_up", &"ui_down")
	if direction != 0.0:
		_scroll.scroll_vertical += roundi(direction * SCROLL_SPEED * delta)


## Where room is short, the lines move closer together, and a table with
## many devices and the notes are set in smaller letters.
func fit() -> void:
	if table.is_empty():
		return
	var roomy := is_roomy()
	var small := not roomy and table[0].size() - 1 > DEVICES_AT_FULL_SIZE
	_grid.add_theme_constant_override(&"h_separation", 18 if small else 28)
	_grid.add_theme_constant_override(&"v_separation", 8 if roomy else 1)
	_notes.add_theme_constant_override(&"separation", 4 if roomy else 0)
	for cell: Label in _grid.get_children():
		_set_letters(cell, UiTheme.SIZE_SMALL if small and cell.get_index() >= _grid.columns
				else 0)
	for note: Label in _notes.get_children():
		_set_letters(note, 0 if roomy else UiTheme.SIZE_SMALL + 1)


## Writes the table and the notes from what the scheme says now.
func write() -> void:
	_read_scheme()
	for old in _grid.get_children() + _notes.get_children():
		old.get_parent().remove_child(old)
		old.queue_free()
	var columns := table[0].size()
	_grid.columns = columns
	_grid.visible = columns > 1
	for line in table.size():
		for column in columns:
			var kind := UiTheme.DIM if column == 0 else UiTheme.STRONG
			var cell := Ui.paragraph(Ui.caps(table[line][column]) if line == 0
					else table[line][column], UiTheme.CAPTION if line == 0 else kind)
			# What to do stands in one line; what to press shares the rest
			# of the width and breaks into two lines where it has to.
			if column == 0:
				cell.autowrap_mode = TextServer.AUTOWRAP_OFF
				cell.size_flags_horizontal = Control.SIZE_FILL
			else:
				cell.custom_minimum_size.x = 110.0
			# Where one cell of a line has two lines, the names of the devices
			# stand on the line below them and everything else at the top.
			cell.size_flags_vertical = Control.SIZE_SHRINK_END if line == 0 \
					else Control.SIZE_SHRINK_BEGIN
			_grid.add_child(cell)
	for note in notes:
		_notes.add_child(Ui.paragraph(note, UiTheme.DIM))
	fit()


## Works out the table and the notes: a column for each line of help the
## scheme has for the people who play.
func _read_scheme() -> void:
	var names := PackedStringArray([""])
	var cells: Array[Dictionary] = []
	notes = []
	for slot in slots:
		if not ControlScheme.SLOTS.has(slot):
			continue
		if not scheme.has_working_device(slot):
			notes.append("%s has no keyboard and no gamepad to play with."
					% ControlScheme.slot_name(slot))
			continue
		var on_keyboard := scheme.keyboard_of(slot) != ControlScheme.NO_KEYBOARD
		for line in scheme.help_lines(slot):
			var parts := _parts(line)
			parts[PAUSE] = ControlScheme.match_key_text("match_pause") if on_keyboard \
					else scheme.input_text(slot, ControlInput.button(
							ControlScheme.MATCH_BUTTONS["match_pause"]))
			names.append(parts[""])
			cells.append(parts)
			# The line of the keyboard comes first, the one of the gamepad after it.
			on_keyboard = false
	if cells.is_empty() and notes.is_empty():
		notes.append(NOBODY)
	notes.append_array(NOTES)
	var join_note := JOIN_NOTE % ControlScheme.match_key_text("match_second_player")
	notes.append((join_note if joining else "") + CHANGE_NOTE)
	# What each line of the table is called, and the word its part of a line
	# of help starts with.
	var lines: Array[Array] = [[MOVE, MOVE_WORD]]
	for action: String in ControlScheme.SHORT_NAMES:
		lines.append([ControlScheme.action_name(action), ControlScheme.SHORT_NAMES[action]])
	lines.append([PAUSE, PAUSE])
	table = [names]
	for entry in lines:
		var line := PackedStringArray([entry[0]])
		for parts in cells:
			line.append(parts.get(entry[1], ""))
		table.append(line)


## A line of help from the scheme, "Player 1, keyboard:  move W A S D  ·
## pass J  ·  ...", taken apart: under "" who and which device, and under the
## first word of each part ("move", "pass") the rest of it.
func _parts(line: String) -> Dictionary:
	var parts := {"": line.get_slice(":  ", 0)}
	for part in line.substr(parts[""].length() + 3).split(ControlScheme.HELP_DOT):
		var word := part.get_slice(" ", 0)
		parts[word] = part.substr(word.length() + 1)
	return parts


## Gives a label letters of this size, or with 0 the size of its kind.
func _set_letters(label: Label, font_size: int) -> void:
	if font_size > 0:
		label.add_theme_font_size_override(&"font_size", font_size)
	else:
		label.remove_theme_font_size_override(&"font_size")


## Says in the small print how to read on, if the page does not fit.
func _show_hint() -> void:
	var bar := _scroll.get_v_scroll_bar()
	hint.text = SCROLL_HINT if bar.max_value > bar.page + 1.0 else HINT
