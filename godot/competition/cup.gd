# SPDX-License-Identifier: GPL-2.0-or-later
class_name Cup
extends Competition
## A knockout cup for 4, 8, 16 or 32 teams: one match per tie, the winner goes
## through, the loser is out. The whole tree is drawn before the first
## round: the winners of the first two ties of a round meet in the first tie
## of the next one, and so on. A tie cannot end level; one that does needs a
## shoot-out.

const SIZES: Array[int] = [4, 8, 16, 32]

## The ids of the teams in the order they were drawn: the first plays the
## second, the third the fourth.
var draw: Array[String] = []


## A cup of these teams, drawn with this random generator, or null if their
## number is not one of SIZES.
static func create(cup_name: String, entrants: Array[TeamData],
		rng: RandomNumberGenerator) -> Cup:
	if not SIZES.has(entrants.size()):
		return null
	var cup := Cup.new()
	cup.name = cup_name
	cup.teams = entrants.duplicate()
	cup.draw = cup.team_ids()
	for i in range(cup.draw.size() - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var id := cup.draw[i]
		cup.draw[i] = cup.draw[other]
		cup.draw[other] = id
	cup._make_rounds()
	return cup


## What a round is called, by the number of teams still in it.
func round_name(round_index: int) -> String:
	match fixtures(round_index).size():
		1:
			return "Final"
		2:
			return "Semi-final"
		4:
			return "Quarter-final"
		8:
			return "Round of 16"
		16:
			return "Round of 32"
	return ""


## The round in which a team lost, or -1 if it has not lost: it is still in
## the cup, or has won it, or never took part.
func knocked_out_in(team_id: String) -> int:
	for i in rounds.size():
		for fixture: Fixture in rounds[i]:
			if fixture.is_played() and fixture.loser_id() == team_id:
				return i
	return -1


## True as long as a team can still win the cup, and once it has.
func is_in(team_id: String) -> bool:
	return has_team(team_id) and knocked_out_in(team_id) < 0


## The team that won the final, or "" before that.
func winner_id() -> String:
	if rounds.is_empty():
		return ""
	var final: Fixture = rounds[-1][0]
	return final.winner_id()


## How far a team got, for the history: "Winner", or the name of the round
## in which it went out, or "" while it is still in.
func reached(team_id: String) -> String:
	if not has_team(team_id):
		return ""
	if winner_id() == team_id:
		return "Winner"
	var out := knocked_out_in(team_id)
	return round_name(out) if out >= 0 else ""


## Writes down the result of a tie and puts the winner into the next round.
## Returns false, and changes nothing, if the tie is not one of this cup, has
## been played already, the result is that of two other teams, or it has no
## winner: a match that ended level needs a shoot-out first.
func record(fixture: Fixture, result: MatchResult) -> bool:
	if not can_record(fixture, result) or result.winner() < 0:
		return false
	fixture.result = result
	_fill_next_round(round_of(fixture))
	return true


## Gives every tie of a round that has not been played a quick result, with
## a shoot-out if it ends level, except the tie of `except_team`. Returns the
## ties it played.
func play_round(round_index: int, rng: RandomNumberGenerator,
		except_team := "") -> Array[Fixture]:
	var played: Array[Fixture] = []
	for fixture in fixtures(round_index):
		if fixture.is_played() or not fixture.is_drawn() or fixture.involves(except_team):
			continue
		var result := QuickMatch.play(team(fixture.home), team(fixture.away), rng)
		QuickMatch.settle(result, rng)
		fixture.result = result
		played.append(fixture)
	_fill_next_round(round_index)
	return played


func to_dict() -> Dictionary:
	return {"name": name, "teams": team_ids(), "draw": draw, "rounds": _rounds_to_dicts()}


## The cup as it was saved, or null if `values` is not a saved cup. Teams
## that no longer exist are replaced by stand-ins.
static func from_dict(values: Dictionary, database: TeamDatabase) -> Cup:
	var cup := Cup.new()
	cup.name = str(values.get("name", ""))
	cup.teams = _teams_from(values, database)
	if not SIZES.has(cup.teams.size()):
		return null
	var saved_draw: Variant = values.get("draw", [])
	if saved_draw is Array:
		for id: Variant in saved_draw:
			if id is String and cup.has_team(id) and not cup.draw.has(id):
				cup.draw.append(id)
	cup.rounds = cup._rounds_from(values, true)
	var ties := cup.teams.size()
	for round_fixtures in cup.rounds:
		@warning_ignore("integer_division")
		ties = ties / 2
		if round_fixtures.size() != ties:
			return null
	if ties != 1 or cup.draw.size() != cup.teams.size():
		return null
	return cup


## Makes the tree: the first round from the draw, the later rounds with
## places that are still open.
func _make_rounds() -> void:
	rounds.clear()
	@warning_ignore("integer_division")
	var ties := draw.size() / 2
	while ties >= 1:
		var round_fixtures: Array[Fixture] = []
		for i in ties:
			if rounds.is_empty():
				round_fixtures.append(Fixture.new(draw[2 * i], draw[2 * i + 1]))
			else:
				round_fixtures.append(Fixture.new())
		rounds.append(round_fixtures)
		@warning_ignore("integer_division")
		ties = ties / 2


## Puts the winners of a round into the ties of the next one. Of the two
## who meet, the one from the upper tie is at home, unless it was at home
## last time and the other one was away: then it is the other one's turn.
func _fill_next_round(round_index: int) -> void:
	if round_index < 0 or round_index + 1 >= rounds.size():
		return
	for i in rounds[round_index + 1].size():
		var next: Fixture = rounds[round_index + 1][i]
		if next.is_played():
			continue
		var upper: Fixture = rounds[round_index][2 * i]
		var lower: Fixture = rounds[round_index][2 * i + 1]
		next.home = upper.winner_id()
		next.away = lower.winner_id()
		if next.is_drawn() and upper.home == next.home and lower.away == next.away:
			next.home = lower.winner_id()
			next.away = upper.winner_id()
