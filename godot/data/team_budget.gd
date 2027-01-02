# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamBudget
extends RefCounted
## What a team somebody makes may spend on its players, so that it can play
## in a league with the teams of the game without being a team of supermen.
##
## A player costs his rating in points, from 0 to 100, in the position that
## suits him best: a striker costs what a striker costs, wherever he is put.
## The six who start may cost `SIX` points between them and the three on the
## bench `BENCH`. That is a little more than the best team of the game costs,
## so a team within the budget is at most a point better than that one. No single
## rating may lie outside `LOWEST` to `HIGHEST`, the range the players of the
## game are made in.
##
## A team with `unlimited` set does not keep to any of this, and says so.

## Points for the six who start: an overall rating of 74.
const SIX := 444
## Points for a bench of three.
const BENCH := 215
## The lowest and the highest a single rating can be.
const LOWEST := 0.2
const HIGHEST := 0.95
## One position of each kind.
const KINDS: Array[int] = [
	PlayerSim.Role.KEEPER, PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.MIDFIELDER,
	PlayerSim.Role.FORWARD_LEFT]


## What a player costs, in points.
static func price(player: PlayerData) -> float:
	var best := 0.0
	for kind in KINDS:
		best = maxf(best, player.rating_as(kind as PlayerSim.Role))
	return best * 100.0


## The points a team may spend on the six who start, or on its bench.
static func allowed(team: TeamData, bench := false) -> float:
	if not bench:
		return float(SIX)
	return BENCH * team.bench().size() / float(TeamDatabase.SQUAD_SIZE - MatchSim.TEAM_SIZE)


## The points a team has spent on the six who start, or on its bench.
static func spent(team: TeamData, bench := false) -> float:
	var sum := 0.0
	for player in (team.bench() if bench else team.line_up()):
		sum += price(player)
	return sum


## The points a team has left; below zero if it has spent too many.
static func left(team: TeamData, bench := false) -> float:
	return allowed(team, bench) - spent(team, bench)


## True if every rating of a player lies in the range of the budget.
static func in_range(player: PlayerData) -> bool:
	for rating in PlayerAttributes.NAMES:
		var value: float = player.attributes.get(rating)
		if value < LOWEST - 0.0005 or value > HIGHEST + 0.0005:
			return false
	return true


## Where a team breaks the budget, or "" if it keeps to it. A team that is
## `unlimited` is measured like any other.
static func problem(team: TeamData) -> String:
	for player in team.players:
		if not in_range(player):
			return "%s has a rating below %d or above %d." % [
					player.name, roundi(LOWEST * 100.0), roundi(HIGHEST * 100.0)]
	var over := -left(team)
	if over > 0.0005:
		return "The six who start cost %s more than the budget allows." % points(over)
	over = -left(team, true)
	if over > 0.0005:
		return "The bench costs %s more than the budget allows." % points(over)
	return ""


## True for a team that may play in a competition: it keeps to the budget and
## does not claim to be free of it.
static func keeps_to(team: TeamData) -> bool:
	return not team.unlimited and problem(team) == ""


## "1 point" or "12 points", rounded up so that a team is never said to be
## less over the budget than it is.
static func points(amount: float) -> String:
	var whole := ceili(amount - 0.0005)
	return "%d point%s" % [whole, "" if whole == 1 else "s"]
