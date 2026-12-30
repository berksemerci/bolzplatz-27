# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Balance report: plays AI-against-AI matches without a window and prints the
## figures by which the balance between attack and defence is judged.
##
## Run it from the godot folder:
##
##   godot --headless --path . --script res://tools/balance_report.gd -- [matches] [seconds per half] [penalties]
##       [--weather=rain|snow] [--ground=ID]
##
## The defaults are 24 matches with halves of 150 seconds. Match m is played
## with the seed m * 101, and the simulation is deterministic: two runs print
## the same report unless the simulation changed in between. With a third
## argument that many penalties are staged as well, one per seed from 1 up. The
## matches are played on dry grass, or in this weather and on this ground.
##
## Every match is played once. After each tick the _follow_ functions and
## _count_events read the match and its events, and change nothing. Their
## comments say what counts as a pass that arrives, as a shot on target and as
## a spell of possession.

const SEED_STEP := 101
## A guard against a match that never ends. No real one takes this many ticks.
const MAX_TICKS := 400000
## Shots are sorted into bands by their distance from the goal, in metres.
const BAND_LIMITS: Array[float] = [6.0, 9.0, 12.0, 15.0, INF]
const BAND_NAMES: Array[String] = ["< 6 m", "6-9 m", "9-12 m", "12-15 m", "> 15 m"]
## What is counted for each band, next to the shots themselves: those on
## target, and how the shots ended. "other": a team-mate got to the ball,
## another shot followed, or nothing happened for four seconds.
const SHOT_COLUMNS: Array[String] = ["on_target", "goal", "saved", "blocked", "off", "other"]
## How the ball is lost to an opponent, by what was last done with it.
const LOSSES := {"dribble": "lost on the ball", "pass": "pass intercepted",
		"shot": "shot saved or blocked", "clearance": "clearance picked up"}


## What is remembered from tick to tick while one match is played.
class MatchState:
	var passer := -1              # whose pass is on its way, -1 if none is
	var shot := {}                # the shot being followed, empty if none is
	var last_shot_tick := -1000
	var last_shot_team := -1
	var last_parry_tick := -1000
	var team := -1                # whose spell it is, -1 if nobody's
	var spell_start := 0
	var spell_passes := 0
	var last_action := "dribble"  # what was last done with the ball in the spell
	var kicker := -1              # who did it, -1 once somebody else has the ball
	var challenge := ""           # the tackle that has just won the ball, if any
	var challenge_tick := -1000


var matches := 24
var half_seconds := 150.0
var weather := Weather.Kind.CLEAR
var ground: GroundData
var totals := {}                        # plain counts by name, see _add() and _n()
var scores: Array[String] = []
var goals_per_match: Array[int] = []
var shot_rows: Array[Dictionary] = []   # one per band, and a last one for all shots
var spell_ends := {}                    # what ended a spell -> how often
var spell_ticks: Array[int] = []        # how long each spell lasted


func _init() -> void:
	var args: Array[String] = []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--weather="):
			weather = Weather.from_name(argument.get_slice("=", 1))
		elif argument.begins_with("--ground="):
			ground = GroundDatabase.new().find(argument.get_slice("=", 1))
		else:
			args.append(argument)
	if args.size() > 0:
		matches = maxi(1, int(args[0]))
	if args.size() > 1:
		half_seconds = float(args[1])
	for i in BAND_NAMES.size() + 1:
		var row := {"shots": 0}
		for column in SHOT_COLUMNS:
			row[column] = 0
		shot_rows.append(row)
	for m in range(1, matches + 1):
		_play_match(m * SEED_STEP)
	print("Balance report: %d matches, 2 x %.0f s, seeds %d to %d, %s weather, %s" % [
			matches, half_seconds, SEED_STEP, matches * SEED_STEP, Weather.KEYS[weather],
			"grass" if ground == null else ground.name])
	_print_results()
	_print_shots()
	_print_possession()
	_print_discipline()
	if args.size() > 2 and int(args[2]) > 0:
		_print_penalties(int(args[2]))
	quit()


func _play_match(seed_value: int) -> void:
	var sim := MatchSim.new(seed_value)
	sim.half_seconds = half_seconds
	if ground != null:
		ground.lay_out(sim.pitch, weather)
	else:
		sim.pitch.surface = sim.pitch.surface.in_weather(weather)
	var state := MatchState.new()
	while sim.phase != MatchSim.Phase.FULL_TIME and sim.tick_count < MAX_TICKS:
		sim.tick()
		_follow_passes(sim, state)
		_count_events(sim)
		_follow_shots(sim, state)
		_follow_spell(sim, state)
	if sim.phase != MatchSim.Phase.FULL_TIME:
		print("seed %d: cut off after %d ticks, the match did not end" % [seed_value, MAX_TICKS])
	scores.append("%d:%d" % [sim.score[0], sim.score[1]])
	goals_per_match.append(sim.score[0] + sim.score[1])
	if sim.score[0] == sim.score[1]:
		_add("draw")


## Counts whether passes arrive. A pass arrives if a team-mate is the next
## player to control the ball. It is lost if an opponent is, if the ball goes
## out, or if another pass is played first.
func _follow_passes(sim: MatchSim, state: MatchState) -> void:
	if state.passer >= 0 and sim.controller >= 0 and sim.controller != state.passer:
		var arrived := sim.players[sim.controller].team == sim.players[state.passer].team
		_add("pass arrived" if arrived else "pass lost")
		state.passer = -1
	for event in sim.events:
		var type: StringName = event["type"]
		if state.passer >= 0 and (type == &"pass" or type == &"out"):
			_add("pass lost")
			state.passer = -1
		if type == &"pass":
			state.passer = event["player"]


## Counts every event by its name, and what fouls, restarts and cards say.
func _count_events(sim: MatchSim) -> void:
	for event in sim.events:
		var type: StringName = event["type"]
		_add(type)
		match type:
			&"restart":
				if event["restart"] == MatchSim.Restart.FREE_KICK:
					_add("free kick")
			&"foul":
				if event["restart"] == MatchSim.Restart.PENALTY:
					_add("penalty given")
				if event["called_back"]:
					_add("advantage called back")
			&"card":
				_add("red card" if event["red"] else "yellow card")
				if event["second_yellow"]:
					_add("second yellow")


## Follows a shot from the kick until it ends in a goal, a save, a block or off
## target, and sorts every goal by its kind. A shot is on target if, one tick
## after the kick, the ball is on its way between the posts. Penalties are not
## counted as shots.
func _follow_shots(sim: MatchSim, state: MatchState) -> void:
	var now := sim.tick_count
	var shot := state.shot
	if not shot.is_empty() and now == shot["tick"] + 1:
		var crossing := sim.goal_line_crossing(sim.attack_dir[shot["team"]])
		shot["on_target"] = crossing.x >= 0.0 \
				and absf(crossing.z) < sim.pitch.goal_half_width - 0.05 \
				and crossing.y < sim.pitch.goal_height - 0.05
	var end := ""
	for event in sim.events:
		var type: StringName = event["type"]
		match type:
			&"shot":
				if not shot.is_empty():
					_close_shot(shot, "other")
				var shooter := sim.players[event["player"] as int]
				var goal := Vector3(sim.attack_dir[shooter.team] * sim.pitch.half_length, 0.0, 0.0)
				shot = {"team": shooter.team, "player": shooter.id, "tick": now, "on_target": false,
						"distance": MatchSim.flat_distance(sim.ball.position, goal)}
				if event.get("penalty", false):
					shot = {}  # a penalty is not followed
				state.last_shot_tick = now
				state.last_shot_team = shooter.team
			&"goal":
				_add("goal: " + _goal_kind(sim, state, event))
				if not shot.is_empty() and shot["team"] == event["team"]:
					end = "goal"
			&"parry", &"catch":
				if type == &"parry":
					state.last_parry_tick = now
				if not shot.is_empty() and end == "":
					end = "saved"
			&"block", &"deflection":
				var blocker := sim.players[event["player"] as int]
				if not shot.is_empty() and end == "" and blocker.team != shot["team"]:
					end = "blocked"
			&"out":
				if not shot.is_empty() and end == "":
					end = "off"
	if not shot.is_empty() and end == "":
		# A controlled touch by anybody else ends the shot too, and so do four
		# seconds in which nothing happens.
		if sim.controller >= 0 and sim.controller != shot["player"] and now > shot["tick"] + 1:
			end = "blocked" if sim.players[sim.controller].team != shot["team"] else "other"
		elif now - shot["tick"] > 240:
			end = "other"
	if not shot.is_empty() and end != "":
		_close_shot(shot, end)
		shot = {}
	state.shot = shot


## What led to a goal. The limits are in ticks, 60 to the second.
func _goal_kind(sim: MatchSim, state: MatchState, event: Dictionary) -> String:
	var since_shot := sim.tick_count - state.last_shot_tick
	var since_parry := sim.tick_count - state.last_parry_tick
	if event["own_goal"]:
		return "own goal"
	if sim.restart_type == MatchSim.Restart.PENALTY and sim.penalty_kick_tick >= 0 \
			and sim.tick_count - sim.penalty_kick_tick < 120:
		return "penalty"
	# A rebound: the goalkeeper parried, and somebody has shot again since.
	if since_parry < 180 and since_parry > since_shot and since_shot > 5:
		return "rebound"
	if since_shot < 240 and state.last_shot_team == event["team"]:
		return "shot"
	return "without a shot"


## Adds a finished shot to the row of its band and to the row of all shots.
func _close_shot(shot: Dictionary, end: String) -> void:
	var band := 0
	while shot["distance"] >= BAND_LIMITS[band]:
		band += 1
	for row: Dictionary in [shot_rows[band], shot_rows[-1]]:
		row["shots"] += 1
		row[end] += 1
		if shot["on_target"]:
			row["on_target"] += 1


## Follows the spell of possession and notes what ends it. A spell starts with
## a team's first touch or kick and ends when the team loses the ball or play
## stops.
func _follow_spell(sim: MatchSim, state: MatchState) -> void:
	var stop := ""
	for event in sim.events:
		var type: StringName = event["type"]
		match type:
			&"pass", &"shot", &"clearance":
				var kick_team := sim.players[event["player"] as int].team
				if state.team >= 0 and kick_team != state.team:
					_end_spell(sim, state)  # played first time by the other team
				if state.team < 0:
					_begin_spell(sim, state, kick_team)
				state.last_action = String(type)
				state.kicker = event["player"]
				if type == &"pass":
					state.spell_passes += 1
			&"tackle", &"slide_tackle":
				state.challenge = "standing tackle" if type == &"tackle" else "slide tackle"
				state.challenge_tick = sim.tick_count
			&"out", &"goal", &"foul":
				stop = String(type)
			&"half_time", &"full_time":
				stop = "whistle"
	if stop != "":
		if stop == "out":
			var after := "off the dribble" if state.last_action == "dribble" else state.last_action
			stop = "out of play: " + ("after a tackle" if state.challenge != "" else after)
		if state.team >= 0 and stop != "whistle":
			_end_spell(sim, state, stop)
		_begin_spell(sim, state, -1)
		return
	if sim.controller < 0:
		return
	var team := sim.players[sim.controller].team
	if state.team >= 0 and team != state.team:
		_end_spell(sim, state)
	if state.team < 0:
		_begin_spell(sim, state, team)
		return
	if sim.tick_count > state.challenge_tick + 5:
		state.challenge = ""
	if sim.controller != state.kicker:
		state.last_action = "dribble"
		state.kicker = -1


## A new spell for `team`. After a stoppage the ball is nobody's: -1.
func _begin_spell(sim: MatchSim, state: MatchState, team: int) -> void:
	state.team = team
	state.spell_start = sim.tick_count
	state.spell_passes = 0
	state.last_action = "dribble"
	state.kicker = -1
	state.challenge = ""


## Ends the spell. Without a `reason` the ball was lost to an opponent: to a
## tackle, or else by what was last done with it.
func _end_spell(sim: MatchSim, state: MatchState, reason := "") -> void:
	if reason == "":
		reason = state.challenge if state.challenge != "" else LOSSES[state.last_action]
	spell_ends[reason] = spell_ends.get(reason, 0) + 1
	spell_ticks.append(sim.tick_count - state.spell_start)
	_add("ticks in spells", sim.tick_count - state.spell_start)
	_add("passes in spells", state.spell_passes)
	state.team = -1


## Stages one penalty with AI taker and AI goalkeeper and says how it ended.
## "wide" is any ball that goes out, off the post too; "other" stays in play.
func _take_penalty(seed_value: int) -> String:
	var sim := MatchSim.new(seed_value)
	var team := seed_value % 2
	sim._start_restart(MatchSim.Restart.PENALTY, team, sim.pitch.penalty_spot(sim.attack_dir[team]))
	var kicked := false
	var end := ""
	for i in 1200:
		sim.tick()
		for event in sim.events:
			var type: StringName = event["type"]
			if type == &"shot":
				kicked = true
			elif type == &"goal":
				end = "scored"
			elif kicked and end == "" and (type == &"catch" or type == &"parry"):
				end = "saved"
			elif kicked and end == "" and type == &"out":
				end = "wide"
		# Two seconds of open play after the kick: nothing will come of it.
		if end != "" or (kicked and sim.phase_time > 2.0 and sim.phase == MatchSim.Phase.IN_PLAY):
			break
	if not kicked:
		return "not taken"
	return end if end != "" else "other"


func _print_results() -> void:
	var kinds: Array[String] = []
	for kind: String in ["shot", "rebound", "penalty", "own goal", "without a shot"]:
		kinds.append("%s %d" % [kind, _n("goal: " + kind)])
	print("\nRESULTS")
	_line("scores", " ".join(scores))
	_line("goals per match", "mean %.2f, median %d, least %d, most %d" % [_per_match(_n("goal")),
			_median(goals_per_match), goals_per_match.min(), goals_per_match.max()])
	_line("draws", "%d, of them goalless %d" % [_n("draw"), goals_per_match.count(0)])
	_line("goals by kind", ", ".join(kinds))


func _print_shots() -> void:
	print("\nSHOTS (penalties left out)")
	_line("shots per match", "%.1f" % _per_match(shot_rows[-1]["shots"]))
	print("%-9s %6s %10s %6s %6s %8s %11s %6s" % ["distance", "shots", "on target", "goal",
			"saved", "blocked", "off target", "other"])
	for i in range(-1, BAND_NAMES.size()):
		var row := shot_rows[i]
		var cells := ["all" if i < 0 else BAND_NAMES[i], row["shots"]]
		for column in SHOT_COLUMNS:
			cells.append(_share(row[column], row["shots"]))
		print("%-9s %6d %9.0f%% %5.0f%% %5.0f%% %7.0f%% %10.0f%% %5.0f%%" % cells)


func _print_possession() -> void:
	var arrived := _n("pass arrived")
	var judged := arrived + _n("pass lost")
	var spells := spell_ticks.size()
	var won := _n("tackle")
	var lost := _n("beaten")
	print("\nPOSSESSION")
	_line("passes per match", "%.1f" % _per_match(_n("pass")))
	_line("passes that arrive", "%.0f%% (%d of %d)" % [_share(arrived, judged), arrived, judged])
	_line("a team keeps the ball", "%.1f s per spell, median %.1f s" % [
			_n("ticks in spells") / 60.0 / maxi(spells, 1), _median(spell_ticks) / 60.0])
	_line("passes per spell", "%.2f" % [float(_n("passes in spells")) / maxi(spells, 1)])
	_line("standing challenges", "%.1f won and %.1f lost per match (%.0f%% won)" % [
			_per_match(won), _per_match(lost), _share(won, won + lost)])
	print("%-30s %9s %6s" % ["a spell ends with", "per match", "share"])
	var reasons := spell_ends.keys()
	reasons.sort_custom(func(a: String, b: String) -> bool:
		return spell_ends[a] > spell_ends[b] or (spell_ends[a] == spell_ends[b] and a < b))
	for reason: String in reasons:
		var count: int = spell_ends[reason]
		print("%-30s %9.1f %5.0f%%" % [reason, _per_match(count), _share(count, spells)])
	print("%-30s %9.1f" % ["all spells", _per_match(spells)])


func _print_discipline() -> void:
	var called_back := _n("advantage called back")
	# A foul is either waved on or whistled, and some are whistled after all.
	var fouls := _n("advantage") + _n("foul") - called_back
	print("\nDISCIPLINE (per match)")
	_line("slide tackles", "%.2f (%.2f win the ball, %.2f bring a man down)" % [
			_per_match(_n("slide")), _per_match(_n("slide_tackle")), _per_match(_n("knock_down"))])
	_line("fouls given", "%.2f" % _per_match(fouls))
	_line("advantage", "%.2f played, %.2f called back" % [_per_match(_n("advantage")),
			_per_match(called_back)])
	_line("yellow cards", "%.2f" % _per_match(_n("yellow card")))
	_line("red cards", "%.2f (%d in all, %d for a second yellow)" % [
			_per_match(_n("red card")), _n("red card"), _n("second yellow")])
	_line("free kicks", "%.2f" % _per_match(_n("free kick")))
	_line("penalties", "%.2f (%d in all, %d scored)" % [_per_match(_n("penalty given")),
			_n("penalty given"), _n("goal: penalty")])


func _print_penalties(count: int) -> void:
	var ends := {"scored": 0, "saved": 0, "wide": 0, "other": 0, "not taken": 0}
	for seed_value in range(1, count + 1):
		ends[_take_penalty(seed_value)] += 1
	var taken: int = count - ends["not taken"]
	print("\nPENALTIES (%d staged, %d taken)" % [count, taken])
	for end: String in ["scored", "saved", "wide", "other"]:
		_line(end, "%4d %4.0f%%" % [ends[end], _share(ends[end], taken)])


func _add(counter: String, amount := 1) -> void:
	totals[counter] = _n(counter) + amount


func _n(counter: String) -> int:
	return totals.get(counter, 0)


func _per_match(count: int) -> float:
	return float(count) / matches


func _share(part: int, whole: int) -> float:
	return 100.0 * part / maxi(whole, 1)


## The middle one of `values`, the upper one of two.
func _median(values: Array) -> int:
	var sorted := values.duplicate()
	sorted.sort()
	@warning_ignore("integer_division")
	return sorted[sorted.size() / 2] if not sorted.is_empty() else 0


func _line(label: String, text: String) -> void:
	print(label.rpad(24) + text)
