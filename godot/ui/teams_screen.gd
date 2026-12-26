# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamsScreen
extends UiScreen
## All teams there are: the ones somebody made, then the ones that come with
## the game. A team of one's own can be changed and deleted; a team of the
## game can only be looked at. Any team can be copied, and the copy is one's
## own. A new team starts with a name, a kit and a squad drawn at random.
##
## A team of one's own that has the id of a team of the game stands in for
## it: it is listed with one's own and says whose place it has taken, and
## when it is deleted the team of the game is there again.
##
## Files in the folder for teams that hold no team one could play with are
## named below one's own, with what is wrong with them.

const OWN := "Your team"
const OF_THE_GAME := "Team of the game"
const OPEN_HINT := "Enter or A: open"

## The id of the team that was chosen last, kept for as long as the game runs.
static var remembered := ""

## The teams to show. Set it before the screen is built, or leave it to the
## screen to ask the game.
var database: TeamDatabase
var rows: Array[TeamRow] = []
## The team the buttons act on, or null if there is none.
var current: TeamData
var card: TeamCard
var open_button: Button
var copy_button: Button
var delete_button: Button
var leave: Button
var new_button: Button
## Which files are left out of the list, and why.
var refused: Label

var _list: VBoxContainer
## When the mouse was moved last, in milliseconds since the start.
var _mouse_moved_at := -10000


func _init() -> void:
	super()
	heading = "Teams"


func build() -> void:
	if database == null:
		database = Ui.teams()
	add_child(PadRepeat.new())
	var halves := Ui.row(24)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(halves)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.45
	halves.add_child(scroll)
	_list = Ui.column(4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

	card = TeamCard.new()
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	halves.add_child(card)

	leave = add_footer_button("Back", back)
	open_button = add_footer_button("Change", open_current)
	copy_button = add_footer_button("Copy", copy_current)
	delete_button = add_footer_button("Delete", delete_current, UiTheme.DANGER)
	new_button = add_footer_button("New team", new_team, UiTheme.PRIMARY, true)
	_fill()


func first_focus() -> Control:
	var row := row_of(current.id) if current != null else null
	return row if row != null else new_button


func back() -> void:
	Ui.play(&"back")
	Ui.go(Ui.START)


## The row of the team with this id, or null.
func row_of(id: String) -> TeamRow:
	for row in rows:
		if row.team.id == id:
			return row
	return null


## Makes the team with this id the one the buttons act on.
func select(id: String) -> void:
	var team := database.find(id)
	if team == null:
		return
	current = team
	remembered = id
	for row in rows:
		row.current = row.team == team
	card.show_team(team, KitPalette.kit_of(team), describe(team))
	open_button.text = "Change" if is_own(team) else "Look at"
	Ui.set_enabled(delete_button, is_own(team))
	EditorParts.tell(hint, OPEN_HINT)


## True for a team somebody made.
static func is_own(team: TeamData) -> bool:
	return not team.built_in


## Whose a team is, in a few words.
static func describe(team: TeamData) -> String:
	if not is_own(team):
		return OF_THE_GAME
	var text := OWN
	var replaced := TeamDatabase.built_in_name(team.id)
	if replaced != "":
		text += "  ·  in place of %s" % (replaced if replaced != team.name else "the game's")
	if team.unlimited:
		text += "  ·  no limit"
	return text


## Opens the team that is chosen: one's own to change it, a team of the game
## to look at it.
func open_current() -> void:
	if current != null:
		edit(TeamDraft.of(database, current), not is_own(current))


## Opens a copy of the team that is chosen as a new team.
func copy_current() -> void:
	if current != null:
		edit(TeamDraft.copy_of(database, current))


## Opens a new team.
func new_team() -> void:
	edit(TeamDraft.fresh(database))


## Lays the editor over this screen. When it is left, the list shows the
## teams as they are then.
func edit(draft: TeamDraft, look_only := false) -> TeamEditorScreen:
	if above() != null:
		return null
	var editor := TeamEditorScreen.new(draft, look_only)
	open(editor)
	editor.copy_wanted.connect(_on_copy_wanted.bind(editor))
	editor.closed.connect(_on_editor_closed.bind(editor))
	return editor


## Asks whether the team that is chosen is to go, and deletes it if so.
func delete_current() -> void:
	if current == null or not is_own(current):
		return
	var replaced := TeamDatabase.built_in_name(current.id)
	var detail := "It cannot be brought back."
	if replaced != "":
		detail += " %s, the team of the game it stands in for, is there again afterwards." \
				% replaced
	var question := QuestionScreen.new("Delete %s?" % current.name, detail,
			["Delete the team", "Keep it"], 0)
	open(question)
	question.answered.connect(_on_delete_answered.bind(current.id))


func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and not motion.relative.is_zero_approx():
		_mouse_moved_at = Time.get_ticks_msec()


## Shows the teams as they are now and keeps the choice where it was, or as
## near to it as can be.
func _fill() -> void:
	var wanted := current.id if current != null else remembered
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	rows.clear()
	var own: Array[TeamData] = []
	var of_the_game: Array[TeamData] = []
	for team in database.teams:
		(own if is_own(team) else of_the_game).append(team)
	_list.add_child(Ui.label(Ui.caps("Your teams"), UiTheme.CAPTION))
	if own.is_empty():
		_list.add_child(Ui.paragraph("None yet. Make a new one, or copy a team of the game.",
				UiTheme.SMALL))
	for team in own:
		# One word at most, to leave the room to the name. The card says
		# the rest.
		var note := ""
		if TeamDatabase.built_in_name(team.id) != "":
			note = "stand-in"
		elif team.unlimited:
			note = "no limit"
		_add_row(team, note)
	refused = EditorParts.refused_note(database.refused)
	_list.add_child(refused)
	var caption := Ui.label(Ui.caps("Teams of the game"), UiTheme.CAPTION)
	caption.custom_minimum_size.y = 30.0
	caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_list.add_child(caption)
	for team in of_the_game:
		_add_row(team, "")
	current = null
	if not rows.is_empty():
		select(wanted if database.find(wanted) != null else rows[0].team.id)
	_link_focus()


func _add_row(team: TeamData, note: String) -> void:
	var row := TeamRow.new(team, note)
	row.pressed.connect(_on_row_pressed.bind(row))
	row.focus_entered.connect(_on_row_focused.bind(row))
	_list.add_child(row)
	rows.append(row)


## A row that is chosen already opens its team; another one is chosen first.
func _on_row_pressed(row: TeamRow) -> void:
	if current == row.team:
		open_current()
	else:
		select(row.team.id)


## The keys choose a team by going to it. The mouse only passes over the
## rows on its way to the buttons, so it has to press.
func _on_row_focused(row: TeamRow) -> void:
	if Time.get_ticks_msec() - _mouse_moved_at > 300:
		select(row.team.id)


func _on_copy_wanted(editor: TeamEditorScreen) -> void:
	var source := editor.draft.team
	editor.close()
	edit(TeamDraft.copy_of(database, source))


func _on_editor_closed(editor: TeamEditorScreen) -> void:
	var id := editor.draft.team.id
	_fill()
	if database.find(id) != null:
		select(id)
	Ui.focus(first_focus())


func _on_delete_answered(index: int, id: String) -> void:
	if index != 0:
		return
	var problem := database.delete_user_team(id)
	_fill()
	Ui.focus(first_focus())
	if problem != "":
		EditorParts.tell(hint, problem, true)


## Up and down walk through the list and on to the buttons along the bottom;
## right leads from a team straight to what can be done with it.
func _link_focus() -> void:
	var chain: Array[Control] = []
	chain.append_array(rows)
	chain.append(leave)
	Ui.link_column(chain)
	var buttons: Array[Control] = [leave, open_button, copy_button, delete_button, new_button]
	Ui.link_row(buttons, true)
	var first: Control = chain[0]
	for i in buttons.size():
		var button := buttons[i]
		Ui.link(button, SIDE_TOP, chain[-2] if chain.size() > 1 else button)
		Ui.link(button, SIDE_BOTTOM, first)
		button.focus_next = button.get_path_to(buttons[i + 1] if i + 1 < buttons.size()
				else first)
		if i > 0:
			button.focus_previous = button.get_path_to(buttons[i - 1])
	first.focus_previous = first.get_path_to(new_button)
	for row in rows:
		Ui.link(row, SIDE_RIGHT, open_button)
		Ui.link(row, SIDE_LEFT, row)
