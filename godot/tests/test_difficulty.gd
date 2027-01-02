# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The five levels of the team AI: what a level sets, how a team of a low and
## of a high level behave in the same situation, and who wins a match.
##
## The situations are staged in front of the goal at positive x, which team 0
## attacks and team 1 defends. The numbers measured when a threshold was
## chosen stand next to it.

const LEVELS: Array[TeamBrain.Level] = [TeamBrain.Level.BEGINNER, TeamBrain.Level.EASY,
		TeamBrain.Level.NORMAL, TeamBrain.Level.HARD, TeamBrain.Level.EXPERT]
const KICK_EVENTS: Array[StringName] = [&"pass", &"shot", &"clearance"]
## The largest first difference between a match and its image that still
## counts as rounding, as in test_symmetry.gd.
const ROUNDING := 1e-4
## Seconds per half of the matches that are played to the end.
const HALF_SECONDS := 20.0
## The same for the matches that are played twice, once each way round.
const TURNED_HALF_SECONDS := 15.0
## A guard against a match that never ends.
const MAX_TICKS := 20000


## Puts the match into open play with only `active` free to move. Everybody
## else is frozen and parked behind the goal line at negative x, where he is
## neither a team-mate to pass to nor an opponent who is near. A frozen
## player who is put on the pitch by a test stands still.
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


## `p` stands at `at`, faces the goal at positive x and has just brought the
## ball under control at his feet.
func _give_ball(sim: MatchSim, p: PlayerSim, at: Vector3) -> void:
	p.position = at
	p.heading = Vector3.RIGHT
	sim.ball.place(at + Vector3.RIGHT * 0.5)
	sim.controller = p.id
	sim.control_time = 0.0


## The pass, shot or clearance `player` struck in the last tick, or an empty
## name if he struck none.
func _kick_by(sim: MatchSim, player: int) -> StringName:
	for event in sim.events:
		if event.get("player", -1) == player and KICK_EVENTS.has(event["type"]):
			return event["type"]
	return &""


# --- what a level sets ----------------------------------------------------------

func test_a_new_team_plays_at_normal() -> void:
	var brain := TeamBrain.new(0)
	check(brain.level == TeamBrain.Level.NORMAL, "a new team is at NORMAL")
	check(not TeamBrain.LEVEL_VALUES.is_empty(), "the levels set something")
	for variable: StringName in TeamBrain.LEVEL_VALUES:
		var values: Array = TeamBrain.LEVEL_VALUES[variable]
		check(values.size() == LEVELS.size(), "%s has a value for each level" % variable)
		check(variable in brain, "%s is a variable of the team AI" % variable)
		check(typeof(brain.get(variable)) == typeof(values[TeamBrain.Level.NORMAL])
				and brain.get(variable) == values[TeamBrain.Level.NORMAL],
				"%s: the value for NORMAL is the one a new team has" % variable)


func test_setting_normal_restores_every_variable() -> void:
	var fresh := TeamBrain.new(0)
	for level in LEVELS:
		var brain := TeamBrain.new(0)
		brain.set_level(level)
		check(brain.level == level, "the team knows it is at level %d" % level)
		var changed := 0
		for variable: StringName in TeamBrain.LEVEL_VALUES:
			if brain.get(variable) != fresh.get(variable):
				changed += 1
		check((changed == 0) == (level == TeamBrain.Level.NORMAL),
				"level %d differs from NORMAL, and only NORMAL does not (%d variables)"
				% [level, changed])
		brain.set_level(TeamBrain.Level.NORMAL)
		check(brain.level == TeamBrain.Level.NORMAL,
				"back from level %d the team is at NORMAL" % level)
		for property in brain.get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
				continue
			var variable: String = property["name"]
			check(brain.get(variable) == fresh.get(variable),
					"back from level %d, %s is what a new team has" % [level, variable])


func test_no_variable_goes_back_and_forth_between_the_levels() -> void:
	for variable: StringName in TeamBrain.LEVEL_VALUES:
		var values: Array = TeamBrain.LEVEL_VALUES[variable]
		var rises := 0
		var falls := 0
		for i in range(1, values.size()):
			if float(values[i]) > float(values[i - 1]):
				rises += 1
			elif float(values[i]) < float(values[i - 1]):
				falls += 1
		check(rises + falls > 0, "%s is not the same at every level" % variable)
		check(rises == 0 or falls == 0,
				"%s only rises or only falls from BEGINNER to EXPERT" % variable)
	for level in range(1, LEVELS.size()):
		var differing := 0
		for variable: StringName in TeamBrain.LEVEL_VALUES:
			var values: Array = TeamBrain.LEVEL_VALUES[variable]
			if values[level] != values[level - 1]:
				differing += 1
		check(differing > 0, "level %d is not level %d under another name" % [level, level - 1])


func test_a_level_leaves_the_players_as_they_are() -> void:
	var plain := MatchSim.new(5)
	var levelled := MatchSim.new(5)
	levelled.brains[0].set_level(TeamBrain.Level.BEGINNER)
	levelled.brains[1].set_level(TeamBrain.Level.EXPERT)
	for i in plain.players.size():
		var same := true
		for property in plain.players[i].attributes.get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
				continue
			var attribute: String = property["name"]
			if levelled.players[i].attributes.get(attribute) \
					!= plain.players[i].attributes.get(attribute):
				same = false
		check(same, "player %d is as good at any level as he is at NORMAL" % i)


# --- on the ball ----------------------------------------------------------------

## Team 0's forward (player 4), steered by the AI at `level`, has just got
## the ball in midfield. An opponent stays `opponent` metres beside him all
## the time and a team-mate stays `mate` away from him: (12, 0, -4) is free
## ahead of him, (-6, 0, -6) free behind him. Returns after how many seconds
## he passes ("passed", -1 if he does not within two seconds) and how far
## towards the goal he has taken the ball by then ("ran").
func _on_the_ball(level: TeamBrain.Level, opponent: float, mate: Vector3) -> Dictionary:
	var sim := MatchSim.new(1)
	sim.brains[0].set_level(level)
	_open_play(sim, [4])
	var p := sim.players[4]
	_give_ball(sim, p, Vector3(-4.0, 0.0, 0.0))
	var start := p.position.x
	for i in 2 * MatchSim.TICK_RATE:
		sim.players[10].position = p.position + Vector3(0.0, 0.0, opponent)
		sim.players[5].position = p.position + mate
		sim.tick()
		if _kick_by(sim, p.id) == &"pass":
			return {"passed": (i + 1) * MatchSim.DT, "ran": p.position.x - start}
	return {"passed": -1.0, "ran": p.position.x - start}


func test_a_low_level_needs_longer_on_the_ball() -> void:
	# An opponent 1.8 m away closes a player of any level down.
	var times: Array[float] = []
	for level in LEVELS:
		var result := _on_the_ball(level, 1.8, Vector3(12.0, 0.0, -4.0))
		check(result["passed"] > 0.0, "level %d: closed down, he passes to the free man" % level)
		times.append(result["passed"])
	# Measured: 0.62, 0.48, 0.32, 0.32 and 0.23 s.
	check(times[0] > times[1] + 0.05 and times[1] > times[2] + 0.05,
			"a beginner needs longer than an easy team, and that longer than a normal one (%s)"
			% [times])
	check(times[2] >= times[3] and times[3] >= times[4] and times[4] < times[2] - 0.05,
			"an expert is the quickest (%s)" % [times])
	check(times[0] > times[4] + 0.3, "a beginner needs a third of a second longer than an expert")


func test_a_low_level_dwells_on_the_ball_until_he_has_made_up_his_mind() -> void:
	# He gets the ball on the run, at 4 m/s and with nobody near, and takes it
	# towards the goal. Measured after 0.6 s: 2.0 m for a beginner, 2.3 m for an
	# easy team and 3.1 m for the others.
	var runs: Array[float] = []
	for level in LEVELS:
		var sim := MatchSim.new(1)
		sim.brains[0].set_level(level)
		_open_play(sim, [4])
		var p := sim.players[4]
		_give_ball(sim, p, Vector3(-4.0, 0.0, 0.0))
		p.velocity = Vector3(4.0, 0.0, 0.0)
		sim.ball.velocity = Vector3(4.0, 0.0, 0.0)
		for i in roundi(0.6 * MatchSim.TICK_RATE):
			sim.tick()
		check(sim.controller == p.id, "level %d: he still has the ball" % level)
		runs.append(p.position.x + 4.0)
	check(runs[0] > 1.0, "a beginner does not stop either (%.2f m)" % runs[0])
	check(runs[0] < runs[1] - 0.15 and runs[1] < runs[2] - 0.3,
			"the lower the level, the less far he has got with it (%s)" % [runs])
	check_near(runs[3], runs[2], 0.01, "a hard team runs on like a normal one")
	check_near(runs[4], runs[2], 0.01, "and so does an expert")


func test_the_higher_the_level_the_nearer_he_lets_an_opponent_come() -> void:
	# The only free team-mate is behind him. Each level gets rid of the ball
	# with an opponent at a distance at which the level above keeps it.
	var behind := Vector3(-6.0, 0.0, -6.0)
	var distances: Array[float] = [3.75, 3.25, 2.8, 2.3]
	for i in distances.size():
		var hurried := _on_the_ball(LEVELS[i], distances[i], behind)
		var cool := _on_the_ball(LEVELS[i + 1], distances[i], behind)
		check(hurried["passed"] > 0.0,
				"level %d passes back with an opponent %.2f m away" % [i, distances[i]])
		check(cool["passed"] < 0.0, "%.2f m: level %d does not" % [distances[i], i + 1])
		# Measured: 7.6 m up the pitch in the two seconds.
		check(cool["ran"] > 4.0, "%.2f m: level %d takes the ball on instead (%.1f m)"
				% [distances[i], i + 1, cool["ran"]])
	check(_on_the_ball(TeamBrain.Level.EXPERT, 1.8, behind)["passed"] > 0.0,
			"with an opponent 1.8 m away an expert passes back as well")


## Team 0's forward (player 4), steered by the AI at `level`, is closed down
## and has one team-mate, 12 m ahead of him. An opponent stands `off` metres
## beside the line of that pass, `along` metres along it. Returns true if he
## plays the pass within 1.2 seconds.
func _passes_past(level: TeamBrain.Level, along: float, off: float) -> bool:
	var sim := MatchSim.new(1)
	sim.brains[0].set_level(level)
	_open_play(sim, [4])
	var p := sim.players[4]
	_give_ball(sim, p, Vector3(-4.0, 0.0, 0.0))
	for i in roundi(1.2 * MatchSim.TICK_RATE):
		# All three stay where they are as he sees them.
		sim.players[5].position = p.position + Vector3(12.0, 0.0, 0.0)
		sim.players[10].position = p.position + Vector3(-1.2, 0.0, 0.5)
		sim.players[11].position = p.position + Vector3(along, 0.0, off)
		sim.tick()
		if _kick_by(sim, p.id) == &"pass":
			return true
	return false


func test_a_high_level_reads_the_lane_of_a_pass_and_a_low_one_does_not() -> void:
	# The opponent is 8 m along the pass. Measured: a beginner plays it from
	# 1.0 m beside the line on, an easy team from 1.1 m, a normal one from
	# 1.2 m, a hard one from 2.0 m and an expert from 3.5 m.
	var beside: Array[float] = [1.05, 1.15, 1.7, 2.6]
	for i in beside.size():
		check(_passes_past(LEVELS[i], 8.0, beside[i]),
				"level %d plays the pass with an opponent %.2f m beside it" % [i, beside[i]])
		check(not _passes_past(LEVELS[i + 1], 8.0, beside[i]),
				"%.2f m: level %d does not" % [beside[i], i + 1])
	# Next to the passer an opponent has no time to step in, whatever the level.
	check(_passes_past(TeamBrain.Level.EXPERT, 1.5, 1.7),
			"an expert plays past an opponent who is next to him")
	for level in LEVELS:
		check(_passes_past(level, 8.0, 5.0), "level %d: 5 m beside the line is far enough" % level)
		check(not _passes_past(level, 8.0, 0.3),
				"level %d: nobody passes through an opponent" % level)


## Team 0's forward (player 4), steered by the AI at `level`, has just got
## the ball `distance` metres in front of the goal, a little to one side, and
## the goalkeeper stands in the middle of it. The shots from further out that
## he only fancies now and then are left out. Returns after how many seconds
## he shoots ("shot", -1 if he does not within three seconds), how far from
## the goal he is then ("from") and how far from its middle he aims ("aim").
func _in_front_of_goal(level: TeamBrain.Level, distance: float) -> Dictionary:
	var sim := MatchSim.new(1)
	sim.brains[0].set_level(level)
	sim.brains[0].long_shot_rate = 0.0
	_open_play(sim, [4])
	var p := sim.players[4]
	var goal := Vector3(sim.pitch.half_length, 0.0, 0.0)
	_give_ball(sim, p, goal + Vector3(-distance, 0.0, 0.5))
	sim.players[6].position = goal + Vector3(-0.6, 0.0, 0.0)
	for i in 3 * MatchSim.TICK_RATE:
		var ball := sim.ball.position
		var from := MatchSim.flat_distance(p.position, goal)
		sim.tick()
		if _kick_by(sim, p.id) == &"shot":
			var aim := p.command.aim
			return {"shot": (i + 1) * MatchSim.DT, "from": from,
					"aim": absf(ball.z + aim.z * (goal.x - ball.x) / aim.x)}
	return {"shot": -1.0, "from": 0.0, "aim": 0.0}


func test_a_low_level_aims_nearer_the_goalkeeper() -> void:
	var aims: Array[float] = []
	for level in LEVELS:
		var result := _in_front_of_goal(level, 8.0)
		check(result["shot"] > 0.0, "level %d: from 8 m he shoots" % level)
		aims.append(result["aim"])
	# Measured: 1.0 m, 1.2 m and three times 1.4 m from the middle of a goal
	# whose posts are 2 m from it.
	check(aims[0] < aims[1] - 0.1 and aims[1] < aims[2] - 0.1,
			"the lower the level, the nearer the middle he aims (%s)" % [aims])
	check_near(aims[3], aims[2], 0.01, "a hard team aims where a normal one does")
	check_near(aims[4], aims[2], 0.01, "and so does an expert")
	check(aims[0] > 0.5, "even a beginner does not aim straight at the goalkeeper")


func test_a_low_level_shoots_from_further_out() -> void:
	# He has the ball 13 m out and takes it towards the goal until he shoots.
	# Measured: from 10.95 m, from 10.4 m and three times from 10.0 m.
	var from: Array[float] = []
	for level in LEVELS:
		var result := _in_front_of_goal(level, 13.0)
		check(result["shot"] > 0.0, "level %d: he gets his shot away" % level)
		from.append(result["from"])
	check(from[0] > from[1] + 0.3 and from[1] > from[2] + 0.3,
			"the lower the level, the further out he shoots from (%s)" % [from])
	check_near(from[3], from[2], 0.01, "a hard team shoots from where a normal one does")
	check_near(from[4], from[2], 0.01, "and so does an expert")


# --- without the ball -----------------------------------------------------------

## Team 1, the AI at `level`, defends the goal at positive x against team 0's
## forward (player 4), who does what the test tells him and has the ball at
## `at`. The goalkeeper is on his line, the two defenders and the two
## forwards stand at `places`.
func _defence(level: TeamBrain.Level, at: Vector3, places: Array[Vector3]) -> MatchSim:
	var sim := MatchSim.new(1)
	sim.brains[1].set_level(level)
	_open_play(sim, [4, 6, 7, 8, 10, 11])
	sim.set_human(0, true)
	sim.human_player[0] = 4
	_give_ball(sim, sim.players[4], at)
	sim.players[6].position = Vector3(sim.pitch.half_length - 1.0, 0.0, 0.0)
	for i in places.size():
		sim.players[[7, 8, 10, 11][i]].position = places[i]
	for i in range(6, 12):
		sim.players[i].heading = Vector3.LEFT
	return sim


## How far the nearest outfield player of team 1 is from `point`.
func _nearest_defender(sim: MatchSim, point: Vector3) -> float:
	var nearest := INF
	for i in range(7, 12):
		nearest = minf(nearest, MatchSim.flat_distance(sim.players[i].position, point))
	return nearest


func test_a_low_level_gives_the_man_on_the_ball_time() -> void:
	# He runs at the goal from midfield with two defenders 9 m in front of him.
	# Measured after one second: the nearer of them is 5.2 m from the ball at
	# BEGINNER, 4.7 m at EASY and 3.4 m from NORMAL up.
	var room: Array[float] = []
	for level in LEVELS:
		var sim := _defence(level, Vector3(2.0, 0.0, 1.0), [Vector3(11.0, 0.0, 4.0),
				Vector3(11.0, 0.0, -4.0), Vector3(-6.0, 0.0, 5.0), Vector3(-6.0, 0.0, -5.0)])
		var carrier := sim.players[4]
		var goal := Vector3(sim.pitch.half_length, 0.0, 0.0)
		for i in MatchSim.TICK_RATE:
			carrier.command.clear()
			carrier.command.move = MatchSim.flat(goal - carrier.position).normalized()
			sim.tick()
		check(sim.controller == carrier.id, "level %d: he still has the ball" % level)
		room.append(_nearest_defender(sim, sim.ball.position))
	check(room[0] > room[1] + 0.2 and room[1] > room[2] + 0.5,
			"the lower the level, the more room he still has (%s)" % [room])
	check_near(room[3], room[2], 0.2, "a hard team closes him down like a normal one")
	check_near(room[4], room[2], 0.2, "and so does an expert")


## Team 0's forward stands on the ball 11 m in front of the goal of team 1,
## the AI at `level`. Returns where the second of its two defenders is when
## the first has come within 1.5 m of the ball: how far from the line between
## the ball and the middle of the goal ("off_line") and how far from the ball
## along that line ("along").
func _second_defender(level: TeamBrain.Level) -> Dictionary:
	var sim := _defence(level, Vector3(8.5, 0.0, 3.0), [Vector3(15.0, 0.0, 6.5),
			Vector3(16.5, 0.0, -0.5), Vector3(-1.0, 0.0, 5.0), Vector3(-1.0, 0.0, -5.0)])
	var ball := MatchSim.flat(sim.ball.position)
	var goal := Vector3(sim.pitch.half_length, 0.0, 0.0)
	var first := sim.players[7]
	var second := sim.players[8]
	for i in 3 * MatchSim.TICK_RATE:
		sim.tick()
		if MatchSim.flat_distance(first.position, ball) < 1.5:
			break
	return {"off_line": Kicks.distance_to_segment(second.position, ball, goal),
			"along": MatchSim.flat(second.position - ball).dot((goal - ball).normalized())}


func test_a_beginner_leaves_the_way_to_his_goal_open() -> void:
	# Measured: his second defender is 4 m beside the way from the ball to the
	# goal. At every other level he stands in it, 0.2 m off at most.
	var gap: float = _second_defender(TeamBrain.Level.BEGINNER)["off_line"]
	check(gap > 2.0, "at BEGINNER nobody gets behind the ball (%.2f m off the line)" % gap)
	for level in range(TeamBrain.Level.EASY, LEVELS.size()):
		gap = _second_defender(LEVELS[level])["off_line"]
		check(gap < 0.5, "level %d: the second defender is behind the ball (%.2f m off)"
				% [level, gap])


func test_a_high_level_covers_nearer_the_ball() -> void:
	# Measured: 5.2 m behind the ball at EASY and NORMAL, 4.2 m at HARD and
	# 3.2 m at EXPERT.
	var along: Array[float] = []
	for level in LEVELS:
		along.append(_second_defender(level)["along"])
	check_near(along[1], along[2], 0.2, "an easy team covers where a normal one does")
	check_between(along[2], 4.5, 5.7, "a normal team covers 5 m behind the ball")
	check(along[3] < along[2] - 0.5 and along[4] < along[3] - 0.5,
			"a hard team covers nearer the ball, an expert nearer still (%s)" % [along])
	check(along[4] > 1.5, "but not on the first defender's heels (%.2f m)" % along[4])


func test_an_expert_marks_the_man_who_could_be_passed_to() -> void:
	# Team 0's forward keeps the ball in midfield and his team-mate stands free
	# on the other wing. Measured after two seconds: at EXPERT a defender is
	# 1.2 m from that man, at every other level nobody is within 5 m of him.
	var at := Vector3(0.0, 0.0, -4.0)
	var free := Vector3(7.0, 0.0, 5.0)
	for level in LEVELS:
		var sim := _defence(level, at, [Vector3(11.0, 0.0, -4.0), Vector3(11.0, 0.0, 4.0),
				Vector3(4.0, 0.0, -5.0), Vector3(4.0, 0.0, 5.0)])
		sim.players[5].position = free
		for i in 2 * MatchSim.TICK_RATE:
			sim.tick()
			# He keeps the ball, whatever they try.
			_give_ball(sim, sim.players[4], at)
		var gap := _nearest_defender(sim, free)
		if level == TeamBrain.Level.EXPERT:
			check(gap < 2.0, "an expert has gone to the free man (%.2f m from him)" % gap)
		else:
			check(gap > 4.0, "level %d leaves him alone (%.2f m from him)" % [level, gap])


func test_the_higher_the_level_the_sooner_the_goalkeeper_reacts() -> void:
	# Measured for the same ball: 0.45, 0.40, 0.32, 0.28 and 0.19 s.
	var times: Array[float] = []
	for level in LEVELS:
		var sim := MatchSim.new(1)
		sim.brains[1].set_level(level)
		times.append(sim.brains[1]._keeper_reaction(sim, sim.players[6]))
	for level in range(1, LEVELS.size()):
		check(times[level] < times[level - 1] - 0.03,
				"level %d reacts sooner than level %d (%s)" % [level, level - 1, times])
	check(times[4] < times[0] * 0.5, "an expert needs less than half as long as a beginner")


# --- whole matches --------------------------------------------------------------

## How far `b` is from being `a` turned by half a circle, as in test_symmetry.gd.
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


## Plays the match of `seed_value` twice with the teams at `level_0` and
## `level_1`, the second time from the other ends of the pitch. Returns for
## how many seconds the two matches are exact images of each other, or -1 if
## what sets them apart in the end is more than rounding.
func _seconds_as_images(seed_value: int, level_0: TeamBrain.Level,
		level_1: TeamBrain.Level) -> float:
	var a := MatchSim.new(seed_value)
	var b := MatchSim.new(seed_value)
	b.attack_dir[0] = -b.attack_dir[0]
	b.attack_dir[1] = -b.attack_dir[1]
	b.events.clear()
	b._start_restart(MatchSim.Restart.KICK_OFF, b.restart_team, Vector3.ZERO)
	b._snap_to_auto_targets()
	for sim: MatchSim in [a, b]:
		sim.half_seconds = TURNED_HALF_SECONDS
		sim.brains[0].set_level(level_0)
		sim.brains[1].set_level(level_1)
	var exact := 0.0
	while a.phase != MatchSim.Phase.FULL_TIME and a.tick_count < MAX_TICKS:
		a.tick()
		b.tick()
		var apart := _apart(a, b)
		if apart > 0.0 or a.phase != b.phase or a.controller != b.controller:
			if a.phase != b.phase or a.controller != b.controller or apart >= ROUNDING:
				return -1.0
			break
		exact += MatchSim.DT
	return exact


func test_a_match_is_the_same_whichever_way_the_teams_play_at_other_levels() -> void:
	# As in test_symmetry.gd, the two have to be exact images for half of the
	# playing time. Measured: both pairs are to the final whistle.
	var exact := _seconds_as_images(101, TeamBrain.Level.BEGINNER, TeamBrain.Level.BEGINNER)
	check(exact > TURNED_HALF_SECONDS,
			"two beginner teams: the same match both ways (for %.1f s)" % exact)
	exact = _seconds_as_images(202, TeamBrain.Level.EXPERT, TeamBrain.Level.EXPERT)
	check(exact > TURNED_HALF_SECONDS,
			"two expert teams: the same match both ways (for %.1f s)" % exact)


func test_an_expert_team_beats_a_beginner_team() -> void:
	# Four short matches, the expert team in turn as team 1 and as team 0.
	# Measured: 3:0 goals and 14:2 shots.
	var goals: Array[int] = [0, 0]
	var shots: Array[int] = [0, 0]
	for m in range(1, 5):
		var expert := m % 2
		var sim := MatchSim.new(m * 101)
		sim.half_seconds = HALF_SECONDS
		sim.brains[expert].set_level(TeamBrain.Level.EXPERT)
		sim.brains[1 - expert].set_level(TeamBrain.Level.BEGINNER)
		while sim.phase != MatchSim.Phase.FULL_TIME and sim.tick_count < MAX_TICKS:
			sim.tick()
		check(sim.phase == MatchSim.Phase.FULL_TIME, "match %d is played to the end" % m)
		goals[0] += sim.score[expert]
		goals[1] += sim.score[1 - expert]
		shots[0] += sim.shots[expert]
		shots[1] += sim.shots[1 - expert]
	check(goals[0] >= goals[1] + 2, "the experts win on aggregate (%d:%d)" % goals)
	check(shots[0] > shots[1] * 2, "and shoot more than twice as often (%d:%d)" % shots)
