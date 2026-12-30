# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Leagues and cups: fixtures, the table and its tie-breakers, the draw and
## the way through a cup, and saving both.


## So many teams that nobody has heard of, named "Team 01" and so on, or by
## `names`.
func _teams(count: int, names: Array[String] = []) -> Array[TeamData]:
	var teams: Array[TeamData] = []
	for i in count:
		var team := Competition.stand_in("team-%02d" % (i + 1))
		if i < names.size():
			team.name = names[i]
		teams.append(team)
	return teams


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## A result for a fixture with this score.
func _result(fixture: Fixture, home_goals: int, away_goals: int) -> MatchResult:
	var result := MatchResult.new()
	result.team_ids = [fixture.home, fixture.away]
	result.score = [home_goals, away_goals]
	return result


## Plays `home` against `away` in a league with this score.
func _play(league: League, home: int, away: int, home_goals: int, away_goals: int) -> void:
	var fixture := league.find_fixture(league.teams[home].id, league.teams[away].id)
	check(league.record(fixture, _result(fixture, home_goals, away_goals)),
			"%d against %d is recorded" % [home, away])


## The names of the teams from the top of the table down, in one string.
func _order(league: League) -> String:
	var names: Array[String] = []
	for row in league.table():
		names.append(league.team_name(row.team_id))
	return " ".join(names)


## A competition written to JSON and read again, as a dictionary.
func _through_json(values: Dictionary) -> Dictionary:
	var parsed: Variant = JSON.parse_string(JSON.stringify(values))
	check(parsed is Dictionary, "the saved competition is an object")
	return parsed if parsed is Dictionary else {}


## A database that holds exactly these teams.
func _database(teams: Array[TeamData]) -> TeamDatabase:
	var database := TeamDatabase.new()
	database.teams = teams.duplicate()
	return database


func test_a_league_needs_an_even_number_of_teams_from_four_up() -> void:
	for count: int in [0, 2, 3, 5, 7]:
		check(League.create("League", _teams(count)) == null, "%d teams make no league" % count)
	for count: int in [4, 6, 8, 16]:
		check(League.create("League", _teams(count)) != null, "%d teams make a league" % count)


func test_everybody_meets_everybody_once_at_home_and_once_away() -> void:
	for count: int in [4, 6, 8, 10, 16, 20]:
		var league := League.create("League", _teams(count))
		var label := "%d teams" % count
		check(league.round_count() == 2 * (count - 1), "%s: two rounds per opponent" % label)
		var meetings := {}
		var clean_rounds := true
		for r in league.round_count():
			var busy := {}
			var fixtures := league.fixtures(r)
			if fixtures.size() * 2 != count:
				clean_rounds = false
			for fixture in fixtures:
				if busy.has(fixture.home) or busy.has(fixture.away) or fixture.home == fixture.away:
					clean_rounds = false
				busy[fixture.home] = true
				busy[fixture.away] = true
				var key := fixture.home + " v " + fixture.away
				meetings[key] = meetings.get(key, 0) + 1
			if busy.size() != count:
				clean_rounds = false
		check(clean_rounds, "%s: everybody plays exactly once in every round" % label)
		var once_each := meetings.size() == count * (count - 1)
		for key: String in meetings:
			if meetings[key] != 1:
				once_each = false
		check(once_each, "%s: every team is at home to every other exactly once" % label)


func test_the_first_half_of_a_league_is_a_round_of_everybody() -> void:
	var league := League.create("League", _teams(8))
	var pairs := {}
	for r in 7:
		for fixture in league.fixtures(r):
			var ids := [fixture.home, fixture.away]
			ids.sort()
			pairs["%s %s" % ids] = true
	check(pairs.size() == 28, "after seven rounds every pair of eight has met once (%d)"
			% pairs.size())


func test_home_and_away_matches_take_turns() -> void:
	for count: int in [4, 6, 8, 10, 16, 20]:
		var league := League.create("League", _teams(count), _rng(count))
		var longest := 0
		var repeats := 0
		var uneven := false
		for team in league.teams:
			var at_home := 0
			var at_home_in_first_half := 0
			var run := 0
			var last := ""
			var played := 0
			for fixture in league.fixtures_of(team.id):
				var place := "home" if fixture.home == team.id else "away"
				run = run + 1 if place == last else 1
				if run > 1:
					repeats += 1
				longest = maxi(longest, run)
				last = place
				if place == "home":
					at_home += 1
					if played < count - 1:
						at_home_in_first_half += 1
				played += 1
			if played != 2 * (count - 1) or at_home != count - 1:
				uneven = true
			@warning_ignore("integer_division")
			if at_home_in_first_half < (count - 2) / 2 or at_home_in_first_half > count / 2:
				uneven = true
		check(not uneven, "%d teams: as many matches at home as away, in each half too" % count)
		check(longest == 2, "%d teams: nobody is at home or away three times in a row (%d)" % [
				count, longest])
		# Measured: 2 * count for eight teams and more, less for fewer.
		check(repeats <= 2 * count, "%d teams: two in a row is rare (%d times in %d matches)" % [
				count, repeats, 2 * count * (count - 1)])


func test_the_fixture_list_follows_the_random_generator() -> void:
	var teams := _teams(8)
	var first := League.create("League", teams, _rng(5))
	var again := League.create("League", teams, _rng(5))
	var other := League.create("League", teams, _rng(6))
	var plain := League.create("League", teams)
	check(JSON.stringify(first.to_dict()) == JSON.stringify(again.to_dict()),
			"the same seed gives the same fixtures")
	check(JSON.stringify(first.to_dict()) != JSON.stringify(other.to_dict()),
			"another seed gives other fixtures")
	check(plain.fixtures(0)[0].home == teams[0].id and plain.fixtures(0)[0].away == teams[7].id,
			"without a generator the teams keep their order")
	check(first.team_ids() == plain.team_ids(), "the list of teams is the same either way")


func test_the_table_counts_matches_goals_and_points() -> void:
	var league := League.create("League", _teams(4, ["Ash", "Birch", "Cedar", "Dogwood"]))
	check(_order(league) == "Ash Birch Cedar Dogwood", "before the first match the names decide")
	_play(league, 0, 1, 3, 1)
	_play(league, 2, 3, 2, 2)
	_play(league, 1, 2, 0, 1)
	var rows := {}
	for row in league.table():
		rows[league.team_name(row.team_id)] = row
	var ash: League.Row = rows["Ash"]
	var birch: League.Row = rows["Birch"]
	var cedar: League.Row = rows["Cedar"]
	var dogwood: League.Row = rows["Dogwood"]
	check(ash.played == 1 and ash.won == 1 and ash.drawn == 0 and ash.lost == 0,
			"a win is a win")
	check(ash.goals_for == 3 and ash.goals_against == 1 and ash.goal_difference() == 2,
			"goals for and against are counted")
	check(ash.points() == 3 and dogwood.points() == 1 and birch.points() == 0,
			"three points for a win, one for a draw, none for a defeat")
	check(birch.played == 2 and birch.lost == 2 and birch.goal_difference() == -3,
			"two defeats are two defeats")
	check(cedar.played == 2 and cedar.won == 1 and cedar.drawn == 1 and cedar.points() == 4,
			"a win and a draw are four points")
	check(_order(league) == "Cedar Ash Dogwood Birch",
			"the table is in order (%s)" % _order(league))
	check(cedar.position == 1 and birch.position == 4, "and every row knows its place")
	check(league.position_of(league.teams[0].id) == 2 and league.position_of("nobody") == 0,
			"a team can be asked for its place")
	check(league.standings()[0] == league.teams[2].id, "the standings are the ids in that order")


func test_points_come_before_goal_difference() -> void:
	var league := League.create("League", _teams(4, ["Ash", "Birch", "Cedar", "Dogwood"]))
	_play(league, 1, 2, 1, 0)
	_play(league, 1, 3, 1, 0)
	_play(league, 0, 2, 5, 0)
	check(_order(league).begins_with("Birch Ash"),
			"six points beat three with more goals (%s)" % _order(league))


func test_goal_difference_comes_before_goals_scored() -> void:
	var league := League.create("League", _teams(4, ["Ash", "Birch", "Cedar", "Dogwood"]))
	_play(league, 1, 2, 2, 0)
	_play(league, 0, 3, 4, 3)
	check(_order(league).begins_with("Birch Ash"),
			"two goals better beats one goal better (%s)" % _order(league))


func test_goals_scored_come_before_the_match_between_the_two() -> void:
	var league := League.create("League", _teams(4, ["Ash", "Birch", "Cedar", "Dogwood"]))
	# Ash beat Birch, but Birch has scored more with the same points and difference.
	_play(league, 0, 1, 1, 0)
	_play(league, 1, 2, 4, 2)
	var rows := league.table()
	check(rows[0].points() == rows[1].points()
			and rows[0].goal_difference() == rows[1].goal_difference()
			and rows[0].goals_for != rows[1].goals_for,
			"two teams are level on points and difference, not on goals")
	check(_order(league) == "Birch Ash Dogwood Cedar",
			"more goals scored come first (%s)" % _order(league))


func test_the_match_between_two_level_teams_decides() -> void:
	var league := League.create("League", _teams(4, ["Ash", "Birch", "Cedar", "Dogwood"]))
	_play(league, 1, 0, 1, 0)
	_play(league, 2, 1, 1, 0)
	_play(league, 0, 3, 1, 0)
	var rows := league.table()
	check(rows[1].is_level_with(rows[2]), "two teams are level on points, difference and goals")
	check(_order(league) == "Cedar Birch Ash Dogwood",
			"the one that beat the other is above it (%s)" % _order(league))


func test_three_level_teams_are_ordered_by_the_matches_between_them() -> void:
	var league := League.create("League", _teams(4, ["Ash", "Birch", "Cedar", "Dogwood"]))
	_play(league, 0, 1, 2, 0)
	_play(league, 1, 2, 1, 0)
	_play(league, 2, 0, 1, 0)
	_play(league, 3, 0, 3, 0)
	_play(league, 3, 1, 2, 1)
	_play(league, 3, 2, 3, 1)
	var rows := league.table()
	check(rows[1].is_level_with(rows[2]) and rows[2].is_level_with(rows[3]),
			"three teams are level on points, difference and goals")
	check(_order(league) == "Dogwood Ash Cedar Birch",
			"their own little table decides (%s)" % _order(league))


func test_the_name_decides_when_nothing_else_does() -> void:
	# The ids say otherwise: the first team has the last name.
	var league := League.create("League", _teams(4, ["Zebra", "Yak", "Walrus", "Aardvark"]))
	_play(league, 0, 1, 1, 0)
	_play(league, 1, 0, 1, 0)
	check(_order(league) == "Yak Zebra Aardvark Walrus",
			"teams that cannot be told apart stand in the order of the alphabet (%s)"
			% _order(league))


func test_a_league_only_takes_the_results_of_its_own_fixtures() -> void:
	var league := League.create("League", _teams(4))
	var other := League.create("Other", _teams(4))
	var fixture := league.fixtures(0)[0]
	check(not league.record(fixture, null), "no result is no result")
	check(not league.record(fixture, _result(league.fixtures(0)[1], 1, 0)),
			"the result of another match is refused")
	var turned := MatchResult.new()
	turned.team_ids = [fixture.away, fixture.home]
	check(not league.record(fixture, turned), "home and away must not be swapped")
	check(not league.record(other.fixtures(0)[0], _result(other.fixtures(0)[0], 1, 0)),
			"the fixture of another league is refused")
	check(not fixture.is_played(), "nothing of this was written down")
	check(league.record(fixture, _result(fixture, 2, 1)), "the right result is taken")
	check(not league.record(fixture, _result(fixture, 0, 0)), "but not a second time")
	check(fixture.result.score == [2, 1] and fixture.winner_id() == fixture.home
			and fixture.loser_id() == fixture.away and fixture.goals_of(fixture.away) == 1,
			"and the fixture knows how it ended")


func test_a_league_is_played_round_by_round() -> void:
	var teams: Array[TeamData] = TeamDatabase.built_in_teams().slice(0, 6)
	var league := League.create("League", teams, _rng(1))
	var own := teams[2].id
	var rng := _rng(11)
	check(league.current_round() == 0 and not league.is_over(), "it starts with the first round")
	check(league.champion_id() == "", "and without a champion")
	var first := league.next_fixture(own)
	check(first != null and first.involves(own) and league.round_of(first) == 0,
			"the first fixture of a team is in the first round")
	var played := league.play_round(0, rng, own)
	check(played.size() == 2 and not first.is_played(),
			"the other two matches of the round get a quick result")
	check(league.current_round() == 0 and not league.is_round_played(0),
			"the round is open until the last match is played")
	check(league.play_round(0, rng, own).is_empty(), "playing the round again changes nothing")
	check(league.record(first, QuickMatch.play(league.team(first.home), league.team(first.away),
			rng)), "the match of the team is recorded")
	check(league.current_round() == 1 and league.is_round_played(0), "then the next round is on")
	check(league.round_of(league.next_fixture(own)) == 1, "and the team's next fixture is in it")
	for r in range(1, league.round_count()):
		league.play_round(r, rng)
	check(league.is_over() and league.current_round() == league.round_count(),
			"after the last round the league is over")
	check(league.next_fixture(own) == null, "nobody has a fixture left")
	var table := league.table()
	check(league.champion_id() == table[0].team_id, "the team at the top is the champion")
	var games := 0
	var goals_for := 0
	var goals_against := 0
	for row in table:
		games += row.played
		goals_for += row.goals_for
		goals_against += row.goals_against
		check(row.played == 10 and row.won + row.drawn + row.lost == 10,
				"%s has played ten matches" % league.team_name(row.team_id))
	check(games == 60 and goals_for == goals_against, "every goal scored is a goal conceded")
	for i in range(1, table.size()):
		check(table[i - 1].is_ahead_of(table[i]) or table[i - 1].is_level_with(table[i]),
				"place %d is not worse than place %d" % [i, i + 1])


func test_a_league_survives_being_saved_in_the_middle_of_a_round() -> void:
	var database := _database(TeamDatabase.built_in_teams())
	var league := League.create("First Division", database.teams.slice(0, 8), _rng(3))
	var rng := _rng(21)
	for r in 5:
		league.play_round(r, rng)
	# Half of the sixth round.
	for fixture: Fixture in league.fixtures(5).slice(0, 2):
		fixture.result = QuickMatch.play(league.team(fixture.home), league.team(fixture.away), rng)
	var saved := _through_json(league.to_dict())
	var copy := League.from_dict(saved, database)
	check(copy != null, "the league can be read again")
	if copy == null:
		return
	check(copy.name == "First Division" and copy.team_ids() == league.team_ids(),
			"it has its name and its teams")
	check(copy.current_round() == 5 and copy.fixtures(5)[1].is_played()
			and not copy.fixtures(5)[2].is_played(), "and stands in the middle of the sixth round")
	check(JSON.stringify(copy.to_dict()) == JSON.stringify(league.to_dict()),
			"written down again it is the same")
	check(copy.standings() == league.standings(), "the table is the same")
	var rng_of_copy := _rng(77)
	var rng_of_original := _rng(77)
	for r in range(5, league.round_count()):
		league.play_round(r, rng_of_original)
		copy.play_round(r, rng_of_copy)
	check(copy.is_over() and JSON.stringify(copy.to_dict()) == JSON.stringify(league.to_dict()),
			"played on with the same seed, both end the same")


func test_a_league_whose_team_is_gone_can_still_be_read() -> void:
	var teams: Array[TeamData] = TeamDatabase.built_in_teams().slice(0, 4)
	var league := League.create("League", teams, _rng(2))
	var rng := _rng(4)
	league.play_round(0, rng)
	var saved := _through_json(league.to_dict())
	var gone := teams[1]
	var copy := League.from_dict(saved, _database([teams[0], teams[2], teams[3]]))
	check(copy != null, "the league can be read without the team")
	if copy == null:
		return
	var stand_in := copy.team(gone.id)
	check(stand_in != null and stand_in != gone and stand_in.id == gone.id,
			"somebody stands in for the team that is gone")
	check(stand_in.problem() == "" and stand_in.name == gone.name,
			"the stand-in can play and is called by the id of the team (%s)" % stand_in.name)
	check(copy.standings().size() == 4, "the table still has four rows")
	for r in range(1, copy.round_count()):
		copy.play_round(r, rng)
	check(copy.is_over(), "and the league can be played to its end")
	check(League.from_dict(saved, null) != null, "even with no teams at all to look them up in")


func test_what_is_not_a_league_is_not_read_as_one() -> void:
	var database := _database(TeamDatabase.built_in_teams())
	check(League.from_dict({}, database) == null, "nothing is no league")
	check(League.from_dict({"teams": "all", "rounds": 3}, database) == null,
			"values of the wrong kind are no league")
	var teams := ["a", "b", "c", "d"]
	check(League.from_dict({"teams": teams, "rounds": [[{"home": "a", "away": "x"}]]},
			database) == null, "a fixture of a team that is not in the league is not read")
	check(League.from_dict({"teams": teams, "rounds": [[7]]}, database) == null,
			"a fixture that is a number is not read")


func test_a_cup_is_for_four_eight_sixteen_or_thirty_two_teams() -> void:
	for count: int in [0, 2, 3, 6, 12, 24, 64]:
		check(Cup.create("Cup", _teams(count), _rng(1)) == null, "%d teams make no cup" % count)
	for count: int in [4, 8, 16, 32]:
		check(Cup.create("Cup", _teams(count), _rng(1)) != null, "%d teams make a cup" % count)


func test_the_rounds_of_a_cup_have_their_names() -> void:
	var names := {
		4: "Semi-final, Final",
		8: "Quarter-final, Semi-final, Final",
		16: "Round of 16, Quarter-final, Semi-final, Final",
		32: "Round of 32, Round of 16, Quarter-final, Semi-final, Final"}
	for count: int in names:
		var cup := Cup.create("Cup", _teams(count), _rng(1))
		var found: Array[String] = []
		for r in cup.round_count():
			found.append(cup.round_name(r))
		check(", ".join(found) == names[count], "%d teams: %s" % [count, ", ".join(found)])
		check(cup.round_name(cup.round_count()) == "", "there is no round after the final")


func test_the_draw_follows_the_random_generator() -> void:
	var teams := _teams(16)
	var cup := Cup.create("Cup", teams, _rng(8))
	var again := Cup.create("Cup", teams, _rng(8))
	var drawn := {}
	for fixture in cup.fixtures(0):
		drawn[fixture.home] = true
		drawn[fixture.away] = true
		check(fixture.is_drawn() and not fixture.is_played(), "a tie of the first round is drawn")
	check(cup.fixtures(0).size() == 8 and drawn.size() == 16,
			"every team is drawn exactly once in the first round")
	check(cup.draw == again.draw, "the same seed gives the same draw")
	var different := 0
	for seed_value in range(1, 21):
		if Cup.create("Cup", teams, _rng(100 + seed_value)).draw != cup.draw:
			different += 1
	check(different == 20, "other seeds give other draws (%d of 20)" % different)
	var met := {}
	for seed_value in 200:
		var other := Cup.create("Cup", teams, _rng(seed_value))
		met[other.next_fixture(teams[0].id).opponent_of(teams[0].id)] = true
	check(met.size() == 15, "over many draws a team meets every other one (%d)" % met.size())
	for r in range(1, cup.round_count()):
		for fixture in cup.fixtures(r):
			check(not fixture.is_drawn() and fixture.home == "" and fixture.away == "",
					"the later rounds are open")
	check(cup.current_round() == 0 and not cup.is_over() and cup.winner_id() == "",
			"the cup starts with its first round and without a winner")


func test_winners_go_through_and_losers_go_out() -> void:
	var cup := Cup.create("Cup", TeamDatabase.built_in_teams(), _rng(4))
	var rng := _rng(40)
	for r in cup.round_count():
		check(cup.current_round() == r, "round %d is on" % r)
		var in_it := 16 >> r
		var played := cup.play_round(r, rng)
		check(played.size() == in_it, "%s: %d ties are played" % [cup.round_name(r), in_it])
		var still_in := 0
		for team in cup.teams:
			if cup.is_in(team.id):
				still_in += 1
		check(still_in == in_it, "%s: %d teams are left" % [cup.round_name(r), in_it])
		for i in played.size():
			var tie := played[i]
			var winner := tie.winner_id()
			check(winner != "" and tie.loser_id() != "", "every tie has a winner")
			check(cup.knocked_out_in(tie.loser_id()) == r and not cup.is_in(tie.loser_id())
					and cup.next_fixture(tie.loser_id()) == null,
					"the loser is out and has no tie left")
			check(cup.reached(tie.loser_id()) == cup.round_name(r), "and that is how far he got")
			if r + 1 < cup.round_count():
				@warning_ignore("integer_division")
				var next := cup.fixtures(r + 1)[i / 2]
				check(next.involves(winner) and next.is_drawn()
						and cup.next_fixture(winner) == next,
						"the winner is in the right tie of the next round")
				check(cup.reached(winner) == "", "and has not gone out anywhere yet")
	check(cup.is_over() and cup.current_round() == cup.round_count(), "after the final it is over")
	var winner := cup.winner_id()
	check(winner != "" and cup.is_in(winner) and cup.knocked_out_in(winner) == -1
			and cup.reached(winner) == "Winner", "the winner of the final wins the cup")
	check(cup.fixtures_of(winner).size() == 5, "after five ties")
	check(cup.next_fixture(winner) == null, "and has nothing left to play")


func test_a_tie_needs_a_winner() -> void:
	var cup := Cup.create("Cup", _teams(4), _rng(2))
	var tie := cup.fixtures(0)[0]
	var level := _result(tie, 1, 1)
	check(not cup.record(tie, level) and not tie.is_played(), "a level result is refused")
	level.shootout = [3, 3]
	check(not cup.record(tie, level), "and so is a level shoot-out")
	level.shootout = [3, 4]
	check(cup.record(tie, level), "with a shoot-out it is taken")
	check(tie.winner_id() == tie.away and cup.knocked_out_in(tie.home) == 0,
			"the team that won the shoot-out goes through")
	check(cup.fixtures(1)[0].involves(tie.away) and not cup.fixtures(1)[0].is_drawn(),
			"and waits in the final for its opponent")
	check(cup.next_fixture(tie.away) == null, "which nobody knows yet")
	check(not cup.record(cup.fixtures(1)[0], _result(cup.fixtures(1)[0], 1, 0)),
			"a tie with an open place cannot be played")
	var other := cup.fixtures(0)[1]
	check(cup.record(other, _result(other, 2, 0)), "the second semi-final is played")
	var final := cup.fixtures(1)[0]
	check(final.is_drawn() and final.involves(tie.away) and final.involves(other.home),
			"then the final is drawn")
	check(not cup.record(tie, _result(tie, 1, 0)), "a tie is not played twice")


func test_whoever_was_away_is_at_home_next_time() -> void:
	var cup := Cup.create("Cup", _teams(4), _rng(2))
	var upper := cup.fixtures(0)[0]
	var lower := cup.fixtures(0)[1]
	cup.record(upper, _result(upper, 1, 0))
	cup.record(lower, _result(lower, 0, 1))
	var final := cup.fixtures(1)[0]
	check(final.home == lower.away and final.away == upper.home,
			"the winner who was away is at home in the final")
	var second := Cup.create("Cup", _teams(4), _rng(2))
	upper = second.fixtures(0)[0]
	lower = second.fixtures(0)[1]
	second.record(lower, _result(lower, 1, 0))
	second.record(upper, _result(upper, 1, 0))
	final = second.fixtures(1)[0]
	check(final.home == upper.home and final.away == lower.home,
			"of two who were both at home, the one from the upper tie is at home")


func test_a_cup_round_can_be_played_around_one_tie() -> void:
	var cup := Cup.create("Cup", TeamDatabase.built_in_teams().slice(0, 8), _rng(6))
	var own := cup.teams[5].id
	var rng := _rng(60)
	var tie := cup.next_fixture(own)
	check(tie != null and cup.round_of(tie) == 0, "the team has a tie in the first round")
	check(cup.play_round(0, rng, own).size() == 3 and not tie.is_played(),
			"the other three ties are played")
	check(cup.current_round() == 0, "the round waits for the last tie")
	var open := 0
	for fixture in cup.fixtures(1):
		if not fixture.is_drawn():
			open += 1
	check(open == 1, "one semi-final is not drawn yet")
	check(cup.play_round(1, rng).size() == 1, "only the semi-final that is drawn can be played")
	var result := QuickMatch.play(cup.team(tie.home), cup.team(tie.away), rng)
	QuickMatch.settle(result, rng)
	check(cup.record(tie, result), "the tie is played")
	check(cup.play_round(1, rng).size() == 1 and cup.current_round() == 2,
			"then the other semi-final can be played, and the final is on")


func test_a_cup_survives_being_saved_in_the_middle_of_a_round() -> void:
	var database := _database(TeamDatabase.built_in_teams())
	var cup := Cup.create("Town Cup", database.teams, _rng(9))
	var rng := _rng(90)
	cup.play_round(0, rng)
	for tie: Fixture in cup.fixtures(1).slice(0, 2):
		var result := QuickMatch.play(cup.team(tie.home), cup.team(tie.away), rng)
		QuickMatch.settle(result, rng)
		check(cup.record(tie, result), "a quarter-final is played")
	var copy := Cup.from_dict(_through_json(cup.to_dict()), database)
	check(copy != null, "the cup can be read again")
	if copy == null:
		return
	check(copy.name == "Town Cup" and copy.draw == cup.draw and copy.team_ids() == cup.team_ids(),
			"it has its name, its teams and its draw")
	check(copy.current_round() == 1 and copy.fixtures(1)[1].is_played()
			and not copy.fixtures(1)[2].is_played(),
			"and stands in the middle of the quarter-finals")
	check(JSON.stringify(copy.to_dict()) == JSON.stringify(cup.to_dict()),
			"written down again it is the same")
	var rng_of_copy := _rng(17)
	var rng_of_original := _rng(17)
	for r in range(1, cup.round_count()):
		cup.play_round(r, rng_of_original)
		copy.play_round(r, rng_of_copy)
	check(copy.is_over() and copy.winner_id() == cup.winner_id()
			and JSON.stringify(copy.to_dict()) == JSON.stringify(cup.to_dict()),
			"played on with the same seed, both end the same")


func test_a_cup_whose_team_is_gone_can_still_be_read() -> void:
	var teams: Array[TeamData] = TeamDatabase.built_in_teams().slice(0, 4)
	var cup := Cup.create("Cup", teams, _rng(3))
	var saved := _through_json(cup.to_dict())
	var copy := Cup.from_dict(saved, _database(teams.slice(1)))
	check(copy != null, "the cup can be read without the team")
	if copy == null:
		return
	check(copy.has_team(teams[0].id) and copy.team(teams[0].id) != teams[0],
			"somebody stands in for the team that is gone")
	var rng := _rng(5)
	for r in copy.round_count():
		copy.play_round(r, rng)
	check(copy.is_over() and copy.winner_id() != "", "and the cup can be played to its end")
	check(Cup.from_dict({}, _database(teams)) == null, "nothing is no cup")
	saved["rounds"] = [saved["rounds"][0]]
	check(Cup.from_dict(saved, _database(teams)) == null, "a cup without its final is no cup")
