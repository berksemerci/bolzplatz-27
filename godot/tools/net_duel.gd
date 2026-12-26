# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Network duel: plays a short match of two machines for real, with two
## copies of the game on this machine that talk to each other over
## 127.0.0.1, and says whether both ended with the same match.
##
## Run it from the godot folder:
##
##   godot --headless --path . --script res://tools/net_duel.gd -- [options]
##
## The copy started this way hosts the match and starts a second copy that
## joins it. Both go the way a person goes: over the screen on which the
## match is agreed, into the scene of the match, and on to the result. In
## each of them a script holds down the keys of the first player: it runs
## after the ball, makes for the goal with it and shoots, passes and wanders
## off now and then, another way in each copy, and one of them pauses the
## match once. When the match is over, each says its score, the ticks it
## played and the checksum of its match. The host prints both lines and ends
## with 0 if they say the same, with 1 if they do not or if the match did not
## get to its end.
##
##   --port=N      the port to play on; 27271 if left out
##   --seconds=S   seconds per half; 15 if left out
##   --lag=F       hold every packet back for F frames each way, to see what
##                 a slower line does; 0 if left out
##   --match=N     the seed of the match; 1 if left out
##   --winner      somebody has to win: a match that is level goes on into
##                 extra time and penalties
##
## It takes two processes, a free port and about a minute, so it is not one
## of the tests.

const ADDRESS := "127.0.0.1"
const KEYS: Array[String] = ["left", "right", "up", "down", "sprint", "pass", "shoot", "switch"]
## Frames to wait for the other copy, for the match to start, and after the
## match for what follows it.
const PATIENCE := 1200
## The frame of the match in which the copy that joined pauses, and for how
## many frames.
const PAUSE_AT := 240
const PAUSE_FRAMES := 90

var _joining := false
var _port := 27271
var _seconds := 15.0
var _lag := 0
var _match_seed := 1
var _needs_winner := false
var _keys := RandomNumberGenerator.new()
## The copy that joins, as OS.execute_with_pipe gives it; empty in that copy.
var _child := {}
var _child_text := ""
## The line of figures this copy printed at the end of its match.
var _own_line := ""
## Frames each key is still held down.
var _held := {}
var _stick_frames := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	for argument in OS.get_cmdline_user_args():
		if argument == "--join":
			_joining = true
		elif argument.begins_with("--port="):
			_port = argument.trim_prefix("--port=").to_int()
		elif argument.begins_with("--seconds="):
			_seconds = argument.trim_prefix("--seconds=").to_float()
		elif argument.begins_with("--lag="):
			_lag = argument.trim_prefix("--lag=").to_int()
		elif argument.begins_with("--match="):
			_match_seed = argument.trim_prefix("--match=").to_int()
		elif argument == "--winner":
			_needs_winner = true
	_keys.seed = 2 if _joining else 1
	var failure := await _play()
	if failure != "":
		print("DUEL %s failed: %s" % [_role(), failure])
	if _joining:
		quit(0 if failure == "" else 1)
		return
	var same := await _compare()
	quit(0 if failure == "" and same else 1)


func _role() -> String:
	return "join" if _joining else "host"


## Goes from the connection to the result. Returns what went wrong, or "".
func _play() -> String:
	var way: NetTransport = EnetTransport.join(ADDRESS, _port) if _joining \
			else EnetTransport.host(_port, ADDRESS)
	if way.state() == NetTransport.State.CLOSED:
		return "the port %d could not be opened" % _port
	if _lag > 0:
		var slow := LaggyTransport.new(way, 3 if _joining else 4)
		slow.delay = _lag
		way = slow
	var session := NetSession.new(way, not _joining)
	var lobby := NetLobbyScreen.new()
	lobby.session = session
	lobby.address = ADDRESS
	lobby.port = _port
	root.add_child(lobby)
	current_scene = lobby
	if not _joining:
		var offer := lobby.make_offer()
		offer.half_seconds = _seconds
		offer.seed_value = _match_seed
		offer.needs_winner = _needs_winner
		if not session.propose(offer):
			return "the match could not be proposed: %s" % offer.problem()
		_start_other_copy()
	var frames := 0
	while not lobby.started:
		await physics_frame
		_hear_other_copy()
		frames += 1
		if session.state == NetSession.State.OVER:
			return "no match was agreed: %s" % NetSession.text(session.end)
		if frames > PATIENCE:
			return "no match was agreed in %d frames" % PATIENCE
		if session.is_connected_to_other() and session.offer != null and not session.ready \
				and session.offer.half_seconds == _seconds:
			lobby.toggle_ready()
	var scene: NetMatchScene = null
	frames = 0
	while scene == null or scene.sim == null:
		await physics_frame
		_hear_other_copy()
		scene = current_scene as NetMatchScene
		frames += 1
		if frames > PATIENCE:
			return "the scene of the match did not come up"
	var sim := scene.sim
	var ping := session.rtt_frames()
	var started := Time.get_ticks_msec()
	var limit := int((_seconds * 2.0 + 60.0) * 60.0 * (6.0 if sim.needs_winner else 2.0))
	frames = 0
	while sim.phase != MatchSim.Phase.FULL_TIME:
		await physics_frame
		_hear_other_copy()
		frames += 1
		_press(frames, scene)
		if session.state == NetSession.State.OVER:
			_let_go()
			return "the match stopped after %d ticks: %s" % [sim.tick_count,
					NetSession.text(session.end)]
		if frames > limit:
			_let_go()
			return "the match was not over after %d frames (%d ticks)" % [frames,
					sim.tick_count]
	_let_go()
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	frames = 0
	while not scene.can_hand_over():
		await physics_frame
		_hear_other_copy()
		frames += 1
		if frames > PATIENCE:
			return "the match could not be left for its result"
	var sum := NetChecksum.of(sim)
	var line := "DUEL %s score=%d:%d ticks=%d sum=%08x%08x ping=%d delay=%d waited=%d of=%d" % [
			_role(), sim.score[0], sim.score[1], sim.tick_count, (sum >> 32) & 0xFFFFFFFF,
			sum & 0xFFFFFFFF, ping, session.delay, session.stalled_frames, session.play_frames]
	if sim.shootout:
		line += " penalties=%d:%d" % [sim.shootout_score[0], sim.shootout_score[1]]
	line += " seconds=%.1f dropped=%d" % [seconds, session.garbage]
	_tap(&"ui_accept")
	var result: ResultScreen = null
	frames = 0
	while result == null:
		await physics_frame
		_hear_other_copy()
		result = current_scene as ResultScreen
		frames += 1
		if frames > PATIENCE:
			return "the result did not come up"
	_own_line = "%s result=%s" % [line, result.score_text.replace(" ", "")]
	print(_own_line)
	return ""


## Holds down keys as somebody who plays might: towards the ball, with it
## towards the goal and a shot from close by, now and then somewhere else, a
## pass, a sprint or another player. The copy that joined also pauses the
## match once.
func _press(frame: int, scene: NetMatchScene) -> void:
	for key: String in _held.keys():
		_held[key] -= 1
		if _held[key] <= 0:
			Input.action_release("p1_" + key)
			_held.erase(key)
	_stick_frames -= 1
	if _stick_frames <= 0:
		_stick_frames = _keys.randi_range(6, 24)
		for key: String in ["left", "right", "up", "down"]:
			Input.action_release("p1_" + key)
		var way := _way(scene)
		if way.x > 0.3:
			Input.action_press(&"p1_right")
		elif way.x < -0.3:
			Input.action_press(&"p1_left")
		if way.y > 0.3:
			Input.action_press(&"p1_down")
		elif way.y < -0.3:
			Input.action_press(&"p1_up")
	if _keys.randf() < 0.03:
		var key: String = ["pass", "pass", "shoot", "sprint", "sprint", "switch"][
				_keys.randi_range(0, 5)]
		if not _held.has(key):
			_held[key] = _keys.randi_range(4, 70 if key == "sprint" else 36)
			Input.action_press("p1_" + key)
	if _joining and (frame == PAUSE_AT or frame == PAUSE_AT + PAUSE_FRAMES):
		_tap(Ui.PAUSE_ACTION)


## Where the person at this copy wants to go, as a direction of the stick,
## and a shot if the goal is near.
func _way(scene: NetMatchScene) -> Vector2:
	var sim := scene.sim
	var angle := _keys.randf() * TAU
	var wander := Vector2(cos(angle), sin(angle))
	for input in scene.play.people:
		var id := sim.person_player(input.team, input.seat)
		if not scene.play.is_here(input) or id < 0 or _keys.randf() < 0.15:
			continue
		var from := sim.players[id].position
		var to := sim.ball.position
		if sim.controller == id:
			to = Vector3(-sim.own_goal_x(input.team), 0.0, 0.0)
			if from.distance_to(to) < 13.0 and not _held.has("shoot"):
				_held["shoot"] = _keys.randi_range(12, 34)
				Input.action_press(&"p1_shoot")
		return Vector2(to.x - from.x, to.z - from.z).normalized()
	return wander


func _let_go() -> void:
	for key in KEYS:
		Input.action_release("p1_" + key)
	_held.clear()


## Presses a key of the interface and lets it go again.
func _tap(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


func _start_other_copy() -> void:
	_child = OS.execute_with_pipe(OS.get_executable_path(), PackedStringArray([
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://tools/net_duel.gd", "--", "--join", "--port=%d" % _port,
		"--seconds=%s" % _seconds, "--lag=%d" % _lag]), false)


## Reads what the other copy has printed so far. It has to be read all the
## while: a copy nobody listens to stops at its next line.
func _hear_other_copy() -> void:
	for pipe: String in ["stdio", "stderr"]:
		var file: FileAccess = _child.get(pipe)
		if file == null:
			continue
		var heard := file.get_buffer(8192)
		if not heard.is_empty() and NetOffer.is_text(heard):
			_child_text += heard.get_string_from_utf8()


## Waits for the copy that joined, prints what the two said and whether it
## is the same.
func _compare() -> bool:
	var frames := 0
	while not _child.is_empty() and OS.is_process_running(_child["pid"]) and frames < PATIENCE:
		await physics_frame
		_hear_other_copy()
		frames += 1
	_hear_other_copy()
	if not _child.is_empty() and OS.is_process_running(_child["pid"]):
		OS.kill(_child["pid"])
		print("DUEL the copy that joined did not end and was stopped")
	var theirs := ""
	for line in _child_text.split("\n"):
		var text := line.strip_edges()
		if text.begins_with("DUEL join"):
			theirs = text
			print(text)
		elif text.contains("ERROR") or text.contains("SCRIPT"):
			print("  join> ", text)
	var mine := _figures(_own_line)
	var same := mine != "" and mine == _figures(theirs)
	print("DUEL the two ends played %s" % ("the same match" if same
			else "DIFFERENT matches, or one of them did not finish"))
	return same


## The part of a line of figures that has to be the same at both ends.
func _figures(line: String) -> String:
	var parts := PackedStringArray()
	for word in line.split(" "):
		for key: String in ["score=", "ticks=", "sum=", "delay=", "result="]:
			if word.begins_with(key):
				parts.append(word)
	return " ".join(parts) if parts.size() == 5 else ""
