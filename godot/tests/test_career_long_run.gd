# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Fifty seasons of a career with quick results: the teams change places,
## and the town stays the town it was. tools/career_report.gd measures the
## same over many careers and prints it.

const SEASONS := 50
## The ratings of the thirty-two teams of the game: their mean and how far they
## lie apart, which a career should keep.
const MEAN_AT_START := 0.525
const SPREAD_AT_START := 0.107


## Plays a career for fifty seasons and returns what became of it. For every
## season, as it started: the "means" of the team ratings, their "spreads"
## (the standard deviation), the "lowest" and the "highest", and the mean of
## each division from the best to the last as "levels". For every team, by its
## id: its "ratings" season by season, its "titles" and its seasons in the best
## division as "seasons_up". And over all of it: the "lowest_single"
## and "highest_single" rating of any player, the rating of the "best_player",
## the "oldest" player, whether every squad was "sound" in every season, and
## the "career" itself.
func _run(seed_value: int, own := "") -> Dictionary:
	var career := Career.create(TeamDatabase.built_in_teams(), own, seed_value)
	var run := {"means": [], "spreads": [], "lowest": [], "highest": [], "levels": [], "ratings": {},
			"titles": {}, "seasons_up": {}, "lowest_single": 1.0, "highest_single": 0.0,
			"best_player": 0.0, "oldest": 0, "sound": true, "career": career}
	for team in career.teams:
		run["ratings"][team.id] = []
		run["titles"][team.id] = 0
		run["seasons_up"][team.id] = 0
	for year in SEASONS:
		_measure(career, run)
		while career.due() == Career.Stage.SEASON:
			if career.season.awaits_result():
				career.record_result(career.quick_result())
			career.finish_matchday()
		run["titles"][career.season.divisions[0].champion_id()] += 1
		career.finish_summer()
	return run


## Adds a season, as it starts, to what is known about a run.
func _measure(career: Career, run: Dictionary) -> void:
	var ratings: Array[float] = []
	for team in career.teams:
		var rating := team.rating()
		ratings.append(rating)
		run["ratings"][team.id].append(rating)
		if career.season.division_of(team.id) == 0:
			run["seasons_up"][team.id] += 1
		var squad := career.squad(team.id)
		if squad.size() != TeamDatabase.SQUAD_SIZE or team.problem() != "":
			run["sound"] = false
		for member in squad:
			run["best_player"] = maxf(run["best_player"], member.rating())
			run["oldest"] = maxi(run["oldest"], member.age)
			for rating_name in PlayerAttributes.NAMES:
				var single: float = member.data.attributes.get(rating_name)
				run["lowest_single"] = minf(run["lowest_single"], single)
				run["highest_single"] = maxf(run["highest_single"], single)
	var mean := 0.0
	for rating in ratings:
		mean += rating / ratings.size()
	var variance := 0.0
	for rating in ratings:
		variance += (rating - mean) * (rating - mean) / ratings.size()
	var levels: Array[float] = []
	for league in career.season.divisions:
		var level := 0.0
		for team in league.teams:
			level += team.rating() / league.teams.size()
		levels.append(level)
	run["levels"].append(levels)
	run["means"].append(mean)
	run["spreads"].append(sqrt(variance))
	run["lowest"].append(ratings.min())
	run["highest"].append(ratings.max())


## The biggest rise and the biggest fall of the rating of any team within
## ten seasons.
func _swings(run: Dictionary) -> Array[float]:
	var rise := 0.0
	var fall := 0.0
	for id: String in run["ratings"]:
		var ratings: Array = run["ratings"][id]
		for start in ratings.size():
			for later in range(start + 1, mini(start + 11, ratings.size())):
				rise = maxf(rise, ratings[later] - ratings[start])
				fall = minf(fall, ratings[later] - ratings[start])
	return [rise, fall]


## The mean of the last ten of these numbers.
func _late(numbers: Array) -> float:
	var sum := 0.0
	for number: float in numbers.slice(-10):
		sum += number / 10.0
	return sum


## Checks a run of fifty seasons against what a career has to keep.
func _check_run(run: Dictionary, which: String) -> void:
	var narrowest := 1.0
	var widest := 0.0
	for i in SEASONS:
		narrowest = minf(narrowest, run["highest"][i] - run["lowest"][i])
		widest = maxf(widest, run["highest"][i] - run["lowest"][i])
	var swings := _swings(run)
	var champions := 0
	var most_titles := 0
	var been_up := 0
	for id: String in run["titles"]:
		champions += 1 if run["titles"][id] > 0 else 0
		most_titles = maxi(most_titles, run["titles"][id])
		been_up += 1 if run["seasons_up"][id] > 0 else 0
	check(run["sound"], "%s: every team could play in every season" % which)
	check_between(run["means"].min(), 0.49, MEAN_AT_START + 0.001, "%s: the teams do not get worse"
			% which)
	check_between(run["means"].max(), MEAN_AT_START - 0.001, 0.57, "%s: nor better" % which)
	check_near(_late(run["means"]), MEAN_AT_START, 0.03,
			"%s: in the last ten seasons they are as good as in the first" % which)
	check_between(run["spreads"].min(), 0.075, SPREAD_AT_START + 0.001,
			"%s: the teams never come close to a league of equals" % which)
	# In 32 careers this came to between 0.118 and 0.135.
	check_between(run["spreads"].max(), SPREAD_AT_START - 0.001, 0.14,
			"%s: and never fall far apart" % which)
	check_near(_late(run["spreads"]), SPREAD_AT_START, 0.02,
			"%s: in the last ten seasons they lie as far apart as in the first" % which)
	check(run["lowest"].min() >= 0.22 and run["highest"].max() <= 0.85,
			"%s: no team is lost and none runs away (%.3f to %.3f)" % [which,
			run["lowest"].min(), run["highest"].max()])
	check(narrowest >= 0.25 and widest <= 0.58, "%s: the best and the worst team are always "
			% which + "between 0.25 and 0.58 apart (%.3f to %.3f)" % [narrowest, widest])
	check(swings[0] >= 0.07 and swings[1] <= -0.07, "%s: within ten seasons a team can rise "
			% which + "and fall (%+.3f, %+.3f)" % [swings[0], swings[1]])
	check(champions >= 5 and most_titles <= 28, "%s: the title goes around " % which
			+ "(%d champions, %d titles for one)" % [champions, most_titles])
	check(been_up >= 12, "%s: and so does the best division (%d teams played in it)"
			% [which, been_up])
	for division in range(1, Season.DIVISION_NAMES.size()):
		var above := _late(run["levels"].map(func(levels: Array) -> float:
				return levels[division - 1]))
		var here := _late(run["levels"].map(func(levels: Array) -> float: return levels[division]))
		check(above - here >= 0.04, "%s: at the end the %s (%.3f) is still better than the %s "
				% [which, Season.DIVISION_NAMES[division - 1], above,
				Season.DIVISION_NAMES[division]] + "(%.3f)" % here)
	check(run["lowest_single"] >= Development.LOWEST
			and run["highest_single"] <= Development.HIGHEST and run["best_player"] <= 0.95,
			"%s: no rating leaves its range (%.3f to %.3f, the best player %.3f)" % [which,
			run["lowest_single"], run["highest_single"], run["best_player"]])
	check(run["oldest"] == 35, "%s: the oldest player was %d" % [which, run["oldest"]])


func test_fifty_seasons_keep_the_town_as_it_is() -> void:
	var first := TeamDatabase.built_in_teams()
	var mean := 0.0
	var lowest := 1.0
	var highest := 0.0
	for team in first:
		mean += team.rating() / first.size()
		lowest = minf(lowest, team.rating())
		highest = maxf(highest, team.rating())
	check_near(mean, MEAN_AT_START, 0.001, "the teams of the game are rated 0.53 on average")
	check(absf(lowest - 0.372) < 0.001 and absf(highest - 0.729) < 0.001,
			"from 0.372 to 0.729 (%.3f to %.3f)" % [lowest, highest])
	for seed_value: int in [1, 2, 3]:
		var run := _run(seed_value)
		check_near(run["spreads"][0], SPREAD_AT_START, 0.001,
				"career %d starts with the teams as far apart as in the game" % seed_value)
		_check_run(run, "career %d" % seed_value)


func test_fifty_seasons_with_a_team_of_ones_own() -> void:
	var run := _run(4, "canalside-otters")
	_check_run(run, "the person's career")
	var career: Career = run["career"]
	var honours := career.honours()
	check(career.seasons.size() == SEASONS and honours["seasons"] == SEASONS
			and career.season.number == SEASONS + 1, "fifty seasons are in the history")
	check(honours["titles"][0] == run["titles"]["canalside-otters"],
			"with as many titles as the team won (%d)" % honours["titles"][0])
	var up := 0
	var down := 0
	var promoted := 0
	var relegated := 0
	var in_order := true
	for i in SEASONS:
		var entry := career.seasons[i]
		if entry["season"] != i + 1 or entry["verdict"] == "" or entry["target"] == "" \
				or entry["met"] != (entry["position"] <= entry["target_position"]):
			in_order = false
		if i == SEASONS - 1:
			continue
		var next_division: int = career.seasons[i + 1]["division"]
		up += 1 if next_division == entry["division"] - 1 else 0
		down += 1 if next_division == entry["division"] + 1 else 0
		promoted += 1 if entry["division"] > 0 and entry["position"] <= 2 else 0
		relegated += 1 if entry["division"] < 3 and entry["position"] >= 7 else 0
	check(in_order, "every season has its number, its target and a sentence")
	check(up == promoted and down == relegated and up + down >= 4
			and honours["promotions"] - promoted <= 1 and honours["relegations"] - relegated <= 1,
			"the team went up %d times and down %d times, as its places say" % [up, down])
	check(honours["targets_met"] >= 10 and honours["targets_met"] <= 40,
			"targets are met in some seasons and missed in others (%d)" % honours["targets_met"])
	var scorers := career.all_time_scorers(1000)
	var appearances := career.all_time_appearances(1000)
	var best_season := 0
	for entry in career.seasons:
		best_season = maxi(best_season, entry["scorers"][0]["goals"])
	check(scorers.size() >= 12 and appearances.size() >= scorers.size() + 3
			and scorers[0]["goals"] >= best_season and scorers[0]["goals"] >= 100,
			"%d players have started for the team and %d have scored, %s most of all with %d goals"
			% [appearances.size(), scorers.size(), scorers[0]["name"], scorers[0]["goals"]])
	var keys := {}
	var names := {}
	for entry in appearances:
		keys[entry["id"]] = true
		names[entry["name"]] = true
	check(keys.size() == appearances.size() and names.size() == appearances.size(),
			"and of all who ever played for it no two have one name")
