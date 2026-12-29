# SPDX-License-Identifier: GPL-2.0-or-later
class_name Earnings
extends RefCounted
## What a team earns in a career: for every match by how it went, and at the
## end of a season by where it finished and how far it came in the cup. Only
## play brings money in, and it is only spent on the ground, so whoever plays
## better builds faster.
##
## Everything here returns lines, each with what it was for ("text") and how
## much ("amount"), for a screen to show and for the career to add up.

## For a win, a draw and a defeat, for every division from the best one down.
const MATCH_PAY: Array[Array] = [[170, 90, 50], [130, 70, 40], [95, 52, 28], [70, 40, 20]]
const GOAL := 5
## No more goals than this are paid for in a match.
const MOST_GOALS := 5
const CLEAN_SHEET := 10
## From this many wins in a row on, each brings something on top.
const RUN_FROM := 3
const RUN := 15
## The same for the places in the table, from the first down.
const PRIZES: Array[Array] = [[1050, 800, 550, 550, 300, 300], [800, 600, 400, 400, 200, 200],
	[550, 400, 280, 280, 120, 120], [400, 300, 200, 200]]
const CUP := 250
const CUP_FINAL := 120


## What a match was worth. `outcome` is 1 for a win, 0 for a draw and -1 for
## a defeat, `run` how many matches in a row have been won, this one
## included. A match that was given up is worth nothing.
static func match_lines(division: int, outcome: int, scored: int, conceded: int, run: int,
		given_up := false) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if given_up:
		return lines
	var pay: Array = MATCH_PAY[clampi(division, 0, MATCH_PAY.size() - 1)]
	lines.append(line(["Win", "Draw", "Defeat"][1 - outcome], pay[1 - outcome]))
	var paid := mini(scored, MOST_GOALS)
	if paid > 0:
		lines.append(line("%d goal%s" % [scored, "" if scored == 1 else "s"], paid * GOAL))
	if conceded == 0:
		lines.append(line("Clean sheet", CLEAN_SHEET))
	if outcome > 0 and run >= RUN_FROM:
		lines.append(line("%d wins in a row" % run, RUN))
	return lines


## What a season was worth on top of its matches. `cup` is how far the team
## came, see Cup.reached().
static func season_lines(division: int, position: int, cup: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var prizes: Array = PRIZES[clampi(division, 0, PRIZES.size() - 1)]
	if position >= 1 and position <= prizes.size():
		lines.append(line("Finished %s" % Season.ordinal(position), prizes[position - 1]))
	if cup == "Winner":
		lines.append(line("Won the cup", CUP))
	elif cup == "Final":
		lines.append(line("Cup final", CUP_FINAL))
	return lines


static func line(text: String, amount: int) -> Dictionary:
	return {"text": text, "amount": amount}


static func sum(lines: Array[Dictionary]) -> int:
	var total := 0
	for entry in lines:
		total += int(entry["amount"])
	return total
