# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerData
extends RefCounted
## One player of a squad: who he is and how good he is. The simulation only
## knows his attributes; his name, number and looks are for the people
## watching.

## The age of everybody who is not in a career.
const USUAL_AGE := 25
## The ratings that players of an earlier version were saved without, and for
## each the one that says most about it.
const LATER_RATINGS := {&"strength": &"stamina", &"jumping": &"acceleration",
		&"heading": &"shooting"}

var name := ""
var number := 1
## The position he is at home in: one of the first six. Somebody in the middle
## of three defenders is at home on a side.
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
			return a.handling * 0.54 + a.acceleration * 0.135 + a.passing * 0.135 \
					+ a.control * 0.09 + a.jumping * 0.1
		PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.DEFENDER_RIGHT, \
		PlayerSim.Role.DEFENDER_MIDDLE:
			return a.pace * 0.176 + a.acceleration * 0.132 + a.control * 0.176 \
					+ a.passing * 0.22 + a.stamina * 0.132 + a.shooting * 0.044 \
					+ a.strength * 0.06 + a.jumping * 0.03 + a.heading * 0.03
		PlayerSim.Role.MIDFIELDER:
			# He does half of what a defender does and half of what a forward does,
			# so he never costs more than the better of the two would.
			return (rating_as(PlayerSim.Role.DEFENDER_LEFT)
					+ rating_as(PlayerSim.Role.FORWARD_LEFT)) * 0.5
		_:
			return a.pace * 0.176 + a.acceleration * 0.132 + a.control * 0.176 \
					+ a.passing * 0.088 + a.stamina * 0.088 + a.shooting * 0.22 \
					+ a.strength * 0.06 + a.jumping * 0.03 + a.heading * 0.03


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
			PlayerSim.Role.MIDFIELDER) as PlayerSim.Role
	player.look = SavedValues.whole(values, "look")
	var saved := SavedValues.object(values, "attributes")
	var ratings := {}
	var missing: Array[StringName] = []
	for rating in PlayerAttributes.NAMES:
		var key := String(rating)
		ratings[key] = SavedValues.number(saved, key, player.attributes.get(rating))
		if LATER_RATINGS.has(rating) and not saved.has(key):
			missing.append(rating)
	player.attributes = PlayerAttributes.from_dict(ratings)
	if not saved.is_empty() and not missing.is_empty():
		player._make_up(missing)
	return player


## Gives him ratings he was saved without. Each lies halfway between how good
## he is and the rating that says most about it, and then all are moved by the
## same amount, so that he is as good as before. They are rounded down, or a
## team that has spent its whole budget would be over it.
func _make_up(missing: Array[StringName]) -> void:
	for one in missing:
		attributes.set(one, 0.0)
	var without := rating()
	for one in missing:
		attributes.set(one, 1.0)
	# The share of his rating that hangs on them.
	var share := rating() - without
	var level := without / (1.0 - share)
	for one in missing:
		attributes.set(one, (level + float(attributes.get(LATER_RATINGS[one]))) * 0.5)
	var shift := (level - rating()) / share if share > 0.0 else 0.0
	for one in missing:
		var made: float = attributes.get(one) + shift
		attributes.set(one, clampf(floorf(made * 1000.0) / 1000.0, 0.0, 1.0))
