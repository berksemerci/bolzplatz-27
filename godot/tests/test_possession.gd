# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Keeping, winning and clearing the ball: the first touch, the AI player on
## the ball, the second defender, who goes for a loose ball, challenges,
## own goals after a tackle, clearances and shots past a defender.
##
## Team 0 attacks the goal at positive x and team 1 defends it. Tests that
## count do so over fixed seeds, and the number measured when a threshold was
## chosen stands next to it.

## Passes per count of what the AI does with a pass: seeds 1 to this number.
const RECEPTIONS := 12
## Kicks of each kind per count of what a pending kick does: seeds 1 to this number.
const KICKS := 8
## Tackles per count of whose goal it is: seeds 1 to this number.
const TACKLES := 6
## Seeds per end and side of the pitch in the count of clearances.
const CLEARANCE_SEEDS := 5

const KICK_EVENTS: Array[StringName] = [&"pass", &"shot", &"clearance"]
const CHALLENGE_EVENTS: Array[StringName] = [&"tackle", &"beaten", &"slide", &"slide_tackle"]


func _run(sim: MatchSim, seconds: float) -> void:
	for i in roundi(seconds * MatchSim.TICK_RATE):
		sim.tick()


## Puts the match into open play with only `active` free to move. Everybody
## else is frozen and parked behind the goal line at `park_x`: a test whose
## players may pass or clear the ball picks the end that is far from them,
## where nobody is a team-mate worth a pass or an opponent who is near. A
## frozen player who is put on the pitch by a test stands still, but plays a
## ball that comes to him.
func _open_play(sim: MatchSim, active: Array[int], park_x := -21.0) -> void:
	sim.phase = MatchSim.Phase.IN_PLAY
	sim.restart_ready = false
	sim.held_by = -1
	sim.controller = -1
	sim.pass_receiver = -1
	for p in sim.players:
		p.auto_move = false
		p.command.clear()
		p.cancel_action()
		p.velocity = Vector3.ZERO
		p.frozen = not active.has(p.id)
		if p.frozen:
			var side := 1.0 if p.team == 0 else -1.0
			p.position = Vector3(park_x + signf(park_x) * p.role * 0.4, 0.0, side * 12.0)


## From now on the test and not the AI tells `p` what to do.
func _steer(sim: MatchSim, p: PlayerSim) -> void:
	sim.set_human(p.team, true)
	sim.human_player[p.team] = p.id


## `p` stands at `at`, faces along `heading` and has the ball at his feet.
func _give_ball(sim: MatchSim, p: PlayerSim, at: Vector3, heading := Vector3.RIGHT) -> void:
	p.position = at
	p.heading = heading
	sim.ball.place(at + heading * 0.5)


## The ball rolls along the ground from `at` with `velocity`.
func _roll_ball(sim: MatchSim, at: Vector3, velocity: Vector3) -> void:
	sim.ball.place(at)
	sim.ball.velocity = velocity
	sim.ball.spin = Ball.rolling_spin(velocity)


## The pass, shot or clearance `player` struck in the last tick, or an empty
## name if he struck none.
func _kick_by(sim: MatchSim, player: int) -> StringName:
	for event in sim.events:
		if event.get("player", -1) == player and KICK_EVENTS.has(event["type"]):
			return event["type"]
	return &""


## The event of the given type from the last tick, or an empty dictionary.
func _event(sim: MatchSim, type: StringName) -> Dictionary:
	for event in sim.events:
		if event["type"] == type:
			return event
	return {}


# --- first touch ----------------------------------------------------------------

## Team 0's forward (player 4), steered by the test, jogs towards his own half
## to meet a ball that rolls at him, and wants to take it along `touch` (zero:
## the way he runs). From his first touch on he runs the way he took the ball.
## Returns whether he got to the ball ("met"), how the ball moved right after
## his first touch ("velocity"), how far it got away from him in the second
## after it ("furthest") and whether he was in control at the end of that
## second ("kept").
func _first_touch(seed_value: int, touch: Vector3) -> Dictionary:
	var sim := MatchSim.new(seed_value)
	_open_play(sim, [4])
	var p := sim.players[4]
	_steer(sim, p)
	p.position = Vector3.ZERO
	p.heading = Vector3.LEFT
	_roll_ball(sim, Vector3(-8.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0))
	p.command.move = Vector3.LEFT
	p.command.touch = touch
	var result := {"met": false, "velocity": Vector3.ZERO, "furthest": 0.0, "kept": false}
	for i in 2 * MatchSim.TICK_RATE:
		sim.tick()
		if sim.controller == p.id:
			result["met"] = true
			result["velocity"] = sim.ball.velocity
			break
	if not result["met"]:
		return result
	if touch != Vector3.ZERO:
		p.command.move = touch
	var furthest := 0.0
	for i in MatchSim.TICK_RATE:
		sim.tick()
		furthest = maxf(furthest, MatchSim.flat_distance(p.position, sim.ball.position))
	result["furthest"] = furthest
	result["kept"] = sim.controller == p.id
	return result


func test_first_touch_goes_the_way_he_runs_if_he_asks_for_nothing_else() -> void:
	for seed_value in range(1, 4):
		var result := _first_touch(seed_value, Vector3.ZERO)
		var velocity: Vector3 = result["velocity"]
		check(result["met"], "seed %d: he gets to the ball" % seed_value)
		# Measured: 3.6 to 3.7 m/s along his run.
		check(velocity.x < -1.0, "seed %d: his first touch takes the ball on the way he runs (%s)"
				% [seed_value, velocity])
		# Measured: 0.9 m.
		check(result["kept"] and result["furthest"] < 1.8,
				"seed %d: and he is in control a second later (up to %.2f m away)"
				% [seed_value, result["furthest"]])


func test_first_touch_turns_the_ball_round_if_he_wants_to_go_back() -> void:
	for seed_value in range(1, 4):
		var result := _first_touch(seed_value, Vector3.RIGHT)
		var velocity: Vector3 = result["velocity"]
		check(result["met"], "seed %d: he gets to the ball" % seed_value)
		# Measured: 2.0 to 2.1 m/s against his run.
		check(velocity.x > 0.5,
				"seed %d: his first touch sends the ball back the way he wants to go (%s)"
				% [seed_value, velocity])
		# Measured: 0.8 m.
		check(result["kept"] and result["furthest"] < 1.8,
				"seed %d: close enough that he is in control a second later (up to %.2f m away)"
				% [seed_value, result["furthest"]])


func test_first_touch_takes_the_ball_to_the_side_if_he_wants_to_go_there() -> void:
	for seed_value in range(1, 4):
		var result := _first_touch(seed_value, Vector3(0.0, 0.0, 1.0))
		var velocity: Vector3 = result["velocity"]
		check(result["met"], "seed %d: he gets to the ball" % seed_value)
		# Measured: 2.9 to 3.1 m/s to the side and 0.2 to 0.8 m/s along his run.
		check(velocity.z > 1.0 and velocity.z > 2.0 * absf(velocity.x),
				"seed %d: his first touch takes the ball to the side and not along his run (%s)"
				% [seed_value, velocity])
		# Measured: 0.9 m.
		check(result["kept"] and result["furthest"] < 1.8,
				"seed %d: close enough that he is in control a second later (up to %.2f m away)"
				% [seed_value, result["furthest"]])


# --- the AI player on the ball ----------------------------------------------------

## Team 0 is steered by the AI. A defender (player 1) passes to a forward
## (player 4) who stands 10 m ahead of him in midfield, and the forward comes
## back for the ball. No opponent is anywhere near. With `with_mate` the other
## forward is free ahead of them. Returns whether the pass was played to the
## forward ("passed"), whether he was running towards his own half when he
## got it ("ran_back"), and whether his team had the ball 1.5 s later
## ("kept"): he himself, or a team-mate he passed it to.
func _ai_meets_a_pass(seed_value: int, with_mate: bool) -> Dictionary:
	var sim := MatchSim.new(seed_value)
	var active: Array[int] = [1, 4]
	if with_mate:
		active.append(5)
	_open_play(sim, active)
	var side := 1.0 if seed_value % 2 == 0 else -1.0
	var passer := sim.players[1]
	var receiver := sim.players[4]
	receiver.position = Vector3(2.0, 0.0, 2.0 * side)
	receiver.heading = Vector3.LEFT
	if with_mate:
		sim.players[5].position = Vector3(5.0, 0.0, -5.0 * side)
	_give_ball(sim, passer, Vector3(-8.0, 0.0, -3.0 * side))
	passer.request_action(PlayerCommand.Action.PASS, 0.3, Vector3.ZERO, receiver.id)
	sim.tick()
	var result := {"passed": sim.pass_receiver == receiver.id, "ran_back": false, "kept": false}
	if not result["passed"]:
		return result
	var met := false
	for i in 4 * MatchSim.TICK_RATE:
		sim.tick()
		if sim.controller == receiver.id:
			met = true
			break
	if not met:
		return result
	result["ran_back"] = receiver.velocity.x < -1.0
	_run(sim, 1.5)
	# A pass to a team-mate that is on its way is no ball lost: wait for it.
	for i in 2 * MatchSim.TICK_RATE:
		if sim.controller >= 0 or sim.pass_receiver < 0:
			break
		sim.tick()
	result["kept"] = sim.controller >= 0 and sim.players[sim.controller].team == 0
	return result


func test_ai_player_keeps_a_pass_he_comes_back_for() -> void:
	for with_mate: bool in [false, true]:
		var passed := 0
		var ran_back := 0
		var kept := 0
		for seed_value in range(1, RECEPTIONS + 1):
			var result := _ai_meets_a_pass(seed_value, with_mate)
			passed += 1 if result["passed"] else 0
			ran_back += 1 if result["ran_back"] else 0
			kept += 1 if result["kept"] else 0
		var whom := "with a forward free ahead" if with_mate else "on his own"
		print("    %s: of %d passes he came back for %d, and his team kept %d"
				% [whom, RECEPTIONS, ran_back, kept])
		check(passed == RECEPTIONS, "%s: every pass is played to him (%d of %d)"
				% [whom, passed, RECEPTIONS])
		# Measured: 12 of 12, both ways.
		check(ran_back >= RECEPTIONS - 2,
				"%s: he runs towards his own half to meet the pass (%d of %d)"
				% [whom, ran_back, RECEPTIONS])
		# Measured: 12 of 12, both ways. Before he took the ball the way he
		# wanted to go and stayed with it: none.
		check(kept >= RECEPTIONS - 2,
				"%s: with no opponent near, his team still has the ball 1.5 s later (%d of %d)"
				% [whom, kept, RECEPTIONS])


## Team 0's forward (player 4), steered by the AI, has had the ball for a
## second ("had"), and now it lies 1.5 m from his feet, beside him or behind
## him (`offset`). If he is `pressed`, an opponent stands near him on the
## other side and a team-mate is free, so that he wants to pass at once.
## Returns after how many seconds he next played the ball ("played", -1 if he
## did not within a second) and whether that was a pass ("passed"), and for
## the time before it: how near to the ball his feet came ("nearest", 1.5 or
## more if he did not go after it) and for how many seconds a pass was pending
## ("waited"). "kept" says whether he was in control when the second was over.
func _ai_ball_away_from_his_feet(seed_value: int, offset: Vector3, pressed: bool) -> Dictionary:
	var sim := MatchSim.new(seed_value)
	_open_play(sim, [4])
	var p := sim.players[4]
	_give_ball(sim, p, Vector3(-2.0, 0.0, 1.0))
	sim.tick()
	var result := {"had": sim.controller == p.id, "nearest": INF, "waited": 0.0,
			"played": -1.0, "passed": false, "kept": false}
	if pressed:
		sim.players[10].position = p.position - offset.normalized() * 2.4
		sim.players[5].position = p.position + Vector3(6.0, 0.0, -6.0)
	sim.ball.place(p.foot_point() + offset)
	sim.control_time = 1.0
	var touch_tick := sim.last_touch_tick
	for i in MatchSim.TICK_RATE:
		sim.tick()
		if result["played"] >= 0.0:
			continue
		if sim.last_touch_tick != touch_tick:
			result["played"] = (i + 1) * MatchSim.DT
			result["passed"] = sim.last_touch_player == p.id and _kick_by(sim, p.id) == &"pass"
			continue
		result["nearest"] = minf(result["nearest"],
				MatchSim.flat_distance(p.foot_point(), sim.ball.position))
		if p.pending_action == PlayerCommand.Action.PASS:
			result["waited"] += MatchSim.DT
	result["kept"] = sim.controller == p.id
	return result


func test_ai_player_goes_after_a_ball_that_got_away_from_his_feet() -> void:
	for seed_value in range(1, 3):
		for offset: Vector3 in [Vector3(0.0, 0.0, 1.5), Vector3(-1.5, 0.0, 0.0)]:
			var result := _ai_ball_away_from_his_feet(seed_value, offset, false)
			var where := "seed %d, ball at %s" % [seed_value, offset]
			check(result["had"], "%s: he has the ball under control" % where)
			# Measured: 0.7 m. A player who runs on without it: 1.5 m or more.
			check(result["nearest"] < 1.0, "%s: he goes after it (his feet get to %.2f m from it)"
					% [where, result["nearest"]])
			# Measured: 0.3 to 0.4 s.
			check(result["played"] > 0.0, "%s: within a second he has played it again" % where)
			check(result["kept"], "%s: and he is still in control" % where)


func test_ai_player_goes_after_the_ball_while_he_waits_to_pass_it() -> void:
	for seed_value in range(1, 3):
		for offset: Vector3 in [Vector3(0.0, 0.0, 1.5), Vector3(-1.5, 0.0, 0.0)]:
			var result := _ai_ball_away_from_his_feet(seed_value, offset, true)
			var where := "seed %d, ball at %s" % [seed_value, offset]
			check(result["had"], "%s: he has the ball under control" % where)
			# Measured: 0.3 to 0.4 s.
			check(result["waited"] > 0.1,
					"%s: with an opponent near he wants to pass before he is at the ball (%.2f s)"
					% [where, result["waited"]])
			# Measured: 0.7 m. A player who stands and waits: 1.5 m.
			check(result["nearest"] < 1.0,
					"%s: and goes to the ball meanwhile (his feet get to %.2f m from it)"
					% [where, result["nearest"]])
			# Measured: 0.3 to 0.4 s.
			check(result["passed"],
					"%s: within a second he has got to the ball and passed it (%.2f s)"
					% [where, result["played"]])


# --- defending ------------------------------------------------------------------

## Team 0's forward (player 4) stands with the ball 11 m in front of team 1's
## goal, on one `side` of the pitch (1 or -1). Team 1 is steered by the AI:
## its defenders are deep, 7 and 8 m from the ball, its forwards upfield.
## After 1.5 s, or when the forward loses the ball if that happens sooner,
## returns how far from the ball the nearest outfield player of team 1 is
## ("nearest") and how much closer he has come ("came"), and of his
## team-mates the one who is closest to the line from the ball to the middle
## of the goal: how far from that line he is ("off_line") and how far from
## the ball along it ("along"; the goal is "goal" away).
func _defend_against_a_player_on_the_ball(seed_value: int, side: float) -> Dictionary:
	var sim := MatchSim.new(seed_value)
	_open_play(sim, [4, 6, 7, 8, 10, 11])
	var carrier := sim.players[4]
	_steer(sim, carrier)
	_give_ball(sim, carrier, Vector3(8.5, 0.0, 3.0 * side))
	var goal := Vector3(sim.pitch.half_length, 0.0, 0.0)
	sim.players[6].position = goal + Vector3(-1.0, 0.0, 0.0)
	sim.players[7].position = Vector3(15.0, 0.0, 6.5 * side)
	sim.players[8].position = Vector3(16.5, 0.0, -0.5 * side)
	sim.players[10].position = Vector3(-1.0, 0.0, 5.0 * side)
	sim.players[11].position = Vector3(-1.0, 0.0, -5.0 * side)
	for i in range(6, 12):
		sim.players[i].heading = Vector3.LEFT
	var start := INF
	for i in range(7, 12):
		start = minf(start, MatchSim.flat_distance(sim.players[i].position, sim.ball.position))
	sim.tick()
	var result := {"had": sim.controller == carrier.id, "nearest": INF, "came": 0.0,
			"off_line": INF, "along": 0.0, "goal": 0.0}
	for i in roundi(1.5 * MatchSim.TICK_RATE):
		sim.tick()
		if sim.controller != carrier.id:
			break
	var ball := MatchSim.flat(sim.ball.position)
	var chaser := -1
	for i in range(7, 12):
		var distance := MatchSim.flat_distance(sim.players[i].position, ball)
		if distance < result["nearest"]:
			result["nearest"] = distance
			chaser = i
	result["came"] = start - result["nearest"]
	result["goal"] = MatchSim.flat_distance(ball, goal)
	for i in range(7, 12):
		if i == chaser:
			continue
		var off_line := Kicks.distance_to_segment(sim.players[i].position, ball, goal)
		if off_line < result["off_line"]:
			result["off_line"] = off_line
			result["along"] = MatchSim.flat(sim.players[i].position - ball).dot(
					(goal - ball).normalized())
	return result


func test_second_defender_covers_behind_the_one_who_closes_down() -> void:
	for seed_value in range(1, 4):
		for side: float in [1.0, -1.0]:
			var result := _defend_against_a_player_on_the_ball(seed_value, side)
			var where := "seed %d, side %d" % [seed_value, int(side)]
			check(result["had"], "%s: the forward has the ball" % where)
			# Measured: 1.4 to 1.5 m away, from 6.9 m.
			check(result["nearest"] < 2.5 and result["came"] > 3.0,
					"%s: one defender closes him down (%.1f m away, %.1f m closer than at first)"
					% [where, result["nearest"], result["came"]])
			# Measured: 0.1 m off the line. A defender who holds his position
			# instead is 3 to 4 m off it.
			check(result["off_line"] < 1.0,
					"%s: another one stands on the line between ball and goal (%.2f m off it)"
					% [where, result["off_line"]])
			# Measured: 5 m from the ball, which is 11 m from the goal.
			check_between(result["along"], 2.0, result["goal"] - 2.0,
					"%s: between the two" % where)


## Team 0 has a human, whose player (player 4) stands still. A team-mate
## (player 5), steered by the AI, is `mate_distance` metres from the ball in
## midfield and the human's player `human_distance`. With `carried` an
## opponent stands on the ball and has it under control ("had"); otherwise it
## is loose. Runs 1.5 s and returns how much sooner than the human's player the
## team-mate could be at the ball, in seconds ("sooner"), how close he came
## to it ("closest"), who touched the loose ball first ("first_touch", -1 for
## nobody) and whether he challenged for it ("challenged").
func _team_mate_of_a_human(seed_value: int, human_distance: float, mate_distance: float,
		carried: bool) -> Dictionary:
	var sim := MatchSim.new(seed_value)
	_open_play(sim, [4, 5])
	var human := sim.players[4]
	var mate := sim.players[5]
	_steer(sim, human)
	var ball_at := Vector3(4.0, 0.0, 1.0)
	var carrier := sim.players[10]
	if carried:
		_give_ball(sim, carrier, ball_at + Vector3(0.5, 0.0, 0.0), Vector3.LEFT)
	else:
		sim.ball.place(ball_at)
	human.position = ball_at + Vector3(-human_distance, 0.0, 0.0).rotated(Vector3.UP, 0.5)
	mate.position = ball_at + Vector3(-mate_distance, 0.0, 0.0).rotated(Vector3.UP, -0.6)
	sim.tick()
	var result := {"had": sim.controller == carrier.id, "closest": INF, "first_touch": -1,
			"sooner": sim.intercept_times[human.id] - sim.intercept_times[mate.id],
			"challenged": false}
	for i in roundi(1.5 * MatchSim.TICK_RATE):
		sim.tick()
		result["closest"] = minf(result["closest"],
				MatchSim.flat_distance(mate.position, sim.ball.position))
		for event in sim.events:
			if event.get("player", -1) == mate.id and CHALLENGE_EVENTS.has(event["type"]):
				result["challenged"] = true
		if not carried and sim.last_touch_player >= 0:
			result["first_touch"] = sim.last_touch_player
			break
	return result


func test_ai_team_mate_of_a_human_goes_for_a_loose_ball_he_reaches_first() -> void:
	for seed_value in range(1, 4):
		var result := _team_mate_of_a_human(seed_value, 5.0, 3.5, false)
		# Measured: 0.2 s.
		check_between(result["sooner"], 0.05, 0.4,
				"seed %d: the team-mate can be at the loose ball a little sooner than the human"
				% seed_value)
		# Measured: he gets there after 0.9 s. A team-mate who leaves the ball
		# to the human drops back to 4.9 m from it.
		check(result["first_touch"] == 5,
				"seed %d: he goes for it and gets the first touch (player %d, he got to %.1f m)"
				% [seed_value, result["first_touch"], result["closest"]])

		result = _team_mate_of_a_human(seed_value, 3.5, 4.5, false)
		check(result["sooner"] < 0.0,
				"seed %d: now the human's player is the nearer one" % seed_value)
		# Measured: 4.5 m, where he started.
		check(result["first_touch"] == -1 and result["closest"] > 3.5,
				"seed %d: and the team-mate leaves the ball to him (%.1f m away at his closest)"
				% [seed_value, result["closest"]])


func test_ai_team_mate_leaves_an_opponent_on_the_ball_to_a_human_who_is_as_close() -> void:
	for seed_value in range(1, 4):
		var result := _team_mate_of_a_human(seed_value, 5.0, 3.5, true)
		check(result["had"], "seed %d: an opponent has the ball" % seed_value)
		# Measured: 0.2 s.
		check_between(result["sooner"], 0.05, 0.4,
				"seed %d: the team-mate is a little nearer than the human's player" % seed_value)
		# Measured: 3.5 m, where he started; he drops back to 4.9 m.
		check(result["closest"] > 3.0 and not result["challenged"],
				"seed %d: he does not close the opponent down (%.1f m away at his closest)"
				% [seed_value, result["closest"]])

		result = _team_mate_of_a_human(seed_value, 10.0, 3.5, true)
		# Measured: 0.9 s.
		check(result["sooner"] > 0.6, "seed %d: with the human's player far away" % seed_value)
		# Measured: 0.2 to 1.4 m.
		check(result["closest"] < 2.5, "seed %d: the team-mate does close him down (%.1f m)"
				% [seed_value, result["closest"]])


# --- challenges -----------------------------------------------------------------

## Team 1's forward (player 10) has asked for a kick (`action` along `aim`)
## and his foot is at the ball. Team 0's forward (player 4) has the ball under
## control `carrier_distance` metres from it, or, if that is zero, nobody has.
## Runs 0.6 s, longer than a kick stays pending. Returns what player 10 did
## first, a kick or a challenge ("first", the name of the event, empty for
## nothing), in which tick ("tick", from 1), and whether he ever struck the
## ball in a tick that began with it at the opponent's feet ("stolen").
func _kick_at_a_ball(seed_value: int, action: PlayerCommand.Action, aim: Vector3,
		carrier_distance: float) -> Dictionary:
	var sim := MatchSim.new(seed_value)
	_open_play(sim, [4, 10])
	var carrier := sim.players[4]
	var kicker := sim.players[10]
	_steer(sim, carrier)
	_steer(sim, kicker)
	sim.players[11].position = Vector3(-4.0, 0.0, 5.0)
	var result := {"had": false, "first": &"", "tick": -1, "stolen": false}
	if carrier_distance > 0.0:
		_give_ball(sim, carrier, Vector3(2.0, 0.0, 1.0))
		sim.tick()
		sim.ball.place(carrier.position + Vector3.RIGHT * carrier_distance)
		result["had"] = sim.controller == carrier.id
	else:
		carrier.position = Vector3(2.0, 0.0, 9.0)
		sim.ball.place(Vector3(2.5, 0.0, 1.0))
	kicker.position = MatchSim.flat(sim.ball.position) + Vector3(0.35, 0.0, 0.0)
	kicker.heading = Vector3.LEFT
	kicker.command.action = action
	kicker.command.aim = aim
	kicker.command.power = 0.4
	for i in roundi(0.6 * MatchSim.TICK_RATE):
		var at_his_feet := sim.controller == carrier.id and MatchSim.flat_distance(
				carrier.position, sim.ball.position) < 1.0
		sim.tick()
		var kick := _kick_by(sim, kicker.id)
		var done := kick
		for event in sim.events:
			if event.get("player", -1) == kicker.id \
					and (event["type"] == &"tackle" or event["type"] == &"beaten"):
				done = event["type"]
		if kick != &"" and at_his_feet:
			result["stolen"] = true
		if done != &"" and result["first"] == &"":
			result["first"] = done
			result["tick"] = i + 1
	return result


## The kicks the tests ask for: a pass to a team-mate, a shot at the goal and
## a kick away from it, each with the name of the event it makes.
func _kinds_of_kick() -> Array[Dictionary]:
	return [
		{"event": &"pass", "action": PlayerCommand.Action.PASS,
				"aim": Vector3(-6.85, 0.0, 4.0).normalized()},
		{"event": &"shot", "action": PlayerCommand.Action.SHOOT, "aim": Vector3.LEFT},
		{"event": &"clearance", "action": PlayerCommand.Action.SHOOT,
				"aim": Vector3(0.0, 0.0, 1.0)}]


func test_pending_kick_does_not_take_the_ball_off_an_opponents_feet() -> void:
	for kind in _kinds_of_kick():
		var challenged := 0
		var won := 0
		var stolen := 0
		for seed_value in range(1, KICKS + 1):
			var result := _kick_at_a_ball(seed_value, kind["action"], kind["aim"], 0.5)
			check(result["had"], "%s, seed %d: the opponent has the ball at his feet"
					% [kind["event"], seed_value])
			if result["first"] == &"tackle" or result["first"] == &"beaten":
				challenged += 1
			if result["first"] == &"tackle":
				won += 1
			if result["stolen"]:
				stolen += 1
		print("    %s asked for at an opponent's feet: %d of %d challenge first, %d win the ball"
				% [kind["event"], challenged, KICKS, won])
		check(challenged == KICKS,
				"%s: he has to challenge for the ball before he can play it (%d of %d)"
				% [kind["event"], challenged, KICKS])
		check(stolen == 0, "%s: he never strikes a ball that is at the opponent's feet (%d of %d)"
				% [kind["event"], stolen, KICKS])
		# Measured: 3 of 8 for each kind of kick.
		check(won >= 1 and won < KICKS,
				"%s: some challenges win the ball and some do not (%d of %d)"
				% [kind["event"], won, KICKS])


func test_pending_kick_plays_a_ball_nobody_has_at_his_feet_at_once() -> void:
	for kind in _kinds_of_kick():
		var loose := _kick_at_a_ball(1, kind["action"], kind["aim"], 0.0)
		check(loose["first"] == kind["event"] and loose["tick"] == 1,
				"%s: a loose ball is struck at once (%s in tick %d)"
				% [kind["event"], loose["first"], loose["tick"]])
		# The opponent has let the ball run 1.8 m ahead of him.
		var ahead := _kick_at_a_ball(1, kind["action"], kind["aim"], 1.8)
		check(ahead["had"], "%s: the opponent is in control of the ball" % kind["event"])
		check(ahead["first"] == kind["event"] and ahead["tick"] == 1,
				"%s: but it is not at his feet, and is struck at once too (%s in tick %d)"
				% [kind["event"], ahead["first"], ahead["tick"]])


func test_switching_to_a_team_mate_drops_the_kick_the_ai_asked_of_him() -> void:
	for seed_value in range(1, 4):
		var sim := MatchSim.new(seed_value)
		# Team 0 defends the goal at negative x. Everybody else waits behind
		# the other one.
		_open_play(sim, [2, 4], 21.0)
		_steer(sim, sim.players[4])
		sim.players[4].position = Vector3(2.0, 0.0, -4.0)
		var mate := sim.players[2]
		mate.position = Vector3(-16.5, 0.0, 3.0)
		mate.heading = Vector3.RIGHT
		# A loose ball rolls at their goal, 6 m in front of it. The AI sends
		# the defender to play it first time.
		_roll_ball(sim, Vector3(-14.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0))
		var asked := false
		for i in 2 * MatchSim.TICK_RATE:
			sim.tick()
			if mate.pending_action != PlayerCommand.Action.NONE \
					and MatchSim.flat_distance(mate.foot_point(), sim.ball.position) < 1.6:
				asked = true
				break
		check(asked, "seed %d: the AI has asked the defender for a kick as he gets to the ball"
				% seed_value)
		check(sim.last_touch_player < 0, "seed %d: which he has not struck yet" % seed_value)

		sim.switch_player(0)
		check(sim.human_player[0] == mate.id, "seed %d: the human switches to him" % seed_value)
		check(mate.pending_action == PlayerCommand.Action.NONE,
				"seed %d: what the AI asked of him is dropped" % seed_value)
		# The human runs him on at the ball and asks for nothing.
		mate.command.clear()
		mate.command.move = MatchSim.flat(sim.ball.position - mate.position).normalized()
		var kicked := false
		var controlled := false
		for i in MatchSim.TICK_RATE:
			sim.tick()
			kicked = kicked or _kick_by(sim, mate.id) != &""
			controlled = controlled or sim.controller == mate.id
		check(not kicked, "seed %d: he does not kick on his own" % seed_value)
		check(controlled, "seed %d: he brings the ball under control instead" % seed_value)
		check(sim.passes[0] == 0 and sim.shots[0] == 0, "seed %d: no pass or shot is counted"
				% seed_value)


# --- whose goal -----------------------------------------------------------------

## Team 0's forward (player 4) stands sideways in front of team 1's goal,
## `distance` metres from the goal line, with the ball at his feet, and has
## it under control. Both teams are steered by the test, and there is no
## goalkeeper.
func _attacker_in_front_of_goal(seed_value: int, distance: float) -> MatchSim:
	var sim := MatchSim.new(seed_value)
	_open_play(sim, [4, 10])
	_steer(sim, sim.players[4])
	_steer(sim, sim.players[10])
	var ball_x := sim.pitch.half_length - distance
	_give_ball(sim, sim.players[4], Vector3(ball_x, 0.0, 0.5), Vector3(0.0, 0.0, -1.0))
	sim.tick()
	return sim


## Runs the match until it stops, for up to 4 s. Returns whether a goal fell
## after `defender` won the ball with a `won` event (`tackle` or
## `slide_tackle`) and nobody touched it again ("goal"), and whether that
## goal was an own goal of his that counts for team 0 ("own").
func _goal_after_winning_the_ball(sim: MatchSim, defender: int, won: StringName) -> Dictionary:
	var result := {"goal": false, "own": false}
	var won_tick := -1
	for i in 4 * MatchSim.TICK_RATE:
		sim.tick()
		if _event(sim, won).get("player", -1) == defender:
			won_tick = sim.tick_count
		var goal := _event(sim, &"goal")
		if not goal.is_empty() and won_tick >= 0 and sim.last_touch_tick == won_tick:
			result["goal"] = true
			result["own"] = goal["own_goal"] and goal["player"] == defender \
					and goal["team"] == 0 and sim.score == [1, 0]
		if sim.phase != MatchSim.Phase.IN_PLAY:
			break
	return result


func test_ball_tackled_into_the_own_goal_is_an_own_goal() -> void:
	var goals := 0
	var own := 0
	for seed_value in range(1, TACKLES + 1):
		var sim := _attacker_in_front_of_goal(seed_value, 0.7)
		check(sim.controller == 4, "seed %d: the forward has played the ball and has it"
				% seed_value)
		# The defender stands on the far side of the ball from his goal, faces
		# it and challenges for the ball until he wins it.
		var defender := sim.players[10]
		defender.position = MatchSim.flat(sim.ball.position) + Vector3(-0.85, 0.0, 0.0)
		defender.heading = Vector3.RIGHT
		var result := _goal_after_winning_the_ball(sim, defender.id, &"tackle")
		goals += 1 if result["goal"] else 0
		own += 1 if result["own"] else 0
	# Measured: 6 of 6.
	check(goals >= TACKLES - 2, "most tackles send the ball into the goal behind it (%d of %d)"
			% [goals, TACKLES])
	check(own == goals, "each of them is an own goal of the defender who tackled (%d of %d)"
			% [own, goals])


func test_ball_slid_into_the_own_goal_is_an_own_goal() -> void:
	var goals := 0
	var own := 0
	for seed_value in range(1, TACKLES + 1):
		var sim := _attacker_in_front_of_goal(seed_value, 2.0)
		check(sim.controller == 4, "seed %d: the forward has played the ball and has it"
				% seed_value)
		# The defender slides at the ball from further out, towards his goal.
		var defender := sim.players[10]
		defender.position = MatchSim.flat(sim.ball.position) + Vector3(-2.6, 0.0, 0.0)
		defender.heading = Vector3.RIGHT
		defender.command.action = PlayerCommand.Action.TACKLE
		defender.command.aim = Vector3.RIGHT
		var result := _goal_after_winning_the_ball(sim, defender.id, &"slide_tackle")
		goals += 1 if result["goal"] else 0
		own += 1 if result["own"] else 0
	# Measured: 6 of 6.
	check(goals >= TACKLES - 2, "most slides send the ball into the goal behind it (%d of %d)"
			% [goals, TACKLES])
	check(own == goals, "each of them is an own goal of the defender who slid (%d of %d)"
			% [own, goals])


# --- AI clearance and shot --------------------------------------------------------

## A loose ball rolls slowly at a goal, 4 m in front of it and up to 1.2 m to
## one `side` (1 or -1) of its middle: team 1's goal if `end` is 1, team 0's
## if it is -1. A defender of that team is 2 m from the ball and an opponent
## comes running from further out; the AI steers both. The defender's only
## team-mate on the pitch is marked. Returns the defender's first kick
## ("kick", empty if there was none), and for the three seconds after it, or
## until somebody else touches the ball: whether it crossed a touchline
## ("out") and how far up the pitch from the goal line it got ("far").
func _clearance(seed_value: int, end: float, side: float) -> Dictionary:
	var sim := MatchSim.new(seed_value)
	var defender := sim.players[7 if end > 0.0 else 1]
	var attacker := sim.players[4 if end > 0.0 else 10]
	var mate := sim.players[10 if end > 0.0 else 4]
	var marker := sim.players[5 if end > 0.0 else 11]
	_open_play(sim, [defender.id, attacker.id], -end * 21.0)
	var goal := Vector3(end * sim.pitch.half_length, 0.0, 0.0)
	defender.position = goal + Vector3(-end * 2.5, 0.0, side * 2.0)
	defender.heading = Vector3(-end, 0.0, 0.0)
	attacker.position = goal + Vector3(-end * 9.0, 0.0, -side * 0.5)
	attacker.heading = Vector3(end, 0.0, 0.0)
	mate.position = goal + Vector3(-end * 14.0, 0.0, -side * 5.0)
	marker.position = mate.position + Vector3(0.0, 0.0, side * 0.8)
	# Where the ball is and how fast it rolls differs a little from seed to seed.
	var across := 0.3 + 0.3 * (seed_value % 4)
	_roll_ball(sim, goal + Vector3(-end * 4.0, 0.0, side * across),
			Vector3(end * (0.5 + 0.25 * (seed_value % 5)), 0.0, 0.0))
	var result := {"kick": &"", "out": false, "far": 0.0}
	var kicked := false
	for i in 3 * MatchSim.TICK_RATE:
		sim.tick()
		result["kick"] = _kick_by(sim, defender.id)
		if result["kick"] != &"":
			kicked = true
			break
	if not kicked:
		return result
	var kick_tick := sim.last_touch_tick
	for i in 3 * MatchSim.TICK_RATE:
		sim.tick()
		if sim.last_touch_tick != kick_tick:
			break
		result["far"] = absf(sim.ball.position.x - goal.x)
		if _event(sim, &"out").get("restart", -1) == MatchSim.Restart.KICK_IN:
			result["out"] = true
		if sim.phase != MatchSim.Phase.IN_PLAY:
			break
	return result


func test_ai_clearance_without_a_free_team_mate_stays_in_play() -> void:
	var trials := 0
	var cleared := 0
	var out := 0
	var long := 0
	for end: float in [1.0, -1.0]:
		for side: float in [1.0, -1.0]:
			for seed_value in range(1, CLEARANCE_SEEDS + 1):
				var result := _clearance(seed_value, end, side)
				trials += 1
				if result["kick"] != &"clearance":
					continue
				cleared += 1
				out += 1 if result["out"] else 0
				long += 1 if result["far"] > 15.0 else 0
	print("    of %d loose balls %d are cleared: %d cross a touchline, %d get 15 m up the pitch"
			% [trials, cleared, out, long])
	# Measured: 20 of 20.
	check(cleared >= trials - 2, "with no team-mate free the defender clears the ball (%d of %d)"
			% [cleared, trials])
	# Measured: none; the ball comes to rest 1.5 m inside the touchline.
	check(out * 5 <= cleared, "few clearances cross a touchline within three seconds (%d of %d)"
			% [out, cleared])
	# Measured: 20 of 20, 33 m from the goal line.
	check(long * 5 >= cleared * 4, "and most get the ball far up the pitch (%d of %d)"
			% [long, cleared])


## Team 0's forward (player 4), steered by the AI, has the ball 8 m in front
## of team 1's goal, at its middle. The goalkeeper stands `keeper_z` metres
## to one side of the middle of his goal. For each entry of `blocked` (1 or
## -1 for the corner at positive or negative z) a defender stands on the line
## from the ball to that corner, three quarters of the way to it. Nobody but
## the forward moves. Returns whether he shot within 0.8 s ("shot") and where
## on the goal line he aimed, as metres from the middle of the goal ("aimed").
func _ai_shot(seed_value: int, keeper_z: float, blocked: Array[float]) -> Dictionary:
	var sim := MatchSim.new(seed_value)
	_open_play(sim, [4])
	var forward := sim.players[4]
	var goal_x := sim.pitch.half_length
	_give_ball(sim, forward, Vector3(goal_x - 8.5, 0.0, 0.0))
	var keeper := sim.keeper_of(1)
	keeper.position = Vector3(goal_x - 0.8, 0.0, keeper_z)
	keeper.heading = Vector3.LEFT
	var ball := MatchSim.flat(sim.ball.position)
	for i in blocked.size():
		var corner := Vector3(goal_x, 0.0, blocked[i] * (sim.pitch.goal_half_width - 0.6))
		var defender := sim.players[7 + i]
		defender.position = ball.lerp(corner, 0.75)
		defender.heading = Vector3.LEFT
	var result := {"shot": false, "aimed": 0.0}
	for i in roundi(0.8 * MatchSim.TICK_RATE):
		sim.tick()
		if _kick_by(sim, forward.id) == &"shot":
			# The way he asked to shoot. Where the ball goes differs from shot
			# to shot.
			var aim := forward.pending_aim
			var ahead := goal_x - sim.ball.position.x
			result["shot"] = true
			if aim.x > 0.01:
				result["aimed"] = sim.ball.position.z + aim.z / aim.x * ahead
			break
	return result


func test_ai_forward_shoots_at_the_corner_no_defender_stands_in_front_of() -> void:
	var inside := Pitch.new().goal_half_width
	for seed_value in range(1, 4):
		# The goalkeeper leaves one corner open: the one at `open`.
		for open: float in [1.0, -1.0]:
			var where := "seed %d, goalkeeper at %.1f" % [seed_value, -0.5 * open]
			var free := _ai_shot(seed_value, -0.5 * open, [])
			check(free["shot"], "%s: the forward shoots" % where)
			# Measured: 1.4 m from the middle of the goal.
			check_between(free["aimed"] * open, 0.7, inside,
					"%s: at the corner the goalkeeper has left open" % where)

			var one := _ai_shot(seed_value, -0.5 * open, [open])
			check(one["shot"], "%s: with a defender in front of that corner he still shoots"
					% where)
			# Measured: 1.4 m from the middle of the goal, on the other side.
			check_between(one["aimed"] * -open, 0.7, inside, "%s: but at the other corner" % where)

			var both := _ai_shot(seed_value, -0.5 * open, [open, -open])
			check(not both["shot"], "%s: with a defender in front of each corner he does not shoot"
					% where)
