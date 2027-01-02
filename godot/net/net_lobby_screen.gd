# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetLobbyScreen
extends UiScreen
## Where two machines agree on a match before they play it. The host picks
## the teams and how they line up, the ground, how long a half is and who plays on
## which side; the other machine shows what he picks. When both have said that they are ready, the
## match starts on both.
##
## The screen lies over the one that opened the connection, and is left for
## it again if the session ends before a match has started; `ending` says
## why.

const LINES: PackedStringArray = [
	"Home team", "Home formation", "Away team", "Away formation", "Ground", "You play",
	"Other side", "Computer", "Half length", "If it is level"]
const SIDE_NAMES: PackedStringArray = ["The home team", "The away team"]
const OTHER_NAMES: PackedStringArray = ["Against you", "With you"]
const NO_COMPUTER := "Does not play"
const CROWDED := "The host proposes a match for more people than one at each machine, " \
		+ "which this screen cannot start."
const FORWARD := "Somebody outside your network needs the address of your router " \
		+ "instead, and the router has to forward that port (UDP) to this machine."
## The slot whose controls the person at this machine plays with.
const SLOT := "p1"
## The least room for what is picked in a line.
const WIDTH := 220.0
## The most addresses of this machine that are listed.
const MOST_ADDRESSES := 3

## What the host picked the last time, to offer it again.
static var remembered := {}

## The connection to the other machine. Set it before the screen is built.
var session: NetSession
## The address and the port the connection was opened with.
var address := ""
var port := 0
## The teams and the grounds there are to pick from.
var database: TeamDatabase
var grounds: GroundDatabase
## Why the screen was left, in words; empty if the person here left it.
var ending := ""
## The controls of the host: the two teams and the formation of each, the
## ground, the side of the person at this machine, whether the other one plays
## against him, how well the computer plays, how long a half is, and what
## happens if the match ends level.
var home: UiChooser
var home_formation: UiChooser
var away: UiChooser
var away_formation: UiChooser
var ground: UiChooser
var side: UiChooser
var other: UiChooser
var level: UiChooser
var half: UiChooser
var decider: UiChooser
## What the same lines say at the machine that joined.
var values: Array[Label] = []
## Where the two machines meet, how the line is, and who is ready.
var where: Label
var status: Label
var readiness: Label
var ready_button: Button
## True from the moment the match starts.
var started := false

var _leave: Button
var _level_row: UiRow
var _form: VBoxContainer
var _rows: Array[UiRow] = []
## The controls of the host from top to bottom; empty at the other machine.
var _controls: Array[Control] = []
## True once the person here has left the screen.
var _left := false
var _seed := 0
## What is wrong with the match the host picked, or "".
var _problem := ""


func _init() -> void:
	super()
	heading = "Network match"


func build() -> void:
	if database == null:
		database = Ui.teams()
	if grounds == null:
		grounds = Ui.grounds()
	_seed = randi() & 0x7FFFFFFF
	var above := Ui.spring()
	above.size_flags_stretch_ratio = 0.3
	body.add_child(above)
	var halves := Ui.row(28)
	body.add_child(halves)
	var below := Ui.spring()
	below.size_flags_stretch_ratio = 0.7
	body.add_child(below)
	_form = Ui.column(8)
	_form.custom_minimum_size.x = 440.0
	_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(_form)
	if session.hosting:
		_controls = _build_choosers()
	for line in LINES.size():
		var field: Control
		if session.hosting:
			field = _controls[line]
		else:
			values.append(Ui.label("", UiTheme.STRONG))
			values[line].custom_minimum_size.x = WIDTH
			values[line].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			values[line].text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			field = values[line]
		var row := UiRow.new(LINES[line], field)
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.size_flags_stretch_ratio = 1.3
		_form.add_child(row)
		_rows.append(row)
		if session.hosting and field == level:
			_level_row = row

	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	halves.add_child(card)
	var notes := Ui.column(12)
	card.add_child(notes)
	where = Ui.paragraph("")
	status = Ui.paragraph("", UiTheme.DIM)
	readiness = Ui.paragraph("", UiTheme.STRONG)
	for note: Label in [where, status, readiness]:
		note.custom_minimum_size.x = 340.0
		notes.add_child(note)
	if session.hosting:
		notes.add_child(Ui.paragraph(FORWARD, UiTheme.SMALL))

	_leave = add_footer_button("Leave", back)
	ready_button = add_footer_button("Ready", toggle_ready, UiTheme.PRIMARY, true)
	hint.text = "Left and right: change   ·   Escape or B: leave" if session.hosting \
			else "The host picks the match   ·   Escape or B: leave"
	var chain: Array[Control] = _controls.duplicate()
	chain.append(ready_button)
	Ui.link_column(chain)
	var buttons := link_footer()
	if not _controls.is_empty():
		link_footer(_controls[-1], _controls[0])
		for button in buttons:
			Ui.link(button, SIDE_TOP, _controls[-1])
			Ui.link(button, SIDE_BOTTOM, _controls[0])
	Ui.close_sides(_controls)
	Ui.close_sides(buttons)
	if session.hosting:
		_propose()
	_refresh()


func _exit_tree() -> void:
	if not started and session != null:
		session.leave()


## The session is heard and answered in every tick of the game, as it will
## be during the match.
func _physics_process(_delta: float) -> void:
	poll()


## One frame of the session, and what follows from it on the screen.
func poll() -> void:
	if session == null or _left or ending != "":
		return
	session.update()
	if started:
		return
	_refresh()
	if session.state == NetSession.State.PLAYING:
		_start()
	elif session.state == NetSession.State.OVER:
		ending = NetSession.text(session.end)
		close()


func first_focus() -> Control:
	if ready_button.focus_mode == Control.FOCUS_ALL:
		return ready_button
	return home if session.hosting else _leave


## Ten lines are more than other forms have, so they are a little lower. Where
## room is short, they move closer together.
func fit() -> void:
	var roomy := is_roomy()
	_form.add_theme_constant_override(&"separation", 5 if roomy else 2)
	for row in _rows:
		row.custom_minimum_size.y = 44.0 if roomy else 36.0
		if row.control is UiChooser:
			row.control.custom_minimum_size.y = 34.0 if roomy else 28.0


## Leaves the other side and the screen.
func back() -> void:
	_left = true
	session.leave()
	close()


## Says that the person here is ready for the match as it stands, or takes
## that back.
func toggle_ready() -> void:
	if _problem != "" and not session.ready:
		return
	session.set_ready(not session.ready)
	_refresh()


## The match as the controls of the host say it is to be played.
func make_offer() -> NetOffer:
	var offer := NetOffer.new()
	for team in 2:
		offer.teams.append(_team_of(team).in_formation(
				_formation_of(team).index as Formation.Kind))
	offer.ground = grounds.home_of(offer.teams[0]) if ground.index == 0 \
			else grounds.grounds[ground.index - 1]
	offer.seed_value = _seed
	offer.half_seconds = QuickMatchScreen.HALF_SECONDS[half.index]
	offer.needs_winner = decider.index == 1
	var mine := side.index
	var theirs := mine if other.index == 1 else 1 - mine
	# The host sits down first: in a team the two share, his is the first seat.
	offer.machines = PackedInt32Array([0, 1])
	offer.sides = PackedInt32Array([mine, theirs])
	for team in 2:
		offer.levels[team] = QuickMatchScreen.NORMAL_LEVEL if offer.sides.has(team) \
				else level.index
	return offer


## What the lines of the screen say about an offer at the machine with this
## number, in the order of LINES.
static func describe(offer: NetOffer, machine: int) -> PackedStringArray:
	var mine := offer.sides[offer.machines.find(machine)]
	var theirs := offer.sides[offer.machines.find(1 - machine)]
	var computer := NO_COMPUTER
	for team in 2:
		if not offer.sides.has(team):
			computer = QuickMatchScreen.LEVEL_NAMES[clampi(offer.levels[team], 0,
					QuickMatchScreen.LEVEL_NAMES.size() - 1)]
	var length := "%d:%02d" % [floori(offer.half_seconds / 60.0), int(offer.half_seconds) % 60]
	var known := QuickMatchScreen.HALF_SECONDS.find(offer.half_seconds)
	if known >= 0:
		length = QuickMatchScreen.HALF_NAMES[known]
	return PackedStringArray([
		offer.teams[0].name, Formation.NAMES[offer.teams[0].formation],
		offer.teams[1].name, Formation.NAMES[offer.teams[1].formation],
		offer.ground.name if offer.ground != null else "", SIDE_NAMES[mine],
		OTHER_NAMES[1 if theirs == mine else 0], computer, length,
		QuickMatchScreen.DECIDER_NAMES[1 if offer.needs_winner else 0]])


## The addresses under which other machines of the same network find this
## one.
static func own_addresses() -> PackedStringArray:
	var found := PackedStringArray()
	for candidate in IP.get_local_addresses():
		if candidate.contains(":") or candidate.begins_with("127.") \
				or candidate.begins_with("169.254."):
			continue
		if found.size() < MOST_ADDRESSES:
			found.append(candidate)
	return found


func _build_choosers() -> Array[Control]:
	var names := PackedStringArray()
	for team in database.teams:
		names.append(team.name)
	home = UiChooser.new(names, _team_index(remembered.get("home", ""), 0), WIDTH)
	away = UiChooser.new(names, _team_index(remembered.get("away", ""), 1), WIDTH)
	if away.index == home.index:
		away.index = (home.index + 1) % maxi(names.size(), 1)
	home_formation = UiChooser.new(Formation.NAMES, 0, WIDTH)
	away_formation = UiChooser.new(Formation.NAMES, 0, WIDTH)
	for team in 2:
		_formation_of(team).index = QuickMatchScreen.formation_from(remembered, team,
				_team_of(team))
	var places := PackedStringArray(["Home"])
	for place in grounds.grounds:
		places.append(place.name)
	ground = UiChooser.new(places, _ground_index(remembered.get("ground", "")), WIDTH)
	side = UiChooser.new(SIDE_NAMES, remembered.get("side", 0), WIDTH)
	other = UiChooser.new(OTHER_NAMES, remembered.get("other", 0), WIDTH)
	level = UiChooser.new(QuickMatchScreen.LEVEL_NAMES,
			remembered.get("level", QuickMatchScreen.NORMAL_LEVEL), WIDTH)
	level.around = false
	half = UiChooser.new(QuickMatchScreen.HALF_NAMES, remembered.get("half", 1), WIDTH)
	half.around = false
	decider = UiChooser.new(QuickMatchScreen.DECIDER_NAMES, remembered.get("decider", 0), WIDTH)
	home.changed.connect(_on_team_changed.bind(0))
	away.changed.connect(_on_team_changed.bind(1))
	for chooser: UiChooser in [home_formation, away_formation, ground, side, other, level,
			half, decider]:
		chooser.changed.connect(_propose.unbind(1))
	return [home, home_formation, away, away_formation, ground, side, other, level, half,
			decider]


func _team_index(id: String, fallback: int) -> int:
	for index in database.teams.size():
		if database.teams[index].id == id:
			return index
	return mini(fallback, database.teams.size() - 1)


## Where the ground with this id stands in its list; 0, the home team's, if
## there is none.
func _ground_index(id: String) -> int:
	return grounds.grounds.find(grounds.find(id)) + 1


## The team a side of the match is set to; the home team is 0.
func _team_of(team: int) -> TeamData:
	return database.teams[(home if team == 0 else away).index]


func _formation_of(team: int) -> UiChooser:
	return home_formation if team == 0 else away_formation


## Another team plays in the formation it is used to. A team cannot play itself:
## the other side moves on to the next team.
func _on_team_changed(_index: int, team: int) -> void:
	_formation_of(team).index = _team_of(team).formation
	if home.index == away.index:
		var unmoved := away if team == 0 else home
		unmoved.index = (unmoved.index + 1) % database.teams.size()
		_formation_of(1 - team).index = _team_of(1 - team).formation
	_propose()


## Tells the other side the match as the controls have it now. Whoever was
## ready has to say so again.
func _propose() -> void:
	var offer := make_offer()
	var places := ground.labels
	places[0] = "Home  ·  %s" % grounds.home_of(offer.teams[0]).name
	ground.labels = places
	_problem = offer.problem()
	if _problem == "" and not session.propose(offer):
		_problem = "This match cannot be sent to the other side."
	remembered = {
		"home": _team_of(0).id, "away": _team_of(1).id,
		"home_formation": QuickMatchScreen.formation_to_keep(_team_of(0), home_formation),
		"away_formation": QuickMatchScreen.formation_to_keep(_team_of(1), away_formation),
		"ground": offer.ground.id if ground.index > 0 else "",
		"side": side.index, "other": other.index, "level": level.index, "half": half.index,
		"decider": decider.index}
	_refresh()


## Starts the match: from here on the scene of the match plays the session.
func _start() -> void:
	started = true
	NetPlay.current = NetPlay.new(session, PackedStringArray([SLOT]))
	Ui.play(&"kick_off")
	Ui.go(NetMatchScene.SCENE)


## Writes what the session knows at the moment.
func _refresh() -> void:
	var offer := session.offer
	if session.hosting:
		_level_row.set_enabled(other.index == 1)
	elif offer != null:
		_problem = "" if offer.people_at(0) == 1 and offer.people_at(1) == 1 else CROWDED
		var texts := describe(offer, 1)
		for line in values.size():
			values[line].text = texts[line]
	var met := session.is_connected_to_other()
	where.text = _where_text()
	status.text = _status_text(met)
	var can_be_ready := met and offer != null and _problem == ""
	Ui.set_enabled(ready_button, can_be_ready)
	if not _controls.is_empty():
		# Past the last line of the host lies the button that can be pressed.
		var below: Control = ready_button if can_be_ready else _leave
		Ui.link(_controls[-1], SIDE_BOTTOM, below)
		Ui.link(_controls[0], SIDE_TOP, below)
	ready_button.text = "Not ready after all" if session.ready else "Ready"
	if _problem != "":
		readiness.text = _problem
	elif not can_be_ready:
		readiness.text = ""
	else:
		readiness.text = "You are %s   ·   the other side is %s" % [
				"ready" if session.ready else "not ready yet",
				"ready" if session.other_ready else "not ready yet"]
	if not can_be_ready and ready_button.is_inside_tree() \
			and get_viewport().gui_get_focus_owner() == null:
		Ui.focus(first_focus())


func _where_text() -> String:
	if not session.hosting:
		return "Joining the host at %s, port %d." % [address, port]
	var own := own_addresses()
	if own.is_empty():
		return "You host on port %d. This machine has no address in a network at the " \
				% port + "moment, so nobody can join."
	return "You host on port %d. The other side joins at the address of this machine: %s." \
			% [port, " or ".join(own)]


func _status_text(met: bool) -> String:
	if not met:
		return "Waiting for the other side to join …" if session.hosting \
				else "Looking for the host …"
	var ping := session.rtt_frames()
	if ping < 0:
		return "The other side is here. Measuring the line …"
	var each := NetSession.delay_for(ping)
	return "The other side is here. A packet takes about %d ms there and back; " \
			% roundi(ping * 1000.0 / 60.0) \
			+ "what you press takes effect after about %d ms." % roundi(each * 1000.0 / 60.0)
