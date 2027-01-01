# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Neither end of the pitch may be the better one to play towards. A match is
## played twice, the second time with the teams starting at the other ends:
## that match has to be the first one turned by half a circle about the centre
## spot, player by player and tick by tick.
##
## The two cannot stay exact images of each other for ever. The goals and the
## fence are not built the same way round at both ends, so a ball that hits
## one of them may come off it differently in the last digit, and from then on
## the two matches drift apart like any two matches would. What tells that
## apart from a mistake is the size of the first difference: rounding sets two
## matches apart by less than a thousandth of a millimetre, while a player who
## decides differently because of the way he is playing moves or kicks
## differently at once.

## The largest first difference that still counts as rounding, in metres for
## positions and in metres per second for velocities.
const ROUNDING := 1e-4
const SEEDS: Array[int] = [101, 202, 303]
## The formations of the two teams in the match of each seed.
const FORMATIONS: Array[Array] = [
	[Formation.Kind.TWO_ONE_TWO, Formation.Kind.TWO_ONE_TWO],
	[Formation.Kind.THREE_TWO, Formation.Kind.TWO_THREE],
	[Formation.Kind.TWO_THREE, Formation.Kind.TWO_ONE_TWO]]
const HALF_SECONDS := 20.0
## A guard against a match that never ends.
const MAX_TICKS := 20000


## The match of a seed, with the formations that go with it.
func _match(seed_value: int) -> MatchSim:
	var sim := MatchSim.new(seed_value)
	for team in 2:
		sim.set_formation(team, FORMATIONS[SEEDS.find(seed_value)][team])
	return sim


## The same match with the teams at the other ends of the pitch.
func _turned_match(seed_value: int) -> MatchSim:
	var sim := _match(seed_value)
	sim.attack_dir[0] = -sim.attack_dir[0]
	sim.attack_dir[1] = -sim.attack_dir[1]
	sim.events.clear()
	sim._start_restart(MatchSim.Restart.KICK_OFF, sim.restart_team, Vector3.ZERO)
	sim._snap_to_auto_targets()
	return sim


## How far `b` is from being `a` turned by half a circle.
func _apart(a: MatchSim, b: MatchSim) -> float:
	var worst := 0.0
	for i in a.players.size():
		var p := a.players[i]
		var q := b.players[i]
		worst = maxf(worst, (p.position + q.position).length())
		worst = maxf(worst, (p.velocity + q.velocity).length())
		worst = maxf(worst, (p.heading + q.heading).length())
	var turned := Vector3(-b.ball.position.x, b.ball.position.y, -b.ball.position.z)
	worst = maxf(worst, (a.ball.position - turned).length())
	turned = Vector3(-b.ball.velocity.x, b.ball.velocity.y, -b.ball.velocity.z)
	worst = maxf(worst, (a.ball.velocity - turned).length())
	return worst


func test_a_match_played_the_other_way_round_is_the_same_match() -> void:
	var exact_seconds := 0.0
	for seed_value in SEEDS:
		var a := _match(seed_value)
		var b := _turned_match(seed_value)
		a.half_seconds = HALF_SECONDS
		b.half_seconds = HALF_SECONDS
		check_near(_apart(a, b), 0.0, 0.0, "seed %d: the line-ups are images of each other" % seed_value)
		while a.phase != MatchSim.Phase.FULL_TIME and a.tick_count < MAX_TICKS:
			a.tick()
			b.tick()
			var apart := _apart(a, b)
			if apart > 0.0 or a.phase != b.phase or a.controller != b.controller:
				check(a.phase == b.phase and a.controller == b.controller and apart < ROUNDING,
						"seed %d: after %.1f s the two matches are %.6f apart, more than rounding" % [
						seed_value, a.tick_count / float(MatchSim.TICK_RATE), apart])
				break
			exact_seconds += MatchSim.DT
		check(a.score == b.score or a.phase != MatchSim.Phase.FULL_TIME,
				"seed %d: both matches end with the same score" % seed_value)
	# All of this proves nothing if the matches part at the first touch.
	check(exact_seconds > SEEDS.size() * HALF_SECONDS,
			"the matches are exact images for half of the time (were for %.1f s)" % exact_seconds)
