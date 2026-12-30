# SPDX-License-Identifier: GPL-2.0-or-later
class_name RefereeView
extends Node3D
## The referee, as he is seen. He decides nothing: the simulation has done
## that already, and he shows it. He follows the ball along the far touchline,
## out of everybody's way, and comes onto the pitch to whoever is to see a
## card.

const LOOK := 11 + 27 * PlayerLook.COUNT
const AGE := 33.0
const KITS: Array[Color] = [Color(0.07, 0.07, 0.08), Color(0.93, 0.8, 0.08),
	Color(0.35, 0.68, 0.86), Color(0.86, 0.36, 0.1)]
const SHORTS := Color(0.06, 0.06, 0.07)
const YELLOW := Color(1.0, 0.82, 0.02)
const RED := Color(0.88, 0.03, 0.04)
const CARD_SIZE := Vector3(0.085, 0.12, 0.004)
## How far from the touchline he runs, and how far he steps back when the ball
## is near it.
const BESIDE := 1.3
const STEP_BACK := 0.9
## He does not run for every metre the ball moves.
const LETS_IT_GO := 1.8
const THERE := 0.4
## How near he goes to somebody who gets a card, and how long he takes to get
## there at the most.
const FACE_TO_FACE := 1.9
const LATEST_CARD := 1.5
## The card is out of his pocket at this time of the movement, and gone again
## at that.
const CARD_OUT := 0.36
const CARD_AWAY := 2.6

var walker := PlayerSim.new()

var _view: PlayerView
var _card: MeshInstance3D
var _paint := StandardMaterial3D.new()
var _runs := false
## What he is going to show, one after the other: the `move`, the seconds to
## `wait` before it, the direction it goes in (`way`) and whether it is a
## `card`, and a `red` one.
var _plan: Array[Dictionary] = []
var _since := 0.0
## The player he goes to, and where he looks while he shows something.
var _goes_to := Vector3.ZERO
var _goes := false
var _faces := Vector3.ZERO


## `shirts` are the colours he must not be mistaken for.
func build(shirts: Array[Color], pitch: Pitch) -> void:
	var best := KITS[0]
	var best_distance := -1.0
	for kit in KITS:
		var nearest := INF
		for shirt in shirts:
			nearest = minf(nearest, TeamData.colour_distance(kit, shirt))
		# Black, if that will do.
		if kit == KITS[0]:
			nearest *= 1.25
		if nearest > best_distance:
			best_distance = nearest
			best = kit
	_view = PlayerView.new()
	_view.setup(best, SHORTS, LOOK, 0, false, SHORTS, AGE)
	add_child(_view)
	var box := BoxMesh.new()
	box.size = CARD_SIZE
	_card = MeshInstance3D.new()
	_card.mesh = box
	_paint.roughness = 0.5
	_card.material_override = _paint
	_card.visible = false
	add_child(_card)
	walker.position = _place_for(Vector3.ZERO, pitch)
	walker.heading = Vector3(0.0, 0.0, 1.0)


func handle_event(event: Dictionary, sim: MatchSim) -> void:
	match event["type"]:
		&"foul":
			_plan = [{"move": &"WHISTLE", "wait": 0.0}]
			_goes = false
			_since = 0.0
			var way := Vector3(sim.attack_dir[1 - event["team"]], 0.0, 0.0)
			_plan.append({"move": &"POINT", "wait": 0.8, "way": way})
		&"card":
			_goes_to = event["place"]
			_goes = true
			var shown: Array[Dictionary] = []
			if event["second_yellow"]:
				shown.append({"move": &"SHOW_CARD", "wait": 0.5, "card": true, "red": false})
				shown.append({"move": &"SHOW_CARD", "wait": 1.7, "card": true, "red": true})
			else:
				shown.append({"move": &"SHOW_CARD", "wait": 0.5, "card": true,
						"red": event["red"]})
			for i in shown.size():
				_plan.insert(mini(1 + i, _plan.size()), shown[i])
			if _plan[-1]["move"] == &"POINT":
				_plan[-1]["wait"] = 2.4
		&"advantage", &"no_foul":
			_plan = [{"move": &"PLAY_ON", "wait": 0.0}]
			_goes = false
		&"goal":
			_plan = [{"move": &"WHISTLE", "wait": 0.0}, {"move": &"POINT", "wait": 0.8,
					"way": Vector3(-walker.position.x, 0.0, -walker.position.z)}]
			_goes = false
		&"half_time", &"full_time", &"extra_time", &"shootout":
			_plan = [{"move": &"WHISTLE", "wait": 0.0}]
			_goes = false


## True while he has a card to show or shows one.
func is_busy() -> bool:
	return not _plan.is_empty() or _view.playing() != &""


func update(sim: MatchSim, ball: Vector3, delta: float) -> void:
	_follow_plan(delta)
	var target := _place_for(ball, sim.pitch)
	if sim.phase == MatchSim.Phase.RESTART and sim.restart_type == MatchSim.Restart.PENALTY:
		var side := signf(sim.restart_spot.x)
		target = Vector3(side * (sim.pitch.half_length - 2.5), 0.0,
				-(sim.pitch.penalty_area_half_width + 1.5))
	if _goes:
		var from := walker.position - _goes_to
		from.y = 0.0
		target = _goes_to + from.normalized() * minf(FACE_TO_FACE, from.length())
	_run_to(target, ball, delta)
	for p in sim.players:
		var apart := walker.position - p.position
		apart.y = 0.0
		if apart.length() < 0.7 and apart.length() > 0.01 and not p.sent_off:
			walker.position += apart.normalized() * (0.7 - apart.length()) * minf(delta * 8.0, 1.0)
	_view.watch(ball if not _goes else _goes_to + Vector3(0.0, 1.6, 0.0))
	_view.show_player(walker.position, walker.heading, walker, delta)
	_show_card()


## Where he watches from: level with the ball, on the far touchline.
func _place_for(ball: Vector3, pitch: Pitch) -> Vector3:
	var limit := pitch.half_length - 1.5
	var x := clampf(ball.x * 0.92, -limit, limit)
	var near := smoothstep(-pitch.half_width + 4.0, -pitch.half_width, ball.z)
	return Vector3(x - signf(ball.x) * near * 2.0, 0.0,
			-(pitch.half_width + BESIDE + STEP_BACK * near))


func _run_to(target: Vector3, ball: Vector3, delta: float) -> void:
	var to := target - walker.position
	to.y = 0.0
	var distance := to.length()
	if distance > (THERE if _goes else LETS_IT_GO):
		_runs = true
	elif distance < THERE:
		_runs = false
	var command := PlayerCommand.new()
	var shows := _view.playing() in [&"SHOW_CARD", &"POINT"]
	if _runs and not shows:
		command.move = to / distance * clampf(distance / 1.5, 0.3, 1.0)
		command.sprint = distance > 6.0 or _goes
	if shows and _faces != Vector3.ZERO:
		command.aim = _faces
	elif not _runs:
		command.aim = ((_goes_to if _goes else ball) - walker.position).normalized()
	walker.command = command
	walker.stamina = 1.0
	walker.step(delta)


func _follow_plan(delta: float) -> void:
	_since += delta
	if _plan.is_empty():
		if _view.playing() == &"":
			_goes = false
		return
	var next := _plan[0]
	if _since < next["wait"]:
		return
	var card: bool = next.get("card", false)
	if card and _flat(_goes_to - walker.position).length() > FACE_TO_FACE + 0.6 \
			and _since < LATEST_CARD:
		return
	_plan.pop_front()
	_since = 0.0
	_faces = next.get("way", Vector3.ZERO)
	if card:
		_faces = _flat(_goes_to - walker.position).normalized()
		_paint.albedo_color = RED if next["red"] else YELLOW
	else:
		_goes = _goes and not _plan.is_empty()
	_view.play(next["move"], 1)


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)


## The card is in his right hand, its flat side to whoever he shows it to.
func _show_card() -> void:
	var time := _view.play_time()
	_card.visible = _view.playing() == &"SHOW_CARD" and time > CARD_OUT and time < CARD_AWAY
	if _card.visible:
		var hand := _view.hand_transform(1)
		_card.transform = hand * Transform3D(Basis.IDENTITY, Vector3(-0.01, -0.13, -0.03))
