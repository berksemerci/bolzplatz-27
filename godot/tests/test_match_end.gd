# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The end of a half and of a match: what is still awaited when the time is
## up.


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
			p.position = Vector3(corner * (21.0 + p.id % 5 * 0.4), 0.0, 12.0)
	sim.set_human(0, true)
	sim.set_human(1, true)
	return sim


## Lets player 3 of the home team, who stands 12 m in front of the goal, kick.
func _kick(sim: MatchSim, action: PlayerCommand.Action, aim := Vector3.RIGHT) -> void:
	var p := sim.players[3]
	sim.human_player[0] = 3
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
	var sim := _late_match([3])
	_kick(sim, PlayerCommand.Action.SHOOT)
	check(sim.shots[0] == 1 and sim.phase == MatchSim.Phase.IN_PLAY, "a shot with the last kick")
	_until_phase_changes(sim)
	check(sim.score[0] == 1 and sim.phase == MatchSim.Phase.GOAL, "it goes in and counts")
	check(sim.clock == sim.half_seconds and sim.goals[0]["minute"] == 45,
			"in the last minute, with the clock where the half ends")
	check_near(_until_phase_changes(sim), MatchSim.GOAL_SECONDS, 0.05, "the scorers may cheer")
	check(sim.phase == MatchSim.Phase.HALF_TIME, "and then it is half-time, without a kick-off")

	# The same with the last kick of a match that needs a winner.
	sim = _late_match([3])
	sim.half = 2
	sim.needs_winner = true
	_kick(sim, PlayerCommand.Action.SHOOT)
	_until_phase_changes(sim)
	_until_phase_changes(sim)
	check(sim.phase == MatchSim.Phase.FULL_TIME and sim.winner() == 0,
			"a goal with the last kick wins the match without extra time")


func test_the_half_ends_as_soon_as_the_last_shot_is_decided() -> void:
	var sim := _late_match([3])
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

	sim = _late_match([3])
	_kick(sim, PlayerCommand.Action.SHOOT)
	while sim.clock < sim.half_seconds:
		sim.tick()
	sim.ball.velocity.x = -5.0
	sim.tick()
	check(sim.phase == MatchSim.Phase.HALF_TIME, "a shot that is sent back is over")

	sim = _late_match([3])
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
	var sim := _late_match([3, 4])
	sim.players[4].position = Vector3(16.0, 0.0, 1.0)
	_kick(sim, PlayerCommand.Action.PASS)
	check(sim.passes[0] == 1, "a pass with the last kick")
	check(_until_phase_changes(sim) < 0.1 and sim.phase == MatchSim.Phase.HALF_TIME,
			"is not waited for")
	sim = _late_match([3])
	_kick(sim, PlayerCommand.Action.SHOOT, Vector3.LEFT)
	check(sim.shots[0] == 0 and _until_phase_changes(sim) < 0.1
			and sim.phase == MatchSim.Phase.HALF_TIME, "nor is a ball hit up the pitch")
	# A shot a defender has brought under control and lost again is no shot.
	sim = _late_match([3], 1.0)
	_kick(sim, PlayerCommand.Action.SHOOT)
	sim.tick()
	check(sim._shot_on_its_way(), "a shot is on its way")
	sim._register_touch(sim.players[8], true)
	sim.controller = -1
	check(not sim._shot_on_its_way() and sim.ball.velocity.x > 5.0,
			"nor a shot somebody has played since")


func test_only_a_penalty_is_given_once_the_time_is_up() -> void:
	for in_the_box: bool in [false, true]:
		var sim := _late_match([3])
		_kick(sim, PlayerCommand.Action.SHOOT)
		while sim.clock < sim.half_seconds:
			sim.tick()
		check(sim.phase == MatchSim.Phase.IN_PLAY, "the shot is still on its way")
		sim._stop_for_foul(8, Vector3(18.0 if in_the_box else 5.0, 0.0, 1.0), false)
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
	var layer := NetMatchLayer.new(sessions[1])
	scene.add_child(layer)
	check(layer.players() == here, "and the pause menu has his controls: %s" % [layer.players()])
	layer.pause()
	check(layer._menu.players == here and not layer._menu.joining, "and no other, and nobody can join")
	var bare := NetMatchLayer.new()
	check(bare.players() == here, "a layer without a match has player 1")
	bare.free()
	for part: Node in [scene._ball_view, scene._camera, scene._hud, scene._lighting,
			scene._stadium, scene._audio]:
		part.free()
	scene.free()
