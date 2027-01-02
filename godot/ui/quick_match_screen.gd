# SPDX-License-Identifier: GPL-2.0-or-later
class_name QuickMatchScreen
extends UiScreen
## Sets up one match: the two teams, where and when it is played, who plays
## them, how well the computer plays, how long a half is and whether somebody
## has to win. Then the match.

## SIDES is whatever was picked on the screen "Who plays": a side for each of
## up to four people.
enum Who { ONE, TWO, WATCH, SIDES }

const WHO_NAMES: PackedStringArray = [
	"One player", "Two players", "Nobody: just watch", "Sides: as picked"]
const LEVEL_NAMES: PackedStringArray = ["Beginner", "Easy", "Normal", "Hard", "Expert"]
const NORMAL_LEVEL := 2
const HALF_NAMES: PackedStringArray = ["Short  ·  1:30", "Normal  ·  2:30", "Long  ·  5:00"]
const HALF_SECONDS: Array[float] = [90.0, 150.0, 300.0]
const DECIDER_NAMES: PackedStringArray = ["A draw is a draw", "Extra time, penalties"]
## What is remembered of the ground when it is not one by its id: the home
## team's, or one that is drawn when the match is set up.
const HOME_GROUND := ""
const RANDOM_GROUND := "?"

## What was chosen the last time, kept for as long as the game runs: the ids
## of the two teams, the id of the ground (or HOME_GROUND or RANDOM_GROUND)
## and the places of the other choices.
static var remembered := {}

## The teams to choose from. Set it before the screen is built, or leave it
## to the screen to ask the game.
var database: TeamDatabase
## The grounds to choose from, likewise.
var grounds: GroundDatabase
var home: UiChooser
var away: UiChooser
## Where the match is played: at the home team's ground, which comes first,
## at one of the others, or at a ground that is drawn, which comes last.
var ground: UiChooser
## When it is played: at the time that is usual at the ground, which comes
## first, by day, in the evening or at night.
var daytime: UiChooser
var who: UiChooser
var level: UiChooser
var half: UiChooser
var decider: UiChooser
var cards: Array[TeamCard] = []
var kick_off: Button
var random: Button
## Leads to the screen on which each of up to four people picks a side.
var pick_sides: Button
## The side of each of the slots "p1" to "p4" when "Who plays" stands on
## Who.SIDES: 0 the home team, 1 the away team, -1 not playing.
var sides: Array[int] = [0, 0, -1, -1]
## The controls of the game, which know which slots have something to play
## with. Set it before the screen is built, or leave it to the screen to ask
## the game.
var scheme: ControlScheme

var _level_row: UiRow
var _form: VBoxContainer
var _rows: Array[UiRow] = []


func _init() -> void:
	super()
	heading = "Quick match"
	shade = UiBackdrop.Shade.SIDE


func build() -> void:
	if database == null:
		database = Ui.teams()
	if grounds == null:
		grounds = Ui.grounds()
	var names := PackedStringArray()
	for team in database.teams:
		names.append(team.name)
	home = UiChooser.new(names, _team_index(remembered.get("home", ""), 0), 210.0)
	away = UiChooser.new(names, _team_index(remembered.get("away", ""), 1), 210.0)
	if away.index == home.index:
		away.index = (home.index + 1) % maxi(names.size(), 1)
	var places := PackedStringArray(["Home"])
	for place in grounds.grounds:
		places.append(place.name)
	places.append("Random")
	ground = UiChooser.new(places, _ground_index(remembered.get("ground", HOME_GROUND)), 210.0)
	var times := PackedStringArray(["Usual"])
	times.append_array(GroundData.TIME_NAMES)
	daytime = UiChooser.new(times, remembered.get("time", 0), 210.0)
	who = UiChooser.new(WHO_NAMES, remembered.get("who", Who.ONE), 210.0)
	level = UiChooser.new(LEVEL_NAMES, remembered.get("level", NORMAL_LEVEL), 210.0)
	level.around = false
	half = UiChooser.new(HALF_NAMES, remembered.get("half", 1), 210.0)
	half.around = false
	decider = UiChooser.new(DECIDER_NAMES, remembered.get("decider", 0), 210.0)

	var halves := Ui.row(28)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(halves)
	_form = Ui.column(8)
	_form.custom_minimum_size.x = 372.0
	_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_form.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_form.size_flags_stretch_ratio = 0.72
	halves.add_child(_form)
	_rows = [
		UiRow.new("Home team", home), UiRow.new("Away team", away),
		UiRow.new("Ground", ground), UiRow.new("Time of day", daytime),
		UiRow.new("Who plays", who), UiRow.new("Computer", level),
		UiRow.new("Half length", half), UiRow.new("If it is level", decider)]
	_level_row = _rows[5]
	for line in _rows:
		line.control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.control.size_flags_stretch_ratio = 1.4
		_form.add_child(line)
	var pair := Ui.row(14)
	pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.size_flags_vertical = Control.SIZE_SHRINK_END
	halves.add_child(pair)
	for team in 2:
		cards.append(TeamCard.new(true))
		pair.add_child(cards[team])
		cards[team].formation.changed.connect(_refresh.unbind(1))
	for team in 2:
		cards[team].formation.index = formation_from(remembered, team, _team_of(team))

	var leave := add_footer_button("Back", back)
	random = add_footer_button("Random teams", pick_random_teams)
	kick_off = add_footer_button("Kick off", start, UiTheme.PRIMARY, true)
	hint.text = "Escape or B: back"

	home.changed.connect(_on_team_changed.bind(0))
	away.changed.connect(_on_team_changed.bind(1))
	for chooser: UiChooser in [ground, daytime, who, level, half, decider]:
		chooser.changed.connect(_refresh.unbind(1))
	var choosers: Array[Control] = [home, away, ground, daytime, who, level, half, decider,
			cards[0].formation, cards[1].formation]
	var chain: Array[Control] = choosers.duplicate()
	chain.append(kick_off)
	Ui.link_column(chain)
	_link_buttons()
	Ui.close_sides(choosers)
	_build_sides()
	_refresh()


func first_focus() -> Control:
	return kick_off


## The captains where the match will be. Of a ground that is drawn nobody
## knows yet which one it is.
func scene_behind() -> StageShot:
	var setup := make_setup()
	if _ground_key() == RANDOM_GROUND:
		setup.ground = null
	return StageShot.duel(setup, setup.place(grounds), setup.time_of_day)


## Where room is short, the lines move closer together.
func fit() -> void:
	var roomy := is_roomy()
	_form.add_theme_constant_override(&"separation", 8 if roomy else 4)
	for line in _rows:
		line.custom_minimum_size.y = 50.0 if roomy else 42.0
		line.control.custom_minimum_size.y = UiChooser.HEIGHT if roomy else 34.0


func back() -> void:
	Ui.play(&"back")
	Ui.go(Ui.START)


## The match as the controls say it is to be played. A ground that is to be
## drawn is drawn here, anew every time.
func make_setup() -> MatchSetup:
	var setup := MatchSetup.new(_in_formation(0), _in_formation(1))
	match who.index:
		Who.ONE:
			setup.controls = ["p1", ""]
		Who.TWO:
			setup.controls = ["p1", "p2"]
		Who.SIDES:
			for team in 2:
				setup.set_people(team, SidesScreen.people_of(team, sides, scheme))
		_:
			setup.controls = ["", ""]
	for team in 2:
		setup.levels[team] = NORMAL_LEVEL if setup.is_human(team) else level.index
	setup.half_seconds = HALF_SECONDS[half.index]
	setup.needs_winner = decider.index == 1
	match _ground_key():
		HOME_GROUND:
			setup.ground = null
		RANDOM_GROUND:
			setup.ground = grounds.grounds[randi() % grounds.grounds.size()]
		_:
			setup.ground = grounds.grounds[ground.index - 1]
	setup.time_of_day = daytime.index - 1
	return setup


## Starts the match.
func start() -> void:
	Ui.play_match(make_setup())


## Opens the screen on which each person picks a side. From then on the match
## is played by whoever was picked there.
func open_sides() -> void:
	who.index = Who.SIDES
	var setup := make_setup()
	var kits := setup.kits()
	var screen := SidesScreen.new()
	screen.scheme = scheme
	screen.sides = sides
	screen.team_names = [setup.teams[0].name, setup.teams[1].name]
	screen.colours = PersonColours.pick([kits[0]["shirt"], kits[1]["shirt"]])
	screen.changed.connect(_refresh)
	_refresh()
	open(screen)


## Two teams drawn from all there are.
func pick_random_teams() -> void:
	var count := database.teams.size()
	if count < 2:
		return
	home.index = randi() % count
	away.index = (home.index + 1 + randi() % (count - 1)) % count
	_take_usual_formation(0)
	_take_usual_formation(1)
	Ui.play(&"change")
	_refresh()


## Another team plays in the formation it is used to. A team cannot play itself:
## the other side moves on to the next team.
func _on_team_changed(_index: int, side: int) -> void:
	var moved := home if side == 0 else away
	var other := away if side == 0 else home
	_take_usual_formation(side)
	if moved.index == other.index:
		other.index = (other.index + 1) % database.teams.size()
		_take_usual_formation(1 - side)
	_refresh()


## The team a side of the match is set to; the home team is 0.
func _team_of(side: int) -> TeamData:
	return database.teams[(home if side == 0 else away).index]


## That team in the formation its card says.
func _in_formation(side: int) -> TeamData:
	return _team_of(side).in_formation(cards[side].formation.index as Formation.Kind)


func _take_usual_formation(side: int) -> void:
	cards[side].formation.index = _team_of(side).formation


## What to remember of the formation that was picked for a team: the one it
## usually plays in is left open, because that can be changed in the editor.
static func formation_to_keep(team: TeamData, picked: UiChooser) -> int:
	return picked.index if picked.index != team.formation else -1


## The formation a side starts with: the one remembered of it, if it still has
## the same team, or the one the team usually plays in.
static func formation_from(kept: Dictionary, side: int, team: TeamData) -> int:
	var key := "home" if side == 0 else "away"
	var wanted: int = kept.get(key + "_formation", -1)
	return wanted if wanted >= 0 and kept.get(key) == team.id else int(team.formation)


## Shows the two teams as the match will have them, names the home team's
## ground and the time that is usual where the match is played, and
## remembers the choices.
func _refresh() -> void:
	var setup := make_setup()
	var kits := setup.kits()
	for team in 2:
		var player := "computer"
		if setup.is_human(team):
			player = SidesScreen.people_text(setup.people(team))
		cards[team].show_team(setup.teams[team], kits[team],
				"%s  ·  %s" % ["Home" if team == 0 else "Away", player])
	_level_row.set_enabled(not (setup.is_human(0) and setup.is_human(1)))
	var places := ground.labels
	places[0] = "Home  ·  %s" % grounds.home_of(setup.teams[0]).name
	ground.labels = places
	var times := daytime.labels
	times[0] = "Usual there"
	if _ground_key() != RANDOM_GROUND:
		times[0] = "Usual  ·  %s" % GroundData.TIME_NAMES[setup.place(grounds).time_of_day]
	daytime.labels = times
	var names := who.labels
	names[Who.SIDES] = "Sides: " + SidesScreen.split_text(
			SidesScreen.people_of(0, sides, scheme).size(),
			SidesScreen.people_of(1, sides, scheme).size())
	who.labels = names
	remembered = {"home": setup.teams[0].id, "away": setup.teams[1].id,
			"ground": _ground_key(), "time": daytime.index, "who": who.index,
			"level": level.index, "half": half.index, "decider": decider.index,
			"home_formation": formation_to_keep(_team_of(0), cards[0].formation),
			"away_formation": formation_to_keep(_team_of(1), cards[1].formation),
			"sides": sides.duplicate()}
	update_scene()


## Adds what it takes to pick a side for each of up to four people: the
## button that leads to that screen, between "Random teams" and "Kick off",
## and the sides picked the last time.
func _build_sides() -> void:
	if scheme == null:
		scheme = SidesScreen.game_scheme()
	var kept: Variant = remembered.get("sides")
	if kept is Array and kept.size() == sides.size():
		for index in sides.size():
			sides[index] = clampi(int(kept[index]), -1, 1)
	scheme.devices_changed.connect(_refresh)
	pick_sides = add_footer_button("Pick sides", open_sides)
	_link_buttons()


func _link_buttons() -> void:
	var last := cards[1].formation
	for button in link_footer(last, home):
		Ui.link(button, SIDE_TOP, last)
		Ui.link(button, SIDE_BOTTOM, home)


func _team_index(id: String, fallback: int) -> int:
	for i in database.teams.size():
		if database.teams[i].id == id:
			return i
	return mini(fallback, maxi(database.teams.size() - 1, 0))


## What the chooser of the ground stands at, as it is remembered: the id of
## a ground, HOME_GROUND or RANDOM_GROUND.
func _ground_key() -> String:
	if ground.index == 0:
		return HOME_GROUND
	if ground.index > grounds.grounds.size():
		return RANDOM_GROUND
	return grounds.grounds[ground.index - 1].id


## The place of the chooser for what was remembered. A ground that is gone
## gives way to the home team's.
func _ground_index(key: String) -> int:
	if key == RANDOM_GROUND:
		return grounds.grounds.size() + 1
	for i in grounds.grounds.size():
		if grounds.grounds[i].id == key and key != HOME_GROUND:
			return i + 1
	return 0
