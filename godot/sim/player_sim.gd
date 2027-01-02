# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerSim
extends RefCounted
## One player: movement with limited acceleration, facing, stamina, and the
## timers that decide when he may touch the ball.

## The positions. Saved teams hold them as numbers, so a new one goes to the end.
enum Role { KEEPER, DEFENDER_LEFT, DEFENDER_RIGHT, FORWARD_LEFT, FORWARD_RIGHT, MIDFIELDER,
	DEFENDER_MIDDLE, FORWARD_MIDDLE }

const BODY_RADIUS := 0.3
const HEIGHT := 1.8
## Jogging speed as a share of sprint speed.
const JOG_FACTOR := 0.6
const DECELERATION := 9.0
## Acceleration left when already at sprint speed.
const TOP_SPEED_ACCELERATION := 1.5
## Radians per second.
const TURN_RATE := 12.0
const STAMINA_RECOVERY_SECONDS := 45.0
## Nobody gets so tired in a match that his stamina no longer recovers to this.
const LEAST_STRENGTH := 0.2
## How far in front of the body centre the feet meet the ball.
const FOOT_OFFSET := 0.3
const FOOT_REACH := 0.65
## Highest ball centre the feet can control.
const MAX_CONTROL_HEIGHT := 0.7
## The lowest ball centre he can head, and how far from him it may be. The
## highest one depends on how he jumps.
const HEAD_LOWEST := 1.3
const HEAD_REACH := 0.5
## How long a pass or shot waits for the ball to come into reach.
const ACTION_WINDOW := 0.45
const DIVE_SECONDS := 0.45
const DOWN_SECONDS := 0.6
const SLIDE_SECONDS := 0.6
## A slide starts this much faster than the player was running.
const SLIDE_SPEED_FACTOR := 1.15
const SLIDE_MIN_SPEED := 4.5
## Time to get up after a slide, and after being brought down.
const SLIDE_DOWN_SECONDS := 0.55
const KNOCKED_DOWN_SECONDS := 1.1
## How much longer he stays down after the hardest hit.
const HARD_FALL_SECONDS := 0.6

var id := 0
var team := 0
## His place among the six of his team, and the position that goes with it in
## the formation the team plays.
var slot := 0
var role := Role.KEEPER
var attributes := PlayerAttributes.new()
var position := Vector3.ZERO
var velocity := Vector3.ZERO
## Unit vector on the ground the player faces.
var heading := Vector3.RIGHT
## From 0 (exhausted) to 1 (fresh).
var stamina := 1.0
## As far as his stamina recovers with rest. It falls as he runs through a
## match, and nothing brings it back.
var strength := 1.0
var command := PlayerCommand.new()
## Velocity the player was steering towards in the last step.
var desired_velocity := Vector3.ZERO

## Set by the match during restarts: walk to `auto_target` on your own.
var auto_move := false
var auto_target := Vector3.ZERO
## Set by the match while the player stands over a dead ball.
var frozen := false

## Seconds until the next dribbling touch.
var touch_cooldown := 0.0
## Seconds during which the player cannot touch the ball at all.
var touch_lock := 0.0
## A pass or shot waiting for the ball to come into reach.
var pending_action := PlayerCommand.Action.NONE
var pending_power := 0.0
var pending_aim := Vector3.ZERO
var pending_target := -1
var pending_time := 0.0
## Goalkeepers: time left in a dive. Everybody: time left on the ground.
var dive_time := 0.0
var down_time := 0.0
## Time left in a slide tackle, and the speed it started with.
var slide_time := 0.0
var slide_speed := 0.0
## True once he has played the ball during the current slide.
var slide_touched_ball := false
## True once he has run into an opponent during the current slide.
var slide_hit := false
## The way he was knocked over, and how hard, from 0 to 1.
var fall_direction := Vector3.ZERO
var fall_force := 0.0
var yellow_cards := 0
## A player who was sent off takes no further part in the match.
var sent_off := false


func is_keeper() -> bool:
	return role == Role.KEEPER


func foot_point() -> Vector3:
	return position + heading * FOOT_OFFSET


## True if the player's feet can play a ball at `ball_position`.
func can_reach(ball_position: Vector3) -> bool:
	if ball_position.y > MAX_CONTROL_HEIGHT:
		return false
	var foot := foot_point()
	var dx := ball_position.x - foot.x
	var dz := ball_position.z - foot.z
	return dx * dx + dz * dz <= FOOT_REACH * FOOT_REACH


## True if he can head a ball at `ball_position`, jumping for it if need be.
func can_head(ball_position: Vector3) -> bool:
	if ball_position.y < HEAD_LOWEST or ball_position.y > attributes.head_height():
		return false
	var dx := ball_position.x - position.x
	var dz := ball_position.z - position.z
	return dx * dx + dz * dz <= HEAD_REACH * HEAD_REACH


func is_busy() -> bool:
	return dive_time > 0.0 or down_time > 0.0 or slide_time > 0.0


## Current speed limit: sprint or jog, lowered by tiredness.
func speed_limit(sprinting: bool) -> float:
	var top := attributes.top_speed() * freshness()
	return top if sprinting else top * JOG_FACTOR


## What tiredness leaves him of his speed and of his acceleration.
func freshness() -> float:
	return 0.8 + 0.2 * stamina


func request_action(action: PlayerCommand.Action, power: float, aim: Vector3,
		target: int) -> void:
	pending_action = action
	pending_power = clampf(power, 0.0, 1.0)
	pending_aim = Vector3(aim.x, 0.0, aim.z).normalized()
	pending_target = target
	pending_time = ACTION_WINDOW


func cancel_action() -> void:
	pending_action = PlayerCommand.Action.NONE
	pending_time = 0.0


func start_dive(dive_velocity: Vector3) -> void:
	dive_time = DIVE_SECONDS
	velocity = Vector3(dive_velocity.x, 0.0, dive_velocity.z)


## Starts a slide tackle. He cannot steer or stop until it is over.
func start_slide(direction: Vector3) -> void:
	var along := Vector3(direction.x, 0.0, direction.z)
	along = along.normalized() if along.length() > 0.1 else heading
	slide_speed = maxf(velocity.dot(along), SLIDE_MIN_SPEED) * SLIDE_SPEED_FACTOR
	heading = along
	velocity = along * slide_speed
	slide_time = SLIDE_SECONDS
	slide_touched_ball = false
	slide_hit = false
	cancel_action()


## Ends a slide early and leaves him on the ground.
func stop_slide() -> void:
	slide_time = 0.0
	down_time = maxf(down_time, SLIDE_DOWN_SECONDS)
	velocity = Vector3.ZERO


## Puts him on the ground, whatever he was doing. `push` is the way he is
## knocked over, `force` how hard, from 0 to 1.
func knock_down(push := Vector3.ZERO, force := 0.0) -> void:
	dive_time = 0.0
	slide_time = 0.0
	down_time = maxf(down_time, KNOCKED_DOWN_SECONDS + HARD_FALL_SECONDS * force)
	fall_direction = push.normalized() if push.length() > 0.1 else heading
	fall_force = force
	velocity = Vector3.ZERO
	cancel_action()


## `footing` is how well he stands on the floor, see Surface.
func step(dt: float, footing := 1.0) -> void:
	if sent_off:
		return
	_tick_timers(dt)
	if slide_time > 0.0:
		slide_time -= dt
		position += velocity * dt
		# A quick lunge that then runs out.
		var done := 1.0 - clampf(slide_time / SLIDE_SECONDS, 0.0, 1.0)
		velocity = heading * (slide_speed * (1.0 - done * done))
		if slide_time <= 0.0:
			down_time = SLIDE_DOWN_SECONDS
			velocity = Vector3.ZERO
		return
	if dive_time > 0.0:
		dive_time -= dt
		position += velocity * dt
		velocity *= maxf(0.0, 1.0 - 2.5 * dt)
		if dive_time <= 0.0:
			down_time = DOWN_SECONDS
			velocity = Vector3.ZERO
		return
	if down_time > 0.0:
		down_time -= dt
		velocity = Vector3.ZERO
		return

	var move := Vector3(command.move.x, 0.0, command.move.z).limit_length(1.0)
	var sprinting := command.sprint
	if auto_move:
		var to_target := auto_target - position
		to_target.y = 0.0
		var distance := to_target.length()
		move = Vector3.ZERO
		if distance > 0.05:
			move = to_target / distance * clampf(distance / 1.2, 0.15, 1.0)
		sprinting = distance > 8.0
	if frozen:
		move = Vector3.ZERO
		sprinting = false
	if stamina <= 0.02:
		sprinting = false

	var limit := speed_limit(sprinting)
	desired_velocity = move * limit
	var speed := velocity.length()
	var change := desired_velocity - velocity
	var speeding_up := desired_velocity.length() > speed and change.dot(velocity) >= 0.0
	var acceleration := DECELERATION
	if speeding_up:
		acceleration = lerpf(attributes.start_acceleration() * freshness(),
				TOP_SPEED_ACCELERATION, clampf(speed / attributes.top_speed(), 0.0, 1.0))
	velocity += change.limit_length(acceleration * footing * dt)
	position += velocity * dt
	speed = velocity.length()

	# Slow players look where they aim, others where they go.
	var face := Vector3.ZERO
	if command.aim.length() > 0.1 and speed < 2.5:
		face = Vector3(command.aim.x, 0.0, command.aim.z).normalized()
	elif move.length() > 0.1:
		face = move.normalized()
	elif speed > 0.6:
		face = velocity / speed
	if face != Vector3.ZERO:
		turn_towards(face, TURN_RATE * footing * dt)

	if sprinting and speed > speed_limit(false) * 1.05:
		stamina -= dt / attributes.sprint_seconds()
	else:
		var rest := 1.0 if speed < 1.0 else 0.4
		stamina += rest * dt / STAMINA_RECOVERY_SECONDS
	stamina = clampf(stamina, 0.0, strength)


## Makes him feel his legs after `share` of a match, more so the faster he
## ran in it.
func tire(share: float) -> void:
	var effort := velocity.length() / attributes.top_speed()
	strength = maxf(LEAST_STRENGTH, strength - share * effort * attributes.match_fatigue())


func turn_towards(direction: Vector3, max_angle: float) -> void:
	heading = SameMath.turned_towards(heading, direction, minf(max_angle, PI)).normalized()


func _tick_timers(dt: float) -> void:
	touch_cooldown = maxf(0.0, touch_cooldown - dt)
	touch_lock = maxf(0.0, touch_lock - dt)
	if pending_action != PlayerCommand.Action.NONE:
		pending_time -= dt
		if pending_time <= 0.0:
			cancel_action()
