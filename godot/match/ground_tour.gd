# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundTour
extends Camera3D
## A short walk of the camera past what is new at the ground, before the
## first match that is played on it. It stops at each part for a moment, moves
## a little while it looks, and then goes over to the camera of the match.
## Whoever has seen enough presses a button.
##
## It also knows from where every part is looked at best, for the picture on
## the sheet of the career where the ground is built.

## Where the camera stands for each HomeGround.Part and what it looks at, see
## `view`.
const VIEWS: Array[Array] = [
	[Vector3(13.6, 2.3, 4.2), Vector3(20.6, 0.9, -0.3)],
	[Vector3(8.0, 5.2, 10.5), Vector3(13.8, 0.0, 0.4)],
	[Vector3(9.4, 4.0, 1.6), Vector3(16.4, 0.0, -6.6)],
	[Vector3(12.0, 2.6, -6.6), Vector3(20.0, 0.3, -13.4)],
	[Vector3(4.0, 3.4, 0.0), Vector3(16.0, 1.7, -13.0)],
	BENCH_VIEWS[0],
	[Vector3(9.0, 5.0, 5.0), Vector3(-1.6, 2.6, -16.4)],
	[Vector3(6.0, 4.4, 7.4), Vector3(26.4, 2.4, -0.6)],
	[Vector3(-9.0, 5.0, -5.0), Vector3(1.6, 2.6, 16.4)],
	[Vector3(-6.0, 4.4, 7.4), Vector3(-26.4, 2.4, -0.6)],
	[Vector3(7.0, 4.6, 1.5), Vector3(24.4, 2.6, -14.6)],
	[Vector3(7.0, 4.6, -1.5), Vector3(24.4, 2.6, 14.6)],
	[Vector3(-7.0, 4.6, -1.5), Vector3(-24.4, 2.6, 14.6)],
	[Vector3(-7.0, 4.6, 1.5), Vector3(-24.4, 2.6, -14.6)],
	LIGHT_VIEWS[0],
	[Vector3(6.6, 2.6, -1.0), Vector3(11.4, 2.9, -16.0)]]
## The mast that each step of the floodlights brings, and the pitch it lights;
## at last all four have new lamps.
const LIGHT_VIEWS: Array[Array] = [
	[Vector3(-2.0, 4.2, 9.0), Vector3(15.0, 2.6, -9.0)],
	[Vector3(2.0, 4.2, -9.0), Vector3(-15.0, 2.6, 9.0)],
	[Vector3(2.0, 4.2, 9.0), Vector3(-15.0, 2.6, -9.0)],
	[Vector3(-2.0, 4.2, -9.0), Vector3(15.0, 2.6, 9.0)],
	[Vector3(-5.0, 4.2, 9.5), Vector3(14.0, 3.2, -9.0)],
	[Vector3(-9.0, 4.2, 10.0), Vector3(12.0, 4.2, -9.0)]]
## The benches stand somewhere else at every step: first on the far side,
## then on the near one, then in the corners.
const BENCH_VIEWS: Array[Array] = [
	[Vector3(-4.6, 5.6, -5.0), Vector3(1.2, 0.0, -14.2)],
	[Vector3(-4.6, 5.6, 5.0), Vector3(1.2, 0.0, 14.2)],
	[Vector3(14.0, 6.0, -5.5), Vector3(20.0, 0.0, -13.8)]]
## The same for what a good reputation brings.
const KIOSK_VIEW: Array[Vector3] = [Vector3(-11.6, 2.8, -8.0), Vector3(-18.6, 1.2, -17.4)]
## From where one sees what shape the corners have: from above.
const SHAPE_VIEW: Array[Vector3] = [Vector3(5.0, 17.0, 9.0), Vector3(21.5, 1.0, -12.0)]
const ADVERTS_VIEW: Array[Vector3] = [Vector3(5.0, 2.6, -2.6), Vector3(-4.0, 0.4, -12.9)]

const FIELD := 48.0
## Seconds at each stop, seconds from one to the next, and how far the
## camera moves sideways while it stands.
const STOP := 2.4
const WALK := 0.9
const DRIFT := 0.7
## No more stops than this, the dearest ones: nobody wants to wait long.
const MOST_STOPS := 3
const CAPTION := "New at your ground"
## The south stand is in the way of the camera of the match from here on.
const UNDER_THE_DECK := 11.0
const HINT := "Any key or button: to the match"

## Sent when another stop is reached.
signal stopped(index: int)
## Sent once, when the camera on its way to that of the match has turned its
## back on the south stand and comes to it.
signal under_the_deck
## Sent once, when the tour is over or was cut short.
signal finished

## What is shown: each with "eye", "centre" and "text".
var stops: Array[Dictionary] = []

var _at := 0
var _seconds := 0.0
var _ending := false
var _is_under := false
var _from := Transform3D.IDENTITY
var _from_field := FIELD
## The card in the corner that says what is new, clear of what is looked at.
var _caption := CanvasLayer.new()
var _text: Label


func _init(news: Array[Dictionary] = []) -> void:
	fov = FIELD
	near = 0.3
	far = 600.0
	stops = news.slice(0, MOST_STOPS)
	if not stops.is_empty():
		transform = _view(0, 0.0)
	_build_caption()


## A stop at a part of the ground.
static func stop(eye: Vector3, centre: Vector3, text: String) -> Dictionary:
	return {"eye": eye, "centre": centre, "text": text}


## Where the camera stands for a part that has been built up to `step`, and
## what it looks at.
static func view(part: int, step: int) -> Array:
	if part == HomeGround.Part.BENCHES:
		return BENCH_VIEWS[clampi(step, 1, BENCH_VIEWS.size()) - 1]
	if part == HomeGround.Part.FLOODLIGHTS:
		return LIGHT_VIEWS[clampi(step, 1, LIGHT_VIEWS.size()) - 1]
	return VIEWS[part]


func start() -> void:
	make_current()
	_arrive(0)


## Moves the camera on. `home` is where the camera of the match stands, and
## `home_field` its angle of view.
func follow(delta: float, home: Transform3D, home_field: float) -> void:
	_seconds += delta
	if _ending:
		var way := smoothstep(0.0, 1.0, _seconds / WALK)
		transform = _from.interpolate_with(home, way)
		fov = lerpf(_from_field, home_field, way)
		if not _is_under and position.z > UNDER_THE_DECK and basis.z.z > 0.0:
			_is_under = true
			under_the_deck.emit()
		if _seconds >= WALK:
			finished.emit()
		return
	if _seconds < STOP:
		transform = _view(_at, _seconds)
		return
	if _at == stops.size() - 1:
		skip()
		return
	var walked := _seconds - STOP
	transform = _view(_at, STOP).interpolate_with(_view(_at + 1, 0.0),
			smoothstep(0.0, 1.0, walked / WALK))
	if walked >= WALK:
		_seconds = 0.0
		_arrive(_at + 1)


## Goes straight to the match.
func skip() -> void:
	if _ending:
		return
	_ending = true
	_caption.visible = false
	_seconds = 0.0
	_from = transform
	_from_field = fov


func is_ending() -> bool:
	return _ending


## What the card says right now.
func text() -> String:
	return _text.text if _caption.visible else ""


func _arrive(index: int) -> void:
	_at = index
	_text.text = stops[index]["text"]
	stopped.emit(index)


func _build_caption() -> void:
	add_child(_caption)
	var card := PanelContainer.new()
	card.theme = UiTheme.theme()
	card.theme_type_variation = UiTheme.CARD
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_child(card)
	card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	card.offset_left = 28.0
	card.offset_bottom = -28.0
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var lines := Ui.column(2)
	card.add_child(lines)
	lines.add_child(Ui.label(Ui.caps(CAPTION), UiTheme.CAPTION))
	_text = Ui.label("", UiTheme.HEADING)
	lines.add_child(_text)
	lines.add_child(Ui.label(HINT, UiTheme.SMALL))


## Where the camera is at a stop after so many seconds.
func _view(index: int, seconds: float) -> Transform3D:
	var eye: Vector3 = stops[index]["eye"]
	var centre: Vector3 = stops[index]["centre"]
	var aside := (centre - eye).cross(Vector3.UP).normalized()
	eye += aside * DRIFT * (seconds / STOP - 0.5)
	return Transform3D(Basis.looking_at(centre - eye, Vector3.UP), eye)
