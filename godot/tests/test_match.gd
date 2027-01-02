# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase


func _run(sim: MatchSim, seconds: float) -> void:
	for i in roundi(seconds * MatchSim.TICK_RATE):
		sim.tick()


## A match in open play in which only `active` moves: everybody else is
## parked in a corner and frozen.
func _quiet_match(active: Array[int]) -> MatchSim:
	var sim := MatchSim.new(11)
	sim.set_human(0, true)
	sim.phase = MatchSim.Phase.IN_PLAY
	sim.restart_ready = false
	for p in sim.players:
		p.auto_move = false
		p.frozen = not active.has(p.id)
		if p.frozen:
			var corner := 1.0 if p.team == 0 else -1.0
			p.position = Vector3(corner * (21.0 + p.id % MatchSim.TEAM_SIZE * 0.4), 0.0, 12.0)
	return sim


func _give_ball(sim: MatchSim, p: PlayerSim, at: Vector3, heading: Vector3) -> void:
	sim.human_player[p.team] = p.id
	p.position = at
	p.heading = heading
	p.velocity = Vector3.ZERO
	sim.ball.place(at + heading * 0.6)


func test_match_starts_with_a_kick_off() -> void:
	var sim := MatchSim.new(1)
	check(sim.phase == MatchSim.Phase.RESTART, "a new match waits for the kick-off")
	check(sim.restart_type == MatchSim.Restart.KICK_OFF, "the first restart is a kick-off")
	check_near(sim.ball.position.x, 0.0, 1e-4, "the ball is on the centre spot")
	for p in sim.players:
		check(p.position.x * sim.attack_dir[p.team] < 0.0, "player %d starts in his own half" % p.id)
	_run(sim, 6.0)
	check(sim.phase == MatchSim.Phase.IN_PLAY, "the AI has kicked off after six seconds")
	check(sim.passes[0] >= 1, "the kick-off was a pass")


## In the first half a minute of play, how far up the pitch the fifth man of
## team 0 is on average from the middle between its defenders and its forwards.
func _fifth_man(kind: Formation.Kind) -> float:
	var sum := 0.0
	var ticks := 0
	for seed_value in [3, 4]:
		var sim := MatchSim.new(seed_value)
		sim.set_formation(0, kind)
		for i in 30 * MatchSim.TICK_RATE:
			sim.tick()
			if sim.phase != MatchSim.Phase.IN_PLAY:
				continue
			var middle := (sim.players[1].position + sim.players[2].position
					+ sim.players[4].position + sim.players[5].position) / 4.0
			sum += (sim.players[Formation.FIFTH].position - middle).x * sim.attack_dir[0]
			ticks += 1
	return sum / maxi(ticks, 1)


func test_the_formation_says_where_the_fifth_man_plays() -> void:
	var midfielder := _fifth_man(Formation.Kind.TWO_ONE_TWO)
	var defender := _fifth_man(Formation.Kind.THREE_TWO)
	var forward := _fifth_man(Formation.Kind.TWO_THREE)
	print("    the fifth man plays %.1f m from the middle," % midfielder
			+ " as a defender %.1f m, as a forward %.1f m" % [defender, forward])
	check(absf(midfielder) < 2.5, "a midfielder plays between defence and attack")
	check(defender < midfielder - 1.5, "a third defender well behind him")
	check(forward > midfielder + 1.5, "and a third forward well in front of him")


func test_goal_counts_and_the_other_team_kicks_off() -> void:
	var sim := _quiet_match([])
	sim.last_touch_team = 0
	sim.ball.position = Vector3(20.6, 0.3, 0.4)
	sim.ball.velocity = Vector3.ZERO
	sim.tick()
	check(sim.score[0] == 1 and sim.score[1] == 0, "team 0 scores in the goal it attacks")
	check(sim.phase == MatchSim.Phase.GOAL, "the match pauses for the goal")
	_run(sim, MatchSim.GOAL_SECONDS + 0.1)
	check(sim.phase == MatchSim.Phase.RESTART and sim.restart_type == MatchSim.Restart.KICK_OFF,
			"a kick-off follows")
	check(sim.restart_team == 1, "the team that conceded kicks off")
	check(MatchSim.flat_distance(sim.ball.position, Vector3.ZERO) < 0.01, "ball on the centre spot")
	var resumed := false
	for i in 14 * MatchSim.TICK_RATE:
		sim.tick()
		resumed = resumed or sim.phase == MatchSim.Phase.IN_PLAY
	check(resumed, "play goes on after the kick-off")


func test_ball_over_the_touchline_gives_a_kick_in() -> void:
	var sim := _quiet_match([])
	sim.last_touch_team = 0
	sim.ball.position = Vector3(5.0, Ball.RADIUS, 10.3)
	sim.tick()
	check(sim.phase == MatchSim.Phase.OUT, "the ball is out")
	_run(sim, MatchSim.OUT_SECONDS + 0.1)
	check(sim.phase == MatchSim.Phase.RESTART and sim.restart_type == MatchSim.Restart.KICK_IN,
			"a kick-in follows")
	check(sim.restart_team == 1, "for the team that did not touch the ball last")
	check_near(sim.ball.position.z, 10.0, 1e-4, "the ball lies on the touchline")
	check_near(sim.ball.position.x, 5.0, 1e-4, "where it went out")


func test_ball_over_the_goal_line_gives_corner_or_goal_kick() -> void:
	var corner := _quiet_match([])
	corner.last_touch_team = 1
	corner.ball.position = Vector3(20.4, Ball.RADIUS, 6.0)
	corner.tick()
	_run(corner, MatchSim.OUT_SECONDS + 0.1)
	check(corner.restart_type == MatchSim.Restart.CORNER and corner.restart_team == 0,
			"off a defender: corner for the attackers")
	check(corner.ball.position.z > 9.0 and corner.ball.position.x > 19.0, "ball in the corner")

	var goal_kick := _quiet_match([])
	goal_kick.last_touch_team = 0
	goal_kick.ball.position = Vector3(20.4, Ball.RADIUS, 6.0)
	goal_kick.tick()
	_run(goal_kick, MatchSim.OUT_SECONDS + 0.1)
	check(goal_kick.restart_type == MatchSim.Restart.GOAL_KICK and goal_kick.restart_team == 1,
			"off an attacker: goal kick for the defenders")
	check(goal_kick.restart_taker == goal_kick.keeper_of(1).id, "the goalkeeper takes it")


func test_dribbling_keeps_the_ball_close() -> void:
	var sim := _quiet_match([4])
	var p := sim.players[4]
	_give_ball(sim, p, Vector3(-15.0, 0.0, 0.0), Vector3.RIGHT)
	var furthest := 0.0
	p.command.move = Vector3(1.0, 0.0, 0.0)
	for i in 240:
		sim.tick()
		furthest = maxf(furthest, MatchSim.flat_distance(p.position, sim.ball.position))
	check(p.position.x > -15.0 + 12.0, "he has run with the ball (to x = %.1f)" % p.position.x)
	check(furthest < 1.8, "jogging: the ball never gets further than 1.8 m away (%.2f)" % furthest)
	check(sim.controller == p.id, "he is still in control")

	furthest = 0.0
	p.command.move = Vector3(0.0, 0.0, 1.0)
	for i in 90:
		sim.tick()
		furthest = maxf(furthest, MatchSim.flat_distance(p.position, sim.ball.position))
	check(furthest < 2.2, "turning: the ball stays within 2.2 m (%.2f)" % furthest)
	check(sim.controller == p.id and sim.ball.velocity.z > 1.0, "the ball goes the new way")

	p.command.move = Vector3.ZERO
	_run(sim, 2.0)
	check(sim.ball.velocity.length() < 0.2, "standing still, the ball stops")
	check(MatchSim.flat_distance(p.position, sim.ball.position) < 1.0, "at his feet")


func test_sprinting_with_the_ball_is_possible_but_looser() -> void:
	var sim := _quiet_match([4])
	var p := sim.players[4]
	_give_ball(sim, p, Vector3(-18.0, 0.0, 0.0), Vector3.RIGHT)
	p.command.move = Vector3(1.0, 0.0, 0.0)
	p.command.sprint = true
	var furthest := 0.0
	for i in 240:
		sim.tick()
		furthest = maxf(furthest, MatchSim.flat_distance(p.position, sim.ball.position))
	check(furthest < 3.0, "sprinting: the ball stays within 3 m (%.2f)" % furthest)
	check(sim.controller == p.id, "he is still in control after a 4 s sprint")


func test_pass_reaches_the_team_mate() -> void:
	var sim := _quiet_match([4])
	var p := sim.players[4]
	var mate := sim.players[5]
	mate.position = Vector3(6.0, 0.0, 4.0)
	_give_ball(sim, p, Vector3(-6.0, 0.0, 0.0), Vector3.RIGHT)
	p.command.aim = (mate.position - p.position).normalized()
	p.command.action = PlayerCommand.Action.PASS
	p.command.power = 0.3
	sim.tick()
	check(sim.pass_receiver == mate.id, "the pass is meant for the team-mate in that direction")
	check(sim.human_player[0] == mate.id, "the human gets the receiver")
	var closest := INF
	var arrival_speed := -1.0
	for i in 240:
		sim.tick()
		var distance := MatchSim.flat_distance(sim.ball.position, mate.position)
		closest = minf(closest, distance)
		if arrival_speed < 0.0 and distance < 1.5:
			arrival_speed = sim.ball.velocity.length()
	check(closest < 1.0, "the ball comes within a metre of him (%.2f)" % closest)
	check_between(arrival_speed, 2.5, 8.5, "at a speed he can control")
	check(sim.controller == mate.id, "he brings it under control")


func test_shot_at_an_empty_goal_scores() -> void:
	var sim := _quiet_match([4])
	var p := sim.players[4]
	_give_ball(sim, p, Vector3(8.0, 0.0, 1.0), Vector3.RIGHT)
	p.command.aim = Vector3.RIGHT
	p.command.action = PlayerCommand.Action.SHOOT
	p.command.power = 0.5
	_run(sim, 2.0)
	check(sim.shots[0] == 1, "a shot was taken")
	check(sim.score[0] == 1, "and it went in")


func test_keeper_stops_a_shot_straight_at_him() -> void:
	var sim := _quiet_match([6])
	var keeper := sim.keeper_of(1)
	keeper.position = Vector3(19.4, 0.0, 0.0)
	sim.last_touch_team = 0
	sim.ball.position = Vector3(8.0, 0.4, 0.0)
	sim.ball.velocity = Vector3(16.0, 2.0, 0.0)
	_run(sim, 1.5)
	check(sim.score[0] == 0, "no goal")
	check(sim.saves[1] == 1, "the goalkeeper made a save")


func test_ai_teams_play_a_whole_match() -> void:
	var sim := MatchSim.new(7)
	sim.half_seconds = 60.0
	var limit_x := sim.pitch.half_length + sim.pitch.run_off + 0.5
	var limit_z := sim.pitch.half_width + sim.pitch.run_off + 0.5
	var counts := {}
	var broken := false
	var started := Time.get_ticks_usec()
	var ticks := 0
	while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 40000:
		sim.tick()
		ticks += 1
		for event in sim.events:
			counts[event["type"]] = counts.get(event["type"], 0) + 1
		# A ball that has gone out may fly over the fence. One in play is inside it.
		var b := sim.ball.position
		var outside := absf(b.x) > limit_x or absf(b.z) > limit_z
		if is_nan(b.x) or is_nan(b.y) or is_nan(b.z) \
				or (outside and sim.phase == MatchSim.Phase.IN_PLAY):
			broken = true
			break
	var per_tick := (Time.get_ticks_usec() - started) / 1000.0 / maxi(ticks, 1)
	print("    %d ticks, %.3f ms per tick, score %d:%d, shots %s, passes %s, saves %s"
			% [ticks, per_tick, sim.score[0], sim.score[1], sim.shots, sim.passes, sim.saves])
	print("    events: %s" % [counts])
	check(not broken, "the ball stays inside the cage and its position stays a number")
	check(sim.phase == MatchSim.Phase.FULL_TIME, "the match reaches full time")
	check(sim.half == 2, "after two halves")
	check(sim.passes[0] + sim.passes[1] > 20, "the teams pass the ball")
	check(sim.shots[0] + sim.shots[1] >= 2, "the teams shoot")
	check(per_tick < 4.0, "a tick takes less than a quarter of its 16.7 ms budget")


func test_same_seed_gives_the_same_match() -> void:
	var first := MatchSim.new(3)
	var second := MatchSim.new(3)
	_run(first, 30.0)
	_run(second, 30.0)
	check(first.ball.position == second.ball.position, "same ball position after 30 s")
	check(first.score == second.score and first.passes == second.passes, "same score and passes")
	for i in first.players.size():
		check(first.players[i].position == second.players[i].position,
				"same position of player %d" % i)


func test_defender_challenges_the_player_on_the_ball() -> void:
	var sim := _quiet_match([4, 10])
	var carrier := sim.players[4]
	var defender := sim.players[10]
	_give_ball(sim, carrier, Vector3(-4.0, 0.0, 0.0), Vector3.RIGHT)
	carrier.command.move = Vector3(1.0, 0.0, 0.0)
	defender.position = Vector3(6.0, 0.0, 0.0)
	_run(sim, 4.0)
	check(sim.challenges[1] >= 1, "the defender challenges for the ball")
	check(sim.tackles[1] <= sim.challenges[1], "not more balls won than challenges made")


func test_pass_without_a_direction_finds_a_team_mate() -> void:
	var sim := MatchSim.new(4)
	sim.set_human(0, true)
	var taker := sim.players[sim.restart_taker]
	check(sim.human_player[0] == taker.id, "the human takes the kick-off")
	_run(sim, 2.0)
	check(sim.restart_ready, "the kick-off is ready after two seconds")
	check(sim.phase == MatchSim.Phase.RESTART, "and waits for the human")
	taker.command.action = PlayerCommand.Action.PASS
	taker.command.power = 0.2
	sim.tick()
	check(sim.phase == MatchSim.Phase.IN_PLAY, "the pass starts play")
	check(sim.pass_receiver >= 0 and sim.players[sim.pass_receiver].team == 0,
			"it goes to a team-mate although nobody stands ahead")
	check(sim.human_player[0] == sim.pass_receiver, "and the human follows the ball")
