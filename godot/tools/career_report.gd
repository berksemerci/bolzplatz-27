# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Career report: lets careers run for many seasons with quick results and
## prints what becomes of the teams: how far their ratings and those of the
## divisions lie apart, who wins, who goes up and down, how old the players of
## each division are, and what the years and the seasons do to them. The
## constants of Development are tuned on this report.
##
## Run it from the godot folder:
##
##   godot --headless --path . --script res://tools/career_report.gd -- [seasons] [careers]
##
## `seasons` is the length of a career, 50 if left out, and `careers` how
## many are run, 20 if left out, each from a seed of its own. The options:
##
##   --seed=N   the seed of the first career; 1 if left out
##   --own      one team of every career is somebody's own, a different one
##              each time, and starts at the bottom: it gets quick results
##              too, takes the newcomers the career suggests, declines all
##              swaps and lines up its best five every summer
##   --better=N the same, but it plays its matches as if every rating of its
##              players were N higher: somebody who plays better than the
##              computer. 0.15 wins 62 % of the matches against equals
##   --swaps    the same, but it also asks for one swap every summer: the one
##              that makes its best five strongest at once
##
## Without them nobody has a team and all of them manage themselves. Two runs
## with the same arguments print the same report.

## The seasons whose ratings are printed, as far as the careers are long.
const SHOWN: Array[int] = [1, 2, 3, 5, 10, 15, 20, 30, 40, 50, 75, 100]
## How many seasons lie between the two ratings of a team that are compared.
const YEARS_ON := 10
const AGES_SHOWN: Array[int] = [18, 20, 22, 24, 26, 28, 30, 32, 33, 34, 35]
## The seasons for which the ages in each division are printed.
const AGE_SEASONS: Array[int] = [1, 2, 6, 11, 21, 51]
## The bands of ages they are counted in, each from the age after the last one
## up to this one.
const AGE_BANDS: Array[int] = [21, 25, 29, 32, 35, 99]
## What a typical player is like at the start and at the end.
const TYPICAL_RATING := 0.42
const TYPICAL_COUNT := 400


## What is kept of one career.
class Run:
	## For every season the ratings of the teams when it started, in the
	## order of the career's teams.
	var ratings: Array[Array] = []
	## For every season the division each team played in.
	var divisions: Array[Array] = []
	## For every season the team that won the best division and the one that
	## won the cup, as places in the career's list of teams.
	var champions: Array[int] = []
	var cup_winners: Array[int] = []
	## The place in the list of the person's team, or -1.
	var own := -1
	## Where the person's team finished: its division and its place there.
	var own_places: Array[Vector2i] = []


var seasons := 50
var careers := 20
var first_seed := 1
var with_own := false
var better := 0.0
var with_swaps := false

var runs: Array[Run] = []
## Counted over all careers.
var retired := 0
var retired_age_sum := 0
var taken := 0
var summers := 0
var best_rating := 0.0
var highest_single_rating := 0.0
var lowest_single_rating := 1.0
var single_ratings := 0
var single_ratings_at_a_limit := 0
var top_scorer_goals := 0
var top_scorer_count := 0
## Ages and ratings of everybody at the start of every season: [sum of
## ratings, players] by age, for the five who start and for the bench.
var by_age_playing := {}
var by_age_bench := {}
## How many players of each age there were, by season and division, and of how
## many teams how many players were older than is usual in their division.
var ages_in := {}
var veterans_in := {}
## The form of everybody who started a good part of the matches, a list for
## each kind of position, and how many players went to another team.
var forms: Array[Array] = [[], [], []]
var changed_teams := 0
var age_sum_playing := 0
var age_sum_bench := 0
var players_playing := 0
var players_bench := 0


func _init() -> void:
	var numbers: Array[int] = []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			first_seed = int(argument.get_slice("=", 1))
		elif argument == "--own":
			with_own = true
		elif argument.begins_with("--better="):
			with_own = true
			better = float(argument.get_slice("=", 1))
		elif argument == "--swaps":
			with_own = true
			with_swaps = true
		elif argument.is_valid_int():
			numbers.append(maxi(1, int(argument)))
	if numbers.size() > 0:
		seasons = numbers[0]
	if numbers.size() > 1:
		careers = numbers[1]
	var started := Time.get_ticks_msec()
	for i in careers:
		runs.append(_run(first_seed + i, i))
	print("Career report: %d careers of %d seasons, %s, quick results, %.0f s" % [careers,
			seasons, "one team somebody's own who plays %+.2f better" % better if with_own
			else "nobody's team",
			(Time.get_ticks_msec() - started) / 1000.0])
	_print_ratings()
	_print_divisions()
	_print_champions()
	_print_ups_and_downs()
	_print_players()
	_print_ages()
	_print_forms()
	_print_typical()
	if with_own:
		_print_own()
	quit()


## One career from this seed, played to its end.
func _run(seed_value: int, index: int) -> Run:
	var entrants := TeamDatabase.built_in_teams()
	var own_id := entrants[index % entrants.size()].id if with_own else ""
	var career := Career.create(entrants, own_id, seed_value)
	var run := Run.new()
	run.own = index % entrants.size() if with_own else -1
	for year in seasons:
		_look_at(career, run)
		while career.due() == Career.Stage.SEASON:
			if career.season.awaits_result():
				career.record_result(_own_result(career))
			career.finish_matchday()
		var summary := career.season.summary()
		run.champions.append(_place_of(career, summary["champions"][0]))
		run.cup_winners.append(_place_of(career, summary["cup_winner"]))
		if with_own:
			run.own_places.append(Vector2i(summary["own_division"], summary["own_position"]))
		for league in career.season.divisions:
			var best := 0
			for entrant in league.teams:
				for scorer in career.season_scorers(1, entrant.id):
					best = maxi(best, scorer["goals"])
			top_scorer_goals += best
			top_scorer_count += 1
		_walk_through_summer(career)
	return run


## A quick result for the person's team, which plays as much better than it is
## rated as was asked for.
func _own_result(career: Career) -> MatchResult:
	if better == 0.0:
		return career.quick_result()
	var setup := career.season.next_setup("")
	for i in 2:
		if setup.teams[i].id == career.own_id:
			setup.teams[i] = TeamData.from_dict(setup.teams[i].to_dict())
			for player in setup.teams[i].players:
				Development.set_rating(player, player.rating() + better)
	return QuickMatch.play(setup.teams[0], setup.teams[1], career.season.rng)


## Notes what the teams and their players are like as a season starts.
func _look_at(career: Career, run: Run) -> void:
	var ratings: Array[float] = []
	var divisions: Array[int] = []
	for entrant in career.teams:
		ratings.append(entrant.rating())
		divisions.append(career.season.division_of(entrant.id))
		var members := career.squad(entrant.id)
		var where := [career.season.number, divisions[-1]]
		if not ages_in.has(where):
			ages_in[where] = {}
			veterans_in[where] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
		var veterans := 0
		for i in members.size():
			var member := members[i]
			ages_in[where][member.age] = ages_in[where].get(member.age, 0) + 1
			if member.age > Development.USUAL_UP_TO[divisions[-1]]:
				veterans += 1
			var playing := i < MatchSim.TEAM_SIZE
			var by_age := by_age_playing if playing else by_age_bench
			if not by_age.has(member.age):
				by_age[member.age] = [0.0, 0]
			by_age[member.age][0] += member.rating()
			by_age[member.age][1] += 1
			if playing:
				age_sum_playing += member.age
				players_playing += 1
			else:
				age_sum_bench += member.age
				players_bench += 1
			best_rating = maxf(best_rating, member.rating())
			for rating in PlayerAttributes.NAMES:
				if rating == &"handling" and not member.data.is_keeper():
					continue
				var value: float = member.data.attributes.get(rating)
				highest_single_rating = maxf(highest_single_rating, value)
				lowest_single_rating = minf(lowest_single_rating, value)
				single_ratings += 1
				if value <= Development.LOWEST or value >= Development.HIGHEST:
					single_ratings_at_a_limit += 1
		veterans_in[where][veterans] += 1
	run.ratings.append(ratings)
	run.divisions.append(divisions)


func _walk_through_summer(career: Career) -> void:
	summers += 1
	career.advance()
	var homes := {}
	for entrant in career.teams:
		for member in career.squad(entrant.id):
			homes[member.id] = entrant.id
			if member.season_matches >= 7:
				forms[member.group()].append(member.form)
	career.advance()
	for entry in career.retirements():
		retired += 1
		retired_age_sum += entry["age"]
	career.advance()
	career.advance()
	if with_swaps:
		_ask_for_the_best(career)
	career.advance()
	if with_own:
		career.pick_best_five()
	for entrant in career.teams:
		for member in career.squad(entrant.id):
			if member.joined != career.season.number:
				continue
			if homes.has(member.id):
				changed_teams += 1
			else:
				taken += 1


## Asks for the player who is furthest above the weakest starter of his kind,
## and gives somebody who is worth as much, mostly a youngster, for him.
func _ask_for_the_best(career: Career) -> void:
	var own := career.squad()
	var starts := Development.best_order(own).slice(0, MatchSim.TEAM_SIZE)
	var most := 0.0
	var pair: Array[CareerPlayer] = []
	for entrant in career.teams:
		if entrant.id == career.own_id:
			continue
		for theirs in career.squad(entrant.id):
			var weakest: CareerPlayer = null
			for starter: CareerPlayer in starts:
				if starter.group() == theirs.group() and (weakest == null
						or starter.data.rating() < weakest.data.rating()):
					weakest = starter
			if weakest == null:
				continue
			for mine in own:
				# A starter who leaves has to be made up for as well.
				var gain := theirs.data.rating() - (mine if starts.has(mine)
						else weakest).data.rating()
				if gain > most and career.swap_problem(mine, theirs) == "":
					most = gain
					pair = [mine, theirs]
	if not pair.is_empty():
		career.ask_for(pair[0], pair[1])


func _place_of(career: Career, team_id: String) -> int:
	for i in career.teams.size():
		if career.teams[i].id == team_id:
			return i
	return -1


func _mean(values: Array) -> float:
	var sum := 0.0
	for value: float in values:
		sum += value
	return sum / maxi(values.size(), 1)


func _spread(values: Array) -> float:
	var mean := _mean(values)
	var squares := 0.0
	for value: float in values:
		squares += (value - mean) * (value - mean)
	return sqrt(squares / maxi(values.size(), 1))


func _print_ratings() -> void:
	print("\nTEAM RATINGS (as a season starts; the mean of all careers, and the extremes)")
	print("%-7s %6s %7s %7s %8s %6s   %s" % ["season", "mean", "spread", "lowest", "highest",
			"range", "lowest and highest of any career"])
	var lowest_ever := 1.0
	var highest_ever := 0.0
	var narrowest := 1.0
	var widest := 0.0
	for season in seasons:
		var means: Array[float] = []
		var spreads: Array[float] = []
		var lows: Array[float] = []
		var highs: Array[float] = []
		for run in runs:
			var ratings: Array = run.ratings[season]
			means.append(_mean(ratings))
			spreads.append(_spread(ratings))
			lows.append(ratings.min())
			highs.append(ratings.max())
			narrowest = minf(narrowest, ratings.max() - ratings.min())
			widest = maxf(widest, ratings.max() - ratings.min())
		lowest_ever = minf(lowest_ever, lows.min())
		highest_ever = maxf(highest_ever, highs.max())
		if SHOWN.has(season + 1) or season == seasons - 1:
			print("%-7d %6.3f %7.3f %7.3f %8.3f %6.3f   %.3f to %.3f" % [season + 1,
					_mean(means), _mean(spreads), _mean(lows), _mean(highs),
					_mean(highs) - _mean(lows), lows.min(), highs.max()])
	print("in any season of any career: lowest %.3f, highest %.3f, narrowest range %.3f, "
			% [lowest_ever, highest_ever, narrowest] + "widest %.3f" % widest)


## What the divisions are like as a season starts, and how far those in them
## lie apart.
func _print_divisions() -> void:
	print("\nDIVISIONS (the mean rating of their teams as a season starts, "
			+ "and the lowest and the highest team on average)")
	var heading := "%-7s" % "season"
	for division in Season.DIVISION_NAMES:
		heading += "%24s" % division
	print(heading)
	for season in seasons:
		if not SHOWN.has(season + 1) and season != seasons - 1:
			continue
		var line := "%-7d" % (season + 1)
		for division in Season.DIVISION_NAMES.size():
			var means: Array[float] = []
			var lows: Array[float] = []
			var highs: Array[float] = []
			for run in runs:
				var ratings: Array[float] = []
				for place in run.ratings[season].size():
					if run.divisions[season][place] == division:
						ratings.append(run.ratings[season][place])
				means.append(_mean(ratings))
				lows.append(ratings.min())
				highs.append(ratings.max())
			line += "%8.3f (%.3f-%.3f)" % [_mean(means), _mean(lows), _mean(highs)]
		print(line)


func _print_champions() -> void:
	var different: Array[float] = []
	var most: Array[float] = []
	var longest: Array[float] = []
	var cups: Array[float] = []
	var best_rated := 0
	var best_three := 0
	var titles := 0
	for run in runs:
		var count := {}
		var cup_count := {}
		var streak := 0
		var longest_streak := 0
		for season in seasons:
			var champion := run.champions[season]
			count[champion] = count.get(champion, 0) + 1
			cup_count[run.cup_winners[season]] = true
			streak = streak + 1 if season > 0 and run.champions[season - 1] == champion else 1
			longest_streak = maxi(longest_streak, streak)
			var better := 0
			for rating: float in run.ratings[season]:
				if rating > run.ratings[season][champion]:
					better += 1
			titles += 1
			best_rated += 1 if better == 0 else 0
			best_three += 1 if better < 3 else 0
		different.append(count.size())
		most.append(count.values().max())
		longest.append(longest_streak)
		cups.append(cup_count.size())
	print("\nCHAMPIONS (in a career of %d seasons)" % seasons)
	print("different champions: %.1f (%d to %d)" % [_mean(different), different.min(),
			different.max()])
	print("most titles of one team: %.1f (%d to %d)" % [_mean(most), most.min(), most.max()])
	print("most titles in a row: %.1f (%d to %d)" % [_mean(longest), longest.min(),
			longest.max()])
	print("the champion was the best rated team as the season started: %.0f %%; "
			% (100.0 * best_rated / maxi(titles, 1))
			+ "one of the best three: %.0f %%" % (100.0 * best_three / maxi(titles, 1)))
	print("different cup winners: %.1f (%d to %d)" % [_mean(cups), cups.min(), cups.max()])


func _print_ups_and_downs() -> void:
	var in_first: Array[float] = []
	var fewest_years: Array[float] = []
	var most_years: Array[float] = []
	var promoted := 0
	var straight_down := 0
	var straight_up := 0
	var moved: Array[float] = []
	var rises: Array[float] = []
	var falls: Array[float] = []
	var then: Array[float] = []
	var later: Array[float] = []
	var start_then: Array[float] = []
	var end_later: Array[float] = []
	for run in runs:
		var years: Array[int] = []
		years.resize(TeamDatabase.BUILT_IN.size())
		years.fill(0)
		var biggest_rise := 0.0
		var biggest_fall := 0.0
		for season in seasons:
			for place in years.size():
				var division: int = run.divisions[season][place]
				if division == 0:
					years[place] += 1
				if season > 0 and division < run.divisions[season - 1][place] \
						and season + 1 < seasons:
					promoted += 1
					if run.divisions[season + 1][place] > division:
						straight_down += 1
					elif run.divisions[season + 1][place] < division:
						straight_up += 1
				if season == seasons - 1:
					moved.append(absi(division - run.divisions[0][place]))
				if season + YEARS_ON < seasons:
					var now: float = run.ratings[season][place]
					var after: float = run.ratings[season + YEARS_ON][place]
					then.append(now)
					later.append(after)
					biggest_rise = maxf(biggest_rise, after - now)
					biggest_fall = minf(biggest_fall, after - now)
		for place in years.size():
			start_then.append(run.ratings[0][place])
			end_later.append(run.ratings[seasons - 1][place])
		var played_in_first := 0
		for count in years:
			played_in_first += 1 if count > 0 else 0
		in_first.append(played_in_first)
		fewest_years.append(years.min())
		most_years.append(years.max())
		rises.append(biggest_rise)
		falls.append(biggest_fall)
	print("\nUPS AND DOWNS (in a career of %d seasons)" % seasons)
	print("teams that played in the %s: %.1f of %d (%d to %d)" % [Season.DIVISION_NAMES[0],
			_mean(in_first), Season.TEAM_COUNT, in_first.min(), in_first.max()])
	print("seasons there: the team with the fewest %.1f, with the most %.1f"
			% [_mean(fewest_years), _mean(most_years)])
	print("a team that came up went straight down again: %.0f %%, and up once more: %.0f %%"
			% [100.0 * straight_down / maxi(promoted, 1), 100.0 * straight_up / maxi(promoted, 1)])
	print("in the last season a team plays %.1f divisions from where it began" % _mean(moved))
	if then.is_empty():
		return
	print("the biggest rise of a rating within %d seasons: %+.3f (%+.3f to %+.3f)" % [YEARS_ON,
			_mean(rises), rises.min(), rises.max()])
	print("the biggest fall of a rating within %d seasons: %+.3f (%+.3f to %+.3f)" % [YEARS_ON,
			_mean(falls), falls.max(), falls.min()])
	print("ratings %d seasons apart go together with r = %.2f; " % [YEARS_ON,
			_correlation(then, later)]
			+ "those of the first and the last season with r = %.2f"
			% _correlation(start_then, end_later))


## How closely two lists of numbers go together, from -1 to 1.
func _correlation(a: Array[float], b: Array[float]) -> float:
	var mean_a := _mean(a)
	var mean_b := _mean(b)
	var both := 0.0
	var squares_a := 0.0
	var squares_b := 0.0
	for i in a.size():
		both += (a[i] - mean_a) * (b[i] - mean_b)
		squares_a += (a[i] - mean_a) * (a[i] - mean_a)
		squares_b += (b[i] - mean_b) * (b[i] - mean_b)
	return both / maxf(sqrt(squares_a * squares_b), 0.000001)


func _print_players() -> void:
	print("\nPLAYERS")
	print("mean age: the five who start %.1f, the bench %.1f" % [
			float(age_sum_playing) / maxi(players_playing, 1),
			float(age_sum_bench) / maxi(players_bench, 1)])
	var team_summers := float(summers * TeamDatabase.BUILT_IN.size())
	print("per team and summer: %.2f stop, at %.1f years on average; %.2f youngsters come, "
			% [retired / team_summers, float(retired_age_sum) / maxi(retired, 1),
			taken / team_summers] + "and %.2f players come from another team"
			% (changed_teams / team_summers))
	print("the best player ever was rated %.3f; single ratings went from %.3f to %.3f, "
			% [best_rating, lowest_single_rating, highest_single_rating]
			+ "and %.2f %% of them stood at a limit"
			% (100.0 * single_ratings_at_a_limit / maxi(single_ratings, 1)))
	print("the best scorer of a division scores %.1f goals in a season"
			% (float(top_scorer_goals) / maxi(top_scorer_count, 1)))
	var ages := ""
	var playing := ""
	var bench := ""
	var share := ""
	for age in AGES_SHOWN:
		var on_pitch: Array = by_age_playing.get(age, [0.0, 0])
		var off_pitch: Array = by_age_bench.get(age, [0.0, 0])
		ages += "%7d" % age
		playing += "%7s" % ("%.3f" % (on_pitch[0] / on_pitch[1]) if on_pitch[1] > 0 else "-")
		bench += "%7s" % ("%.3f" % (off_pitch[0] / off_pitch[1]) if off_pitch[1] > 0 else "-")
		share += "%6.0f%%" % (100.0 * on_pitch[1] / maxi(on_pitch[1] + off_pitch[1], 1))
	print("age                   %s" % ages)
	print("rating if he starts   %s" % playing)
	print("rating on the bench   %s" % bench)
	print("share who start       %s" % share)


## How old the players of each division are, and how many of a squad are older
## than is usual there.
func _print_ages() -> void:
	print("\nAGES BY DIVISION (share of the players, as a season starts, and how many teams "
			+ "have 0, 1, 2, 3 and more\nplayers who are older than is usual there)")
	var heading := "%-7s %-20s" % ["season", "division"]
	var from := Development.YOUNGEST
	for band in AGE_BANDS:
		heading += "%8s" % ("%d-%d" % [from, band] if band < 99 else "older")
		from = band + 1
	print(heading + "%8s%8s   %s" % ["mean", "usual", "teams with 0, 1, 2, 3, more"])
	for season in AGE_SEASONS:
		for division in Season.DIVISION_NAMES.size():
			var count: Dictionary = ages_in.get([season, division], {})
			if count.is_empty():
				continue
			var total := 0
			var sum := 0
			var usual := 0
			var in_band: Array[int] = []
			in_band.resize(AGE_BANDS.size())
			for age: int in count:
				total += count[age]
				sum += age * count[age]
				if age <= Development.USUAL_UP_TO[division]:
					usual += count[age]
				for i in AGE_BANDS.size():
					if age <= AGE_BANDS[i]:
						in_band[i] += count[age]
						break
			var line := "%-7d %-20s" % [season, Season.DIVISION_NAMES[division]]
			for part in in_band:
				line += "%7.0f%%" % (100.0 * part / total)
			var veterans: Array = veterans_in[[season, division]]
			var teams := total / float(TeamDatabase.SQUAD_SIZE)
			line += "%8.1f%7.0f%%   " % [float(sum) / total, 100.0 * usual / total]
			for i in 4:
				line += "%4.0f%%" % (100.0 * veterans[i] / teams)
			print(line + "%4.0f%%" % (100.0 * (veterans.slice(4).reduce(
					func(a: int, b: int) -> int: return a + b)) / teams))


## How the seasons of the players went, as SeasonForm sees them.
func _print_forms() -> void:
	print("\nFORM (of those who started at least 7 matches: how fast a season let them learn)")
	for kind in forms.size():
		var values: Array = forms[kind]
		values.sort()
		if values.is_empty():
			continue
		var good := values.filter(func(form: float) -> bool:
			return SeasonForm.title(form) == "Good season").size()
		var poor := values.filter(func(form: float) -> bool:
			return SeasonForm.title(form) == "Poor season").size()
		print("%-12s mean %.3f, one in ten below %.2f, one in ten above %.2f, lowest %.2f, "
				% [TeamDraft.KIND_NAMES[kind], _mean(values), _quantile(values, 0.1),
				_quantile(values, 0.9), values[0]] + "highest %.2f; good %.0f %%, poor %.0f %%"
				% [values[-1], 100.0 * good / values.size(), 100.0 * poor / values.size()])


## What becomes of a youngster of an ordinary team who plays every match, with
## ordinary seasons, with good and with poor ones only, and on the bench.
func _print_typical() -> void:
	print("\nA TYPICAL FORWARD, who is rated %.2f at 18 (the mean of %d of them)" % [
			TYPICAL_RATING, TYPICAL_COUNT])
	var heading := "%-22s" % "age"
	for age in range(Development.YOUNGEST, Development.LAST_AGE + 1):
		heading += "%6d" % age
	print(heading)
	var body: Array[float] = []
	var skill: Array[float] = []
	for line: Array in [["ordinary seasons", 1.0, 1.0], ["good seasons (1.2)", 1.0, 1.2],
			["poor seasons (0.8)", 1.0, 0.8], ["always on the bench", 0.0, 1.0]]:
		var text := "%-22s" % line[0]
		for values: Array in _typical(line[1], line[2]):
			text += "%6.3f" % values[0]
			if line[0] == "ordinary seasons":
				body.append(values[1])
				skill.append(values[2])
		print(text)
	for part: Array in [["  his body", body], ["  his skill", skill]]:
		var text := "%-22s" % part[0]
		for value: float in part[1]:
			text += "%6.3f" % value
		print(text)


## The mean rating, and those of body and skill, at every age.
func _typical(share: float, form: float) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var sums: Array[Array] = []
	for age in range(Development.YOUNGEST, Development.LAST_AGE + 1):
		sums.append([0.0, 0.0, 0.0])
	for i in TYPICAL_COUNT:
		var person := Development.newcomer(rng, PlayerSim.Role.FORWARD_LEFT,
				TYPICAL_RATING + Development.START_GAP)
		Development.set_rating(person.data, TYPICAL_RATING)
		for sum in sums:
			var body := 0.0
			var skill := 0.0
			for rating in PlayerAttributes.NAMES:
				if rating == &"handling":
					continue
				if PlayerAttributes.is_body(rating):
					body += person.data.attributes.get(rating) / PlayerAttributes.BODY_COUNT
				else:
					skill += person.data.attributes.get(rating) / 4.0
			sum[0] += person.rating() / TYPICAL_COUNT
			sum[1] += body / TYPICAL_COUNT
			sum[2] += skill / TYPICAL_COUNT
			Development.develop(person, share, form, rng)
	return sums


func _print_own() -> void:
	var total := float(maxi(runs.size() * seasons, 1))
	var count := Season.DIVISION_NAMES.size()
	var played: Array[int] = []
	played.resize(count)
	## For every division the seasons in which a career reached it, and what
	## the team was rated then compared to the average there.
	var reached: Array[Array] = []
	var behind: Array[Array] = []
	for i in count:
		reached.append([])
		behind.append([])
	var titles := 0
	var promotions := 0
	var relegations := 0
	var ends: Array[float] = []
	var ranks_end: Array[float] = []
	for run in runs:
		var best := count
		for season in seasons:
			var place := run.own_places[season]
			played[place.x] += 1
			titles += 1 if place.x == 0 and place.y == 1 else 0
			promotions += 1 if place.y <= Season.going_up(place.x) else 0
			relegations += 1 \
					if place.y > Season.DIVISION_SIZE - Season.going_down(place.x) else 0
			while best > place.x:
				best -= 1
				reached[best].append(float(season + 1))
			var others: Array[float] = []
			for i in run.divisions[season].size():
				if i != run.own and run.divisions[season][i] == place.x:
					others.append(run.ratings[season][i])
			behind[place.x].append(run.ratings[season][run.own] - _mean(others))
		ends.append(run.own_places[-1].x)
		ranks_end.append(_rank(run.ratings[seasons - 1], run.own))
	print("\nTHE TEAM OF ONE'S OWN (left to the career, with its best five every summer, "
			+ "%splaying %+.2f better than rated)" % ["one swap, " if with_swaps else "", better])
	print("%-20s %8s %8s %26s %14s" % ["", "seasons", "reached", "in season (middle half)",
			"rated there"])
	for i in count:
		reached[i].sort()
		var when := "-"
		if not reached[i].is_empty():
			when = "%.0f (%.0f to %.0f)" % [_quantile(reached[i], 0.5),
					_quantile(reached[i], 0.25), _quantile(reached[i], 0.75)]
		print("%-20s %6.0f %% %6.0f %% %26s %+14.3f" % [Season.DIVISION_NAMES[i],
				100.0 * played[i] / total, 100.0 * reached[i].size() / runs.size(), when,
				_mean(behind[i])])
	print("titles: %.1f %% of the seasons; promotions: %.1f %%; relegations: %.1f %%" % [
			100.0 * titles / total, 100.0 * promotions / total, 100.0 * relegations / total])
	print("by rating it was %.1f of %d in the last season" % [_mean(ranks_end),
			Season.TEAM_COUNT])


## The value below which this share of a sorted list lies.
func _quantile(sorted: Array, share: float) -> float:
	return sorted[clampi(floori(share * sorted.size()), 0, sorted.size() - 1)]


## The place of a team among the ratings of a season, 1 for the best.
func _rank(ratings: Array, place: int) -> int:
	var rank := 1
	for rating: float in ratings:
		if rating > ratings[place]:
			rank += 1
	return rank
