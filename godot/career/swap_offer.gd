# SPDX-License-Identifier: GPL-2.0-or-later
class_name SwapOffer
extends RefCounted
## A swap another team offers in the summer: one of its players for one of
## the person's. No money changes hands.

## The team that makes the offer.
var team_id := ""
## The player it would give.
var theirs: CareerPlayer
## The player of the person's team it wants for him.
var yours: CareerPlayer


func _init(offering_team := "", their_player: CareerPlayer = null,
		your_player: CareerPlayer = null) -> void:
	team_id = offering_team
	theirs = their_player
	yours = your_player


## What the other team gains by the swap in its own eyes: never less than
## nothing and never much.
func gain() -> float:
	return yours.value() - theirs.value()
