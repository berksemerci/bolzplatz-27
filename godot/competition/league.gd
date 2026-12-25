# SPDX-License-Identifier: GPL-2.0-or-later
class_name League
extends Competition
## A league: every team plays every other one twice, once at home and once
## away, and the table says who is where.

const POINTS_FOR_A_WIN := 3
const POINTS_FOR_A_DRAW := 1
const SMALLEST := 4


## One line of the table.
class Row:
	var team_id := ""
	## The place in the table, 1 for the team at the top.
	var position := 0
	var played := 0
	var won := 0
	var drawn := 0
	var lost := 0
	var goals_for := 0
	var goals_against := 0

	func goal_difference() -> int:
		return goals_for - goals_against

	func points() -> int:
		return won * League.POINTS_FOR_A_WIN + drawn * League.POINTS_FOR_A_DRAW

	## True if this team stands above the other one by points, goal
	## difference or goals scored.
	func is_ahead_of(other: Row) -> bool:
		if points() != other.points():
			return points() > other.points()
		if goal_difference() != other.goal_difference():
			return goal_difference() > other.goal_difference()
		return goals_for > other.goals_for

	## True if the three do not tell the two teams apart.
	func is_level_with(other: Row) -> bool:
		return points() == other.points() and goal_difference() == other.goal_difference() \
				and goals_for == other.goals_for


## A league of these teams with all its fixtures, or null if their number is
## odd or smaller than four. With a random generator the teams are put into
## the fixture list in a random order; without one, in the order given.
static func create(league_name: String, entrants: Array[TeamData],
		rng: RandomNumberGenerator = null) -> League:
	if entrants.size() < SMALLEST or entrants.size() % 2 != 0:
		return null
	var league := League.new()
	league.name = league_name
	league.teams = entrants.duplicate()
	var order := league.team_ids()
	if rng != null:
		for i in range(order.size() - 1, 0, -1):
			var other := rng.randi_range(0, i)
			var id := order[i]
			order[i] = order[other]
			order[other] = id
	league.rounds = _make_rounds(order)
	return league


## The table: the teams in order, the best first. Teams are ordered by their
## points, then by goal difference, then by goals scored, then by the matches
## between the teams that are still level, and at last by name.
func table() -> Array[Row]:
	var rows := _rows(team_ids())
	rows.sort_custom(func(a: Row, b: Row) -> bool:
		return a.is_ahead_of(b) or (a.is_level_with(b) and a.team_id < b.team_id))
	var result: Array[Row] = []
	var start := 0
	while start < rows.size():
		var end := start + 1
		while end < rows.size() and rows[end].is_level_with(rows[start]):
			end += 1
		result.append_array(_ordered_between_themselves(rows.slice(start, end)))
		start = end
	for i in result.size():
		result[i].position = i + 1
	return result


## The place of a team in the table, 1 for the top, or 0 if it is not in
## this league.
func position_of(team_id: String) -> int:
	for row in table():
		if row.team_id == team_id:
			return row.position
	return 0


## The ids of the teams from the top of the table down.
func standings() -> Array[String]:
	var ids: Array[String] = []
	for row in table():
		ids.append(row.team_id)
	return ids


## The team at the top once all matches have been played, or "" before that.
func champion_id() -> String:
	return table()[0].team_id if is_over() else ""


## The fixture in which `home_id` is at home against `away_id`, or null.
func find_fixture(home_id: String, away_id: String) -> Fixture:
	for round_fixtures in rounds:
		for fixture: Fixture in round_fixtures:
			if fixture.home == home_id and fixture.away == away_id:
				return fixture
	return null


## Writes down the result of a fixture. Returns false, and changes nothing,
## if the fixture is not one of this league, has been played already, or the
## result is that of two other teams.
func record(fixture: Fixture, result: MatchResult) -> bool:
	if not can_record(fixture, result):
		return false
	fixture.result = result
	return true


## Gives every fixture of a round that has not been played a quick result,
## except the one of `except_team`. Returns the fixtures it played.
func play_round(round_index: int, rng: RandomNumberGenerator,
		except_team := "") -> Array[Fixture]:
	var played: Array[Fixture] = []
	for fixture in fixtures(round_index):
		if fixture.is_played() or fixture.involves(except_team):
			continue
		fixture.result = QuickMatch.play(team(fixture.home), team(fixture.away), rng)
		played.append(fixture)
	return played


func to_dict() -> Dictionary:
	return {"name": name, "teams": team_ids(), "rounds": _rounds_to_dicts()}


## The league as it was saved, or null if `values` is not a saved league.
## Teams that no longer exist are replaced by stand-ins.
static func from_dict(values: Dictionary, database: TeamDatabase) -> League:
	var league := League.new()
	league.name = str(values.get("name", ""))
	league.teams = _teams_from(values, database)
	league.rounds = league._rounds_from(values, false)
	if league.teams.size() < SMALLEST or league.rounds.is_empty():
		return null
	return league


## The fixtures of a double round robin by the circle method: one team keeps
## its place while the others move round it, one place per round. The second
## half is the first one again with home and away swapped. It starts with the
## second round of the first half and ends with the first, which keeps any
## team from playing three matches in a row at home or away.
static func _make_rounds(ids: Array[String]) -> Array[Array]:
	var count := ids.size()
	var first_half: Array[Array] = []
	for r in count - 1:
		var round_fixtures: Array[Fixture] = []
		@warning_ignore("integer_division")
		for i in count / 2:
			var a := (r + i) % (count - 1)
			var b := posmod(r - i, count - 1) if i > 0 else count - 1
			var a_at_home := (i % 2 == 1) if i > 0 else (r % 2 == 0)
			round_fixtures.append(Fixture.new(ids[a], ids[b]) if a_at_home
					else Fixture.new(ids[b], ids[a]))
		first_half.append(round_fixtures)
	var result := first_half.duplicate()
	for r in count - 1:
		var round_fixtures: Array[Fixture] = []
		for fixture: Fixture in first_half[(r + 1) % (count - 1)]:
			round_fixtures.append(Fixture.new(fixture.away, fixture.home))
		result.append(round_fixtures)
	return result


## A row for each of these teams, counting only the matches they have played
## against each other.
func _rows(ids: Array[String]) -> Array[Row]:
	var by_id := {}
	var rows: Array[Row] = []
	for id in ids:
		var row := Row.new()
		row.team_id = id
		by_id[id] = row
		rows.append(row)
	for round_fixtures in rounds:
		for fixture: Fixture in round_fixtures:
			if not fixture.is_played() or not by_id.has(fixture.home) \
					or not by_id.has(fixture.away):
				continue
			var sides: Array[Row] = [by_id[fixture.home], by_id[fixture.away]]
			for side in 2:
				var row := sides[side]
				var scored := fixture.result.score[side]
				var conceded := fixture.result.score[1 - side]
				row.played += 1
				row.goals_for += scored
				row.goals_against += conceded
				if scored > conceded:
					row.won += 1
				elif scored == conceded:
					row.drawn += 1
				else:
					row.lost += 1
	return rows


## Teams that are level in the table, ordered by the matches they played
## against each other, and by name if those leave them level too.
func _ordered_between_themselves(level: Array[Row]) -> Array[Row]:
	if level.size() < 2:
		return level
	var ids: Array[String] = []
	for row in level:
		ids.append(row.team_id)
	var between := {}
	for row in _rows(ids):
		between[row.team_id] = row
	var result := level.duplicate()
	result.sort_custom(func(a: Row, b: Row) -> bool:
		var first: Row = between[a.team_id]
		var second: Row = between[b.team_id]
		if not first.is_level_with(second):
			return first.is_ahead_of(second)
		var first_name := team_name(a.team_id)
		var second_name := team_name(b.team_id)
		return first_name < second_name or (first_name == second_name and a.team_id < b.team_id))
	return result
