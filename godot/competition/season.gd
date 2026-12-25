# SPDX-License-Identifier: GPL-2.0-or-later
class_name Season
extends RefCounted
## A season: two divisions of eight teams, each a league, and a cup for all
## sixteen whose rounds are played between the rounds of the leagues. At the
## end two teams go up, two go down, and the next season starts from there.
##
## One team can be the person's own. Its matches are played on the pitch and
## their results handed in; every other match gets a quick result. The
## season is played matchday by matchday:
##
##   while not season.is_over():
##       if season.awaits_result():
##           # play season.next_setup() and get a MatchResult
##           season.record_result(result)
##       season.finish_matchday()
##       # show season.news and season.last_results()
##   season = season.next_season()

## What the next matchday holds for the person's team.
enum Next {
	LEAGUE_MATCH,  ## A league fixture.
	CUP_TIE,       ## A tie in the cup.
	NO_MATCH,      ## Nothing: it is out of the cup, or nobody has a team.
	SEASON_OVER,   ## Nothing: all matches of the season have been played.
}

const DIVISION_NAMES: Array[String] = ["First Division", "Second Division"]
const CUP_NAME := "Town Cup"
const DIVISION_SIZE := 8
## Teams that go up from the second division; as many go down from the first.
const PROMOTED := 2
## A win in the league by this many goals or more is worth a line in the news.
const BIG_WIN := 3
const SAVE_VERSION := 1

## Seasons are counted from 1.
var number := 1
## The id of the person's team, or "" if every match gets a quick result.
var own_id := ""
## The leagues, the first division first.
var divisions: Array[League] = []
var cup: Cup
## Every result that is not played on the pitch comes from this generator.
var rng := RandomNumberGenerator.new()
## The number of the matchday that is played next, counted from 0.
var day := 0
## What happened on the matchday played last, a sentence per entry, the most
## important first.
var news: Array[String] = []
## One entry per season that is over, the oldest first: "season" (its
## number), "champion", "second_champion" (of the second division),
## "cup_winner", "promoted" and "relegated" (two ids each), and for the
## person's team "own_team", "own_division" (0 or 1, -1 without a team),
## "own_position" and "own_cup" (see Cup.reached()). Teams are ids.
var history: Array[Dictionary] = []

## The matchdays in order, each with "cup" (true or false) and "round".
var _calendar: Array[Dictionary] = []


## The first season: the better half of the teams, by rating, makes up the
## first division. Returns null unless there are sixteen teams. Everything
## left to chance in the season follows from `seed_value`.
static func create(entrants: Array[TeamData], own_team_id: String, seed_value: int) -> Season:
	if entrants.size() != DIVISION_SIZE * DIVISION_NAMES.size():
		return null
	var ranked := entrants.duplicate()
	ranked.sort_custom(func(a: TeamData, b: TeamData) -> bool:
		return a.rating() > b.rating() or (a.rating() == b.rating() and a.id < b.id))
	var season := Season.new()
	season.own_id = own_team_id
	season.rng.seed = seed_value
	season._set_up([ranked.slice(0, DIVISION_SIZE), ranked.slice(DIVISION_SIZE)])
	if season.division_of(own_team_id) < 0:
		season.own_id = ""
	return season


## The team with this id, or null if it does not play in this season.
func team(id: String) -> TeamData:
	for league in divisions:
		var found := league.team(id)
		if found != null:
			return found
	return null


func team_name(id: String) -> String:
	var found := team(id)
	return found.name if found != null else ""


## The division a team plays in, 0 for the first, or -1.
func division_of(team_id: String) -> int:
	for i in divisions.size():
		if divisions[i].has_team(team_id):
			return i
	return -1


## The league the person's team plays in, or null if nobody has a team.
func own_league() -> League:
	var division := division_of(own_id)
	return divisions[division] if division >= 0 else null


func matchday_count() -> int:
	return _calendar.size()


func is_cup_day(matchday: int) -> bool:
	return matchday >= 0 and matchday < _calendar.size() and _calendar[matchday]["cup"]


## The round of the leagues or of the cup that a matchday stands for.
func round_of_matchday(matchday: int) -> int:
	if matchday < 0 or matchday >= _calendar.size():
		return -1
	return _calendar[matchday]["round"]


## What a matchday is called: "First Division, round 3 of 14" or "Town
## Cup, semi-final".
func matchday_title(matchday: int) -> String:
	if matchday < 0 or matchday >= _calendar.size():
		return ""
	var round_index := round_of_matchday(matchday)
	if is_cup_day(matchday):
		return "%s, %s" % [cup.name, cup.round_name(round_index).to_lower()]
	var league := own_league()
	return "%s, round %d of %d" % [league.name if league != null else "League",
			round_index + 1, divisions[0].round_count()]


## All fixtures of a matchday, played or not: those of the person's division
## first on a league day.
func fixtures_of_matchday(matchday: int) -> Array[Fixture]:
	var result: Array[Fixture] = []
	if matchday < 0 or matchday >= _calendar.size():
		return result
	var round_index := round_of_matchday(matchday)
	if is_cup_day(matchday):
		return cup.fixtures(round_index)
	var own_division := maxi(division_of(own_id), 0)
	for i in divisions.size():
		result.append_array(divisions[(own_division + i) % divisions.size()].fixtures(round_index))
	return result


## The fixtures of the matchday that was played last, with their results.
func last_results() -> Array[Fixture]:
	return fixtures_of_matchday(day - 1)


func is_over() -> bool:
	return day >= _calendar.size()


## What the next matchday holds for the person's team.
func next_kind() -> Next:
	if is_over():
		return Next.SEASON_OVER
	if next_fixture() == null:
		return Next.NO_MATCH
	return Next.CUP_TIE if is_cup_day(day) else Next.LEAGUE_MATCH


## The match of the person's team on the next matchday, or null if it has
## none. It stays the same after its result has been recorded, until the
## matchday is finished.
func next_fixture() -> Fixture:
	if is_over() or own_id == "":
		return null
	for fixture in fixtures_of_matchday(day):
		if fixture.involves(own_id) and fixture.is_drawn():
			return fixture
	return null


## What the next matchday is called, or "" when the season is over.
func next_title() -> String:
	return matchday_title(day)


## True if the person's team has a match on the next matchday that has not
## been played: the season cannot go on without its result.
func awaits_result() -> bool:
	var fixture := next_fixture()
	return fixture != null and not fixture.is_played()


## The match the person's team has to play next, ready to be started, or
## null if there is none. `control` is who plays that team: the prefix of the
## input actions, or "" to let the computer play it.
func next_setup(control := "p1") -> MatchSetup:
	if not awaits_result():
		return null
	var fixture := next_fixture()
	var setup := MatchSetup.new(team(fixture.home), team(fixture.away))
	setup.controls[0 if fixture.home == own_id else 1] = control
	setup.title = next_title()
	setup.needs_winner = is_cup_day(day)
	setup.seed_value = hash([rng.state, number, day]) & 0x7fffffff
	return setup


## Takes the result of the match the person's team has just played. A cup
## tie on the pitch goes to extra time and penalties by itself; a result
## that still comes in level is given a quick shoot-out here. Returns false, and changes nothing, if no match
## was waiting for a result or the result is that of two other teams.
func record_result(result: MatchResult) -> bool:
	if not awaits_result() or result == null:
		return false
	var fixture := next_fixture()
	if is_cup_day(day):
		if not cup.can_record(fixture, result):
			return false
		QuickMatch.settle(result, rng)
		return cup.record(fixture, result)
	return own_league().record(fixture, result)


## Gives every other match of the matchday a quick result, writes the news
## and moves on to the next matchday; after the last one the season is
## closed and added to the history. Returns false, and changes nothing, if
## the match of the person's team has not been played yet or the season is
## over.
func finish_matchday() -> bool:
	if is_over() or awaits_result():
		return false
	var round_index := round_of_matchday(day)
	if is_cup_day(day):
		cup.play_round(round_index, rng)
	else:
		for league in divisions:
			league.play_round(round_index, rng)
	day += 1
	news.clear()
	if is_cup_day(day - 1):
		_write_cup_news(round_index)
	else:
		_write_league_news(round_index)
	if is_over():
		_close()
	return true


## The whole matchday in one step: record_result() if the person's team has
## a match, then finish_matchday().
func play_matchday(result: MatchResult = null) -> bool:
	if awaits_result() and not record_result(result):
		return false
	return finish_matchday()


## What became of this season, as it stands in the history, or an empty
## dictionary as long as it is not over.
func summary() -> Dictionary:
	if not is_over() or history.is_empty() or history[-1]["season"] != number:
		return {}
	return history[-1]


## The season after this one, or null as long as this one is not over. The
## last two of the first division change places with the first two of the
## second, the cup is drawn again, and the history goes along.
func next_season() -> Season:
	if not is_over():
		return null
	var groups: Array[Array] = [[], []]
	for division in divisions.size():
		var standings := divisions[division].standings()
		for place in standings.size():
			var moves := place >= standings.size() - PROMOTED if division == 0 \
					else place < PROMOTED
			groups[1 - division if moves else division].append(
					divisions[division].team(standings[place]))
	var season := Season.new()
	season.number = number + 1
	season.own_id = own_id
	season.history = history.duplicate(true)
	season.rng.seed = hash([rng.state, number])
	season._set_up(groups)
	return season


func to_dict() -> Dictionary:
	var leagues := []
	for league in divisions:
		leagues.append(league.to_dict())
	# A random generator's numbers are too long for the numbers of JSON.
	return {"version": SAVE_VERSION, "number": number, "own": own_id,
			"rng_seed": str(rng.seed), "rng_state": str(rng.state),
			"divisions": leagues, "cup": cup.to_dict(), "news": news, "history": history}


## The season as it was saved, or null if `values` is not a saved season.
## Teams that no longer exist are replaced by stand-ins, so the season can
## be played to its end.
static func from_dict(values: Dictionary, database: TeamDatabase) -> Season:
	var season := Season.new()
	season.number = maxi(int(values.get("number", 1)), 1)
	var leagues: Variant = values.get("divisions")
	var saved_cup: Variant = values.get("cup")
	if not leagues is Array or leagues.size() != DIVISION_NAMES.size() \
			or not saved_cup is Dictionary:
		return null
	for saved_league: Variant in leagues:
		var league := League.from_dict(saved_league, database) \
				if saved_league is Dictionary else null
		if league == null or league.round_count() != (league.teams.size() - 1) * 2:
			return null
		season.divisions.append(league)
	season.cup = Cup.from_dict(saved_cup, database)
	if season.cup == null or season.divisions[0].round_count() != season.divisions[1].round_count():
		return null
	season.own_id = str(values.get("own", ""))
	if season.division_of(season.own_id) < 0:
		season.own_id = ""
	season.rng.seed = str(values.get("rng_seed", "0")).to_int()
	season.rng.state = str(values.get("rng_state", "0")).to_int()
	season._make_calendar()
	season.day = season._first_open_matchday()
	var saved_news: Variant = values.get("news", [])
	if saved_news is Array:
		for line: Variant in saved_news:
			season.news.append(str(line))
	var saved_history: Variant = values.get("history", [])
	if saved_history is Array:
		for entry: Variant in saved_history:
			if entry is Dictionary:
				season.history.append(_history_entry(entry))
	return season


## "1st", "2nd", "3rd", "4th" and so on.
static func ordinal(place: int) -> String:
	@warning_ignore("integer_division")
	if place / 10 % 10 != 1:
		match place % 10:
			1:
				return "%dst" % place
			2:
				return "%dnd" % place
			3:
				return "%drd" % place
	return "%dth" % place


## A result as a sentence: "A beat B 2:1", "A won 2:1 at B", "A and B drew
## 1:1", "A beat B on penalties (4:3) after a 1:1 draw".
func headline(fixture: Fixture) -> String:
	if not fixture.is_played():
		return ""
	var result := fixture.result
	var home := team_name(fixture.home)
	var away := team_name(fixture.away)
	var winner := result.winner()
	if winner < 0:
		return "%s and %s drew %d:%d" % [home, away, result.score[0], result.score[1]]
	var names: Array[String] = [home, away]
	if result.score[0] == result.score[1]:
		return "%s beat %s on penalties (%d:%d) after a %d:%d draw" % [names[winner],
				names[1 - winner], result.shootout[winner], result.shootout[1 - winner],
				result.score[0], result.score[1]]
	if winner == 0:
		return "%s beat %s %d:%d" % [home, away, result.score[0], result.score[1]]
	return "%s won %d:%d at %s" % [away, result.score[1], result.score[0], home]


## Makes the leagues, the cup and the calendar of a season from its two
## groups of teams, the first division first.
func _set_up(groups: Array) -> void:
	divisions.clear()
	var everybody: Array[TeamData] = []
	for i in DIVISION_NAMES.size():
		var entrants: Array[TeamData] = []
		entrants.assign(groups[i])
		everybody.append_array(entrants)
		divisions.append(League.create(DIVISION_NAMES[i], entrants, rng))
	cup = Cup.create(CUP_NAME, everybody, rng)
	_make_calendar()
	day = 0


## Spreads the rounds of the cup evenly between the rounds of the leagues.
func _make_calendar() -> void:
	_calendar.clear()
	var league_rounds := divisions[0].round_count()
	var cup_rounds := cup.round_count()
	var next_cup_round := 0
	for round_index in league_rounds:
		@warning_ignore("integer_division")
		while next_cup_round < cup_rounds \
				and (next_cup_round + 1) * league_rounds / (cup_rounds + 1) <= round_index:
			_calendar.append({"cup": true, "round": next_cup_round})
			next_cup_round += 1
		_calendar.append({"cup": false, "round": round_index})
	while next_cup_round < cup_rounds:
		_calendar.append({"cup": true, "round": next_cup_round})
		next_cup_round += 1


## The first matchday that still has a match to play.
func _first_open_matchday() -> int:
	for matchday in _calendar.size():
		for fixture in fixtures_of_matchday(matchday):
			if not fixture.is_played():
				return matchday
	return _calendar.size()


func _write_league_news(round_index: int) -> void:
	var own := own_league()
	if own != null:
		for fixture in own.fixtures(round_index):
			if fixture.involves(own_id):
				news.append(headline(fixture) + ".")
		news.append("%s are %s in the %s." % [team_name(own_id),
				ordinal(own.position_of(own_id)), own.name])
	for league in divisions:
		var top := league.table()[0]
		if top.team_id != own_id:
			news.append("%s lead the %s with %d points." % [team_name(top.team_id), league.name,
					top.points()])
	var biggest: Fixture = null
	for fixture in fixtures_of_matchday(day - 1):
		var margin := absi(fixture.result.score[0] - fixture.result.score[1])
		if margin >= BIG_WIN and not fixture.involves(own_id) and (biggest == null
				or margin > absi(biggest.result.score[0] - biggest.result.score[1])):
			biggest = fixture
	if biggest != null:
		news.append("The biggest win of the round: %s." % headline(biggest))


func _write_cup_news(round_index: int) -> void:
	var ties := cup.fixtures(round_index)
	if round_index == cup.round_count() - 1:
		news.append(headline(ties[0]) + ".")
		news.append("%s win the %s." % [team_name(cup.winner_id()), cup.name])
		return
	var next_round := cup.round_name(round_index + 1).to_lower()
	var own_is_through := false
	var through: Array[String] = []
	for fixture in ties:
		if not fixture.involves(own_id):
			through.append(team_name(fixture.winner_id()))
			continue
		news.append(headline(fixture) + ".")
		own_is_through = fixture.winner_id() == own_id
		if own_is_through:
			news.append("%s are through to the %s of the %s." % [team_name(own_id), next_round,
					cup.name])
		else:
			news.append("%s are out of the %s." % [team_name(own_id), cup.name])
	if own_is_through:
		news.append("Also through: %s." % ", ".join(through))
	else:
		news.append("Through to the %s of the %s: %s." % [next_round, cup.name,
				", ".join(through)])


## Adds the season to the history and says in the news how it ended.
func _close() -> void:
	var first := divisions[0].standings()
	var second := divisions[1].standings()
	var own_division := division_of(own_id)
	var entry := {"season": number, "champion": first[0], "second_champion": second[0],
			"cup_winner": cup.winner_id(), "promoted": second.slice(0, PROMOTED),
			"relegated": first.slice(first.size() - PROMOTED), "own_team": own_id,
			"own_division": own_division, "own_position": 0, "own_cup": cup.reached(own_id)}
	if own_division >= 0:
		entry["own_position"] = divisions[own_division].position_of(own_id)
	history.append(_history_entry(entry))
	news.append("%s are champions of the %s." % [team_name(first[0]), divisions[0].name])
	news.append("%s go down; %s come up from the %s." % [_names(entry["relegated"]),
			_names(entry["promoted"]), divisions[1].name])
	if own_division >= 0:
		news.append("%s finish %s in the %s." % [team_name(own_id),
				ordinal(entry["own_position"]), divisions[own_division].name])


## "A and B" for a list of ids.
func _names(ids: Array) -> String:
	var names: Array[String] = []
	for id: String in ids:
		names.append(team_name(id))
	return " and ".join(names)


## An entry of the history with every value of the kind it should be,
## whatever JSON made of it.
static func _history_entry(values: Dictionary) -> Dictionary:
	var entry := {"season": int(values.get("season", 0))}
	for key: String in ["champion", "second_champion", "cup_winner", "own_team", "own_cup"]:
		entry[key] = str(values.get(key, ""))
	for key: String in ["promoted", "relegated"]:
		var ids: Array[String] = []
		var saved: Variant = values.get(key, [])
		if saved is Array:
			for id: Variant in saved:
				ids.append(str(id))
		entry[key] = ids
	entry["own_division"] = int(values.get("own_division", -1))
	entry["own_position"] = int(values.get("own_position", 0))
	return entry
