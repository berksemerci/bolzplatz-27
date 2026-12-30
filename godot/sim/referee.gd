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

const YELLOW_POINTS := 1.5
const RED_POINTS := 3.0

## How well he sees what happens, from 0 to 1.
var competence := 0.8
## How quickly he reaches for a card, from 0 to 1.
var strictness := 0.5
## From -1 (against team 0) to 1 (in favour of team 0). 0 is fair.
var bias := 0.0


## His reaction to what a player did to one of the other team. A push or a hand
## at the shirt is harder to see than a man who is brought down.
func judge_foul(rng: RandomNumberGenerator, offending_team: int, foul: Foul) -> Call:
	var points := competence * 3.0 + _against(offending_team) * 2.0 \
			+ clampf(SameMath.bell(rng, 0.0, 1.0), -3.0, 3.0) + 0.5
	if not foul.went_for_ball():
		points -= 0.6
	if points > 2.0:
		return Call.FOUL
	if points > 1.0:
		return Call.PLAY_ON
	return Call.NOTHING


## The card for a foul he has given. It goes by two things. One is how hard the
## foul was: from behind, late, at full speed. The other is what it spoiled:
## whoever takes a clear chance to score away from an opponent is sent off, and
## whoever stops a promising attack is booked, however softly he did it. If
## there is a penalty for it and he at least went for the ball, the penalty is
## punishment enough: then a clear chance is worth no more than a yellow card
## and a promising attack none.
##
## A fair referee books most tackles from behind and some from the side or
## late ones, and may send a player off for one that is late and from behind.
## A strict one does so sooner, and one who does not see much overlooks what
## the foul has spoiled.
func judge_card(rng: RandomNumberGenerator, offending_team: int, foul: Foul) -> Card:
	var points := strictness * 2.0 - 1.0 + _against(offending_team) \
			+ clampf(SameMath.bell(rng, 0.0, 0.5), -1.5, 1.5) + foul.hardness()
	var card := Card.NONE
	if points >= RED_POINTS:
		card = Card.RED
	elif points >= YELLOW_POINTS:
		card = Card.YELLOW
	var noticed := rng.randf() < 0.5 + 0.5 * competence
	if foul.chance == Foul.Chance.NONE or not noticed:
		return card
	var spoiled := Card.RED if foul.chance == Foul.Chance.CLEAR else Card.YELLOW
	if foul.in_area and foul.went_for_ball():
		spoiled = Card.YELLOW if spoiled == Card.RED else Card.NONE
	return maxi(card, spoiled) as Card


## How much he leans against the given team, from -1 to 1.
func _against(team_index: int) -> float:
	return bias if team_index == 1 else -bias
