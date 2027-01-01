# SPDX-License-Identifier: GPL-2.0-or-later
class_name Season
extends RefCounted
## A season: four divisions of eight teams, each a league, and a cup for all
## of them whose rounds are played between the rounds of the leagues. At the
## end two teams go up and two go down between every two neighbours, and the
## next season starts from there.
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

const DIVISION_NAMES: Array[String] = [
	"Champions Division", "First Division", "Second Division", "Third Division"]
const CUP_NAME := "Town Cup"
const DIVISION_SIZE := 8
const TEAM_COUNT := 32
## Teams that go up from a division to the one above it; as many come down.
const PROMOTED := 2
## What the weather of a season is like: from its first round of the leagues to
## its last one spell follows the other, and in each spell there are matches
## by day and late ones. That is how the odd seasons are; in the even ones it
## is late where it says day, and day where it says late.
const DAY := false
const LATE := true
const SPELLS: Array[Array] = [
	[Weather.Kind.CLEAR, [DAY, LATE, LATE, DAY]],  # rounds 1 to 4
	[Weather.Kind.RAIN, [LATE, DAY, LATE]],        # rounds 5 to 7
	[Weather.Kind.SNOW, [DAY, LATE]],              # rounds 8 and 9
	[Weather.Kind.RAIN, [DAY]],                    # round 10
	[Weather.Kind.CLEAR, [LATE, DAY, DAY, LATE]],  # rounds 11 to 14
]
## One late match in so many is played in the evening, the others at night.
const EVENING_EVERY := 3
## A win in the league by this many goals or more is worth a line in the news.
const BIG_WIN := 3
## No more teams than this are named that are through to the next round.
const MOST_NAMED := 8
## A season of version 1 had two divisions.
const SAVE_VERSION := 2

## Seasons are counted from 1.
var number := 1
## The id of the person's team, or "" if every match gets a quick result.
var own_id := ""
## The leagues, the best one first.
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
## number), "cup_winner", and for every division, in their order, "champions",
## who won it, and "promoted" and "relegated", lists of those who went up and
## down from it; and for the person's team "own_team", "own_division" (-1
## without a team), "own_position" and "own_cup" (see Cup.reached()). Teams
## are ids.
var history: Array[Dictionary] = []

## The matchdays in order, each with "cup" (true or false) and "round".
var _calendar: Array[Dictionary] = []


## The first season: the eight best teams, by rating, make up the first of
## the divisions, the next eight the second and so on. With `from_the_bottom`
## the person's team starts in the last one, however good it is. Returns null
## unless there are TEAM_COUNT teams. Everything left to chance in the season
## follows from `seed_value`.
static func create(entrants: Array[TeamData], own_team_id: String, seed_value: int,
		from_the_bottom := false) -> Season:
	if entrants.size() != TEAM_COUNT:
		return null
	var ranked := ranking(entrants)
	if from_the_bottom:
		for entrant in entrants:
			if entrant.id == own_team_id:
				ranked.erase(entrant)
				ranked.append(entrant)
	var season := Season.new()
	season.own_id = own_team_id
	season.rng.seed = seed_value
	var groups: Array[Array] = []
	for i in DIVISION_NAMES.size():
		groups.append(ranked.slice(i * DIVISION_SIZE, (i + 1) * DIVISION_SIZE))
	season._set_up(groups)
	if season.division_of(own_team_id) < 0:
		season.own_id = ""
	return season


## The teams in the order in which a first season puts them into its
## divisions: by rating, the best first.
static func ranking(entrants: Array[TeamData]) -> Array[TeamData]:
	var ranked: Array[TeamData] = entrants.duplicate()
	ranked.sort_custom(func(a: TeamData, b: TeamData) -> bool:
		return a.rating() > b.rating() or (a.rating() == b.rating() and a.id < b.id))
	return ranked


## How many teams go up from a division at the end of a season.
static func going_up(division: int) -> int:
	return PROMOTED if division > 0 else 0


## How many teams go down from it.
static func going_down(division: int) -> int:
	return PROMOTED if division < DIVISION_NAMES.size() - 1 else 0


## The team with this id, or null if it does not play in this season.
func team(id: String) -> TeamData:
	for league in divisions:
		var found := league.team(id)
		if found != null:
			return found
	return null


## Makes a team play in another formation from now on, in its division and in
## the cup.
func take_formation(id: String, kind: Formation.Kind) -> void:
	for league in divisions:
		league.take_formation(id, kind)
	cup.take_formation(id, kind)


func team_name(id: String) -> String:
	var found := team(id)
	return found.name if found != null else ""


## The division a team plays in, 0 for the best one, or -1.
func division_of(team_id: String) -> int:
	for i in divisions.size():
		if divisions[i].has_team(team_id):
			return i
	return -1


## The division a team will play in next season: once this one is over,
## where its place in the table takes it.
func next_division_of(team_id: String) -> int:
	var division := division_of(team_id)
	if division < 0 or not is_over():
		return division
	var place := divisions[division].position_of(team_id)
	if place <= going_up(division):
		return division - 1
	return division + 1 if place > DIVISION_SIZE - going_down(division) else division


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


## The weather on a matchday. A day of the cup has that of the round of the
## leagues which comes next, or, after the last one, of that before it.
func weather_on(matchday: int) -> Weather.Kind:
	return _spell_of(matchday)[0]


## True if the matches of a matchday are played late, in the evening or at
## night. It follows from the matchday and the number of the season alone, so
## a season that was saved goes on as it would have.
func is_late(matchday: int) -> bool:
	var late: bool = _spell_of(matchday)[1]
	# A day of the cup is not like the round that comes next.
	if is_cup_day(matchday):
		late = not late
	return late if number % 2 == 1 else not late


## When a match of a matchday is played, at a ground where it can be played at
## these times (see GroundData.times).
func time_on(matchday: int, possible: Array[GroundData.Daytime]) -> GroundData.Daytime:
	if not is_late(matchday):
		return GroundData.Daytime.DAY
	var dusk := (matchday + number) % EVENING_EVERY == 0
	for time: GroundData.Daytime in [GroundData.Daytime.EVENING, GroundData.Daytime.NIGHT] \
			if dusk else [GroundData.Daytime.NIGHT, GroundData.Daytime.EVENING]:
		if possible.has(time):
			return time
	return GroundData.Daytime.DAY


## The weather of the round of the leagues that a matchday belongs to, and
## whether that round is played late in an odd season.
func _spell_of(matchday: int) -> Array:
	var next := clampi(matchday, 0, _calendar.size() - 1)
	while next < _calendar.size() - 1 and is_cup_day(next):
		next += 1
	while next > 0 and is_cup_day(next):
		next -= 1
	var left := round_of_matchday(next)
	for spell in SPELLS:
		var late: Array = spell[1]
		if left < late.size():
			return [spell[0], late[left]]
		left -= late.size()
	return [SPELLS[-1][0], DAY]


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
	setup.weather = weather_on(day)
	setup.seed_value = hash([rng.state, number, day]) & 0x7fffffff
	return setup


## Takes the result of the match the person's team has just played. A cup
## tie on the pitch goes to extra time and penalties by itself; a result
## that still comes in level is given a quick shoot-out here. Returns false,
## and changes nothing, if no match was waiting for a result or the result is
## that of two other teams.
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
## last two of every division change places with the first two of the one
## below it, the cup is drawn again, and the history goes along.
func next_season() -> Season:
	if not is_over():
		return null
	var groups: Array[Array] = []
	for league in divisions:
		groups.append([])
	for league in divisions:
		for id in league.standings():
			groups[next_division_of(id)].append(league.team(id))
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
	if season.cup == null:
		return null
	for league in season.divisions:
		if league.round_count() != season.divisions[0].round_count():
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


## Makes the leagues, the cup and the calendar of a season from its groups of
## teams, those of the best division first.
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
	# With a team of one's own, the news are of its division and of the best one.
	for league in divisions:
		if own != null and league != own and league != divisions[0]:
			continue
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
	if through.size() > MOST_NAMED:
		_write_surprise(ties)
	elif own_is_through:
		news.append("Also through: %s." % ", ".join(through))
	else:
		news.append("Through to the %s of the %s: %s." % [next_round, cup.name,
				", ".join(through)])


## Where there are too many winners to name, the one who had the longest way
## to go is: a team that beat another from a division far above its own.
func _write_surprise(ties: Array[Fixture]) -> void:
	var surprise: Fixture = null
	var widest := 0
	for fixture in ties:
		var steps := division_of(fixture.winner_id()) - division_of(fixture.loser_id())
		if steps > widest and not fixture.involves(own_id):
			surprise = fixture
			widest = steps
	if surprise == null:
		news.append("There were no surprises: nobody lost to a team from a lower division.")
		return
	news.append("The surprise of the round: %s of the %s beat %s of the %s." % [
			team_name(surprise.winner_id()), DIVISION_NAMES[division_of(surprise.winner_id())],
			team_name(surprise.loser_id()), DIVISION_NAMES[division_of(surprise.loser_id())]])


## Adds the season to the history and says in the news how it ended.
func _close() -> void:
	var own_division := division_of(own_id)
	var champions: Array[String] = []
	var promoted: Array[Array] = []
	var relegated: Array[Array] = []
	for i in divisions.size():
		var standings := divisions[i].standings()
		champions.append(standings[0])
		promoted.append(standings.slice(0, going_up(i)))
		relegated.append(standings.slice(standings.size() - going_down(i)))
	var entry := {"season": number, "champions": champions, "cup_winner": cup.winner_id(),
			"promoted": promoted, "relegated": relegated, "own_team": own_id,
			"own_division": own_division, "own_position": 0, "own_cup": cup.reached(own_id)}
	if own_division >= 0:
		entry["own_position"] = divisions[own_division].position_of(own_id)
	history.append(_history_entry(entry))
	news.append("%s win the %s." % [team_name(champions[0]), divisions[0].name])
	for i in range(1, divisions.size()):
		news.append("%s come up from the %s; %s go down to it." % [_names(promoted[i]),
				divisions[i].name, _names(relegated[i - 1])])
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
	for key: String in ["cup_winner", "own_team", "own_cup"]:
		entry[key] = str(values.get(key, ""))
	entry["champions"] = _ids(values.get("champions"))
	entry["champions"].resize(DIVISION_NAMES.size())
	for key: String in ["promoted", "relegated"]:
		var saved: Variant = values.get(key)
		var lists: Array[Array] = []
		for i in DIVISION_NAMES.size():
			lists.append(_ids(saved[i] if saved is Array and i < saved.size() else null))
		entry[key] = lists
	entry["own_division"] = int(values.get("own_division", -1))
	entry["own_position"] = int(values.get("own_position", 0))
	return entry


## A saved list of ids, or an empty one.
static func _ids(saved: Variant) -> Array[String]:
	var ids: Array[String] = []
	if saved is Array:
		for id: Variant in saved:
			ids.append(str(id))
	return ids
