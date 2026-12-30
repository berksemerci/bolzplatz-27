# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## What the ratings of a player are worth on the pitch: each of the seven is
## put to the test in the situation it is made for, while everything else
## stays the same. tools/ratings_report.gd measures the same in whole matches.
##
## Team 0 attacks the goal at positive x. Tests that count do so over fixed
## seeds, compare only the LOW and the HIGH rating, and ask for about half of
## the difference that was measured when they were written: that stands next to
## each.

const LOW := 0.3
const MIDDLE := 0.6
const HIGH := 0.9
const VALUES: Array[float] = [LOW, MIDDLE, HIGH]
## Runs at the goalkeeper per rating of the shot and of the goalkeeper.
const RUNS_AT_GOAL := 100
## Passes, first touches and duels per value of the rating.
const PASSES := 40
const TOUCHES := 40
const DUELS := 120


## A match in open play in which only `active` move. All ratings of everybody
## are MIDDLE, and everybody else is frozen and parked behind the goal line at
## negative x, where he is neither a team-mate to pass to nor an opponent who
## is near.
func _open_play(seed_value: int, active: Array[int]) -> MatchSim:
	var sim := MatchSim.new(seed_value)
	sim.phase = MatchSim.Phase.IN_PLAY
	sim.restart_ready = false
	for p in sim.players:
		for rating in PlayerAttributes.NAMES:
			p.attributes.set(rating, MIDDLE)
		p.auto_move = false
		p.command.clear()
		p.cancel_action()
		p.velocity = Vector3.ZERO
		p.frozen = not active.has(p.id)
		if p.frozen:
			var side := 1.0 if p.team == 0 else -1.0
			p.position = Vector3(-21.0 - p.role * 0.4, 0.0, side * 12.0)
	return sim


## From now on the test and not the AI tells `p` what to do.
func _steer(sim: MatchSim, p: PlayerSim) -> void:
	sim.set_human(p.team, true)
	sim.human_player[p.team] = p.id


## True if the numbers rise from each to the next one by more than `step`.
func _rises(numbers: Array[float], step: float) -> bool:
	for i in range(1, numbers.size()):
		if numbers[i] <= numbers[i - 1] + step:
			return false
	return true


# --- running --------------------------------------------------------------------

## Seconds a rested player needs from a standing start to run `distance`.
func _seconds_for(distance: float, attributes: PlayerAttributes) -> float:
	var p := PlayerSim.new()
	p.attributes = attributes
	p.command.move = Vector3.RIGHT
	p.command.sprint = true
	for i in 600:
		p.step(MatchSim.DT)
		if p.position.x >= distance:
			return (i + 1) * MatchSim.DT
	return INF


func test_pace_wins_a_long_run_and_acceleration_a_short_one() -> void:
	var long_runs: Array[float] = []
	var short_runs: Array[float] = []
	for value in VALUES:
		var fast := PlayerAttributes.new()
		fast.pace = value
		long_runs.append(-_seconds_for(20.0, fast))
		var quick := PlayerAttributes.new()
		quick.acceleration = value
		short_runs.append(-_seconds_for(4.0, quick))
	print("    20 m by pace: %s s, 4 m by acceleration: %s s" % [long_runs, short_runs])
	check(_rises(long_runs, 0.08), "the faster he is, the sooner he has run 20 m (%s s)"
			% [long_runs])
	check(_rises(short_runs, 0.01), "the better he accelerates, the sooner he has run 4 m (%s s)"
			% [short_runs])


## A ball lies 10 m from a forward of team 0, whose rating called `rating` is
## `value`, and as far from a middling forward of team 1. The AI sends both.
## Returns the team that gets to it first.
func _race(rating: StringName, value: float) -> int:
	var sim := _open_play(1, [3, 8])
	sim.players[3].attributes.set(rating, value)
	sim.players[3].position = Vector3(0.0, 0.0, -10.0)
	sim.players[3].heading = Vector3.BACK
	sim.players[8].position = Vector3(0.0, 0.0, 10.0)
	sim.players[8].heading = Vector3.FORWARD
	sim.ball.place(Vector3.ZERO)
	for i in 5 * MatchSim.TICK_RATE:
		sim.tick()
		if sim.last_touch_team >= 0:
			return sim.last_touch_team
	return -1


func test_the_faster_player_gets_to_a_loose_ball_first() -> void:
	for rating: StringName in [&"pace", &"acceleration"]:
		check(_race(rating, HIGH) == 0, "with better %s he wins the race" % rating)
		check(_race(rating, LOW) == 1, "with worse %s he loses it" % rating)


func test_stamina_keeps_a_player_fast() -> void:
	var speeds: Array[float] = []
	for value in VALUES:
		var p := PlayerSim.new()
		p.attributes.stamina = value
		p.command.move = Vector3.RIGHT
		p.command.sprint = true
		for i in 12 * MatchSim.TICK_RATE:
			p.step(MatchSim.DT)
		speeds.append(p.velocity.length())
	print("    after sprinting for 12 s he still runs %s m/s" % [speeds])
	check(_rises(speeds, 0.1), "the better his stamina, the faster he still is (%s m/s)" % [speeds])


## How fast a rested player would be at the end of a match, as a share of what
## he was at its start: the mean of the eight on the pitch who run, all with
## this stamina.
func _left_after_a_match(stamina: float) -> float:
	var sim := MatchSim.new(1)
	sim.half_seconds = 15.0
	for p in sim.players:
		p.attributes.stamina = stamina
	while sim.phase != MatchSim.Phase.FULL_TIME:
		sim.tick()
	var sum := 0.0
	for p in sim.players:
		if not p.is_keeper():
			p.stamina = p.strength
			sum += p.freshness()
	return sum / 8.0


func test_a_match_stays_in_the_legs() -> void:
	var left: Array[float] = []
	for value in VALUES:
		left.append(_left_after_a_match(value))
	print("    after a match they are as fast as %s of what they were" % [left])
	# Measured: 0.86, 0.92 and 0.98.
	check(_rises(left, 0.03), "the better their stamina, the less a match costs them (%s)" % [left])


# --- shooting and goalkeeping ---------------------------------------------------

## A forward runs at the goal on his own, from RUNS_AT_GOAL places in turn,
## and shoots when he likes; the AI plays him and the goalkeeper. Returns the
## share of his shots that go in.
func _share_scored(shooting: float, handling: float) -> float:
	var shots := 0
	var goals := 0
	for seed_value in range(1, RUNS_AT_GOAL + 1):
		var sim := _open_play(seed_value, [3, 5])
		var forward := sim.players[3]
		var keeper := sim.keeper_of(1)
		forward.attributes.shooting = shooting
		keeper.attributes.handling = handling
		var goal := Vector3(sim.pitch.half_length, 0.0, 0.0)
		var across := lerpf(-5.0, 5.0, seed_value / float(RUNS_AT_GOAL))
		forward.position = goal + Vector3(-11.0, 0.0, across)
		forward.heading = (goal - forward.position).normalized()
		forward.velocity = forward.heading * 4.0
		sim.ball.place(forward.position + forward.heading * 0.5)
		sim.ball.velocity = forward.velocity
		keeper.position = goal + Vector3(-1.0, 0.0, 0.0)
		keeper.heading = Vector3.LEFT
		var struck := false
		for i in 2 * MatchSim.TICK_RATE:
			sim.tick()
			struck = struck or sim.shots[0] > 0
			if struck and (sim.phase != MatchSim.Phase.IN_PLAY or sim.saves[1] > 0):
				break
		shots += 1 if struck else 0
		goals += sim.score[0]
	check(shots > RUNS_AT_GOAL * 0.9, "he gets his shots away (%d of %d)" % [shots, RUNS_AT_GOAL])
	return float(goals) / maxi(shots, 1)


func test_a_good_shot_scores_more_often() -> void:
	var poor := _share_scored(LOW, MIDDLE)
	var good := _share_scored(HIGH, MIDDLE)
	print("    a poor shot scores from %.2f of his runs, a good one from %.2f" % [poor, good])
	# Measured: 0.12 and 0.19.
	check(good > poor + 0.03, "a good shot scores more often (%.2f against %.2f)" % [good, poor])


func test_a_good_goalkeeper_saves_more_often() -> void:
	var poor := _share_scored(MIDDLE, LOW)
	var good := _share_scored(MIDDLE, HIGH)
	print("    %.2f of the shots beat a poor goalkeeper, %.2f a good one" % [poor, good])
	# Measured: 0.24 and 0.07.
	check(good < poor - 0.08, "a good goalkeeper is beaten far less often (%.2f against %.2f)"
			% [good, poor])


# --- on the ball ----------------------------------------------------------------

## Player 3 passes to a team-mate who stands 12 m away and does not move.
## Returns the share of his passes that reach the man's feet.
func _share_of_passes(passing: float) -> float:
	var arrived := 0
	for seed_value in range(1, PASSES + 1):
		var sim := _open_play(seed_value, [3])
		var passer := sim.players[3]
		var mate := sim.players[4]
		passer.attributes.passing = passing
		_steer(sim, passer)
		passer.position = Vector3(-6.0, 0.0, 0.0)
		passer.heading = Vector3.RIGHT
		sim.ball.place(passer.position + passer.heading * 0.5)
		mate.position = Vector3(6.0, 0.0, 0.0)
		mate.heading = Vector3.LEFT
		passer.command.action = PlayerCommand.Action.PASS
		passer.command.aim = Vector3.RIGHT
		passer.command.power = 0.3
		for i in 3 * MatchSim.TICK_RATE:
			sim.tick()
			if sim.controller == mate.id:
				arrived += 1
				break
	return float(arrived) / PASSES


func test_a_good_passer_finds_his_man() -> void:
	var poor := _share_of_passes(LOW)
	var good := _share_of_passes(HIGH)
	print("    of the passes of a poor passer %.2f reach their man, of a good one %.2f"
			% [poor, good])
	# Measured: 0.63 and 0.97.
	check(good > poor + 0.15, "a good passer finds his man far more often (%.2f against %.2f)"
			% [good, poor])


## A ball is played hard at player 3, who stands still: 9 m/s the first time
## and 19 m/s the last. Returns the share of them he has at his feet a second
## after he got to it.
func _share_controlled(control: float) -> float:
	var kept := 0
	for seed_value in range(1, TOUCHES + 1):
		var sim := _open_play(seed_value, [3])
		var p := sim.players[3]
		p.attributes.control = control
		_steer(sim, p)
		p.position = Vector3.ZERO
		p.heading = Vector3.LEFT
		var speed := lerpf(9.0, 19.0, (seed_value - 1.0) / (TOUCHES - 1.0))
		sim.ball.place(Vector3(-3.0, 0.0, 0.0))
		sim.ball.velocity = Vector3(speed, 0.0, 0.0)
		sim.ball.spin = Ball.rolling_spin(sim.ball.velocity)
		for i in roundi(1.3 * MatchSim.TICK_RATE):
			sim.tick()
		if sim.controller == p.id \
				and MatchSim.flat_distance(p.position, sim.ball.position) < 1.0:
			kept += 1
	return float(kept) / TOUCHES


## Player 3 stands with the ball at his feet and an opponent goes for it.
## Returns the share of these duels in which he keeps it.
func _share_of_duels(control: float) -> float:
	var kept := 0
	var fought := 0
	for seed_value in range(1, DUELS + 1):
		var sim := _open_play(seed_value, [3, 8])
		var carrier := sim.players[3]
		var opponent := sim.players[8]
		carrier.attributes.control = control
		_steer(sim, carrier)
		_steer(sim, opponent)
		carrier.position = Vector3.ZERO
		carrier.heading = Vector3.RIGHT
		sim.ball.place(Vector3(0.5, 0.0, 0.0))
		sim.tick()
		opponent.position = Vector3(1.0, 0.0, 0.4)
		opponent.heading = Vector3.LEFT
		var done := false
		for i in MatchSim.TICK_RATE:
			sim.tick()
			for event in sim.events:
				if event["type"] == &"beaten" or event["type"] == &"tackle":
					kept += 1 if event["type"] == &"beaten" else 0
					fought += 1
					done = true
			if done:
				break
	check(fought == DUELS, "every duel is fought (%d of %d)" % [fought, DUELS])
	return float(kept) / maxi(fought, 1)


func test_control_brings_a_hard_ball_down_and_keeps_it() -> void:
	var touches: Array[float] = []
	var duels: Array[float] = []
	for value: float in [LOW, HIGH]:
		touches.append(_share_controlled(value))
		duels.append(_share_of_duels(value))
	print("    with poor control he brings down %.2f of the hard balls and keeps %.2f of the duels"
			% [touches[0], duels[0]])
	print("    and with good control %.2f and %.2f" % [touches[1], duels[1]])
	# Measured: 0.50 and 0.97, 0.22 and 0.38.
	check(touches[1] > touches[0] + 0.2, "he brings down far more of them (%.2f against %.2f)"
			% [touches[1], touches[0]])
	check(duels[1] > duels[0] + 0.08, "and survives more duels (%.2f against %.2f)"
			% [duels[1], duels[0]])
