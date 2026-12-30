# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerPose
extends RefCounted
## A pose of the whole figure: where the pelvis is, and how every part is
## turned against the part it hangs on; and what it takes to make one: limbs
## that reach for a point, and a ground nothing sinks into.
##
## The figure looks along its negative z axis; its right is positive x. The
## words for angles are those of a trainer: a body leans forward, twists to
## its left and tilts to its right, a leg or an arm is lifted forward and
## outward. `body`, `arm_turn` and `leg_turn` make rotations of them.

const B = PlayerMesh.Bone

## How far the middle of a hand, an elbow, an ankle and a knee stay above the
## ground when he is down.
const HAND_CLEARANCE := 0.04
const ELBOW_CLEARANCE := 0.05
const FOOT_CLEARANCE := 0.055
const KNEE_CLEARANCE := 0.065
const SHOULDER_CLEARANCE := 0.08
const TRUNK_CLEARANCE := 0.12
## Turns the result of `solve` into an arm: an elbow bends the other way than
## a knee.
const HALF_TURN := Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0))

## No knee and no elbow closes further than this.
const MOST_BENT := 2.55
## Toes point no further down than this.
const FOOT_DOWN := 0.9
## How far a shoulder comes up with a raised arm and forward with one that
## reaches, in metres: the shoulder blade goes along with the arm.
const SHOULDER_RISE := 0.055
const SHOULDER_REACH := 0.028
## How fast the parts of a body can turn, in radians per second. The knee of
## somebody who shoots is the fastest of them.
const TRUNK_SPEED := 11.0
const HEAD_SPEED := 12.0
const ARM_SPEED := 21.0
const ELBOW_SPEED := 27.0
const HAND_SPEED := 18.0
const LEG_SPEED := 21.0
const KNEE_SPEED := 31.0
const FOOT_SPEED := 24.0

var hips := PlayerMesh.HIPS_AT
var hips_turn := Quaternion.IDENTITY
var chest := Quaternion.IDENTITY
var head := Quaternion.IDENTITY
var arm: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var elbow: Array[float] = [0.0, 0.0]
var hand: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var leg: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var knee: Array[float] = [0.0, 0.0]
var foot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]

## What `solve` has found: the turn of the upper part, the bend of the joint
## and its place.
var solved_upper := Basis.IDENTITY
var solved_bend := 0.0
var solved_joint := Vector3.ZERO


## -1 for the left side (0), 1 for the right one (1).
static func outward(side: int) -> float:
	return -1.0 if side == 0 else 1.0


## A trunk or a head that leans forward, twists to the left and tilts to the
## right by so many radians.
static func body(lean: float, twist: float, tilt: float) -> Quaternion:
	return Quaternion.from_euler(Vector3(-lean, twist, -tilt))


## An arm lifted forward and outward, and turned about itself.
static func arm_turn(side: int, forward: float, out: float, twist := 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(forward, -outward(side) * twist, outward(side) * out))


## A leg lifted forward and outward, its foot turned out.
static func leg_turn(side: int, forward: float, out: float, turned_out := 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(forward, -outward(side) * turned_out, outward(side) * out))


func copy_from(other: PlayerPose) -> void:
	blend(other, 1.0)


func blend(to: PlayerPose, weight: float) -> void:
	hips = hips.lerp(to.hips, weight)
	hips_turn = hips_turn.slerp(to.hips_turn, weight)
	chest = chest.slerp(to.chest, weight)
	head = head.slerp(to.head, weight)
	for side in 2:
		arm[side] = arm[side].slerp(to.arm[side], weight)
		elbow[side] = lerpf(elbow[side], to.elbow[side], weight)
		hand[side] = hand[side].slerp(to.hand[side], weight)
		leg[side] = leg[side].slerp(to.leg[side], weight)
		knee[side] = lerpf(knee[side], to.knee[side], weight)
		foot[side] = foot[side].slerp(to.foot[side], weight)


## Turns every part towards another pose, no faster than a body can.
func follow(to: PlayerPose, delta: float) -> void:
	hips = to.hips
	hips_turn = _turned(hips_turn, to.hips_turn, TRUNK_SPEED * delta)
	chest = _turned(chest, to.chest, TRUNK_SPEED * delta)
	head = _turned(head, to.head, HEAD_SPEED * delta)
	for side in 2:
		arm[side] = _turned(arm[side], to.arm[side], ARM_SPEED * delta)
		elbow[side] = move_toward(elbow[side], clampf(to.elbow[side], 0.0, MOST_BENT),
				ELBOW_SPEED * delta)
		hand[side] = _turned(hand[side], to.hand[side], HAND_SPEED * delta)
		leg[side] = _turned(leg[side], to.leg[side], LEG_SPEED * delta)
		knee[side] = move_toward(knee[side], clampf(to.knee[side], -MOST_BENT, 0.0),
				KNEE_SPEED * delta)
		foot[side] = _turned(foot[side], to.foot[side], FOOT_SPEED * delta)


static func _turned(from: Quaternion, to: Quaternion, most: float) -> Quaternion:
	var angle := from.angle_to(to)
	return to if angle <= most else from.slerp(to, most / angle).normalized()


func chest_basis() -> Basis:
	return Basis(hips_turn) * Basis(chest)


func chest_at() -> Vector3:
	return hips + Basis(hips_turn) * (PlayerMesh.CHEST_AT - PlayerMesh.HIPS_AT)


func head_at() -> Vector3:
	return chest_at() + chest_basis() * (PlayerMesh.HEAD_AT - PlayerMesh.CHEST_AT)


func shoulder_at(side: int) -> Vector3:
	return chest_at() + chest_basis() * shoulder_on_chest(side)


## Where a shoulder is as the chest sees it: it comes up with the arm.
func shoulder_on_chest(side: int) -> Vector3:
	var along := -Basis(arm[side]).y
	var raised := smoothstep(0.5, 2.9, acos(clampf(-along.y, -1.0, 1.0)))
	return PlayerMesh.joint(B.ARM_L + side * 2) - PlayerMesh.CHEST_AT + Vector3(
			-outward(side) * 0.018 * raised, SHOULDER_RISE * raised, SHOULDER_REACH * along.z)


func hip_at(side: int) -> Vector3:
	return hips + Basis(hips_turn) \
			* (PlayerMesh.joint(B.THIGH_L + side * 3) - PlayerMesh.HIPS_AT)


func knee_at(side: int) -> Vector3:
	return hip_at(side) - (Basis(hips_turn) * Basis(leg[side])).y * PlayerMesh.THIGH


func ankle_at(side: int) -> Vector3:
	var thigh := Basis(hips_turn) * Basis(leg[side])
	return hip_at(side) - thigh.y * PlayerMesh.THIGH \
			- (thigh * Basis(Vector3.RIGHT, knee[side])).y * PlayerMesh.SHIN


## Puts an ankle at `target` with the knee towards `knee_towards` and the foot
## turned as `sole` says, all in the figure's space.
func reach_leg(side: int, target: Vector3, knee_towards: Vector3, sole: Basis) -> void:
	solve(hip_at(side), target, knee_towards, PlayerMesh.THIGH, PlayerMesh.SHIN)
	leg[side] = (Basis(hips_turn).inverse() * solved_upper).get_rotation_quaternion()
	knee[side] = solved_bend
	var shin := solved_upper * Basis(Vector3.RIGHT, solved_bend)
	foot[side] = (shin.inverse() * sole).get_rotation_quaternion()


## A foot in the air hangs from its ankle: it is not lifted against the shin by
## more than `most` radians.
func loosen_foot(side: int, most: float, weight := 1.0) -> void:
	var up := foot_lift(side)
	var wanted := clampf(up, -FOOT_DOWN, most)
	if wanted != up:
		foot[side] = foot[side] * Quaternion(Vector3.RIGHT, (wanted - up) * weight)


## How far a foot is lifted against the shin; less than nothing if its toes
## point down.
func foot_lift(side: int) -> float:
	return asin(clampf(-Basis(foot[side]).z.y, -1.0, 1.0))


## Puts the middle of a hand at `target`, given in the figure's space, as far
## as `weight` goes.
func reach_arm(side: int, target: Vector3, elbow_towards: Vector3, weight := 1.0) -> void:
	var before := arm[side]
	var reaching := before
	# The shoulder moves with the arm, which changes what is left to reach.
	for i in 2:
		solve(shoulder_at(side), target, elbow_towards, PlayerMesh.UPPER_ARM,
				PlayerMesh.FOREARM + PlayerMesh.HAND)
		reaching = (chest_basis().inverse() * solved_upper * HALF_TURN).get_rotation_quaternion()
		arm[side] = reaching
	arm[side] = before.slerp(reaching, weight)
	elbow[side] = lerpf(elbow[side], -solved_bend, weight)


## Turns a hand until its palm is on the ground with the fingers towards
## `fingers`, as far as a wrist can.
func lay_hand(side: int, fingers: Vector3, weight := 1.0) -> void:
	var forearm := chest_basis() * Basis(arm[side]) * Basis(Vector3.RIGHT, elbow[side])
	var up_hand := -fingers.normalized()
	var across := Vector3.UP * outward(side)
	var wanted := (forearm.inverse() * Basis(across, up_hand, across.cross(up_hand))) \
			.get_rotation_quaternion()
	var angle := wanted.get_angle()
	hand[side] = hand[side].slerp(
			Quaternion.IDENTITY.slerp(wanted, minf(1.0, 1.35 / maxf(angle, 0.01))), weight)


## Turns the head towards a direction in the figure's space, no further than
## a neck allows, as far as `weight` goes.
func look(direction: Vector3, weight: float) -> void:
	var local := chest_basis().inverse() * direction.normalized()
	var turn := clampf(atan2(-local.x, -local.z), -1.15, 1.15)
	var up := clampf(asin(clampf(local.y, -1.0, 1.0)), -0.75, 0.6)
	# Behind him there is nothing to see without turning round.
	var seen := smoothstep(-0.95, -0.3, -local.z)
	head = head.slerp(Quaternion.from_euler(Vector3(up, turn, 0.0)), weight * seen)


## Bends arms and legs and, where that is not enough, raises the whole
## figure, so that nothing of it is under the ground.
func keep_above_ground() -> void:
	var trunk := Basis(hips_turn)
	var upper := chest_basis()
	var sunk := maxf(TRUNK_CLEARANCE - hips.y, TRUNK_CLEARANCE - chest_at().y)
	sunk = maxf(sunk, SHOULDER_CLEARANCE - head_at().y)
	for side in 2:
		var shoulder := shoulder_at(side)
		var turned := upper * Basis(arm[side])
		var elbow_place := shoulder - turned.y * PlayerMesh.UPPER_ARM
		var forearm := PlayerMesh.FOREARM + PlayerMesh.HAND
		var palm := elbow_place - (turned * Basis(Vector3.RIGHT, elbow[side])).y * forearm
		if palm.y < HAND_CLEARANCE:
			palm.y = HAND_CLEARANCE
			solve(shoulder, palm, (palm - shoulder).cross(turned.x), PlayerMesh.UPPER_ARM, forearm)
			arm[side] = (upper.inverse() * solved_upper * HALF_TURN).get_rotation_quaternion()
			elbow[side] = -solved_bend
			elbow_place = solved_joint
		sunk = maxf(sunk, maxf(SHOULDER_CLEARANCE - shoulder.y, ELBOW_CLEARANCE - elbow_place.y))

		var hip := hip_at(side)
		var thigh := trunk * Basis(leg[side])
		var knee_place := hip - thigh.y * PlayerMesh.THIGH
		var ankle := knee_place - (thigh * Basis(Vector3.RIGHT, knee[side])).y * PlayerMesh.SHIN
		if ankle.y < FOOT_CLEARANCE:
			ankle.y = FOOT_CLEARANCE
			solve(hip, ankle, thigh.x.cross(ankle - hip), PlayerMesh.THIGH, PlayerMesh.SHIN)
			leg[side] = (trunk.inverse() * solved_upper).get_rotation_quaternion()
			knee[side] = solved_bend
			knee_place = solved_joint
			# A knee that is as bent as it goes lifts the foot no further.
			sunk = maxf(sunk, FOOT_CLEARANCE - ankle_at(side).y)
		sunk = maxf(sunk, KNEE_CLEARANCE - knee_place.y)
	if sunk > 0.0:
		hips.y += sunk


## Bends a limb of two parts so that it reaches from `root` to `target` with
## its middle joint pointing towards `bend_towards`.
func solve(root: Vector3, target: Vector3, bend_towards: Vector3, upper: float,
		lower: float) -> void:
	var to := target - root
	var length := to.length()
	var along := to / length if length > 1e-5 else Vector3.DOWN
	var nearest := sqrt(upper * upper + lower * lower + 2.0 * upper * lower * cos(MOST_BENT))
	var distance := clampf(length, nearest, (upper + lower) * 0.999)
	var bend := bend_towards - along * bend_towards.dot(along)
	if bend.length_squared() < 1e-6:
		bend = Vector3.FORWARD - along * Vector3.FORWARD.dot(along)
	bend = bend.normalized()
	var reach := (upper * upper - lower * lower + distance * distance) / (2.0 * distance)
	var out := sqrt(maxf(upper * upper - reach * reach, 0.0))
	solved_joint = root + along * reach + bend * out
	var hinge := along.cross(bend)
	var up_1 := (root - solved_joint).normalized()
	var up_2 := (solved_joint - (root + along * distance)).normalized()
	solved_upper = Basis(hinge, up_1, hinge.cross(up_1))
	solved_bend = atan2(up_1.cross(up_2).dot(hinge), up_1.dot(up_2))
