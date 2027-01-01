# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase


func _play(sim: MatchSim) -> void:
	var ticks := 0
	while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 40000:
		sim.tick()
		ticks += 1


## A copy of a team whose players all have the same ratings.
func _flat_team(source: TeamData, name: String, rating: float) -> TeamData:
	var team := TeamData.from_dict(source.to_dict())
	team.name = name
	team.id = TeamDatabase.make_id(name)
	for player in team.players:
		for attribute in PlayerAttributes.NAMES:
			player.attributes.set(attribute, rating)
	return team


func test_the_match_gets_the_players_of_the_two_teams() -> void:
	var database := TeamDatabase.new()
	var setup := MatchSetup.new(database.teams[2], database.teams[9])
	setup.half_seconds = 40.0
	setup.seed_value = 3
	setup.controls[1] = "p1"
	var sim := setup.create_sim()
	check(sim.half_seconds == 40.0, "the halves are as long as asked for")
	check(not sim.human_team[0] and sim.human_team[1], "the right team is played by a person")
	for team in 2:
		var six := setup.teams[team].line_up()
		for slot in MatchSim.TEAM_SIZE:
			var p := sim.players[team * MatchSim.TEAM_SIZE + slot]
			check(is_equal_approx(p.attributes.pace, six[slot].attributes.pace)
					and is_equal_approx(p.attributes.handling, six[slot].attributes.handling),
					"player %d has the ratings of %s" % [p.id, six[slot].name])
			check(p.attributes != six[slot].attributes, "player %d has his own copy of them" % p.id)


func test_the_same_seed_gives_the_same_match() -> void:
	var database := TeamDatabase.new()
	var scores: Array[String] = []
	for i in 2:
		var setup := MatchSetup.new(database.teams[0], database.teams[1])
		setup.half_seconds = 20.0
		setup.seed_value = 12
		var sim := setup.create_sim()
		_play(sim)
		scores.append("%s %s %s" % [sim.score, sim.shots, sim.passes])
	check(scores[0] == scores[1], "two matches from one seed end the same (%s, %s)" % scores)


func test_the_better_team_has_the_better_of_the_play() -> void:
	var database := TeamDatabase.new()
	var strong := _flat_team(database.teams[0], "Strong Side", 0.9)
	var weak := _flat_team(database.teams[1], "Weak Side", 0.35)
	var goals := [0, 0]
	var shots := [0, 0]
	for i in 8:
		var setup := MatchSetup.new(strong, weak) if i % 2 == 0 else MatchSetup.new(weak, strong)
		setup.half_seconds = 30.0
		setup.seed_value = 20 + i
		var sim := setup.create_sim()
		_play(sim)
		check(sim.phase == MatchSim.Phase.FULL_TIME, "match %d reaches full time" % i)
		for side in 2:
			goals[side] += sim.score[side if i % 2 == 0 else 1 - side]
			shots[side] += sim.shots[side if i % 2 == 0 else 1 - side]
	print("    strong against weak: goals %d:%d, shots %d:%d" % [goals[0], goals[1], shots[0], shots[1]])
	# Measured: 16 shots against 7, and 139 against 38 over 48 such matches.
	check(2 * shots[0] > 3 * shots[1], "the strong team shoots more often (%d against %d)" % shots)
	check(goals[0] >= goals[1], "and does not score less (%d against %d)" % goals)


func test_the_levels_of_the_setup_reach_the_computer() -> void:
	var database := TeamDatabase.new()
	var setup := MatchSetup.new(database.teams[0], database.teams[1])
	var sim := setup.create_sim()
	check(sim.brains[0].level == TeamBrain.Level.NORMAL and sim.brains[1].level
			== TeamBrain.Level.NORMAL, "a setup nobody changed has two normal teams")
	setup.levels = [0, 4]
	sim = setup.create_sim()
	check(sim.brains[0].level == TeamBrain.Level.BEGINNER and sim.brains[1].level
			== TeamBrain.Level.EXPERT, "each team plays at the level the setup gives it")
	check(sim.brains[0].reaction_time > sim.brains[1].reaction_time,
			"and thinks as long as that level does")
	setup.levels = [-3, 17]
	sim = setup.create_sim()
	check(sim.brains[0].level == TeamBrain.Level.BEGINNER and sim.brains[1].level
			== TeamBrain.Level.EXPERT, "a level there is not becomes the nearest one")


## A match that somebody has to win, with halves too short for a goal.
func test_the_result_carries_extra_time_and_the_shootout() -> void:
	var database := TeamDatabase.new()
	var setup := MatchSetup.new(database.teams[2], database.teams[9])
	setup.half_seconds = 3.0
	setup.needs_winner = true
	setup.seed_value = 11
	var sim := setup.create_sim()
	_play(sim)
	check(sim.phase == MatchSim.Phase.FULL_TIME and sim.shootout,
			"the match went to penalties (pick another seed if not)")
	var result := MatchResult.from_sim(sim, setup)
	check(result.extra_time, "the result says that extra time was played")
	check(result.has_shootout() and result.shootout == sim.shootout_score,
			"and has the score of the shoot-out (%s)" % [result.shootout])
	check(result.score == sim.score and result.score[0] == result.score[1],
			"which is no part of the score")
	check(result.winner() == sim.winner() and result.winner() >= 0, "it has a winner")
	check(result.score_text().ends_with("on penalties)"), "and says so: %s" % result.score_text())
	var back := MatchResult.from_dict(JSON.parse_string(JSON.stringify(result.to_dict())))
	check(back.extra_time and back.shootout == result.shootout and back.winner() == result.winner(),
			"saved and read again it is the same")
	var plain := MatchSetup.new(database.teams[2], database.teams[9])
	plain.half_seconds = 3.0
	plain.seed_value = 11
	var friendly := plain.create_sim()
	_play(friendly)
	var drawn := MatchResult.from_sim(friendly, plain)
	check(not drawn.extra_time and not drawn.has_shootout(),
			"a match that may end level has neither")


func test_the_result_is_read_off_the_match() -> void:
	var database := TeamDatabase.new()
	var setup := MatchSetup.new(database.teams[0], database.teams[15])
	setup.half_seconds = 60.0
	setup.seed_value = 10
	var sim := setup.create_sim()
	_play(sim)
	var result := MatchResult.from_sim(sim, setup)
	check(result.score == sim.score, "the score is the score of the match")
	check(result.team_ids[0] == "harbour-herons" and result.team_names[1] == "Underpass Echoes",
			"the teams are named")
	check(result.goals.size() == sim.score[0] + sim.score[1], "every goal is listed")
	check(result.goals.size() > 0, "the match had goals (pick another seed if not)")
	var count := [0, 0]
	var last_minute := 0
	for goal in result.goals:
		count[goal["team"]] += 1
		check(goal["minute"] >= last_minute and goal["minute"] >= 1 and goal["minute"] <= 90,
				"goals are in order and within ninety minutes (%d)" % goal["minute"])
		check(goal["scorer"] != "", "the scorer has a name")
		last_minute = goal["minute"]
	check(count[0] == sim.score[0] and count[1] == sim.score[1], "and counted for the right team")
	check(is_equal_approx(result.possession[0] + result.possession[1], 1.0),
			"the shares of possession add up")
	var won := Array(result.balls_won[0]) + Array(result.balls_won[1])
	check(won == Array(sim.balls_won) and won.size() == 2 * MatchSim.TEAM_SIZE
			and won.reduce(func(sum: int, one: int) -> int: return sum + one, 0)
			>= sim.tackles[0] + sim.tackles[1] and won.max() > 0,
			"how often everybody won the ball is that of the match (%s)" % [won])
	check_near(result.length, 60.0 / MatchResult.USUAL_HALF, 0.0001, "and so is its length")
	var read := MatchResult.from_dict(JSON.parse_string(JSON.stringify(result.to_dict())))
	check(read.balls_won == result.balls_won and is_equal_approx(read.length, result.length),
			"both can be read again")
	var earlier: Dictionary = JSON.parse_string(JSON.stringify(result.to_dict()))
	earlier.erase("balls_won")
	earlier.erase("length")
	read = MatchResult.from_dict(earlier)
	check(read.balls_won[0].is_empty() and read.length == 1.0 and read.score == result.score,
			"and a result of an earlier version does without them")
	check(result.winner() == (-1 if sim.score[0] == sim.score[1]
			else (0 if sim.score[0] > sim.score[1] else 1)), "the winner is the team with more goals")

	var parsed: Variant = JSON.parse_string(JSON.stringify(result.to_dict()))
	var copy := MatchResult.from_dict(parsed)
	check(JSON.stringify(copy.to_dict()) == JSON.stringify(result.to_dict()),
			"a result survives being written down and read again")


func test_teams_in_like_colours_do_not_wear_the_same() -> void:
	var database := TeamDatabase.new()
	var home := database.find("harbour-herons")
	var twin := TeamData.from_dict(home.to_dict())
	twin.name = "Harbour Twins"
	var kits := MatchSetup.new(home, twin).kits()
	check(TeamData.colour_distance(kits[0]["shirt"], kits[1]["shirt"]) > TeamData.KIT_CLASH,
			"the away team changes into its second kit")
	check(kits[0]["shirt"] == home.shirt, "the home team keeps its own")
	for first in database.teams:
		for second in database.teams:
			if first == second:
				continue
			var pair := MatchSetup.new(first, second).kits()
			var shirts: Array[Color] = [pair[0]["shirt"], pair[1]["shirt"],
					pair[0]["keeper_shirt"], pair[1]["keeper_shirt"]]
			var clash := false
			for a in 4:
				for b in range(a + 1, 4):
					if TeamData.colour_distance(shirts[a], shirts[b]) < TeamData.KIT_CLASH:
						clash = true
			check(not clash, "%s against %s: four shirts that can be told apart" % [
					first.name, second.name])
