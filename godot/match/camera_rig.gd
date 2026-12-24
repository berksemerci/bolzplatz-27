# SPDX-License-Identifier: GPL-2.0-or-later
class_name CameraRig
extends Camera3D
## Television-style camera on the near touchline that follows the ball.

const HEIGHT := 11.0
const DISTANCE := 11.0
const FOLLOW_SPEED := 3.0

var _focus := Vector3.ZERO


func _init() -> void:
	fov = 42.0
	near = 0.5
	far = 200.0


## Jumps to the ball without smoothing.
func snap_to(ball_position: Vector3, pitch: Pitch) -> void:
	_focus = _wanted_focus(ball_position, pitch)
	_place(pitch)


func follow(ball_position: Vector3, pitch: Pitch, delta: float) -> void:
	var wanted := _wanted_focus(ball_position, pitch)
	_focus = _focus.lerp(wanted, 1.0 - exp(-FOLLOW_SPEED * delta))
	_place(pitch)


func _wanted_focus(ball_position: Vector3, pitch: Pitch) -> Vector3:
	var limit_x := pitch.half_length - 8.0
	return Vector3(clampf(ball_position.x, -limit_x, limit_x), 0.0, ball_position.z * 0.35)


func _place(pitch: Pitch) -> void:
	position = Vector3(_focus.x, HEIGHT, pitch.half_width + DISTANCE + _focus.z * 0.5)
	look_at(Vector3(_focus.x, 0.0, _focus.z), Vector3.UP)
