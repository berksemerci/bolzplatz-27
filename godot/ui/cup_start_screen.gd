# SPDX-License-Identifier: GPL-2.0-or-later
class_name CupStartScreen
extends UiScreen
## Sets up a cup on its own: how many teams take part and which, whether one
## of them is the person's own, how long a half lasts and how well the
## computer plays. Then the cup.

const SIZE_NAMES: PackedStringArray = ["4 teams", "8 teams", "16 teams", "32 teams"]
const NOBODY := "Nobody"
const NOT_SAVED := "A cup is not saved: it lasts until the game is closed."

## What was chosen the last time, kept for as long as the game runs: the
## places of the number of teams, of the half length and of the level.
static var remembered := {}

## The teams to choose from. Set it before the screen is built, or leave it
## to the screen to ask the game.
var database: TeamDatabase
## The teams on the board.
var entrants: Array[TeamData] = []
var board: TeamBoard
var teams: UiChooser
var own: UiChooser
var half: UiChooser
var level: UiChooser
var count_label: Label
var leave: Button
var random: Button
var resume: Button
var begin: Button
## Everything left to chance here comes from this generator.
var rng := RandomNumberGenerator.new()

var _own_id := ""
var _side: Control


func _init() -> void:
	super()
	heading = "Cup"
	rng.randomize()


func build() -> void:
	if database == null:
		database = Ui.teams()
	entrants = SeasonStartScreen.teams_for_a_season(database)
	var view := Ui.row(20)
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(view)
	board = TeamBoard.new(entrants)
	view.add_child(board)
	var side := Ui.column(8)
	side.custom_minimum_size.x = 380.0
	view.add_child(side)
	_side = side
	teams = UiChooser.new(SIZE_NAMES, remembered.get("teams", 1), 176.0)
	teams.around = false
	own = UiChooser.new([NOBODY], 0, 176.0)
	half = UiChooser.new(QuickMatchScreen.HALF_NAMES, remembered.get("half", 1), 176.0)
	half.around = false
	level = UiChooser.new(QuickMatchScreen.LEVEL_NAMES,
			remembered.get("level", QuickMatchScreen.NORMAL_LEVEL), 176.0)
	level.around = false
	for line: UiRow in [UiRow.new("Teams", teams), UiRow.new("Your team", own),
			UiRow.new("Half length", half), UiRow.new("Computer", level)]:
		side.add_child(line)
	count_label = Ui.paragraph("", UiTheme.DIM)
	side.add_child(count_label)
	side.add_child(Ui.spring())
	side.add_child(Ui.paragraph(NOT_SAVED, UiTheme.SMALL))

	leave = add_footer_button("Back", back)
	random = add_footer_button("Random teams", draw_teams)
	resume = add_footer_button("Back to the cup", resume_cup)
	resume.visible = CupSession.current != null
	Ui.set_enabled(resume, resume.visible)
	begin = add_footer_button("Begin", start, UiTheme.PRIMARY, true)
	hint.text = "Enter or A: team in or out   ·   Escape or B: back"

	for tile in board.tiles:
		tile.toggled.connect(_on_tile_toggled.bind(tile))
	teams.changed.connect(_on_size_changed.unbind(1))
	own.changed.connect(_on_own_changed)
	half.changed.connect(_remember.unbind(1))
	level.changed.connect(_remember.unbind(1))
	draw_teams()


func first_focus() -> Control:
	if resume.visible:
		return resume
	return begin if begin.focus_mode == Control.FOCUS_ALL else leave


func back() -> void:
	Ui.play(&"back")
	Ui.go(Ui.START)


## Where room is short, the column on the right is narrower and the board
## gets its room.
func fit() -> void:
	if _side != null:
		_side.custom_minimum_size.x = 380.0 if size.x >= 1200.0 else 336.0


## How many teams the cup is to have.
func wanted() -> int:
	return Cup.SIZES[teams.index]


## The teams that are picked, in the order of the board.
func picked() -> Array[TeamData]:
	return board.picked()


## The id of the team that is the person's own, or "".
func own_id() -> String:
	return _own_id


## Picks as many teams as the cup is to have, at random. The person's team
## stays in.
func draw_teams() -> void:
	for tile in board.tiles:
		tile.set_pressed_no_signal(tile.team.id == _own_id)
	_fill()
	_refresh()


## Goes back to the cup that is being played.
func resume_cup() -> void:
	if CupSession.current != null:
		CupSession.current.open()


## Begins the cup with the teams that are picked.
func start() -> void:
	var session := make_session()
	if session != null:
		session.open()


## The cup as the controls say it is to be played, or null as long as the
## number of teams is not right.
func make_session() -> CupSession:
	if picked().size() != wanted():
		return null
	var session := CupSession.create(picked(), _own_id, rng.randi() & 0x7fffffff)
	if session != null:
		session.half_seconds = QuickMatchScreen.HALF_SECONDS[half.index]
		session.level = level.index
	return session


## Adds teams at random until there are as many as wanted, or takes some
## away, never the person's own.
func _fill() -> void:
	var inside: Array[TeamTile] = []
	var outside: Array[TeamTile] = []
	for tile in board.tiles:
		if not tile.button_pressed:
			outside.append(tile)
		elif tile.team.id != _own_id:
			inside.append(tile)
	while picked().size() < wanted() and not outside.is_empty():
		var tile: TeamTile = outside.pop_at(rng.randi_range(0, outside.size() - 1))
		tile.set_pressed_no_signal(true)
	while picked().size() > wanted() and not inside.is_empty():
		var tile: TeamTile = inside.pop_at(rng.randi_range(0, inside.size() - 1))
		tile.set_pressed_no_signal(false)


## A team can only come in while there is room for it.
func _on_tile_toggled(on: bool, tile: TeamTile) -> void:
	if on and picked().size() > wanted():
		tile.set_pressed_no_signal(false)
	if not on and tile.team.id == _own_id:
		_own_id = ""
	_refresh()


func _on_size_changed() -> void:
	_fill()
	_refresh()


func _on_own_changed(index: int) -> void:
	var inside := picked()
	_own_id = inside[index - 1].id if index > 0 and index <= inside.size() else ""
	_refresh()


func _remember() -> void:
	remembered = {"teams": teams.index, "half": half.index, "level": level.index}


## Shows what is picked: on the tiles, in the list of teams that can be the
## person's own, and in the line that counts them.
func _refresh() -> void:
	var inside := picked()
	var whole_board := wanted() >= board.tiles.size()
	var names := PackedStringArray([NOBODY])
	var own_index := 0
	for i in inside.size():
		names.append(inside[i].name)
		if inside[i].id == _own_id:
			own_index = i + 1
	if own_index == 0:
		_own_id = ""
	own.labels = names
	own.index = own_index
	for tile in board.tiles:
		tile.tag = "Yours" if tile.team.id == _own_id else "In"
		Ui.set_enabled(tile, not whole_board)
		tile.queue_redraw()
	var missing := wanted() - inside.size()
	if whole_board:
		count_label.text = "All %d teams take part." % inside.size()
	elif missing > 0:
		count_label.text = "%d of %d teams picked: pick %d more." % [inside.size(), wanted(),
				missing]
	else:
		count_label.text = "%d of %d teams picked. To change one, take a team out first." % [
				inside.size(), wanted()]
	Ui.set_enabled(begin, missing == 0)
	_remember()
	_link_focus()


## Left and right, up and down walk over the board. From its right edge the
## way leads to the lines of the form, from its last row to the buttons, and
## from the form down to the button that begins.
func _link_focus() -> void:
	var form: Array[Control] = [teams, own, half, level]
	var chain: Array[Control] = [teams, own, half, level]
	var can_begin := begin.focus_mode == Control.FOCUS_ALL
	if can_begin:
		chain.append(begin)
	Ui.link_column(chain)
	Ui.close_sides(form)
	var buttons: Array[Control] = [leave, random]
	if resume.visible:
		buttons.append(resume)
	if can_begin:
		buttons.append(begin)
	Ui.link_row(buttons, true)
	var on_board := board.tiles[0].focus_mode == Control.FOCUS_ALL
	var last_row := board.last_row()
	for i in buttons.size():
		var button := buttons[i]
		button.focus_next = button.get_path_to(buttons[(i + 1) % buttons.size()])
		button.focus_previous = button.get_path_to(buttons[(i + buttons.size() - 1)
				% buttons.size()])
		if button != begin:
			Ui.link(button, SIDE_TOP, last_row[mini(i, last_row.size() - 1)] if on_board
					else level)
			Ui.link(button, SIDE_BOTTOM, button)
	if not can_begin:
		Ui.link(level, SIDE_BOTTOM, buttons[-1])
		Ui.link(teams, SIDE_TOP, buttons[-1])
	level.focus_next = level.get_path_to(leave)
	leave.focus_previous = leave.get_path_to(level)
	buttons[-1].focus_next = buttons[-1].get_path_to(board.tiles[0] if on_board else teams)
	teams.focus_previous = teams.get_path_to(buttons[-1])
	if not on_board:
		return
	var edge := board.right_edge()
	for i in edge.size():
		Ui.link(edge[i], SIDE_RIGHT, form[mini(i, form.size() - 1)])
	for tile in last_row:
		Ui.link(tile, SIDE_BOTTOM, leave)
	board.tiles[0].focus_previous = board.tiles[0].get_path_to(buttons[-1])
	board.tiles[-1].focus_next = board.tiles[-1].get_path_to(teams)
	teams.focus_previous = teams.get_path_to(board.tiles[-1])
