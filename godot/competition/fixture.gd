# SPDX-License-Identifier: GPL-2.0-or-later
class_name Fixture
extends RefCounted
## One match of a competition: who is at home, who is away, and the result
## once it has been played. Teams are named by their id. In a cup a fixture
## can stand in the tree before its teams are known; their ids are "" until
## then.

var home := ""
var away := ""
## The result, or null as long as the match has not been played.
var result: MatchResult


func _init(home_id := "", away_id := "") -> void:
	home = home_id
	away = away_id


func is_played() -> bool:
	return result != null


## True once both teams are known.
func is_drawn() -> bool:
	return home != "" and away != ""


func involves(team_id: String) -> bool:
	return team_id != "" and (home == team_id or away == team_id)


## The team that `team_id` plays against, or "" if it is not in this match.
func opponent_of(team_id: String) -> String:
	if not involves(team_id):
		return ""
	return away if home == team_id else home


## The goals `team_id` scored, or 0 if the match has not been played.
func goals_of(team_id: String) -> int:
	if result == null or not involves(team_id):
		return 0
	return result.score[0 if home == team_id else 1]


## The id of the team that won, shoot-out included, or "" for a draw and for
## a match that has not been played.
func winner_id() -> String:
	if result == null or result.winner() < 0:
		return ""
	return home if result.winner() == 0 else away


func loser_id() -> String:
	var winner := winner_id()
	return "" if winner == "" else opponent_of(winner)


func to_dict() -> Dictionary:
	var values := {"home": home, "away": away}
	if result != null:
		values["result"] = result.to_dict()
	return values


static func from_dict(values: Dictionary) -> Fixture:
	var fixture := Fixture.new(str(values.get("home", "")), str(values.get("away", "")))
	var played: Variant = values.get("result")
	if played is Dictionary:
		fixture.result = MatchResult.from_dict(played)
	return fixture
