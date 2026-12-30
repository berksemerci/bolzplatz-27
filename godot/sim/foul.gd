# SPDX-License-Identifier: GPL-2.0-or-later
class_name Foul
extends RefCounted
## What a player did to an opponent, as the referee has to judge it: what kind
## of challenge it was, how hard it hit him and from where, how late it came,
## and what the opponent could have done with the ball without it.

## A slide that reaches the man, a leg left standing, a shove in the back, a
## hand at the shirt.
enum Kind { SLIDE, TRIP, PUSH, PULL }
## What was spoiled: nothing much, an attack that was going somewhere, or a
## clear chance to score.
enum Chance { NONE, PROMISING, CLEAR }

const KIND_NAMES: Array[StringName] = [&"slide", &"trip", &"push", &"pull"]
## The ball is this far away when a challenge begins to be late, and at twice
## the distance nobody can say any more that it was meant for the ball.
const LATE_DISTANCE := 3.0
## Metres per second between the two at which a hit begins to be hard, and at
## which it could not be harder.
const SOFT_IMPACT := 3.0
const HARD_IMPACT := 7.5

var kind := Kind.SLIDE
## How fast the one ran into the other, in metres per second.
var impact := 0.0
var from_behind := false
var from_side := false
## How far the ball was from the player who was fouled.
var ball_distance := 0.0
## True if he got to the ball before he got the man.
var played_ball := false
var chance := Chance.NONE
## True if it happened in the offender's own penalty area.
var in_area := false


func kind_name() -> StringName:
	return KIND_NAMES[kind]


## How hard it was, from 0 to 1, from the speed alone.
func force() -> float:
	return clampf((impact - SOFT_IMPACT) / (HARD_IMPACT - SOFT_IMPACT), 0.0, 1.0)


## How far beyond a fair challenge this one was, in the points the referee
## counts: about 1.5 is a yellow card and 3 a red one.
func hardness() -> float:
	var points := force() * (1.1 if kind == Kind.SLIDE else 0.7)
	if from_behind:
		points += 1.25 if kind == Kind.SLIDE else 0.5
	elif from_side:
		points += 0.35
	if ball_distance > LATE_DISTANCE * 2.0:
		points += 1.5
	elif ball_distance > LATE_DISTANCE:
		points += 0.75
	if played_ball:
		points -= 0.5
	return points


## True if he at least tried to play the ball. Whoever shoves or holds an
## opponent does not.
func went_for_ball() -> bool:
	return kind == Kind.SLIDE or kind == Kind.TRIP


## What a card for it is for, in a word: the chance it spoiled, or else what
## was worst about it.
func reason() -> StringName:
	if chance == Chance.CLEAR:
		return &"clear_chance"
	if ball_distance > LATE_DISTANCE:
		return &"late"
	if from_behind and kind == Kind.SLIDE:
		return &"behind"
	if chance == Chance.PROMISING:
		return &"attack"
	return &"hard" if went_for_ball() else kind_name()
