# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## A career: its own teams, the ages of their players, its season, what is
## counted for whom, the line-up, what is expected, and saving.

const OWN := "canalside-otters"


func _career(seed_value := 1, own := OWN) -> Career:
	return Career.create(TeamDatabase.built_in_teams(), own, seed_value, "Test")


## Plays the season on until matchday `until` is next, or to its end. The
## matches of the person's team get quick results.
func _play_on(career: Career, until := 1000) -> void:
	while career.due() == Career.Stage.SEASON and career.season.day < until:
		if career.season.awaits_result():
			career.record_result(career.quick_result())
		career.finish_matchday()


## So many whole seasons, each with its summer left to the career.
func _play_seasons(career: Career, count: int) -> void:
	for i in count:
		_play_on(career)
		career.finish_summer()


## A result in which the person's team wins or loses 3:0.
func _decided(career: Career, own_wins: bool) -> MatchResult:
	var fixture := career.season.next_fixture()
	var home_wins := (fixture.home == career.own_id) == own_wins
	var result := MatchResult.new()
	result.team_ids = [fixture.home, fixture.away]
	result.score = [3 if home_wins else 0, 0 if home_wins else 3]
	return result


## A season in which the person's team wins every match or loses every one.
func _play_decided(career: Career, own_wins: bool) -> void:
	while career.due() == Career.Stage.SEASON:
		if career.season.awaits_result():
			career.record_result(_decided(career, own_wins))
		career.finish_matchday()


func _text(career: Career) -> String:
	return JSON.stringify(career.to_dict())


## The career written to JSON and read again.
func _copy(career: Career) -> Career:
	var parsed: Variant = JSON.parse_string(_text(career))
	check(parsed is Dictionary, "the saved career is an object")
	return Career.from_dict(parsed) if parsed is Dictionary else null


## Every fixture of the season that has been played.
func _played(career: Career) -> Array[Fixture]:
	var result: Array[Fixture] = []
	var competitions: Array[Competition] = [career.season.cup]
	competitions.append_array(career.season.divisions)
	for competition in competitions:
		for round_fixtures in competition.rounds:
			for fixture: Fixture in round_fixtures:
				if fixture.is_played():
					result.append(fixture)
	return result


## The matches a team has played this season, and the goals of its own
## players in them: all of them, or those of the player of this name.
func _figures(career: Career, team_id: String, scorer := "") -> Array[int]:
	var matches := 0
	var goals := 0
	for fixture in _played(career):
		if not fixture.involves(team_id):
			continue
		matches += 1
		var side := 0 if fixture.home == team_id else 1
		for goal in fixture.result.goals:
			if goal["team"] == side and not goal["own_goal"] and goal["scorer"] != "" \
					and (scorer == "" or goal["scorer"] == scorer):
				goals += 1
	return [matches, goals]


## Checks for every team that what the career counted for its players is
## what the fixtures say.
func _check_tallies(career: Career, when: String) -> void:
	var fits := true
	var said := ""
	for team in career.teams:
		var figures := _figures(career, team.id)
		var matches := 0
		var goals := 0
		for member in career.squad(team.id):
			matches += member.season_matches
			goals += member.season_goals
			if member.season_goals != _figures(career, team.id, member.data.name)[1]:
				fits = false
				said = "%s of %s" % [member.data.name, team.name]
		var listed := 0
		for scorer in career.season_scorers(8, team.id):
			listed += scorer["goals"]
		if matches != figures[0] * MatchSim.TEAM_SIZE or goals != figures[1] or listed != goals:
			fits = false
			said = "%s: %d matches for %d, %d goals for %d" % [team.name, matches, figures[0],
					goals, figures[1]]
	check(fits, "%s the matches and goals of every team add up (%s)" % [when, said])


func test_a_career_has_copies_of_the_teams_and_leaves_the_originals_alone() -> void:
	var originals := TeamDatabase.built_in_teams()
	var before: Array[String] = []
	for team in originals:
		before.append(JSON.stringify(team.to_dict()))
	var career := Career.create(originals, OWN, 3, "Copies")
	check(career != null and career.teams.size() == 32 and career.name == "Copies",
			"a career has thirty-two teams")
	if career == null:
		return
	for i in originals.size():
		var copy := career.teams[i]
		var shared := false
		for player in copy.players:
			if originals[i].players.has(player):
				shared = true
		check(copy != originals[i] and not shared and copy.id == originals[i].id
				and copy.name == originals[i].name and copy.shirt == originals[i].shirt,
				"%s is a copy with players of its own" % copy.name)
		if copy.id != OWN:
			check_near(copy.rating(), originals[i].rating(), 0.001,
					"%s is as good as in the game" % copy.name)
	check(career.change_places(3, 7), "the person changes the line-up")
	_play_seasons(career, 3)
	career.pick_best_five()
	var unchanged := true
	var moved := 0
	for i in originals.size():
		if JSON.stringify(originals[i].to_dict()) != before[i]:
			unchanged = false
		if JSON.stringify(career.teams[i].to_dict()) != before[i]:
			moved += 1
	check(unchanged, "three seasons and three summers leave the teams of the game as they were")
	check(moved == 32, "while every team of the career has changed (%d)" % moved)


func test_every_career_starts_at_the_bottom() -> void:
	var teams := TeamDatabase.built_in_teams()
	for id: String in ["harbour-herons", OWN, "underpass-echoes", "laundry-lane-pegs"]:
		var career := _career(2, id)
		var original: TeamData = null
		var opponents := 0.0
		for team in teams:
			if team.id == id:
				original = team
		for team in career.season.divisions[3].teams:
			if team.id != id:
				opponents += team.rating() / 7.0
		var own := career.own_team()
		check(career.season.division_of(id) == 3 and career.target["division"] == 3,
				"%s start in the Third Division" % own.name)
		check_near(own.rating(), opponents, 0.01, "as good as their opponents")
		check_near(own.rating(), Career.starting_level(id, teams), 0.01, "which can be asked for")
		check(own.shirt == original.shirt and own.name == original.name, "in their kit")
		check(career.home.built() == 0 and career.money == 0, "with nothing but a lot")
		for i in own.players.size():
			var player := own.players[i]
			var before := original.players[i]
			check(player.name == before.name and player.look == before.look
					and player.role == before.role and player.number == before.number,
					"%s is still himself" % before.name)
			for j in own.players.size():
				if before.rating() > original.players[j].rating() + 0.02 \
						and CareerPlayer.group_of(before.role) \
						== CareerPlayer.group_of(original.players[j].role):
					check(player.rating() > own.players[j].rating(),
							"and still better than %s" % original.players[j].name)
	var watched := _career(2, "")
	for i in teams.size():
		check(watched.teams[i].rating() == teams[i].rating() or absf(watched.teams[i].rating()
				- teams[i].rating()) < 0.001, "with nobody's team everybody is as in the game")


func test_a_career_needs_thirty_two_teams_that_can_play() -> void:
	check(Career.create(TeamDatabase.built_in_teams().slice(0, 16), OWN, 1) == null,
			"sixteen teams make no career")
	var doubled := TeamDatabase.built_in_teams()
	doubled[3] = TeamData.from_dict(doubled[2].to_dict())
	check(Career.create(doubled, OWN, 1) == null, "nor do two teams with one id")
	var broken := TeamDatabase.built_in_teams()
	broken[4].players.resize(3)
	check(Career.create(broken, OWN, 1) == null, "nor a team that cannot play")
	var watching := _career(1, "")
	check(watching != null and watching.own_id == "" and watching.own_team() == null
			and watching.target.is_empty() and watching.season.own_id == ""
			and watching.squad().is_empty(), "a career can be nobody's")
	check(_career(1, "nobody").own_id == "", "a team that does not exist is nobody's own")


## The player of a team who has this name, or null.
func _named(career: Career, team_id: String, name: String) -> CareerPlayer:
	for member in career.squad(team_id):
		if member.data.name == name:
			return member
	return null


func test_everybody_is_given_an_age() -> void:
	var career := _career(5)
	var keys := {}
	for team in career.teams:
		var squad := career.squad(team.id)
		var sound := squad.size() == 8
		for member in squad:
			keys[member.id] = true
			if member.age < 18 or member.age > 35 or member.potential < member.rating() - 0.001 \
					or member.potential > Development.HIGHEST_PROMISE or member.joined != 1 \
					or member.matches != 0 or not member.changes.is_empty() or member.retiring \
					or career.person(member.data) != member or career.team_of(member) != team:
				sound = false
		check(sound, "%s: eight players, each with an age and a record" % team.name)
	check(keys.size() == 256, "every player has a key of his own")
	var ages_differ := false
	var other := _career(6)
	for team in career.teams:
		for i in 8:
			if career.squad(team.id)[i].age != other.squad(team.id)[i].age:
				ages_differ = true
	check(ages_differ, "another seed gives other ages")
	var young := 0.0
	var old := 0.0
	var count := 0
	for team in career.teams:
		for member in career.squad(team.id):
			if member.age <= 21:
				young += member.potential - member.rating()
				count += 1
			elif member.age >= 28:
				old += member.potential - member.rating()
	check(young / count > 0.08 and absf(old) < 0.02,
			"the young have something ahead of them, the old do not (%.3f, %.3f)" % [
			young / count, old])


func test_squads_of_other_sizes_become_squads_of_eight() -> void:
	var teams := TeamDatabase.built_in_teams()
	teams[2].players.resize(5)
	var ninth := PlayerData.from_dict(teams[6].players[7].to_dict())
	ninth.number = 30
	ninth.name = "Ninth Man"
	teams[6].players.append(ninth)
	teams[9].players[4].name = teams[9].players[3].name
	var career := Career.create(teams, OWN, 2)
	check(career != null, "teams of five and of nine can start a career")
	if career == null:
		return
	for team in career.teams:
		var names := {}
		for player in team.players:
			names[player.name] = true
		check(team.players.size() == 8 and team.problem() == "" and names.size() == 8,
				"%s has eight players with eight names and can play" % team.name)
	var kinds: Array[int] = [0, 0, 0]
	var filled := career.squad(teams[2].id)
	for member in filled:
		kinds[member.group()] += 1
	check(kinds == Development.SQUAD, "the squad of five is filled up by position %s" % [kinds])
	for member in filled.slice(5):
		check(member.age == 18 and member.id > 0 and member.potential > member.rating(),
				"with youngsters (%s, %d)" % [member.data.name, member.age])
	check(_named(career, teams[6].id, "Ninth Man") == null
			and _named(career, teams[6].id, teams[6].players[7].name) != null,
			"the ninth player of a squad stays at home")
	var shared := teams[9].players[3].name
	check(_named(career, teams[9].id, shared) != null
			and _named(career, teams[9].id, shared + " II") != null,
			"the second of two with one name is told apart (%s)" % shared)
	check(teams[2].players.size() == 5 and teams[6].players.size() == 9
			and teams[9].players[4].name == teams[9].players[3].name,
			"the teams that were handed in are as they were")


func test_the_season_is_played_by_the_teams_of_the_career() -> void:
	var career := _career()
	check(career.due() == Career.Stage.SEASON and career.season.number == 1
			and career.season.own_id == OWN and career.own_team() == career.team(OWN),
			"a career starts with its first season")
	for team in career.teams:
		check(career.season.team(team.id) == team and career.season.cup.team(team.id) == team,
				"%s plays the season as the team of the career" % team.name)
	var setup := career.season.next_setup()
	check(career.teams.has(setup.teams[0]) and career.teams.has(setup.teams[1]),
			"the match to play is one between teams of the career")
	check(not career.finish_matchday() and career.season.day == 0,
			"the matchday waits for the person's match")
	check(career.advance() == Career.Stage.SEASON and not career.finish_summer()
			and career.season.number == 1 and career.season_report().is_empty(),
			"there is no summer in the middle of a season")
	var result := career.quick_result()
	check(result != null and result.team_ids[0] == setup.teams[0].id
			and career.record_result(result) and career.finish_matchday()
			and career.season.day == 1, "the match gets a quick result and the day goes on")
	check(career.quick_result() != null and career.play_matchday(career.quick_result())
			and career.season.day == 2, "a matchday can be played in one step")
	check(not career.play_matchday() and career.season.day == 2,
			"but not without the result of the person's match")


func test_the_same_seed_gives_the_same_career() -> void:
	var texts: Array[String] = []
	for seed_value: int in [11, 11, 12]:
		var career := _career(seed_value)
		_play_seasons(career, 2)
		_play_on(career, 5)
		texts.append(_text(career))
	check(texts[0] == texts[1], "the same seed gives the same career")
	check(texts[0] != texts[2], "another seed gives another one")


func test_results_handed_to_the_season_are_counted_as_well() -> void:
	var through_career := _career(4)
	var through_season := _career(4)
	_play_on(through_career)
	var season := through_season.season
	while not season.is_over():
		if season.awaits_result():
			var setup := season.next_setup("")
			season.record_result(QuickMatch.play(setup.teams[0], setup.teams[1], season.rng))
		season.finish_matchday()
	check(through_season.due() == Career.Stage.SUMMARY,
			"the career sees that the season is over")
	check(_text(through_season) == _text(through_career),
			"and has counted the same as a career that was handed every result")
	_check_tallies(through_season, "handed to the season,")


func test_matches_and_goals_add_up_with_the_results() -> void:
	var career := _career(6)
	_play_on(career, 10)
	_check_tallies(career, "after ten matchdays")
	check(career.record_result(career.quick_result()), "the person's match of the next is played")
	_check_tallies(career, "in the middle of a matchday")
	_check_tallies(_copy(career), "read again in the middle of a matchday")
	var own_goals := 0
	var own_matches := 0
	for year in 3:
		_play_on(career)
		_check_tallies(career, "after season %d" % (year + 1))
		var figures := _figures(career, OWN)
		own_matches += figures[0]
		own_goals += figures[1]
		var report := career.season_report()
		check(report["scorers"] == career.season_scorers() and report["scorers"].size() >= 2,
				"the season keeps its best scorers (%s)" % [report["scorers"]])
		for i in range(1, report["scorers"].size()):
			check(report["scorers"][i - 1]["goals"] >= report["scorers"][i]["goals"],
					"the one with the most goals first")
		career.finish_summer()
	var goals := 0
	var matches := 0
	var keys := {}
	for scorer in career.all_time_scorers(1000):
		goals += scorer["goals"]
		keys[scorer["id"]] = true
		check(scorer["first"] >= 1 and scorer["last"] <= 3 and scorer["first"] <= scorer["last"],
				"%s played from season %d to %d" % [scorer["name"], scorer["first"],
				scorer["last"]])
	var appearances := career.all_time_appearances(1000)
	for i in appearances.size():
		matches += appearances[i]["matches"]
		check(i == 0 or appearances[i - 1]["matches"] >= appearances[i]["matches"],
				"the one with the most matches first")
	check(goals == own_goals and goals > 20, "the goals of all time are those of all seasons "
			+ "(%d, %d)" % [goals, own_goals])
	check(matches == own_matches * MatchSim.TEAM_SIZE and keys.size() >= 2
			and appearances.size() >= 5,
			"and so are the matches (%d for %d)" % [matches, own_matches])
	var best := career.all_time_scorers(1)
	check(best.size() == 1 and best[0]["goals"] >= career.all_time_scorers(2)[1]["goals"],
			"the best scorer of all time comes first")
	var total := 0
	for member in career.squad():
		total += member.goals
		check(member.season_matches == 0 and member.season_goals == 0,
				"a new season starts at nothing for %s" % member.data.name)
	check(total > 0 and total <= goals, "what a player scored in the career stays with him")


func test_two_players_of_one_name_are_kept_apart() -> void:
	var teams := TeamDatabase.built_in_teams()
	var other := teams[0]
	var shared := ""
	for team in teams:
		if team.id == OWN:
			shared = team.players[3].name
	other.players[3].name = shared
	other.players[4].name = shared
	var career := Career.create(teams, OWN, 9)
	var mine := career.squad()[3]
	var theirs := _named(career, other.id, shared)
	var second := _named(career, other.id, shared + " II")
	check(mine.data.name == shared and theirs != null and second != null
			and mine.id != theirs.id,
			"three forwards of one name: two teams, and the second of a team is told apart")
	_play_on(career)
	_check_tallies(career, "with three players of one name")
	check(mine.season_goals == _figures(career, OWN, shared)[1]
			and theirs.season_goals == _figures(career, other.id, shared)[1]
			and second.season_goals == _figures(career, other.id, second.data.name)[1],
			"each has the goals he scored for his team (%d, %d, %d)" % [mine.season_goals,
			theirs.season_goals, second.season_goals])
	check(mine.season_goals + theirs.season_goals + second.season_goals > 10,
			"and forwards do score")
	var listed := 0
	for scorer in career.all_time_scorers(1000):
		check(scorer["id"] != theirs.id and scorer["id"] != second.id,
				"the list of the person's team has no player of another team")
		if scorer["id"] == mine.id:
			listed = scorer["goals"]
	check(listed == mine.season_goals, "and its own forward with his own goals")
	for year in 12:
		career.finish_summer()
		_play_on(career)
	var names := {}
	var clash := ""
	for team in career.teams:
		for member in career.squad(team.id):
			if names.has(member.data.name) and member != theirs and member != mine:
				clash = member.data.name
			names[member.data.name] = member.id
	for record in career.all_time_appearances(1000):
		if names.has(record["name"]) and names[record["name"]] != record["id"] \
				and record["name"] != shared:
			clash = record["name"]
	check(clash == "", "no newcomer of twelve summers has a name that is taken (%s)" % clash)


func test_the_line_up_of_the_own_team_can_be_changed_between_matches() -> void:
	var career := _career(3)
	var before := career.squad()
	check(career.change_places(3, 7), "a forward on the bench changes places with one who plays")
	check(career.squad()[3] == before[7] and career.squad()[7] == before[3]
			and career.own_team().line_up().has(before[7].data)
			and not career.own_team().line_up().has(before[3].data), "now he starts")
	var setup := career.season.next_setup("")
	var side := 0 if setup.teams[0].id == OWN else 1
	var sim := setup.create_sim()
	check(is_equal_approx(sim.players[side * MatchSim.TEAM_SIZE + 3].attributes.shooting,
			before[7].data.attributes.shooting), "and the match is played with his ratings")
	check(career.play_matchday(career.quick_result()) and before[7].matches == 1
			and before[7].season_matches == 1 and before[3].matches == 0,
			"the match counts for him and not for the one on the bench")
	check(not career.change_places(0, 6) and career.squad()[0] == before[0],
			"an outfield player cannot take the goalkeeper's place")
	check(career.change_places(0, 5) and career.squad()[0] == before[5],
			"the second goalkeeper can")
	check(career.change_places(1, 4) and career.squad()[1] == before[4],
			"two of the five can change positions")
	check(not career.change_places(-1, 2) and not career.change_places(2, 8),
			"there are eight places")
	var order := career.squad()
	order.reverse()
	check(not career.set_order(order), "an order without a goalkeeper in front is refused")
	var keeper: CareerPlayer = order[7]
	order.erase(keeper)
	order.push_front(keeper)
	check(career.set_order(order) and career.squad() == order
			and career.own_team().problem() == "", "the whole order can be set at once")
	check(not career.set_order(order.slice(0, 7))
			and not career.set_order(career.squad(career.teams[0].id)),
			"but only with the eight of the squad")
	var starters := career.squad().slice(0, 5)
	var result := career.quick_result()
	check(career.season.record_result(result), "a result goes straight to the season")
	career.pick_best_five()
	var best := career.squad()
	check(best == Development.best_order(best) and best[0].data.is_keeper()
			and best[1].group() == CareerPlayer.Group.DEFENDER
			and best[2].group() == CareerPlayer.Group.DEFENDER
			and best[3].group() == CareerPlayer.Group.FORWARD
			and best[4].group() == CareerPlayer.Group.FORWARD,
			"the best five are a goalkeeper, two defenders and two forwards")
	for member in best.slice(5):
		for starter in best.slice(0, 5):
			check(member.group() != starter.group() or member.rating() <= starter.rating(),
					"%s on the bench is not better than %s" % [member.data.name, starter.data.name])
	var counted := true
	for member in career.squad():
		var first_match := 0 if member == before[3] or member == before[5] \
				or member == before[6] else 1
		if member.season_matches != first_match + (1 if starters.has(member) else 0):
			counted = false
	check(counted and starters.has(before[3]) and starters.has(before[6]),
			"the match before the change counts for those who started it")


func test_the_target_follows_from_where_the_team_stands() -> void:
	# For every division what is asked of a strong, an ordinary and a weak team.
	var expected := [
		["Finish in the top two", "Finish in the top half", "Stay up"],
		["Win promotion", "Finish in the top half", "Stay up"],
		["Win promotion", "Finish in the top half", "Stay up"],
		["Win promotion", "Finish in the top half", "Stay off the bottom"]]
	var career := _career(1)
	for division: int in [3, 2, 1, 0]:
		check(career.season.division_of(OWN) == division, "a team that wins everything climbs "
				+ "one division a season (%d)" % career.season.division_of(OWN))
		var others: Array[float] = []
		for team in career.season.divisions[division].teams:
			if team.id != OWN:
				others.append(team.rating())
		others.sort()
		for i in 3:
			Development.set_level(career.own_team(), others[3] + [0.15, 0.0, -0.15][i])
			var target := career._expectation()
			check(target["division"] == division and target["text"] == expected[division][i]
					and target["position"] == [2, 4, 7 if division == 3 else 6][i]
					and target["rank"] >= 1 and target["rank"] <= 8, "%s" % [target])
		_play_decided(career, true)
		career.finish_summer()
	check(career.season.division_of(OWN) == 0, "until there is nothing above")


func test_the_target_does_not_ask_who_is_lined_up() -> void:
	for seed_value in [1, 2, 3, 6]:
		var career := _career(seed_value)
		_play_on(career)
		while career.due() != Career.Stage.OFFERS:
			career.advance()
		var weak := _copy(career)
		var order := weak.squad()
		order.sort_custom(func(a: CareerPlayer, b: CareerPlayer) -> bool:
			return b.rating() > a.rating())
		for place in order.size():
			if order[place].data.is_keeper():
				order.push_front(order.pop_at(place))
				break
		check(weak.set_order(order), "the weakest are lined up")
		career.pick_best_five()
		check(weak.own_team().rating() < career.own_team().rating() - 0.01,
				"which makes a weaker team")
		check(is_equal_approx(weak.best_five_rating(), career.own_team().rating()),
				"but its best five are as good as they were")
		career.advance()
		weak.advance()
		check(weak.target == career.target and not career.target.is_empty(),
				"and as much is asked of it (%s, %s)" % [weak.target, career.target])


func test_a_season_is_judged_against_its_target() -> void:
	var career := _career(4)
	_play_on(career)
	check(career.due() == Career.Stage.SUMMARY, "after the last matchday the summary is due")
	var report := career.season_report()
	var summary := career.season.summary()
	check(report == career.seasons[0] and report["season"] == 1 and report["division"] == 3
			and report["position"] == summary["own_position"]
			and report["cup"] == summary["own_cup"]
			and report["target"] == "Finish in the top half" and report["target_position"] == 4
			and report["met"] == (report["position"] <= 4), "the season is in the history: %s"
			% [report])
	check(report["verdict"].begins_with("Asked to finish in the top half")
			and report["verdict"].contains(" came %s" % Season.ordinal(report["position"])),
			"with a sentence on it (%s)" % report["verdict"])


func test_the_verdict_says_what_the_place_is_worth() -> void:
	for division in Career.TARGETS.size():
		for row: Array in Career.TARGETS[division]:
			var wanted: int = row[1]
			for position in range(1, Season.DIVISION_SIZE + 1):
				var verdict := Career._verdict(row[2], wanted, position)
				check(verdict.contains("far better") == (position + 2 <= wanted)
						and verdict.contains(", but ") == (position > wanted)
						and verdict.contains(Season.ordinal(position)), verdict)
	check(Career._verdict("Finish in the top two", 2, 1) == "Asked to finish in the top two "
			+ "and came 1st.", "the first of two places is what was asked for")
	var career := _career(4)
	_play_on(career)
	var values: Dictionary = JSON.parse_string(_text(career))
	values["seasons"][0]["verdict"] = "A sentence from before."
	var read := Career.from_dict(values)
	check(read.season_report()["verdict"] == career.season_report()["verdict"],
			"a career that was saved with another sentence gets this one")


func test_honours_add_up_over_the_seasons() -> void:
	var career := _career(7)
	check(career.honours() == {"seasons": 0, "titles": [0, 0, 0, 0], "cups": 0,
			"promotions": 0, "relegations": 0, "targets_met": 0}, "a career starts with nothing")
	_play_decided(career, true)
	var first := career.season_report()
	check(first["position"] == 1 and first["cup"] == "Winner" and first["met"]
			and first["verdict"].ends_with("far better than asked."),
			"a team that wins everything is champion and cup winner (%s)" % first["verdict"])
	career.finish_summer()
	check(career.target["division"] == 2 and [2, 4, 6].has(career.target["position"])
			and career.season.number == 2,
			"the next season has a target of its own (%s)" % [career.target])
	_play_decided(career, false)
	var second := career.season_report()
	check(second["position"] == 8 and not second["met"] and second["division"] == 2
			and second["verdict"].ends_with(", but came 8th."),
			"a team that loses everything is last (%s)" % second["verdict"])
	career.finish_summer()
	check(career.season.division_of(OWN) == 3 and career.target["division"] == 3,
			"and goes down")
	_play_decided(career, true)
	career.finish_summer()
	_play_decided(career, true)
	var fourth := career.season_report()
	check(fourth["division"] == 2 and fourth["position"] == 1 and fourth["met"],
			"it comes up again and wins the Second Division")
	check(career.honours() == {"seasons": 4, "titles": [0, 0, 1, 2], "cups": 3,
			"promotions": 3, "relegations": 1, "targets_met": 3},
			"the honours of four seasons: %s" % [career.honours()])
	career.finish_summer()
	check(career.season.division_of(OWN) == 1 and career.seasons.size() == 4
			and career.season.history.size() == 4 and career.season_report().is_empty(),
			"and goes on in the First Division")
	var copy := _copy(career)
	check(copy.honours() == career.honours() and copy.seasons == career.seasons
			and typeof(copy.seasons[0]["position"]) == TYPE_INT
			and typeof(copy.target["position"]) == TYPE_INT,
			"the history comes back from a file as it was")


func test_a_career_survives_being_saved_in_the_middle_of_a_season() -> void:
	var career := _career(21)
	_play_seasons(career, 1)
	_play_on(career, 7)
	check(career.change_places(4, 7), "the person changes the line-up")
	var before_the_match := _copy(career)
	var result := career.quick_result()
	check(career.record_result(result), "the person's match of the eighth day is played")
	var copy := _copy(career)
	check(copy != null and before_the_match != null, "the career can be read again")
	if copy == null or before_the_match == null:
		return
	check(_text(copy) == _text(career), "written down again it is the same")
	check(copy.name == "Test" and copy.own_id == OWN and copy.due() == Career.Stage.SEASON
			and copy.season.number == 2 and copy.season.day == 7
			and not copy.season.awaits_result() and copy.target == career.target,
			"it is the eighth matchday of the second season")
	for team in copy.teams:
		check(copy.season.team(team.id) == team and not career.teams.has(team),
				"%s of the season is the team of the copy" % team.name)
	check(copy.rng.state == career.rng.state and copy.season.rng.state == career.season.rng.state,
			"chance goes on where it stopped")
	for i in 8:
		var member := career.squad()[i]
		var read := copy.squad()[i]
		check(read.id == member.id and read.age == member.age and read.matches == member.matches
				and read.goals == member.goals and read.potential == member.potential
				and read.changes == member.changes and read.rating() == member.rating()
				and read.data.name == member.data.name, "%s is the same" % member.data.name)
	var again := before_the_match.quick_result()
	check(before_the_match.season.awaits_result() and again.score == result.score
			and before_the_match.record_result(again),
			"the earlier copy still waits for the match, and plays the same one")
	var texts: Array[String] = []
	for one: Career in [career, copy, before_the_match]:
		check(one.finish_matchday(), "the matchday is finished")
		_play_seasons(one, 1)
		_play_on(one, 3)
		texts.append(_text(one))
	check(texts[0] == texts[1], "played on, the copy goes the way of the original")
	check(texts[0] == texts[2], "and so does the copy from before the match")


func test_a_career_survives_being_saved_at_every_step_of_the_summer() -> void:
	var career := _career(8)
	_play_seasons(career, 2)
	_play_on(career)
	var steps: Array[Career.Stage] = [Career.Stage.SUMMARY, Career.Stage.DEVELOPMENT,
			Career.Stage.RETIREMENTS, Career.Stage.NEWCOMERS, Career.Stage.OFFERS]
	var copies: Array[Career] = []
	for step in steps:
		check(career.due() == step, "%s is due" % Career.stage_title(step))
		var copy := _copy(career)
		check(copy != null and copy.due() == step and _text(copy) == _text(career),
				"the career can be saved while %s is due" % Career.stage_title(step))
		if copy == null:
			return
		check(copy.newcomers().size() == career.newcomers().size()
				and copy.offers().size() == career.offers().size()
				and copy.retirements() == career.retirements()
				and copy.season_report() == career.season_report(),
				"with what the step is about")
		copies.append(copy)
		career.advance()
	check(career.due() == Career.Stage.SEASON and career.season.number == 4,
			"then the next season starts")
	_play_on(career, 4)
	for i in copies.size():
		check(copies[i].finish_summer(), "the copy goes through the rest of the summer")
		_play_on(copies[i], 4)
		check(_text(copies[i]) == _text(career),
				"saved at the step %s, it goes the way of the original"
				% Career.stage_title(steps[i]))


func test_choices_of_a_summer_survive_being_saved() -> void:
	var career := _career(15)
	_play_on(career)
	for i in 3:
		career.advance()
	check(career.due() == Career.Stage.NEWCOMERS and career.newcomers().size() >= 2,
			"newcomers are waiting")
	var newcomer := career.newcomers()[0]
	var leaving := career.squad()[7]
	check(career.sign(newcomer, leaving), "the person takes one of them")
	var copy := _copy(career)
	check(copy.newcomers().size() == career.newcomers().size()
			and copy.squad()[7].data.name == newcomer.data.name
			and copy.squad()[7].id == newcomer.id and copy.squad()[7].joined == 2,
			"the copy has him in the squad and the others still waiting")
	career.advance(false)
	copy.advance(false)
	check(career.due() == Career.Stage.OFFERS and not career.offers().is_empty(),
			"then a swap is offered")
	var mid_offers := _copy(career)
	check(mid_offers.offers().size() == career.offers().size()
			and mid_offers.offers()[0].team_id == career.offers()[0].team_id
			and mid_offers.offers()[0].theirs.id == career.offers()[0].theirs.id
			and mid_offers.offers()[0].yours.id == career.offers()[0].yours.id
			and mid_offers.offers()[0].yours == mid_offers.squad()[
			career.squad().find(career.offers()[0].yours)], "which a copy has as well")
	check(career.accept_offer(career.offers()[0]) and mid_offers.accept_offer(
			mid_offers.offers()[0]) and copy.accept_offer(copy.offers()[0]),
			"all three accept it")
	var texts: Array[String] = []
	for one: Career in [career, copy, mid_offers]:
		one.finish_summer()
		_play_on(one, 3)
		texts.append(_text(one))
	check(texts[0] == texts[1] and texts[0] == texts[2],
			"and go on the same way")


func test_what_is_not_a_career_is_not_read_as_one() -> void:
	var career := _career(2)
	_play_on(career, 3)
	var saved: Dictionary = JSON.parse_string(_text(career))
	check(Career.from_dict(saved) != null, "a saved career is read")
	check(Career.from_dict({}) == null, "nothing is no career")
	check(Career.from_dict({"version": 1, "teams": "none", "season": 5, "stage": []}) == null,
			"values of the wrong kind are no career")
	var newer := saved.duplicate(true)
	newer["version"] = Career.SAVE_VERSION + 1
	check(Career.from_dict(newer) == null, "a career of another version is not read")
	newer["version"] = 1
	check(Career.from_dict(newer) == null, "nor one of the version that had two divisions")
	var few := saved.duplicate(true)
	few["teams"] = few["teams"].slice(0, 12)
	check(Career.from_dict(few) == null, "nor one of twelve teams")
	var short := saved.duplicate(true)
	short["teams"][5]["team"]["players"] = short["teams"][5]["team"]["players"].slice(0, 7)
	check(Career.from_dict(short) == null, "nor one with a squad of seven")
	var unknown := saved.duplicate(true)
	unknown["teams"][5]["people"] = unknown["teams"][5]["people"].slice(0, 7)
	check(Career.from_dict(unknown) == null, "nor one that knows nothing about a player")
	var twice := saved.duplicate(true)
	twice["teams"][1] = twice["teams"][0]
	check(Career.from_dict(twice) == null, "nor one with a team twice")
	var strangers: Array[TeamData] = []
	for i in 32:
		strangers.append(Competition.stand_in("stranger-%02d" % i))
	var elsewhere := saved.duplicate(true)
	elsewhere["season"] = Season.create(strangers, "", 1).to_dict()
	check(Career.from_dict(elsewhere) == null, "nor one whose season is played by other teams")
	var no_season := saved.duplicate(true)
	no_season.erase("season")
	check(Career.from_dict(no_season) == null, "nor one without a season")
	var summer := saved.duplicate(true)
	summer["stage"] = int(Career.Stage.NEWCOMERS)
	check(Career.from_dict(summer) == null, "nor one with a summer in the middle of a season")
	var no_stage := saved.duplicate(true)
	no_stage["stage"] = 17
	check(Career.from_dict(no_stage) == null, "nor one at a step there is not")
	var nobodys := saved.duplicate(true)
	nobodys["season"]["own"] = "nobody"
	var read := Career.from_dict(nobodys)
	check(read != null and read.own_id == "" and read.own_team() == null
			and read.target.is_empty(),
			"a team that plays nowhere is nobody's own, and has no target")
	var sparse := saved.duplicate(true)
	for key: String in ["target", "seasons", "records", "retired", "newcomers", "offers",
			"asked", "last_id", "tallied_days", "own_tallied", "rng_seed", "rng_state", "name"]:
		sparse.erase(key)
	read = Career.from_dict(sparse)
	check(read != null and read.name == "" and read.target.is_empty(),
			"what else is missing is made up for")
	_play_seasons(read, 2)
	var keys := {}
	for team in read.teams:
		for member in read.squad(team.id):
			keys[member.id] = true
	check(keys.size() == 256 and read.season.number == 3,
			"and it can be played on, with a key of his own for every newcomer")
