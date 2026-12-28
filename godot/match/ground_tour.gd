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

## Where the camera stands for each HomeGround.Part and what it looks at.
const VIEWS: Array[Array] = [
	[Vector3(13.6, 2.3, 4.2), Vector3(20.6, 0.9, -0.3)],
	[Vector3(8.0, 5.2, 10.5), Vector3(13.8, 0.0, 0.4)],
	[Vector3(9.4, 4.0, 1.6), Vector3(16.4, 0.0, -6.6)],
	[Vector3(12.0, 2.6, -6.6), Vector3(20.0, 0.3, -13.4)],
	[Vector3(4.0, 3.4, 0.0), Vector3(16.0, 1.7, -13.0)],
	[Vector3(10.5, 3.2, -4.6), Vector3(17.4, 0.4, -14.0)],
	[Vector3(9.0, 5.0, 5.0), Vector3(-1.6, 2.6, -16.4)],
	[Vector3(6.0, 4.4, 7.4), Vector3(26.4, 2.4, -0.6)],
	[Vector3(-9.0, 5.0, -5.0), Vector3(1.6, 2.6, 16.4)],
	[Vector3(-6.0, 4.4, 7.4), Vector3(-26.4, 2.4, -0.6)]]
## The same for what a good reputation brings.
const KIOSK_VIEW: Array[Vector3] = [Vector3(-11.6, 2.8, -8.0), Vector3(-18.6, 1.2, -17.4)]
const ADVERTS_VIEW: Array[Vector3] = [Vector3(5.0, 2.6, -2.6), Vector3(-4.0, 0.4, -12.9)]

const FIELD := 48.0
## Seconds at each stop, seconds from one to the next, and how far the
## camera moves sideways while it stands.
const STOP := 2.4
const WALK := 0.9
const DRIFT := 0.7
## No more stops than this, the dearest ones: nobody wants to wait long.
const MOST_STOPS := 3

## Sent when another stop is reached, with what is new there.
signal stopped(text: String)
## Sent once, when the tour is over or was cut short.
signal finished

## What is shown: each with "eye", "centre" and "text".
var stops: Array[Dictionary] = []

var _at := 0
var _seconds := 0.0
var _ending := false
var _from := Transform3D.IDENTITY
var _from_field := FIELD


func _init(news: Array[Dictionary] = []) -> void:
	fov = FIELD
	near = 0.3
	far = 600.0
	stops = news.slice(0, MOST_STOPS)
	if not stops.is_empty():
		transform = _view(0, 0.0)


## A stop at a part of the ground.
static func stop(eye: Vector3, centre: Vector3, text: String) -> Dictionary:
	return {"eye": eye, "centre": centre, "text": text}


func start() -> void:
	make_current()
	stopped.emit(stops[0]["text"])


## Moves the camera on. `home` is where the camera of the match stands, and
## `home_field` its angle of view.
func follow(delta: float, home: Transform3D, home_field: float) -> void:
	_seconds += delta
	if _ending:
		var way := smoothstep(0.0, 1.0, _seconds / WALK)
		transform = _from.interpolate_with(home, way)
		fov = lerpf(_from_field, home_field, way)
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
		_at += 1
		_seconds = 0.0
		stopped.emit(stops[_at]["text"])


## Goes straight to the match.
func skip() -> void:
	if _ending:
		return
	_ending = true
	_seconds = 0.0
	_from = transform
	_from_field = fov


func is_ending() -> bool:
	return _ending


## Where the camera is at a stop after so many seconds.
func _view(index: int, seconds: float) -> Transform3D:
	var eye: Vector3 = stops[index]["eye"]
	var centre: Vector3 = stops[index]["centre"]
	var aside := (centre - eye).cross(Vector3.UP).normalized()
	eye += aside * DRIFT * (seconds / STOP - 0.5)
	return Transform3D(Basis.looking_at(centre - eye, Vector3.UP), eye)
