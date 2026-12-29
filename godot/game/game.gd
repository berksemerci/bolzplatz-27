# SPDX-License-Identifier: GPL-2.0-or-later
extends Node
## What outlives a scene: the teams, the match that is played next and the
## result of the last one. Loaded with the game under the name "Game".

const MATCH_SCENE := "res://match/match.tscn"

## Sent when a match is over, before the scene changes.
signal match_finished(result: MatchResult)

var teams := TeamDatabase.new()
var grounds := GroundDatabase.new()
## The match to play next, or null to play a friendly.
var setup: MatchSetup
## The result of the last match played, or null.
var result: MatchResult

## The scene to go back to after the match, or "" to stay in the match.
var _return_scene := ""


func _ready() -> void:
	teams.load_user_teams()
	grounds.load_user_grounds()


## Starts this match. When it is over, the game goes back to `return_scene`.
func play(match_setup: MatchSetup, return_scene := "") -> void:
	setup = match_setup
	setup.entrance = true
	_return_scene = return_scene
	get_tree().change_scene_to_file(MATCH_SCENE)


## True if somebody is waiting for the match to end, so that the match scene
## should hand over when it is over and not start another one.
func returns_after_match() -> bool:
	return _return_scene != ""


## Gives up the match that is being played: nobody waits for its result any
## more, and there is none.
func abandon() -> void:
	setup = null
	_return_scene = ""


## Called by the match scene at the end of a match.
func finish(match_result: MatchResult) -> void:
	result = match_result
	setup = null
	match_finished.emit(match_result)
	if _return_scene != "":
		var scene := _return_scene
		_return_scene = ""
		get_tree().change_scene_to_file(scene)
