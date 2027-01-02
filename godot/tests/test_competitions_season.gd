# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## A season of four divisions and a cup: what comes next for the person's
## team, the end of the season, promotion and relegation, and saving.

const OWN := "canalside-otters"


func _season(seed_value := 1, own := OWN) -> Season:
	return Season.create(TeamDatabase.built_in_teams(), own, seed_value)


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


## A result in which the person's team wins or loses 3:0.
func _decided(season: Season, own_wins: bool) -> MatchResult:
	var fixture := season.next_fixture()
	var home_wins := (fixture.home == season.own_id) == own_wins
	return _result(fixture, 3 if home_wins else 0, 0 if home_wins else 3)


## Plays the season on until matchday `until` is next, or to its end. The
## matches of the person's team get their results from `own_rng`.
func _play_on(season: Season, own_rng: RandomNumberGenerator, until := 1000) -> void:
	while not season.is_over() and season.day < until:
		if season.awaits_result():
			var setup := season.next_setup()
			season.record_result(QuickMatch.play(setup.teams[0], setup.teams[1], own_rng))
		season.finish_matchday()


func _text(season: Season) -> String:
	return JSON.stringify(season.to_dict())


## The season written to JSON and read again.
func _copy(season: Season, database: TeamDatabase = null) -> Season:
	var parsed: Variant = JSON.parse_string(_text(season))
	check(parsed is Dictionary, "the saved season is an object")
	if not parsed is Dictionary:
		return null
	return Season.from_dict(parsed, database if database != null else TeamDatabase.new())


func test_a_season_has_four_divisions_and_a_cup() -> void:
	var season := _season()
	check(season != null and season.number == 1 and season.day == 0 and season.history.is_empty(),
			"the first season starts at its first matchday and without a past")
	var names := PackedStringArray()
	for league in season.divisions:
		names.append(league.name)
		check(league.teams.size() == 8 and league.round_count() == 14,
				"the %s has eight teams that play fourteen rounds" % league.name)
	check(", ".join(names) == "Champions Division, First Division, Second Division, Third Division",
			"there are four divisions (%s)" % ", ".join(names))
	for i in range(1, season.divisions.size()):
		var weakest_above := 1.0
		var strongest_below := 0.0
		for team in season.divisions[i - 1].teams:
			weakest_above = minf(weakest_above, team.rating())
		for team in season.divisions[i].teams:
			strongest_below = maxf(strongest_below, team.rating())
		check(weakest_above >= strongest_below, "whoever starts in the %s is better than those "
				% names[i - 1] + "below (%.3f, %.3f)" % [weakest_above, strongest_below])
	check(season.cup.name == "Town Cup" and season.cup.teams.size() == 32
			and season.cup.round_name(0) == "Round of 32", "all thirty-two play in the cup")
	for team in TeamDatabase.built_in_teams():
		check(season.division_of(team.id) >= 0 and season.cup.has_team(team.id)
				and season.team(team.id) != null and season.team_name(team.id) == team.name,
				"%s plays in a division and in the cup" % team.name)
	check(season.own_id == OWN and season.own_league() == season.divisions[season.division_of(OWN)],
			"the person's team has its league")
	check(season.division_of("nobody") == -1 and season.team("nobody") == null
			and season.team_name("nobody") == "", "a team that does not exist plays nowhere")
	var nobodys := _season(1, "nobody")
	check(nobodys.own_id == "" and nobodys.own_league() == null,
			"a team that does not exist cannot be the person's own")
	check(Season.create(TeamDatabase.built_in_teams().slice(0, 16), OWN, 1) == null,
			"sixteen teams make no season")


func test_a_team_can_start_at_the_bottom_however_good_it_is() -> void:
	var usual := _season(1, "harbour-herons")
	check(usual.division_of("harbour-herons") == 0, "the best team starts at the top")
	var season := Season.create(TeamDatabase.built_in_teams(), "harbour-herons", 1, true)
	check(season.division_of("harbour-herons") == 3 and season.own_id == "harbour-herons",
			"unless it has to work its way up")
	var ranked := Season.ranking(TeamDatabase.built_in_teams())
	check(ranked[0].id == "harbour-herons", "the ranking has the best team first")
	for i in range(1, ranked.size()):
		check(ranked[i - 1].rating() >= ranked[i].rating(), "and goes on by rating")
		@warning_ignore("integer_division")
		check(season.division_of(ranked[i].id) == (i - 1) / 8,
				"everybody else moves up a place (%s)" % ranked[i].name)
	for league in season.divisions:
		check(league.teams.size() == 8, "and there are eight teams everywhere")


func test_who_goes_up_and_down_where() -> void:
	var up: Array[int] = []
	var down: Array[int] = []
	for division in 4:
		up.append(Season.going_up(division))
		down.append(Season.going_down(division))
	check(up == ([0, 2, 2, 2] as Array[int]), "two go up, but not from the best division")
	check(down == ([2, 2, 2, 0] as Array[int]), "two go down, but not from the last one")


func test_the_cup_is_played_between_the_rounds_of_the_league() -> void:
	var season := _season()
	check(season.matchday_count() == 19, "fourteen rounds and five cup rounds are nineteen days")
	var league_rounds: Array[int] = []
	var cup_rounds: Array[int] = []
	var two_cup_days_in_a_row := false
	for matchday in season.matchday_count():
		if season.is_cup_day(matchday):
			cup_rounds.append(season.round_of_matchday(matchday))
			if season.is_cup_day(matchday - 1):
				two_cup_days_in_a_row = true
		else:
			league_rounds.append(season.round_of_matchday(matchday))
	check(str(league_rounds) == str(range(14)), "the league rounds are in order")
	check(str(cup_rounds) == str(range(5)), "and so are the cup rounds")
	check(not season.is_cup_day(0) and not season.is_cup_day(18) and not two_cup_days_in_a_row,
			"the season starts and ends with the league, and no two cup days follow each other")
	check(season.matchday_title(0) == "Champions Division, round 1 of 14",
			"a league day has its title (%s)" % season.matchday_title(0))
	check(season.matchday_title(2) == "Town Cup, round of 32" and season.is_cup_day(2),
			"a cup day has its title (%s)" % season.matchday_title(2))
	check(season.matchday_title(15) == "Town Cup, final", "the final too (%s)"
			% season.matchday_title(15))
	check(season.matchday_title(19) == "" and season.round_of_matchday(-1) == -1
			and season.fixtures_of_matchday(99).is_empty(), "there is no day after the last")
	check(season.fixtures_of_matchday(0).size() == 16
			and season.fixtures_of_matchday(2).size() == 16
			and season.fixtures_of_matchday(15).size() == 1,
			"a league day has sixteen matches, the final is one")
	for fixture: Fixture in season.fixtures_of_matchday(0).slice(0, 4):
		check(season.division_of(fixture.home) == season.division_of(OWN),
				"the matches of the person's division come first")


func test_the_season_says_what_comes_next() -> void:
	var season := _season()
	check(season.next_kind() == Season.Next.LEAGUE_MATCH, "a league match comes first")
	var fixture := season.next_fixture()
	check(fixture != null and fixture.involves(OWN) and season.own_league().round_of(fixture) == 0,
			"it is the fixture of the person's team in the first round")
	check(season.awaits_result(), "the season waits for its result")
	var state := season.rng.state
	var setup := season.next_setup()
	var again := season.next_setup("p2")
	check(setup != null and setup.teams[0].id == fixture.home and setup.teams[1].id == fixture.away,
			"the match to play is that fixture")
	var side := 0 if fixture.home == OWN else 1
	check(setup.controls[side] == "p1" and setup.controls[1 - side] == ""
			and again.controls[side] == "p2", "the person plays his own team")
	check(setup.title == "Champions Division, round 1 of 14", "the match has its title")
	check(setup.seed_value >= 0 and setup.seed_value == again.seed_value
			and season.rng.state == state, "asking for it twice gives the same match")
	check(not season.finish_matchday() and season.day == 0,
			"the matchday cannot be finished without the result")
	var wrong := MatchResult.new()
	wrong.team_ids = [fixture.away, fixture.home]
	check(not season.record_result(wrong) and not season.record_result(null)
			and not fixture.is_played(), "the result of another match is refused")
	check(season.record_result(_result(fixture, 2, 1)), "the right one is taken")
	check(not season.awaits_result() and season.next_fixture() == fixture and fixture.is_played(),
			"then the match is played and the season no longer waits")
	check(season.next_setup() == null and not season.record_result(_result(fixture, 0, 0)),
			"it cannot be played again")
	var others_open := 0
	for other in season.fixtures_of_matchday(0):
		if not other.is_played():
			others_open += 1
	check(others_open == 15, "the other matches of the day are still open")
	check(season.finish_matchday() and season.day == 1, "the matchday is finished")
	check(season.last_results().size() == 16, "sixteen matches were played")
	for played in season.last_results():
		check(played.is_played(), "%s against %s has a result" % [played.home, played.away])
	check(season.news.size() >= 3 and season.news[0] == season.headline(fixture) + ".",
			"the news start with the person's own match (%s)" % [season.news])
	check(season.news[1].contains("in the Champions Division"), "and say where his team stands")
	check(season.next_kind() == Season.Next.LEAGUE_MATCH
			and season.next_title() == "Champions Division, round 2 of 14",
			"the second round is next")


func test_a_team_that_is_out_of_the_cup_has_a_free_day() -> void:
	var season := _season()
	var own_rng := _rng(5)
	_play_on(season, own_rng, 2)
	check(season.next_kind() == Season.Next.CUP_TIE
			and season.next_title() == "Town Cup, round of 32", "the third matchday is a cup tie")
	var tie := season.next_fixture()
	check(tie != null and tie.involves(OWN) and season.cup.round_of(tie) == 0,
			"of the person's team in the first round")
	check(season.record_result(_decided(season, false)) and season.finish_matchday(),
			"the team loses it")
	check(season.news[1] == "Canalside Otters are out of the Town Cup.",
			"the news say that it is out (%s)" % season.news[1])
	check(season.news.size() == 3 and (season.news[2].begins_with("The surprise of the round: ")
			or season.news[2].begins_with("There were no surprises")),
			"sixteen are too many to name, so they tell of the surprise (%s)" % [season.news])
	check(not season.cup.is_in(OWN) and season.cup.is_round_played(0), "the round is played")
	_play_on(season, own_rng, 5)
	check(season.is_cup_day(season.day) and season.next_kind() == Season.Next.NO_MATCH,
			"on the next cup day the team has nothing to do")
	check(season.next_fixture() == null and season.next_setup() == null
			and not season.awaits_result() and not season.record_result(MatchResult.new()),
			"there is no match and no result to hand in")
	check(season.play_matchday() and season.cup.is_round_played(1) and season.day == 6,
			"the second round is played without it")
	check(season.news[0].begins_with("Through to the quarter-final of the Town Cup: "),
			"and the news say who is through (%s)" % season.news[0])
	check(season.next_kind() == Season.Next.LEAGUE_MATCH, "then the league goes on")


func test_a_team_that_wins_its_tie_goes_through() -> void:
	var season := _season()
	var own_rng := _rng(5)
	for round_index in 5:
		_play_on(season, own_rng, [2, 5, 9, 12, 15][round_index])
		check(season.next_kind() == Season.Next.CUP_TIE, "round %d is a cup tie" % round_index)
		check(season.play_matchday(_decided(season, true)), "which the team wins")
		if round_index < 4:
			check(season.news[1].begins_with("Canalside Otters are through to the")
					and season.news[2].begins_with("Also through: ") == (round_index > 0),
					"the news say that it is through (%s)" % season.news[1])
	check(season.cup.winner_id() == OWN and season.news[1] == "Canalside Otters win the Town Cup.",
			"five wins are the cup (%s)" % [season.news])
	_play_on(season, own_rng)
	check(season.summary()["own_cup"] == "Winner" and season.summary()["cup_winner"] == OWN,
			"and the history says so")


func test_a_level_cup_tie_is_decided_on_penalties() -> void:
	var season := _season()
	_play_on(season, _rng(5), 2)
	var tie := season.next_fixture()
	var level := _result(tie, 1, 1)
	check(season.record_result(level), "a level cup tie is taken")
	check(level.has_shootout() and level.winner() >= 0 and tie.winner_id() != "",
			"and decided by a shoot-out (%s)" % level.score_text())
	check(season.finish_matchday() and season.news[0].contains("on penalties"),
			"the news tell of it (%s)" % season.news[0])
	var league_fixture := season.next_fixture()
	var drawn := _result(league_fixture, 1, 1)
	check(season.record_result(drawn) and not drawn.has_shootout(),
			"a league match may end level")


func test_a_season_without_a_team_plays_itself() -> void:
	var season := _season(3, "")
	var days := 0
	while not season.is_over() and days < 30:
		check(season.next_kind() == Season.Next.NO_MATCH and not season.awaits_result()
				and season.next_setup() == null, "day %d needs nobody" % days)
		check(season.play_matchday(), "day %d is played" % days)
		check(not season.news.is_empty(), "day %d makes news" % days)
		days += 1
	check(days == 19 and season.is_over(), "nineteen days are a season")
	check(season.summary()["own_division"] == -1 and season.summary()["own_team"] == "",
			"the history names nobody's team")


func test_the_end_of_a_season() -> void:
	var season := _season(4)
	check(season.summary().is_empty() and season.next_season() == null,
			"a season that is not over has no summary and no successor")
	_play_on(season, _rng(6))
	check(season.is_over() and season.day == 19, "after nineteen days it is over")
	check(season.next_kind() == Season.Next.SEASON_OVER and season.next_fixture() == null
			and season.next_title() == "" and not season.awaits_result(), "nothing comes next")
	check(not season.finish_matchday() and not season.play_matchday(), "and nothing can be played")
	for league in season.divisions:
		check(league.is_over(), "the %s is over" % league.name)
	check(season.cup.is_over(), "the cup is over")
	var summary := season.summary()
	check(season.history.size() == 1 and summary == season.history[0], "the season is history")
	check(summary["season"] == 1 and summary["cup_winner"] == season.cup.winner_id(),
			"with its cup winner")
	for i in 4:
		check(summary["champions"][i] == season.divisions[i].champion_id(),
				"and the champions of the %s" % season.divisions[i].name)
	check(summary["own_team"] == OWN and summary["own_division"] == season.division_of(OWN)
			and summary["own_position"] == season.own_league().position_of(OWN)
			and summary["own_position"] >= 1 and summary["own_cup"] == season.cup.reached(OWN),
			"and with what became of the person's team")
	for i in 4:
		var standings := season.divisions[i].standings()
		check(summary["relegated"][i] == (standings.slice(6) if i < 3 else [])
				and summary["promoted"][i] == (standings.slice(0, 2) if i > 0 else []),
				"the first two of the %s go up and the last two down, where they can"
				% season.divisions[i].name)
	var said := " ".join(season.news)
	check(said.contains("win the Champions Division.") and said.contains("go down")
			and said.contains("Canalside Otters finish"), "the news sum the season up")
	for i in range(1, 4):
		check(said.contains("come up from the %s" % season.divisions[i].name),
				"and name who changes places with the %s" % season.divisions[i].name)


func test_two_go_up_and_two_go_down() -> void:
	var season := _season(8)
	check(season.next_division_of(OWN) == season.division_of(OWN),
			"during a season nobody has gone anywhere")
	_play_on(season, _rng(9))
	var next := season.next_season()
	check(next != null and next.number == 2 and next.day == 0 and next.own_id == OWN,
			"the second season follows the first")
	for i in 4:
		var standings := season.divisions[i].standings()
		for place in 8:
			var expected := i
			if place < 2 and i > 0:
				expected -= 1
			elif place >= 6 and i < 3:
				expected += 1
			check(next.division_of(standings[place]) == expected
					and season.next_division_of(standings[place]) == expected,
					"place %d of the %s plays in the right division" % [place + 1,
					season.divisions[i].name])
		check(next.divisions[i].teams.size() == 8 and next.divisions[i].current_round() == 0,
				"the %s has eight teams again, and nothing has been played" % next.divisions[i].name)
	check(next.cup.current_round() == 0 and next.cup.teams.size() == 32, "nor in the cup")
	check(next.history.size() == 1 and next.history[0] == season.history[0],
			"the history goes along")
	next.history[0]["champions"][0] = "somebody-else"
	check(season.history[0]["champions"][0] != "somebody-else", "as a copy of its own")
	next = season.next_season()
	check(_text(next) == _text(season.next_season()), "asked for twice, it is the same season")
	check(next.cup.draw != season.cup.draw, "the cup is drawn again")
	_play_on(next, _rng(10))
	check(next.history.size() == 2 and next.summary()["season"] == 2
			and next.next_season().number == 3, "and so it goes on")


func test_a_season_follows_from_its_seed() -> void:
	var texts: Array[String] = []
	for seed_value: int in [11, 11, 12]:
		var season := _season(seed_value)
		_play_on(season, _rng(1))
		texts.append(_text(season) + _text(season.next_season()))
	check(texts[0] == texts[1], "the same seed and the same results give the same season")
	check(texts[0] != texts[2], "another seed gives another season")


func test_a_season_survives_being_saved_in_the_middle_of_a_matchday() -> void:
	var season := _season(21)
	var own_rng := _rng(2)
	_play_on(season, own_rng, 10)
	var before_the_match := _copy(season)
	var setup := season.next_setup()
	var result := QuickMatch.play(setup.teams[0], setup.teams[1], own_rng)
	check(season.record_result(result), "the person's match of the eleventh day is played")
	var copy := _copy(season)
	check(copy != null and before_the_match != null, "the season can be read again")
	if copy == null or before_the_match == null:
		return
	check(copy.day == 10 and copy.number == 1 and copy.own_id == OWN and copy.news == season.news,
			"it is the eleventh matchday of the same season")
	check(not copy.awaits_result() and copy.next_fixture().is_played()
			and copy.next_fixture().result.score == result.score,
			"the person's match is played in the copy too")
	check(copy.rng.state == season.rng.state and copy.rng.seed == season.rng.seed,
			"chance goes on where it stopped")
	check(_text(copy) == _text(season), "written down again it is the same")
	check(before_the_match.awaits_result() and before_the_match.record_result(
			MatchResult.from_dict(result.to_dict())), "the earlier copy still waits for the match")
	var texts: Array[String] = []
	for one: Season in [season, copy, before_the_match]:
		check(one.finish_matchday(), "the matchday is finished")
		_play_on(one, _rng(33))
		texts.append(_text(one) + _text(one.next_season()))
	check(season.is_over() and texts[0] == texts[1],
			"played on with the same seed, the copy ends like the original")
	check(texts[0] == texts[2], "and so does the copy from before the match")
	var finished := _copy(season)
	check(finished.is_over() and finished.summary() == season.summary()
			and _text(finished.next_season()) == _text(season.next_season()),
			"a season that is over can be saved too")
	var kinds_fit: bool = typeof(finished.history[0]["season"]) == TYPE_INT \
			and typeof(finished.history[0]["own_position"]) == TYPE_INT \
			and typeof(finished.history[0]["champions"][3]) == TYPE_STRING \
			and finished.history[0]["promoted"].size() == 4 \
			and finished.history[0]["promoted"][1].size() == 2
	check(kinds_fit, "the history comes back with whole numbers and names")


func test_a_season_whose_team_is_gone_can_be_played_on() -> void:
	var season := _season(13)
	var own_rng := _rng(3)
	_play_on(season, own_rng, 5)
	var database := TeamDatabase.new()
	var gone: Array[String] = [OWN, "underpass-echoes"]
	for id in gone:
		database.teams.erase(database.find(id))
	check(database.teams.size() == 30 and database.find(OWN) == null, "two teams are gone")
	var copy := _copy(season, database)
	check(copy != null, "the season can be read without the two teams")
	if copy == null:
		return
	for id in gone:
		check(copy.team(id) != null and copy.team(id) != season.team(id)
				and copy.team(id).problem() == "" and copy.cup.has_team(id),
				"somebody stands in for %s" % id)
	check(copy.own_id == OWN and copy.day == 5, "the person still has a team, and the same day")
	check(copy.divisions[0].standings() == season.divisions[0].standings(),
			"the table is the same")
	_play_on(copy, own_rng)
	check(copy.is_over() and copy.history.size() == 1, "and the season can be played to its end")
	check(copy.next_season().team(OWN) != null, "and the one after it started")


func test_a_team_takes_another_formation_for_the_season() -> void:
	var teams := TeamDatabase.built_in_teams()
	var original: TeamData = teams.filter(func(team: TeamData) -> bool: return team.id == OWN)[0]
	var before := JSON.stringify(original.to_dict())
	var order := original.players.duplicate()
	var season := Season.create(teams, OWN, 3)
	check(season.team(OWN) == original and original.formation == Formation.Kind.TWO_THREE,
			"a season starts with the teams as they are")
	season.take_formation(OWN, Formation.Kind.THREE_TWO)
	var own := season.team(OWN)
	check(own.formation == Formation.Kind.THREE_TWO
			and season.cup.team(OWN).formation == Formation.Kind.THREE_TWO
			and CareerPlayer.group_of(own.players[Formation.FIFTH].role)
			== CareerPlayer.Group.DEFENDER, "the team plays 3-2 in its division and in the cup")
	check(JSON.stringify(original.to_dict()) == before and original.players == order
			and own != original, "the team it came from is as it was, for other matches")
	var others := true
	for team in teams:
		if team != original and (season.team(team.id) != team or season.cup.team(team.id) != team):
			others = false
	check(others and season.divisions[season.division_of(OWN)].teams.size() == Season.DIVISION_SIZE,
			"and nobody else has changed")
	season.take_formation("nobody", Formation.Kind.THREE_TWO)
	var own_rng := _rng(4)
	var days := {}
	while days.size() < 2:
		var setup := season.next_setup()
		if setup != null:
			var side := 0 if setup.teams[0].id == OWN else 1
			check(setup.create_sim().formations[side] == Formation.Kind.THREE_TWO,
					"%s is played in it" % setup.title)
			days[season.is_cup_day(season.day)] = true
		_play_on(season, own_rng, season.day + 1)
	var store := SeasonStore.new("user://test_season_formation.json")
	check(store.save(season) == OK, "the season is saved")
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.team(OWN).formation == Formation.Kind.THREE_TWO
			and read.cup.team(OWN).formation == Formation.Kind.THREE_TWO,
			"and the formation with it")
	store.delete()
	season.take_formation(OWN, Formation.Kind.TWO_THREE)
	check(season.team(OWN).line_up() == original.line_up()
			and season.cup.team(OWN).line_up() == original.line_up(),
			"back in the usual one the usual six play")
	season.take_formation(OWN, Formation.Kind.TWO_ONE_TWO)
	_play_on(season, own_rng)
	var next := season.next_season()
	check(next.team(OWN).formation == Formation.Kind.TWO_ONE_TWO
			and next.cup.team(OWN).formation == Formation.Kind.TWO_ONE_TWO,
			"and the next season goes on with the one that was chosen last")


## The file of a season holds its teams. When five played they had eight players
## and no formation.
func test_a_season_of_five_goes_on_with_six() -> void:
	var season := _season(9)
	_play_on(season, _rng(2), 6)
	var path := "user://test_season_of_five.json"
	var store := SeasonStore.new(path)
	check(store.save(season) == OK, "a season is saved")
	var values: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for entry: Dictionary in values["teams"]:
		var team := TeamData.from_dict(entry["team"]).in_formation(Formation.Kind.TWO_ONE_TWO)
		entry["team"] = JSON.parse_string(JSON.stringify(team.to_dict()))
		entry["team"]["players"].remove_at(Formation.FIFTH)
		entry["team"].erase("formation")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(values))
	file.close()
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.day == season.day and read.own_id == OWN,
			"one from before is read, and stands where it stood")
	if read == null:
		return
	var nine := true
	for league in read.divisions:
		for team in league.teams:
			if team.players.size() != 9 or team.problem() != "" or read.cup.team(team.id) != team \
					or team.players[Formation.FIFTH].role != PlayerSim.Role.MIDFIELDER:
				nine = false
	check(nine, "every team has been given a midfielder")
	check(JSON.stringify(store.load_season(TeamDatabase.new()).team(OWN).to_dict())
			== JSON.stringify(read.team(OWN).to_dict()), "the same one every time")
	_play_on(read, _rng(2))
	check(read.is_over() and read.next_season() != null, "and it is played to its end")
	store.delete()


func test_what_is_not_a_season_is_not_read_as_one() -> void:
	var database := TeamDatabase.new()
	var saved := _season(2).to_dict()
	check(Season.from_dict(saved, database) != null, "a saved season is read")
	check(Season.from_dict({}, database) == null, "nothing is no season")
	check(Season.from_dict({"divisions": 5, "cup": "none"}, database) == null,
			"values of the wrong kind are no season")
	var one_league := saved.duplicate(true)
	one_league["divisions"] = [saved["divisions"][0]]
	check(Season.from_dict(one_league, database) == null, "a season of one division is not read")
	one_league["divisions"] = saved["divisions"].slice(0, 2)
	check(Season.from_dict(one_league, database) == null, "nor one of two, as there used to be")
	var no_cup := saved.duplicate(true)
	no_cup["cup"] = {"teams": [], "rounds": []}
	check(Season.from_dict(no_cup, database) == null, "nor one without a cup")
	var short_league := saved.duplicate(true)
	short_league["divisions"][1]["rounds"] = short_league["divisions"][1]["rounds"].slice(0, 5)
	check(Season.from_dict(short_league, database) == null, "nor one with half a fixture list")
	var stranger := saved.duplicate(true)
	stranger["own"] = "nobody"
	check(Season.from_dict(stranger, database).own_id == "",
			"a team that plays nowhere is nobody's own")


func test_a_cup_tie_on_the_pitch_has_a_winner() -> void:
	var season := _season(5)
	var day := 0
	while not season.is_cup_day(day):
		day += 1
	check(not season.next_setup("").needs_winner, "a league match may end level")
	_play_on(season, _rng(3), day)
	check(season.awaits_result() and season.next_kind() == Season.Next.CUP_TIE,
			"the person's team is in the first round of the cup")
	var setup := season.next_setup("")
	check(setup.needs_winner, "a cup tie may not")
	setup.half_seconds = 3.0
	var sim := setup.create_sim()
	var ticks := 0
	while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 60000:
		sim.tick()
		ticks += 1
	check(sim.phase == MatchSim.Phase.FULL_TIME, "the tie is played to its end")
	var result := MatchResult.from_sim(sim, setup)
	var penalties := result.shootout.duplicate()
	check(result.winner() >= 0, "and has a winner: %s" % result.score_text())
	var fixture := season.next_fixture()
	check(season.record_result(result), "its result is taken")
	check(result.shootout == penalties, "as it came from the pitch")
	check(fixture.winner_id() == result.team_ids[result.winner()], "the winner goes through")


func test_a_match_on_the_pitch_counts_for_the_season() -> void:
	var season := _season(5)
	var setup := season.next_setup("")
	setup.half_seconds = 6.0
	var sim := setup.create_sim()
	var ticks := 0
	while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 20000:
		sim.tick()
		ticks += 1
	check(sim.phase == MatchSim.Phase.FULL_TIME, "the match is played to its end")
	var result := MatchResult.from_sim(sim, setup)
	check(season.record_result(result), "its result is taken")
	check(season.next_fixture().result == result and season.finish_matchday(),
			"and the season goes on with it")
	var row: League.Row = null
	for candidate in season.own_league().table():
		if candidate.team_id == OWN:
			row = candidate
	var side := 0 if result.team_ids[0] == OWN else 1
	check(row.played == 1 and row.goals_for == result.score[side]
			and row.goals_against == result.score[1 - side], "the table has counted it")


func test_places_are_written_as_ordinals() -> void:
	var expected := {1: "1st", 2: "2nd", 3: "3rd", 4: "4th", 8: "8th", 11: "11th", 12: "12th",
			13: "13th", 21: "21st", 22: "22nd", 103: "103rd", 111: "111th"}
	for place: int in expected:
		check(Season.ordinal(place) == expected[place], "%d is the %s" % [place, expected[place]])


func test_results_are_told_as_headlines() -> void:
	var season := _season()
	var fixture := season.divisions[0].fixtures(0)[0]
	var home := season.team_name(fixture.home)
	var away := season.team_name(fixture.away)
	check(season.headline(fixture) == "", "a match that has not been played is no news")
	fixture.result = _result(fixture, 2, 1)
	check(season.headline(fixture) == "%s beat %s 2:1" % [home, away], season.headline(fixture))
	fixture.result = _result(fixture, 0, 3)
	check(season.headline(fixture) == "%s won 3:0 at %s" % [away, home], season.headline(fixture))
	fixture.result = _result(fixture, 2, 2)
	check(season.headline(fixture) == "%s and %s drew 2:2" % [home, away], season.headline(fixture))
	fixture.result.shootout = [3, 4]
	check(season.headline(fixture) == "%s beat %s on penalties (4:3) after a 2:2 draw" % [
			away, home], season.headline(fixture))
