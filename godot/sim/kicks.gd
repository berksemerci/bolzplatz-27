# SPDX-License-Identifier: GPL-2.0-or-later
class_name Kicks
extends RefCounted
## Calculations for passes and shots that do not need the full ball model.

const STEP := 0.02


## Distance a ball kicked along the ground at `launch_speed` covers until it
## has slowed down to `stop_speed`. `spin_fraction` is how much of the rolling
## spin the kick gives the ball: 0 slides at first, 1 rolls from the start.
static func ground_distance(launch_speed: float, stop_speed: float, surface: Surface,
		spin_fraction: float) -> float:
	var speed := launch_speed
	var slip := launch_speed * (1.0 - spin_fraction)
	var distance := 0.0
	for i in 3000:
		if speed <= stop_speed or speed <= 0.0:
			break
		var drag := Ball.DRAG_K * speed * speed * STEP
		if slip > 0.0:
			var j := minf(surface.friction * Ball.GRAVITY * STEP, slip / Ball.SLIP_FACTOR)
			speed -= j + drag
			slip -= j * Ball.SLIP_FACTOR + drag
		else:
			speed -= surface.rolling_resistance * Ball.GRAVITY * STEP + drag
		distance += maxf(speed, 0.0) * STEP
	return distance


## Launch speed for a ground pass that arrives `distance` metres away at
## `arrival_speed`.
static func ground_pass_speed(distance: float, arrival_speed: float, surface: Surface,
		spin_fraction: float) -> float:
	var low := arrival_speed
	var high := 32.0
	for i in 14:
		var mid := (low + high) * 0.5
		if ground_distance(mid, arrival_speed, surface, spin_fraction) < distance:
			low = mid
		else:
			high = mid
	return high


## Velocity that sends the ball from `from` through `target` with the given
## horizontal launch speed. Allows for the loss of horizontal speed to drag.
static func velocity_through(from: Vector3, target: Vector3, speed: float) -> Vector3:
	var ground := Vector3(target.x - from.x, 0.0, target.z - from.z)
	var distance := maxf(ground.length(), 0.01)
	var time := (SameMath.exponential(Ball.DRAG_K * distance) - 1.0) / (Ball.DRAG_K * speed)
	var vertical := (target.y - from.y) / time + 0.5 * Ball.GRAVITY * time
	return ground / distance * speed + Vector3(0.0, vertical, 0.0)


## Shortest distance on the ground from `point` to the segment a-b.
static func distance_to_segment(point: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var ap := Vector3(point.x - a.x, 0.0, point.z - a.z)
	var length_squared := ab.length_squared()
	var t := 0.0
	if length_squared > 0.0:
		t = clampf(ap.dot(ab) / length_squared, 0.0, 1.0)
	return (ap - ab * t).length()
