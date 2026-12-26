# SPDX-License-Identifier: GPL-2.0-or-later
class_name SameMath
extends RefCounted
## The few functions the simulation needs beyond plain arithmetic, worked out
## with nothing but plus, minus, times, divided by and square roots.
##
## Those are exact to the last bit on every machine. sin(), exp() and their
## like are not: each operating system brings its own, and their last digits
## differ. In a match such a digit grows into another match within seconds,
## and two machines that play one match over the network would part ways. So
## nothing in `sim/` may call sin, cos, tan, atan2, exp, log or pow, nor what
## is built on them: Vector3.rotated, angle_to, signed_angle_to, and randfn of
## a RandomNumberGenerator. A test looks for them.

const _LN_2 := 0.6931471805599453
const _SQRT_HALF := 0.7071067811865476


## Sine of an angle in radians.
static func sine(angle: float) -> float:
	var x := angle - TAU * floorf(angle / TAU + 0.5)
	if x > PI * 0.5:
		x = PI - x
	elif x < -PI * 0.5:
		x = -PI - x
	# The series of the sine, from its smallest part outwards. It is written
	# out, here and below, because a loop takes several times as long.
	var s := x * x
	return x * (1.0 - s / 6.0 * (1.0 - s / 20.0 * (1.0 - s / 42.0 * (1.0 - s / 72.0
			* (1.0 - s / 110.0 * (1.0 - s / 156.0 * (1.0 - s / 210.0 * (1.0 - s / 272.0
			* (1.0 - s / 342.0)))))))))


## Cosine of an angle in radians.
static func cosine(angle: float) -> float:
	return sine(angle + PI * 0.5)


## Tangent of an angle in radians.
static func tangent(angle: float) -> float:
	return sine(angle) / cosine(angle)


## e to the power of `x`.
static func exponential(x: float) -> float:
	var doublings := floorf(clampf(x, -700.0, 700.0) / _LN_2 + 0.5)
	var r := clampf(x, -700.0, 700.0) - doublings * _LN_2
	var sum := 1.0 + r * (1.0 + r / 2.0 * (1.0 + r / 3.0 * (1.0 + r / 4.0 * (1.0 + r / 5.0
			* (1.0 + r / 6.0 * (1.0 + r / 7.0 * (1.0 + r / 8.0 * (1.0 + r / 9.0
			* (1.0 + r / 10.0 * (1.0 + r / 11.0 * (1.0 + r / 12.0)))))))))))
	for i in int(absf(doublings)):
		sum = sum * 2.0 if doublings > 0.0 else sum * 0.5
	return sum


## Natural logarithm of `x`, which has to be above zero.
static func logarithm(x: float) -> float:
	var doublings := 0.0
	while x < _SQRT_HALF:
		x *= 2.0
		doublings -= 1.0
	while x > 2.0 * _SQRT_HALF:
		x *= 0.5
		doublings += 1.0
	var s := (x - 1.0) / (x + 1.0)
	var q := s * s
	var sum := 1.0 + q * (1.0 / 3.0 + q * (1.0 / 5.0 + q * (1.0 / 7.0 + q * (1.0 / 9.0
			+ q * (1.0 / 11.0 + q * (1.0 / 13.0 + q * (1.0 / 15.0 + q / 17.0)))))))
	return doublings * _LN_2 + 2.0 * s * sum


## The angle of the point (x, y) seen from the origin, from -PI to PI, as
## atan2(y, x) gives it.
static func angle_of(y: float, x: float) -> float:
	var long := maxf(absf(x), absf(y))
	if long == 0.0:
		return 0.0
	var ratio := minf(absf(x), absf(y)) / long
	# Halving the angle twice makes it small enough for a short series.
	ratio /= 1.0 + sqrt(1.0 + ratio * ratio)
	ratio /= 1.0 + sqrt(1.0 + ratio * ratio)
	var q := ratio * ratio
	var angle := 4.0 * ratio * (1.0 - q * (1.0 / 3.0 - q * (1.0 / 5.0 - q * (1.0 / 7.0
			- q * (1.0 / 9.0 - q * (1.0 / 11.0 - q * (1.0 / 13.0 - q / 15.0)))))))
	if absf(y) > absf(x):
		angle = PI * 0.5 - angle
	if x < 0.0:
		angle = PI - angle
	return -angle if y < 0.0 else angle


## The angle between two directions, from 0 to PI.
static func angle_between(a: Vector3, b: Vector3) -> float:
	return angle_of(a.cross(b).length(), a.dot(b))


## The flat direction `from` turned towards `to`, but by no more than
## `most`, an angle from 0 to PI. It stays as it is if `to` points nowhere.
static func turned_towards(from: Vector3, to: Vector3, most: float) -> Vector3:
	var goal := to.normalized()
	if goal == Vector3.ZERO:
		return from
	if from.dot(goal) >= cosine(most) * from.length():
		return goal
	return turned(from, most if from.z * goal.x >= from.x * goal.z else -most)


## `direction` turned by `angle` about the upright axis.
static func turned(direction: Vector3, angle: float) -> Vector3:
	var s := sine(angle)
	var c := cosine(angle)
	return Vector3(direction.x * c + direction.z * s, direction.y,
			direction.z * c - direction.x * s)


## A number drawn from the bell curve around `mean`; about two thirds of them
## lie within one `deviation` of it.
static func bell(rng: RandomNumberGenerator, mean: float, deviation: float) -> float:
	# Two draws in two lines, so that nobody can swap their order.
	var distance := rng.randf()
	var angle := rng.randf()
	return mean + deviation * cosine(TAU * angle) \
			* sqrt(-2.0 * logarithm(maxf(distance, 1e-10)))
