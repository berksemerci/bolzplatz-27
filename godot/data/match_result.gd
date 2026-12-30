# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchResult
extends RefCounted
## What is left of a match when it is over: the score, who scored and when,
## and the figures for the table after the final whistle.

## Seconds of a half in the matches that quick results stand for.
const USUAL_HALF := 150.0

var team_ids: Array[String] = ["", ""]
var team_names: Array[String] = ["", ""]
var score: Array[int] = [0, 0]
## Every goal in order: "minute" (of a 90-minute game), "team" (0 or 1, the
## team it counted for), "scorer" (his name) and "own_goal".
var goals: Array[Dictionary] = []
var shots: Array[int] = [0, 0]
var passes: Array[int] = [0, 0]
var fouls: Array[int] = [0, 0]
var yellow_cards: Array[int] = [0, 0]
var red_cards: Array[int] = [0, 0]
## For each team how often each of the five who started won the ball off the
## other one, in the order in which they lined up. Empty in a result that was
## saved before anybody counted it.
var balls_won: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
## How long the match was, compared to one of two halves of USUAL_HALF seconds.
var length := 1.0
## Share of the time each team had the ball, the two adding up to 1.
var possession: Array[float] = [0.5, 0.5]
## True if extra time was played. The score then includes its goals.
var extra_time := false
## The penalties each team scored in a shoot-out, or empty if there was
## none. They are not part of the score.
var shootout: Array[int] = []
## True if the team that lost gave the match up.
var given_up := false
## The team (0 or 1) that lost the match because too many of its players had
## been sent off, or -1. Its own goals are gone from the score and the list,
## and the other team's score may be higher than its goals in the list.
var forfeited_by := -1


## The team that won (0 or 1), or -1 for a draw. A match that ended level is
## won by the team that won the shoot-out, if there was one.
func winner() -> int:
	if score[0] != score[1]:
		return 0 if score[0] > score[1] else 1
	if has_shootout() and shootout[0] != shootout[1]:
		return 0 if shootout[0] > shootout[1] else 1
	return -1


## True if the match went to penalties.
func has_shootout() -> bool:
	return shootout.size() == 2


## The score as it is written: "2:1", or "1:1 (4:3 on penalties)".
func score_text() -> String:
	var text := "%d:%d" % [score[0], score[1]]
	if forfeited_by >= 0:
		text += ", forfeited"
	elif has_shootout():
		text += " (%d:%d on penalties)" % [shootout[0], shootout[1]]
	elif extra_time:
		text += " after extra time"
	return text


## Reads the result off a match that has been played.
static func from_sim(sim: MatchSim, setup: MatchSetup) -> MatchResult:
	var result := MatchResult.new()
	for team in 2:
		result.team_ids[team] = setup.teams[team].id
		result.team_names[team] = setup.teams[team].name
	result.score = sim.score.duplicate()
	result.shots = sim.shots.duplicate()
	result.passes = sim.passes.duplicate()
	result.fouls = sim.fouls.duplicate()
	result.yellow_cards = sim.yellow_cards.duplicate()
	result.red_cards = sim.red_cards.duplicate()
	result.forfeited_by = sim.forfeited_by
	for team in 2:
		result.balls_won[team] = sim.balls_won.slice(team * MatchSim.TEAM_SIZE,
				(team + 1) * MatchSim.TEAM_SIZE)
	result.length = sim.half_seconds / USUAL_HALF
	result.extra_time = sim.half >= 3 and sim.extra_half_seconds > 0.0
	if result.extra_time:
		result.length += sim.extra_half_seconds / USUAL_HALF
	if sim.shootout:
		result.shootout = sim.shootout_score.duplicate()
	var ticks := sim.possession_ticks[0] + sim.possession_ticks[1]
	if ticks > 0:
		result.possession[0] = float(sim.possession_ticks[0]) / ticks
		result.possession[1] = 1.0 - result.possession[0]
	for goal in sim.goals:
		var scorer := ""
		var id: int = goal["player"]
		if id >= 0:
			var five := setup.teams[id / MatchSim.TEAM_SIZE].line_up()
			if id % MatchSim.TEAM_SIZE < five.size():
				scorer = five[id % MatchSim.TEAM_SIZE].name
		result.goals.append({"minute": goal["minute"], "team": goal["team"],
				"scorer": scorer, "own_goal": goal["own_goal"]})
	return result


func to_dict() -> Dictionary:
	var values := {"team_ids": team_ids, "team_names": team_names, "score": score, "goals": goals,
			"shots": shots, "passes": passes, "fouls": fouls, "yellow_cards": yellow_cards,
			"red_cards": red_cards, "possession": possession, "extra_time": extra_time,
			"shootout": shootout, "length": length,
			"balls_won": [Array(balls_won[0]), Array(balls_won[1])]}
	if given_up:
		values["given_up"] = true
	if forfeited_by >= 0:
		values["forfeited_by"] = forfeited_by
	return values


static func from_dict(values: Dictionary) -> MatchResult:
	var result := MatchResult.new()
	result.team_ids.assign(values.get("team_ids", ["", ""]))
	result.team_names.assign(values.get("team_names", ["", ""]))
	result.score = _ints(values.get("score", [0, 0]))
	result.shots = _ints(values.get("shots", [0, 0]))
	result.passes = _ints(values.get("passes", [0, 0]))
	result.fouls = _ints(values.get("fouls", [0, 0]))
	result.yellow_cards = _ints(values.get("yellow_cards", [0, 0]))
	result.red_cards = _ints(values.get("red_cards", [0, 0]))
	result.possession.assign(values.get("possession", [0.5, 0.5]))
	result.extra_time = bool(values.get("extra_time", false))
	result.given_up = values.get("given_up") == true
	result.length = clampf(SavedValues.number(values, "length", 1.0), 0.01, 100.0)
	var won := SavedValues.list(values, "balls_won")
	for team in mini(won.size(), 2):
		if won[team] is Array:
			result.balls_won[team] = PackedInt32Array(_ints(won[team]))
	var forfeit: Variant = values.get("forfeited_by", -1)
	if forfeit is int or forfeit is float:
		result.forfeited_by = clampi(int(forfeit), -1, 1)
	var penalties := _ints(values.get("shootout", []))
	if penalties.size() == 2:
		result.shootout = penalties
	for goal: Dictionary in values.get("goals", []):
		result.goals.append({"minute": int(goal.get("minute", 0)), "team": int(goal.get("team", 0)),
				"scorer": str(goal.get("scorer", "")), "own_goal": bool(goal.get("own_goal", false))})
	return result


## JSON knows only one kind of number: turns them back into whole ones.
static func _ints(values: Array) -> Array[int]:
	var result: Array[int] = []
	for value: Variant in values:
		result.append(int(value))
	return result
