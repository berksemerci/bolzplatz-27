# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Quick results: that they are whole results, that they follow the strength
## of the teams the way the real simulation does, and shoot-outs.

const Report := preload("res://tools/quick_match_report.gd")

## Quick matches per measurement.
const MATCHES := 4000
## What the real simulation made of the pairs of tools/quick_match_report.gd
## in 120 matches per gap, as it stands in competition/quick_match.gd: the
## gap in rating, then for the stronger team the share of matches it won,
## drew and lost, its goals per match and the goals against it.
const REAL: Array[Array] = [
	[0.00, 0.39, 0.28, 0.33, 1.29, 1.21],
	[0.05, 0.45, 0.25, 0.30, 1.50, 1.17],
	[0.10, 0.57, 0.24, 0.19, 1.73, 0.98],
	[0.15, 0.52, 0.27, 0.22, 1.67, 0.93],
	[0.20, 0.68, 0.25, 0.07, 2.06, 0.68],
	[0.30, 0.87, 0.08, 0.05, 2.54, 0.63],
	[0.40, 0.96, 0.04, 0.00, 3.08, 0.34],
]
## How far quick results may be from the real ones. The real figures
## themselves are only known to about 0.04 and 0.15: they are means of 120
## matches. Measured: 0.10 and 0.18 at most.
const SHARE_TOLERANCE := 0.11
const GOALS_TOLERANCE := 0.35


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## The teams of the game, the best first.
func _ranked() -> Array[TeamData]:
	var teams := TeamDatabase.built_in_teams()
	teams.sort_custom(func(a: TeamData, b: TeamData) -> bool: return a.rating() > b.rating())
	return teams


## What comes of MATCHES quick matches between pairs of teams, the pairs
## taking turns and the stronger team of each at home every other time: the
## shares of matches the stronger team wins, draws and loses, its goals per
## match and the goals against it.
func _measure(pairs: Array[Array], seed_value: int) -> Array[float]:
	var rng := _rng(seed_value)
	var outcomes := [0, 0, 0]
	var goals := [0, 0]
	for m in MATCHES:
		var strong: TeamData = pairs[m % pairs.size()][0]
		var weak: TeamData = pairs[m % pairs.size()][1]
		@warning_ignore("integer_division")
		var side := (m / pairs.size()) % 2
		var result := QuickMatch.play(strong, weak, rng) if side == 0 \
				else QuickMatch.play(weak, strong, rng)
		var scored := result.score[side]
		var conceded := result.score[1 - side]
		goals[0] += scored
		goals[1] += conceded
		outcomes[0 if scored > conceded else (1 if scored == conceded else 2)] += 1
	return [float(outcomes[0]) / MATCHES, float(outcomes[1]) / MATCHES,
			float(outcomes[2]) / MATCHES, float(goals[0]) / MATCHES, float(goals[1]) / MATCHES]


func test_a_quick_result_is_a_whole_result() -> void:
	var teams := TeamDatabase.built_in_teams()
	var rng := _rng(1)
	var sound := true
	var with_goals := 0
	for m in 400:
		var home := teams[m % 16]
		var away := teams[(m * 7 + 3) % 16]
		if home == away:
			continue
		var result := QuickMatch.play(home, away, rng)
		var sides: Array[TeamData] = [home, away]
		var counted := [0, 0]
		var own_goals := [0, 0]
		var last_minute := 1
		for goal in result.goals:
			var team: int = goal["team"]
			counted[team] += 1
			if goal["minute"] < last_minute or goal["minute"] > 90:
				sound = false
			last_minute = goal["minute"]
			var scorers: Array[String] = []
			for player in sides[1 - team if goal["own_goal"] else team].line_up():
				scorers.append(player.name)
			if not scorers.has(goal["scorer"]):
				sound = false
			if goal["own_goal"]:
				own_goals[team] += 1
		if not result.goals.is_empty():
			with_goals += 1
		for team in 2:
			if result.team_ids[team] != sides[team].id \
					or result.team_names[team] != sides[team].name:
				sound = false
			if counted[team] != result.score[team]:
				sound = false
			if result.shots[team] < result.score[team] - own_goals[team] \
					or result.passes[team] < 20:
				sound = false
			if result.yellow_cards[team] + result.red_cards[team] > result.fouls[team] \
					or result.red_cards[team] >= MatchSim.FORFEIT_SENT_OFF:
				sound = false
			if result.possession[team] < 0.2 or result.possession[team] > 0.8:
				sound = false
		if not is_equal_approx(result.possession[0] + result.possession[1], 1.0):
			sound = false
		if result.has_shootout() or result.extra_time:
			sound = false
		var expected_winner := -1 if result.score[0] == result.score[1] \
				else (0 if result.score[0] > result.score[1] else 1)
		if result.winner() != expected_winner:
			sound = false
	check(sound, "names, goals, scorers, shots, cards and possession fit together")
	check(with_goals > 300, "most matches have goals (%d of 400)" % with_goals)


func test_who_wins_the_ball_is_counted_as_in_a_match() -> void:
	var teams := _ranked()
	var rng := _rng(2)
	var won: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	for team in 2:
		won[team].resize(MatchSim.TEAM_SIZE)
	var whole := true
	for m in 1000:
		var result := QuickMatch.play(teams[m % 4], teams[28 + m % 4], rng)
		if result.length != 1.0 or result.balls_won[0].size() != MatchSim.TEAM_SIZE \
				or result.balls_won[1].size() != MatchSim.TEAM_SIZE:
			whole = false
			continue
		for team in 2:
			for i in MatchSim.TEAM_SIZE:
				won[team][i] += result.balls_won[team][i] / 1000.0
	check(whole, "every one of the twelve has a figure, for a match of the usual length")
	check(won[0][0] < 0.5 and won[0][4] > won[0][1] * 2.0 and won[1][5] > won[1][2] * 2.0,
			"goalkeepers hardly ever win the ball, and forwards most often")
	check(won[0][4] > won[1][4] and won[0][1] < won[1][1],
			"the forwards of a better team win more, and its defenders have less to do")


func test_the_position_in_the_formation_counts_and_not_the_one_at_home() -> void:
	# Six without a bench: whatever the formation, the same six play.
	var team := Report.shifted(_ranked()[7], 0.0).in_formation(Formation.Kind.TWO_ONE_TWO)
	team.players.resize(MatchSim.TEAM_SIZE)
	var fifth := team.players[Formation.FIFTH]
	var goals_of_fifth: Array[int] = []
	for kind: Formation.Kind in Formation.Kind.values():
		var side := team.in_formation(kind)
		check(side.players == team.players, "%s is played by the same six" % Formation.NAMES[kind])
		var rng := _rng(3)
		var won := PackedFloat32Array()
		won.resize(MatchSim.TEAM_SIZE)
		goals_of_fifth.append(0)
		for m in MATCHES:
			var result := QuickMatch.play(side, team, rng)
			for slot in MatchSim.TEAM_SIZE:
				won[slot] += float(result.balls_won[0][slot]) / MATCHES
			for goal in result.goals:
				if goal["team"] == 0 and not goal["own_goal"] and goal["scorer"] == fifth.name:
					goals_of_fifth[kind] += 1
		for slot in MatchSim.TEAM_SIZE:
			var usual := QuickMatch.BALLS_WON[Formation.role_at(kind, slot)]
			check_near(won[slot], usual, 0.2, "%s: place %d wins the balls that go with it" % [
					Formation.NAMES[kind], slot])
	print("    goals of the fifth man in 2-1-2, 3-2 and 2-3: %s" % [goals_of_fifth])
	check(goals_of_fifth[Formation.Kind.THREE_TWO] < goals_of_fifth[Formation.Kind.TWO_ONE_TWO]
			and goals_of_fifth[Formation.Kind.TWO_ONE_TWO]
			< goals_of_fifth[Formation.Kind.TWO_THREE], "the further in front he plays, the more "
			+ "goals the same man scores (%s)" % [goals_of_fifth])


func test_a_quick_result_follows_from_the_random_generator() -> void:
	var teams := TeamDatabase.built_in_teams()
	var texts: Array[String] = []
	for seed_value: int in [7, 7, 8]:
		var rng := _rng(seed_value)
		var text := ""
		for m in 10:
			text += JSON.stringify(QuickMatch.play(teams[m], teams[15 - m], rng).to_dict())
		texts.append(text)
	check(texts[0] == texts[1], "the same seed gives the same results")
	check(texts[0] != texts[2], "another seed gives other results")
	var copy := MatchResult.from_dict(JSON.parse_string(JSON.stringify(
			QuickMatch.play(teams[0], teams[1], _rng(3)).to_dict())))
	check(JSON.stringify(copy.to_dict()) == JSON.stringify(
			QuickMatch.play(teams[0], teams[1], _rng(3)).to_dict()),
			"a quick result survives being written down and read again")


func test_neither_team_is_at_home() -> void:
	var teams := _ranked()
	for pair: Array in [[0, 15], [3, 4], [9, 2]]:
		var first: TeamData = teams[pair[0]]
		var second: TeamData = teams[pair[1]]
		var one_way := QuickMatch.expected_goals(first, second)
		var other_way := QuickMatch.expected_goals(second, first)
		check(is_equal_approx(one_way[0], other_way[1])
				and is_equal_approx(one_way[1], other_way[0]),
				"%s scores as much away as at home against %s" % [first.name, second.name])
	var rng := _rng(2)
	var twin := Report.shifted(teams[7], 0.0)
	var wins := [0, 0]
	var goals := [0, 0]
	for m in MATCHES:
		var result := QuickMatch.play(teams[7], twin, rng)
		goals[0] += result.score[0]
		goals[1] += result.score[1]
		if result.winner() >= 0:
			wins[result.winner()] += 1
	print("    a team against its twin: %d home wins, %d away wins, goals %d:%d" % [
			wins[0], wins[1], goals[0], goals[1]])
	# The difference of two shares of about 38 % over 4000 matches scatters
	# by 1.4 points.
	check(absi(wins[0] - wins[1]) < 0.05 * MATCHES,
			"of two equal teams the home team does not win more often (%d against %d)" % wins)
	check(absi(goals[0] - goals[1]) < 0.1 * MATCHES,
			"and does not score more (%d against %d)" % goals)


func test_quick_results_follow_the_real_matches() -> void:
	var won_before := 0.0
	var goals_before := 0.0
	for row in REAL:
		var gap: float = row[0]
		var pairs := Report.pairs_for(gap)
		check(not pairs.is_empty(), "gap %.2f: there are pairs of teams that far apart" % gap)
		var quick := _measure(pairs, 100 + roundi(gap * 100.0))
		print("    gap %.2f: won %.3f, drawn %.3f, lost %.3f, goals %.2f : %.2f" % [gap,
				quick[0], quick[1], quick[2], quick[3], quick[4]])
		check_near(quick[0], row[1], SHARE_TOLERANCE, "gap %.2f: matches won" % gap)
		check_near(quick[1], row[2], SHARE_TOLERANCE, "gap %.2f: matches drawn" % gap)
		check_near(quick[2], row[3], SHARE_TOLERANCE, "gap %.2f: matches lost" % gap)
		check_near(quick[3], row[4], GOALS_TOLERANCE, "gap %.2f: goals scored" % gap)
		check_near(quick[4], row[5], GOALS_TOLERANCE, "gap %.2f: goals against" % gap)
		check(quick[0] > won_before and quick[3] > goals_before,
				"gap %.2f: the wider the gap, the more wins and goals" % gap)
		won_before = quick[0]
		goals_before = quick[3]


func test_goals_are_scored_by_those_who_shoot() -> void:
	var teams := TeamDatabase.built_in_teams()
	var marksman := Report.shifted(teams[4], 0.0).in_formation(Formation.Kind.TWO_ONE_TWO)
	marksman.players[4].attributes.shooting = 0.95
	marksman.players[5].attributes.shooting = 0.25
	var rng := _rng(4)
	var by_slot := [0, 0, 0, 0, 0, 0]
	var own_goals := 0
	var all_goals := 0
	for m in MATCHES:
		var result := QuickMatch.play(marksman, teams[m % 16], rng)
		for goal in result.goals:
			all_goals += 1
			if goal["own_goal"]:
				own_goals += 1
			elif goal["team"] == 0:
				for slot in MatchSim.TEAM_SIZE:
					if marksman.players[slot].name == goal["scorer"]:
						by_slot[slot] += 1
	print("    goals by place: %s, own goals %d of %d" % [by_slot, own_goals, all_goals])
	check(by_slot[4] + by_slot[5] > 3 * (by_slot[1] + by_slot[2]),
			"forwards score far more often than defenders (%s)" % [by_slot])
	check(by_slot[0] < by_slot[1] and by_slot[0] < by_slot[2],
			"the goalkeeper scores least often (%s)" % [by_slot])
	check(by_slot[3] > by_slot[1] and by_slot[3] > by_slot[2] and by_slot[3] < by_slot[4],
			"the midfielder more often than a defender, but not like a good forward (%s)"
			% [by_slot])
	check(by_slot[4] > 1.3 * by_slot[5],
			"the forward with the better shot scores more often (%d against %d)" % [
			by_slot[4], by_slot[5]])
	check(own_goals > 0 and own_goals < 0.08 * all_goals,
			"own goals happen, but rarely (%d of %d)" % [own_goals, all_goals])


func test_a_shoot_out_has_a_winner() -> void:
	var rng := _rng(5)
	var sound := true
	var first_wins := 0
	var beyond_five := 0
	var scored := 0
	for i in MATCHES:
		var penalties := QuickMatch.shootout(rng)
		var most: int = maxi(penalties[0], penalties[1])
		var least: int = mini(penalties[0], penalties[1])
		scored += most + least
		# Within five each the lead is three at most; after that it is one.
		if penalties.size() != 2 or most == least or most - least > 3 \
				or (most > QuickMatch.SHOOTOUT_PENALTIES and most - least != 1):
			sound = false
		if penalties[0] > penalties[1]:
			first_wins += 1
		if most > QuickMatch.SHOOTOUT_PENALTIES:
			beyond_five += 1
	print("    %d shoot-outs: the first team wins %d, %d go beyond five each, %.2f scored" % [
			MATCHES, first_wins, beyond_five, float(scored) / MATCHES])
	check(sound, "every shoot-out ends with one team ahead, and as soon as it is decided")
	check_between(float(first_wins) / MATCHES, 0.46, 0.54, "going first is no advantage")
	check(beyond_five > 0, "some shoot-outs go on after five penalties each")
	# At 74 % a shoot-out has 7.94 goals on average: 6.84 from the first five
	# each, and 29 % of them go on after that. Measured: 7.94.
	check_between(float(scored) / MATCHES, 7.8, 8.08, "about three of four penalties are scored")
	check(QuickMatch.shootout(_rng(9)) == QuickMatch.shootout(_rng(9)),
			"the same seed gives the same shoot-out")
	check(is_equal_approx(QuickMatch.PENALTY_SCORED, 0.74),
			"a penalty is scored as often as in a match")


func test_a_shoot_out_decides_a_level_match() -> void:
	var result := MatchResult.new()
	result.score = [2, 2]
	check(result.winner() == -1 and not result.has_shootout() and result.score_text() == "2:2",
			"a level match without a shoot-out is a draw")
	QuickMatch.settle(result, _rng(6))
	check(result.has_shootout() and result.winner() >= 0, "settled, it has a winner")
	check(result.winner() == (0 if result.shootout[0] > result.shootout[1] else 1),
			"the team that scored more penalties")
	check(result.score == [2, 2], "the penalties are not added to the score")
	check(result.score_text() == "2:2 (%d:%d on penalties)" % result.shootout,
			"and the score is written with them (%s)" % result.score_text())
	var copy := MatchResult.from_dict(JSON.parse_string(JSON.stringify(result.to_dict())))
	check(copy.shootout == result.shootout and copy.winner() == result.winner()
			and not copy.extra_time, "a shoot-out survives being written down and read again")
	var decided := MatchResult.new()
	decided.score = [1, 0]
	QuickMatch.settle(decided, _rng(6))
	check(not decided.has_shootout() and decided.winner() == 0,
			"a match with a winner is left alone")
	decided.shootout = [0, 5]
	check(decided.winner() == 0, "goals count before penalties")
	var level := MatchResult.new()
	level.shootout = [4, 4]
	check(level.winner() == -1, "a shoot-out that is level decides nothing")
	var extended := MatchResult.new()
	extended.score = [3, 3]
	extended.extra_time = true
	check(extended.score_text() == "3:3 after extra time", "extra time is written down as well")
	check(MatchResult.from_dict(JSON.parse_string(JSON.stringify(extended.to_dict()))).extra_time,
			"and survives being saved")
	var old := MatchResult.from_dict({"score": [1, 1]})
	check(not old.has_shootout() and not old.extra_time and old.winner() == -1,
			"a result saved before there were shoot-outs has none")
	check(not MatchResult.from_dict({"score": [1, 1], "shootout": [3]}).has_shootout(),
			"half a shoot-out is none")
