# SPDX-License-Identifier: GPL-2.0-or-later
extends Node3D
## The playable match. It owns the simulation, hands it the local players'
## input once per tick, and draws its state interpolated between ticks.
##
## Which match is played is said by `setup`. Whoever starts the scene sets it
## through Game.play(); started on its own, the scene plays a friendly with
## one person against the computer.
##
## Arguments after "--" on the command line, for a scene started on its own:
##   --demo      no human player: the AI plays both teams
##   --seed=N    start the match from this random seed
##   --cup       the match may not end level: extra time and penalties follow
##   --half=N    a half lasts N seconds
##   --time=T    day, evening or night; without it, the time the ground is
##               usually played at
##   --ground=ID the ground to play at; without it, the home team's
##   --level=N   how well the computer plays, 0 (beginner) to 4 (expert)

const MARKERS: Array[Color] = [Color(1.0, 0.9, 0.2), Color(0.3, 1.0, 1.0)]
const RESTART_NAMES: Array[String] = [
	"Kick-off", "Kick-in", "Corner", "Goal kick", "Free kick", "Penalty"]

var sim: MatchSim
## The match that is played. Set it before the scene enters the tree, or
## leave it to the scene to ask Game.
var setup: MatchSetup

## The teams' names, for messages.
var _names: Array[String] = ["", ""]
## The "Game" singleton, or null in a scene that runs without it.
var _game: Node
var _demo := false
var _second_player := false
var _fixed_seed := -1
var _cup := false
var _half_seconds := 0.0
## The level of the computer from the command line, or -1 for none.
var _level := -1
var _inputs: Array[HumanInput] = []
var _ball_view := BallView.new()
var _player_views: Array[PlayerView] = []
var _camera := CameraRig.new()
var _hud := MatchHud.new()
var _lighting := MatchLighting.new()
var _stadium := StadiumView.new()
var _time_of_day := MatchLighting.TimeOfDay.DAY
## The ground the match is played at.
var _ground: GroundData
## What the command line asks for: a time of day, or -1, and a ground.
var _wanted_time := -1
var _wanted_ground := ""
var _audio := MatchAudio.new()
var _last_ball := Vector3.ZERO
var _last_positions := PackedVector3Array()
var _last_headings := PackedVector3Array()
## What a foul in the current tick leads to, for the message about its card.
var _foul_detail := ""


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument == "--demo":
			_demo = true
		elif argument.begins_with("--seed="):
			_fixed_seed = argument.trim_prefix("--seed=").to_int()
		elif argument == "--cup":
			_cup = true
		elif argument.begins_with("--half="):
			_half_seconds = argument.trim_prefix("--half=").to_float()
		elif argument.begins_with("--time="):
			_wanted_time = MatchLighting.time_from_name(argument.trim_prefix("--time="))
		elif argument.begins_with("--ground="):
			_wanted_ground = argument.trim_prefix("--ground=")
		elif argument.begins_with("--level="):
			_level = argument.trim_prefix("--level=").to_int()
	_game = get_node_or_null(^"/root/Game")
	if setup == null and _game != null:
		setup = _game.setup
	if setup == null:
		setup = MatchSetup.friendly(_game.teams if _game != null else TeamDatabase.new())
		setup.controls[0] = "" if _demo else "p1"
		setup.needs_winner = _cup
		if _half_seconds > 0.0:
			setup.half_seconds = _half_seconds
		# The team-mates of a person play normally, as in a quick match.
		for team in 2:
			if _level >= 0 and not setup.is_human(team):
				setup.levels[team] = _level
	if _fixed_seed >= 0:
		setup.seed_value = _fixed_seed
	var grounds: GroundDatabase = _game.grounds if _game != null else GroundDatabase.new()
	if grounds.find(_wanted_ground) != null:
		setup.ground = grounds.find(_wanted_ground)
	if _wanted_time >= 0:
		setup.time_of_day = _wanted_time
	_ground = setup.place(grounds)
	_time_of_day = setup.time_at(_ground) as MatchLighting.TimeOfDay
	_second_player = setup.is_human(1)
	for team in 2:
		_names[team] = setup.teams[team].name
		var prefix := setup.controls[team]
		if prefix == "":
			# The controls nobody holds yet, should a second person join in.
			prefix = "p1" if team == 0 else "p2"
			if prefix == setup.controls[1 - team]:
				prefix = "p2" if team == 0 else "p1"
		_inputs.append(HumanInput.new(prefix, team))
		_hud.set_control_slot(team, prefix)
	_build_world()
	_start_match()
	add_child(PauseLayer.new(setup, _start_match))


func _unhandled_input(event: InputEvent) -> void:
	if _hands_over():
		if event.is_action_pressed("ui_accept") and sim.phase == MatchSim.Phase.FULL_TIME:
			_game.finish(MatchResult.from_sim(sim, setup))
			return
	elif event.is_action_pressed("match_restart"):
		_start_match()
		return
	if event.is_action_pressed("match_second_player"):
		_second_player = not _second_player
		sim.set_human(1, _second_player)
	elif event.is_action_pressed("match_help"):
		_hud.toggle_help()


func _physics_process(_delta: float) -> void:
	for team in 2:
		if sim.human_team[team]:
			_inputs[team].apply(sim)
	_remember()
	sim.tick()
	_foul_detail = ""
	for event in sim.events:
		_on_event(event)
		_animate(event)
		_audio.handle_event(event, sim)


func _process(delta: float) -> void:
	var fraction := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var ball_position := _last_ball.lerp(sim.ball.position, fraction)
	_ball_view.position = ball_position
	if sim.held_by < 0:
		_ball_view.spin_by(sim.ball.spin, delta)
	for p in sim.players:
		var view := _player_views[p.id]
		var heading := _last_headings[p.id].slerp(p.heading, fraction) \
				if _last_headings[p.id].dot(p.heading) > -0.99 else p.heading
		view.show_player(_last_positions[p.id].lerp(p.position, fraction), heading, p, delta)
		view.set_marker(sim.human_player[p.team] == p.id, MARKERS[p.team])
		view.set_holding(sim.held_by == p.id)
	if sim.held_by >= 0:
		_ball_view.position = _player_views[sim.held_by].held_ball_position()
	_camera.follow(ball_position, sim.pitch, delta)
	_update_hud()
	_audio.update(sim, delta)


func _build_world() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_2X
	add_child(_lighting)
	var pitch := Pitch.new()
	add_child(_stadium)
	_stadium.build(pitch, _ground)
	var pitch_view := PitchView.new()
	add_child(pitch_view)
	pitch_view.build(pitch, _ground)
	_lighting.masts = _ground.masts
	set_time_of_day(_time_of_day)
	add_child(_ball_view)
	var kits := setup.kits()
	for team in 2:
		var five := setup.teams[team].line_up()
		for role in MatchSim.TEAM_SIZE:
			var view := PlayerView.new()
			var keeper := role == PlayerSim.Role.KEEPER
			var look := five[role].look if role < five.size() else team * 7 + role
			var number := five[role].number if role < five.size() else role + 1
			if keeper:
				view.setup(kits[team]["keeper_shirt"], kits[team]["keeper_shorts"], look, number,
						true)
			else:
				view.setup(kits[team]["shirt"], kits[team]["shorts"], look, number, false,
						kits[team]["socks"])
			add_child(view)
			_player_views.append(view)
	add_child(_camera)
	_camera.make_current()
	add_child(_hud)
	var short_names: Array[String] = [setup.teams[0].short_name, setup.teams[1].short_name]
	var shirts: Array[Color] = [kits[0]["shirt"], kits[1]["shirt"]]
	_hud.set_teams(short_names, shirts)
	add_child(_audio)


## Picks the light of the match: day, evening, or night under floodlights.
func set_time_of_day(time: MatchLighting.TimeOfDay) -> void:
	_time_of_day = time
	_lighting.set_time_of_day(time)
	_stadium.set_lights(_lighting.lamps(), _lighting.floodlights())
	# The birds are heard while there is daylight.
	_audio.daytime = time != MatchLighting.TimeOfDay.NIGHT


func _start_match() -> void:
	sim = setup.create_sim()
	sim.set_human(1, _second_player)
	_remember()
	_camera.snap_to(sim.ball.position, sim.pitch)
	_hud.show_message(setup.title, "%s against %s" % [_names[0], _names[1]], 2.5)


## True if the match was started from somewhere that waits for its result.
func _hands_over() -> bool:
	return _game != null and _game.returns_after_match()


## Keeps the state before a tick, to draw the frames between two ticks.
func _remember() -> void:
	_last_ball = sim.ball.position
	_last_positions.resize(sim.players.size())
	_last_headings.resize(sim.players.size())
	for p in sim.players:
		_last_positions[p.id] = p.position
		_last_headings[p.id] = p.heading


## Lets the gamepad of the person who plays `team` rumble for a moment, if
## somebody plays it with a gamepad and has not switched rumbling off.
func _rumble(team: int, occasion: ControlScheme.Rumble) -> void:
	var input_actions := get_node_or_null(^"/root/InputActions")
	if input_actions != null and sim.human_team[team]:
		input_actions.scheme.rumble(_inputs[team].prefix, occasion)


func _on_event(event: Dictionary) -> void:
	match event["type"]:
		&"goal":
			var team: int = event["team"]
			var title := "Own goal!" if event["own_goal"] else "Goal!"
			_hud.show_message(title, "%s %d : %d %s" % [
					_names[0], sim.score[0], sim.score[1], _names[1]], MatchSim.GOAL_SECONDS)
			_inputs[team].charge = -1.0
			_rumble(0, ControlScheme.Rumble.GOAL)
			_rumble(1, ControlScheme.Rumble.GOAL)
		&"out":
			_hud.show_message(RESTART_NAMES[event["restart"]], _names[event["team"]], 2.0)
		&"foul":
			var fouled: int = 1 - event["team"]
			var penalty: bool = event["restart"] == MatchSim.Restart.PENALTY
			_foul_detail = "%s for %s" % ["Penalty" if penalty else "Free kick", _names[fouled]]
			_hud.show_message("Penalty!" if penalty else "Foul", _foul_detail, 2.5)
			_inputs[0].charge = -1.0
			_inputs[1].charge = -1.0
			_rumble(0, ControlScheme.Rumble.FOUL)
			_rumble(1, ControlScheme.Rumble.FOUL)
		&"knock_down":
			# Felt by the person whose player went down.
			var victim: int = event["player"]
			if sim.human_player[sim.players[victim].team] == victim:
				_rumble(sim.players[victim].team, ControlScheme.Rumble.TACKLE)
		&"card":
			var team: int = event["team"]
			var title := "Yellow card"
			var detail := _names[team]
			if event["red"]:
				title = "Second yellow: red card" if event["second_yellow"] else "Red card"
				detail = "%s are down to %d players" % [_names[team],
						MatchSim.TEAM_SIZE - sim.sent_off_count(team)]
			if _foul_detail != "":
				detail += "  ·  " + _foul_detail
			_hud.show_message(title, detail, 3.0)
		&"advantage":
			_hud.show_message("", "Foul on %s  ·  advantage, play on" % _names[event["team"]], 1.6)
		&"no_foul":
			if event["play_on"]:
				_hud.show_message("", "No foul  ·  play on", 1.4)
		&"half_time":
			_hud.show_message("Half-time", "%d : %d" % [sim.score[0], sim.score[1]],
					MatchSim.HALF_TIME_SECONDS)
		&"extra_time":
			_hud.show_message("Extra time", "%d : %d after ninety minutes" % [
					sim.score[0], sim.score[1]], MatchSim.HALF_TIME_SECONDS)
		&"shootout":
			_hud.show_message("Penalties", "Five each, then sudden death",
					MatchSim.HALF_TIME_SECONDS)
		&"shootout_kick":
			_hud.show_message("Scored" if event["scored"] else "No goal",
					"%s %d : %d %s on penalties" % [_names[0], sim.shootout_score[0],
					sim.shootout_score[1], _names[1]], MatchSim.SHOOTOUT_PAUSE_SECONDS)
			_inputs[event["team"]].charge = -1.0
		&"full_time":
			var result := "%s %d : %d %s" % [_names[0], sim.score[0], sim.score[1], _names[1]]
			if sim.shootout:
				result = "%s win %d : %d on penalties" % [_names[sim.winner()],
						sim.shootout_score[sim.winner()], sim.shootout_score[1 - sim.winner()]]
			_hud.show_message("Full time", "%s  ·  press %s" % [result,
					"Enter to go on" if _hands_over() else "R for a new match"], 0.0)


## Starts the movements of the figures that go with an event of the match.
func _animate(event: Dictionary) -> void:
	var pace := sim.ball.velocity.length()
	match event["type"]:
		&"pass":
			_player_views[event["player"]].play_kick(clampf(pace / 20.0, 0.3, 1.0), pace < 15.0)
		&"shot", &"clearance":
			_player_views[event["player"]].play_kick(clampf(pace / 24.0, 0.4, 1.0))
		&"tackle":
			_player_views[event["player"]].play_kick(0.3, true)
		&"release":
			if sim.pass_receiver >= 0:
				_player_views[event["player"]].play_throw()
			else:
				_player_views[event["player"]].play_kick(1.0)
		&"goal":
			if not event["own_goal"]:
				_celebrate(event["team"], event["player"], MatchSim.GOAL_SECONDS - 0.2)
		&"shootout_kick":
			if event["scored"]:
				_celebrate(event["team"], event["player"],
						MatchSim.SHOOTOUT_PAUSE_SECONDS - 0.2)


## Lets a team celebrate for some seconds, the scorer most of all.
func _celebrate(team: int, scorer: int, seconds: float) -> void:
	for p in sim.players:
		if p.team == team and not p.sent_off:
			_player_views[p.id].play_celebration(seconds, p.id == scorer)


func _update_hud() -> void:
	_hud.show_match(sim.score, sim.display_minutes(), sim.half, sim.shootout_score)
	var hint := ""
	for team in 2:
		var id := sim.human_player[team]
		_hud.show_red_cards(team, sim.sent_off_count(team))
		_hud.show_player(team, id >= 0, sim.players[id].stamina if id >= 0 else 1.0,
				_inputs[team].charge)
		if id >= 0 and sim.phase == MatchSim.Phase.RESTART and sim.restart_ready \
				and sim.restart_taker == id:
			if sim.restart_type == MatchSim.Restart.PENALTY:
				hint = "%s: pick a corner and hold pass or shoot for power" % _names[team]
			else:
				hint = "%s: pass or shoot to play the %s" % [
						_names[team], RESTART_NAMES[sim.restart_type].to_lower()]
	_hud.show_hint(hint)
