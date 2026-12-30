# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Ratings report: what each rating of the players is worth. It plays
## AI-against-AI matches without a window and prints how a team does that is
## poor or excellent in one rating and otherwise the same as its opponent, and
## then how the best team of the game does against the worst one and every team
## against the next one in the ranking.
##
## Run it from the godot folder:
##
##   godot --headless --path . --script res://tools/ratings_report.gd -- [matches] [options]
##
## `matches` is the number of matches per row, 40 if left out. The options:
##
##   --half=N        a half lasts N seconds, 150 if left out
##   --only=A,B,...  play only the rows of these names: ratings, "middle",
##                   "extremes" (best against worst) or "neighbours"
##   --part=2/6      play only every sixth match, starting with the second
##   --save=FILE     also write what was counted to FILE
##   --load=A,B,...  do not play: add up files written with --save
##
## The twenty-three rows of two hundred matches take six hours one after the other.
## Six processes side by side, each with a --part and a --save of its own, play
## them in an hour, and --load prints the report for all of them.
##
## The two teams of a match for a rating are alike to the last player: every
## rating of everybody is MIDDLE, except the one of the row, which all five of
## the team in question have at LOW or at HIGH. That team is team 0 in its
## even matches and team 1 in the odd ones. Every match has a seed of its own,
## and the simulation is deterministic: two runs print the same report unless
## the simulation changed in between.

const LOW := 0.3
const MIDDLE := 0.6
const HIGH := 0.9
const SEED_STEP := 101
## A guard against a match that never ends. No real one takes this many ticks.
const MAX_TICKS := 400000
## A shot nobody has touched or stopped after this many ticks is forgotten.
const SHOT_TICKS := 240
## A penalty that goes in does so within this many ticks.
const PENALTY_TICKS := 120
## After these the ball belongs to nobody, and whoever is quicker gets it.
const LOOSE_EVENTS: Array[StringName] = [
	&"tackle", &"slide_tackle", &"deflection", &"block", &"parry", &"clearance"]


## One kind of match: a rating at a value, or a pairing of the game's teams.
class Row:
	var name := ""
	## The value of the rating called `name`, or 0 if the row is not about one.
	var value := 0.0
	## The pairs of teams that play the row in turn, the better one first.
	## Empty for a row about a rating.
	var pairs: Array[Array] = []
	## What was counted, by name: "goals 0" is for the team in question and
	## "goals 1" for its opponent.
	var counts := {}

	func add(counter: String, amount := 1.0) -> void:
		counts[counter] = n(counter) + amount

	func n(counter: String) -> float:
		return counts.get(counter, 0.0)

	func per_match(counter: String) -> float:
		return n(counter) / maxf(n("matches"), 1.0)

	## Share of `part` in `part` and `rest` together, in percent.
	func share(part: String, rest: String) -> float:
		return 100.0 * n(part) / maxf(n(part) + n(rest), 1.0)

	## Percent of `whole` that is `part`.
	func percent(part: String, whole: String) -> float:
		return 100.0 * n(part) / maxf(n(whole), 1.0)

	## The goals the team in question wins by on average, and how far that mean
	## may be off: its standard error.
	func difference() -> float:
		return per_match("goals 0") - per_match("goals 1")

	func difference_error() -> float:
		var variance := per_match("difference squared") - difference() * difference()
		return sqrt(maxf(variance, 0.0) / maxf(n("matches"), 1.0))


## What is remembered from tick to tick while one match is played.
class MatchState:
	var passer := -1          # whose pass is on its way, -1 if none is
	var shooting_team := -1   # whose shot is on its way, -1 if none is
	var shot_tick := 0
	var loose := false        # true after a ball was knocked loose


var matches := 40
var half_seconds := 150.0
var part := 1
var parts := 1
var only: Array[String] = []
var save_file := ""
var load_files: Array[String] = []
var rows: Array[Row] = []


func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		var value := argument.get_slice("=", 1)
		if argument.begins_with("--half="):
			half_seconds = float(value)
		elif argument.begins_with("--only="):
			only.assign(value.split(",", false))
		elif argument.begins_with("--part="):
			parts = maxi(1, int(value.get_slice("/", 1)))
			part = clampi(int(value.get_slice("/", 0)), 1, parts)
		elif argument.begins_with("--save="):
			save_file = value
		elif argument.begins_with("--load="):
			load_files.assign(value.split(",", false))
		elif argument.is_valid_int():
			matches = maxi(1, int(argument))
	_make_rows()
	if load_files.is_empty():
		for i in rows.size():
			if only.is_empty() or only.has(rows[i].name):
				for m in range(part - 1, matches, parts):
					_play_match(rows[i], i, m)
		if save_file != "":
			_write_file()
	else:
		_read_files()
	_print_report()
	quit()


func _make_rows() -> void:
	rows.append(_rating_row("middle", MIDDLE))
	for rating in PlayerAttributes.NAMES:
		rows.append(_rating_row(rating, LOW))
		rows.append(_rating_row(rating, HIGH))
	var teams := TeamDatabase.built_in_teams()
	teams.sort_custom(func(a: TeamData, b: TeamData) -> bool: return a.rating() > b.rating())
	var extremes := _rating_row("extremes", 0.0)
	extremes.pairs.append([teams[0], teams[-1]])
	rows.append(extremes)
	var neighbours := _rating_row("neighbours", 0.0)
	for i in teams.size() - 1:
		neighbours.pairs.append([teams[i], teams[i + 1]])
	rows.append(neighbours)


func _rating_row(row_name: String, value: float) -> Row:
	var row := Row.new()
	row.name = row_name
	row.value = value
	return row


## Match number `m` of a row.
func _play_match(row: Row, index: int, m: int) -> void:
	var seed_value := (index * 100000 + m + 1) * SEED_STEP
	var sim: MatchSim
	# The team in question.
	var team := m % 2
	if row.pairs.is_empty():
		sim = MatchSim.new(seed_value)
		for p in sim.players:
			for rating in PlayerAttributes.NAMES:
				p.attributes.set(rating,
						row.value if p.team == team and rating == row.name else MIDDLE)
	else:
		@warning_ignore("integer_division")
		var pair := row.pairs[(m / 2) % row.pairs.size()]
		var setup := MatchSetup.new(pair[team], pair[1 - team])
		setup.seed_value = seed_value
		sim = setup.create_sim()
		row.add("gap", pair[0].rating() - pair[1].rating())
	sim.half_seconds = half_seconds
	var state := MatchState.new()
	while sim.phase != MatchSim.Phase.FULL_TIME and sim.tick_count < MAX_TICKS:
		sim.tick()
		_follow_passes(sim, state, row, team)
		_follow_shots(sim, state, row, team)
		_follow_duels(sim, state, row, team)
	var difference := sim.score[team] - sim.score[1 - team]
	row.add("matches")
	row.add("won" if difference > 0 else ("drawn" if difference == 0 else "lost"))
	row.add("difference squared", difference * difference)
	for side in 2:
		var own := team if side == 0 else 1 - team
		row.add("goals %d" % side, sim.score[own])
		row.add("ball %d" % side, sim.possession_ticks[own])


## A pass arrives if a team-mate is the next player to control the ball. It is
## lost if an opponent is, if the ball goes out, or if another pass is played
## first.
func _follow_passes(sim: MatchSim, state: MatchState, row: Row, team: int) -> void:
	if state.passer >= 0 and sim.controller >= 0 and sim.controller != state.passer:
		var arrived := sim.players[sim.controller].team == sim.players[state.passer].team
		row.add("%s %d" % ["arrived" if arrived else "astray", _side(sim, state.passer, team)])
		state.passer = -1
	for event in sim.events:
		var type: StringName = event["type"]
		if state.passer >= 0 and (type == &"pass" or type == &"out"):
			row.add("astray %d" % _side(sim, state.passer, team))
			state.passer = -1
		if type == &"pass":
			state.passer = event["player"]


## Counts the shots, those that go in and those the goalkeeper stops.
## Penalties and own goals are left out.
func _follow_shots(sim: MatchSim, state: MatchState, row: Row, team: int) -> void:
	for event in sim.events:
		var type: StringName = event["type"]
		match type:
			&"shot":
				if event.get("penalty", false):
					continue
				state.shooting_team = sim.players[event["player"] as int].team
				state.shot_tick = sim.tick_count
				row.add("shots %d" % (0 if state.shooting_team == team else 1))
			&"catch", &"parry":
				var stopped := 1 - sim.players[event["player"] as int].team
				if state.shooting_team == stopped:
					row.add("stopped %d" % (0 if stopped == team else 1))
				state.shooting_team = -1
			&"goal":
				var penalty := sim.restart_type == MatchSim.Restart.PENALTY \
						and sim.penalty_kick_tick >= 0 \
						and sim.tick_count - sim.penalty_kick_tick < PENALTY_TICKS
				if not penalty and not event["own_goal"]:
					row.add("scored %d" % (0 if event["team"] == team else 1))
				state.shooting_team = -1
			&"out":
				state.shooting_team = -1
	if sim.controller >= 0 or sim.tick_count - state.shot_tick > SHOT_TICKS:
		state.shooting_team = -1


## Counts who wins a duel for a ball at somebody's feet, and who gets to a
## ball first that was knocked loose.
func _follow_duels(sim: MatchSim, state: MatchState, row: Row, team: int) -> void:
	for event in sim.events:
		var type: StringName = event["type"]
		if type == &"tackle" or (type == &"slide_tackle" and event["from"] >= 0) \
				or type == &"beaten":
			var winner: int = event["by"] if type == &"beaten" else event["player"]
			row.add("duels %d" % _side(sim, winner, team))
		if state.loose and (type == &"pass" or type == &"shot" or type == &"clearance"):
			row.add("loose balls %d" % _side(sim, event["player"], team))
			state.loose = false
		if LOOSE_EVENTS.has(type):
			state.loose = true
		elif type == &"out" or type == &"goal" or type == &"foul" or type == &"half_time":
			state.loose = false
	if state.loose and sim.controller >= 0:
		row.add("loose balls %d" % _side(sim, sim.controller, team))
		state.loose = false


## 0 if the player is of the team in question, else 1.
func _side(sim: MatchSim, player: int, team: int) -> int:
	return 0 if sim.players[player].team == team else 1


## A line of JSON that says which matches were played, and one for every row:
## its number and what was counted.
func _write_file() -> void:
	var file := FileAccess.open(save_file, FileAccess.WRITE)
	if file == null:
		print("%s could not be written" % save_file)
		return
	file.store_line(JSON.stringify({"matches": matches, "part": part, "parts": parts,
			"half": half_seconds, "only": only}))
	for i in rows.size():
		file.store_line(JSON.stringify({"row": i, "counts": rows[i].counts}))
	file.close()


## Adds up the files. One that holds the same matches as another is left out:
## they would be counted twice, and the errors would look smaller than they
## are.
func _read_files() -> void:
	var read := {}
	for file_name in load_files:
		if not FileAccess.file_exists(file_name):
			print("%s could not be read" % file_name)
			continue
		var lines := FileAccess.get_file_as_string(file_name).split("\n", false)
		if read.has(lines[0]):
			print("%s left out: it holds the same matches as %s" % [file_name, read[lines[0]]])
			continue
		read[lines[0]] = file_name
		for line in lines.slice(1):
			var parsed: Dictionary = JSON.parse_string(line)
			var counts: Dictionary = parsed["counts"]
			for counter: String in counts:
				rows[int(parsed["row"])].add(counter, counts[counter])


func _print_report() -> void:
	print("Ratings report: a team with one rating at %.1f or %.1f, all others %.1f, " % [
			LOW, HIGH, MIDDLE] + "against a team with all at %.1f" % MIDDLE)
	print("\nRESULTS (+- is the standard error of the difference)")
	print("%-13s %5s %7s %13s %15s %6s %6s %6s" % ["rating", "", "matches", "goals",
			"difference", "won", "drawn", "lost"])
	for row in rows:
		if row.n("matches") > 0.0:
			print("%-13s %5s %7d %5.2f : %-5.2f %+7.2f +- %4.2f %5.0f%% %5.0f%% %5.0f%%" % [
					row.name, _value(row), row.n("matches"), row.per_match("goals 0"),
					row.per_match("goals 1"), row.difference(), row.difference_error(),
					row.percent("won", "matches"), row.percent("drawn", "matches"),
					row.percent("lost", "matches")])
	print("\nHOW IT PLAYED (the team in question : its opponent, or its share)")
	print("%-13s %5s %13s %13s %13s %5s %13s %6s %6s" % ["rating", "", "shots", "of them in",
			"saved", "ball", "passes arrive", "duels", "loose"])
	for row in rows:
		if row.n("matches") == 0.0:
			continue
		var cells := [row.name, _value(row), row.per_match("shots 0"), row.per_match("shots 1")]
		cells.append_array([row.percent("scored 0", "shots 0"),
				row.percent("scored 1", "shots 1")])
		# What the goalkeeper of the team in question stops are the shots of the
		# other one that did not go in.
		cells.append_array([row.share("stopped 1", "scored 1"),
				row.share("stopped 0", "scored 0"), row.share("ball 0", "ball 1"),
				row.share("arrived 0", "astray 0"), row.share("arrived 1", "astray 1"),
				row.share("duels 0", "duels 1"), row.share("loose balls 0", "loose balls 1")])
		print(("%-13s %5s %5.1f : %-5.1f %4.1f%% : %4.1f%% %4.0f%% : %3.0f%%  %4.1f%% "
				+ "%4.1f%% : %4.1f%% %5.1f%% %5.1f%%") % cells)


## The value of the rating of a row, or the mean gap in rating of its pairs.
func _value(row: Row) -> String:
	if row.pairs.is_empty():
		return "%.1f" % row.value
	return "%+.2f" % row.per_match("gap")
