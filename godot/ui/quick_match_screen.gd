# SPDX-License-Identifier: GPL-2.0-or-later
class_name QuickMatchScreen
extends UiScreen
## Sets up one match: the two teams, who plays them, how well the computer
## plays, how long a half is and whether somebody has to win. Then the match.

enum Who { ONE, TWO, WATCH }

const WHO_NAMES: PackedStringArray = ["One player", "Two players", "Nobody: just watch"]
const LEVEL_NAMES: PackedStringArray = ["Beginner", "Easy", "Normal", "Hard", "Expert"]
const NORMAL_LEVEL := 2
const HALF_NAMES: PackedStringArray = ["Short  ·  1:30", "Normal  ·  2:30", "Long  ·  5:00"]
const HALF_SECONDS: Array[float] = [90.0, 150.0, 300.0]
const DECIDER_NAMES: PackedStringArray = ["A draw is a draw", "Extra time, penalties"]

## What was chosen the last time, kept for as long as the game runs: the ids
## of the two teams and the places of the other choices.
static var remembered := {}

## The teams to choose from. Set it before the screen is built, or leave it
## to the screen to ask the game.
var database: TeamDatabase
var home: UiChooser
var away: UiChooser
var who: UiChooser
var level: UiChooser
var half: UiChooser
var decider: UiChooser
var cards: Array[TeamCard] = []
var kick_off: Button
var random: Button

var _level_row: UiRow


func _init() -> void:
	super()
	heading = "Quick match"


func build() -> void:
	if database == null:
		database = Ui.teams()
	var names := PackedStringArray()
	for team in database.teams:
		names.append(team.name)
	home = UiChooser.new(names, _team_index(remembered.get("home", ""), 0), 210.0)
	away = UiChooser.new(names, _team_index(remembered.get("away", ""), 1), 210.0)
	if away.index == home.index:
		away.index = (home.index + 1) % maxi(names.size(), 1)
	who = UiChooser.new(WHO_NAMES, remembered.get("who", Who.ONE), 210.0)
	level = UiChooser.new(LEVEL_NAMES, remembered.get("level", NORMAL_LEVEL), 210.0)
	level.around = false
	half = UiChooser.new(HALF_NAMES, remembered.get("half", 1), 210.0)
	half.around = false
	decider = UiChooser.new(DECIDER_NAMES, remembered.get("decider", 0), 210.0)

	# A little above the middle of the room there is, whatever its height.
	var above := Ui.spring()
	above.size_flags_stretch_ratio = 0.35
	body.add_child(above)
	var halves := Ui.row(28)
	body.add_child(halves)
	var below := Ui.spring()
	below.size_flags_stretch_ratio = 0.65
	body.add_child(below)
	var form := Ui.column(8)
	form.custom_minimum_size.x = 372.0
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.size_flags_stretch_ratio = 0.72
	halves.add_child(form)
	var rows: Array[UiRow] = [
		UiRow.new("Home team", home), UiRow.new("Away team", away),
		UiRow.new("Who plays", who), UiRow.new("Computer", level),
		UiRow.new("Half length", half), UiRow.new("If it is level", decider)]
	_level_row = rows[3]
	for line in rows:
		line.control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.control.size_flags_stretch_ratio = 1.4
		form.add_child(line)
	var pair := Ui.row(14)
	pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	halves.add_child(pair)
	for team in 2:
		cards.append(TeamCard.new())
		pair.add_child(cards[team])

	var leave := add_footer_button("Back", back)
	random = add_footer_button("Random teams", pick_random_teams)
	kick_off = add_footer_button("Kick off", start, UiTheme.PRIMARY, true)
	hint.text = "Left and right: change   ·   Escape or B: back"

	home.changed.connect(_on_team_changed.bind(home, away))
	away.changed.connect(_on_team_changed.bind(away, home))
	for chooser: UiChooser in [who, level, half, decider]:
		chooser.changed.connect(_refresh.unbind(1))
	var choosers: Array[Control] = [home, away, who, level, half, decider]
	var chain: Array[Control] = [home, away, who, level, half, decider, kick_off]
	Ui.link_column(chain)
	var buttons: Array[Control] = [leave, random, kick_off]
	Ui.link_row(buttons)
	for button in buttons:
		Ui.link(button, SIDE_TOP, decider)
		Ui.link(button, SIDE_BOTTOM, home)
	leave.focus_next = leave.get_path_to(random)
	random.focus_next = random.get_path_to(kick_off)
	random.focus_previous = random.get_path_to(leave)
	leave.focus_previous = leave.get_path_to(decider)
	kick_off.focus_previous = kick_off.get_path_to(random)
	decider.focus_next = decider.get_path_to(leave)
	Ui.close_sides(choosers)
	_refresh()


func first_focus() -> Control:
	return kick_off


func back() -> void:
	Ui.play(&"back")
	Ui.go(Ui.START)


## The match as the controls say it is to be played.
func make_setup() -> MatchSetup:
	var setup := MatchSetup.new(database.teams[home.index], database.teams[away.index])
	match who.index:
		Who.ONE:
			setup.controls = ["p1", ""]
		Who.TWO:
			setup.controls = ["p1", "p2"]
		_:
			setup.controls = ["", ""]
	for team in 2:
		setup.levels[team] = NORMAL_LEVEL if setup.is_human(team) else level.index
	setup.half_seconds = HALF_SECONDS[half.index]
	setup.needs_winner = decider.index == 1
	return setup


## Starts the match.
func start() -> void:
	Ui.play_match(make_setup())


## Two teams drawn from all there are.
func pick_random_teams() -> void:
	var count := database.teams.size()
	if count < 2:
		return
	home.index = randi() % count
	away.index = (home.index + 1 + randi() % (count - 1)) % count
	Ui.play(&"change")
	_refresh()


## A team cannot play itself: the other side moves on to the next team.
func _on_team_changed(_index: int, moved: UiChooser, other: UiChooser) -> void:
	if moved.index == other.index:
		other.index = (other.index + 1) % database.teams.size()
	_refresh()


## Shows the two teams as the match will have them and remembers the choices.
func _refresh() -> void:
	var setup := make_setup()
	var kits := setup.kits()
	for team in 2:
		var player := "computer"
		if setup.controls[team] != "":
			player = "player %s" % setup.controls[team].trim_prefix("p")
		cards[team].show_team(setup.teams[team], kits[team],
				"%s  ·  %s" % ["Home" if team == 0 else "Away", player])
	_level_row.set_enabled(who.index != Who.TWO)
	remembered = {"home": setup.teams[0].id, "away": setup.teams[1].id, "who": who.index,
			"level": level.index, "half": half.index, "decider": decider.index}


func _team_index(id: String, fallback: int) -> int:
	for i in database.teams.size():
		if database.teams[i].id == id:
			return i
	return mini(fallback, maxi(database.teams.size() - 1, 0))
