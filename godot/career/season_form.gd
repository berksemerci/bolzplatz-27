# SPDX-License-Identifier: GPL-2.0-or-later
class_name SeasonForm
extends RefCounted
## How the season of a player went, as one number: how fast it let him learn. An
## ordinary season is 1, a poor one less and a good one more.
##
## A part of it is the season of his team, by its place in the table. On top
## comes his own: goals for a forward, the goals his team let in and the balls
## he won for a defender, and the goals let in for a goalkeeper. Each is
## compared with those who play the same position in the same division, so
## that a good season is worth the same in every one of them.

## What the first place in a division adds and the last one takes away; the
## places between them lie evenly between the two.
const TEAM := 0.15
## The most a good season of his own adds, and the most a poor one takes away.
const GOOD := 0.25
const POOR := 0.15
## No season is worth more or less than this.
const LOWEST := 0.7
const HIGHEST := 1.4
## How far from the average, as a share of it, a figure has to be to count in
## full: forwards lie further apart than teams do in the goals they let in.
const GOALS_REACH := 0.75
const CONCEDED_REACH := 0.4
const WON_REACH := 0.4
## From here on a season is called a good one, and down from here a poor one.
const CALLED_GOOD := 1.1
const CALLED_POOR := 0.9

## The averages of a division, for a match of the usual length: the goals of a
## forward, the goals a team lets in, and the balls a defender wins.
var goals := 0.0
var conceded := 0.0
var balls_won := 0.0


## Takes the averages from everybody who plays in a division.
func _init(members: Array[CareerPlayer] = []) -> void:
	var sums: Array[float] = [0.0, 0.0, 0.0]
	var lengths: Array[float] = [0.0, 0.0, 0.0]
	for member in members:
		if member.group() == CareerPlayer.Group.FORWARD:
			sums[0] += member.season_goals
			lengths[0] += member.season_length
		elif member.season_conceded >= 0:
			sums[1] += member.season_conceded
			lengths[1] += member.season_length
		if member.group() == CareerPlayer.Group.DEFENDER and member.season_balls_won >= 0:
			sums[2] += member.season_balls_won
			lengths[2] += member.season_length
	goals = sums[0] / maxf(lengths[0], 1.0)
	conceded = sums[1] / maxf(lengths[1], 1.0)
	balls_won = sums[2] / maxf(lengths[2], 1.0)


## The season of a player whose team came in at this place, and who started
## this share of its matches. The less he played, the less of a good season is
## his, but a poor one of the team holds back everybody in it.
func of(member: CareerPlayer, place: int, share: float) -> float:
	var team := TEAM * team_score(place)
	var own := own_score(member)
	own *= GOOD if own > 0.0 else POOR
	return clampf(1.0 + (team * share if team > 0.0 else team) + own * share, LOWEST, HIGHEST)


## From 1 for the first place in a division to -1 for the last one.
static func team_score(place: int) -> float:
	var middle := (Season.DIVISION_SIZE + 1) * 0.5
	return clampf((middle - place) / (middle - 1.0), -1.0, 1.0)


## How a player did himself compared to the others of his kind in the
## division, from -1 to 1. It is 0 where that is not known.
func own_score(member: CareerPlayer) -> float:
	if member.season_length <= 0.0:
		return 0.0
	match member.group():
		CareerPlayer.Group.FORWARD:
			return _score(member.season_goals, goals, member, GOALS_REACH)
		CareerPlayer.Group.KEEPER:
			return -_score(member.season_conceded, conceded, member, CONCEDED_REACH)
	return (_score(member.season_balls_won, balls_won, member, WON_REACH)
			- _score(member.season_conceded, conceded, member, CONCEDED_REACH)) * 0.5


## How far a figure lies from the average for matches as long as his.
static func _score(figure: int, average: float, member: CareerPlayer, reach: float) -> float:
	var expected := average * member.season_length
	if figure < 0 or expected <= 0.0:
		return 0.0
	return clampf((figure / expected - 1.0) / reach, -1.0, 1.0)


## What a season is called on a screen, or "" for one that was neither good
## nor poor.
static func title(form: float) -> String:
	if form >= CALLED_GOOD:
		return "Good season"
	return "Poor season" if form <= CALLED_POOR else ""
