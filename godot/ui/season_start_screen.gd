# SPDX-License-Identifier: GPL-2.0-or-later
class_name SeasonStartScreen
extends UiScreen
## The way into a season from the main menu. With a season saved, it shows
## where that one stands and goes on with it, or starts a new one in its
## place. Without one, a new season is set up: the team to play it with and
## how long a half lasts and how well the computer plays.
##
## This is the only screen that knows where the season is kept. It reads it
## from its store and hands it on to the hub in a session that saves it
## whenever it changes.

const CONTINUE := "Continue"
const BEGIN := "Begin"
const BEGIN_SURE := "Sure? Replace the saved one"
const UNREADABLE := "The saved season cannot be read. A new one leaves it as %s."
## For a season that was saved before there were four divisions.
const OUTDATED := "The saved season is one of two divisions and cannot go on. " \
		+ "A new one leaves it as %s."
const NO_ROOM := "%d teams take part. The weakest of yours stay out: %s."
## The same where there is a single line for it.
const NO_ROOM_SHORT := "No room for %s."
## No more teams than this are named by a note, the others are counted.
const MOST_NAMED := 3
## From this height on there is room for a note below the form.
const HIGH := 820.0

## What was chosen the last time, kept for as long as the game runs: the id
## of the team and the places of the half length and of the level.
static var remembered := {}

## Where the season is kept. Set it before the screen is built, or leave it
## at the file of the game.
var store: SeasonStore
## The teams to choose from. Set it before the screen is built, or leave it
## to the screen to ask the game.
var database: TeamDatabase
## The season that was found in the store, or null.
var saved: Season
## The teams of a new season, the best first: two rows of the board for each
## division.
var entrants: Array[TeamData] = []
var board: TeamBoard
var card: TeamCard
var half: UiChooser
var level: UiChooser
var leave: Button
var fresh: Button
var go: Button
## What the screen says about the saved season, line by line.
var saved_lines: Array[String] = []

var _saved_view: Control
var _new_view: Control
var _replace_note: Label
var _absent_note: Label
var _side: Control


func _init() -> void:
	super()
	heading = "Season"


## The teams of a new season. Teams people made themselves take part if they
## keep to the budget; if that makes more than there is room for, the weakest
## of the teams that come with the game make room for them. Where a team without
## a limit stands in for one of the game, the team of the game plays. They are
## in the order in which a season puts them into its divisions: the best first.
static func teams_for_a_season(from: TeamDatabase) -> Array[TeamData]:
	var by_rating := func(a: TeamData, b: TeamData) -> bool:
		return a.rating() > b.rating() or (a.rating() == b.rating() and a.id < b.id)
	var wanted: Array[TeamData] = []
	for team in from.teams:
		if team.built_in or TeamBudget.keeps_to(team):
			wanted.append(team)
	for team in TeamDatabase.built_in_teams():
		if not wanted.any(func(other: TeamData) -> bool: return other.id == team.id):
			wanted.append(team)
	wanted.sort_custom(func(a: TeamData, b: TeamData) -> bool:
		if a.built_in != b.built_in:
			return not a.built_in
		return by_rating.call(a, b))
	var chosen: Array[TeamData] = []
	chosen.assign(wanted.slice(0, Season.TEAM_COUNT))
	chosen.sort_custom(by_rating)
	return chosen


## The names of the teams somebody made for which a season has no room: the
## weakest of them, if more of them keep to the budget than can take part.
static func crowded_out(from: TeamDatabase) -> PackedStringArray:
	var chosen := teams_for_a_season(from)
	var names := PackedStringArray()
	for team in from.teams:
		if not team.built_in and TeamBudget.keeps_to(team) and not chosen.has(team):
			names.append(team.name)
	return names


## "A, B and C", or "A, B, C and 2 more" if there are more names than `most`.
static func name_some(names: PackedStringArray, most := MOST_NAMED) -> String:
	var said := names.slice(0, most)
	if names.size() > most:
		said.append("%d more" % (names.size() - most))
	if said.size() < 2:
		return "".join(said)
	return "%s and %s" % [", ".join(said.slice(0, -1)), said[-1]]


## Shows or hides the five who start on the card of a team, and the line
## above them: where room is short, a screen can do without them.
static func show_squad(of: TeamCard, shown: bool) -> void:
	for line in of.lines:
		((line[0] as Control).get_parent() as Control).visible = shown
	for part in of.get_child(0).get_children():
		if part is HSeparator:
			(part as Control).visible = shown


## A session for a season that is kept in a store: it is saved there
## whenever it changes.
static func session_for(season: Season, kept_in: SeasonStore) -> SeasonSession:
	var session := SeasonSession.new(season)
	session.half_seconds = kept_in.half_seconds
	session.level = kept_in.level
	session.on_changed = func(changed: Season) -> String:
		return "" if kept_in.save(changed) == OK else SeasonStore.NOT_SAVED
	return session


func build() -> void:
	if store == null:
		store = SeasonStore.new()
	if database == null:
		database = Ui.teams()
	saved = store.load_season(database)
	entrants = teams_for_a_season(database)
	if saved != null:
		_build_saved_view()
	_build_new_view()
	_build_buttons()
	_show_view(saved == null)


func first_focus() -> Control:
	if is_setting_up():
		var chosen := _chosen_tile()
		return chosen if chosen != null else go
	return go


## Escape leads from the new season back to the saved one, if there is one,
## and to the main menu otherwise.
func back() -> void:
	Ui.play(&"back")
	if is_setting_up() and saved != null:
		_show_view(false)
		Ui.focus(first_focus())
	else:
		Ui.go(Ui.START)


## Where room is short, the column on the right is narrower and the card
## leaves out the five who start, so that the board gets its room.
func fit() -> void:
	if _side != null:
		_side.custom_minimum_size.x = 360.0 if size.x >= 1200.0 else 336.0
		show_squad(card, is_roomy())
		_absent_note.visible = _absent_note.text != "" and is_high()
		show_hint()


## Says in the small print what is wrong, in red: `problem`, or else whatever
## `warning` has to say about a new season. If nothing is, it names the keys.
func show_hint(problem := "") -> void:
	if problem == "" and is_setting_up():
		problem = warning()
	EditorParts.tell(hint, problem if problem != "" else keys(), problem != "")


## What is wrong with what is saved, or "".
func warning() -> String:
	if store.kept_as == "":
		return ""
	return (OUTDATED if store.outdated else UNREADABLE) % store.kept_as


## The keys, or where there is no room for a note below the form which teams
## take no part.
func keys() -> String:
	if not is_setting_up():
		return HINT
	var absent := "" if is_high() else absent_teams(true)
	return absent if absent != "" else "Enter or A: pick the team   ·   Escape or B: back"


## Which of the teams somebody made take no part and why, or "". `short` is
## for a single line.
func absent_teams(short := false) -> String:
	var names := crowded_out(database)
	if names.is_empty():
		return ""
	return NO_ROOM_SHORT % name_some(names, 1) if short \
			else NO_ROOM % [Season.TEAM_COUNT, name_some(names)]


## True on a screen that has room to spare below the form.
func is_high() -> bool:
	return size.y >= HIGH or not is_inside_tree()


## True while a new season is being set up, false while the saved one is
## shown.
func is_setting_up() -> bool:
	return _new_view.visible


## Changes from the saved season to setting up a new one.
func show_new_season() -> void:
	_show_view(true)
	Ui.focus(first_focus())


## The team that is picked for the new season.
func chosen_team() -> TeamData:
	var tile := _chosen_tile()
	return tile.team if tile != null else null


## Goes on with the saved season, or begins the new one. A new season that
## takes the place of a saved one is asked for twice. One that cannot be saved
## does not begin.
func go_on() -> void:
	if not is_setting_up():
		_open(saved)
		return
	var own := chosen_team()
	if own == null:
		return
	if saved != null and go.text == BEGIN:
		go.text = BEGIN_SURE
		return
	var season := Season.create(entrants, own.id, randi())
	if season == null:
		return
	var before := [store.half_seconds, store.level]
	store.half_seconds = QuickMatchScreen.HALF_SECONDS[half.index]
	store.level = level.index
	if store.save(season) != OK:
		store.half_seconds = before[0]
		store.level = before[1]
		show_hint(SeasonStore.NOT_SAVED)
		return
	_open(season)


## Where a season stands, line by line: the matchday, the place in the table,
## what comes next, and how it is played.
static func lines_about(season: Season, half_seconds: float, computer: int) -> Array[String]:
	var lines: Array[String] = []
	var league := season.own_league()
	lines.append("Season %d  ·  matchday %d of %d" % [season.number,
			mini(season.day + 1, season.matchday_count()), season.matchday_count()])
	if league != null:
		lines.append("%s in the %s" % [Season.ordinal(league.position_of(season.own_id)),
				league.name])
	if season.is_over():
		lines.append("The season is over: the next one is waiting.")
	elif season.next_fixture() != null:
		var fixture := season.next_fixture()
		lines.append("Next: %s, %s %s" % [season.next_title(),
				"at home against" if fixture.home == season.own_id else "away at",
				season.team_name(fixture.opponent_of(season.own_id))])
	else:
		lines.append("Next: %s, without a match of your own" % season.next_title())
	lines.append("A half lasts %s  ·  computer: %s" % [_minutes(half_seconds),
			QuickMatchScreen.LEVEL_NAMES[clampi(computer, 0,
			QuickMatchScreen.LEVEL_NAMES.size() - 1)].to_lower()])
	return lines


func _open(season: Season) -> void:
	session_for(season, store).open()


func _forget_question() -> void:
	if go.text == BEGIN_SURE:
		go.text = BEGIN


func _build_buttons() -> void:
	leave = add_footer_button("Back", back)
	fresh = add_footer_button("New season", show_new_season)
	go = add_footer_button(CONTINUE, go_on, UiTheme.PRIMARY, true)
	go.focus_exited.connect(_forget_question)


func _build_saved_view() -> void:
	var own := saved.team(saved.own_id)
	saved_lines = lines_about(saved, store.half_seconds, store.level)
	var view := Ui.row(20)
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(view)
	_saved_view = view
	var holder := Ui.column(0)
	holder.custom_minimum_size.x = 400.0
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_stretch_ratio = 0.8
	view.add_child(holder)
	var plate := PanelContainer.new()
	plate.theme_type_variation = UiTheme.CARD
	holder.add_child(plate)
	var lines := Ui.column(6)
	plate.add_child(lines)
	lines.add_child(Ui.label(Ui.caps("Saved season"), UiTheme.CAPTION))
	var top := Ui.row(12)
	lines.add_child(top)
	var kit := KitView.new(36.0)
	if own != null:
		kit.show_kit({"shirt": own.shirt, "shorts": own.shorts, "socks": own.socks})
	top.add_child(kit)
	var texts := Ui.column(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(texts)
	texts.add_child(FitLabel.new(own.name if own != null else "No team of your own", 26))
	texts.add_child(Ui.label(saved_lines[0], UiTheme.STRONG))
	var strip := SeasonCalendar.new(true)
	strip.show_season(saved)
	lines.add_child(strip)
	for i in range(1, saved_lines.size()):
		lines.add_child(Ui.paragraph(saved_lines[i], UiTheme.DIM))
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.add_child(slab)
	var standings := Ui.column(6)
	slab.add_child(standings)
	var shown := maxi(saved.division_of(saved.own_id), 0)
	standings.add_child(Ui.label(Ui.caps(saved.divisions[shown].name), UiTheme.CAPTION))
	var table := LeagueTableView.new()
	table.show_league(saved.divisions[shown], saved.own_id, Season.going_up(shown),
			Season.going_down(shown))
	standings.add_child(table)


func _build_new_view() -> void:
	var view := Ui.row(20)
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(view)
	_new_view = view
	board = make_board()
	view.add_child(board)
	var side := Ui.column(8)
	side.custom_minimum_size.x = 360.0
	view.add_child(side)
	_side = side
	card = TeamCard.new()
	card.tag.clip_text = true
	side.add_child(card)
	side.add_child(Ui.spring())
	half = UiChooser.new(QuickMatchScreen.HALF_NAMES, remembered.get("half", 1), 176.0)
	half.around = false
	half.changed.connect(_remember.unbind(1))
	side.add_child(UiRow.new("Half length", half))
	level = UiChooser.new(QuickMatchScreen.LEVEL_NAMES,
			remembered.get("level", QuickMatchScreen.NORMAL_LEVEL), 176.0)
	level.around = false
	level.changed.connect(_remember.unbind(1))
	side.add_child(UiRow.new("Computer", level))
	_replace_note = Ui.label("This replaces the saved season.", UiTheme.SMALL)
	_replace_note.visible = saved != null
	side.add_child(_replace_note)
	_absent_note = Ui.paragraph(absent_teams(), UiTheme.SMALL)
	_absent_note.visible = _absent_note.text != ""
	side.add_child(_absent_note)
	for tile in board.tiles:
		tile.tag = "Yours"
		tile.toggled.connect(_on_tile_toggled.bind(tile))
		tile.focus_entered.connect(_show_card.bind(tile.team))
		tile.focus_exited.connect(_show_chosen)
	var start := board.tile_of(remembered.get("team", ""))
	if start == null and not board.tiles.is_empty():
		start = board.tiles[0]
	if start != null:
		start.set_pressed_no_signal(true)
	_show_chosen()


## The teams to pick from, under the names of the divisions they start in.
func make_board() -> TeamBoard:
	return TeamBoard.new(entrants, PackedStringArray(Season.DIVISION_NAMES),
			Season.DIVISION_SIZE, true)


func _show_view(setting_up: bool) -> void:
	_new_view.visible = setting_up
	if _saved_view != null:
		_saved_view.visible = not setting_up
	fresh.visible = not setting_up and saved != null
	Ui.set_enabled(fresh, fresh.visible)
	go.text = BEGIN if setting_up else CONTINUE
	show_hint()
	_link_focus()


func _on_tile_toggled(on: bool, _tile: TeamTile) -> void:
	if on:
		_remember()
		_show_chosen()


func _remember() -> void:
	var own := chosen_team()
	remembered = {"team": own.id if own != null else "", "half": half.index,
			"level": level.index}


func _chosen_tile() -> TeamTile:
	for tile in board.tiles:
		if tile.button_pressed:
			return tile
	return null


func _show_chosen() -> void:
	var own := chosen_team()
	if own != null:
		_show_card(own)


## Shows a team on the card, in its own kit, with the division it starts in.
func _show_card(team: TeamData) -> void:
	var colours := MatchSetup.new(team, team).kits()[0]
	@warning_ignore("integer_division")
	var starts_in := Season.DIVISION_NAMES[clampi(entrants.find(team) / Season.DIVISION_SIZE,
			0, Season.DIVISION_NAMES.size() - 1)]
	card.show_team(team, colours,
			"Your team  ·  %s" % starts_in if team == chosen_team() else starts_in)


## Left and right, up and down walk over the board. From its right edge the
## way leads to the lines of the form, from its last row to the buttons.
func _link_focus() -> void:
	var buttons: Array[Control] = [leave]
	if fresh.visible:
		buttons.append(fresh)
	buttons.append(go)
	Ui.link_row(buttons, true)
	for i in buttons.size():
		var button := buttons[i]
		button.focus_next = button.get_path_to(buttons[(i + 1) % buttons.size()])
		button.focus_previous = button.get_path_to(buttons[(i + buttons.size() - 1)
				% buttons.size()])
		button.set_focus_neighbor(SIDE_TOP, ^".")
		button.set_focus_neighbor(SIDE_BOTTOM, ^".")
	if not is_setting_up() or board.tiles.is_empty():
		return
	var last_row := board.last_row()
	for tile in last_row:
		Ui.link(tile, SIDE_BOTTOM, leave)
	var edge := board.right_edge()
	for i in edge.size():
		Ui.link(edge[i], SIDE_RIGHT, half if i < edge.size() - 1 else level)
	Ui.link(leave, SIDE_TOP, last_row[0])
	var form: Array[Control] = [half, level, go]
	Ui.link_column(form, false)
	Ui.link(half, SIDE_TOP, half)
	Ui.link(go, SIDE_BOTTOM, go)
	var choosers: Array[Control] = [half, level]
	Ui.close_sides(choosers)
	var last_tile := board.tiles[-1]
	last_tile.focus_next = last_tile.get_path_to(half)
	half.focus_previous = half.get_path_to(last_tile)
	level.focus_next = level.get_path_to(leave)
	leave.focus_previous = leave.get_path_to(level)
	go.focus_previous = go.get_path_to(buttons[-2])
	go.focus_next = go.get_path_to(board.tiles[0])
	board.tiles[0].focus_previous = board.tiles[0].get_path_to(go)


## A length of time as minutes and seconds: "2:30".
static func _minutes(seconds: float) -> String:
	var whole := roundi(seconds)
	@warning_ignore("integer_division")
	return "%d:%02d" % [whole / 60, whole % 60]
