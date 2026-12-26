# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Difficulty report: lets every level of the team AI play every other level
## without a window and prints how the matches went.
##
## Run it from the godot folder:
##
##   godot --headless --path . --script res://tools/difficulty_report.gd -- \
##       [matches per pairing] [seconds per half] [part/parts]
##
## The defaults are 40 matches per pairing with halves of 150 seconds. An odd
## number of matches is rounded up: the higher level of a pairing is team 0
## in its odd matches and team 1 in its even ones, so that neither level has
## the better players or the kick-off more often than the other. Match m of
## pairing p is played with the seed (p * 1000 + m) * 101, and the simulation
## is deterministic: two runs print the same report unless the simulation
## changed in between.
##
## Ten pairings of forty matches take a while. With a third argument such as
## 2/4 only every fourth pairing is played, starting with the second, so that
## four processes side by side play all of them: their tables add up to the
## whole report.

const SEED_STEP := 101
## A guard against a match that never ends. No real one takes this many ticks.
const MAX_TICKS := 400000
## What is counted for each level of a pairing, next to the score.
const COUNTERS: Array[String] = ["goals", "shots", "passes", "arrived", "lost", "ball",
		"kick-ins", "corners", "fouls", "cards", "own goals"]

var matches := 40
var half_seconds := 150.0
var part := 1
var parts := 1
## One line per pairing for each of the two tables.
var result_lines: Array[String] = []
var play_lines: Array[String] = []
## Goal difference per match for the higher level of a pairing, by "high-low".
var differences := {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		matches = maxi(2, int(args[0]))
	if args.size() > 1:
		half_seconds = float(args[1])
	if args.size() > 2:
		var split := args[2].split("/")
		if split.size() == 2 and int(split[1]) >= 1:
			parts = int(split[1])
			part = clampi(int(split[0]), 1, parts)
	matches += matches % 2
	var names := TeamBrain.Level.keys()
	var pairing := 0
	for low in names.size():
		for high in range(low + 1, names.size()):
			pairing += 1
			if (pairing - 1) % parts == part - 1:
				_play_pairing(pairing, high, low)
	print("Difficulty report: %d matches per pairing, 2 x %.0f s%s" % [matches, half_seconds,
			"" if parts == 1 else ", part %d of %d" % [part, parts]])
	print("\nRESULTS (for the first level of each pairing; +- is the standard error)")
	print("%-18s %7s %5s %6s %5s %12s %16s %14s" % ["pairing", "matches", "won", "drawn", "lost",
			"goals", "difference", "shots"])
	for line in result_lines:
		print(line)
	print("\nHOW THEY PLAYED (per match; kick-ins, corners and fouls are those given away)")
	print("%-9s %-9s %6s %6s %7s %7s %5s %9s %8s %6s %6s %10s" % ["level", "against", "goals",
			"shots", "passes", "arrive", "ball", "kick-ins", "corners", "fouls", "cards",
			"own goals"])
	for line in play_lines:
		print(line)
	if parts == 1:
		_print_matrix(names)
	quit()


## Plays the matches of one pairing and adds its lines to the two tables.
func _play_pairing(pairing: int, high: int, low: int) -> void:
	var names := TeamBrain.Level.keys()
	var totals: Array[Dictionary] = [{}, {}]   # for the higher level, for the lower one
	var outcomes := [0, 0, 0]                   # won, drawn, lost by the higher level
	var sum := 0.0
	var sum_of_squares := 0.0
	for m in range(1, matches + 1):
		var high_team := 0 if m % 2 == 1 else 1
		var counts := _play_match((pairing * 1000 + m) * SEED_STEP, high_team, high, low)
		for side in 2:
			var team := high_team if side == 0 else 1 - high_team
			for counter in COUNTERS:
				totals[side][counter] = totals[side].get(counter, 0) + counts[team].get(counter, 0)
		var difference: int = counts[high_team]["goals"] - counts[1 - high_team]["goals"]
		outcomes[0 if difference > 0 else (1 if difference == 0 else 2)] += 1
		sum += difference
		sum_of_squares += difference * difference
	var mean := sum / matches
	var deviation := sqrt(maxf(0.0, sum_of_squares - matches * mean * mean) / (matches - 1))
	differences["%d-%d" % [high, low]] = mean
	result_lines.append("%-18s %7d %5d %6d %5d %5.2f : %4.2f %+8.2f +- %4.2f %6.1f : %4.1f" % [
			"%s - %s" % [names[high], names[low]], matches, outcomes[0], outcomes[1], outcomes[2],
			_per_match(totals[0], "goals"), _per_match(totals[1], "goals"),
			mean, deviation / sqrt(matches),
			_per_match(totals[0], "shots"), _per_match(totals[1], "shots")])
	for side in 2:
		var own := totals[side]
		var other := totals[1 - side]
		var judged: int = own["arrived"] + own["lost"]
		play_lines.append("%-9s %-9s %6.2f %6.1f %7.1f %6.0f%% %4.0f%% %9.1f %8.1f %6.1f %6.2f %10.2f" % [
				names[high if side == 0 else low], names[low if side == 0 else high],
				_per_match(own, "goals"), _per_match(own, "shots"), _per_match(own, "passes"),
				100.0 * own["arrived"] / maxi(judged, 1),
				100.0 * own["ball"] / maxi(own["ball"] + other["ball"], 1),
				_per_match(own, "kick-ins"), _per_match(own, "corners"), _per_match(own, "fouls"),
				_per_match(own, "cards"), _per_match(own, "own goals")])


## Plays one match with `high_team` at the level `high` and the other team
## at the level `low`. Returns what is counted, for team 0 and for team 1.
func _play_match(seed_value: int, high_team: int, high: int, low: int) -> Array[Dictionary]:
	var sim := MatchSim.new(seed_value)
	sim.half_seconds = half_seconds
	sim.brains[high_team].set_level(high as TeamBrain.Level)
	sim.brains[1 - high_team].set_level(low as TeamBrain.Level)
	var counts: Array[Dictionary] = [{}, {}]
	var passer := -1
	while sim.phase != MatchSim.Phase.FULL_TIME and sim.tick_count < MAX_TICKS:
		sim.tick()
		# A pass arrives if a team-mate is the next player to control the ball.
		# It is lost if an opponent is, if the ball goes out, or if another pass
		# is played first.
		if passer >= 0 and sim.controller >= 0 and sim.controller != passer:
			var team := sim.players[passer].team
			_add(counts[team], "arrived" if sim.players[sim.controller].team == team else "lost")
			passer = -1
		for event in sim.events:
			var type: StringName = event["type"]
			if passer >= 0 and (type == &"pass" or type == &"out"):
				_add(counts[sim.players[passer].team], "lost")
				passer = -1
			match type:
				&"pass":
					passer = event["player"]
				&"out":
					# The team that does not get the restart gave it away.
					if event["restart"] == MatchSim.Restart.KICK_IN:
						_add(counts[1 - event["team"]], "kick-ins")
					elif event["restart"] == MatchSim.Restart.CORNER:
						_add(counts[1 - event["team"]], "corners")
				&"goal":
					if event["own_goal"]:
						_add(counts[1 - event["team"]], "own goals")
				&"foul":
					_add(counts[event["team"]], "fouls")
				&"card":
					_add(counts[event["team"]], "cards")
	if sim.phase != MatchSim.Phase.FULL_TIME:
		print("seed %d: cut off after %d ticks, the match did not end" % [seed_value, MAX_TICKS])
	for team in 2:
		counts[team]["goals"] = sim.score[team]
		counts[team]["shots"] = sim.shots[team]
		counts[team]["passes"] = sim.passes[team]
		counts[team]["ball"] = sim.possession_ticks[team]
	return counts


## Goal difference per match of each level against each other one.
func _print_matrix(names: Array) -> void:
	print("\nGOAL DIFFERENCE PER MATCH (the level of the row against the level of the column)")
	var header := "%-9s" % ""
	for column: String in names:
		header += " %9s" % column
	print(header)
	for row in names.size():
		var line := "%-9s" % names[row]
		for column in names.size():
			if row == column:
				line += " %9s" % "-"
			elif row > column:
				line += " %+9.2f" % differences["%d-%d" % [row, column]]
			else:
				line += " %+9.2f" % (0.0 - differences["%d-%d" % [column, row]])
		print(line)


func _add(counts: Dictionary, counter: String, amount := 1) -> void:
	counts[counter] = counts.get(counter, 0) + amount


func _per_match(counts: Dictionary, counter: String) -> float:
	return float(counts.get(counter, 0)) / matches
