# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundsScreen
extends UiScreen
## The grounds there are to play at: the player's own first, then the ones
## that come with the game. The ground whose line has the focus is seen in a
## live view beside the list, and the buttons under the view act on it. A
## ground of the game can only be copied; a copy, like a new ground, is the
## player's own and opens in the editor. Files in the folder for grounds that
## hold none are named below the player's own, with what is wrong with them.

const DELETE := "Delete"
const DELETE_SURE := "Sure? Press again"

## The grounds that are listed, and the teams that are at home at them. Set
## them before the screen is built, or leave it to the screen to ask the game.
var grounds: GroundDatabase
var teams: TeamDatabase
var preview: GroundPreview
## The lines of the list from top to bottom.
var entries: Array[GroundEntry] = []
## The ground the buttons under the view act on.
var picked: GroundData
## What is said about that ground under the view.
var title: FitLabel
var about: Label
var edit: Button
var copy: Button
var delete: Button
var leave: Button
var create: Button
## Which files are left out of the list, and why.
var refused: Label

var _list: VBoxContainer


func _init() -> void:
	super()
	heading = "Grounds"


func build() -> void:
	if grounds == null:
		grounds = Ui.grounds()
	if teams == null:
		teams = Ui.teams()
	var halves := Ui.row(22)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(halves)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size.x = 400.0
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(scroll)
	_list = Ui.column(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

	var side := Ui.column(6)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 1.15
	halves.add_child(side)
	preview = GroundPreview.new()
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(preview)
	title = FitLabel.new("", 24)
	side.add_child(title)
	about = Ui.label("", UiTheme.SMALL)
	about.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	side.add_child(about)
	var actions := Ui.row(12)
	side.add_child(actions)
	edit = Ui.button("Edit", edit_picked)
	copy = Ui.button("Copy", copy_picked)
	delete = Ui.button(DELETE, _on_delete_pressed, UiTheme.DANGER)
	delete.focus_exited.connect(func() -> void: delete.text = DELETE)
	for action: Button in [edit, copy, delete]:
		actions.add_child(action)

	leave = add_footer_button("Back", back)
	create = add_footer_button("New ground", new_ground)
	_fill_list("")


func first_focus() -> Control:
	return entry_of(picked.id) if picked != null else leave


func back() -> void:
	Ui.play(&"back")
	Ui.go(Ui.START)


## The line of the ground with this id, or null.
func entry_of(id: String) -> GroundEntry:
	for entry in entries:
		if entry.ground.id == id:
			return entry
	return null


## Opens the ground the buttons act on in the editor, if it is the player's.
func edit_picked() -> void:
	if picked != null and not GroundDatabase.is_of_the_game(picked.id):
		_open_editor(picked, true)


## Opens a copy of that ground in the editor. It is kept once it is saved.
func copy_picked() -> void:
	if picked != null:
		_open_editor(GroundEditor.copy_of(picked, grounds), false)


## Opens a new ground in the editor.
func new_ground() -> void:
	_open_editor(null, false)


## Removes that ground for good, if it is the player's.
func delete_picked() -> void:
	if picked == null or GroundDatabase.is_of_the_game(picked.id):
		return
	var place := entries.find(entry_of(picked.id))
	var problem := grounds.delete_user_ground(picked.id)
	_fill_list("")
	_pick(entries[clampi(place, 0, entries.size() - 1)].ground)
	Ui.focus(first_focus())
	if problem != "":
		EditorParts.tell(hint, problem, true)


func _open_editor(ground: GroundData, saved: bool) -> void:
	if above() != null:
		return
	var editor := GroundEditor.new()
	editor.grounds = grounds
	if ground != null:
		editor.edit(ground, saved)
	open(editor)
	editor.closed.connect(_on_editor_closed.bind(editor))


## Back from the editor: the list is made again, and the focus goes to the
## ground that was worked on if it is there.
func _on_editor_closed(editor: GroundEditor) -> void:
	var id := editor.ground.id if editor.is_kept() else ""
	_fill_list(id)
	var entry: Control = entry_of(id)
	if entry == null and is_inside_tree():
		# The button the editor was opened with may be off for the ground
		# that is picked now.
		var holder := get_viewport().gui_get_focus_owner()
		if holder == null or holder.focus_mode != Control.FOCUS_ALL:
			entry = first_focus()
	if entry != null:
		Ui.focus(entry)


## Deleting takes two presses, so that it does not happen by mistake.
func _on_delete_pressed() -> void:
	if delete.text == DELETE:
		delete.text = DELETE_SURE
	else:
		delete_picked()


func _on_entry_chosen() -> void:
	Ui.focus(copy if GroundDatabase.is_of_the_game(picked.id) else edit)


## Makes the lines of the list anew and picks the ground with this id, or
## the one that was picked before, or the first.
func _fill_list(id: String) -> void:
	var before := picked.id if picked != null else ""
	for entry in entries:
		_list.remove_child(entry)
		entry.queue_free()
	entries.clear()
	if refused != null:
		_list.remove_child(refused)
		refused.queue_free()
	var own: Array[GroundData] = []
	var of_the_game: Array[GroundData] = []
	for ground in grounds.grounds:
		if GroundDatabase.is_of_the_game(ground.id):
			of_the_game.append(ground)
		else:
			own.append(ground)
	for ground in own + of_the_game:
		var entry := GroundEntry.new(ground, _at_home(ground))
		entry.focus_entered.connect(_pick.bind(ground))
		entry.chosen.connect(_on_entry_chosen)
		_list.add_child(entry)
		entries.append(entry)
	refused = EditorParts.refused_note(grounds.refused)
	_list.add_child(refused)
	_list.move_child(refused, own.size())
	_link_focus()
	var found := entry_of(id)
	if found == null:
		found = entry_of(before)
	_pick(found.ground if found != null else entries[0].ground)


## Makes this the ground that is seen and that the buttons act on.
func _pick(ground: GroundData) -> void:
	picked = ground
	for entry in entries:
		entry.picked = entry.ground == ground
	preview.show_ground(ground)
	var own := not GroundDatabase.is_of_the_game(ground.id)
	title.text = ground.name
	about.text = "One of your own grounds." if own \
			else "A ground of the game. Copy it to make one of your own from it."
	Ui.set_enabled(edit, own)
	Ui.set_enabled(delete, own)
	delete.text = DELETE
	EditorParts.tell(hint, HINT)
	# Left of the buttons lies the line they act on.
	Ui.link(edit, SIDE_LEFT, entry_of(ground.id))


## The teams that are at home at a ground: "Harbour Herons", or with more
## than one of them "Harbour Herons and 2 more".
func _at_home(ground: GroundData) -> String:
	var names: Array[String] = []
	for team in teams.teams:
		if grounds.home_of(team).id == ground.id:
			names.append(team.name)
	if names.size() > 1:
		return "%s and %d more" % [names[0], names.size() - 1]
	return names[0] if not names.is_empty() else ""


## Up and down go through the list to "Back" and round again; right leads
## from a line to the buttons under the view, and down from them to the
## buttons along the bottom.
func _link_focus() -> void:
	var chain: Array[Control] = []
	chain.assign(entries)
	chain.append(leave)
	Ui.link_column(chain)
	var buttons: Array[Control] = [leave, create]
	Ui.link_row(buttons)
	Ui.link(create, SIDE_TOP, entries.back())
	Ui.link(create, SIDE_BOTTOM, entries[0])
	var actions: Array[Control] = [edit, copy, delete]
	Ui.link_row(actions)
	for action in actions:
		Ui.link(action, SIDE_BOTTOM, create)
		Ui.link(action, SIDE_TOP, action)
	for entry in entries:
		Ui.link(entry, SIDE_RIGHT, edit)
		Ui.link(entry, SIDE_LEFT, entry)
	var order: Array[Control] = [leave, create, edit, copy, delete]
	for i in order.size() - 1:
		order[i].focus_next = order[i].get_path_to(order[i + 1])
		order[i + 1].focus_previous = order[i + 1].get_path_to(order[i])
	delete.focus_next = delete.get_path_to(entries[0])
	leave.focus_previous = leave.get_path_to(entries.back())
	entries[0].focus_previous = entries[0].get_path_to(delete)
