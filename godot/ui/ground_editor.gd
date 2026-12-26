# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundEditor
extends UiScreen
## Builds a ground of the player's own: its name and everything a ground is
## made of, with a live view of the place beside the controls.
##
## The controls are made from GroundData.FIELDS, one line for each property
## and a control that fits its kind, so a property that is added there shows
## up here by itself. Nothing is kept until "Save" is pressed: the editor
## works on a copy. A ground that was saved before keeps its id whatever it
## is called afterwards; one that is saved for the first time gets an id no
## other ground has, so saving never writes over another ground.

const LEAVE := "Back"
const LEAVE_SURE := "Not saved. Press again"
const DELETE := "Delete"
const DELETE_SURE := "Sure? Press again"
const VIEW_TIMES: PackedStringArray = ["Its usual time", "Day", "Evening", "Night"]
## Names are made up from one word of each list.
const FIRST_WORDS: PackedStringArray = [
	"Back", "Tin", "Chalk", "Gravel", "Rusty", "Dusty", "Mossy", "Windy", "Quiet", "Crooked",
	"Low", "Long", "Lamp", "Cinder", "Puddle", "Shed", "Top", "Bottom", "Far", "Hollow"]
const SECOND_WORDS: PackedStringArray = [
	"Lot", "Yard", "Corner", "Patch", "Court", "Steps", "Gate", "Wall", "Pit", "Row", "Plot",
	"Ramp", "Bend", "Nook", "Slab", "Square"]
## How wide the control of a line is, and the least width of the lines.
const FIELD_WIDTH := 264.0
const COLUMN_WIDTH := 520.0

## The grounds the edited one is saved to. Set it before the screen is
## built, or leave it to the screen to ask the game.
var grounds: GroundDatabase
## The ground as it is being built: a copy that belongs to the editor.
var ground: GroundData
## Where "Random", the made-up names and the shuffled numbers come from.
var rng := RandomNumberGenerator.new()
var preview: GroundPreview
var scroll: ScrollContainer
var name_edit: LineEdit
var suggest: Button
## For each property of GroundData.FIELDS the control that changes it.
var fields := {}
## For each property that is a number the button that draws another one.
var shuffles := {}
## The time of day the view shows the ground at.
var view_time: UiChooser
## What the editor has to say: whether the ground is saved, what is wrong.
var message: Label
var leave: Button
var random: Button
var delete: Button
var save: Button

## The ground as it was saved last, or null for one that never was.
var _kept: GroundData
var _form: VBoxContainer
## The controls of the lines from top to bottom, for the focus.
var _chain: Array[Control] = []
## For each amount the label that shows it as a number.
var _figures := {}
var _caption: Control


func _init() -> void:
	super()
	heading = "Ground editor"


## Takes the ground to work on. `saved` is true for one of the player's own
## that is in the database, false for one that is new or a copy and is not
## kept anywhere yet. Call it before the screen is built; without it, the
## editor starts a new ground.
func edit(source: GroundData, saved := true) -> void:
	ground = source.copy()
	_kept = source.copy() if saved else null


## A new ground, as the game has always had it, under a made-up name.
static func new_ground(database: GroundDatabase, numbers: RandomNumberGenerator) -> GroundData:
	var made := GroundData.new()
	made.built_in = false
	made.name = made_up_name(database, numbers)
	made.id = database.free_id(made.name)
	return made


## A copy of a ground for the player to change, with an id and a name no
## other ground has: "Old Harbour 2".
static func copy_of(source: GroundData, database: GroundDatabase) -> GroundData:
	var own_name := numbered_name(source.name, database)
	return source.copy(database.free_id(own_name), own_name)


## Two plain words that no ground is called yet, such as "Tin Yard".
static func made_up_name(database: GroundDatabase, numbers: RandomNumberGenerator,
		but_not := "") -> String:
	var made := ""
	for attempt in 60:
		made = "%s %s" % [FIRST_WORDS[numbers.randi_range(0, FIRST_WORDS.size() - 1)],
				SECOND_WORDS[numbers.randi_range(0, SECOND_WORDS.size() - 1)]]
		if made != but_not and not is_name_taken(database, made):
			return made
	return numbered_name(made, database)


## The name with the lowest number behind it that no ground is called yet:
## "Old Harbour 2", and after that "Old Harbour 3".
static func numbered_name(taken: String, database: GroundDatabase) -> String:
	var base := taken.strip_edges()
	var words := base.rsplit(" ", true, 1)
	if words.size() == 2 and words[1].is_valid_int():
		base = words[0]
	var numbered := base
	for number in range(2, 100000):
		var ending := " %d" % number
		numbered = base.left(GroundData.MAX_NAME_LENGTH - ending.length()).strip_edges() + ending
		if not is_name_taken(database, numbered):
			break
	return numbered


## True if a ground of the database is called this, in whatever letters.
static func is_name_taken(database: GroundDatabase, taken: String) -> bool:
	for other in database.grounds:
		if other.name.to_lower() == taken.to_lower():
			return true
	return false


func build() -> void:
	if grounds == null:
		grounds = Ui.grounds()
	if ground == null:
		edit(new_ground(grounds, rng), false)
	var halves := Ui.row(22)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(halves)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size.x = COLUMN_WIDTH
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(scroll)
	_form = Ui.column(8)
	_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_form)

	name_edit = LineEdit.new()
	name_edit.text = ground.name
	name_edit.max_length = GroundData.MAX_NAME_LENGTH
	name_edit.placeholder_text = "Name of the ground"
	name_edit.custom_minimum_size.x = FIELD_WIDTH
	name_edit.text_changed.connect(_on_name_changed)
	_add_line("Name", name_edit)
	suggest = Ui.button("Suggest a name", suggest_name)
	_add_line("Or let the game name it", suggest)
	var group := ""
	for field in GroundData.FIELDS:
		if field["group"] != group:
			group = field["group"]
			_add_caption(group)
		_add_field(field)
	_add_caption("View")
	view_time = UiChooser.new(VIEW_TIMES, 0, FIELD_WIDTH)
	view_time.changed.connect(_show_ground.unbind(1))
	_add_line("Look at it by", view_time)

	var side := Ui.column(8)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 1.15
	halves.add_child(side)
	preview = GroundPreview.new()
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(preview)
	message = Ui.paragraph("", UiTheme.SMALL)
	message.custom_minimum_size.y = 44.0
	side.add_child(message)

	leave = add_footer_button(LEAVE, back)
	random = add_footer_button("Random", randomise)
	delete = add_footer_button(DELETE, _on_delete_pressed, UiTheme.DANGER)
	save = add_footer_button("Save", save_ground, UiTheme.PRIMARY, true)
	leave.focus_exited.connect(func() -> void: leave.text = LEAVE)
	delete.focus_exited.connect(func() -> void: delete.text = DELETE)
	hint.text = "Left and right: change   ·   Escape or B: back"
	_link_focus()
	_show_ground()
	_show_state()


func first_focus() -> Control:
	return fields.get(GroundData.FIELDS[0]["key"], name_edit)


## Leaves the editor. If the ground is not saved as it stands, the first
## press only says so, and the second one leaves.
func back() -> void:
	if is_changed() and leave.text != LEAVE_SURE:
		leave.text = LEAVE_SURE
		Ui.focus(leave)
		return
	close()


## True if the ground is not in the database as it stands.
func is_changed() -> bool:
	return _kept == null or ground.name != _kept.name or not ground.looks_like(_kept)


## True for a ground that was saved at some time.
func is_kept() -> bool:
	return _kept != null


## Saves the ground. Returns false, and says why, if that cannot be done.
func save_ground() -> bool:
	ground.name = name_edit.text.strip_edges()
	if _kept == null:
		ground.id = grounds.free_id(ground.name)
	var refused := grounds.save_user_ground(ground.copy())
	if refused != "":
		_say(refused, true)
		return false
	_kept = ground.copy()
	Ui.set_enabled(delete, true)
	_say("Saved.")
	return true


## Removes the ground from the database, if it is there, and leaves. Stays,
## and says so, if that cannot be done.
func delete_ground() -> void:
	var problem := grounds.delete_user_ground(_kept.id) if _kept != null else ""
	if problem != "":
		_say(problem, true)
		return
	close()


## Makes another place of the ground altogether. Its name stays.
func randomise() -> void:
	ground.randomise(rng)
	Ui.play(&"change")
	_show_values()
	_after_change()


## Puts a made-up name in place of the one the ground has.
func suggest_name() -> void:
	ground.name = made_up_name(grounds, rng, ground.name)
	name_edit.text = ground.name
	_show_state()


## Gives a property that is a number another value, drawn from its range.
func shuffle(key: String) -> void:
	var field := GroundData.field(key)
	var low := int(field["low"])
	var count := int(field["high"]) - low + 1
	if count < 2:
		return
	var drawn := (int(ground.get(key)) - low + rng.randi_range(1, count - 1)) % count
	ground.set(key, low + drawn)
	_show_values()
	_after_change()


func _add_caption(text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 4.0
	_form.add_child(gap)
	_caption = Ui.label(Ui.caps(text), UiTheme.CAPTION)
	_form.add_child(_caption)


func _add_line(caption: String, control: Control) -> UiRow:
	var line := UiRow.new(caption, control)
	_form.add_child(line)
	_chain.append(control)
	# The first line of a part is shown together with the name of the part.
	control.focus_entered.connect(_reveal.bind(_caption if _caption != null else line, line),
			CONNECT_DEFERRED)
	_caption = null
	return line


## Adds the line of one property, with a control that fits its kind.
func _add_field(field: Dictionary) -> void:
	var key: String = field["key"]
	var value: Variant = ground.get(key)
	match field["kind"]:
		GroundData.Kind.CHOICE:
			var chooser := UiChooser.new(field["names"], int(value), FIELD_WIDTH)
			chooser.changed.connect(func(index: int) -> void: _set_value(key, index))
			fields[key] = chooser
		GroundData.Kind.COLOUR:
			var swatches := UiSwatches.new(GroundData.PALETTE, value, FIELD_WIDTH)
			swatches.changed.connect(
					func(_place: int) -> void: _set_value(key, swatches.colour()))
			fields[key] = swatches
		GroundData.Kind.AMOUNT:
			var slider := HSlider.new()
			slider.min_value = field["low"]
			slider.max_value = field["high"]
			slider.step = field["step"]
			slider.value = float(value)
			slider.custom_minimum_size = Vector2(FIELD_WIDTH - 56.0, 30.0)
			slider.value_changed.connect(func(amount: float) -> void: _set_value(key, amount))
			fields[key] = slider
		GroundData.Kind.SWITCH:
			var toggle := CheckButton.new()
			toggle.button_pressed = value == true
			toggle.toggled.connect(func(on: bool) -> void: _set_value(key, on))
			fields[key] = toggle
		GroundData.Kind.NUMBER:
			var low := int(field["low"])
			var numbers := PackedStringArray()
			for number in range(low, int(field["high"]) + 1):
				numbers.append(str(number))
			var counter := UiChooser.new(numbers, int(value) - low, FIELD_WIDTH)
			counter.changed.connect(func(index: int) -> void: _set_value(key, low + index))
			fields[key] = counter
	var control: Control = fields[key]
	var line := _add_line(field["label"], control)
	if field["kind"] == GroundData.Kind.AMOUNT:
		var figure := Ui.label("", UiTheme.SMALL)
		figure.custom_minimum_size.x = 40.0
		figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		control.get_parent().add_child(figure)
		control.get_parent().move_child(figure, control.get_index())
		_figures[key] = figure
		_show_figure(key)
	elif field["kind"] == GroundData.Kind.NUMBER:
		shuffles[key] = Ui.button("Shuffle", shuffle.bind(key))
		_add_line("Other %s" % str(field["label"]).to_lower(), shuffles[key])


func _on_name_changed(text: String) -> void:
	ground.name = text.strip_edges()
	_show_state()


func _on_delete_pressed() -> void:
	if delete.text == DELETE:
		delete.text = DELETE_SURE
	else:
		delete_ground()


func _set_value(key: String, value: Variant) -> void:
	ground.set(key, value)
	_after_change()


## What follows every change of the ground: the view and the small print.
func _after_change() -> void:
	for key: String in _figures:
		_show_figure(key)
	_show_ground()
	_show_state()


## Puts every control at the value the ground has, without a sound.
func _show_values() -> void:
	for field in GroundData.FIELDS:
		var key: String = field["key"]
		var value: Variant = ground.get(key)
		var control: Control = fields[key]
		match field["kind"]:
			GroundData.Kind.CHOICE:
				(control as UiChooser).index = int(value)
			GroundData.Kind.COLOUR:
				(control as UiSwatches).show_colour(value)
			GroundData.Kind.AMOUNT:
				(control as HSlider).set_value_no_signal(float(value))
			GroundData.Kind.SWITCH:
				(control as CheckButton).set_pressed_no_signal(value == true)
			GroundData.Kind.NUMBER:
				(control as UiChooser).index = int(value) - int(field["low"])


## Shows an amount as a number with as many places as its steps have.
func _show_figure(key: String) -> void:
	var places := step_decimals(GroundData.field(key)["step"])
	(_figures[key] as Label).text = String.num(float(ground.get(key)), places).pad_decimals(places)


func _show_ground() -> void:
	preview.show_ground(ground, view_time.index - 1)


func _show_state() -> void:
	Ui.set_enabled(delete, _kept != null)
	if _kept == null:
		_say("A new ground. It is kept once it is saved.")
	elif is_changed():
		_say("Changed. Save it to keep the changes.")
	else:
		_say("")


func _say(text: String, wrong := false) -> void:
	message.text = text
	message.add_theme_color_override(&"font_color",
			UiTheme.BRICK.lightened(0.25) if wrong else UiTheme.DUST)


## Scrolls the lines so that everything from `top` to `bottom` can be seen.
func _reveal(top: Control, bottom: Control) -> void:
	if not is_inside_tree():
		return
	var from := top.position.y - 4.0
	var to := bottom.position.y + bottom.size.y + 4.0
	if from < scroll.scroll_vertical:
		scroll.scroll_vertical = floori(from)
	elif to > scroll.scroll_vertical + scroll.size.y:
		scroll.scroll_vertical = ceili(to - scroll.size.y)


## Up and down go through the lines to "Save" and round again; the buttons
## along the bottom lie side by side.
func _link_focus() -> void:
	var chain: Array[Control] = []
	chain.append_array(_chain)
	chain.append(save)
	Ui.link_column(chain)
	var buttons: Array[Control] = [leave, random, delete, save]
	Ui.link_row(buttons)
	var last: Control = _chain.back()
	for button in buttons:
		Ui.link(button, SIDE_TOP, last)
		Ui.link(button, SIDE_BOTTOM, _chain[0])
	for i in buttons.size() - 1:
		buttons[i].focus_next = buttons[i].get_path_to(buttons[i + 1])
		buttons[i + 1].focus_previous = buttons[i + 1].get_path_to(buttons[i])
	last.focus_next = last.get_path_to(leave)
	leave.focus_previous = leave.get_path_to(last)
	Ui.close_sides(_chain)
