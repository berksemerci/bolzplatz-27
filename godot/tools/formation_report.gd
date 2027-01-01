# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Formation report: plays AI-against-AI matches between teams that are equally
## good but stand differently, and prints what came of every pairing of two
## formations.
##
## Run it from the godot folder:
##
##   godot --headless --path . --script res://tools/formation_report.gd -- [matches] [options]
##
## `matches` is the number per pairing, 24 if left out. Two formations that are
## equally strong differ by a goal or two in many matches by chance alone: with
## 24 matches by 0.4 goals per match, with 240 by 0.13. The options:
##
##   --only=2-1-2:3-2,...  only these pairings
##   --first=N             start with match number N, not with 0: a second run
##                         then plays matches the first one did not
##   --part=2/8            play the second of eight shares, so that eight runs
##                         side by side do all of it
##   --save=FILE           also write every match to FILE, one line of JSON each
##   --load=A,B,...        do not play: read the matches from such files
##
## In every second match the teams change ends. The simulation is
## deterministic: two runs print the same unless it changed in between.

const HALF_SECONDS := 150.0
const SEED_STEP := 101
## A guard against a match that never ends. No real one takes this many ticks.
const MAX_TICKS := 400000
## The slots in front of the goalkeeper, as a report calls them.
const SLOT_NAMES: Array[String] = ["left defender", "right defender", "fifth man",
	"left forward", "right forward"]
## What is counted for each of the two teams of a match.
const COUNTED: Array[String] = ["goals", "shots", "passes", "fouls", "possession"]

var matches := 24
var first_match := 0
var part := 0
var parts := 1
var only: Array[String] = []
var save_to := ""
var load_from := PackedStringArray()
## One dictionary per match, see _play().
var played: Array[Dictionary] = []


func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		var value := argument.get_slice("=", 1)
		if argument.begins_with("--only="):
			only.assign(value.split(","))
		elif argument.begins_with("--first="):
			first_match = int(value)
		elif argument.begins_with("--part="):
			part = int(value.get_slice("/", 0)) - 1
			parts = maxi(1, int(value.get_slice("/", 1)))
		elif argument.begins_with("--save="):
			save_to = value
		elif argument.begins_with("--load="):
			load_from = value.split(",")
		else:
			matches = maxi(1, int(argument))
	if load_from.is_empty():
		_play_all()
	else:
		_load_all()
	_print_report()
	quit()


## The pairings there are: every formation against itself and the others.
func _pairings() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for one in Formation.NAMES.size():
		for other in range(one, Formation.NAMES.size()):
			if only.is_empty() or only.has(_name_of(Vector2i(one, other))):
				found.append(Vector2i(one, other))
	return found


func _name_of(pairing: Vector2i) -> String:
	return "%s:%s" % [Formation.NAMES[pairing.x], Formation.NAMES[pairing.y]]


func _play_all() -> void:
	var file: FileAccess = null
	if save_to != "":
		file = FileAccess.open(save_to, FileAccess.WRITE)
	var number := 0
	for m in range(first_match, first_match + matches):
		for pairing in _pairings():
			if number % parts == part:
				var result := _play(pairing, m)
				played.append(result)
				if file != null:
					file.store_line(JSON.stringify(result))
					file.flush()
			number += 1


func _load_all() -> void:
	for path in load_from:
		for line in FileAccess.get_file_as_string(path).split("\n", false):
			played.append(JSON.parse_string(line))


## Plays one match. Of every pair of numbers in what it returns the first is
## that of the team in the first formation of the pairing.
func _play(pairing: Vector2i, number: int) -> Dictionary:
	var sim := MatchSim.new((number + 10) * SEED_STEP)
	var side := number % 2
	sim.set_formation(side, pairing.x as Formation.Kind)
	sim.set_formation(1 - side, pairing.y as Formation.Kind)
	sim.half_seconds = HALF_SECONDS
	while sim.phase != MatchSim.Phase.FULL_TIME and sim.tick_count < MAX_TICKS:
		sim.tick()
	var result := {"pairing": _name_of(pairing), "goals": [], "shots": [], "passes": [],
			"fouls": [], "possession": [], "scorers": [], "won": []}
	var held := maxi(1, sim.possession_ticks[0] + sim.possession_ticks[1])
	for team: int in [side, 1 - side]:
		result["goals"].append(sim.score[team])
		result["shots"].append(sim.shots[team])
		result["passes"].append(sim.passes[team])
		result["fouls"].append(sim.fouls[team])
		result["possession"].append(100.0 * sim.possession_ticks[team] / held)
		var scored: Array[int] = [0, 0, 0, 0, 0]
		for goal in sim.goals:
			var slot: int = goal["player"] % MatchSim.TEAM_SIZE
			if goal["team"] == team and not goal["own_goal"] and slot > 0:
				scored[slot - 1] += 1
		result["scorers"].append(scored)
		var won: Array[int] = []
		for slot in range(1, MatchSim.TEAM_SIZE):
			won.append(sim.balls_won[team * MatchSim.TEAM_SIZE + slot])
		result["won"].append(won)
	return result


func _print_report() -> void:
	print("Formation report: %d matches, %.0f seconds per half\n" % [played.size(), HALF_SECONDS])
	for pairing in _pairings():
		var some := played.filter(func(match_: Dictionary) -> bool:
			return match_["pairing"] == _name_of(pairing))
		if not some.is_empty():
			_print_pairing(pairing, some)


func _print_pairing(pairing: Vector2i, some: Array[Dictionary]) -> void:
	var count := float(some.size())
	var sum := 0.0
	var squares := 0.0
	var outcomes: Array[int] = [0, 0, 0]
	for match_ in some:
		var by := float(match_["goals"][0]) - float(match_["goals"][1])
		sum += by
		squares += by * by
		outcomes[0 if by > 0.0 else (1 if by == 0.0 else 2)] += 1
	var mean := sum / count
	# How far chance alone may have moved the difference, as a standard error.
	var chance := sqrt(maxf(squares / count - mean * mean, 0.0) / count)
	print("%s against %s, %d matches: %+.2f goals per match, give or take %.2f"
			% [Formation.NAMES[pairing.x], Formation.NAMES[pairing.y], some.size(), mean, chance])
	print("  won %.0f %%, drawn %.0f %%, lost %.0f %%" % [100.0 * outcomes[0] / count,
			100.0 * outcomes[1] / count, 100.0 * outcomes[2] / count])
	for what in COUNTED:
		print("  %-10s %6.2f : %6.2f" % [what, _mean(some, what, 0), _mean(some, what, 1)])
	for slot in SLOT_NAMES.size():
		print("  %-14s goals %.2f : %.2f   balls won %4.1f : %4.1f" % [SLOT_NAMES[slot],
				_mean(some, "scorers", 0, slot), _mean(some, "scorers", 1, slot),
				_mean(some, "won", 0, slot), _mean(some, "won", 1, slot)])
	print("")


## The mean over some matches of one number of a team, or of one of its slots.
func _mean(some: Array[Dictionary], what: String, team: int, slot := -1) -> float:
	var sum := 0.0
	for match_ in some:
		sum += float(match_[what][team] if slot < 0 else match_[what][team][slot])
	return sum / some.size()
