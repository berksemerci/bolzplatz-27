# SPDX-License-Identifier: GPL-2.0-or-later
class_name Competition
extends RefCounted
## What a league and a cup have in common: a name, the teams that take part
## and the fixtures they play, round by round. Fixtures and saved games name
## a team by its id; the competition knows the team behind it.

## How good a team is that stands in for one that no longer exists.
const STAND_IN_STRENGTH := 0.58

var name := ""
var teams: Array[TeamData] = []
## The fixtures of every round, each round an array of Fixture.
var rounds: Array[Array] = []


## The team with this id, or null if it does not take part.
func team(id: String) -> TeamData:
	for entrant in teams:
		if entrant.id == id:
			return entrant
	return null


## Makes a team play in another formation for the rest of this competition.
## The team it came from, which other matches use as well, stays as it is.
func take_formation(id: String, kind: Formation.Kind) -> void:
	for i in teams.size():
		if teams[i].id == id:
			teams[i] = teams[i].in_formation(kind)


func has_team(id: String) -> bool:
	return team(id) != null


## The name of the team with this id, or "" if it does not take part: also
## for a place in a cup that nobody has reached yet.
func team_name(id: String) -> String:
	var entrant := team(id)
	return entrant.name if entrant != null else ""


func team_ids() -> Array[String]:
	var ids: Array[String] = []
	for entrant in teams:
		ids.append(entrant.id)
	return ids


func round_count() -> int:
	return rounds.size()


## The fixtures of a round, in their order. Rounds are counted from 0.
func fixtures(round_index: int) -> Array[Fixture]:
	var result: Array[Fixture] = []
	if round_index >= 0 and round_index < rounds.size():
		result.assign(rounds[round_index])
	return result


## All fixtures a team has had and will have, in the order of the rounds.
func fixtures_of(team_id: String) -> Array[Fixture]:
	var result: Array[Fixture] = []
	for round_fixtures in rounds:
		for fixture: Fixture in round_fixtures:
			if fixture.involves(team_id):
				result.append(fixture)
	return result


## The round a fixture belongs to, or -1 if it is not one of this competition.
func round_of(fixture: Fixture) -> int:
	for i in rounds.size():
		if rounds[i].has(fixture):
			return i
	return -1


## True once every fixture of the round has been played.
func is_round_played(round_index: int) -> bool:
	for fixture in fixtures(round_index):
		if not fixture.is_played():
			return false
	return true


## The first round that still has a fixture to play, or the number of rounds
## if the competition is over.
func current_round() -> int:
	for i in rounds.size():
		if not is_round_played(i):
			return i
	return rounds.size()


func is_over() -> bool:
	return not rounds.is_empty() and current_round() == rounds.size()


## The next fixture a team has to play, or null if there is none: the
## competition is over, or the team is out of it, or nobody knows yet whom it
## will meet.
func next_fixture(team_id: String) -> Fixture:
	for fixture in fixtures_of(team_id):
		if not fixture.is_played() and fixture.is_drawn():
			return fixture
	return null


## True if the fixture is one of this competition, both its teams are known,
## it has not been played, and the result is one of its two teams in the
## right order.
func can_record(fixture: Fixture, result: MatchResult) -> bool:
	return fixture != null and result != null and round_of(fixture) >= 0 \
			and fixture.is_drawn() and not fixture.is_played() \
			and result.team_ids[0] == fixture.home and result.team_ids[1] == fixture.away


## The team with this id from all the teams there are. A team that has gone,
## because somebody deleted it since the game was saved, is replaced by a
## stand-in of the same id, so that the competition can go on.
static func find_team(database: TeamDatabase, id: String) -> TeamData:
	var found := database.find(id) if database != null else null
	return found if found != null else stand_in(id)


## A team of average strength with this id, the same every time it is made.
static func stand_in(id: String) -> TeamData:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var result := TeamData.new()
	result.id = id
	result.name = id.replace("-", " ").capitalize()
	if result.name.strip_edges() == "":
		result.name = "Unknown Team"
	result.short_name = result.name.replace(" ", "").to_upper().left(3)
	result.built_in = false
	for i in TeamDatabase.SQUAD_SIZE:
		var strength := STAND_IN_STRENGTH \
				- (TeamDatabase.BENCH_GAP if i >= MatchSim.TEAM_SIZE else 0.0)
		var player := TeamDatabase.make_player(rng, TeamDatabase.ROLES[i] as PlayerSim.Role,
				strength)
		player.number = TeamDatabase.NUMBERS[i]
		result.players.append(player)
	return result


## The teams of a saved competition, by the ids it was saved with. Ids that
## come twice or are empty are left out.
static func _teams_from(values: Dictionary, database: TeamDatabase) -> Array[TeamData]:
	var result: Array[TeamData] = []
	var seen := {}
	var ids: Variant = values.get("teams", [])
	if ids is Array:
		for id: Variant in ids:
			if id is String and id != "" and not seen.has(id):
				seen[id] = true
				result.append(find_team(database, id))
	return result


## The rounds of a saved competition, or an empty list if they are not rounds
## of fixtures between teams that take part. `open_places` allows fixtures
## whose teams are not known yet.
func _rounds_from(values: Dictionary, open_places: bool) -> Array[Array]:
	var result: Array[Array] = []
	var saved: Variant = values.get("rounds", [])
	if not saved is Array:
		return []
	for saved_round: Variant in saved:
		if not saved_round is Array:
			return []
		var round_fixtures: Array[Fixture] = []
		for entry: Variant in saved_round:
			if not entry is Dictionary:
				return []
			var fixture := Fixture.from_dict(entry)
			for id: String in [fixture.home, fixture.away]:
				if not has_team(id) and not (open_places and id == ""):
					return []
			if fixture.home == fixture.away and fixture.home != "":
				return []
			if fixture.result != null and not fixture.is_drawn():
				return []
			round_fixtures.append(fixture)
		result.append(round_fixtures)
	return result


func _rounds_to_dicts() -> Array:
	var result := []
	for round_fixtures in rounds:
		var saved_round := []
		for fixture: Fixture in round_fixtures:
			saved_round.append(fixture.to_dict())
		result.append(saved_round)
	return result
