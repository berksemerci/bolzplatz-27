# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchEntrance
extends Camera3D
## The teams come in before a match at an empty lot or what has become of it.
## The camera comes over the garages behind the north-west corner, passes the
## kiosk if it stands there, falls in behind the teams and goes out onto the
## pitch with them: through the tunnel under the corner stand, or along the
## trodden path and through the gate as long as there is none. Whoever has seen
## it presses a button.
##
## The players of the simulation wait on their places meanwhile. What is seen
## are `walkers`, which end up exactly there.

## Sent when the first of them step onto the pitch.
signal came_out
## Sent once, behind a closed curtain, when the match can begin.
signal finished

const FIELD := 50.0
## Metres per second on the way in and on the pitch, and how fast one becomes
## the other: getting going, and coming to a stop.
const WALK := 2.5
const JOG := 6.2
const HURRY := 3.4
const BRAKE := 5.0
## Two by two, this far apart: beside and behind each other.
const BESIDE := 0.92
const BEHIND := 1.35
## How far from the end of the way in the first of them are at the start: the
## last of six pairs still have to be on their places in time.
const LEAD := 12.15
## The middle of the way in, and where the pitch begins there.
const GATE := Vector3(-21.8, 0.0, -13.2)
## The ways in: from far away to the gate, through the tunnel or past where it
## will be.
const THROUGH_TUNNEL: Array[Vector3] = [Vector3(-33.0, 0.0, -46.0), Vector3(-32.4, 0.0, -27.0),
	Vector3(-29.0, 0.0, -23.4), Vector3(-23.6, 0.0, -22.8), Vector3(-21.8, 0.0, -20.6),
	Vector3(-21.8, 0.0, -13.2), Vector3(-21.3, 0.0, -11.0)]
const ALONG_PATH: Array[Vector3] = [Vector3(-33.0, 0.0, -46.0), Vector3(-32.6, 0.0, -28.0),
	Vector3(-30.3, 0.0, -22.6), Vector3(-26.0, 0.0, -18.2), Vector3(-22.4, 0.0, -15.6),
	Vector3(-21.8, 0.0, -13.2), Vector3(-21.3, 0.0, -11.0)]
## Where the camera is and what it looks at, second by second.
const TUNNEL_SHOTS: Array[Array] = [
	[0.0, Vector3(-50.0, 13.5, -43.0), Vector3(-14.0, 2.0, -12.0)],
	[1.9, Vector3(-39.5, 7.2, -31.5), Vector3(-17.0, 1.8, -20.0)],
	[3.5, Vector3(-30.6, 2.7, -24.4), Vector3(-17.6, 1.4, -22.4)],
	[5.0, Vector3(-25.0, 2.0, -23.2), Vector3(-20.8, 1.4, -18.6)],
	[6.2, Vector3(-21.8, 1.95, -20.8), Vector3(-21.7, 1.35, -13.0)],
	[8.6, Vector3(-21.75, 1.9, -14.4), Vector3(-18.6, 1.4, -6.0)],
	[10.0, Vector3(-21.3, 2.3, -11.6), Vector3(-6.0, 2.0, -1.0)],
	[13.2, Vector3(-18.4, 3.9, -9.0), Vector3(4.0, 2.4, 1.6)]]
const PATH_SHOTS: Array[Array] = [
	[0.0, Vector3(-50.0, 13.5, -43.0), Vector3(-14.0, 1.0, -10.0)],
	[1.9, Vector3(-40.0, 7.4, -32.0), Vector3(-17.0, 1.0, -12.0)],
	[3.5, Vector3(-33.6, 3.2, -26.2), Vector3(-22.0, 1.2, -14.4)],
	[5.0, Vector3(-29.8, 2.3, -21.8), Vector3(-20.8, 1.2, -12.4)],
	[6.2, Vector3(-26.6, 2.1, -18.6), Vector3(-19.4, 1.2, -9.6)],
	[8.6, Vector3(-22.3, 2.1, -15.0), Vector3(-15.6, 1.2, -5.6)],
	[10.0, Vector3(-21.4, 2.4, -12.2), Vector3(-6.0, 1.4, -1.0)],
	[13.2, Vector3(-18.6, 3.9, -9.4), Vector3(4.0, 1.4, 1.6)]]
## Seconds the curtain takes to close, and to open again.
const CLOSE := 0.22
const OPEN := 0.35
## When the gate opens, and how long it takes.
const GATE_OPENS := 2.6
const GATE_SECONDS := 1.2
const HINT := "Any key or button: to the match"

## One for each player of the simulation, by his id.
var walkers: Array[PlayerSim] = []

var _shots: Array[Array] = []
var _seconds := 0.0
var _closing := -1.0
var _is_out := false
## The way each of them goes, how far along it he is, and how fast.
var _ways: Array[PackedVector3Array] = []
var _gone := PackedFloat32Array()
var _speeds := PackedFloat32Array()
## How far it is to the pitch on that way.
var _to_pitch := PackedFloat32Array()
var _places: Array[PlayerSim] = []
var _curtain := CanvasLayer.new()
var _cloth := ColorRect.new()
var _caption: Label
var _text: Label
var _news: Label


func _init(ground: GroundData, players: Array[PlayerSim]) -> void:
	fov = FIELD
	near = 0.15
	far = 600.0
	_places = players
	var covered := Seating.corner_tiers(ground, Seating.TUNNEL) > 0
	_shots = TUNNEL_SHOTS if covered else PATH_SHOTS
	_send_in(THROUGH_TUNNEL if covered else ALONG_PATH)
	transform = _view(0.0)
	_build_curtain()


## Says which match this is, what is new outside the ground, if anything, and
## what the weather is.
func announce(title: String, teams: String, news := "", weather := "") -> void:
	_caption.text = title if weather == "" else "%s  ·  %s" % [title, weather]
	_text.text = teams
	_news.text = "New behind the stands: %s" % news
	_news.visible = news != ""


func follow(delta: float) -> void:
	_seconds += delta
	for i in walkers.size():
		_walk(i, delta)
	transform = _view(_seconds)
	if not _is_out and range(walkers.size()).any(func(i: int) -> bool:
			return _gone[i] >= _to_pitch[i]):
		_is_out = true
		came_out.emit()
	if _closing < 0.0 and _seconds >= _shots[-1][0] - CLOSE:
		skip()
	if _closing >= 0.0:
		_closing += delta
		_cloth.color.a = minf(_closing / CLOSE, 1.0)
		if _closing >= CLOSE:
			_closing = -INF
			_lift_curtain()
			finished.emit()
	else:
		_cloth.color.a = 1.0 - smoothstep(0.0, OPEN, _seconds)


## Goes straight to the match.
func skip() -> void:
	if _closing < 0.0:
		_closing = 0.0


func is_ending() -> bool:
	return _closing >= 0.0


## How far the gate is open, from 0 to 1.
func gate_open() -> float:
	return smoothstep(0.0, 1.0, (_seconds - GATE_OPENS) / GATE_SECONDS)


## Where the teams are, for those who follow them with their eyes.
func middle() -> Vector3:
	var sum := Vector3.ZERO
	for walker in walkers:
		sum += walker.position
	return sum / walkers.size()


## How long all of it takes.
func length() -> float:
	return _shots[-1][0]


## Puts them on their way: side by side, the home team on the left. Whoever has
## the furthest to go is in front.
func _send_in(way: Array[Vector3]) -> void:
	var order := range(_places.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return _places[a].position.distance_squared_to(GATE) \
				> _places[b].position.distance_squared_to(GATE))
	var pairs := [0, 0]
	walkers.resize(_places.size())
	_ways.resize(_places.size())
	_gone.resize(_places.size())
	_speeds.resize(_places.size())
	_to_pitch.resize(_places.size())
	for i: int in order:
		var goal := _places[i]
		var line := _beside(way, BESIDE * (0.5 if goal.team == 0 else -0.5))
		var to_gate := 0.0
		for k in range(1, line.size() - 1):
			to_gate += line[k].distance_to(line[k - 1])
		line.append(goal.position)
		_ways[i] = rounded(line)
		_to_pitch[i] = to_gate
		_gone[i] = maxf(to_gate - LEAD - BEHIND * pairs[goal.team], 0.0)
		pairs[goal.team] += 1
		_speeds[i] = WALK
		var walker := PlayerSim.new()
		walker.id = i
		walker.team = goal.team
		walker.role = goal.role
		walkers[i] = walker
		_walk(i, 0.0)


## The same way, `aside` metres to the left of it.
static func _beside(way: Array[Vector3], aside: float) -> PackedVector3Array:
	var line := PackedVector3Array()
	for i in way.size():
		var along := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
		line.append(way[i] + Vector3.UP.cross(along) * aside)
	return line


## Nobody turns on the spot: every corner of a way is cut twice.
static func rounded(line: PackedVector3Array) -> PackedVector3Array:
	for pass_ in 2:
		var next := PackedVector3Array([line[0]])
		for i in line.size() - 1:
			next.append(line[i].lerp(line[i + 1], 0.25))
			next.append(line[i].lerp(line[i + 1], 0.75))
		next.append(line[-1])
		line = next
	return line


func _walk(i: int, delta: float) -> void:
	var way := _ways[i]
	var whole := 0.0
	for k in range(1, way.size()):
		whole += way[k].distance_to(way[k - 1])
	var left := whole - _gone[i]
	var wanted := JOG if _gone[i] >= _to_pitch[i] else WALK
	# Slows down so that he comes to a stand on his place.
	wanted = minf(wanted, sqrt(2.0 * BRAKE * maxf(left, 0.0)))
	_speeds[i] = move_toward(_speeds[i], wanted, HURRY * delta) if wanted > _speeds[i] else wanted
	_gone[i] = minf(_gone[i] + _speeds[i] * delta, whole)
	var walker := walkers[i]
	var rest := _gone[i]
	var at := way[-1]
	var along := _places[i].heading
	for k in range(1, way.size()):
		var piece := way[k].distance_to(way[k - 1])
		if rest < piece:
			at = way[k - 1].lerp(way[k], rest / piece)
			along = (way[k] - way[k - 1]) / piece
			break
		rest -= piece
	if left < 0.6:
		along = _places[i].heading
	walker.position = at
	walker.velocity = along * _speeds[i] if left > 0.02 else Vector3.ZERO
	if delta <= 0.0 or walker.heading.dot(along) < -0.99:
		walker.heading = along
	else:
		walker.heading = walker.heading.slerp(along, 1.0 - exp(-7.0 * delta)).normalized()


## Where the camera is after so many seconds: along a smooth line through the
## shots.
func _view(seconds: float) -> Transform3D:
	var k := 0
	while k < _shots.size() - 2 and seconds >= _shots[k + 1][0]:
		k += 1
	var before: Array = _shots[maxi(k - 1, 0)]
	var from: Array = _shots[k]
	var to: Array = _shots[k + 1]
	var after: Array = _shots[mini(k + 2, _shots.size() - 1)]
	var span: float = to[0] - from[0]
	var way := clampf((seconds - from[0]) / span, 0.0, 1.0)
	var points: Array[Vector3] = []
	for part in [1, 2]:
		points.append((from[part] as Vector3).cubic_interpolate_in_time(to[part], before[part],
				after[part], way, span, before[0] - from[0], after[0] - from[0]))
	return Transform3D(Basis.looking_at(points[1] - points[0], Vector3.UP), points[0])


func _build_curtain() -> void:
	_curtain.layer = 5
	add_child(_curtain)
	var card := PanelContainer.new()
	card.theme = UiTheme.theme()
	card.theme_type_variation = UiTheme.CARD
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.add_child(card)
	card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	card.offset_left = 28.0
	card.offset_bottom = -28.0
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var lines := Ui.column(2)
	card.add_child(lines)
	_caption = Ui.label("", UiTheme.CAPTION)
	lines.add_child(_caption)
	_text = Ui.label("", UiTheme.HEADING)
	lines.add_child(_text)
	_news = Ui.label("", UiTheme.SMALL)
	_news.visible = false
	lines.add_child(_news)
	lines.add_child(Ui.label(HINT, UiTheme.SMALL))
	_cloth.color = Color.BLACK
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.add_child(_cloth)


## Leaves the curtain behind for whatever comes next to be seen through it.
func _lift_curtain() -> void:
	if not is_inside_tree():
		return
	var layer := CanvasLayer.new()
	layer.layer = _curtain.layer
	var cloth := _cloth.duplicate() as ColorRect
	layer.add_child(cloth)
	get_parent().add_child(layer)
	var fade := layer.create_tween()
	fade.tween_property(cloth, ^"color:a", 0.0, OPEN)
	fade.tween_callback(layer.queue_free)
