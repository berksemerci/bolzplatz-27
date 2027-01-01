# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Extra time and the penalty shoot-out of a match that may not end level.


## A match with halves so short that nothing is likely to happen in them.
func _short_match(seed_value: int, needs_winner: bool) -> MatchSim:
	var sim := MatchSim.new(seed_value)
	sim.half_seconds = 2.0
	sim.extra_half_seconds = 1.0
	sim.needs_winner = needs_winner
	return sim


## Plays on until `done` says so, and returns the events of all ticks.
func _play_until(sim: MatchSim, done: Callable, max_ticks := 60000) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	var ticks := 0
	while ticks < max_ticks and not done.call():
		sim.tick()
		ticks += 1
		for event in sim.events:
			var copy := event.duplicate()
			copy["half"] = sim.half
			seen.append(copy)
	return seen


func _types(events: Array[Dictionary]) -> Array[StringName]:
	var types: Array[StringName] = []
	for event in events:
		types.append(event["type"])
	return types


func test_a_level_match_ends_level_if_nobody_has_to_win() -> void:
	var sim := _short_match(3, false)
	var events := _play_until(sim, func() -> bool: return sim.phase == MatchSim.Phase.FULL_TIME)
	check(sim.phase == MatchSim.Phase.FULL_TIME and sim.half == 2, "it is over after two halves")
	check(sim.score[0] == sim.score[1], "it is level (pick another seed if not)")
	check(sim.winner() == -1, "and nobody has won")
	check(not _types(events).has(&"extra_time") and not sim.shootout, "there was no extra time")


func test_a_cup_match_that_is_not_level_ends_after_two_halves() -> void:
	var sim := _short_match(3, true)
	sim.score = [0, 1]
	_play_until(sim, func() -> bool: return sim.phase == MatchSim.Phase.FULL_TIME)
	check(sim.phase == MatchSim.Phase.FULL_TIME and sim.half == 2, "it is over after two halves")
	check(sim.winner() == 1, "the team that leads has won")


func test_a_level_cup_match_goes_to_extra_time() -> void:
	var sim := _short_match(3, true)
	var first_dir := sim.attack_dir[0]
	var events := _play_until(sim, func() -> bool: return sim.half == 3)
	check(sim.half == 3, "a third period starts")
	check(_types(events).has(&"extra_time"), "extra time is announced")
	check(not _types(events).has(&"full_time"), "the final whistle has not gone")
	check(sim.attack_dir[0] == first_dir, "the teams play the way they started")
	check(sim.restart_type == MatchSim.Restart.KICK_OFF and sim.restart_team == 0,
			"the team that kicked off the match kicks off extra time")
	check_between(sim.display_minutes(), 90.0, 105.0, "the clock shows the first half of extra time")

	events = _play_until(sim, func() -> bool: return sim.half == 4)
	check(_types(events).has(&"half_time"), "extra time has a half-time")
	check(sim.attack_dir[0] == -first_dir and sim.restart_team == 1,
			"the teams change ends and the other team kicks off")
	check_between(sim.display_minutes(), 105.0, 120.0, "the clock shows the second half")


func test_a_goal_in_extra_time_decides_the_match() -> void:
	var sim := _short_match(3, true)
	_play_until(sim, func() -> bool: return sim.half == 3 and sim.phase == MatchSim.Phase.IN_PLAY)
	# Put the ball into the goal team 0 attacks.
	sim.ball.place(Vector3(sim.attack_dir[0] * (sim.pitch.half_length + 0.6), 0.3, 0.0))
	sim.tick()
	check(sim.score[0] == 1, "the goal counts")
	check(sim.goals.size() == 1 and sim.goals[0]["minute"] > 90 and sim.goals[0]["minute"] <= 105,
			"in a minute of extra time (%d)" % (sim.goals[0]["minute"] if sim.goals.size() > 0 else -1))
	var events := _play_until(sim, func() -> bool: return sim.phase == MatchSim.Phase.FULL_TIME)
	check(sim.half == 4, "both halves of extra time are played")
	check(not sim.shootout and not _types(events).has(&"shootout"), "there is no shoot-out")
	check(sim.winner() == 0, "the scorer's team has won")


func test_level_extra_time_is_followed_by_a_shootout() -> void:
	var sim := _short_match(3, true)
	var before := _play_until(sim, func() -> bool: return sim.shootout)
	check(sim.shootout and sim.half == 5, "the shoot-out starts after extra time")
	check(_types(before).has(&"shootout"), "it is announced")
	var shots_before: Array[int] = sim.shots.duplicate()
	var saves_before: Array[int] = sim.saves.duplicate()
	var score_before: Array[int] = sim.score.duplicate()

	var far_away := true
	var kicks: Array[Dictionary] = []
	var ticks := 0
	while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 60000:
		var waiting := sim.phase == MatchSim.Phase.RESTART and sim.restart_ready
		sim.tick()
		ticks += 1
		if waiting and sim.phase == MatchSim.Phase.IN_PLAY:
			# The penalty has just been struck: where is everybody?
			var keeper := sim.keeper_of(1 - sim.restart_team)
			for p in sim.players:
				if p.id != sim.restart_taker and p != keeper and not p.sent_off \
						and absf(p.position.x) > 5.0:
					far_away = false
			check_near(sim.ball.position.x, sim.pitch.penalty_spot(1.0).x, 1.0,
					"every penalty is taken at the same goal")
		for event in sim.events:
			if event["type"] == &"shootout_kick":
				kicks.append(event.duplicate())
	check(sim.phase == MatchSim.Phase.FULL_TIME, "the shoot-out comes to an end")
	check(far_away, "everybody but the taker and the goalkeeper stays at the halfway line")
	check(sim.winner() >= 0, "and has a winner")
	check(sim.score == score_before, "the score of the match stays level")
	check(sim.shots == shots_before and sim.saves == saves_before,
			"the penalties are not counted as shots and saves of the match")
	check(kicks.size() == sim.shootout_taken[0] + sim.shootout_taken[1],
			"every penalty was announced")
	check(absi(sim.shootout_taken[0] - sim.shootout_taken[1]) <= 1, "the teams took turns")
	var scored := [0, 0]
	var takers := [{}, {}]
	for i in kicks.size():
		var kick := kicks[i]
		var team: int = kick["team"]
		if i > 0:
			check(team != kicks[i - 1]["team"], "penalty %d is the other team's" % (i + 1))
		check(sim.players[kick["player"]].team == team, "the taker plays for that team")
		if takers[team].size() < MatchSim.TEAM_SIZE:
			check(not takers[team].has(kick["player"]), "nobody takes a second one before all had one")
		takers[team][kick["player"]] = true
		if kick["scored"]:
			scored[team] += 1
	check(scored[0] == sim.shootout_score[0] and scored[1] == sim.shootout_score[1],
			"the goals add up (%s)" % [sim.shootout_score])
	check(sim.shootout_score[sim.winner()] > sim.shootout_score[1 - sim.winner()],
			"the winner scored more penalties")
	print("    shoot-out %d:%d after %d and %d penalties" % [sim.shootout_score[0],
			sim.shootout_score[1], sim.shootout_taken[0], sim.shootout_taken[1]])


func test_the_best_shot_takes_the_first_penalty() -> void:
	var sim := _short_match(4, true)
	sim.players[2].attributes.shooting = 0.95
	sim.players[10].attributes.shooting = 0.95
	var events := _play_until(sim, func() -> bool:
		return sim.shootout_taken[0] + sim.shootout_taken[1] >= 2)
	var first := {}
	for event in events:
		if event["type"] == &"shootout_kick" and not first.has(event["team"]):
			first[event["team"]] = event["player"]
	check(first.get(0, -1) == 2 and first.get(1, -1) == 10,
			"each team's best shot goes first (%s)" % [first])


func test_extra_time_can_be_left_out() -> void:
	var sim := _short_match(3, true)
	sim.extra_half_seconds = 0.0
	var events := _play_until(sim, func() -> bool: return sim.shootout)
	check(sim.shootout, "the shoot-out follows the second half")
	check(not _types(events).has(&"extra_time"), "without extra time")
	for event in events:
		check(event["half"] <= 2 or event["type"] != &"restart" or sim.shootout,
				"no period is played in between")


var _shootout_sim: MatchSim


## Whether the shoot-out is over with these penalties scored and taken.
func _decided(score: Array[int], taken: Array[int]) -> bool:
	_shootout_sim.shootout_score = score
	_shootout_sim.shootout_taken = taken
	_shootout_sim._after_shootout_kick()
	return _shootout_sim.phase == MatchSim.Phase.FULL_TIME


func test_the_shootout_ends_as_soon_as_it_is_decided() -> void:
	_shootout_sim = _short_match(1, true)
	_play_until(_shootout_sim, func() -> bool: return _shootout_sim.shootout)
	check(_decided([3, 0], [3, 3]), "three up with two to go: over")
	check(not _decided([2, 0], [3, 3]), "two up with two to go: not over")
	check(_decided([3, 1], [4, 4]), "two up with one to go: over")
	check(not _decided([3, 2], [4, 4]), "one up with one to go: not over")
	check(not _decided([4, 3], [5, 4]), "the second team still has its fifth penalty")
	check(_decided([4, 2], [5, 4]), "but not if it cannot catch up with it")
	check(not _decided([5, 5], [5, 5]), "level after five each: sudden death")
	check(not _decided([6, 5], [6, 5]), "the other team answers in sudden death")
	check(_decided([6, 5], [6, 6]), "and loses if it misses")
	check(not _decided([6, 6], [6, 6]), "or it goes on")
