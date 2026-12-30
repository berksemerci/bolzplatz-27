# SPDX-License-Identifier: GPL-2.0-or-later
class_name CameraRig
extends Camera3D
## Television-style camera on the near touchline. It follows the ball without
## jerks, looks a little ahead of where the ball is going, and draws back
## when the ball is fast or high, so that the play around it stays in view.
## As with a long lens, what is far behind the pitch and what is close to the
## camera is a little out of focus.

const HEIGHT := 7.6
const DISTANCE := 10.5
## The far touchline is still sharp; the blur grows from this many metres
## behind it over so many more.
const FAR_BLUR_START := 7.0
const FAR_BLUR_GROWS := 34.0
const BLUR := 0.035
## Seconds the camera takes to catch up with the ball.
const FOLLOW_SECONDS := 0.5
## How far ahead of the ball it looks: seconds of the ball's flight, and the
## most metres.
const LEAD_SECONDS := 0.45
const MAX_LEAD := 3.5
## The camera never looks further than this beyond the middle of a half.
const END_MARGIN := 8.0
## Share of the ball's distance from the middle of the pitch it follows
## across the pitch.
const DEPTH_SHARE := 0.38
## How much further away it goes for a metre of height and for a metre per
## second of speed, and the most it does.
const DRAW_BACK_PER_METRE := 0.035
const DRAW_BACK_PER_SPEED := 0.005
const MAX_DRAW_BACK := 0.2

## The angle of the lens in play, and when it closes in on somebody.
const FIELD := 36.0
const CLOSE_FIELD := 15.0
## How far up the middle of such a picture is.
const CLOSE_HEIGHT := 2.9

## The point on the pitch the camera looks at.
var focus := Vector3.ZERO

var _focus_speed := Vector3.ZERO
var _last_ball := Vector3.ZERO
var _ball_velocity := Vector3.ZERO
var _draw_back := 0.0
var _lift := 0.0
## Whom it closes in on, for how long, and how far it has done so.
var _close_at := Vector3.ZERO
var _close_left := 0.0
var _close := 0.0


func _init() -> void:
	fov = FIELD
	near = 0.5
	far = 600.0
	if MatchLighting.in_compatibility_renderer():
		return
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_transition = FAR_BLUR_GROWS
	lens.dof_blur_amount = BLUR
	attributes = lens


## Jumps to the ball without smoothing.
func snap_to(ball_position: Vector3, pitch: Pitch) -> void:
	_last_ball = ball_position
	_ball_velocity = Vector3.ZERO
	_focus_speed = Vector3.ZERO
	_draw_back = 0.0
	_lift = 0.0
	_close_left = 0.0
	_close = 0.0
	focus = _wanted_focus(ball_position, pitch)
	_place(pitch)


## Shows for some seconds what goes on at `place` from closer by.
func close_in(place: Vector3, seconds: float) -> void:
	_close_at = place
	_close_left = seconds


func follow(ball_position: Vector3, pitch: Pitch, delta: float) -> void:
	if delta <= 0.0:
		return
	_close_left = maxf(0.0, _close_left - delta)
	_close = move_toward(_close, 1.0 if _close_left > 0.0 else 0.0, delta * 1.6)
	var moved := ball_position - _last_ball
	_last_ball = ball_position
	# A ball that is put down somewhere else has not flown there.
	var velocity := moved / delta if moved.length() < 3.0 else Vector3.ZERO
	_ball_velocity = _ball_velocity.lerp(velocity, 1.0 - exp(-6.0 * delta))

	var wanted := _wanted_focus(ball_position, pitch)
	# Smooth, and without overshooting: a critically damped spring.
	var omega := 2.0 / FOLLOW_SECONDS
	var x := omega * delta
	var decay := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := focus - wanted
	var push := (_focus_speed + change * omega) * delta
	_focus_speed = (_focus_speed - push * omega) * decay
	focus = wanted + (change + push) * decay

	var height := maxf(0.0, ball_position.y - Ball.RADIUS)
	var flat_speed := Vector2(_ball_velocity.x, _ball_velocity.z).length()
	var draw_back := minf(MAX_DRAW_BACK,
			height * DRAW_BACK_PER_METRE + flat_speed * DRAW_BACK_PER_SPEED)
	# Quick to draw back, slow to come close again.
	var rate := 2.5 if draw_back > _draw_back else 0.7
	_draw_back = lerpf(_draw_back, draw_back, 1.0 - exp(-rate * delta))
	_lift = lerpf(_lift, height * 0.3, 1.0 - exp(-3.0 * delta))
	_place(pitch)


func _wanted_focus(ball_position: Vector3, pitch: Pitch) -> Vector3:
	var lead := Vector3(_ball_velocity.x, 0.0, _ball_velocity.z) * LEAD_SECONDS
	lead = lead.limit_length(MAX_LEAD)
	var limit_x := pitch.half_length - END_MARGIN
	return Vector3(clampf(ball_position.x + lead.x, -limit_x, limit_x), 0.0,
			(ball_position.z + lead.z * 0.5) * DEPTH_SHARE)


func _place(pitch: Pitch) -> void:
	var back := 1.0 + _draw_back
	var eye := Vector3(focus.x, HEIGHT * back,
			pitch.half_width + DISTANCE * back + focus.z * 0.5)
	var close := smoothstep(0.0, 1.0, _close)
	var target := Vector3(focus.x, 1.3 + _lift, focus.z)
	if close > 0.0:
		eye.x = lerpf(eye.x, _close_at.x, close * 0.6)
		target = target.lerp(Vector3(_close_at.x, CLOSE_HEIGHT, _close_at.z), close)
	fov = lerpf(FIELD, CLOSE_FIELD, close)
	look_at_from_position(eye, target, Vector3.UP)
	if attributes != null:
		(attributes as CameraAttributesPractical).dof_blur_far_distance = \
				eye.z + pitch.half_width + FAR_BLUR_START
