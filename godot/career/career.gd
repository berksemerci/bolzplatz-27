# SPDX-License-Identifier: GPL-2.0-or-later
class_name Career
extends RefCounted
## A career: one team of the person's over many seasons, in a town of
## thirty-two teams whose players grow, age, stop and are followed by others.
## Whichever team that is, it starts in the lowest division, with players of
## that level, and has to climb from there.
##
## The career owns copies of the teams: nothing it does changes the teams of
## the game or the ones somebody made. It holds the season that is being
## played, an ordinary Season of those copies, and between two seasons
## it walks through the summer:
##
##   while career.due() == Career.Stage.SEASON:
##       # play career.season as any season: next_setup(), record_result(),
##       # finish_matchday()
##   while career.due() != Career.Stage.SEASON:
##       # show what the stage is about and take the person's choices
##       career.advance()
##
## Every step of the summer can be left to the career: advance() goes on
## with what it would do itself, finish_summer() walks to the next season in
## one go.
##
## Results may be handed to the career or straight to its season. The career
## reads what has been played off the fixtures whenever it is asked
## anything, and counts for every match the five who start for a team at
## that moment. So change the line-up of the person's team through the
## career, which looks at the fixtures first.

## What is due.
enum Stage {
	SEASON,       ## A season is being played.
	SUMMARY,      ## The season is over: how it went and whether the target was met.
	DEVELOPMENT,  ## Everybody is a year older: who grew and who lost.
	RETIREMENTS,  ## Who stops playing.
	NEWCOMERS,    ## Youngsters have come: whom to take, and in whose place.
	OFFERS,       ## Other teams offer swaps, and one can be asked for.
}

## A career of version 1 had two divisions.
const SAVE_VERSION := 2
const TEAM_COUNT := Season.TEAM_COUNT
## Youngsters who come to every team each summer whatever happens, and
## those who come for the position of every player of the team who stops.
const NEWCOMERS := 2
const FOLLOWERS := 2
## The most teams that offer a swap in a summer.
const MOST_OFFERS := 2
## A team that offers a swap never loses by it in its own eyes, and gains at
## most this much in worth.
const FAIR_GAIN := 0.02
## Swaps are offered by teams that play at most this many divisions away.
const OFFERS_REACH := 1
## The two players of an offer are at least this many years apart: what is
## swapped is youth for experience.
const YEARS_APART := 3
## The scorers that are kept for every season of the history.
const SCORERS_KEPT := 5
## The most lines about money that are kept, the latest ones.
const INCOME_KEPT := 60
const STAGE_TITLES: Array[String] = [
	"Season", "Season summary", "Development", "Retirements", "Newcomers", "Swap offers"]
## What is expected of a team, for every division from the best one down.
## Each entry: the place among the ratings of its division up to which it
## applies, the place in the table that has to be reached, and its name.
const TARGETS: Array[Array] = [
	[[2, 2, "Finish in the top two"], [5, 4, "Finish in the top half"], [8, 6, "Stay up"]],
	[[2, 2, "Win promotion"], [5, 4, "Finish in the top half"], [8, 6, "Stay up"]],
	[[2, 2, "Win promotion"], [5, 4, "Finish in the top half"], [8, 6, "Stay up"]],
	[[2, 2, "Win promotion"], [5, 4, "Finish in the top half"], [8, 7, "Stay off the bottom"]]]
## Whoever finishes this many places above the one that was asked for has done
## far better.
const FAR_BETTER := 2
## A second player of the same name in a squad is told apart by these.
const NAMESAKES: Array[String] = ["II", "III", "IV", "V", "VI", "VII", "VIII"]

## What the career is called. A CareerStore saves it under this name.
var name := ""
## The id of the person's team, or "" for a career that only watches.
var own_id := ""
## Real seconds of play per half in the matches on the pitch, and how well the
## computer plays in them, from 0 to SeasonStore.HIGHEST_LEVEL. The career
## only keeps them for whoever shows it.
var half_seconds := SeasonStore.HALF_SECONDS
var level := SeasonStore.LEVEL
## All teams of the town, copies that belong to the career.
var teams: Array[TeamData] = []
## The season that is being played, or in the summer the one that has ended.
var season: Season
## Everything the career leaves to chance comes from this generator; the
## results of a season come from the generator of the season.
var rng := RandomNumberGenerator.new()
## What is due. Ask due() for it, which first reads what has been played.
var stage := Stage.SEASON
## What is expected of the person's team this season: "text" (what it is
## called), "position" (the place in the table it has to reach), "division"
## and "rank" (its place among the ratings of its division when the season
## started). Empty without a team.
var target := {}
## One entry for every season the person's team has finished, the oldest
## first: "season", "division" (0 for the best one), "position", "cup" (see
## Cup.reached()), "target" and "target_position", "met", "verdict" (a
## sentence on how the season went against the target) and "scorers" (the
## best of the team, see season_scorers()).
var seasons: Array[Dictionary] = []
## The ground of the person's team, and the money there is to build it up.
var home := HomeGround.new()
var money := 0
## What the town thinks of the team, and what that brings to the ground.
var reputation := Reputation.new()
## What the money came from, the oldest first: "season", "day" (the matchday,
## or Season.matchday_count() for what the end of the season brought), "text"
## and "amount". Only the last INCOME_KEPT are kept.
var income: Array[Dictionary] = []

## What the career knows about every player of its teams.
var _people: Dictionary[PlayerData, CareerPlayer] = {}
## The key given to a player last.
var _last_id := 0
## The matchdays of the season whose matches have all been counted, and
## whether the match of the person's team on the day after them has been.
var _tallied_days := 0
var _own_tallied := false
## What players did for the person's team in all seasons, by their key:
## "id", "name", "goals", "matches", "first" and "last" (seasons).
var _records := {}
## Who stopped this summer: "id", "name", "age", "team" (its id),
## "team_name", "role", "matches" and "goals".
var _retired: Array[Dictionary] = []
## The youngsters the person's team can still take this summer.
var _newcomers: Array[CareerPlayer] = []
var _offers: Array[SwapOffer] = []
## True once a swap the person asked for has been made this summer.
var _asked := false
## How many matches the person's team has won in a row.
var _run := 0


## A new career with copies of these teams, of which the one with this id is
## the person's ("" to only watch). That one starts in the lowest division
## with players of its level, see beginner(). Every player is given an age.
## Returns null unless there are TEAM_COUNT teams that can play, each with an
## id of its own. Everything left to chance follows from `seed_value`.
static func create(entrants: Array[TeamData], own_team_id: String, seed_value: int,
		career_name := "") -> Career:
	if entrants.size() != TEAM_COUNT:
		return null
	var career := Career.new()
	career.name = career_name
	career.rng.seed = seed_value
	for entrant in entrants:
		if entrant == null or entrant.problem() != "" or career.team(entrant.id) != null:
			return null
		career.teams.append(career._adopt(beginner(entrant, entrants)
				if entrant.id == own_team_id else entrant))
	career.own_id = own_team_id if career.team(own_team_id) != null else ""
	career.season = Season.create(career.teams, career.own_id, career.rng.randi(), true)
	career.target = career._expectation()
	return career


## How good a team is that begins a career among these teams: like the others
## it meets in the lowest division, on average.
static func starting_level(own_team_id: String, entrants: Array[TeamData]) -> float:
	var others := Season.ranking(entrants).filter(
			func(entrant: TeamData) -> bool: return entrant.id != own_team_id)
	var sum := 0.0
	var opponents := others.slice(1 - Season.DIVISION_SIZE)
	for opponent: TeamData in opponents:
		sum += opponent.rating()
	return sum / maxi(opponents.size(), 1)


## A team as it begins a career among these teams: a copy whose players have
## the level of the lowest division. They keep their names, looks and
## positions, and who is better than whom.
static func beginner(source: TeamData, entrants: Array[TeamData]) -> TeamData:
	var copy := TeamData.from_dict(source.to_dict())
	copy.built_in = source.built_in
	Development.set_level(copy, starting_level(source.id, entrants))
	return copy


## The team with this id, or null.
func team(id: String) -> TeamData:
	for entrant in teams:
		if entrant.id == id:
			return entrant
	return null


## The person's team, or null.
func own_team() -> TeamData:
	return team(own_id)


## What the career knows about a player of one of its teams, or null.
func person(player: PlayerData) -> CareerPlayer:
	return _people.get(player)


## The team a player is in, or null: he has stopped, or has not been taken.
func team_of(member: CareerPlayer) -> TeamData:
	for entrant in teams:
		if member != null and entrant.players.has(member.data):
			return entrant
	return null


## The squad of a team, the person's if no id is given, in the order in
## which it plays: the first five start. Each entry has the player with his
## ratings, his age, his matches and goals, and how he changed last summer.
func squad(team_id := "") -> Array[CareerPlayer]:
	_catch_up()
	return _squad(team(team_id if team_id != "" else own_id))


## What is due: a season to play, or a step of the summer.
func due() -> Stage:
	_catch_up()
	return stage


## What a stage is called on a screen.
static func stage_title(which: Stage) -> String:
	return STAGE_TITLES[which]


## Takes the result of the match the person's team has just played, as
## Season.record_result() does.
func record_result(result: MatchResult) -> bool:
	_catch_up()
	if stage != Stage.SEASON or not season.record_result(result):
		return false
	_catch_up()
	return true


## Gives the other matches of the matchday their results and moves on, as
## Season.finish_matchday() does.
func finish_matchday() -> bool:
	_catch_up()
	if stage != Stage.SEASON or not season.finish_matchday():
		return false
	_catch_up()
	return true


## The whole matchday in one step, as Season.play_matchday() does.
func play_matchday(result: MatchResult = null) -> bool:
	_catch_up()
	if stage == Stage.SEASON and season.awaits_result() and not record_result(result):
		return false
	return finish_matchday()


## Where the person's team plays at home, with what its reputation has brought
## there. `built` is its ground as it would be with something else built.
func home_ground(built: HomeGround = null) -> GroundData:
	_catch_up()
	var ground := (built if built != null else home).ground(own_team())
	ground.kiosk = reputation.kiosk
	ground.adverts = reputation.adverts
	return ground


## How many people watch a match at home on a matchday: the same number
## however often it is asked for.
func crowd(day: int) -> int:
	var chance := RandomNumberGenerator.new()
	chance.seed = hash([own_id, season.number, day])
	return Earnings.crowd(home.capacity(), home.appeal(), season.division_of(own_id),
			chance.randf())


## How many people watch an ordinary match at home.
func usual_crowd() -> int:
	return Earnings.crowd(home.capacity(), home.appeal(), season.division_of(own_id), 0.5)


## Builds up the ground of the person's team and pays for it: every part is
## brought to the step `wanted` gives for it, see HomeGround.build(). Returns
## false, and changes nothing, if something stands in the way or there is not
## enough money.
func build(wanted: Array[int], floor := HomeGround.Floor.COURT) -> bool:
	_catch_up()
	if own_id == "" or home.problem(wanted) != "":
		return false
	var price := home.cost(wanted)
	if price > money or not home.build(wanted, floor):
		return false
	money -= price
	return true


## What came in last, all of it on one matchday: lines as in `income`.
func latest_income() -> Array[Dictionary]:
	_catch_up()
	var latest: Array[Dictionary] = []
	for entry in income:
		if entry["season"] == income[-1]["season"] and entry["day"] == income[-1]["day"]:
			latest.append(entry)
	return latest


## A quick result for the match the person's team has to play next, for
## somebody who would rather not play it, or null if there is no such match.
## It still has to be handed to record_result().
func quick_result() -> MatchResult:
	_catch_up()
	var setup := season.next_setup("") if stage == Stage.SEASON else null
	if setup == null:
		return null
	return QuickMatch.play(setup.teams[0], setup.teams[1], season.rng)


## Lets two players of the person's team change places in its squad: one of
## the five with one on the bench, or two of the five with each other.
## Places are counted from 0, as in squad(). Returns false, and changes
## nothing, if the first player would no longer be a goalkeeper.
func change_places(first: int, second: int) -> bool:
	var order := squad()
	if first < 0 or second < 0 or first >= order.size() or second >= order.size():
		return false
	var moved := order[first]
	order[first] = order[second]
	order[second] = moved
	return set_order(order)


## Puts the squad of the person's team into this order. Returns false, and
## changes nothing, unless these are exactly its players with a goalkeeper
## first.
func set_order(order: Array[CareerPlayer]) -> bool:
	var members := squad()
	if order.size() != members.size() or order.is_empty() or not order[0].data.is_keeper():
		return false
	for member in members:
		if order.count(member) != 1:
			return false
	_put_in_order(own_team(), order)
	return true


## Puts the squad of the person's team into the order in which it plays
## best: see Development.best_order().
func pick_best_five() -> void:
	var members := squad()
	if not members.is_empty():
		_put_in_order(own_team(), Development.best_order(members))


## How good the best five of the person's team are, from 0 to 1, whoever is
## lined up right now.
func best_five_rating() -> float:
	var five := Development.best_order(_squad(own_team())).slice(0, MatchSim.TEAM_SIZE)
	var sum := 0.0
	for member in five:
		sum += member.rating()
	return sum / maxi(five.size(), 1)


## Finishes the step of the summer that is due and goes on to the next one,
## which it returns. What the person has left open is settled: newcomers
## take the places of those who stop, and offers nobody answered are
## declined. With `with_defaults` the career also takes the newcomers it
## would take itself, see suggested_signings(). During a season nothing
## happens.
func advance(with_defaults := true) -> Stage:
	_catch_up()
	match stage:
		Stage.SUMMARY:
			_develop_everybody()
		Stage.DEVELOPMENT:
			_draw_retirements()
		Stage.RETIREMENTS:
			_bring_newcomers()
		Stage.NEWCOMERS:
			_settle_newcomers(with_defaults)
			_make_offers()
		Stage.OFFERS:
			_start_next_season()
	return stage


## Walks through what is left of the summer with what the career would do
## itself, until the next season has started. `with_defaults` is that of
## advance(). Returns false during a season that is not over.
func finish_summer(with_defaults := true) -> bool:
	if due() == Stage.SEASON:
		return false
	while stage != Stage.SEASON:
		advance(with_defaults)
	return true


## How the season that has just ended went for the person's team: its entry
## in `seasons`, or an empty dictionary during a season and without a team.
func season_report() -> Dictionary:
	if due() == Stage.SEASON or seasons.is_empty() or seasons[-1]["season"] != season.number:
		return {}
	return seasons[-1]


## The squad of a team, the person's if no id is given, with those first
## who gained most last summer and those last who lost most.
func development_report(team_id := "") -> Array[CareerPlayer]:
	var members := squad(team_id)
	members.sort_custom(func(a: CareerPlayer, b: CareerPlayer) -> bool:
		return a.rating_change() > b.rating_change() \
				or (a.rating_change() == b.rating_change() and a.id < b.id))
	return members


## Who stopped this summer, those of the person's team first: for each
## "id", "name", "age", "team" (its id), "team_name", "role", "matches" and
## "goals". Empty from the end of a season to the step of the retirements;
## during a season these are still those of the summer before it.
func retirements() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for own_first: bool in [true, false]:
		for entry in _retired:
			if (entry["team"] == own_id) == own_first:
				result.append(entry)
	return result


## The youngsters the person's team can still take this summer.
func newcomers() -> Array[CareerPlayer]:
	_catch_up()
	return _newcomers.duplicate()


## The players of the person's team who stop and whose places are still
## open: each of them is followed by a newcomer before the summer is over.
func open_places() -> Array[CareerPlayer]:
	var result: Array[CareerPlayer] = []
	for member in squad():
		if member.retiring:
			result.append(member)
	return result


## What the career would do with the newcomers who are left, as the teams of
## the computer do it: each entry is a newcomer and the player whose place he
## takes. The best newcomer of the same kind of position follows each player
## who stops. Another newcomer takes the place of the one worth least among
## those of his kind who are not the best of the squad, if he is worth more.
func suggested_signings() -> Array[Array]:
	_catch_up()
	return _plan(_squad(own_team()), _newcomers, true)


## Why this newcomer cannot take the place of this player of the person's
## team, or "" if he can.
func signing_problem(newcomer: CareerPlayer, instead_of: CareerPlayer) -> String:
	if due() != Stage.NEWCOMERS:
		return "Newcomers are taken in the summer."
	if not _newcomers.has(newcomer):
		return "He is not one of the newcomers."
	var members := _squad(own_team())
	if not members.has(instead_of):
		return "He is not in the squad."
	members[members.find(instead_of)] = newcomer
	var left := _newcomers.duplicate()
	left.erase(newcomer)
	var open := 0
	var in_goal := false
	for member in members:
		if member.retiring:
			open += 1
		if member.data.is_keeper():
			in_goal = true
	if left.size() < open:
		return "A newcomer has to be left for the place of everybody who stops."
	if not in_goal or (not _has_keeper(members) and (open == 0 or _best_of_kind(left,
			CareerPlayer.Group.KEEPER) == null)):
		return "The squad needs a goalkeeper."
	return ""


## A newcomer takes the place of a player of the person's team, who leaves:
## he stops anyway, or he is let go. The newcomer gets his number. If he
## takes the place of one of the five, the best of the bench in that
## position starts instead of him, should there be a better one. Returns
## false, and changes nothing, if signing_problem() names a problem.
func sign(newcomer: CareerPlayer, instead_of: CareerPlayer) -> bool:
	if signing_problem(newcomer, instead_of) != "":
		return false
	_newcomers.erase(newcomer)
	_replace(own_team(), instead_of, newcomer)
	return true


## The swaps other teams offer this summer.
func offers() -> Array[SwapOffer]:
	_catch_up()
	return _offers.duplicate()


## Makes the swap of an offer: the two players change teams and take each
## other's place and number. Other offers for the same player are gone with
## him. Returns false if the offer is not one of this summer's.
func accept_offer(offer: SwapOffer) -> bool:
	if due() != Stage.OFFERS or not _offers.has(offer) or not _stands(offer):
		return false
	_exchange(team(offer.team_id), offer.theirs, offer.yours)
	_offers.erase(offer)
	for other in _offers.duplicate():
		if not _stands(other):
			_offers.erase(other)
	return true


## Turns an offer down.
func decline_offer(offer: SwapOffer) -> void:
	_offers.erase(offer)


## True if the person can still ask another team for a swap this summer.
func can_ask() -> bool:
	return due() == Stage.OFFERS and own_id != "" and not _asked


## Why another team would not give `theirs` for `mine`, a player of the
## person's team, or "" if it would: both play the same kind of position and
## the team does not lose by it, see Development.worth().
func swap_problem(mine: CareerPlayer, theirs: CareerPlayer) -> String:
	if due() != Stage.OFFERS:
		return "Swaps are made in the summer."
	if _asked:
		return "One swap can be asked for in a summer."
	var own := own_team()
	var other := team_of(theirs)
	if own == null or team_of(mine) != own:
		return "He is not in the squad."
	if other == null or other == own:
		return "He does not play for another team."
	if mine.group() != theirs.group():
		return "%s want a player for the same position." % other.name
	if _brings_namesakes(other, theirs, mine):
		return "Two players of one name cannot play for the same team."
	if Development.worth(mine) < Development.worth(theirs):
		return "%s would lose by it." % other.name
	return ""


## Asks another team to give `theirs` for `mine`. If it agrees, the swap is
## made and no other can be asked for this summer. Returns false, and
## changes nothing, if swap_problem() names a problem.
func ask_for(mine: CareerPlayer, theirs: CareerPlayer) -> bool:
	if swap_problem(mine, theirs) != "":
		return false
	_exchange(team_of(theirs), theirs, mine)
	_asked = true
	for offer in _offers.duplicate():
		if not _stands(offer):
			_offers.erase(offer)
	return true


## What the person's team has won over the career: "seasons" (finished),
## "titles" (how many of each division, from the best one down), "cups",
## "promotions", "relegations" and "targets_met".
func honours() -> Dictionary:
	var titles: Array[int] = []
	titles.resize(Season.DIVISION_NAMES.size())
	var result := {"seasons": seasons.size(), "titles": titles, "cups": 0,
			"promotions": 0, "relegations": 0, "targets_met": 0}
	for entry in seasons:
		var division: int = entry["division"]
		var position: int = entry["position"]
		if position == 1:
			titles[division] += 1
		if position <= Season.going_up(division):
			result["promotions"] += 1
		if position > Season.DIVISION_SIZE - Season.going_down(division):
			result["relegations"] += 1
		if entry["cup"] == "Winner":
			result["cups"] += 1
		if entry["met"]:
			result["targets_met"] += 1
	return result


## The best scorers of a team this season, the person's if no id is given:
## for each "id", "name", "goals" and "matches", the one with the most goals
## first, and of two with as many the one who needed fewer matches.
func season_scorers(count := SCORERS_KEPT, team_id := "") -> Array[Dictionary]:
	_catch_up()
	return _scorers_of(team(team_id if team_id != "" else own_id), count)


## The best scorers the person's team has had in all its seasons, in the
## same order: for each "id", "name", "goals", "matches", and the "first" and
## the "last" season he played for it. Only what a player did for this team
## counts, and each is counted by his key, not by his name.
func all_time_scorers(count := 10) -> Array[Dictionary]:
	_catch_up()
	var result: Array[Dictionary] = []
	for record: Dictionary in _records.values():
		if record["goals"] > 0:
			result.append(record.duplicate())
	result.sort_custom(_scored_more)
	return result.slice(0, count)


## The players with the most matches for the person's team in all its
## seasons, with the same entries as all_time_scorers(): the one with the
## most matches first, and of two with as many the one with more goals.
func all_time_appearances(count := 10) -> Array[Dictionary]:
	_catch_up()
	var result: Array[Dictionary] = []
	for record: Dictionary in _records.values():
		result.append(record.duplicate())
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["matches"] != b["matches"]:
			return a["matches"] > b["matches"]
		return a["goals"] > b["goals"] or (a["goals"] == b["goals"] and a["id"] < b["id"]))
	return result.slice(0, count)


func to_dict() -> Dictionary:
	_catch_up()
	var saved_teams := []
	for entrant in teams:
		var people := []
		for member in _squad(entrant):
			people.append(member.to_dict())
		saved_teams.append({"team": entrant.to_dict(), "built_in": entrant.built_in,
				"people": people})
	var saved_newcomers := []
	for newcomer in _newcomers:
		saved_newcomers.append(newcomer.to_dict(true))
	var saved_offers := []
	for offer in _offers:
		saved_offers.append({"team": offer.team_id, "theirs": offer.theirs.id,
				"yours": offer.yours.id})
	# A random generator's numbers are too long for the numbers of JSON.
	return {"version": SAVE_VERSION, "name": name, "own": own_id,
			"half_seconds": half_seconds, "level": level,
			"rng_seed": str(rng.seed), "rng_state": str(rng.state), "stage": int(stage),
			"last_id": _last_id, "tallied_days": _tallied_days, "own_tallied": _own_tallied,
			"target": target, "seasons": seasons, "records": _records.values(),
			"retired": _retired, "newcomers": saved_newcomers, "offers": saved_offers,
			"asked": _asked, "home": home.to_dict(), "money": money, "income": income,
			"reputation": reputation.to_dict(),
			"run": _run, "teams": saved_teams, "season": season.to_dict()}


## The career as it was saved, or null if `values` is not a saved career:
## it is of another version, it does not have TEAM_COUNT teams that can play
## with eight players each, or its season is not one of those teams.
static func from_dict(values: Dictionary) -> Career:
	if SavedValues.whole(values, "version") != SAVE_VERSION:
		return null
	var career := Career.new()
	career.name = SavedValues.text(values, "name")
	career.half_seconds = clampf(SavedValues.number(values, "half_seconds",
			SeasonStore.HALF_SECONDS), SeasonStore.SHORTEST_HALF, SeasonStore.LONGEST_HALF)
	career.level = clampi(SavedValues.whole(values, "level", SeasonStore.LEVEL), 0,
			SeasonStore.HIGHEST_LEVEL)
	career.home = HomeGround.from_dict(SavedValues.object(values, "home"))
	career.money = maxi(SavedValues.whole(values, "money"), 0)
	career.reputation = Reputation.from_dict(SavedValues.object(values, "reputation"))
	career._run = maxi(SavedValues.whole(values, "run"), 0)
	for entry in SavedValues.objects(values, "income"):
		career.income.append(_income_entry(entry))
	var keys := {}
	for entry in SavedValues.objects(values, "teams"):
		var entrant := TeamData.from_dict(SavedValues.object(entry, "team"))
		var people := SavedValues.objects(entry, "people")
		if entrant.problem() != "" or career.team(entrant.id) != null \
				or entrant.players.size() != TeamDatabase.SQUAD_SIZE \
				or people.size() != TeamDatabase.SQUAD_SIZE:
			return null
		entrant.built_in = SavedValues.flag(entry, "built_in", true)
		for i in people.size():
			var member := CareerPlayer.from_dict(people[i], entrant.players[i])
			if member.id <= 0 or keys.has(member.id):
				return null
			keys[member.id] = member
			career._people[member.data] = member
		career.teams.append(entrant)
	if career.teams.size() != TEAM_COUNT:
		return null
	var database := TeamDatabase.new()
	database.teams = career.teams
	var saved_season := SavedValues.object(values, "season")
	if not SeasonStore.is_sound(saved_season):
		return null
	career.season = Season.from_dict(saved_season, database)
	if career.season == null:
		return null
	for league in career.season.divisions:
		for entrant in league.teams:
			if not career.teams.has(entrant):
				return null
	career.own_id = career.season.own_id
	var saved_stage := SavedValues.whole(values, "stage", -1)
	if saved_stage < 0 or saved_stage >= Stage.size() \
			or (saved_stage != Stage.SEASON and not career.season.is_over()):
		return null
	career.stage = saved_stage as Stage
	career.rng.seed = SavedValues.text(values, "rng_seed", "0").to_int()
	career.rng.state = SavedValues.text(values, "rng_state", "0").to_int()
	career._tallied_days = clampi(SavedValues.whole(values, "tallied_days"), 0,
			career.season.day)
	career._own_tallied = SavedValues.flag(values, "own_tallied")
	career._asked = SavedValues.flag(values, "asked")
	if career.own_team() != null:
		career.target = _target_entry(SavedValues.object(values, "target"))
	for entry in SavedValues.objects(values, "seasons"):
		career.seasons.append(_season_entry(entry))
	for entry in SavedValues.objects(values, "records"):
		var record := _record_entry(entry)
		career._records[record["id"]] = record
	for entry in SavedValues.objects(values, "retired"):
		career._retired.append(_retired_entry(entry))
	for entry in SavedValues.objects(values, "newcomers"):
		var newcomer := CareerPlayer.from_dict(entry)
		if newcomer.id > 0 and not keys.has(newcomer.id):
			keys[newcomer.id] = newcomer
			career._newcomers.append(newcomer)
	for entry in SavedValues.objects(values, "offers"):
		var offer := SwapOffer.new(SavedValues.text(entry, "team"),
				keys.get(SavedValues.whole(entry, "theirs")),
				keys.get(SavedValues.whole(entry, "yours")))
		if offer.theirs != null and offer.yours != null and career._stands(offer):
			career._offers.append(offer)
	career._last_id = SavedValues.whole(values, "last_id")
	for key: int in keys:
		career._last_id = maxi(career._last_id, key)
	return career


## The squad of a team in the order in which it plays.
func _squad(entrant: TeamData) -> Array[CareerPlayer]:
	var result: Array[CareerPlayer] = []
	if entrant != null:
		for player in entrant.players:
			result.append(_people[player])
	return result


func _put_in_order(entrant: TeamData, order: Array[CareerPlayer]) -> void:
	entrant.players.clear()
	for member in order:
		entrant.players.append(member.data)


func _next_id() -> int:
	_last_id += 1
	return _last_id


## A copy of a team that belongs to the career, with a squad of eight in
## which everybody has an age and no two have the same name. A squad that is
## too small is filled up with youngsters.
func _adopt(source: TeamData) -> TeamData:
	var entrant := TeamData.from_dict(source.to_dict())
	entrant.built_in = source.built_in
	if entrant.players.size() > TeamDatabase.SQUAD_SIZE:
		entrant.players.resize(TeamDatabase.SQUAD_SIZE)
	var bands := Development.STARTING_AGES.duplicate()
	for i in range(bands.size() - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var band: Array = bands[i]
		bands[i] = bands[other]
		bands[other] = band
	var names := {}
	for i in entrant.players.size():
		var player := entrant.players[i]
		CareerPlayer.tidy(player)
		player.name = _told_apart(player.name, names)
		var member := CareerPlayer.new()
		member.id = _next_id()
		member.data = player
		member.age = rng.randi_range(bands[i][0], bands[i][1])
		member.potential = Development.starting_potential(player, member.age, rng)
		_people[player] = member
	while entrant.players.size() < TeamDatabase.SQUAD_SIZE:
		var member := Development.newcomer(rng, _missing_role(entrant),
				rng.randfn(entrant.rating(), Development.PROMISE_SPREAD))
		member.id = _next_id()
		member.data.name = _told_apart(member.data.name, names)
		member.data.number = _free_number(entrant)
		entrant.players.append(member.data)
		_people[member.data] = member
	return entrant


## The name, or the name with a number after it if somebody has it already.
## The name it returns is taken from then on.
func _told_apart(wanted: String, taken: Dictionary) -> String:
	var result := wanted
	var count := 0
	while taken.has(result):
		result = "%s %s" % [wanted, NAMESAKES[count] if count < NAMESAKES.size()
				else str(count + 2)]
		count += 1
	taken[result] = true
	return result


## The position a squad that is not full needs most.
func _missing_role(entrant: TeamData) -> PlayerSim.Role:
	var by_role: Array[int] = [0, 0, 0, 0, 0]
	var by_kind: Array[int] = [0, 0, 0]
	for player in entrant.players:
		by_role[int(player.role)] += 1
		by_kind[CareerPlayer.group_of(player.role)] += 1
	var kind := 0
	for candidate in by_kind.size():
		if Development.SQUAD[candidate] - by_kind[candidate] \
				> Development.SQUAD[kind] - by_kind[kind]:
			kind = candidate
	var role := PlayerSim.Role.KEEPER
	for candidate in by_role.size():
		var fits := int(CareerPlayer.group_of(candidate as PlayerSim.Role)) == kind
		if fits and (int(CareerPlayer.group_of(role)) != kind
				or by_role[candidate] < by_role[int(role)]):
			role = candidate as PlayerSim.Role
	return role


## The lowest shirt number nobody of the team wears.
func _free_number(entrant: TeamData) -> int:
	var number := 2
	var taken := true
	while taken:
		taken = false
		for player in entrant.players:
			if player.number == number:
				taken = true
				number += 1
	return number


## Reads off the fixtures what has been played since the career last looked:
## who started and who scored. When the last matchday has been played, the
## season is closed and the summer begins.
func _catch_up() -> void:
	if stage != Stage.SEASON or season == null:
		return
	while _tallied_days < season.day:
		for fixture in season.fixtures_of_matchday(_tallied_days):
			if not (_own_tallied and fixture.involves(own_id)):
				_tally(fixture)
		_tallied_days += 1
		_own_tallied = false
	if season.is_over():
		_close_season()
	elif not _own_tallied:
		var fixture := season.next_fixture()
		if fixture != null and fixture.is_played():
			_tally(fixture)
			_own_tallied = true


## Counts a match for the five who start for each of its teams, and its
## goals for those who scored them. A goal is its scorer's by his name
## within his squad, where no two have the same; own goals are nobody's.
func _tally(fixture: Fixture) -> void:
	if not fixture.is_played():
		return
	var sides: Array[TeamData] = [team(fixture.home), team(fixture.away)]
	for side in sides:
		for player in side.line_up():
			var member := _people[player]
			member.matches += 1
			member.season_matches += 1
			if side.id == own_id:
				_record_of(member)["matches"] += 1
	for goal in fixture.result.goals:
		if goal["own_goal"]:
			continue
		var side := sides[clampi(goal["team"], 0, 1)]
		var scorer := _named(side, goal["scorer"])
		if scorer == null:
			continue
		scorer.goals += 1
		scorer.season_goals += 1
		if side.id == own_id:
			_record_of(scorer)["goals"] += 1
	if fixture.involves(own_id):
		_take_pay(fixture)


## Takes in what a match of the person's team was worth.
func _take_pay(fixture: Fixture) -> void:
	var winner := fixture.winner_id()
	var outcome := 0 if winner == "" else (1 if winner == own_id else -1)
	_run = _run + 1 if outcome > 0 else 0
	var scored := fixture.goals_of(own_id)
	var conceded := fixture.goals_of(fixture.opponent_of(own_id))
	# Only whoever lost can have given up. Then those who came get their money
	# back.
	var given_up := fixture.result.given_up and outcome < 0
	var lines := Earnings.match_lines(season.division_of(own_id), outcome, scored, conceded,
			_run, given_up)
	if fixture.home == own_id and not given_up:
		lines.append_array(Earnings.gate_lines(crowd(_tallied_days), reputation.kiosk,
				reputation.adverts))
	_take_in(_tallied_days, lines)
	if fixture.home == own_id:
		home.seen = home.steps.duplicate()
		reputation.seen_kiosk = reputation.kiosk
		reputation.seen_adverts = reputation.adverts
	reputation.take_match(outcome)


func _take_in(day: int, lines: Array[Dictionary]) -> void:
	for entry in lines:
		income.append({"season": season.number, "day": day, "text": entry["text"],
				"amount": entry["amount"]})
	money += Earnings.sum(lines)
	if income.size() > INCOME_KEPT:
		income = income.slice(income.size() - INCOME_KEPT)


## The player of this name in a team, or null.
func _named(entrant: TeamData, wanted: String) -> CareerPlayer:
	for player in entrant.players:
		if player.name == wanted:
			return _people[player]
	return null


## What a player has done for the person's team, with a new entry for
## somebody who plays for it for the first time.
func _record_of(member: CareerPlayer) -> Dictionary:
	if not _records.has(member.id):
		_records[member.id] = {"id": member.id, "name": member.data.name, "goals": 0,
				"matches": 0, "first": season.number, "last": season.number}
	var record: Dictionary = _records[member.id]
	record["last"] = season.number
	return record


func _scorers_of(entrant: TeamData, count: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for member in _squad(entrant):
		if member.season_goals > 0:
			result.append({"id": member.id, "name": member.data.name,
					"goals": member.season_goals, "matches": member.season_matches})
	result.sort_custom(_scored_more)
	return result.slice(0, count)


static func _scored_more(a: Dictionary, b: Dictionary) -> bool:
	if a["goals"] != b["goals"]:
		return a["goals"] > b["goals"]
	if a["matches"] != b["matches"]:
		return a["matches"] < b["matches"]
	return a["id"] < b["id"]


## What is expected of the person's team in the season that starts: the
## better it is rated among the teams of its division, the more. It is rated
## by the best five it has and not by the five who are lined up right now,
## which can be changed before the first match.
func _expectation() -> Dictionary:
	var division := season.division_of(own_id)
	if division < 0:
		return {}
	var own := best_five_rating()
	var rank := 1
	for other in season.divisions[division].teams:
		if other.id != own_id and other.rating() > own:
			rank += 1
	for row: Array in TARGETS[division]:
		if rank <= row[0]:
			return {"division": division, "rank": rank, "position": row[1], "text": row[2]}
	return {}


## Ends the season: the person's team gets its entry in the history, with a
## sentence on how it did against what was expected.
func _close_season() -> void:
	stage = Stage.SUMMARY
	_retired.clear()
	var summary := season.summary()
	if own_id == "" or summary.is_empty():
		return
	var division: int = summary["own_division"]
	var position: int = summary["own_position"]
	var wanted: int = target.get("position", Season.DIVISION_SIZE)
	var goal: String = target.get("text", "")
	var entry := {"season": season.number, "division": division, "position": position,
			"cup": summary["own_cup"], "target": goal, "target_position": wanted,
			"met": position <= wanted, "scorers": _scorers_of(own_team(), SCORERS_KEPT)}
	entry["verdict"] = _verdict(goal, wanted, position)
	seasons.append(entry)
	_take_in(season.matchday_count(), Earnings.season_lines(division, position,
			summary["own_cup"]))
	if division > 0 and position <= Season.PROMOTED:
		reputation.take_season(1)
	elif division < Season.DIVISION_NAMES.size() - 1 \
			and position > Season.DIVISION_SIZE - Season.PROMOTED:
		reputation.take_season(-1)


## How a team did against what was asked of it, in a sentence short enough to
## stand beside a heading.
static func _verdict(goal: String, wanted: int, position: int) -> String:
	var place := Season.ordinal(position)
	if goal == "":
		return "Came %s." % place
	var asked := "Asked to %s" % (goal.left(1).to_lower() + goal.substr(1))
	if position > wanted:
		return "%s, but came %s." % [asked, place]
	if position <= wanted - FAR_BETTER:
		return "%s and came %s, far better than asked." % [asked, place]
	return "%s and came %s." % [asked, place]


## The matches a team played in the season.
func _matches_of(team_id: String) -> int:
	var count := 0
	var competitions: Array[Competition] = [season.cup]
	competitions.append_array(season.divisions)
	for competition in competitions:
		for fixture in competition.fixtures_of(team_id):
			if fixture.is_played():
				count += 1
	return count


## The first step of the summer: every player of every team develops by how
## much he played, and is a year older.
func _develop_everybody() -> void:
	for entrant in teams:
		var played := _matches_of(entrant.id)
		for member in _squad(entrant):
			Development.develop(member,
					float(member.season_matches) / played if played > 0 else 0.0, rng)
	stage = Stage.DEVELOPMENT


## The second step: those who stop say so. They keep their places until
## newcomers take them.
func _draw_retirements() -> void:
	for entrant in teams:
		for member in _squad(entrant):
			if rng.randf() >= Development.retire_chance(member):
				continue
			member.retiring = true
			_retired.append({"id": member.id, "name": member.data.name, "age": member.age,
					"team": entrant.id, "team_name": entrant.name,
					"role": int(member.data.role), "matches": member.matches,
					"goals": member.goals})
	stage = Stage.RETIREMENTS


## The third step: youngsters come to every team, FOLLOWERS for the
## position of every player who stops and NEWCOMERS for any position. The
## teams of the computer take theirs at once; those of the person's team
## wait for its choice. Who comes depends on the division a team will play in
## next: going up draws better youngsters at once.
func _bring_newcomers() -> void:
	var levels: Array[float] = []
	levels.resize(Season.DIVISION_NAMES.size())
	for entrant in teams:
		levels[season.next_division_of(entrant.id)] += entrant.rating() / Season.DIVISION_SIZE
	var taken := {}
	for member: CareerPlayer in _people.values():
		taken[member.data.name] = true
	for record: Dictionary in _records.values():
		taken[record["name"]] = true
	for entrant in teams:
		var roles: Array[int] = []
		for member in _squad(entrant):
			if member.retiring:
				for i in FOLLOWERS:
					roles.append(int(member.data.role))
		for i in NEWCOMERS:
			roles.append(rng.randi_range(0, MatchSim.TEAM_SIZE - 1))
		var division := season.next_division_of(entrant.id)
		var promise := Development.promise(division, entrant.rating(), levels[division])
		var arrivals: Array[CareerPlayer] = []
		for role in roles:
			var newcomer := Development.newcomer(rng, role as PlayerSim.Role,
					rng.randfn(promise, Development.PROMISE_SPREAD))
			while taken.has(newcomer.data.name):
				newcomer.data.name = TeamDatabase.make_name(rng)
			taken[newcomer.data.name] = true
			newcomer.id = _next_id()
			arrivals.append(newcomer)
		if entrant.id == own_id:
			_newcomers = arrivals
			continue
		for signing in _plan(_squad(entrant), arrivals, true):
			_replace(entrant, signing[1], signing[0])
		_put_in_order(entrant, Development.best_order(_squad(entrant)))
	stage = Stage.NEWCOMERS


## Who of these newcomers takes whose place in a squad: each entry is a
## newcomer and the member he follows. The places of those who stop are
## filled first, goalkeepers before the others, each by the newcomer of the
## same kind of position who is worth most. With `everything`, each of the
## others then takes the place of the member of his kind who is worth least
## among those who are not the best of the squad, if he is worth more.
func _plan(members: Array[CareerPlayer], arrivals: Array[CareerPlayer],
		everything: bool) -> Array[Array]:
	var plan: Array[Array] = []
	var after := members.duplicate()
	var left := arrivals.duplicate()
	left.sort_custom(Development.is_worth_more)
	var places: Array[CareerPlayer] = []
	for keepers_first: bool in [true, false]:
		for member in members:
			if member.retiring and member.data.is_keeper() == keepers_first:
				places.append(member)
	for place in places:
		var pick: CareerPlayer = null
		after.erase(place)
		if not _has_keeper(after):
			pick = _best_of_kind(left, CareerPlayer.Group.KEEPER)
		if pick == null:
			pick = _best_of_kind(left, place.group())
		if pick == null and not left.is_empty():
			pick = left[0]
		if pick == null:
			break
		plan.append([pick, place])
		left.erase(pick)
		after.append(pick)
	if not everything:
		return plan
	for newcomer in left:
		var spare := _least_needed(after, newcomer.group())
		if spare != null and newcomer.value() > spare.value():
			plan.append([newcomer, spare])
			after[after.find(spare)] = newcomer
	return plan


## True if somebody of these is a goalkeeper who does not stop.
func _has_keeper(members: Array[CareerPlayer]) -> bool:
	for member in members:
		if member.data.is_keeper() and not member.retiring:
			return true
	return false


## The first of a list who plays this kind of position, or null.
func _best_of_kind(members: Array[CareerPlayer], kind: CareerPlayer.Group) -> CareerPlayer:
	for member in members:
		if member.group() == kind:
			return member
	return null


## The member of this kind of position a squad can do without most easily:
## the one worth least among those who are not good enough to play. Null if
## the squad has no more of that kind than play.
func _least_needed(members: Array[CareerPlayer], kind: CareerPlayer.Group) -> CareerPlayer:
	var of_kind: Array[CareerPlayer] = []
	for member in members:
		if member.group() == kind and not member.retiring:
			of_kind.append(member)
	of_kind.sort_custom(Development.is_better)
	var spare: CareerPlayer = null
	for member in of_kind.slice(Development.PLAYING[kind]):
		if spare == null or Development.is_worth_more(spare, member):
			spare = member
	return spare


## A newcomer takes the place and the number of a member of a team, who
## leaves the career.
func _replace(entrant: TeamData, old: CareerPlayer, newcomer: CareerPlayer) -> void:
	var place := entrant.players.find(old.data)
	newcomer.data.number = old.data.number
	newcomer.joined = season.number + 1
	entrant.players[place] = newcomer.data
	_people.erase(old.data)
	_people[newcomer.data] = newcomer
	if entrant.id == own_id:
		_settle_in(entrant, place)


## Keeps the line-up of the person's team sound after somebody new has
## taken a place in it. If the place is one of the five and somebody on the
## bench is better in that position, the two change places. And the first of
## the squad is a goalkeeper, as long as it has one: one who stays rather
## than one who stops and still waits for the newcomer who follows him.
func _settle_in(entrant: TeamData, place: int) -> void:
	var members := _squad(entrant)
	if place < MatchSim.TEAM_SIZE:
		var kind := CareerPlayer.group_of(place as PlayerSim.Role)
		var best: CareerPlayer = null
		for member in members.slice(MatchSim.TEAM_SIZE):
			if member.group() == kind and not member.retiring \
					and (best == null or Development.is_better(member, best)):
				best = member
		if best != null and (members[place].group() != kind
				or Development.is_better(best, members[place])):
			members[members.find(best)] = members[place]
			members[place] = best
	if not members[0].data.is_keeper():
		var keeper: CareerPlayer = null
		for member in members:
			if not member.data.is_keeper():
				continue
			if keeper == null or (keeper.retiring and not member.retiring) \
					or (keeper.retiring == member.retiring
					and Development.is_better(member, keeper)):
				keeper = member
		if keeper != null:
			members[members.find(keeper)] = members[0]
			members[0] = keeper
	_put_in_order(entrant, members)


## Ends the step of the newcomers for the person's team: the places of
## those who stop are filled, and with `everything` the career also takes
## whom it would take itself. The newcomers nobody took go home.
func _settle_newcomers(everything: bool) -> void:
	var own := own_team()
	if own != null:
		for signing in _plan(_squad(own), _newcomers, everything):
			_replace(own, signing[1], signing[0])
	_newcomers.clear()


## The fourth step: one or two other teams offer a swap, if they find one
## that is fair. They come from around the division the team will play in.
func _make_offers() -> void:
	stage = Stage.OFFERS
	_offers.clear()
	_asked = false
	var own := own_team()
	if own == null:
		return
	var others: Array[TeamData] = []
	var division := season.next_division_of(own_id)
	for entrant in teams:
		if entrant != own \
				and absi(season.next_division_of(entrant.id) - division) <= OFFERS_REACH:
			others.append(entrant)
	for i in range(others.size() - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var moved := others[i]
		others[i] = others[other]
		others[other] = moved
	var wanted := rng.randi_range(1, MOST_OFFERS)
	var asked_for := {}
	for other in others:
		if _offers.size() >= wanted:
			break
		var fair: Array[SwapOffer] = []
		for theirs in _squad(other):
			for yours in _squad(own):
				var swap := SwapOffer.new(other.id, theirs, yours)
				if not asked_for.has(yours) and _is_fair(swap):
					fair.append(swap)
		if fair.is_empty():
			continue
		var chosen := fair[rng.randi_range(0, fair.size() - 1)]
		asked_for[chosen.yours] = true
		_offers.append(chosen)


## True if a swap is one a team of the computer would offer: two players for
## the same kind of position, some years apart in age, of whom the one it
## gets is worth as much to it as the one it gives, or a little more.
func _is_fair(offer: SwapOffer) -> bool:
	var gain := offer.gain()
	return offer.theirs.group() == offer.yours.group() \
			and absi(offer.theirs.age - offer.yours.age) >= YEARS_APART \
			and gain >= 0.0 and gain <= FAIR_GAIN \
			and not _brings_namesakes(team(offer.team_id), offer.theirs, offer.yours)


## True if a swap with another team would bring two players of one name
## together in a squad.
func _brings_namesakes(other: TeamData, theirs: CareerPlayer, mine: CareerPlayer) -> bool:
	return _named(own_team(), theirs.data.name) != null \
			or _named(other, mine.data.name) != null


## True as long as both players of an offer are where they were when it was
## made, and no other swap has brought a namesake of one of them to the team
## he would go to.
func _stands(offer: SwapOffer) -> bool:
	var other := team(offer.team_id)
	return other != null and other != own_team() and team_of(offer.theirs) == other \
			and team_of(offer.yours) == own_team() \
			and not _brings_namesakes(other, offer.theirs, offer.yours)


## Two players change teams: each takes the place and the number of the
## other. `theirs` comes to the person's team, `mine` goes to `other`.
func _exchange(other: TeamData, theirs: CareerPlayer, mine: CareerPlayer) -> void:
	var own := own_team()
	var here := own.players.find(mine.data)
	var there := other.players.find(theirs.data)
	var number := mine.data.number
	mine.data.number = theirs.data.number
	theirs.data.number = number
	own.players[here] = theirs.data
	other.players[there] = mine.data
	mine.joined = season.number + 1
	theirs.joined = season.number + 1


## The last step: the teams of the computer line up their best five, two
## teams of every division go up and two go down, and the next season starts
## with a new target for the person's team.
func _start_next_season() -> void:
	_offers.clear()
	_newcomers.clear()
	for entrant in teams:
		if entrant.id != own_id:
			_put_in_order(entrant, Development.best_order(_squad(entrant)))
		for member in _squad(entrant):
			member.season_matches = 0
			member.season_goals = 0
			member.retiring = false
	season = season.next_season()
	_tallied_days = 0
	_own_tallied = false
	target = _expectation()
	stage = Stage.SEASON


## The entries below bring what was saved back to the kinds it had, whatever
## JSON made of it.
static func _target_entry(values: Dictionary) -> Dictionary:
	if not values.has("text"):
		return {}
	return {"division": SavedValues.whole(values, "division"),
			"rank": SavedValues.whole(values, "rank"),
			"position": SavedValues.whole(values, "position"),
			"text": SavedValues.text(values, "text")}


static func _season_entry(values: Dictionary) -> Dictionary:
	var scorers: Array[Dictionary] = []
	for scorer in SavedValues.objects(values, "scorers"):
		scorers.append({"id": SavedValues.whole(scorer, "id"),
				"name": SavedValues.text(scorer, "name"),
				"goals": SavedValues.whole(scorer, "goals"),
				"matches": SavedValues.whole(scorer, "matches")})
	var goal := SavedValues.text(values, "target")
	var wanted := SavedValues.whole(values, "target_position")
	var position := SavedValues.whole(values, "position")
	# The sentence is made anew: older careers were saved with a longer one.
	return {"season": SavedValues.whole(values, "season"),
			"division": clampi(SavedValues.whole(values, "division"), 0,
			Season.DIVISION_NAMES.size() - 1), "position": position,
			"cup": SavedValues.text(values, "cup"), "target": goal, "target_position": wanted,
			"met": SavedValues.flag(values, "met"), "scorers": scorers,
			"verdict": _verdict(goal, wanted, position)}


static func _income_entry(values: Dictionary) -> Dictionary:
	return {"season": SavedValues.whole(values, "season"),
			"day": SavedValues.whole(values, "day"), "text": SavedValues.text(values, "text"),
			"amount": SavedValues.whole(values, "amount")}


static func _record_entry(values: Dictionary) -> Dictionary:
	return {"id": SavedValues.whole(values, "id"), "name": SavedValues.text(values, "name"),
			"goals": SavedValues.whole(values, "goals"),
			"matches": SavedValues.whole(values, "matches"),
			"first": SavedValues.whole(values, "first"),
			"last": SavedValues.whole(values, "last")}


static func _retired_entry(values: Dictionary) -> Dictionary:
	return {"id": SavedValues.whole(values, "id"), "name": SavedValues.text(values, "name"),
			"age": SavedValues.whole(values, "age"), "team": SavedValues.text(values, "team"),
			"team_name": SavedValues.text(values, "team_name"),
			"role": SavedValues.whole(values, "role"),
			"matches": SavedValues.whole(values, "matches"),
			"goals": SavedValues.whole(values, "goals")}
