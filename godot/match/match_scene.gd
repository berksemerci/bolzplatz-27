# SPDX-License-Identifier: GPL-2.0-or-later
extends Node3D
## The playable match. It owns the simulation, hands it the local players'
## input once per tick, and draws its state interpolated between ticks.
##
## Arguments after "--" on the command line:
##   --demo      no human player: the AI plays both teams
##   --seed=N    start the match from this random seed

const TEAM_NAMES: Array[String] = ["Red", "Blue"]
const SHIRTS: Array[Color] = [Color(0.8, 0.12, 0.12), Color(0.12, 0.3, 0.82)]
const SHORTS: Array[Color] = [Color(0.94, 0.94, 0.94), Color(0.08, 0.1, 0.25)]
const KEEPER_SHIRTS: Array[Color] = [Color(0.95, 0.75, 0.1), Color(0.2, 0.75, 0.4)]
const KEEPER_SHORTS := Color(0.1, 0.1, 0.1)
const MARKERS: Array[Color] = [Color(1.0, 0.9, 0.2), Color(0.3, 1.0, 1.0)]
const RESTART_NAMES: Array[String] = [
	"Kick-off", "Kick-in", "Corner", "Goal kick", "Free kick", "Penalty"]

var sim: MatchSim

var _demo := false
var _second_player := false
var _fixed_seed := -1
var _inputs: Array[HumanInput] = [HumanInput.new("p1", 0), HumanInput.new("p2", 1)]
var _ball_view := BallView.new()
var _player_views: Array[PlayerView] = []
var _camera := CameraRig.new()
var _hud := MatchHud.new()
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
	_build_world()
	_start_match()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("match_restart"):
		_start_match()
	elif event.is_action_pressed("match_second_player"):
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
	_camera.follow(ball_position, sim.pitch, delta)
	_update_hud()


func _build_world() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.25, 0.45, 0.75)
	sky_material.sky_horizon_color = Color(0.68, 0.76, 0.84)
	sky_material.ground_horizon_color = Color(0.68, 0.76, 0.84)
	sky_material.ground_bottom_color = Color(0.3, 0.3, 0.3)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.9
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -40.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

	var pitch_view := PitchView.new()
	add_child(pitch_view)
	pitch_view.build(Pitch.new())
	add_child(_ball_view)
	for team in 2:
		for role in MatchSim.TEAM_SIZE:
			var view := PlayerView.new()
			var keeper := role == PlayerSim.Role.KEEPER
			view.setup(KEEPER_SHIRTS[team] if keeper else SHIRTS[team],
					KEEPER_SHORTS if keeper else SHORTS[team], team * 2 + role)
			add_child(view)
			_player_views.append(view)
	add_child(_camera)
	_camera.make_current()
	add_child(_hud)
	_hud.set_teams(TEAM_NAMES, SHIRTS)


func _start_match() -> void:
	sim = MatchSim.new(_fixed_seed if _fixed_seed >= 0 else randi())
	sim.set_human(0, not _demo)
	sim.set_human(1, _second_player)
	_remember()
	_camera.snap_to(sim.ball.position, sim.pitch)
	_hud.show_message("Kick-off", "%s against %s" % [TEAM_NAMES[0], TEAM_NAMES[1]], 2.5)


## Keeps the state before a tick, to draw the frames between two ticks.
func _remember() -> void:
	_last_ball = sim.ball.position
	_last_positions.resize(sim.players.size())
	_last_headings.resize(sim.players.size())
	for p in sim.players:
		_last_positions[p.id] = p.position
		_last_headings[p.id] = p.heading


func _on_event(event: Dictionary) -> void:
	match event["type"]:
		&"goal":
			var team: int = event["team"]
			var title := "Own goal!" if event["own_goal"] else "Goal!"
			_hud.show_message(title, "%s %d : %d %s" % [
					TEAM_NAMES[0], sim.score[0], sim.score[1], TEAM_NAMES[1]], MatchSim.GOAL_SECONDS)
			_inputs[team].charge = -1.0
		&"out":
			_hud.show_message(RESTART_NAMES[event["restart"]], TEAM_NAMES[event["team"]], 2.0)
		&"foul":
			var fouled: int = 1 - event["team"]
			var penalty: bool = event["restart"] == MatchSim.Restart.PENALTY
			_foul_detail = "%s for %s" % ["Penalty" if penalty else "Free kick", TEAM_NAMES[fouled]]
			_hud.show_message("Penalty!" if penalty else "Foul", _foul_detail, 2.5)
			_inputs[0].charge = -1.0
			_inputs[1].charge = -1.0
		&"card":
			var team: int = event["team"]
			var title := "Yellow card"
			var detail := TEAM_NAMES[team]
			if event["red"]:
				title = "Second yellow: red card" if event["second_yellow"] else "Red card"
				detail = "%s are down to %d players" % [TEAM_NAMES[team],
						MatchSim.TEAM_SIZE - sim.sent_off_count(team)]
			if _foul_detail != "":
				detail += "  ·  " + _foul_detail
			_hud.show_message(title, detail, 3.0)
		&"advantage":
			_hud.show_message("", "Foul on %s  ·  advantage, play on" % TEAM_NAMES[event["team"]], 1.6)
		&"no_foul":
			if event["play_on"]:
				_hud.show_message("", "No foul  ·  play on", 1.4)
		&"half_time":
			_hud.show_message("Half-time", "%d : %d" % [sim.score[0], sim.score[1]],
					MatchSim.HALF_TIME_SECONDS)
		&"full_time":
			_hud.show_message("Full time", "%s %d : %d %s  ·  press R for a new match" % [
					TEAM_NAMES[0], sim.score[0], sim.score[1], TEAM_NAMES[1]], 0.0)


func _update_hud() -> void:
	_hud.show_match(sim.score, sim.display_minutes(), sim.half)
	var hint := ""
	for team in 2:
		var id := sim.human_player[team]
		_hud.show_red_cards(team, sim.sent_off_count(team))
		_hud.show_player(team, id >= 0, sim.players[id].stamina if id >= 0 else 1.0,
				_inputs[team].charge)
		if id >= 0 and sim.phase == MatchSim.Phase.RESTART and sim.restart_ready \
				and sim.restart_taker == id:
			if sim.restart_type == MatchSim.Restart.PENALTY:
				hint = "%s: pick a corner and hold pass or shoot for power" % TEAM_NAMES[team]
			else:
				hint = "%s: pass or shoot to play the %s" % [
						TEAM_NAMES[team], RESTART_NAMES[sim.restart_type].to_lower()]
	_hud.show_hint(hint)
