# SPDX-License-Identifier: GPL-2.0-or-later
class_name Referee
extends RefCounted
## Decides whether a foul is given and which card follows.
##
## A referee is a person, not a rule book: how much he sees depends on his
## competence, how quickly he reaches for a card on his strictness, and he can
## lean towards one team. The same incident can therefore end differently.

enum Call { NOTHING, PLAY_ON, FOUL }
enum Card { NONE, YELLOW, RED }

## A tackle is late if the ball is already this far from the fouled player.
const LATE_DISTANCE := 3.0
const YELLOW_POINTS := 1.5
const RED_POINTS := 3.0

## How well he sees what happens, from 0 to 1.
var competence := 0.8
## How quickly he reaches for a card, from 0 to 1.
var strictness := 0.5
## From -1 (against team 0) to 1 (in favour of team 0). 0 is fair.
var bias := 0.0


## His reaction to a challenge that brought a player of the other team down.
func judge_foul(rng: RandomNumberGenerator, offending_team: int) -> Call:
	var points := competence * 3.0 + _against(offending_team) * 2.0 \
			+ clampf(SameMath.bell(rng, 0.0, 1.0), -3.0, 3.0) + 0.5
	if points > 2.0:
		return Call.FOUL
	if points > 1.0:
		return Call.PLAY_ON
	return Call.NOTHING


## The card for a foul he has given. `ball_distance` is how far the ball was
## from the fouled player; a challenge far from the ball is a late one.
## `played_ball` is true if the offender got to the ball first.
##
## A fair referee books most tackles from behind and some from the side or
## late ones, and may send a player off for one that is late and from behind.
## A strict one does so sooner.
func judge_card(rng: RandomNumberGenerator, offending_team: int, ball_distance: float,
		from_behind: bool, from_side: bool, played_ball: bool) -> Card:
	var points := strictness * 2.0 - 1.0 + _against(offending_team) \
			+ clampf(SameMath.bell(rng, 0.0, 0.5), -1.5, 1.5)
	if ball_distance > LATE_DISTANCE * 2.0:
		points += 1.5
	elif ball_distance > LATE_DISTANCE:
		points += 0.75
	if from_behind:
		points += 1.75
	elif from_side:
		points += 0.75
	if played_ball:
		# He got the ball before he got the man.
		points -= 0.5
	if points < YELLOW_POINTS:
		return Card.NONE
	if points < RED_POINTS:
		return Card.YELLOW
	return Card.RED


## How much he leans against the given team, from -1 to 1.
func _against(team_index: int) -> float:
	return bias if team_index == 1 else -bias
