# SPDX-License-Identifier: GPL-2.0-or-later
class_name PersonColours
extends RefCounted
## The colour each person at the machine is shown in: the ring under the
## player he steers, the number above that player and his panel in the HUD.
##
## A person has the same colour wherever he plays. The colours are far apart
## from each other, and one that looks like a shirt on the pitch gives way to
## a spare one, so that a ring is never taken for a part of a kit.

## The colours of the slots "p1" to "p4" and, after them, the spare ones.
const COLOURS: Array[Color] = [
	Color(1.0, 0.9, 0.2), Color(0.3, 1.0, 1.0), Color(1.0, 0.4, 0.85), Color(1.0, 1.0, 1.0),
	Color(1.0, 0.55, 0.1), Color(0.62, 0.5, 1.0), Color(1.0, 0.25, 0.2), Color(0.2, 0.5, 1.0),
	Color(0.7, 0.1, 0.9), Color(0.1, 0.9, 0.3)]
## Two colours closer to each other than this are not told apart at a glance.
const TOO_CLOSE := 0.4


## A colour for each of the slots "p1" to "p4" in a match in which the
## outfield players wear these shirts.
static func pick(shirts: Array[Color]) -> Array[Color]:
	var avoid := shirts.duplicate()
	var picked: Array[Color] = []
	for slot in ControlScheme.SLOTS.size():
		# His own colour first, then the spare ones, then those of the others.
		var order: Array[Color] = [COLOURS[slot]]
		order.append_array(COLOURS.slice(ControlScheme.SLOTS.size()))
		order.append_array(COLOURS.slice(0, ControlScheme.SLOTS.size()))
		var best := order[0]
		var widest := -1.0
		for candidate in order:
			var gap := _gap(candidate, avoid)
			if gap > widest:
				widest = gap
				best = candidate
			if gap >= TOO_CLOSE:
				break
		picked.append(best)
		avoid.append(best)
	return picked


## How far a colour is from the nearest of some others.
static func _gap(colour: Color, others: Array[Color]) -> float:
	var nearest := INF
	for other in others:
		nearest = minf(nearest, TeamData.colour_distance(colour, other))
	return nearest
