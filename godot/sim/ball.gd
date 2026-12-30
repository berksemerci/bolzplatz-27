# SPDX-License-Identifier: GPL-2.0-or-later
class_name Ball
extends RefCounted
## The ball: a hollow sphere with gravity, air drag, spin (Magnus force),
## bounces with friction, and the change from sliding to rolling on the ground.
##
## The ball is advanced in fixed ticks. Each tick is split into substeps so
## that it never moves further than MAX_STEP_DISTANCE at once and cannot pass
## through a post or a net.

const RADIUS := 0.11
const MASS := 0.43
const GRAVITY := 9.81
const AIR_DENSITY := 1.2
const DRAG_COEFFICIENT := 0.25
const MAGNUS_COEFFICIENT := 1.0
## Share of spin lost per second in the air.
const SPIN_DECAY_AIR := 0.25
## Share of spin about the vertical axis lost per second on the ground.
const SPIN_DECAY_PIVOT := 3.0
const MAX_STEP_DISTANCE := 0.05
## A ball landing slower than this stays on the ground.
const REST_BOUNCE_SPEED := 0.4
const REST_SPEED := 0.05
## A ball slower than this lies still in a hollow of bumpy ground instead of
## being turned aside, and one that climbs faster than HOP_SPEED takes off.
const BUMP_SPEED := 0.8
const HOP_SPEED := 0.55
## How much of a slope a rolling ball feels. Bumps are short: were it all of
## it, a ball could roll from one into the next for ever.
const BUMP_PUSH := 0.6
const SLIP_EPSILON := 0.02

const CROSS_SECTION := PI * RADIUS * RADIUS
## Drag deceleration is DRAG_K * speed^2.
const DRAG_K := AIR_DENSITY * DRAG_COEFFICIENT * CROSS_SECTION / (2.0 * MASS)
## Magnus acceleration is MAGNUS_K * (spin x velocity).
const MAGNUS_K := AIR_DENSITY * MAGNUS_COEFFICIENT * CROSS_SECTION * RADIUS / (2.0 * MASS)
## Moment of inertia of a hollow sphere is 2/3 m r^2. A friction impulse j per
## unit mass changes the slip speed at the contact point by SLIP_FACTOR * j
## and the spin by SPIN_GAIN * j.
const SLIP_FACTOR := 2.5
const SPIN_GAIN := 1.5 / RADIUS

var position := Vector3(0.0, RADIUS, 0.0)
var velocity := Vector3.ZERO
## Angular velocity in radians per second.
var spin := Vector3.ZERO
var grounded := true
## Counters for tests, sound and commentary.
var bounce_count := 0
var hit_count := 0
var last_hit_tag := &""


func copy_from(other: Ball) -> void:
	position = other.position
	velocity = other.velocity
	spin = other.spin
	grounded = other.grounded


## Puts the ball at rest on the ground at the given point.
func place(point: Vector3) -> void:
	position = Vector3(point.x, RADIUS, point.z)
	velocity = Vector3.ZERO
	spin = Vector3.ZERO
	grounded = true


## Spin of a ball that rolls without slipping at velocity `v`.
static func rolling_spin(v: Vector3) -> Vector3:
	return Vector3(v.z, 0.0, -v.x) / RADIUS


func kinetic_energy() -> float:
	var inertia := 2.0 / 3.0 * MASS * RADIUS * RADIUS
	return 0.5 * MASS * velocity.length_squared() + 0.5 * inertia * spin.length_squared()


func total_energy() -> float:
	return kinetic_energy() + MASS * GRAVITY * (position.y - RADIUS)


## Advances the ball by `dt` seconds. `extra` holds obstacles that only exist
## for this tick, such as player bodies.
func step(dt: float, pitch: Pitch, extra: Array[SimCollider] = [],
		max_step_distance := MAX_STEP_DISTANCE) -> void:
	var steps := maxi(1, ceili(velocity.length() * dt / max_step_distance))
	var h := dt / steps
	for i in steps:
		_substep(h, pitch, extra)


func _substep(h: float, pitch: Pitch, extra: Array[SimCollider]) -> void:
	grounded = position.y <= RADIUS + 1e-4 and velocity.y <= REST_BOUNCE_SPEED
	if grounded:
		_ground_motion(h, pitch.surface)
	else:
		_air_motion(h)
	position += velocity * h
	if position.y < RADIUS:
		position.y = RADIUS
		if velocity.y < 0.0:
			var landing_speed := -velocity.y
			_impact(pitch.surface.normal_at(position), pitch.surface.restitution,
					pitch.surface.friction)
			if velocity.y < REST_BOUNCE_SPEED:
				velocity.y = 0.0
			elif landing_speed > 1.0:
				bounce_count += 1
	if pitch.near_obstacles(position):
		for c in pitch.colliders:
			_collide(c)
	for c in extra:
		_collide(c)


func _air_motion(h: float) -> void:
	var acceleration := Vector3(0.0, -GRAVITY, 0.0)
	acceleration -= velocity * (DRAG_K * velocity.length())
	acceleration += spin.cross(velocity) * MAGNUS_K
	velocity += acceleration * h
	spin *= maxf(0.0, 1.0 - SPIN_DECAY_AIR * h)


func _ground_motion(h: float, surface: Surface) -> void:
	position.y = RADIUS
	velocity.y = 0.0
	velocity -= velocity * (DRAG_K * velocity.length() * h)
	# Velocity of the ball's lowest point relative to the ground.
	var slip := Vector3(velocity.x + RADIUS * spin.z, 0.0, velocity.z - RADIUS * spin.x)
	var slip_speed := slip.length()
	if slip_speed > SLIP_EPSILON:
		var j := minf(surface.friction * GRAVITY * h, slip_speed / SLIP_FACTOR)
		var direction := slip / slip_speed
		velocity -= direction * j
		spin += Vector3.UP.cross(direction) * (j * SPIN_GAIN)
	else:
		var speed := velocity.length()
		if speed > 0.0:
			var new_speed := maxf(0.0, speed - surface.rolling_resistance * GRAVITY * h)
			velocity *= new_speed / speed
		spin.x = velocity.z / RADIUS
		spin.z = -velocity.x / RADIUS
	if surface.bumps > 0.0 and velocity.length_squared() > BUMP_SPEED * BUMP_SPEED:
		_roll_over_bumps(h, surface)
	# Spin about the vertical axis makes a rolling ball curve, and dies quickly.
	velocity += Vector3(0.0, spin.y, 0.0).cross(velocity) * (MAGNUS_K * h)
	spin.y *= maxf(0.0, 1.0 - SPIN_DECAY_PIVOT * h)
	if velocity.length_squared() < REST_SPEED * REST_SPEED and slip_speed <= SLIP_EPSILON:
		velocity = Vector3.ZERO
		spin = Vector3.ZERO


## Bumpy ground turns a rolling ball aside, and lifts one that is fast.
func _roll_over_bumps(h: float, surface: Surface) -> void:
	var up := surface.normal_at(position)
	velocity.x += up.x * (BUMP_PUSH * GRAVITY * h)
	velocity.z += up.z * (BUMP_PUSH * GRAVITY * h)
	var climb := -(velocity.x * up.x + velocity.z * up.z)
	if climb > HOP_SPEED:
		velocity.y = climb


func _collide(c: SimCollider) -> void:
	var normal := c.contact(position, RADIUS)
	if normal == Vector3.ZERO:
		return
	position = c.corrected
	if velocity.dot(normal) < 0.0:
		_impact(normal, c.restitution, c.friction)
		hit_count += 1
		last_hit_tag = c.tag


## Bounce off a surface with outward normal `n`: the normal speed is reversed
## and scaled by `e`, and friction acts on the slip at the contact point,
## which changes both the tangential speed and the spin.
func _impact(n: Vector3, e: float, mu: float) -> void:
	var normal_speed := velocity.dot(n)
	if normal_speed >= 0.0:
		return
	var contact_velocity := velocity + spin.cross(n * -RADIUS)
	var slip := contact_velocity - n * contact_velocity.dot(n)
	var slip_speed := slip.length()
	velocity -= n * ((1.0 + e) * normal_speed)
	if slip_speed > 1e-4:
		var j := minf(mu * (1.0 + e) * -normal_speed, slip_speed / SLIP_FACTOR)
		var direction := slip / slip_speed
		velocity -= direction * j
		spin += n.cross(direction) * (j * SPIN_GAIN)
