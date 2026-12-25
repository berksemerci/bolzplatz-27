# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchResult
extends RefCounted
## What is left of a match when it is over: the score, who scored and when,
## and the figures for the table after the final whistle.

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
## Share of the time each team had the ball, the two adding up to 1.
var possession: Array[float] = [0.5, 0.5]


## The team that won (0 or 1), or -1 for a draw.
func winner() -> int:
	if score[0] == score[1]:
		return -1
	return 0 if score[0] > score[1] else 1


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
	return {"team_ids": team_ids, "team_names": team_names, "score": score, "goals": goals,
			"shots": shots, "passes": passes, "fouls": fouls, "yellow_cards": yellow_cards,
			"red_cards": red_cards, "possession": possession}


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
