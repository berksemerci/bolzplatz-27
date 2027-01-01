# SPDX-License-Identifier: GPL-2.0-or-later
class_name StageShot
extends RefCounted
## What a screen would like to see behind it: a ground, a time of day, the
## players on it and what they do there. MenuStage puts it on.

## Nobody is there; one runs with the ball and another after him; a team
## stands side by side; the captains of two teams wait for the match.
enum Act { EMPTY, RUN, LINE_UP, DUEL }

## The place of the one who stands for his team: a forward.
const CAPTAIN := 5

var act := Act.EMPTY
var ground: GroundData
## As GroundData.Daytime counts, or -1 for the usual time of the ground.
var time := -1
## The players: for each a kit as MatchSetup.kits() gives it, his PlayerData
## and whether he keeps the goal.
var people: Array[Array] = []


func _init(what := Act.EMPTY, where: GroundData = null, when := -1) -> void:
	act = what
	ground = where
	time = when


## One of a team runs with the ball and one of another team after him.
static func run(home: TeamData, away: TeamData, where: GroundData, when := -1) -> StageShot:
	var shot := StageShot.new(Act.RUN, where, when)
	var kits := MatchSetup.new(home, away).kits()
	shot._add(kits[0], home, CAPTAIN)
	shot._add(kits[1], away, 2)
	return shot


## The six of a team who play, with the keeper at the end of the line.
static func line_up(team: TeamData, where: GroundData, when := -1) -> StageShot:
	var shot := StageShot.new(Act.LINE_UP, where, when)
	var kit: Dictionary = MatchSetup.new(team, team).kits()[0]
	for place: int in [1, 4, 3, 5, 2, 0]:
		shot._add(kit, team, place)
	return shot


## The captains of two teams in the kits they will wear.
static func duel(setup: MatchSetup, where: GroundData, when := -1) -> StageShot:
	var shot := StageShot.new(Act.DUEL, where, when)
	var kits := setup.kits()
	for side in 2:
		shot._add(kits[side], setup.teams[side], CAPTAIN)
	return shot


## True if the other shot shows the same place in the same light.
func is_at(other: StageShot) -> bool:
	return other != null and time == other.time \
			and ground.differences(other.ground).is_empty()


## True if the other shot shows the same people doing the same.
func has_cast_of(other: StageShot) -> bool:
	if other == null or act != other.act or people.size() != other.people.size():
		return false
	for i in people.size():
		if _marks(people[i]) != _marks(other.people[i]):
			return false
	return true


func _add(kit: Dictionary, team: TeamData, place: int) -> void:
	var six := team.line_up()
	if not six.is_empty():
		var at := mini(place, six.size() - 1)
		people.append([kit, six[at], at == 0])


## What can be seen of somebody.
func _marks(one: Array) -> Array:
	var player: PlayerData = one[1]
	return [one[0], player.look, player.number, player.age, one[2]]
