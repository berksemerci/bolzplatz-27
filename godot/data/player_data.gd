# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerData
extends RefCounted
## One player of a squad: who he is and how good he is. The simulation only
## knows his attributes; his name, number and looks are for the people
## watching.

## The age of everybody who is not in a career.
const USUAL_AGE := 25

var name := ""
var number := 1
## The position he is at home in.
var role := PlayerSim.Role.KEEPER
var attributes := PlayerAttributes.new()
## Picks his face, his skin and his hair: see PlayerLook.
var look := 0
## How old he looks. A career keeps it at his age. Outside a career no time
## passes, so it is not saved with him.
var age := USUAL_AGE


## One figure for how good he is in his position, from 0 to 1.
func rating() -> float:
	return rating_as(role)


## The same figure for him in another position.
func rating_as(position: PlayerSim.Role) -> float:
	var a := attributes
	match position:
		PlayerSim.Role.KEEPER:
			return a.handling * 0.6 + a.acceleration * 0.15 + a.passing * 0.15 + a.control * 0.1
		PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.DEFENDER_RIGHT:
			return a.pace * 0.2 + a.acceleration * 0.15 + a.control * 0.2 + a.passing * 0.25 \
					+ a.stamina * 0.15 + a.shooting * 0.05
		_:
			return a.pace * 0.2 + a.acceleration * 0.15 + a.control * 0.2 + a.passing * 0.1 \
					+ a.stamina * 0.1 + a.shooting * 0.25


func is_keeper() -> bool:
	return role == PlayerSim.Role.KEEPER


func to_dict() -> Dictionary:
	return {"name": name, "number": number, "role": int(role), "look": look,
			"attributes": attributes.to_dict()}


## A value that is missing or of the wrong kind is as in a new player.
static func from_dict(values: Dictionary) -> PlayerData:
	var player := PlayerData.new()
	player.name = SavedValues.text(values, "name")
	player.number = clampi(SavedValues.whole(values, "number", 1), 1, 99)
	player.role = clampi(SavedValues.whole(values, "role"), 0,
			MatchSim.TEAM_SIZE - 1) as PlayerSim.Role
	player.look = SavedValues.whole(values, "look")
	var saved := SavedValues.object(values, "attributes")
	var ratings := {}
	for rating in PlayerAttributes.NAMES:
		var key := String(rating)
		ratings[key] = SavedValues.number(saved, key, player.attributes.get(rating))
	player.attributes = PlayerAttributes.from_dict(ratings)
	return player
