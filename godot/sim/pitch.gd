# SPDX-License-Identifier: GPL-2.0-or-later
class_name Pitch
extends RefCounted
## Dimensions of the playing area and the fixed obstacles on it.
##
## x runs along the pitch (goal lines at +-half_length), z across it
## (touchlines at +-half_width), y is up. All units are metres.

const NET_THICKNESS := 0.08
const FENCE_THICKNESS := 0.2
## How high the fence of a cage is, and how much of its speed a ball keeps
## that strikes it.
const CAGE_HEIGHT := 4.0
const CAGE_BOUNCE := 0.45
## The same for a post of steel and one of timber.
const STEEL_BOUNCE := 0.6
const TIMBER_BOUNCE := 0.42
## A rubbish bin that stands in for a post.
const BIN_RADIUS := 0.24
const BIN_HEIGHT := 0.74

var half_length := 20.0
var half_width := 10.0
var goal_half_width := 2.0
var goal_height := 2.0
var goal_depth := 1.2
var post_radius := 0.05
var penalty_area_depth := 7.0
var penalty_area_half_width := 5.65
## Distance of the penalty spot from the goal line.
var penalty_spot_distance := 6.0
var centre_circle_radius := 3.0
## Distance from the lines to the surrounding fence, or to where the players
## turn back if there is none.
var run_off := 3.0
var fence_height := CAGE_HEIGHT
var fence_bounce := CAGE_BOUNCE
## False if nothing keeps the ball from rolling away.
var fenced := true
## What stands around a pitch and stops a ball that got away: the space each
## of them takes up.
var walls: Array[AABB] = []
## True if two rubbish bins stand where a goal has its posts. Such a goal has
## neither a crossbar nor a net: the referee has to imagine the bar, as high
## as that of a real goal.
var bins := false
## True if the posts and the bar are timber, which takes more out of a shot.
var wooden := false
## False if no net hangs in the goals: the ball flies on behind them.
var netted := true
var surface := Surface.grass()
var colliders: Array[SimCollider] = []


func _init() -> void:
	rebuild_colliders()


## Call after changing any dimension.
func rebuild_colliders() -> void:
	colliders.clear()
	for side: float in [-1.0, 1.0]:
		if bins:
			_add_bins(side)
		else:
			_add_goal(side)
	if fenced:
		_add_fence()
	for wall in walls:
		colliders.append(SimCollider.box(wall.position, wall.end, 0.35, 0.5, &"wall"))


## True if `p` is close enough to a goal or the fence to hit one of them.
func near_obstacles(p: Vector3) -> bool:
	return absf(p.x) > half_length - 0.5 or absf(p.z) > half_width + run_off - 0.5


## Returns -1 or 1 if a ball at `p` is completely inside that goal, else 0.
func goal_side(p: Vector3, ball_radius: float) -> int:
	if absf(p.x) <= half_length + ball_radius:
		return 0
	if absf(p.z) >= goal_half_width or p.y >= goal_height:
		return 0
	if absf(p.x) > half_length + goal_depth + ball_radius:
		return 0
	return 1 if p.x > 0.0 else -1


func is_over_touchline(p: Vector3, ball_radius: float) -> bool:
	return absf(p.z) > half_width + ball_radius


func is_over_goal_line(p: Vector3, ball_radius: float) -> bool:
	return absf(p.x) > half_length + ball_radius


## `side` is -1 or 1 for the goal the area belongs to.
func in_penalty_area(p: Vector3, side: float) -> bool:
	var depth := half_length - p.x * side
	return depth >= 0.0 and depth <= penalty_area_depth \
			and absf(p.z) <= penalty_area_half_width


## The penalty spot in front of the goal on the given side (-1 or 1).
func penalty_spot(side: float) -> Vector3:
	return Vector3(side * (half_length - penalty_spot_distance), 0.0, 0.0)


## Keeps a point inside the fence, `margin` metres away from it.
func clamp_inside_fence(p: Vector3, margin: float) -> Vector3:
	var limit_x := half_length + run_off - margin
	var limit_z := half_width + run_off - margin
	return Vector3(clampf(p.x, -limit_x, limit_x), p.y, clampf(p.z, -limit_z, limit_z))


func clamp_inside_lines(p: Vector3, margin: float) -> Vector3:
	var limit_x := half_length - margin
	var limit_z := half_width - margin
	return Vector3(clampf(p.x, -limit_x, limit_x), p.y, clampf(p.z, -limit_z, limit_z))


## Where the middle of a bin is, on the goal line.
func bin_place(side: float, z_sign: float) -> Vector3:
	return Vector3(side * half_length, 0.0, z_sign * (goal_half_width + BIN_RADIUS))


func _add_bins(side: float) -> void:
	for z_sign: float in [-1.0, 1.0]:
		var foot := bin_place(side, z_sign)
		colliders.append(SimCollider.capsule(foot,
				foot + Vector3.UP * (BIN_HEIGHT - BIN_RADIUS), BIN_RADIUS, 0.4, 0.4, &"bin"))


func _add_goal(side: float) -> void:
	var line := side * half_length
	var back := side * (half_length + goal_depth)
	var post_z := goal_half_width + post_radius
	var bar_y := goal_height + post_radius
	var bounce := TIMBER_BOUNCE if wooden else STEEL_BOUNCE
	for z_sign: float in [-1.0, 1.0]:
		colliders.append(SimCollider.capsule(
				Vector3(line, 0.0, z_sign * post_z), Vector3(line, bar_y, z_sign * post_z),
				post_radius, bounce, 0.3, &"post"))
		if not netted:
			continue
		colliders.append(SimCollider.box(
				Vector3(line + side * post_radius, 0.0, z_sign * post_z),
				Vector3(back, bar_y, z_sign * (post_z + NET_THICKNESS)),
				0.02, 0.8, &"net"))
	colliders.append(SimCollider.capsule(
			Vector3(line, bar_y, -post_z), Vector3(line, bar_y, post_z),
			post_radius, bounce, 0.3, &"crossbar"))
	if not netted:
		return
	colliders.append(SimCollider.box(
			Vector3(back, 0.0, -post_z - NET_THICKNESS),
			Vector3(back + side * NET_THICKNESS, bar_y + NET_THICKNESS, post_z + NET_THICKNESS),
			0.02, 0.8, &"net"))
	colliders.append(SimCollider.box(
			Vector3(line + side * post_radius, bar_y, -post_z),
			Vector3(back, bar_y + NET_THICKNESS, post_z),
			0.02, 0.8, &"net"))


func _add_fence() -> void:
	var x := half_length + run_off
	var z := half_width + run_off
	var t := FENCE_THICKNESS
	for s: float in [-1.0, 1.0]:
		colliders.append(SimCollider.box(
				Vector3(s * x, 0.0, -z - t), Vector3(s * (x + t), fence_height, z + t),
				fence_bounce, 0.4, &"fence"))
		colliders.append(SimCollider.box(
				Vector3(-x - t, 0.0, s * z), Vector3(x + t, fence_height, s * (z + t)),
				fence_bounce, 0.4, &"fence"))
