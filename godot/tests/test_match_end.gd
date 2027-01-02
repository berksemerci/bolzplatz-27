# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The end of a half and of a match: what is still awaited when the time is
## up, who goes on to the result and when, and what giving up costs.

const MATCH_SCENE := "res://match/match_scene.gd"
const GAMEPAD_GUID := "03000000c82d00000161000000010000"
const OWN := "canalside-otters"


## Stands in for the "Game" singleton while a match is played.
class FakeGame:
	extends Node
	var returns := true
	var results: Array[MatchResult] = []

	func returns_after_match() -> bool:
		return returns

	func finish(result: MatchResult) -> void:
		results.append(result)


## Stands in for the match a pause layer hangs in.
class FakeMatch:
	extends Node
	var sim: MatchSim


## A match in open play with so many seconds left in the half, in which only
## `active` move: everybody else is parked in a corner and frozen. The home
## team attacks to the right.
func _late_match(active: Array[int], seconds_left := 0.05) -> MatchSim:
	var sim := MatchSim.new(11)
	sim.phase = MatchSim.Phase.IN_PLAY
	sim.restart_ready = false
	sim.clock = sim.half_seconds - seconds_left
	for p in sim.players:
		p.auto_move = false
		p.frozen = not active.has(p.id)
		if p.frozen:
			var corner := 1.0 if p.team == 0 else -1.0
			p.position = Vector3(corner * (21.0 + p.id % MatchSim.TEAM_SIZE * 0.4), 0.0, 12.0)
	sim.set_human(0, true)
	sim.set_human(1, true)
	return sim


## Lets player 4 of the home team, who stands 12 m in front of the goal, kick.
func _kick(sim: MatchSim, action: PlayerCommand.Action, aim := Vector3.RIGHT) -> void:
	var p := sim.players[4]
	sim.human_player[0] = 4
	p.position = Vector3(8.0, 0.0, 1.0)
	p.heading = aim
	p.velocity = Vector3.ZERO
	sim.ball.place(p.position + aim * 0.6)
	p.command.clear()
	p.command.action = action
	p.command.aim = aim
	p.command.power = 0.3
	sim.tick()
	p.command.clear()


## Plays on until the phase is another one, and returns the seconds it took.
func _until_phase_changes(sim: MatchSim, longest := 10.0) -> float:
	var phase := sim.phase
	var ticks := 0
	while sim.phase == phase and ticks < longest * MatchSim.TICK_RATE:
		sim.tick()
		ticks += 1
	return ticks * MatchSim.DT


func _press(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


## A match scene that is not in the tree, with these people and somebody who
## waits for its result, a moment after the final whistle.
func _ended_scene(home: PackedStringArray) -> Node:
	Ui.controls.apply()
	var scene: Node = load(MATCH_SCENE).new()
	scene.setup = MatchSetup.friendly(TeamDatabase.new())
	scene.setup.set_people(0, home)
	scene.sim = scene.setup.create_sim()
	scene._game = FakeGame.new()
	for part: Node in [scene._ball_view, scene._camera, scene._hud, scene._lighting,
			scene._stadium, scene._audio, scene._game]:
		scene.add_child(part)
	var root := Control.new()
	scene._hud.add_child(root)
	scene._hud._build_scoreboard(root)
	scene._hud._build_messages(root)
	scene._hud._build_people(root)
	scene._seat_people()
	scene.sim.phase = MatchSim.Phase.FULL_TIME
	scene.sim.score[0] = 2
	scene.sim.score[1] = 1
	scene._on_event({"type": &"full_time"})
	return scene


## Lets the guard see this many seconds go by, with nothing pressed.
func _let_pass(guard: PressGuard, seconds: float, held := false) -> void:
	for frame in roundi(seconds * 60.0):
		guard.step(1.0 / 60.0, held)


func test_a_penalty_is_decided_before_the_half_ends() -> void:
	var goals := 0
	var others := 0
	var odd: Array[String] = []
	for seed_value in 60:
		var sim := MatchSim.new(900 + seed_value)
		while sim.phase != MatchSim.Phase.IN_PLAY:
			sim.tick()
		sim._start_restart(MatchSim.Restart.PENALTY, 0, sim.pitch.penalty_spot(sim.attack_dir[0]))
		sim.clock = sim.half_seconds - 0.02
		while sim.phase == MatchSim.Phase.RESTART:
			sim.tick()
		var decided := false
		var ticks := 0
		while sim.phase == MatchSim.Phase.IN_PLAY and ticks < 300:
			sim.tick()
			ticks += 1
			for event in sim.events:
				if event["type"] in [&"goal", &"catch", &"parry", &"hit", &"block"]:
					decided = true
		decided = decided or absf(sim.ball.position.x) > sim.pitch.half_length
		if not decided:
			odd.append("seed %d after %d ticks" % [900 + seed_value, ticks])
		if sim.score[0] == 1:
			goals += 1
			check(sim.phase == MatchSim.Phase.GOAL and sim.goals[-1]["minute"] == 45,
					"seed %d: a goal of the last minute" % seed_value)
			_until_phase_changes(sim)
		else:
			others += 1
		check(sim.phase == MatchSim.Phase.HALF_TIME and sim.display_minutes() == 45.0,
				"seed %d: then it is half-time, and the clock stands at 45" % seed_value)
	check(odd.is_empty(), "no penalty is whistled off in the air: %s" % [odd])
	check_between(goals, 36.0, 57.0, "as many go in as ever, of sixty")
	check(others > 0, "and some do not")


func test_a_shot_on_its_way_is_awaited() -> void:
	var sim := _late_match([4])
	_kick(sim, PlayerCommand.Action.SHOOT)
	check(sim.shots[0] == 1 and sim.phase == MatchSim.Phase.IN_PLAY, "a shot with the last kick")
	_until_phase_changes(sim)
	check(sim.score[0] == 1 and sim.phase == MatchSim.Phase.GOAL, "it goes in and counts")
	check(sim.clock == sim.half_seconds and sim.goals[0]["minute"] == 45,
			"in the last minute, with the clock where the half ends")
	check_near(_until_phase_changes(sim), MatchSim.GOAL_SECONDS, 0.05, "the scorers may cheer")
	check(sim.phase == MatchSim.Phase.HALF_TIME, "and then it is half-time, without a kick-off")

	# The same with the last kick of a match that needs a winner.
	sim = _late_match([4])
	sim.half = 2
	sim.needs_winner = true
	_kick(sim, PlayerCommand.Action.SHOOT)
	_until_phase_changes(sim)
	_until_phase_changes(sim)
	check(sim.phase == MatchSim.Phase.FULL_TIME and sim.winner() == 0,
			"a goal with the last kick wins the match without extra time")


func test_the_half_ends_as_soon_as_the_last_shot_is_decided() -> void:
	var sim := _late_match([4])
	_kick(sim, PlayerCommand.Action.SHOOT, Vector3(1.0, 0.0, 0.28).normalized())
	check(sim.shots[0] == 1, "a shot at the post or past it")
	sim.ball.velocity.z += 4.0
	var types: Array[StringName] = []
	while sim.phase == MatchSim.Phase.IN_PLAY:
		sim.tick()
		for event in sim.events:
			types.append(event["type"])
	check(sim.score[0] == 0 and absf(sim.ball.position.x) > sim.pitch.half_length,
			"it goes wide")
	check(sim.phase == MatchSim.Phase.HALF_TIME and types.has(&"half_time")
			and not types.has(&"out"), "and that is the end: no goal kick follows")

	sim = _late_match([4])
	_kick(sim, PlayerCommand.Action.SHOOT)
	while sim.clock < sim.half_seconds:
		sim.tick()
	sim.ball.velocity.x = -5.0
	sim.tick()
	check(sim.phase == MatchSim.Phase.HALF_TIME, "a shot that is sent back is over")

	sim = _late_match([4])
	_kick(sim, PlayerCommand.Action.SHOOT)
	var frames := 0
	while sim.phase == MatchSim.Phase.IN_PLAY and frames < 600:
		# As if something held it up on its way.
		sim.ball.position.x = 9.0
		sim.ball.velocity = Vector3(5.0, 0.0, 0.0)
		sim.tick()
		frames += 1
	check_near(frames * MatchSim.DT, MatchSim.LAST_SHOT_SECONDS, 0.1,
			"one that never arrives is not waited for longer than a few seconds")


func test_nothing_else_keeps_a_half_from_ending() -> void:
	var sim := _late_match([4, 5])
	sim.players[5].position = Vector3(16.0, 0.0, 1.0)
	_kick(sim, PlayerCommand.Action.PASS)
	check(sim.passes[0] == 1, "a pass with the last kick")
	check(_until_phase_changes(sim) < 0.1 and sim.phase == MatchSim.Phase.HALF_TIME,
			"is not waited for")
	sim = _late_match([4])
	_kick(sim, PlayerCommand.Action.SHOOT, Vector3.LEFT)
	check(sim.shots[0] == 0 and _until_phase_changes(sim) < 0.1
			and sim.phase == MatchSim.Phase.HALF_TIME, "nor is a ball hit up the pitch")
	# A shot a defender has brought under control and lost again is no shot.
	sim = _late_match([4], 1.0)
	_kick(sim, PlayerCommand.Action.SHOOT)
	sim.tick()
	check(sim._shot_on_its_way(), "a shot is on its way")
	sim._register_touch(sim.players[10], true)
	sim.controller = -1
	check(not sim._shot_on_its_way() and sim.ball.velocity.x > 5.0,
			"nor a shot somebody has played since")


func test_only_a_penalty_is_given_once_the_time_is_up() -> void:
	for in_the_box: bool in [false, true]:
		var sim := _late_match([4])
		_kick(sim, PlayerCommand.Action.SHOOT)
		while sim.clock < sim.half_seconds:
			sim.tick()
		check(sim.phase == MatchSim.Phase.IN_PLAY, "the shot is still on its way")
		sim._stop_for_foul(10, Vector3(18.0 if in_the_box else 5.0, 0.0, 1.0), false)
		if not in_the_box:
			check(sim.phase == MatchSim.Phase.HALF_TIME, "a free kick is not taken any more")
			continue
		check(sim.phase == MatchSim.Phase.OUT, "a penalty is")
		sim.set_human(0, false)
		for p in sim.players:
			p.frozen = false
		var types: Array[StringName] = []
		var ticks := 0
		while sim.phase != MatchSim.Phase.HALF_TIME and ticks < 60 * 60:
			sim.tick()
			ticks += 1
			for event in sim.events:
				types.append(event["type"])
		check(sim.restart_type == MatchSim.Restart.PENALTY and types.has(&"shot")
				and sim.clock == sim.half_seconds and sim.phase == MatchSim.Phase.HALF_TIME,
				"and the half ends after it")


func test_the_guard_lets_nothing_through_that_was_meant_for_the_match() -> void:
	var guard := PressGuard.new()
	check(not guard.is_closed() and not guard.refuses(), "it is open until it is started")
	guard.start()
	check(guard.refuses(), "right after the start nothing counts")
	_let_pass(guard, PressGuard.SECONDS + 0.05)
	check(not guard.is_closed() and not guard.refuses(), "after a second a press counts at once")
	guard.start()
	var through := 0
	for press in 25:
		if not guard.refuses():
			through += 1
		_let_pass(guard, 0.1, true)
		_let_pass(guard, 0.1)
	check(through == 0, "five presses a second never get through (%d did)" % through)
	_let_pass(guard, PressGuard.PAUSE_SECONDS + 0.05)
	check(not guard.refuses(), "but the first one after a pause does")
	guard.start()
	_let_pass(guard, 5.0, true)
	check(guard.is_closed(), "a button that is held down has to be let go first")
	_let_pass(guard, PressGuard.PAUSE_SECONDS + 0.05)
	check(not guard.is_closed(), "then the next press counts")
	guard.start()
	guard.step(5.0, false)
	check(guard.is_closed(), "one long frame while a scene comes up is not a second")
	var menu := PressGuard.new(PressGuard.MENU_SECONDS, PressGuard.MENU_PAUSE_SECONDS)
	menu.start()
	_let_pass(menu, 0.25)
	check(menu.refuses(), "in the menus a double click does not count twice")
	_let_pass(menu, 0.25)
	check(not menu.refuses(), "but whoever goes on clicking gets on")
	menu.start()
	_let_pass(menu, PressGuard.MENU_SECONDS + 0.05)
	check(not menu.refuses(), "and nobody waits for a second")


func test_a_press_at_the_final_whistle_does_not_leave_the_match() -> void:
	var scene := _ended_scene(["p1"])
	scene._update_hud()
	check(scene._hud._title.text == "Full time" and scene._hud._detail.text.contains("2 : 1")
			and scene._hud._hint.text == "", "the result is there at once, and nothing to press")
	scene._unhandled_input(_press(&"ui_accept"))
	check(scene._game.results.is_empty(), "a press right after the whistle counts for nothing")
	_let_pass(scene._end_guard, PressGuard.SECONDS + 0.05)
	scene._update_hud()
	check(scene._hud._hint.text == "Press Enter to go on",
			"then the screen says how to go on: %s" % scene._hud._hint.text)
	scene._unhandled_input(_press(&"ui_accept"))
	check(scene._game.results.size() == 1 and scene._game.results[0].score == [2, 1],
			"and a press does it")
	scene.free()
	var alone := _ended_scene(["p1"])
	alone._game.returns = false
	alone._update_hud()
	check(alone._hud._hint.text == "Press R for a new match",
			"where nobody waits for the result, R plays again")
	alone.free()


func test_the_way_on_is_named_after_what_the_person_holds() -> void:
	var before := Ui.controls
	Ui.controls = ControlScheme.new()
	Ui.controls.gamepad_connected(61, "Xbox Controller", GAMEPAD_GUID)
	var both := _ended_scene(["p1"])
	check(both._accept_text() == "Enter or A", "keys and a gamepad: %s" % both._accept_text())
	Ui.controls.set_keyboard("p1", ControlScheme.NO_KEYBOARD)
	check(both._accept_text() == "A", "only a gamepad: %s" % both._accept_text())
	Ui.controls.gamepad_disconnected(61)
	Ui.controls.gamepad_connected(62, "DualSense Wireless Controller")
	Ui.controls.set_gamepad("p1", 62)
	check(both._accept_text() == "Cross", "named as that gamepad names it: %s"
			% both._accept_text())
	both.free()
	var watched := _ended_scene([])
	check(watched._accept_text() == "Enter", "whoever only watches has the keyboard")
	watched.free()
	Ui.controls = before


func test_a_press_from_the_match_does_not_leave_the_result() -> void:
	var screen := ResultScreen.new()
	screen.ensure_built()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	check(screen.comes_too_soon(_press(&"ui_accept")) and screen.comes_too_soon(
			_press(&"ui_cancel")), "neither A nor B counts as the screen comes up")
	check(not screen.comes_too_soon(click), "a click does")
	_let_pass(screen._guard, PressGuard.SECONDS + 0.05)
	check(not screen.comes_too_soon(_press(&"ui_accept"))
			and not screen.comes_too_soon(_press(&"ui_cancel")), "a second later both do")
	screen.free()


func test_a_match_that_is_over_cannot_be_given_up() -> void:
	var setup := MatchSetup.friendly(TeamDatabase.new())
	setup.controls[0] = "p1"
	var called: Array[String] = []
	var around := FakeMatch.new()
	around.sim = setup.create_sim()
	var layer := PauseLayer.new(setup, Callable(), func() -> void: called.append("on"))
	around.add_child(layer)
	for casual: bool in [false, true]:
		Ui.play_match(setup, Ui.SEASON_HUB if not casual else Ui.RESULT, casual)
		around.sim.phase = MatchSim.Phase.IN_PLAY
		var menu := layer.make_menu()
		check(menu.way_out == "" and menu.forfeits == not casual, "while it is played it can be")
		menu.free()
		around.sim.phase = MatchSim.Phase.FULL_TIME
		menu = layer.make_menu()
		menu.ensure_built()
		var texts: Array[String] = []
		for button: Button in menu.buttons:
			texts.append(button.text)
		check(not "\n".join(texts).contains("Give up") and texts[-1] == PauseLayer.TO_RESULT,
				"after the final whistle the menu leads on to the result: %s" % [texts])
		var chosen := [0]
		menu.leave_chosen.connect(func() -> void: chosen[0] += 1)
		menu.leave.pressed.emit()
		check(chosen[0] == 1, "and one press is enough")
		menu.free()
		Ui.wanted_scene = ""
		layer._on_leave_chosen()
		check(called.size() == (2 if casual else 1) and Ui.given_up == null
				and Ui.wanted_scene == "", "the match keeps its result")
	var bare := PauseLayer.new(setup)
	around.add_child(bare)
	var menu := bare.make_menu()
	check(menu.way_out == PauseLayer.LEAVE_OVER, "without anybody who waits, one just leaves")
	menu.free()
	around.free()


func test_giving_up_never_makes_a_result_better() -> void:
	# The goals of the person's team and of the other one, and what it counts.
	var cases: Array[Array] = [[[0, 0], [0, 3]], [[4, 0], [0, 3]], [[0, 2], [0, 3]],
			[[0, 3], [0, 3]], [[2, 5], [0, 3]], [[0, 4], [0, 4]], [[1, 5], [1, 5]],
			[[0, 6], [0, 6]]]
	for case in cases:
		for kind: String in ["season", "career", "cup"]:
			_give_up(kind, case[0], case[1])
	SeasonSession.current = null
	CupSession.current = null


## Plays a match of a season, a career or a cup until it stands `score` and
## gives it up: it has to count as `counted`. Both have the goals of the
## person's team first.
func _give_up(kind: String, score: Array, counted: Array) -> void:
	var what := "%s, given up at %d:%d" % [kind, score[0], score[1]]
	var teams := SeasonStartScreen.teams_for_a_season(TeamDatabase.new())
	var session: RefCounted
	if kind == "cup":
		var entrants: Array[TeamData] = teams.slice(0, 4)
		var cup := CupSession.create(entrants, entrants[0].id, 3)
		cup.play(cup.own_tie(), cup.own_side(cup.own_tie()))
		session = cup
	else:
		var season := SeasonSession.new(Season.create(teams, OWN, 5)) if kind == "season" \
				else CareerSession.new(Career.create(teams, OWN, 5, "Test"))
		season.play()
		session = season
	var setup: MatchSetup = session.pending
	var side := 0 if setup.is_human(0) else 1
	var around := FakeMatch.new()
	around.sim = setup.create_sim()
	around.sim.score[side] = score[0]
	around.sim.score[1 - side] = score[1]
	for goal: int in score[0] + score[1]:
		around.sim.goals.append({"minute": goal + 1, "team": side if goal < score[0] else 1 - side,
				"player": 4 if (side if goal < score[0] else 1 - side) == 0 else 10,
				"own_goal": false})
	var layer := PauseLayer.new(setup)
	around.add_child(layer)
	var menu := layer.make_menu()
	menu.ensure_built()
	check(menu.leave.text == "Give up: lose %d:%d" % [counted[0], counted[1]],
			"%s: the button says what it costs: %s" % [what, menu.leave.text])
	menu.free()
	layer._on_leave_chosen()
	around.free()
	var result: MatchResult = session.collect()
	check(result != null and session.last_given_up and result.score[side] == counted[0]
			and result.score[1 - side] == counted[1], "%s: it counts %d:%d" % [what, counted[0],
			counted[1]])
	if result == null:
		return
	check(result.goals.size() == (counted[0] + counted[1] if score == counted
			and counted[1] > 3 else 0), "%s: and so do its goals" % what)
	check(Ui.defeat_text(result) == "%d:%d" % [counted[0], counted[1]],
			"%s: it is put into words the same way" % what)
	var hub: UiScreen
	if kind == "cup":
		hub = CupHubScreen.new()
	else:
		hub = SeasonHubScreen.new()
	hub.set(&"session", session)
	hub.ensure_built()
	hub.call(&"show_result")
	var over := hub.above() as MatchdayResultScreen
	check(over != null and over.note.contains(" %d:%d " % [counted[0], counted[1]]),
			"%s: the result says so" % what)
	hub.free()


func test_the_controls_of_a_network_match_are_those_of_this_machine() -> void:
	var offer := NetOffer.new()
	var teams := TeamDatabase.new().teams
	offer.teams = [teams[0], teams[1]]
	offer.seed_value = 3
	offer.half_seconds = 10.0
	offer.ground = GroundDatabase.new().home_of(teams[0])
	offer.machines = PackedInt32Array([0, 1])
	offer.sides = PackedInt32Array([0, 1])
	var ways := MemoryTransport.pair()
	var sessions: Array[NetSession] = [NetSession.new(ways[0], true, "test"),
			NetSession.new(ways[1], false, "test")]
	sessions[0].propose(offer)
	for frame in 100:
		for session in sessions:
			session.update()
	var guest := NetPlay.new(sessions[1], PackedStringArray(["p1"]))
	var scene := NetMatchScene.new()
	scene.play = guest
	scene.setup = guest.setup
	scene.sim = guest.sim
	var here: Array[String] = ["p1"]
	check(scene.people_here() == here, "one person sits here, whichever team he plays: %s" % [
			scene.people_here()])
	var layer := NetMatchLayer.new(sessions[1], scene._go_on)
	scene.add_child(layer)
	check(layer.players() == here, "and the pause menu has his controls: %s" % [layer.players()])
	layer.pause()
	check(layer._menu.players == here and not layer._menu.joining
			and layer._menu.way_out == "", "and no other, and nobody can join")
	layer.resume()
	sessions[1].finished = true
	layer.pause()
	check(layer._menu.way_out == PauseLayer.TO_RESULT, "after the final whistle it leads on")
	layer._on_leave_chosen()
	check(scene._wants_on and not layer._menu, "as soon as the other side has seen the end")
	var bare := NetMatchLayer.new()
	check(bare.players() == here, "a layer without a match has player 1")
	bare.free()
	for part: Node in [scene._ball_view, scene._camera, scene._hud, scene._lighting,
			scene._stadium, scene._audio]:
		part.free()
	scene.free()
