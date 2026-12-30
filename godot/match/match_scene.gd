# SPDX-License-Identifier: GPL-2.0-or-later
extends Node3D
## The playable match. It owns the simulation, hands it the input of the
## people at this machine once per tick, and draws its state interpolated
## between ticks.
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
##   --weather=W rain or snow; without it, that of the match
##   --time=T    day, evening or night; without it, the time the ground is
##               usually played at
##   --ground=ID the ground to play at; without it, the home team's
##   --level=N   how well the computer plays, 0 (beginner) to 4 (expert)

## How high above the pitch the number of a person floats over his player.
## How damp a hard court is by day, in the evening and at night.
const DAMP: Array[float] = [0.0, 0.5, 1.0]
const TAG_HEIGHT := 2.15
const RESTART_NAMES: Array[String] = [
	"Kick-off", "Kick-in", "Corner", "Goal kick", "Free kick", "Penalty"]
## A person who lets a restart wait is told how many seconds he has left once
## there are no more than this.
const HURRY_SECONDS := 5
## Seconds before the ball gets there he jumps for a header.
const HEADER_LEAD := 0.13
## A shot that ends beside the goal after so many ticks was his.
const REGRET_TICKS := 110
## What a card is for, as the simulation calls it and as the screen says it.
const CARD_REASONS := {
	&"clear_chance": "Denied a clear chance", &"attack": "Stopped a promising attack",
	&"behind": "Tackle from behind", &"late": "Late challenge", &"hard": "Reckless challenge",
	&"push": "Pushed an opponent", &"pull": "Held an opponent"}
const NO_DEVICE := "%s has no keyboard and no gamepad to play with"
const DEVICE_GONE := "%s has no gamepad any more."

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
## The people at this machine. The first two are the first person of the
## home and of the away team, whether somebody plays there yet or not; after
## them come the people who share a team with them.
var _inputs: Array[HumanInput] = []
## For each of them the colour he is shown in and the number over his player.
var _colours: Array[Color] = []
var _tags: Array[Label3D] = []
## The colours of the four slots of the controls in this match.
var _slot_colours: Array[Color] = []
## True if two people share a team: then the shirts do not tell them apart
## any more, and each player a person steers carries that person's number.
var _shows_tags := false
var _ball_view := BallView.new()
var _player_views: Array[PlayerView] = []
var _referee := RefereeView.new()
## Those on their way off the pitch after a red card, by player.
var _leaving: Dictionary[int, WalkOff] = {}
## Who shot last, and in which tick.
var _shooter := -1
var _shot_tick := -1000
var _camera := CameraRig.new()
var _hud := MatchHud.new()
var _lighting := MatchLighting.new()
var _stadium := StadiumView.new()
var _pitch_view := PitchView.new()
var _weather_view := WeatherView.new()
var _stands := StandsView.new()
var _spectators := SpectatorsView.new()
var _floodlights := FloodlightsView.new()
var _scoreboard := ScoreboardView.new()
var _time_of_day := MatchLighting.TimeOfDay.DAY
## The ground the match is played at.
var _ground: GroundData
## What the command line asks for: a time of day and a weather, or -1, and a
## ground.
var _wanted_time := -1
var _wanted_weather := -1
var _wanted_ground := ""
var _audio := MatchAudio.new()
var _last_ball := Vector3.ZERO
var _last_positions := PackedVector3Array()
var _last_headings := PackedVector3Array()
## What a foul in the current tick leads to, for the message about its card.
var _foul_detail := ""
var _pause: PauseLayer
## The slots of the people who had something to play with when that was looked
## at last.
var _equipped: Array[String] = []
## The camera that shows what is new at the ground before the kick-off, or
## null.
var _tour: GroundTour
## The teams on their way in before that, or null.
var _entrance: MatchEntrance
## Whoever still hammers a button at the final whistle does not leave the match.
var _end_guard := PressGuard.new()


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
		elif argument.begins_with("--weather="):
			_wanted_weather = Weather.from_name(argument.trim_prefix("--weather="))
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
	if _wanted_weather >= 0:
		setup.weather = _wanted_weather as Weather.Kind
	_ground = setup.place(grounds)
	_time_of_day = setup.time_at(_ground) as MatchLighting.TimeOfDay
	_read_occasion()
	_seat_people()
	_build_world()
	_start_match()
	_start_entrance()
	_add_pause()
	_watch_devices()


func _unhandled_input(event: InputEvent) -> void:
	if _tour != null or _entrance != null:
		var pressed := event is InputEventKey or event is InputEventMouseButton \
				or event is InputEventJoypadButton or event is InputEventScreenTouch
		if pressed and event.is_pressed() and not event.is_echo() \
				and not event.is_action_pressed(Ui.PAUSE_ACTION):
			if _entrance != null:
				_entrance.skip()
			else:
				_tour.skip()
		return
	if _hands_over():
		if event.is_action_pressed("ui_accept") and sim.phase == MatchSim.Phase.FULL_TIME:
			if not _end_guard.refuses():
				_go_on()
			return
	elif event.is_action_pressed("match_restart"):
		_start_match()
		return
	if event.is_action_pressed("match_second_player"):
		_toggle_second_player()
	elif event.is_action_pressed("match_help"):
		_hud.toggle_help()


func _physics_process(_delta: float) -> void:
	# Nobody plays before the camera is back.
	if _tour != null or _entrance != null:
		_remember()
		return
	for input in _inputs:
		if sim.has_person(input.team, input.seat):
			input.apply(sim)
	_remember()
	var flight := sim.ball.velocity
	sim.tick()
	_move_net(flight)
	_after_tick()


## Lets the net give way if the ball, which had the velocity `flight` before
## this tick, was stopped by it.
func _move_net(flight: Vector3) -> void:
	var at := sim.ball.position
	if absf(at.x) > sim.pitch.half_length and absf(at.z) < sim.pitch.goal_half_width + 0.2 \
			and at.y < sim.pitch.goal_height + 0.3 \
			and flight.length() - sim.ball.velocity.length() > 2.0:
		_pitch_view.strike_net(at, flight)


## Shows and sounds what happened in the tick that was just played.
func _after_tick() -> void:
	_foul_detail = ""
	for event in sim.events:
		_on_event(event)
		_animate(event)
		_referee.handle_event(event, sim)
		_audio.handle_event(event, sim)
		_spectators.handle_event(event, sim)
	if sim.controller >= 0 and sim.last_touch_tick == sim.tick_count \
			and sim.players[sim.controller].velocity.length() > 1.5:
		_player_views[sim.controller].play_touch()


func _process(delta: float) -> void:
	_end_guard.step(delta, Input.is_action_pressed(&"ui_accept"))
	var fraction := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var ball_position := _last_ball.lerp(sim.ball.position, fraction)
	_ball_view.position = ball_position
	if sim.held_by < 0:
		_ball_view.spin_by(sim.ball.spin, delta)
	if _entrance != null:
		_entrance.follow(delta)
	# It may just have ended.
	if _entrance != null:
		_pitch_view.open_gate(_entrance.gate_open())
	for p in sim.players:
		var view := _player_views[p.id]
		if _entrance != null:
			var walker := _entrance.walkers[p.id]
			view.show_player(walker.position, walker.heading, walker, delta)
			view.set_marker(false)
			continue
		view.watch(ball_position)
		if _leaving.has(p.id):
			var way := _leaving[p.id]
			way.step(delta)
			if way.understands():
				view.play(&"HEAD_IN_HANDS")
			view.show_player(way.walker.position, way.walker.heading, way.walker, delta)
			view.set_marker(false)
			if way.is_done():
				_leaving.erase(p.id)
			continue
		var heading := _last_headings[p.id].slerp(p.heading, fraction) \
				if _last_headings[p.id].dot(p.heading) > -0.99 else p.heading
		view.show_player(_last_positions[p.id].lerp(p.position, fraction), heading, p, delta)
		view.set_marker(false)
		view.set_holding(sim.held_by == p.id)
	_referee.visible = _entrance == null
	if _entrance == null:
		_referee.update(sim, ball_position, delta)
		_jump_for_headers()
		var open := 0.0
		for id in _leaving:
			open = maxf(open, _leaving[id].gate_open())
		_pitch_view.open_gate(open)
	for person in _inputs.size():
		var id := sim.person_player(_inputs[person].team, _inputs[person].seat) \
				if _entrance == null else -1
		_tags[person].visible = _shows_tags and id >= 0
		if id >= 0:
			_player_views[id].set_marker(true, _colours[person])
			_tags[person].position = _player_views[id].position + Vector3(0.0, TAG_HEIGHT, 0.0)
	if sim.held_by >= 0:
		_ball_view.position = _player_views[sim.held_by].held_ball_position()
	_camera.follow(ball_position, sim.pitch, delta)
	if _tour != null:
		_tour.follow(delta, _camera.transform, _camera.fov)
	_update_hud()
	_audio.update(sim, delta)
	_spectators.update(ball_position if _entrance == null else _entrance.middle(), delta)


## Lets whoever is about to head the ball jump in time.
func _jump_for_headers() -> void:
	if sim.phase != MatchSim.Phase.IN_PLAY or sim.held_by >= 0:
		return
	var soon := sim.predict_ball(HEADER_LEAD)
	if soon.y < PlayerSim.HEAD_LOWEST or soon.y > PlayerSim.HEAD_HIGHEST \
			or sim.ball.velocity.length() > MatchSim.HEADER_FASTEST_BALL:
		return
	for p in sim.players:
		if p.sent_off or p.is_busy() or p.touch_lock > HEADER_LEAD or p.is_keeper():
			continue
		if p.can_head(soon - p.velocity * HEADER_LEAD):
			_player_views[p.id].play_header(HEADER_LEAD)


## Has the faces of everybody who plays made side by side, before the figures
## ask for them one after the other.
func _prepare_faces() -> void:
	var faces: Array[PlayerFace] = []
	for team in setup.teams:
		for player in team.line_up():
			faces.append(PlayerFace.of(player.look, player.age))
	FaceMaker.prepare(faces)


func _build_world() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	add_child(_lighting)
	var pitch := Pitch.new()
	add_child(_stadium)
	_ground.lay_out(pitch)
	_stadium.build(pitch, _ground)
	add_child(_pitch_view)
	_pitch_view.build(pitch, _ground)
	var kits := setup.kits()
	var shirts: Array[Color] = [kits[0]["shirt"], kits[1]["shirt"]]
	add_child(_stands)
	_stands.build(_ground, true)
	add_child(_spectators)
	_spectators.build(_ground, setup.crowd, shirts, true)
	add_child(_floodlights)
	_floodlights.build(_ground)
	add_child(_scoreboard)
	_scoreboard.build(_ground, [setup.teams[0].short_name, setup.teams[1].short_name])
	_lighting.take_masts(_ground)
	add_child(_weather_view)
	add_child(_ball_view)
	_take_weather()
	set_time_of_day(_time_of_day)
	_prepare_faces()
	for team in 2:
		var five := setup.teams[team].line_up()
		for role in MatchSim.TEAM_SIZE:
			var view := PlayerView.new()
			var keeper := role == PlayerSim.Role.KEEPER
			var look := five[role].look if role < five.size() else team * 7 + role
			var number := five[role].number if role < five.size() else role + 1
			var age := five[role].age if role < five.size() else PlayerData.USUAL_AGE
			if keeper:
				view.setup(kits[team]["keeper_shirt"], kits[team]["keeper_shorts"], look, number,
						true, PlayerView.AS_SHIRT, age)
			else:
				view.setup(kits[team]["shirt"], kits[team]["shorts"], look, number, false,
						kits[team]["socks"], age)
			add_child(view)
			_player_views.append(view)
	_referee.build([kits[0]["shirt"], kits[1]["shirt"], kits[0]["keeper_shirt"],
			kits[1]["keeper_shirt"]], pitch)
	add_child(_referee)
	add_child(_camera)
	_camera.make_current()
	add_child(_hud)
	var short_names: Array[String] = [setup.teams[0].short_name, setup.teams[1].short_name]
	_hud.set_teams(short_names, shirts)
	add_child(_audio)
	if Seating.is_open(_ground):
		_audio.set_crowd(setup.crowd if setup.crowd >= 0 else Seating.capacity(_ground))


## Tells whatever looks or sounds different in rain or snow what the weather
## is. The rest learns it from the shaders, see set_time_of_day.
func _take_weather() -> void:
	for part: Object in [_stadium, _ball_view, _audio]:
		part.call(&"set_weather", setup.weather)
	_lighting.weather = setup.weather


## Picks the light of the match: day, evening, or night under floodlights.
func set_time_of_day(time: MatchLighting.TimeOfDay) -> void:
	_time_of_day = time
	_lighting.set_time_of_day(time)
	for place: Node3D in [_stadium, _stands, _spectators, _scoreboard]:
		place.call(&"set_lights", _lighting.lamps(), _lighting.floodlights())
	_floodlights.set_lights(_lighting.lamps(), _lighting.masts_on())
	# Without reflections water would only be a stain.
	_pitch_view.set_damp(0.0 if MatchLighting.in_compatibility_renderer() else DAMP[time])
	_weather_view.show_weather(setup.weather, _ground, _lighting.cloud_light(),
			_stadium.shelter)
	# The birds are heard while there is daylight.
	_audio.daytime = time != MatchLighting.TimeOfDay.NIGHT


func _start_match() -> void:
	sim = setup.create_sim()
	_ground.lay_out(sim.pitch, setup.weather)
	sim.set_human(1, _second_player)
	_leaving.clear()
	for view in _player_views:
		view.set_gloomy(false)
	_remember()
	_camera.snap_to(sim.ball.position, sim.pitch)
	_say_who_plays()


## Lets the teams come in, where there is a way in, and then shows what is new.
func _start_entrance() -> void:
	if not setup.entrance or not Seating.is_open(_ground):
		_start_tour()
		return
	_entrance = MatchEntrance.new(_ground, sim.players)
	_entrance.announce(setup.title, "%s against %s" % [_names[0], _names[1]], setup.news_outside,
			_weather_text())
	add_child(_entrance)
	_entrance.came_out.connect(_welcome)
	_entrance.finished.connect(_end_entrance)
	_show_hud(false)
	_show_all_stands(true)
	_entrance.make_current()


## Those who watch see the teams come out.
func _welcome() -> void:
	_audio.welcome()
	_spectators.welcome()


## The curtain is closed right now: whatever changes, nobody sees it change.
func _end_entrance() -> void:
	_pitch_view.open_gate(0.0)
	_entrance.queue_free()
	_entrance = null
	_camera.make_current()
	_show_all_stands(false)
	_show_hud(true)
	_start_tour()
	if _tour == null:
		_say_who_plays()


## Shows what is new at the ground, if anything is.
func _start_tour() -> void:
	if setup.news.is_empty():
		return
	_tour = GroundTour.new(setup.news)
	add_child(_tour)
	_tour.under_the_deck.connect(_show_all_stands.bind(false))
	_tour.finished.connect(_end_tour)
	_show_hud(false)
	_show_all_stands(true)
	_tour.start()


func _end_tour() -> void:
	_camera.make_current()
	_tour.queue_free()
	_tour = null
	_show_all_stands(false)
	_show_hud(true)
	_say_who_plays()


## While it is hidden its messages and its list of controls wait too.
func _show_hud(shown: bool) -> void:
	_hud.visible = shown
	_hud.set_process(shown)


## The stand under the camera of the match is only drawn as long as another
## camera shows the ground.
func _show_all_stands(all: bool) -> void:
	_stands.set_in_match(not all)
	_spectators.set_in_match(not all)


func _say_who_plays() -> void:
	_hud.show_message(setup.title, "%s against %s\n%s" % [_names[0], _names[1], _weather_text()],
			2.5)


## "Rain, night match".
func _weather_text() -> String:
	return Weather.describe(setup.weather, _time_of_day)


## Adds what stops the match when somebody asks for a pause.
func _add_pause() -> void:
	_pause = PauseLayer.new(setup, _start_match, _go_on if _hands_over() else Callable())
	add_child(_pause)


## True if the match was started from somewhere that waits for its result.
func _hands_over() -> bool:
	return _game != null and _game.returns_after_match()


## True once the match is over and whoever presses the button to go on is
## taken at his word.
func can_go_on() -> bool:
	return sim.phase == MatchSim.Phase.FULL_TIME and not _end_guard.is_closed()


## Leaves the match that is over for its result.
func _go_on() -> void:
	_game.finish(MatchResult.from_sim(sim, setup))


## In a match that counts nobody joins or leaves on the way, and the list of
## controls does not say so.
func _read_occasion() -> void:
	if Ui.counts(setup):
		_hud.joining = false


## Takes in the people of the setup, and for a team nobody plays the one who
## may join it on the way.
func _seat_people() -> void:
	_second_player = setup.is_human(1)
	for team in 2:
		_names[team] = setup.teams[team].name
		var prefix := setup.controls[team]
		if prefix == "":
			# The controls nobody holds yet, should a second person join in.
			prefix = setup.free_slot(team)
		_add_person(prefix, team, 0)
	for team in 2:
		var people := setup.people(team)
		for seat in range(1, people.size()):
			_add_person(people[seat], team, seat)
		_shows_tags = _shows_tags or people.size() > 1


## The slots of the controls ("p1" to "p4") of the people at this machine who
## play right now, by team and seat, the home team's first.
func people_here() -> Array[String]:
	var slots: Array[String] = []
	for team in 2:
		for seat in MatchSim.MAX_PEOPLE:
			for input in _inputs:
				if input.team == team and input.seat == seat and sim.has_person(team, seat):
					slots.append(input.prefix)
	return slots


## Lets a second person join the away team, or takes him out again. In a match
## that counts nobody joins or leaves: the computer would play it for him.
func _toggle_second_player() -> void:
	var prefix := _inputs[1].prefix
	if prefix == "" or Ui.counts(setup) or sim.phase == MatchSim.Phase.FULL_TIME:
		return
	if not _second_player and not Ui.controls.has_working_device(prefix):
		_hud.show_message("", NO_DEVICE % ControlScheme.slot_name(prefix), 3.0)
		return
	_second_player = not _second_player
	sim.set_human(1, _second_player)
	_equipped = _equipped_people()


## From now on, notices when a gamepad is gone.
func _watch_devices() -> void:
	_equipped = _equipped_people()
	Ui.controls.devices_changed.connect(_on_devices_changed)


## Those of the people who play who have something to play with.
func _equipped_people() -> Array[String]:
	return people_here().filter(Ui.controls.has_working_device)


## Stops the match when the gamepad of somebody who has nothing else to play
## with is gone, until it is there again or somebody goes on without it.
func _on_devices_changed() -> void:
	var before := _equipped
	_equipped = _equipped_people()
	if _pause == null or sim.phase == MatchSim.Phase.FULL_TIME:
		return
	for slot in people_here():
		if before.has(slot) and not _equipped.has(slot):
			_pause.pause(DEVICE_GONE % ControlScheme.slot_name(slot))
			return


## Keeps the state before a tick, to draw the frames between two ticks.
func _remember() -> void:
	_last_ball = sim.ball.position
	_last_positions.resize(sim.players.size())
	_last_headings.resize(sim.players.size())
	for p in sim.players:
		_last_positions[p.id] = p.position
		_last_headings[p.id] = p.heading


## Lets the gamepads of the people who play `team` rumble for a moment, or
## only that of the person on `seat`, as far as they play with a gamepad and
## have not switched rumbling off.
func _rumble(team: int, occasion: ControlScheme.Rumble, seat := -1) -> void:
	var input_actions := get_node_or_null(^"/root/InputActions")
	if input_actions == null:
		return
	for input in _inputs:
		if input.team == team and (seat < 0 or input.seat == seat) \
				and sim.has_person(team, input.seat):
			input_actions.scheme.rumble(input.prefix, occasion)


## Forgets the kick the people of `team` are charging.
func _drop_charge(team: int) -> void:
	for input in _inputs:
		if input.team == team:
			input.charge = -1.0


## What a person is called where the screen speaks to him.
func _person_name(person: int) -> String:
	return ControlScheme.slot_name(_inputs[person].prefix)


## Takes a person in: the one with the controls of the slot `prefix`, on
## `seat` of `team`. He gets a colour, a panel in the HUD and a number to
## float over his player.
func _add_person(prefix: String, team: int, seat: int) -> void:
	if _slot_colours.is_empty():
		var kits := setup.kits()
		_slot_colours = PersonColours.pick([kits[0]["shirt"], kits[1]["shirt"]])
	var colour := _slot_colours[maxi(ControlScheme.SLOTS.find(prefix), 0)]
	_inputs.append(HumanInput.new(prefix, team, seat))
	_colours.append(colour)
	_hud.add_person(prefix, team, colour)
	var tag := Label3D.new()
	tag.text = prefix.trim_prefix("p")
	tag.font_size = 96
	tag.pixel_size = 0.006
	tag.outline_size = 24
	tag.modulate = colour
	tag.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.visible = false
	add_child(tag)
	_tags.append(tag)


## The name of a player, or nothing if his team does not say.
func _player_name(id: int) -> String:
	var five := setup.teams[id / MatchSim.TEAM_SIZE].line_up()
	var role := id % MatchSim.TEAM_SIZE
	return five[role].name if role < five.size() else ""


func _on_event(event: Dictionary) -> void:
	match event["type"]:
		&"goal":
			var team: int = event["team"]
			var title := "Own goal!" if event["own_goal"] else "Goal!"
			_hud.show_message(title, "%s %d : %d %s" % [
					_names[0], sim.score[0], sim.score[1], _names[1]], MatchSim.GOAL_SECONDS)
			_drop_charge(team)
			_rumble(0, ControlScheme.Rumble.GOAL)
			_rumble(1, ControlScheme.Rumble.GOAL)
		&"out":
			_hud.show_message(RESTART_NAMES[event["restart"]], _names[event["team"]], 2.0)
		&"foul":
			var fouled: int = 1 - event["team"]
			var penalty: bool = event["restart"] == MatchSim.Restart.PENALTY
			_foul_detail = "%s for %s" % ["Penalty" if penalty else "Free kick", _names[fouled]]
			_hud.show_message("Penalty!" if penalty else "Foul", _foul_detail, 2.5)
			_drop_charge(0)
			_drop_charge(1)
			_rumble(0, ControlScheme.Rumble.FOUL)
			_rumble(1, ControlScheme.Rumble.FOUL)
		&"knock_down":
			# Felt by the person whose player went down.
			var victim: int = event["player"]
			if sim.seat_of(victim) >= 0:
				_rumble(sim.players[victim].team, ControlScheme.Rumble.TACKLE,
						sim.seat_of(victim))
		&"card":
			var team: int = event["team"]
			var title := "Yellow card"
			var detail: String = CARD_REASONS.get(event["reason"], "Foul")
			var booked := _player_name(event["player"])
			if booked != "":
				detail = "%s  ·  %s" % [booked, detail]
			if event["red"]:
				title = "Second yellow: red card" if event["second_yellow"] else "Red card"
				detail += "\n%s are down to %d players" % [_names[team],
						MatchSim.TEAM_SIZE - sim.sent_off_count(team)]
				if sim.forfeited_by == team:
					detail += ": they cannot go on"
			elif _foul_detail != "":
				detail += "\n" + _foul_detail
			_hud.show_message(title, detail,
					MatchSim.RED_SECONDS if event["red"] else MatchSim.YELLOW_SECONDS)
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
			_drop_charge(event["team"])
		&"full_time":
			var result := "%s %d : %d %s" % [_names[0], sim.score[0], sim.score[1], _names[1]]
			if sim.shootout:
				result = "%s win %d : %d on penalties" % [_names[sim.winner()],
						sim.shootout_score[sim.winner()], sim.shootout_score[1 - sim.winner()]]
			var title := "Full time"
			if sim.forfeited_by >= 0:
				title = "Match forfeited"
				result += "\n%s have had %d players sent off" % [_names[sim.forfeited_by],
						sim.sent_off_count(sim.forfeited_by)]
			_hud.show_message(title, result, 0.0)
			_end_guard.start()


## What the line below the result says once the match is over: what to press,
## as soon as it does something.
func _end_hint() -> String:
	if not _hands_over():
		return "Press %s for a new match" % ControlScheme.match_key_text("match_restart")
	return "Press %s to go on" % _accept_text() if can_go_on() else ""


## What the people who play press to go on: the key, the button as the gamepad
## calls it, or both.
func _accept_text() -> String:
	var enter := ControlInput.text(ControlInput.key(KEY_ENTER))
	var names := PackedStringArray()
	for slot in people_here():
		if Ui.controls.keyboard_of(slot) != ControlScheme.NO_KEYBOARD and not names.has(enter):
			names.append(enter)
		var gamepad := Ui.controls.gamepad_of(slot)
		if gamepad != ControlScheme.NO_GAMEPAD:
			var button := ControlInput.text(ControlInput.button(
					ControlScheme.MENU_BUTTONS["ui_accept"]),
					Ui.controls.gamepad_style(gamepad), true)
			if not names.has(button):
				names.append(button)
	return " or ".join(names) if not names.is_empty() else enter


## Starts the movements of the figures that go with an event of the match.
func _animate(event: Dictionary) -> void:
	var pace := sim.ball.velocity.length()
	match event["type"]:
		&"pass":
			_player_views[event["player"]].play_kick(clampf(pace / 20.0, 0.3, 1.0), pace < 15.0)
		&"shot", &"clearance":
			if event.has("header"):
				_player_views[event["player"]].play_header()
			else:
				_player_views[event["player"]].play_kick(clampf(pace / 24.0, 0.4, 1.0))
			if event["type"] == &"shot":
				_shooter = event["player"]
				_shot_tick = sim.tick_count
		&"header":
			_player_views[event["player"]].play_header()
		&"tackle":
			_player_views[event["player"]].play(&"LUNGE")
		&"beaten":
			_player_views[event["player"]].play(&"BEATEN")
		&"contact":
			var victim := _player_views[event["victim"]]
			match event["kind"]:
				&"push":
					_player_views[event["player"]].play(&"PUSH")
					victim.play(&"STUMBLE")
				&"pull":
					_player_views[event["player"]].play(&"PULL")
					victim.play(&"STUMBLE")
				_:
					_player_views[event["player"]].play(&"LUNGE")
		&"parry", &"catch":
			_player_views[event["player"]].play_save(sim.ball.position)
		&"out":
			if _shooter >= 0 and sim.tick_count - _shot_tick < REGRET_TICKS \
					and event["restart"] == MatchSim.Restart.GOAL_KICK:
				_player_views[_shooter].play(&"HEAD_IN_HANDS")
			_shooter = -1
		&"card":
			var id: int = event["player"]
			_camera.close_in(event["place"],
					(MatchSim.RED_SECONDS if event["red"] else MatchSim.YELLOW_SECONDS) - 0.4)
			if not event["red"]:
				_player_views[id].play(&"PROTEST")
			else:
				_leaving[id] = WalkOff.new(sim.players[id], event["place"], _last_headings[id],
						sim.pitch, _player_views[id].time_down())
				_player_views[id].set_gloomy(true)
		&"release":
			if sim.pass_receiver >= 0:
				_player_views[event["player"]].play_throw()
			else:
				_player_views[event["player"]].play_kick(1.0)
		&"goal":
			_shooter = -1
			_celebrate(event["team"], -1 if event["own_goal"] else event["player"],
					MatchSim.GOAL_SECONDS - 0.2)
			_despair(1 - event["team"])
		&"full_time":
			if sim.winner() >= 0:
				_celebrate(sim.winner(), -1, 5.0)
				_despair(1 - sim.winner())
		&"shootout_kick":
			if event["scored"]:
				_celebrate(event["team"], event["player"],
						MatchSim.SHOOTOUT_PAUSE_SECONDS - 0.2)


## Lets a team celebrate for some seconds, the scorer most of all.
func _celebrate(team: int, scorer: int, seconds: float) -> void:
	for p in sim.players:
		if p.team == team and not p.sent_off:
			_player_views[p.id].play_celebration(seconds, p.id == scorer)


## The others hang their heads, each in his way.
func _despair(team: int) -> void:
	for p in sim.players:
		if p.team == team and not p.sent_off and not p.is_busy():
			_player_views[p.id].play(&"HEAD_IN_HANDS" if p.id % 3 == 0 else &"DISMAY")


func _update_hud() -> void:
	_hud.show_match(sim.score, sim.display_minutes(), sim.half, sim.shootout_score)
	_scoreboard.show_score(sim.score[0], sim.score[1], floori(sim.display_minutes()))
	var hint := ""
	for team in 2:
		_hud.show_red_cards(team, sim.sent_off_count(team))
	for person in _inputs.size():
		var team := _inputs[person].team
		var id := sim.person_player(team, _inputs[person].seat)
		_hud.show_player(person, id >= 0, sim.players[id].stamina if id >= 0 else 1.0,
				_inputs[person].charge)
		if id >= 0 and sim.phase == MatchSim.Phase.RESTART and sim.restart_ready \
				and sim.restart_taker == id:
			# A team that two people share does not say whose turn it is.
			var taker := _names[team] if sim.people_count(team) == 1 else _person_name(person)
			if sim.restart_type == MatchSim.Restart.PENALTY:
				hint = "%s: pick a corner and hold pass or shoot for power" % taker
			else:
				hint = "%s: pass or shoot to play the %s" % [
						taker, RESTART_NAMES[sim.restart_type].to_lower()]
			var seconds := ceili(sim.restart_seconds_left())
			if seconds <= HURRY_SECONDS:
				hint += "  ·  the computer takes it in %d" % seconds
	if sim.phase == MatchSim.Phase.FULL_TIME:
		hint = _end_hint()
	_hud.show_hint(hint)
