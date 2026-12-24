# SPDX-License-Identifier: GPL-2.0-or-later
class_name SimCollider
extends RefCounted
## A fixed or per-tick obstacle the ball can hit: a capsule or an
## axis-aligned box.

enum Shape { CAPSULE, BOX }

var shape := Shape.CAPSULE
## Capsule: the two ends of its axis. Box: its minimum and maximum corner.
var a := Vector3.ZERO
var b := Vector3.ZERO
## Capsule radius. Unused for boxes.
var radius := 0.0
var restitution := 0.5
var friction := 0.3
var tag := &""
## Centre of the sphere after the last successful `contact` call.
var corrected := Vector3.ZERO


static func capsule(from: Vector3, to: Vector3, r: float, e: float, mu: float,
		name: StringName) -> SimCollider:
	var c := SimCollider.new()
	c.shape = Shape.CAPSULE
	c.a = from
	c.b = to
	c.radius = r
	c.restitution = e
	c.friction = mu
	c.tag = name
	return c


static func box(corner_1: Vector3, corner_2: Vector3, e: float, mu: float,
		name: StringName) -> SimCollider:
	var c := SimCollider.new()
	c.shape = Shape.BOX
	c.a = corner_1.min(corner_2)
	c.b = corner_1.max(corner_2)
	c.restitution = e
	c.friction = mu
	c.tag = name
	return c


## Tests a sphere at `p` with radius `r` against this collider. Returns the
## contact normal, pointing away from the collider, and stores the pushed-out
## centre in `corrected`. Returns Vector3.ZERO when there is no contact.
func contact(p: Vector3, r: float) -> Vector3:
	if shape == Shape.CAPSULE:
		return _contact_capsule(p, r)
	return _contact_box(p, r)


func _contact_capsule(p: Vector3, r: float) -> Vector3:
	var axis := b - a
	var length_squared := axis.length_squared()
	var t := 0.0
	if length_squared > 0.0:
		t = clampf((p - a).dot(axis) / length_squared, 0.0, 1.0)
	var closest := a + axis * t
	var offset := p - closest
	var limit := r + radius
	var distance_squared := offset.length_squared()
	if distance_squared >= limit * limit or distance_squared < 1e-10:
		return Vector3.ZERO
	var normal := offset / sqrt(distance_squared)
	corrected = closest + normal * limit
	return normal


func _contact_box(p: Vector3, r: float) -> Vector3:
	var closest := p.clamp(a, b)
	var offset := p - closest
	var distance_squared := offset.length_squared()
	if distance_squared >= r * r:
		return Vector3.ZERO
	if distance_squared > 1e-10:
		var outward := offset / sqrt(distance_squared)
		corrected = closest + outward * r
		return outward
	# The centre is inside the box: leave through the nearest face.
	var best := INF
	var normal := Vector3.ZERO
	for axis in 3:
		var to_min := p[axis] - a[axis]
		var to_max := b[axis] - p[axis]
		if to_min < best:
			best = to_min
			normal = Vector3.ZERO
			normal[axis] = -1.0
		if to_max < best:
			best = to_max
			normal = Vector3.ZERO
			normal[axis] = 1.0
	corrected = p + normal * (best + r)
	return normal
