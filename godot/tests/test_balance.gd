# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The balance of a match: how far shots stray, what the goalkeeper stops,
## whose goal it is, and when the AI shoots and when it clears.
##
## Everything happens in front of the goal at positive x, which team 0
## attacks and team 1 defends. Tests that count do so over fixed seeds, and
## the number measured when a threshold was chosen stands next to it.

## Shots per measurement of how far shots stray.
const SPREAD_SHOTS := 200
## Shots per count of what the goalkeeper does with them: seeds 1 to this number.
const SHOTS_AT_GOAL := 40
## Matches per count of what the AI does: seeds 1 to this number.
const AI_MATCHES := 12


func _run(sim: MatchSim, seconds: float) -> void:
	for i in roundi(seconds * MatchSim.TICK_RATE):
		sim.tick()


## Puts the match into open play with only `active` free to move. Everybody
## else is frozen and parked behind the goal line at negative x, where he is
## neither a team-mate to pass to nor an opponent who is near. A frozen
## player who is put on the pitch by a test stands still, but plays a ball
## that comes to him.
func _open_play(sim: MatchSim, active: Array[int]) -> void:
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
			p.position = Vector3(-21.0 - p.role * 0.4, 0.0, side * 12.0)


## From now on the test and not the AI tells `p` what to do.
func _steer(sim: MatchSim, p: PlayerSim) -> void:
	sim.set_human(p.team, true)
	sim.human_player[p.team] = p.id


## `p` stands at `at` with the ball at his feet and faces the goal.
func _give_ball(sim: MatchSim, p: PlayerSim, at: Vector3) -> void:
	p.position = at
	p.heading = Vector3.RIGHT
	sim.ball.place(at + Vector3.RIGHT * 0.5)


## Team 0's forward (player 4) shoots from `from`, and the test then sends
## the ball through `target` at `speed`. Where a shot goes is partly chance:
## this way the match knows who struck the ball and when, and the test knows
## where it goes. Returns false if he did not get his shot away.
func _strike(sim: MatchSim, from: Vector3, target: Vector3, speed: float) -> bool:
	var forward := sim.players[4]
	_steer(sim, forward)
	_give_ball(sim, forward, from)
	forward.command.action = PlayerCommand.Action.SHOOT
	forward.command.aim = Vector3.RIGHT
	forward.command.power = 0.5
	sim.tick()
	if sim.shots[0] != 1 or sim.last_touch_player != forward.id:
		return false
	sim.ball.velocity = Kicks.velocity_through(sim.ball.position, target, speed)
	sim.ball.spin = Vector3.ZERO
	return true


## Runs the match for `seconds` and returns the events of each type that
## happened, the last one of each.
func _collect(sim: MatchSim, seconds: float) -> Dictionary:
	var seen := {}
	for i in roundi(seconds * MatchSim.TICK_RATE):
		sim.tick()
		for event in sim.events:
			seen[event["type"]] = event
	return seen


## True if `seen` holds a goal for team 0 that belongs to `player`.
func _is_goal_of(seen: Dictionary, player: int, own_goal: bool) -> bool:
	var goal: Dictionary = seen.get(&"goal", {})
	return goal.get("team", -1) == 0 and goal.get("player", -1) == player \
			and goal.get("own_goal", not own_goal) == own_goal


# --- pressure -------------------------------------------------------------------

func test_pressure_comes_from_the_nearest_opponent_on_his_feet() -> void:
	var sim := MatchSim.new(11)
	_open_play(sim, [])
	var p := sim.players[4]
	var opponent := sim.players[10]
	var far := MatchSim.PRESSURE_DISTANCE
	p.position = Vector3(5.0, 0.0, 0.0)
	check_near(sim.pressure_on(p), 0.0, 1e-5, "nobody near: no pressure")
	sim.players[5].position = p.position + Vector3(0.0, 0.0, 0.7)
	check_near(sim.pressure_on(p), 0.0, 1e-5, "a team-mate at his side does not hurry him")
	opponent.position = p.position + Vector3(far + 0.3, 0.0, 0.0)
	check_near(sim.pressure_on(p), 0.0, 1e-5, "nor does an opponent who is too far away")

	var previous := 0.0
	for step in range(1, 6):
		var distance := lerpf(far, 1.0, step / 6.0)
		# From which side he comes makes no difference.
		opponent.position = p.position + Vector3(distance, 0.0, 0.0).rotated(Vector3.UP, step * 1.1)
		var pressure := sim.pressure_on(p)
		check(pressure > previous + 0.01 and pressure < 1.0,
				"an opponent %.2f m away hurries him more than one further off (%.2f after %.2f)"
				% [distance, pressure, previous])
		previous = pressure
	opponent.position = p.position + Vector3(0.0, 0.0, -0.95)
	check_near(sim.pressure_on(p), 1.0, 1e-5, "within a metre the pressure is complete")
	opponent.position = p.position + Vector3(0.0, 0.0, -0.65)
	check_near(sim.pressure_on(p), 1.0, 1e-5, "and does not grow beyond that")

	opponent.position = p.position + Vector3(far - 0.2, 0.0, 0.0)
	var from_one := sim.pressure_on(p)
	sim.players[6].position = p.position + Vector3(-0.9, 0.0, 0.0)
	check_near(sim.pressure_on(p), 1.0, 1e-5, "the nearest opponent counts, the goalkeeper too")
	sim.players[6].position = p.position + Vector3(far + 2.0, 0.0, 0.0)
	check_near(sim.pressure_on(p), from_one, 1e-5, "not how many there are")

	opponent.position = p.position + Vector3(0.9, 0.0, 0.0)
	opponent.knock_down()
	check_near(sim.pressure_on(p), 0.0, 1e-5, "an opponent on the ground does not hurry him")
	opponent.down_time = 0.0
	check_near(sim.pressure_on(p), 1.0, 1e-5, "back on his feet he does")
	opponent.sent_off = true
	check_near(sim.pressure_on(p), 0.0, 1e-5, "an opponent who was sent off does not")


# --- shots ----------------------------------------------------------------------

## How far shots stray: the standard deviation, in metres along the goal
## line, of SPREAD_SHOTS shots that player 4 takes from the same spot, 12 m
## in front of the middle of the goal, straight at it and with the same
## `power`. `shooting` is his attribute. If he is `marked`, an opponent
## stands right behind him.
##
## The seed is always the same, so that two measurements differ in nothing
## but what the test changed.
func _shot_spread(power: float, shooting: float, marked: bool) -> float:
	var sim := MatchSim.new(11)
	_open_play(sim, [4])
	var shooter := sim.players[4]
	_steer(sim, shooter)
	shooter.attributes.shooting = shooting
	var at := Vector3(sim.pitch.half_length - 12.0, 0.0, 0.0)
	if marked:
		sim.players[10].position = at + Vector3(-0.8, 0.0, 0.0)
	var struck := 0
	var sum := 0.0
	var sum_of_squares := 0.0
	for i in SPREAD_SHOTS:
		# The same shot again.
		sim.phase = MatchSim.Phase.IN_PLAY
		shooter.touch_lock = 0.0
		_give_ball(sim, shooter, at)
		shooter.command.action = PlayerCommand.Action.SHOOT
		shooter.command.aim = Vector3.RIGHT
		shooter.command.power = power
		sim.tick()
		if sim.shots[0] == struck:
			continue
		struck += 1
		# Where the ball crosses the goal line if it goes on as it set off.
		var ball := sim.ball
		var across := ball.position.z + ball.velocity.z / ball.velocity.x \
				* (sim.pitch.half_length - ball.position.x)
		sum += across
		sum_of_squares += across * across
	check(struck == SPREAD_SHOTS, "every shot is struck (%d of %d)" % [struck, SPREAD_SHOTS])
	if struck == 0:
		return 0.0
	var mean := sum / struck
	return sqrt(maxf(0.0, sum_of_squares / struck - mean * mean))


func test_hard_shot_strays_further_than_a_soft_one() -> void:
	var soft := _shot_spread(0.2, 0.6, false)
	var hard := _shot_spread(0.9, 0.6, false)
	print("    shots from 12 m stray %.2f m if they are soft and %.2f m if they are hard"
			% [soft, hard])
	check(soft > 0.1, "even a soft shot does not always go where he aims (%.2f m)" % soft)
	# Measured: 0.60 m and 1.27 m.
	check(hard > soft * 1.4,
			"a hard shot strays clearly further (%.2f m against %.2f m)" % [hard, soft])


func test_shot_under_pressure_strays_further() -> void:
	var free := _shot_spread(0.6, 0.6, false)
	var marked := _shot_spread(0.6, 0.6, true)
	print("    shots from 12 m stray %.2f m if he is free and %.2f m if he is marked"
			% [free, marked])
	# Measured: 0.98 m and 1.49 m.
	check(marked > free * 1.15,
			"with an opponent at his back a shot strays further (%.2f m against %.2f m)"
			% [marked, free])


func test_poor_shooter_strays_further_than_a_good_one() -> void:
	var good := _shot_spread(0.6, 0.9, false)
	var poor := _shot_spread(0.6, 0.2, false)
	print("    shots from 12 m stray %.2f m from a good shooter and %.2f m from a poor one"
			% [good, poor])
	# Measured: 0.74 m and 1.32 m.
	check(poor > good * 1.25,
			"a poor shooter's shots stray further (%.2f m against %.2f m)" % [poor, good])


# --- goalkeeper -----------------------------------------------------------------

## SHOTS_AT_GOAL shots, one per seed, struck from 8 m out at `speed` to cross
## the goal line `across` metres from the middle of the goal, knee-high. Team
## 1's goalkeeper, steered by the AI, waits a metre off his line. Returns how
## many of them went in.
func _goals_past_keeper(across: float, speed: float) -> int:
	var struck := 0
	var goals := 0
	for seed_value in range(1, SHOTS_AT_GOAL + 1):
		var sim := MatchSim.new(seed_value)
		_open_play(sim, [4, 6])
		var keeper := sim.keeper_of(1)
		keeper.position = Vector3(sim.pitch.half_length - 1.0, 0.0, 0.0)
		keeper.heading = Vector3.LEFT
		var from := Vector3(sim.pitch.half_length - 8.5, 0.0, 0.0)
		if not _strike(sim, from, Vector3(sim.pitch.half_length, 0.5, across), speed):
			continue
		struck += 1
		for i in MatchSim.TICK_RATE:
			sim.tick()
			if sim.phase != MatchSim.Phase.IN_PLAY or sim.held_by >= 0:
				break
		goals += sim.score[0]
	check(struck == SHOTS_AT_GOAL, "every shot is struck (%d of %d)" % [struck, SHOTS_AT_GOAL])
	return goals


func test_goalkeeper_is_beaten_at_the_post_rather_than_where_he_stands() -> void:
	var post := Pitch.new().goal_half_width - 0.3
	var straight := _goals_past_keeper(0.0, 26.0)
	var hard := _goals_past_keeper(post, 26.0)
	var soft := _goals_past_keeper(post, 15.0)
	print("    of %d shots each from 8 m go in: %d hard at the goalkeeper, %d hard at the post, "
			% [SHOTS_AT_GOAL, straight, hard] + "%d soft at the post" % soft)
	# Measured: none.
	check(straight <= 1, "a hard shot straight at the goalkeeper does not beat him (%d of %d did)"
			% [straight, SHOTS_AT_GOAL])
	# Measured: all 40. He has no time to get there.
	check(hard >= straight + 8,
			"the same shot at the post beats him far more often (%d against %d)" % [hard, straight])
	# Measured: 2.
	check(soft + 6 <= hard,
			"a soft shot at the post beats him less often than a hard one (%d against %d)"
			% [soft, hard])


## SHOTS_AT_GOAL hard shots, one per seed, that pass team 1's goalkeeper
## `beside` metres from where he stands, knee-high. He does not move. Returns
## how many of them he fails to get a hand on.
func _shots_missed_by_keeper(beside: float) -> int:
	var struck := 0
	var missed := 0
	for seed_value in range(1, SHOTS_AT_GOAL + 1):
		var sim := MatchSim.new(seed_value)
		_open_play(sim, [4])
		var keeper := sim.keeper_of(1)
		keeper.position = Vector3(sim.pitch.half_length - 0.5, 0.0, beside)
		keeper.heading = Vector3.LEFT
		if not _strike(sim, Vector3(11.0, 0.0, 0.0), Vector3(keeper.position.x, 0.5, 0.0), 26.0):
			continue
		struck += 1
		if _collect(sim, 0.5).has(&"keeper_beaten"):
			missed += 1
	check(struck == SHOTS_AT_GOAL, "every shot is struck (%d of %d)" % [struck, SHOTS_AT_GOAL])
	return missed


func test_goalkeeper_misses_more_often_the_further_he_has_to_stretch() -> void:
	var near := _shots_missed_by_keeper(MatchSim.KEEPER_REACH * 0.2)
	var far := _shots_missed_by_keeper(MatchSim.KEEPER_REACH * 0.85)
	print("    of %d hard shots each the goalkeeper misses %d close to him and %d at full stretch"
			% [SHOTS_AT_GOAL, near, far])
	# Measured: none.
	check(near <= 2,
			"a hard shot that passes close to him does not get past his hands (%d of %d did)"
			% [near, SHOTS_AT_GOAL])
	# Measured: 15.
	check(far >= near + 6,
			"one he has to stretch for gets past his hands far more often (%d against %d)"
			% [far, near])


## SHOTS_AT_GOAL shots, one per seed, that player 4 takes with the same power
## at the same corner of the goal from straight in front of it, `distance`
## metres out. Team 1's goalkeeper is steered by the AI. Returns how many
## went in.
func _goals_from(distance: float) -> int:
	var goals := 0
	for seed_value in range(1, SHOTS_AT_GOAL + 1):
		var sim := MatchSim.new(seed_value)
		_open_play(sim, [4, 6])
		var shooter := sim.players[4]
		_steer(sim, shooter)
		var keeper := sim.keeper_of(1)
		keeper.position = Vector3(sim.pitch.half_length - 1.0, 0.0, 0.0)
		keeper.heading = Vector3.LEFT
		_give_ball(sim, shooter, Vector3(sim.pitch.half_length - distance, 0.0, 0.0))
		var corner := Vector3(sim.pitch.half_length, 0.0, sim.pitch.goal_half_width - 0.6)
		shooter.command.action = PlayerCommand.Action.SHOOT
		shooter.command.aim = MatchSim.flat(corner - sim.ball.position).normalized()
		shooter.command.power = 0.6
		for i in roundi(1.5 * MatchSim.TICK_RATE):
			sim.tick()
			if sim.phase != MatchSim.Phase.IN_PLAY or sim.held_by >= 0:
				break
		goals += sim.score[0]
	return goals


func test_shots_from_close_in_score_more_often() -> void:
	var close := _goals_from(7.0)
	var far := _goals_from(14.0)
	print("    of %d shots at the corner %d go in from 7 m and %d from 14 m"
			% [SHOTS_AT_GOAL, close, far])
	# Measured: 26 and none.
	check(close >= far + 6,
			"the same shot scores clearly more often from 7 m than from 14 m (%d against %d)"
			% [close, far])


# --- whose goal -----------------------------------------------------------------

func test_goal_off_a_defender_belongs_to_the_shooter() -> void:
	var sim := MatchSim.new(11)
	_open_play(sim, [4])
	# The defender stands half a metre in front of his line, and the shot
	# clips his shoulder on its way past.
	var defender := sim.players[7]
	defender.position = Vector3(sim.pitch.half_length - 0.5, 0.0, 0.28)
	defender.heading = Vector3.LEFT
	var struck := _strike(sim, Vector3(12.0, 0.0, 0.0), Vector3(defender.position.x, 1.1, 0.0), 20.0)
	check(struck, "the forward gets his shot away")
	var seen := _collect(sim, 1.0)
	check(seen.get(&"block", {}).get("player", -1) == defender.id, "the shot hits the defender")
	check(sim.last_touch_team == 1, "who is the last to touch it")
	check(seen.has(&"goal"), "and goes in off him")
	check(_is_goal_of(seen, 4, false), "the goal is the forward's and no own goal")
	check(sim.score == [1, 0], "and counts for his team")


func test_goal_off_the_goalkeeper_belongs_to_the_shooter() -> void:
	var seeds := 10
	var off_keeper := 0
	var credited := 0
	for seed_value in range(1, seeds + 1):
		var sim := MatchSim.new(seed_value)
		_open_play(sim, [4])
		# The goalkeeper stands still on his line, and the shot passes him
		# where he can only just reach it. If he gets a hand on it, it goes
		# in all the same.
		var keeper := sim.keeper_of(1)
		keeper.position = Vector3(sim.pitch.half_length - 0.3, 0.0, MatchSim.KEEPER_REACH - 0.06)
		keeper.heading = Vector3.LEFT
		if not _strike(sim, Vector3(12.0, 0.0, 0.0), Vector3(keeper.position.x, 0.6, 0.0), 26.0):
			continue
		var seen := _collect(sim, 0.6)
		if not seen.has(&"parry") or not seen.has(&"goal"):
			continue
		off_keeper += 1
		if _is_goal_of(seen, 4, false) and sim.score == [1, 0]:
			credited += 1
	# Measured: 7 of 10. In the other 3 he did not get a hand on it.
	check(off_keeper >= 3, "some shots go in off the goalkeeper's hands (%d of %d)"
			% [off_keeper, seeds])
	check(credited == off_keeper,
			"each of them is the forward's goal, no own goal, and counts for his team (%d of %d)"
			% [credited, off_keeper])


func test_ball_played_into_the_own_goal_is_an_own_goal() -> void:
	var sim := MatchSim.new(11)
	_open_play(sim, [4, 7])
	var defender := sim.players[7]
	_steer(sim, defender)
	# A forward has had a shot before, so that there is an attacker the goal
	# could wrongly go to.
	var struck := _strike(sim, Vector3(8.0, 0.0, 0.0), Vector3(sim.pitch.half_length, 0.5, 0.0), 20.0)
	check(struck, "the forward gets a shot away")
	# Then the ball is at a defender's feet, and he turns it into his own goal.
	_give_ball(sim, defender, Vector3(sim.pitch.half_length - 4.0, 0.0, 0.5))
	defender.command.action = PlayerCommand.Action.SHOOT
	defender.command.aim = Vector3.RIGHT
	defender.command.power = 0.3
	var seen := _collect(sim, 1.0)
	check(sim.last_touch_player == defender.id, "the defender plays the ball")
	check(seen.has(&"goal"), "into his own goal")
	check(_is_goal_of(seen, defender.id, true), "that is an own goal, and his")
	check(sim.score == [1, 0], "and it counts for the other team")


# --- AI -------------------------------------------------------------------------

## Team 0's forward, steered by the AI, has the ball `distance` metres in
## front of the goal. Nobody is near him, a team-mate is free on the wing and
## the goalkeeper is in his goal. Returns true if he shoots within `seconds`.
func _ai_forward_shoots(seed_value: int, distance: float, seconds: float) -> bool:
	var sim := MatchSim.new(seed_value)
	# Whether he fancies a shot from far out depends on the tick in which he
	# gets the ball, so that differs from match to match.
	sim.tick_count = seed_value * 7
	_open_play(sim, [4, 6])
	var keeper := sim.keeper_of(1)
	keeper.position = Vector3(sim.pitch.half_length - 1.0, 0.0, 0.0)
	keeper.heading = Vector3.LEFT
	sim.players[5].position = Vector3(12.0, 0.0, -7.0)
	_give_ball(sim, sim.players[4], Vector3(sim.pitch.half_length - distance, 0.0, 0.0))
	for i in roundi(seconds * MatchSim.TICK_RATE):
		sim.tick()
		for event in sim.events:
			if event["type"] == &"shot" and event["player"] == 4:
				return true
	return false


func test_ai_forward_shoots_at_once_from_close_in_only() -> void:
	var close := 0
	var far := 0
	for seed_value in range(1, AI_MATCHES + 1):
		if _ai_forward_shoots(seed_value, 8.0, 0.6):
			close += 1
		if _ai_forward_shoots(seed_value, 13.0, 0.6):
			far += 1
	print("    of %d forwards %d shoot within 0.6 s from 8 m and %d from 13 m"
			% [AI_MATCHES, close, far])
	# Measured: 12 of 12.
	check(close >= AI_MATCHES - 1,
			"8 m in front of the goal he shoots almost at once (%d of %d)" % [close, AI_MATCHES])
	# Measured: none.
	check(far <= 2, "from 13 m, with time and a free team-mate, he does not (%d of %d)"
			% [far, AI_MATCHES])


## A loose ball rolls slowly at team 1's goal, 5 m in front of it. One of its
## defenders is two metres away and an opponent comes running from further
## out; the AI steers both. With `mate_at` another defender stands free at
## that spot. Returns the defender's first kick ("kick", empty if there was
## none, and "receiver"), whether he brought the ball under control before
## it ("controlled"), and how far from the goal the ball was at the start and
## a second after the kick ("before" and "after").
func _loose_ball_at_goal(seed_value: int, mate_at := Vector3.ZERO) -> Dictionary:
	var sim := MatchSim.new(seed_value)
	_open_play(sim, [4, 7])
	var defender := sim.players[7]
	var goal := Vector3(sim.pitch.half_length, 0.0, 0.0)
	defender.position = goal + Vector3(-3.0, 0.0, 2.0)
	defender.heading = Vector3.LEFT
	sim.players[4].position = goal + Vector3(-9.5, 0.0, 0.0)
	if mate_at != Vector3.ZERO:
		sim.players[10].position = mate_at
	sim.ball.place(goal + Vector3(-5.0, 0.0, 0.5))
	sim.ball.velocity = Vector3(1.5, 0.0, 0.0)
	sim.ball.spin = Ball.rolling_spin(sim.ball.velocity)
	var result := {"kick": &"", "receiver": -1, "controlled": false,
			"before": MatchSim.flat_distance(sim.ball.position, goal), "after": 0.0}
	var kicked := false
	for i in 3 * MatchSim.TICK_RATE:
		sim.tick()
		if sim.controller == defender.id:
			result["controlled"] = true
		for event in sim.events:
			var type: StringName = event["type"]
			if event.get("player", -1) == defender.id \
					and (type == &"clearance" or type == &"shot" or type == &"pass"):
				result["kick"] = type
				result["receiver"] = event.get("receiver", -1)
				kicked = true
		if kicked:
			break
	if kicked:
		_run(sim, 1.0)
		result["after"] = MatchSim.flat_distance(sim.ball.position, goal)
	return result


func test_ai_defender_clears_a_loose_ball_in_front_of_his_goal() -> void:
	for seed_value in range(1, 4):
		var result := _loose_ball_at_goal(seed_value)
		check(result["kick"] == &"clearance" or result["kick"] == &"shot",
				"seed %d: the defender kicks the ball away (%s)" % [seed_value, result["kick"]])
		check(not result["controlled"], "seed %d: first time, without a touch to control it"
				% seed_value)
		# Measured: from 5 m to 20 m.
		check(result["after"] > result["before"] + 6.0,
				"seed %d: a second later the ball is far from the goal (%.1f m after %.1f m)"
				% [seed_value, result["after"], result["before"]])


func test_ai_defender_clears_to_a_free_team_mate() -> void:
	for seed_value in range(1, 4):
		var result := _loose_ball_at_goal(seed_value, Vector3(9.0, 0.0, 7.0))
		check(result["kick"] == &"pass" and result["receiver"] == 10,
				"seed %d: the defender passes to the free team-mate (%s to %d)"
				% [seed_value, result["kick"], result["receiver"]])
		check(not result["controlled"], "seed %d: first time, without a touch to control it"
				% seed_value)
		# Measured: from 5 m to 11 m.
		check(result["after"] > result["before"] + 3.0,
				"seed %d: a second later the ball is clearly further from the goal (%.1f m after %.1f m)"
				% [seed_value, result["after"], result["before"]])
