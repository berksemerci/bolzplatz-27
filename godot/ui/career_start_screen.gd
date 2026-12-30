# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerStartScreen
extends SeasonStartScreen
## The way into a career from the main menu: the careers that are saved, to
## go on with one or to delete it, and the form for a new one. The form is
## that of a season, with a name for the career on top.
##
## This is the only screen that knows where the careers are kept. It hands
## the career that is chosen to the hub in a session that saves it whenever
## it changes.

const LONGEST_NAME := 28
const NAME_TAKEN := "There is a career of this name already."
const NO_NAME := "The career needs a name."
const LEFT_OUT := "Not in a career, where every team keeps to the budget: %s."
const LEFT_OUT_SHORT := "Over the budget: %s."
const NOT_DELETED := "The career could not be deleted."
const PASSED_OVER := "%d file%s in the folder of the careers cannot be read and %s left alone."
## For careers that were saved before there were four divisions.
const OUTDATED_CAREERS := "%d career%s of an earlier version, with two divisions, cannot " \
		+ "go on and %s left alone."
const FROM_THE_BOTTOM := "Every career starts in the %s, on an empty lot. Your team keeps its " \
		+ "name, its kit and its people, but they play at the level of that division."

## The name of the career that was chosen last, kept for as long as the game
## runs.
static var remembered_name := ""

## Where the careers are kept. Set it before the screen is built, or leave
## it at the folder of the game.
var careers: CareerStore
var rows: Array[CareerRow] = []
## The career that is chosen in the list, or null.
var current: Career
var name_field: TextField
var delete_button: Button
## What went wrong when a new career was saved, or "".
var problem := ""

var _list: VBoxContainer
var _details: VBoxContainer
var _unreadable: Label
## The careers that have been read for the card, by their names.
var _read := {}
## True as long as the name of the career follows the team that is picked.
var _name_follows := true
var _mouse: MouseWatch


func _init() -> void:
	super()
	heading = "Career"


## The names of the teams somebody made that are not let into a career.
static func left_out(from: TeamDatabase) -> PackedStringArray:
	var names := PackedStringArray()
	for team in from.teams:
		if not team.built_in and not TeamBudget.keeps_to(team):
			names.append(team.name)
	return names


func build() -> void:
	if careers == null:
		careers = CareerStore.new()
	if database == null:
		database = Ui.teams()
	add_child(PadRepeat.new())
	_mouse = MouseWatch.new()
	add_child(_mouse)
	entrants = teams_for_a_season(database)
	_build_saved_view()
	_build_new_view()
	_build_buttons()
	_fill()
	_show_view(rows.is_empty())


func first_focus() -> Control:
	if is_setting_up():
		return super()
	return _chosen_row()


## Escape leads from the new career back to the list, if there is one.
func back() -> void:
	Ui.play(&"back")
	if is_setting_up() and not rows.is_empty():
		_show_view(false)
		Ui.focus(first_focus())
	else:
		Ui.go(Ui.START)


## Without a career there is no list, and the form has to say which files
## cannot be read.
func warning() -> String:
	return _unreadable.text if careers.passed_over > 0 and rows.is_empty() else ""


## Says which files hold no career that can go on, or "".
func unread_text() -> String:
	var notes := PackedStringArray()
	for note: Array in [[OUTDATED_CAREERS, careers.outdated],
			[PASSED_OVER, careers.passed_over - careers.outdated]]:
		var count: int = note[1]
		if count > 0:
			notes.append(note[0] % [count, "" if count == 1 else "s",
					"is" if count == 1 else "are"])
	return " ".join(notes)


func keys() -> String:
	if not is_setting_up():
		return "Enter or A: go on with it"
	var absent := "" if is_high() else absent_teams(true)
	return absent if absent != "" else "Enter or A: pick the team"


## A career has no place for teams without a limit either.
func absent_teams(short := false) -> String:
	var notes := PackedStringArray()
	var names := left_out(database)
	if not names.is_empty():
		notes.append(LEFT_OUT_SHORT % name_some(names, 1) if short
				else LEFT_OUT % name_some(names))
	var no_room := super(short)
	if no_room != "":
		notes.append(no_room)
	return " ".join(notes)


## With the name among the lines of the form, the card has room for the five
## who start only on a high screen.
func fit() -> void:
	super()
	if card != null:
		show_squad(card, size.y >= HIGH)
	for row in rows:
		row.custom_minimum_size.y = 62.0 if is_roomy() else 54.0


## Opens the career that is chosen, or begins the new one.
func go_on() -> void:
	if not is_setting_up():
		if current != null:
			_open_career(current)
		return
	var own := chosen_team()
	if own == null or not _check_name():
		Ui.focus(name_field)
		return
	var career := Career.create(entrants, own.id, randi(), name_field.text.strip_edges())
	if career == null:
		return
	career.half_seconds = QuickMatchScreen.HALF_SECONDS[half.index]
	career.level = level.index
	problem = careers.save_career(career)
	if problem != "":
		show_hint(problem)
		return
	_open_career(career)


## Makes the career of this name the one the card shows and the buttons act
## on.
func select(career_name: String) -> void:
	if not _read.has(career_name):
		_read[career_name] = careers.load_career(career_name)
	current = _read[career_name]
	remembered_name = career_name
	for row in rows:
		row.current = row.career_name == career_name
	_show_details()
	Ui.set_enabled(go, is_setting_up() or current != null)


## Asks whether the career that is chosen is to go, and deletes it if so.
func delete_current() -> void:
	if current == null or is_setting_up():
		return
	var question := QuestionScreen.new("Delete %s?" % current.name,
			"The career with all its %s is gone for good." % ("seasons"
			if current.season.number > 1 else "matches"), ["Delete the career", "Keep it"], 0)
	open(question)
	question.answered.connect(_on_delete_answered.bind(current.name))


func _open_career(career: Career) -> void:
	remembered_name = career.name
	CareerSession.new(career, careers).open()


func _on_delete_answered(index: int, career_name: String) -> void:
	if index != 0:
		return
	var deleted := careers.delete_career(career_name)
	_read.erase(career_name)
	_fill()
	_show_view(rows.is_empty())
	Ui.focus(first_focus())
	if not deleted and careers.has(career_name):
		show_hint(NOT_DELETED)


func _build_buttons() -> void:
	leave = add_footer_button("Back", back)
	delete_button = add_footer_button("Delete", delete_current, UiTheme.DANGER)
	fresh = add_footer_button("New career", show_new_season)
	go = add_footer_button(CONTINUE, go_on, UiTheme.PRIMARY, true)


## The careers on the left, and on the right a card with where the one that
## is chosen stands.
func _build_saved_view() -> void:
	var view := Ui.row(20)
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(view)
	_saved_view = view
	var left := Ui.column(6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.15
	view.add_child(left)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(scroll)
	_list = Ui.column(5)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_unreadable = Ui.paragraph("", UiTheme.SMALL)
	left.add_child(_unreadable)
	var holder := Ui.column(0)
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.add_child(holder)
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	holder.add_child(card)
	_details = Ui.column(6)
	card.add_child(_details)


## The teams to pick from. All of them start at the bottom and equally good, so
## neither divisions nor ratings are shown.
func make_board() -> TeamBoard:
	var made := TeamBoard.new(entrants, [], Season.DIVISION_SIZE, true)
	for tile in made.tiles:
		tile.rated = false
	return made


## Shows a team on the card as it begins the career.
func _show_card(team: TeamData) -> void:
	var starter := Career.beginner(team, entrants)
	starter.ground = GroundDatabase.LOT_ID
	var starts_in := Season.DIVISION_NAMES[-1]
	card.show_team(starter, MatchSetup.new(starter, starter).kits()[0],
			"Your team  ·  %s" % starts_in if team == chosen_team() else starts_in)


## The form of a season with the name of the career above the half length, and
## where a career starts below the card.
func _build_new_view() -> void:
	super()
	var start := Ui.paragraph(FROM_THE_BOTTOM % Season.DIVISION_NAMES[-1], UiTheme.SMALL)
	_side.add_child(start)
	_side.move_child(start, card.get_index() + 1)
	name_field = TextField.new("Name of the career", LONGEST_NAME)
	name_field.edited.connect(_on_name_edited)
	var name_row := EditorParts.row("Career name", name_field)
	var at := (half.get_parent().get_parent() as Control).get_index()
	_side.add_child(name_row)
	_side.move_child(name_row, at)
	_suggest_name()


## Lists the careers that are saved now and keeps the choice where it was,
## or on the one that was saved last.
func _fill() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	rows.clear()
	for entry in careers.list():
		var row := CareerRow.new(entry)
		row.pressed.connect(_on_row_pressed.bind(row))
		row.focus_entered.connect(_on_row_focused.bind(row))
		_list.add_child(row)
		rows.append(row)
	_unreadable.text = unread_text()
	_unreadable.visible = _unreadable.text != ""
	current = null
	if not rows.is_empty():
		var wanted := rows[0].career_name
		for row in rows:
			if row.career_name == remembered_name:
				wanted = remembered_name
		select(wanted)
	fit()


## Fills the card: the team, what is due, the target and how it is played.
func _show_details() -> void:
	for child in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	saved_lines.clear()
	if current == null:
		return
	var own := current.own_team()
	saved_lines = lines_about(current.season, current.half_seconds, current.level)
	if current.due() != Career.Stage.SEASON:
		saved_lines[-2] = "Summer: %s" % Career.stage_title(current.stage).to_lower()
	elif not current.target.is_empty():
		saved_lines.insert(saved_lines.size() - 1,
				"Target: %s" % CareerText.lower(current.target["text"]))
	_details.add_child(Ui.label(Ui.caps(current.name), UiTheme.CAPTION))
	var top := Ui.row(12)
	_details.add_child(top)
	var kit := KitView.new(36.0)
	if own != null:
		kit.show_kit(KitPalette.kit_of(own))
	top.add_child(kit)
	var texts := Ui.column(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(texts)
	texts.add_child(FitLabel.new(own.name if own != null else "No team of your own", 26))
	texts.add_child(Ui.label(saved_lines[0], UiTheme.STRONG))
	var strip := SeasonCalendar.new(true)
	strip.show_season(current.season)
	_details.add_child(strip)
	for i in range(1, saved_lines.size()):
		_details.add_child(Ui.paragraph(saved_lines[i], UiTheme.DIM))


func _show_view(setting_up: bool) -> void:
	super(setting_up)
	fresh.visible = not setting_up
	Ui.set_enabled(fresh, fresh.visible)
	delete_button.visible = not setting_up
	Ui.set_enabled(delete_button, not setting_up)
	Ui.set_enabled(go, setting_up or current != null)
	_link_focus()


## Picking a team with a name of its own typed in leaves the name alone.
func _on_tile_toggled(on: bool, tile: TeamTile) -> void:
	super(on, tile)
	if on:
		_suggest_name()


## Names the career after the team, as long as nobody has given it a name.
func _suggest_name() -> void:
	var own := chosen_team()
	if own != null and _name_follows:
		name_field.text = careers.free_name(own.name)
		show_hint()


func _on_name_edited(text: String) -> void:
	_name_follows = text.strip_edges() == ""
	_check_name()


## Says what is wrong with the name. Returns true if nothing is.
func _check_name() -> bool:
	var wanted := name_field.text.strip_edges()
	var wrong := ""
	if wanted == "":
		wrong = NO_NAME
	elif careers.free_name(wanted) != wanted:
		wrong = NAME_TAKEN
	show_hint(wrong)
	return wrong == ""


func _chosen_row() -> CareerRow:
	for row in rows:
		if row.current:
			return row
	return rows[0] if not rows.is_empty() else null


## A row that is chosen already is gone on with; another one is chosen
## first.
func _on_row_pressed(row: CareerRow) -> void:
	if row.current and current != null:
		go_on()
	else:
		select(row.career_name)


func _on_row_focused(row: CareerRow) -> void:
	if not _mouse.leads():
		select(row.career_name)


## Up and down walk through the list and on to the buttons. In the form the
## way over the board is that of a season, with the name on top of the
## lines beside it.
func _link_focus() -> void:
	if is_setting_up():
		super()
		var form: Array[Control] = [name_field, half, level, go]
		Ui.link_column(form, false)
		Ui.link(name_field, SIDE_TOP, name_field)
		Ui.link(go, SIDE_BOTTOM, go)
		var edge := board.right_edge()
		for i in edge.size():
			@warning_ignore("integer_division")
			Ui.link(edge[i], SIDE_RIGHT, form[mini(i * 3 / maxi(edge.size(), 1), 2)])
		Ui.link(name_field, SIDE_LEFT, edge[0] if not edge.is_empty() else name_field)
		Ui.close_sides(form)
		if not board.tiles.is_empty():
			var last_tile := board.tiles[-1]
			last_tile.focus_next = last_tile.get_path_to(name_field)
			name_field.focus_previous = name_field.get_path_to(last_tile)
		level.focus_next = level.get_path_to(leave)
		go.focus_previous = go.get_path_to(leave)
		return
	var chain: Array[Control] = []
	chain.append_array(rows)
	chain.append(go if go.focus_mode == Control.FOCUS_ALL else leave)
	Ui.link_column(chain)
	var buttons: Array[Control] = [leave, delete_button, fresh]
	if go.focus_mode == Control.FOCUS_ALL:
		buttons.append(go)
	Ui.link_row(buttons, true)
	for i in buttons.size():
		var button := buttons[i]
		Ui.link(button, SIDE_TOP, chain[-2] if chain.size() > 1 else button)
		Ui.link(button, SIDE_BOTTOM, chain[0] if chain.size() > 1 else button)
		button.focus_next = button.get_path_to(buttons[(i + 1) % buttons.size()])
		button.focus_previous = button.get_path_to(buttons[(i + buttons.size() - 1)
				% buttons.size()])
	if rows.is_empty():
		return
	rows[-1].focus_next = rows[-1].get_path_to(leave)
	leave.focus_previous = leave.get_path_to(rows[-1])
	buttons[-1].focus_next = buttons[-1].get_path_to(rows[0])
	rows[0].focus_previous = rows[0].get_path_to(buttons[-1])
	for row in rows:
		Ui.link(row, SIDE_LEFT, row)
		Ui.link(row, SIDE_RIGHT, buttons[-1])
