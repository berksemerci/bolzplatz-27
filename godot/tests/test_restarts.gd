# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## A restart waits for the person whose turn it is, but not for ever.

const MATCH_SCENE := "res://match/match_scene.gd"


## Plays on until the restart is ready.
func _wait_until_ready(sim: MatchSim) -> void:
	var ticks := 0
	while not (sim.phase == MatchSim.Phase.RESTART and sim.restart_ready) and ticks < 1200:
		sim.tick()
		ticks += 1


## The seconds until a restart that is ready has been taken, or INF if it is
## still waiting after a minute.
func _seconds_until_taken(sim: MatchSim) -> float:
	for ticks in 60 * MatchSim.TICK_RATE:
		if sim.phase != MatchSim.Phase.RESTART:
			return ticks * MatchSim.DT
		sim.tick()
	return INF


## A match scene with these people that is not in the tree: its simulation,
## its people and what the screen says are there, the pitch is not.
func _scene(home: PackedStringArray, away: PackedStringArray) -> Node:
	Ui.controls.apply()
	var scene: Node = load(MATCH_SCENE).new()
	scene.setup = MatchSetup.friendly(TeamDatabase.new())
	scene.setup.seed_value = 4
	scene.setup.set_people(0, home)
	scene.setup.set_people(1, away)
	_furnish(scene)
	return scene


func _furnish(scene: Node) -> void:
	scene.sim = scene.setup.create_sim()
	for part: Node in [scene._ball_view, scene._camera, scene._hud, scene._lighting,
			scene._stadium, scene._audio]:
		scene.add_child(part)
	var root := Control.new()
	scene._hud.add_child(root)
	scene._hud._build_scoreboard(root)
	scene._hud._build_messages(root)
	scene._hud._build_people(root)
	scene._seat_people()


func test_a_restart_nobody_takes_is_taken_by_the_computer() -> void:
	var spots := {
		MatchSim.Restart.KICK_OFF: Vector3.ZERO,
		MatchSim.Restart.KICK_IN: Vector3(4.0, 0.0, 10.0),
		MatchSim.Restart.CORNER: Vector3(19.85, 0.0, 9.85),
		MatchSim.Restart.FREE_KICK: Vector3(9.0, 0.0, 2.0),
		MatchSim.Restart.PENALTY: Vector3(14.0, 0.0, 0.0),
	}
	for type: MatchSim.Restart in spots:
		var sim := MatchSim.new(21)
		sim.set_human(0, true)
		sim._start_restart(type, 0, spots[type])
		var what: String = MatchSim.Restart.keys()[type]
		check(sim.seat_of(sim.restart_taker) == 0, "%s: it is the person's turn" % what)
		_wait_until_ready(sim)
		check_near(sim.restart_seconds_left(), MatchSim.RESTART_PATIENCE, 0.1,
				"%s: he has all his time when it is ready" % what)
		check_near(_seconds_until_taken(sim), MatchSim.RESTART_PATIENCE, 0.1,
				"%s: then it is taken for him" % what)


func test_a_person_who_kicks_in_time_takes_his_own_restart() -> void:
	var sim := MatchSim.new(21)
	sim.set_human(0, true)
	_wait_until_ready(sim)
	for ticks in roundi((MatchSim.RESTART_PATIENCE - 0.5) * MatchSim.TICK_RATE):
		sim.tick()
	check(sim.phase == MatchSim.Phase.RESTART, "half a second before the end it is still his")
	var taker := sim.players[sim.restart_taker]
	taker.command.action = PlayerCommand.Action.PASS
	taker.command.power = 0.5
	taker.command.aim = Vector3(-1.0, 0.0, 0.0)
	sim.tick()
	check(sim.phase == MatchSim.Phase.IN_PLAY and sim.last_touch_player == taker.id
			and sim.ball.velocity.x < 0.0, "and goes where he plays it")
	# Even in the very tick in which his time runs out.
	var waiting := MatchSim.new(21)
	waiting.set_human(0, true)
	while waiting.phase == MatchSim.Phase.RESTART:
		waiting.tick()
	check(waiting.ball.velocity.x > 0.0 or absf(waiting.ball.velocity.z) > 1.0,
			"the computer would play it another way")
	sim = MatchSim.new(21)
	sim.set_human(0, true)
	while sim.tick_count < waiting.tick_count - 1:
		sim.tick()
	taker = sim.players[sim.restart_taker]
	taker.command.action = PlayerCommand.Action.PASS
	taker.command.power = 0.5
	taker.command.aim = Vector3(-1.0, 0.0, 0.0)
	sim.tick()
	check(sim.phase == MatchSim.Phase.IN_PLAY and sim.ball.velocity.x < 0.0
			and sim.ball.velocity.distance_to(waiting.ball.velocity) > 1.0,
			"his own kick counts in the last moment too")
	# The computer does not hurry up because a person has the other team.
	sim = MatchSim.new(21)
	sim.set_human(1, true)
	_wait_until_ready(sim)
	check(_seconds_until_taken(sim) < 1.0, "a restart of the computer is taken as ever")


func test_a_penalty_of_a_shootout_does_not_wait_for_ever_either() -> void:
	var sim := MatchSim.new(8)
	sim.half_seconds = 1.0
	sim.extra_half_seconds = 0.0
	sim.needs_winner = true
	sim.set_human(0, true)
	sim.set_human(1, true)
	var ticks := 0
	var longest := 0.0
	while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 60 * 1200:
		sim.tick()
		ticks += 1
		if sim.phase == MatchSim.Phase.RESTART and sim.restart_ready:
			longest = maxf(longest, sim.phase_time - sim.restart_ready_time)
	check(sim.shootout and sim.winner() >= 0, "two people who do nothing get to the end of it")
	check(longest <= MatchSim.RESTART_PATIENCE + 0.05,
			"and nothing waited longer than it may (%.2f s)" % longest)


func test_a_network_match_ends_when_the_other_side_does_nothing() -> void:
	var offer := NetOffer.new()
	var teams := TeamDatabase.new().teams
	offer.teams = [teams[0], teams[1]]
	offer.seed_value = 3
	offer.half_seconds = 10.0
	offer.ground = GroundDatabase.new().home_of(teams[0])
	offer.machines = PackedInt32Array([0, 1])
	offer.sides = PackedInt32Array([1, 0])
	var ways := MemoryTransport.pair()
	var host := NetSession.new(ways[0], true, "test")
	var guest := NetSession.new(ways[1], false, "test")
	host.propose(offer)
	for frame in 100:
		host.update()
		guest.update()
	host.set_ready(true)
	guest.set_ready(true)
	for frame in 100:
		host.update()
		guest.update()
	var here := NetPlay.new(host, PackedStringArray(["p1"]))
	var there := NetPlay.new(guest, PackedStringArray(["p1"]))
	var frames := 0
	while not (host.finished and guest.finished) and frames < 60 * 300:
		here.update(PackedInt32Array([HumanInput.NEUTRAL]))
		there.update(PackedInt32Array([HumanInput.NEUTRAL]))
		while here.can_step():
			here.step()
		while there.can_step():
			there.step()
		frames += 1
	check(here.sim.phase == MatchSim.Phase.FULL_TIME, "the match reaches the final whistle")
	check(host.end == NetSession.End.NONE and guest.end == NetSession.End.NONE
			and NetChecksum.of(here.sim) == NetChecksum.of(there.sim)
			and here.sim.tick_count == there.sim.tick_count, "and it is the same match at both ends")


func test_the_screen_counts_the_last_seconds_down() -> void:
	var scene := _scene(["p1"], [])
	_wait_until_ready(scene.sim)
	scene._update_hud()
	check(scene._hud._hint.text.ends_with("pass or shoot to play the kick-off"),
			"at first it says what to do: %s" % scene._hud._hint.text)
	for ticks in roundi((MatchSim.RESTART_PATIENCE - 3.5) * MatchSim.TICK_RATE):
		scene.sim.tick()
	scene._update_hud()
	check(scene._hud._hint.text.ends_with("the computer takes it in 4"),
			"and towards the end how long there is: %s" % scene._hud._hint.text)
	scene.free()
