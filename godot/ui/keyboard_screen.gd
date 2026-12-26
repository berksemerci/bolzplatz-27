# SPDX-License-Identifier: GPL-2.0-or-later
class_name KeyboardScreen
extends UiScreen
## A keyboard on the screen, to write a name with a gamepad: move to a letter
## and press A. X takes the last letter away, Y is the space and Start is
## done. A keyboard that is plugged in can be typed on as well, and the mouse
## can press the keys.
##
## It lies over the screen that asked for it and answers with `done`; left
## with Escape or B, it gives nothing back.

## Sent with the text when the person is done with it.
signal done(text: String)

const COLUMNS := 10
const ROWS := 4
## The two sets of keys, each four rows of ten: the usual letters, and the
## ones that names from other languages need.
const PAGES: Array[String] = [
	"1234567890" + "qwertyuiop" + "asdfghjkl'" + "zxcvbnm-.&",
	"äöüßçğışñø" + "áàâãåéèêëæ" + "íìîïóòôõúù" + "ûýÿžščćđłő"]
const PAGE_NAMES: PackedStringArray = ["á ü ç", "a b c"]

## What has been written so far.
var text := ""
## The longest the text may get, or 0 for any length.
var longest := 0
## True if every letter is a capital.
var capitals_only := false
var keys: Array[Button] = []
var shift: Button
var other_page: Button
var space: Button
var delete: Button
var finish: Button

var _shown: Label
var _count: Label
var _page := 0
## True if the next letter is a capital.
var _capital := true


func _init(what := "Name", start := "", most := 0, only_capitals := false) -> void:
	super()
	heading = what
	text = start
	longest = most
	capitals_only = only_capitals


func build() -> void:
	hint.text = "A: letter   ·   X: delete   ·   Y: space   ·   Start: done   ·   B: leave it"
	var above := Ui.spring()
	above.size_flags_stretch_ratio = 0.3
	body.add_child(above)
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slab.custom_minimum_size.x = 760.0
	body.add_child(slab)
	var line := Ui.row(12)
	slab.add_child(line)
	_shown = Ui.label("", UiTheme.HEADING)
	_shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shown.clip_text = true
	line.add_child(_shown)
	_count = Ui.label("", UiTheme.SMALL)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_count)

	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 6)
	body.add_child(grid)
	for i in PAGES[0].length():
		var key := Ui.button("", _type_key.bind(i))
		key.custom_minimum_size = Vector2(70.0, 44.0)
		grid.add_child(key)
		keys.append(key)
	var wide := Ui.row(6)
	wide.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(wide)
	shift = Ui.button("Capitals", toggle_capitals)
	other_page = Ui.button(PAGE_NAMES[0], turn_page)
	space = Ui.button("Space", type.bind(" "))
	delete = Ui.button("Delete", erase)
	finish = Ui.button("Done", accept, UiTheme.PRIMARY)
	space.custom_minimum_size.x = 200.0
	var last_row: Array[Control] = [shift, other_page, space, delete, finish]
	for button in last_row:
		wide.add_child(button)
	Ui.set_enabled(shift, not capitals_only)
	var below := Ui.spring()
	below.size_flags_stretch_ratio = 0.7
	body.add_child(below)
	add_footer_button("Leave it", back)

	_link_focus(last_row)
	_capital = _starts_a_word()
	_show()


func first_focus() -> Control:
	return keys[COLUMNS]


## Where room is short, the keys are lower.
func fit() -> void:
	for key in keys:
		key.custom_minimum_size.y = 44.0 if is_roomy() else 38.0


## Adds a letter, unless the text is as long as it may get.
func type(letter: String) -> void:
	if longest > 0 and text.length() >= longest:
		return
	text += letter
	_capital = _starts_a_word()
	Ui.play(&"change")
	_show()


## Takes the last letter away.
func erase() -> void:
	if text == "":
		return
	text = text.left(text.length() - 1)
	_capital = _starts_a_word()
	_show()


## Makes the next letter a capital, or a small one after all.
func toggle_capitals() -> void:
	_capital = not _capital
	_show()


## Shows the other set of keys.
func turn_page() -> void:
	_page = (_page + 1) % PAGES.size()
	other_page.text = PAGE_NAMES[_page]
	_show()


## Hands the text back and leaves.
func accept() -> void:
	done.emit(text.strip_edges())
	closed.emit()


## What the key at a place of the grid writes as things stand.
func letter_of(index: int) -> String:
	var letter := PAGES[_page][index]
	return letter.to_upper() if _capital or capitals_only else letter


## What is typed on a keyboard goes into the text before any key on the
## screen hears of it, so that the space bar writes a space.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or above() != null:
		return
	if key.keycode == KEY_BACKSPACE:
		erase()
	elif key.unicode >= 32 and not key.is_command_or_control_pressed():
		var letter := String.chr(key.unicode)
		type(letter.to_upper() if capitals_only else letter)
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var pad := event as InputEventJoypadButton
	if pad == null or not pad.pressed \
			or not pad.button_index in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START]:
		super(event)
		return
	# Before anything is done: "Done" takes the keyboard out of the tree.
	get_viewport().set_input_as_handled()
	match pad.button_index:
		JOY_BUTTON_X:
			erase()
		JOY_BUTTON_Y:
			type(" ")
		JOY_BUTTON_START:
			accept()


func _type_key(index: int) -> void:
	type(letter_of(index))


## True if what comes next is the first letter of a word.
func _starts_a_word() -> bool:
	return text == "" or text.ends_with(" ") or text.ends_with("-")


func _show() -> void:
	for i in keys.size():
		keys[i].text = letter_of(i)
	_shown.text = text + "_"
	_count.text = "%d / %d" % [text.length(), longest] if longest > 0 else ""
	shift.text = "Small letters" if _capital and not capitals_only else "Capitals"


## Left, right, up and down walk over the keys and round the edges; the wide
## keys of the last row lie below the letters they are under.
func _link_focus(last_row: Array[Control]) -> void:
	var under: Array[int] = [0, 0, 1, 1, 2, 2, 2, 3, 3, 4]
	var over: Array[int] = [0, 2, 5, 7, 9]
	for i in keys.size():
		var column := i % COLUMNS
		var row := floori(i / float(COLUMNS))
		var key := keys[i]
		Ui.link(key, SIDE_LEFT, keys[row * COLUMNS + (column + COLUMNS - 1) % COLUMNS])
		Ui.link(key, SIDE_RIGHT, keys[row * COLUMNS + (column + 1) % COLUMNS])
		Ui.link(key, SIDE_TOP, keys[i - COLUMNS] if row > 0 else last_row[under[column]])
		Ui.link(key, SIDE_BOTTOM, keys[i + COLUMNS] if row < ROWS - 1 else last_row[under[column]])
		key.focus_next = key.get_path_to(keys[i + 1] if i + 1 < keys.size() else last_row[0])
		key.focus_previous = key.get_path_to(keys[i - 1] if i > 0 else last_row[-1])
	Ui.link_row(last_row, true)
	for i in last_row.size():
		var button := last_row[i]
		Ui.link(button, SIDE_TOP, keys[(ROWS - 1) * COLUMNS + over[i]])
		Ui.link(button, SIDE_BOTTOM, keys[over[i]])
		button.focus_next = button.get_path_to(last_row[i + 1] if i + 1 < last_row.size()
				else keys[0])
		button.focus_previous = button.get_path_to(last_row[i - 1] if i > 0 else keys[-1])
	var leave := footer.get_child(0) as Control
	Ui.link(leave, SIDE_TOP, last_row[0])
	Ui.link(leave, SIDE_BOTTOM, keys[0])
	Ui.link(leave, SIDE_RIGHT, finish)
	var only: Array[Control] = [leave]
	Ui.close_sides(only)
	Ui.link(shift, SIDE_BOTTOM, leave)
