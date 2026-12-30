# SPDX-License-Identifier: GPL-2.0-or-later
class_name QuickMatch
extends RefCounted
## The result of a match that nobody plays and nobody watches: the other
## fixtures of a round. It is drawn from what the real simulation does on
## average with two teams of these ratings, and takes no time to make.
##
## Neither team is at an advantage for being at home: the simulation gives
## none either.
##
## The constants were fitted on 30 December 2026 to 840 real matches, the
## computer against itself over 2 x 150 s: 120 for each of seven gaps in
## rating, played by tools/quick_match_report.gd between the teams of the
## game and, for the two widest gaps, copies of them moved apart. What the
## simulation gave, the stronger team first, and what this class makes of
## the same pairs:
##
##          real matches                      quick results
##   gap    goals        won drawn lost spread   goals        won drawn lost spread
##   0.00   1.52 : 1.62  33 %  33 %  34 %  1.57   1.59 : 1.54  39 %  25 %  36 %  1.66
##   0.05   1.82 : 1.27  49 %  27 %  24 %  1.58   1.75 : 1.37  47 %  24 %  29 %  1.67
##   0.10   1.99 : 1.18  55 %  23 %  22 %  1.66   1.96 : 1.21  56 %  22 %  22 %  1.67
##   0.15   2.22 : 1.07  66 %  19 %  15 %  1.62   2.21 : 1.04  65 %  20 %  15 %  1.69
##   0.20   2.17 : 0.95  64 %  26 %  10 %  1.53   2.42 : 0.91  72 %  17 %  11 %  1.69
##   0.30   3.15 : 0.70  91 %   5 %   4 %  1.84   2.91 : 0.68  85 %  10 %   5 %  1.72
##   0.40   3.34 : 0.46  94 %   5 %   1 %  1.62   3.44 : 0.48  93 %   6 %   2 %  1.77
##
## "Spread" is the standard deviation of the goal difference. The mean of
## 120 matches is known to about 0.15 goals and a share to about 4 points.
##
## In these matches a team had 10.1 shots, 91 passes and 2.8 fouls against
## an equal one, 26 % of the fouls were shown a yellow card and 2.1 % a red
## one, forwards scored 98 % of the goals, and 0.4 % were own goals. A forward
## won the ball 12 times, a defender 4 times.

## Goals a team scores on average against one that is as good as itself.
const GOALS_LEVEL := 1.56
## How the goals of a team grow with its lead in rating and shrink with its
## deficit, and how much fewer both teams score the wider the gap is: the
## goals are GOALS_LEVEL * exp(GOALS_SLOPE * lead - GOALS_BEND * lead * lead).
const GOALS_SLOPE := 2.44
const GOALS_BEND := 1.17
## The chances a team gets in a match. Each one is a goal with the same
## probability, which makes the goals scatter a little less than pure chance
## would, as they do in the simulation.
const CHANCES := 15
## Gaps in rating wider than this count as this: nothing wider was measured.
const MAX_GAP := 0.45
## Shots of a team against one that is as good, and how fast they grow
## compared to its goals: a team that scores twice as much does not shoot
## twice as often.
const SHOTS_LEVEL := 10.1
const SHOTS_POWER := 0.5
## Passes of a team, whoever it plays, and how far they scatter from match to
## match.
const PASSES_LEVEL := 91.0
const PASSES_SPREAD := 15.0
## Share of the ball a team gains for every point of rating it is ahead, and
## how far the share scatters from match to match.
const POSSESSION_SLOPE := 0.2
const POSSESSION_SPREAD := 0.054
## Fouls of a team against one that is as good, how they change with its
## lead in rating (the weaker team fouls more), and the share of the fouls
## that are shown a yellow or a red card.
const FOULS_LEVEL := 2.76
const FOULS_SLOPE := -0.24
const YELLOW_SHARE := 0.26
const RED_SHARE := 0.023
## How often a player of each role wins the ball off the other team, and how
## that changes with the lead of his team in rating: the forwards go after it
## first, and the defenders of a better team have less to do.
const BALLS_WON: Array[float] = [0.1, 4.4, 4.4, 11.6, 11.6]
const BALLS_WON_SLOPES: Array[float] = [0.0, -0.3, -0.3, 0.4, 0.4]
## Share of the goals that a player puts into his own net.
const OWN_GOAL_SHARE := 0.006
## How likely a player of each role is to score a goal of his team, before
## his shooting counts: forwards score nearly all of them, goalkeepers none.
const SCORER_WEIGHTS: Array[float] = [0.0, 0.026, 0.026, 1.0, 1.0]
## Chance that a penalty in a shoot-out is scored: what the simulation gives
## for a penalty in a match.
const PENALTY_SCORED := 0.74
## Penalties each team takes in a shoot-out before it is one each until one
## team is ahead.
const SHOOTOUT_PENALTIES := 5


## A result for home against away.
static func play(home: TeamData, away: TeamData, rng: RandomNumberGenerator) -> MatchResult:
	var teams: Array[TeamData] = [home, away]
	var gap := rating_gap(home, away)
	var expected := expected_goals(home, away)
	var result := MatchResult.new()
	for team in 2:
		result.team_ids[team] = teams[team].id
		result.team_names[team] = teams[team].name
		for chance in CHANCES:
			if rng.randf() < expected[team] / CHANCES:
				result.score[team] += 1
	_add_goals(result, teams, rng)
	for team in 2:
		var lead := gap if team == 0 else -gap
		var own_goals := 0
		for goal in result.goals:
			if goal["team"] == team and goal["own_goal"]:
				own_goals += 1
		var shots := SHOTS_LEVEL * pow(expected[team] / GOALS_LEVEL, SHOTS_POWER)
		result.shots[team] = result.score[team] - own_goals \
				+ _poisson(rng, maxf(shots - expected[team], 0.5))
		result.passes[team] = maxi(roundi(rng.randfn(PASSES_LEVEL, PASSES_SPREAD)), 20)
		result.fouls[team] = _poisson(rng, FOULS_LEVEL * exp(FOULS_SLOPE * lead))
		for foul in result.fouls[team]:
			var card := rng.randf()
			if card < RED_SHARE:
				result.red_cards[team] += 1
			elif card < RED_SHARE + YELLOW_SHARE:
				result.yellow_cards[team] += 1
		for player in teams[team].line_up():
			result.balls_won[team].append(_poisson(rng,
					BALLS_WON[int(player.role)]
					* exp(BALLS_WON_SLOPES[int(player.role)] * lead)))
		# No match is abandoned that nobody has seen.
		result.red_cards[team] = mini(result.red_cards[team], MatchSim.FORFEIT_SENT_OFF - 1)
	result.possession[0] = clampf(
			0.5 + POSSESSION_SLOPE * gap + rng.randfn(0.0, POSSESSION_SPREAD), 0.25, 0.75)
	result.possession[1] = 1.0 - result.possession[0]
	return result


## How much better the home team is than the away team, in rating.
static func rating_gap(home: TeamData, away: TeamData) -> float:
	return clampf(home.rating() - away.rating(), -MAX_GAP, MAX_GAP)


## The goals each of the two teams scores on average against the other.
static func expected_goals(home: TeamData, away: TeamData) -> Array[float]:
	var gap := rating_gap(home, away)
	return [_goals_with_lead(gap), _goals_with_lead(-gap)]


## The goals a team scores on average that is this much better than its
## opponent, or worse if `lead` is negative.
static func _goals_with_lead(lead: float) -> float:
	return GOALS_LEVEL * exp(GOALS_SLOPE * lead - GOALS_BEND * lead * lead)


## A shoot-out: the penalties each team scores. Five each, unless one team
## cannot be caught any more, then one each until one team is ahead. The team
## that goes first is the first of the two.
static func shootout(rng: RandomNumberGenerator) -> Array[int]:
	var scored: Array[int] = [0, 0]
	var taken: Array[int] = [0, 0]
	while true:
		for team in 2:
			taken[team] += 1
			if rng.randf() < PENALTY_SCORED:
				scored[team] += 1
			if taken[0] <= SHOOTOUT_PENALTIES and _shootout_decided(scored, taken):
				return scored
		if taken[1] >= SHOOTOUT_PENALTIES and scored[0] != scored[1]:
			return scored
	return scored


## Gives a match that ended level a shoot-out, so that it has a winner. A
## match that has a winner is left as it is.
static func settle(result: MatchResult, rng: RandomNumberGenerator) -> void:
	if result.winner() < 0:
		result.shootout = shootout(rng)


## True if, within the first five penalties each, one team is further ahead
## than the other can still make up.
static func _shootout_decided(scored: Array[int], taken: Array[int]) -> bool:
	for team in 2:
		var other := 1 - team
		if scored[team] > scored[other] + SHOOTOUT_PENALTIES - taken[other]:
			return true
	return false


## Lists the goals of a result whose score is known: when each fell, for whom
## and who scored it.
static func _add_goals(result: MatchResult, teams: Array[TeamData],
		rng: RandomNumberGenerator) -> void:
	var sides: Array[int] = []
	var minutes: Array[int] = []
	for team in 2:
		for goal in result.score[team]:
			sides.append(team)
	for goal in sides.size():
		minutes.append(rng.randi_range(1, 90))
		var other := rng.randi_range(0, goal)
		var side := sides[goal]
		sides[goal] = sides[other]
		sides[other] = side
	minutes.sort()
	for goal in sides.size():
		var team := sides[goal]
		var own_goal := rng.randf() < OWN_GOAL_SHARE
		var scorer := _scorer(teams[1 - team] if own_goal else teams[team], own_goal, rng)
		result.goals.append({"minute": minutes[goal], "team": team, "scorer": scorer,
				"own_goal": own_goal})


## The name of one of the five who play: nearly always a forward, and of
## two forwards the better shot a little more often. An own goal can be
## anybody's.
static func _scorer(team: TeamData, own_goal: bool, rng: RandomNumberGenerator) -> String:
	var five := team.line_up()
	if five.is_empty():
		return ""
	var weights: Array[float] = []
	var sum := 0.0
	for player in five:
		var weight := 1.0
		if not own_goal:
			weight = SCORER_WEIGHTS[int(player.role)] * player.attributes.shooting
		weights.append(weight)
		sum += weight
	if sum <= 0.0:
		return five[rng.randi_range(0, five.size() - 1)].name
	var pick := rng.randf() * sum
	for i in five.size():
		pick -= weights[i]
		if pick < 0.0:
			return five[i].name
	return five[-1].name


## A whole number that is `mean` on average, drawn the way rare things
## happen: each one by chance and without regard to the others.
static func _poisson(rng: RandomNumberGenerator, mean: float) -> int:
	var limit := exp(-mean)
	var product := rng.randf()
	var count := 0
	while product > limit and count < 99:
		count += 1
		product *= rng.randf()
	return count
