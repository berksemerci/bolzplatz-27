# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The season of a player as one number: what his team and what he himself did
## for it, where the figures come from, and what it does over the years.

const OWN := "canalside-otters"


## A player with a season of twenty matches behind him.
func _player(role: PlayerSim.Role, goals := 0, conceded := 40, balls_won := 200,
		matches := 20) -> CareerPlayer:
	var person := CareerPlayer.new()
	person.data.role = role
	person.season_matches = matches
	person.season_length = matches
	person.season_goals = goals
	person.season_conceded = conceded
	person.season_balls_won = balls_won
	return person


## A division in which forwards score a goal in a match, teams let in two and
## defenders win ten balls. Midfielders score in every fourth match and win eight.
func _division() -> SeasonForm:
	var members: Array[CareerPlayer] = []
	for i in 8:
		var more := 1 if i % 2 == 0 else -1
		members.append(_player(PlayerSim.Role.KEEPER, 0, 40 + more * 10))
		members.append(_player(PlayerSim.Role.DEFENDER_LEFT, 1, 40 + more * 10, 200 + more * 50))
		members.append(_player(PlayerSim.Role.MIDFIELDER, 5 + more, 40, 160 + more * 40))
		members.append(_player(PlayerSim.Role.FORWARD_RIGHT, 20 + more * 5, 40))
		members.append(_player(PlayerSim.Role.FORWARD_LEFT, 0, 0, 0, 0))
	return SeasonForm.new(members)


func test_an_ordinary_season_is_worth_one() -> void:
	var division := _division()
	check_near(division.goals[CareerPlayer.Group.FORWARD], 1.0, 0.0001,
			"a forward scores a goal in a match")
	check_near(division.conceded, 2.0, 0.0001, "a team lets in two")
	check_near(division.balls_won[CareerPlayer.Group.DEFENDER], 10.0, 0.0001,
			"and a defender wins ten balls")
	for person in [_player(PlayerSim.Role.FORWARD_LEFT, 20), _player(PlayerSim.Role.KEEPER),
			_player(PlayerSim.Role.DEFENDER_RIGHT),
			_player(PlayerSim.Role.MIDFIELDER, 5, 40, 160)]:
		check_near((division.of(person, 4, 1.0) + division.of(person, 5, 1.0)) / 2.0, 1.0, 0.0001,
				"the average in the middle of the table is an ordinary season")
	check(SeasonForm.title(1.0) == "" and SeasonForm.title(1.2) == "Good season"
			and SeasonForm.title(0.8) == "Poor season", "and only the others have a name")


func test_a_good_team_and_a_good_season_count() -> void:
	var division := _division()
	var usual := _player(PlayerSim.Role.FORWARD_LEFT, 20)
	check(SeasonForm.team_score(1) == 1.0 and SeasonForm.team_score(8) == -1.0
			and SeasonForm.team_score(3) > SeasonForm.team_score(4), "every place counts")
	check_near(division.of(usual, 1, 1.0), 1.0 + SeasonForm.TEAM, 0.0001,
			"the champions learn faster")
	check_near(division.of(usual, 8, 1.0), 1.0 - SeasonForm.TEAM, 0.0001, "the last more slowly")
	var good: Array[CareerPlayer] = [_player(PlayerSim.Role.FORWARD_LEFT, 40),
			_player(PlayerSim.Role.DEFENDER_LEFT, 0, 20, 300),
			_player(PlayerSim.Role.KEEPER, 0, 20),
			_player(PlayerSim.Role.MIDFIELDER, 15, 40, 260)]
	var poor: Array[CareerPlayer] = [_player(PlayerSim.Role.FORWARD_LEFT, 2),
			_player(PlayerSim.Role.DEFENDER_LEFT, 0, 60, 100),
			_player(PlayerSim.Role.KEEPER, 0, 60),
			_player(PlayerSim.Role.MIDFIELDER, 0, 40, 60)]
	for i in good.size():
		check_near(division.of(good[i], 1, 1.0), SeasonForm.HIGHEST, 0.0001,
				"a scorer, a defender who wins balls, a goalkeeper who lets in little and a "
				+ "midfielder who does a bit of everything learn the fastest")
		check_near(division.of(poor[i], 8, 1.0), SeasonForm.LOWEST, 0.0001,
				"and those who did none of it the most slowly")
		check(division.of(good[i], 8, 1.0) > 1.0 and division.of(poor[i], 1, 1.0) <= 1.0,
				"his own season counts for more than that of his team")
	var hardly := _player(PlayerSim.Role.FORWARD_LEFT, 4, 0, 0, 2)
	check(division.of(hardly, 1, 0.1) < 1.05, "who hardly played has little of a good season")
	check(division.of(hardly, 8, 0.0) == 1.0 - SeasonForm.TEAM,
			"but a poor one of the team is his as well")
	check(division.of(_player(PlayerSim.Role.FORWARD_LEFT, 400), 1, 1.0) == SeasonForm.HIGHEST,
			"and nothing goes beyond the limits")


func test_a_midfielder_is_judged_by_his_goals_and_the_balls_he_won() -> void:
	var division := _division()
	check_near(division.goals[CareerPlayer.Group.MIDFIELDER], 0.25, 0.0001,
			"a midfielder scores in every fourth match")
	check_near(division.balls_won[CareerPlayer.Group.MIDFIELDER], 8.0, 0.0001,
			"and wins eight balls")
	var score := func(goals: int, balls_won: int, conceded := 40) -> float:
		return division.own_score(_player(PlayerSim.Role.MIDFIELDER, goals, conceded, balls_won))
	check_near(score.call(5, 160), 0.0, 0.0001, "who does as much as the others is one of them")
	check_near(score.call(20, 160), 0.5, 0.0001, "goals alone are half of a good season")
	check_near(score.call(5, 300), 0.5, 0.0001, "and so are the balls he wins")
	check_near(score.call(20, 300), 1.0, 0.0001, "the best has both")
	check_near(score.call(20, 50), 0.0, 0.0001, "one makes up for the other")
	check_near(score.call(0, 160), -0.5, 0.0001, "no goal at all is as poor as it gets")
	check(score.call(7, 160) > 0.0 and score.call(7, 160) < 0.2,
			"but two more than usual do not make a scorer of him")
	check(score.call(5, 160, 400) == 0.0, "what his team lets in is not laid at his door")
	check_near(score.call(20, CareerPlayer.UNKNOWN), 0.5, 0.0001,
			"and balls nobody has counted count for nothing")
	check(division.own_score(_player(PlayerSim.Role.MIDFIELDER, 20, 40, 160))
			< division.own_score(_player(PlayerSim.Role.DEFENDER_LEFT, 0, 20, 300)),
			"he is compared with midfielders and not with anybody else")


func test_a_season_that_is_not_known_changes_nothing() -> void:
	var division := _division()
	var old := _player(PlayerSim.Role.KEEPER, 0, CareerPlayer.UNKNOWN, CareerPlayer.UNKNOWN)
	check(division.own_score(old) == 0.0, "a goalkeeper of an earlier version had an ordinary one")
	old.data.role = PlayerSim.Role.DEFENDER_LEFT
	check(division.own_score(old) == 0.0, "and so had a defender")
	check(SeasonForm.new([old]).conceded == 0.0 and SeasonForm.new([]).goals.max() == 0.0
			and SeasonForm.new([]).of(old, 1, 1.0) == 1.0 + SeasonForm.TEAM,
			"without figures only the team counts")
	var values := {"id": 3, "season_matches": 7, "season_goals": 2, "matches": 7}
	var read := CareerPlayer.from_dict(values, PlayerData.new())
	check(read.season_conceded == CareerPlayer.UNKNOWN and read.form == 1.0
			and read.season_balls_won == CareerPlayer.UNKNOWN and read.season_length == 7.0,
			"a season that was saved without the figures is one without them")
	read = CareerPlayer.from_dict({"id": 3}, PlayerData.new())
	check(read.season_conceded == 0 and read.season_balls_won == 0,
			"but before the first match they are 0")
	read = CareerPlayer.from_dict({"id": 3, "form": 9.0, "season_conceded": -7}, PlayerData.new())
	check(read.form == SeasonForm.HIGHEST and read.season_conceded == CareerPlayer.UNKNOWN,
			"and nonsense stays within bounds")


func test_the_career_counts_what_a_season_is_judged_by() -> void:
	var career := Career.create(TeamDatabase.built_in_teams(), OWN, 6, "Test")
	var conceded := {}
	var won := {}
	var length := {}
	for day in 6:
		career.play_matchday(career.quick_result())
	for day in 6:
		for fixture in career.season.fixtures_of_matchday(day):
			for side in 2:
				var id: String = [fixture.home, fixture.away][side]
				conceded[id] = conceded.get(id, 0) + fixture.result.score[1 - side]
				length[id] = length.get(id, 0.0) + fixture.result.length
				for count in fixture.result.balls_won[side]:
					won[id] = won.get(id, 0) + count
	var sound := true
	var balls := 0
	for team in career.teams:
		var balls_of_team := 0
		for member in career.squad(team.id).slice(0, MatchSim.TEAM_SIZE):
			if member.season_conceded != conceded.get(team.id, 0) \
					or absf(member.season_length - length.get(team.id, 0.0)) > 0.0001:
				sound = false
			balls_of_team += member.season_balls_won
		for member in career.squad(team.id).slice(MatchSim.TEAM_SIZE):
			if member.season_conceded != 0 or member.season_balls_won != 0:
				sound = false
		if balls_of_team != won.get(team.id, 0):
			sound = false
		balls += balls_of_team
	check(sound and balls > 1000, "the six who started have the goals their team let in and the "
			+ "balls they won (%d balls)" % balls)


func test_good_seasons_do_not_run_away() -> void:
	var career := Career.create(TeamDatabase.built_in_teams(), "", 7, "Test")
	var forms: Array[float] = []
	var good := 0
	var poor := 0
	var best := 0.0
	for year in 15:
		while career.due() == Career.Stage.SEASON:
			career.finish_matchday()
		career.advance()
		for team in career.teams:
			for member in career.squad(team.id):
				forms.append(member.form)
				good += 1 if SeasonForm.title(member.form) == "Good season" else 0
				poor += 1 if SeasonForm.title(member.form) == "Poor season" else 0
				best = maxf(best, member.rating())
		career.finish_summer()
	var mean: float = forms.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0) \
			/ forms.size()
	check_near(mean, 1.0, 0.04, "seasons are ordinary on average")
	check_between(float(good) / forms.size(), 0.15, 0.4, "some are good")
	check_between(float(poor) / forms.size(), 0.15, 0.4, "and some are poor")
	check(best < 0.95, "and nobody becomes too good for the town (%.3f)" % best)
