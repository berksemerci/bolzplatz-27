# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## What the ratings of a player are worth on the pitch: each of the seven is
## put to the test in the situation it is made for, at LOW, at MIDDLE and at
## HIGH, while everything else stays the same. tools/ratings_report.gd
## measures the same in whole matches.
##
## Team 0 attacks the goal at positive x. Tests that count do so over fixed
## seeds, and the numbers measured when a threshold was chosen stand next to
## it.

const LOW := 0.3
const MIDDLE := 0.6
const HIGH := 0.9
const VALUES: Array[float] = [LOW, MIDDLE, HIGH]
## Runs at the goalkeeper per rating of the shot and of the goalkeeper.
const RUNS_AT_GOAL := 60
## Passes, first touches and duels per value of the rating.
const PASSES := 40
const TOUCHES := 30
const DUELS := 60
## A guard against a match that never ends.
const MAX_TICKS := 20000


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
	check(_rises(long_runs, 0.15), "the faster he is, the sooner he has run 20 m (%s s)"
			% [long_runs])
	check(_rises(short_runs, 0.03), "the better he accelerates, the sooner he has run 4 m (%s s)"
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
		forward.position = goal + Vector3(-11.0, 0.0, lerpf(-5.0, 5.0, seed_value / float(RUNS_AT_GOAL)))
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
	var shares: Array[float] = []
	for value in VALUES:
		shares.append(_share_scored(value, MIDDLE))
	print("    of the shots of a poor, a middling and a good shooter go in %s" % [shares])
	check(_rises(shares, 0.0), "the better his shot, the more often he scores (%s)" % [shares])


func test_a_good_goalkeeper_saves_more_often() -> void:
	var shares: Array[float] = []
	for value: float in [HIGH, MIDDLE, LOW]:
		shares.append(_share_scored(MIDDLE, value))
	print("    past a good, a middling and a poor goalkeeper go %s" % [shares])
	check(_rises(shares, 0.0), "the worse the goalkeeper, the more shots go in (%s)" % [shares])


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
	var shares: Array[float] = []
	for value in VALUES:
		shares.append(_share_of_passes(value))
	print("    of the passes of a poor, a middling and a good passer reach their man %s" % [shares])
	check(_rises(shares, 0.0), "the better he passes, the more often the ball arrives (%s)"
			% [shares])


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
	for value in VALUES:
		touches.append(_share_controlled(value))
		duels.append(_share_of_duels(value))
	print("    by control he brings down %s of the hard balls and keeps %s of the duels"
			% [touches, duels])
	check(_rises(touches, 0.0), "the better his control, the more balls he brings down (%s)"
			% [touches])
	check(_rises(duels, 0.0), "and the more duels he survives (%s)" % [duels])


# --- whole matches --------------------------------------------------------------

func test_a_far_better_team_wins() -> void:
	# Four short matches, the good team in turn as team 1 and as team 0.
	var goals: Array[int] = [0, 0]
	var shots: Array[int] = [0, 0]
	for m in range(1, 5):
		var good := m % 2
		var sim := MatchSim.new(m * 101)
		sim.half_seconds = 20.0
		for p in sim.players:
			for rating in PlayerAttributes.NAMES:
				p.attributes.set(rating, HIGH if p.team == good else LOW)
		while sim.phase != MatchSim.Phase.FULL_TIME and sim.tick_count < MAX_TICKS:
			sim.tick()
		goals[0] += sim.score[good]
		goals[1] += sim.score[1 - good]
		shots[0] += sim.shots[good]
		shots[1] += sim.shots[1 - good]
	print("    a team of good players against one of poor ones: goals %s, shots %s" % [goals, shots])
	check(goals[0] >= goals[1] + 2, "the better team wins on aggregate (%d:%d)" % goals)
	check(shots[0] > shots[1], "and shoots more often (%d:%d)" % shots)
