# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerView
extends Node3D
## The figure of one player and its movement. Nothing is played back from a
## recording: every frame the pose is worked out from what the simulation
## says about the player. He stands, walks, runs and sprints with steps as
## long as the ground he covers, leans into turns and sprints, swings a leg
## for a pass or a shot, slides, dives, falls and gets up again, hangs his
## head when he is tired and throws his arms up after a goal.
##
## The figure looks along its negative z axis. Legs and reaching arms are
## placed by their feet and hands; everything else is turned joint by joint.

const B = PlayerMesh.Bone
const H = PlayerMesh.Helper

const SKIN_TONES: Array[Color] = [
	Color(0.87, 0.68, 0.57), Color(0.78, 0.57, 0.43), Color(0.6, 0.42, 0.3),
	Color(0.4, 0.27, 0.19), Color(0.83, 0.62, 0.48)]
const HAIR_COLOURS: Array[Color] = [
	Color(0.13, 0.1, 0.08), Color(0.32, 0.21, 0.11), Color(0.78, 0.62, 0.32),
	Color(0.06, 0.06, 0.07), Color(0.5, 0.27, 0.13)]
const EYE_COLOURS: Array[Color] = [
	Color(0.32, 0.2, 0.12), Color(0.36, 0.45, 0.52), Color(0.24, 0.14, 0.08),
	Color(0.2, 0.12, 0.08), Color(0.38, 0.4, 0.26)]
const BOOT_COLOURS: Array[Color] = [
	Color(0.1, 0.1, 0.12), Color(0.93, 0.93, 0.9), Color(0.95, 0.5, 0.1),
	Color(0.12, 0.12, 0.14), Color(0.2, 0.75, 0.7)]
const GLOVES := Color(0.95, 0.95, 0.93)

## Height of the hip joints of a player who stands, with knees not quite
## straight.
const STAND_HIP := 0.914
## The pelvis turns about a point this far above the hip joints.
const PELVIS_RISE := 0.04
## Half the distance between the feet of a player who stands.
const STANCE := 0.105
## Furthest a planted foot travels under the body in one step.
const MAX_TRAVEL := 0.8
## How far the heel comes off the ground before the foot leaves it.
const HEEL_RAISE := 0.09
const TOE_OFF := 0.55
const KICK_SECONDS := 0.42
const PASS_SECONDS := 0.32
const THROW_SECONDS := 0.4
## Seconds it takes to get back on his feet at the end of his time down.
const GET_UP_SECONDS := 0.42
## How far the middle of a hand, an elbow, a foot and a knee stay above the
## ground when he is down.
const HAND_CLEARANCE := 0.04
const ELBOW_CLEARANCE := 0.05
const FOOT_CLEARANCE := 0.055
const KNEE_CLEARANCE := 0.065
const SHOULDER_CLEARANCE := 0.08
const TRUNK_CLEARANCE := 0.12
## Turns the result of `_solve` into an arm: an elbow bends the other way
## than a knee.
const HALF_TURN := Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0))

const KICK_TIMES: Array[float] = [0.0, 0.06, 0.15, 0.24, 0.42]
const KICK_THIGH: Array[float] = [-0.45, 0.35, 1.2, 0.9, 0.0]
const KICK_KNEE: Array[float] = [-1.15, -0.45, -0.05, -0.25, -0.5]
const PASS_TIMES: Array[float] = [0.0, 0.05, 0.13, 0.2, 0.32]
const PASS_THIGH: Array[float] = [-0.25, 0.2, 0.65, 0.5, 0.0]
const PASS_KNEE: Array[float] = [-0.7, -0.3, -0.1, -0.2, -0.4]
const THROW_TIMES: Array[float] = [0.0, 0.1, 0.2, 0.4]
const THROW_FLEX: Array[float] = [2.7, 2.3, 0.9, 0.2]
const THROW_ELBOW: Array[float] = [1.0, 0.6, 0.1, 0.3]

enum Ground { NONE, SLIDE, DIVE, FALL }

## A pose of the whole figure: where the pelvis is, and how every part is
## turned against the part it hangs on.
class Pose:
	extends RefCounted
	var hips := Vector3.ZERO
	var hips_turn := Quaternion.IDENTITY
	var chest := Quaternion.IDENTITY
	var head := Quaternion.IDENTITY
	var arm: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var elbow: Array[float] = [0.0, 0.0]
	var hand: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var leg: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var knee: Array[float] = [0.0, 0.0]
	var foot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]

	func blend(to: Pose, weight: float) -> void:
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


static var _shadow_material: ShaderMaterial
static var _shadow_mesh: PlaneMesh
static var _marker_mesh: ArrayMesh

## Stride as a share of one full cycle of two steps, from 0 to 1. The left
## foot lands at 0, the right foot at 0.5.
var stride_phase := 0.0
## Share of a cycle a foot spends on the ground at the current speed.
var stride_duty := 0.6

var _skeleton := Skeleton3D.new()
var _body := MeshInstance3D.new()
var _head := MeshInstance3D.new()
var _hair: MeshInstance3D
var _has_tail := false
var _tail_swing := Vector3.ZERO
var _marker := MeshInstance3D.new()
var _shadow := MeshInstance3D.new()
var _keeper := false
## 0 kicks with the left foot, 1 with the right.
var _kicking_side := 1
var _offset := 0.0
var _time := 0.0
var _smooth_velocity := Vector3.ZERO
## Lean of the body from speeding up, braking and turning: x to his right,
## y forward.
var _lean := Vector2.ZERO
var _tired := 0.0
## A player who was sent off hangs his head.
var _sulk := 0.0
var _holding := false
var _hold := 0.0
var _wind_up := 0.0
var _kick_time := -1.0
var _kick_power := 0.0
var _kick_is_pass := false
var _throw_time := -1.0
var _cheer_left := 0.0
var _cheer_length := 1.0
var _cheer_big := true
var _ground := Ground.NONE
var _ground_side := 1.0
var _fall_time := 0.0
var _up := Pose.new()
var _down := Pose.new()
## Where the joints ended up, in the figure's own space.
var _ankle: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _knee_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hand: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _planted: Array[bool] = [true, true]
var _chest_basis := Basis.IDENTITY
var _chest_at := Vector3.ZERO
var _hips_basis := Basis.IDENTITY
var _ik_upper := Basis.IDENTITY
var _ik_bend := 0.0
var _ik_mid := Vector3.ZERO
var _path_along := 0.0
var _path_height := 0.0
var _path_pitch := 0.0


## `variant` picks skin, hair and boots, so that players can be told apart.
## Socks take the colour of the shirt unless one is given. A `number` above
## 0 is written on the back. A `keeper` wears long sleeves and gloves.
func setup(shirt: Color, shorts: Color, variant: int, number := 0, keeper := false,
		socks := Color(0, 0, 0, 0)) -> void:
	_keeper = keeper
	_kicking_side = 0 if variant % 4 == 3 else 1
	_offset = variant * 1.7
	stride_phase = fposmod(variant * 0.37, 1.0)
	for bone in int(H.END):
		_skeleton.add_bone(PlayerMesh.bone_name(bone))
		var rest := Transform3D(Basis.IDENTITY, PlayerMesh.joint(bone))
		_skeleton.set_bone_rest(bone, rest)
		_skeleton.set_bone_pose(bone, rest)
	add_child(_skeleton)
	_hang(_body, PlayerMesh.body(PlayerLook.is_woman(variant), keeper), _body_colours(shirt,
			shorts, socks if socks.a > 0.0 else shirt, variant, number))
	var face := PlayerLook.face(variant)
	var head := PlayerMesh.head_material(face)
	head.set_shader_parameter("skin", PlayerLook.skin(variant))
	head.set_shader_parameter("hair", PlayerLook.hair(variant))
	head.set_shader_parameter("iris", PlayerLook.eyes(variant))
	var style := PlayerLook.hair_style(variant)
	head.set_shader_parameter("fringe", 0.0 if style == PlayerMesh.Hair.BALD else 1.0)
	_hang(_head, PlayerMesh.head(face), head)
	if style != PlayerMesh.Hair.BALD:
		var hair := PlayerMesh.hair_material(style)
		hair.set_shader_parameter("hair", PlayerLook.hair(variant))
		_hair = MeshInstance3D.new()
		_hang(_hair, PlayerMesh.hair(style), hair)
		_has_tail = style == PlayerMesh.Hair.LONG

	_shadow.mesh = _shared_shadow_mesh()
	_shadow.material_override = _shared_shadow_material()
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position.y = 0.012
	add_child(_shadow)
	_marker.mesh = _shared_marker_mesh()
	_marker.position.y = 0.02
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	add_child(_marker)
	_stand(_up)
	_apply(_up)


## Hangs a part of the figure on the bones.
func _hang(part: MeshInstance3D, mesh: Mesh, material: Material) -> void:
	part.mesh = mesh
	part.material_override = material
	part.custom_aabb = AABB(Vector3(-1.6, -0.3, -1.6), Vector3(3.2, 2.9, 3.2))
	part.skin = PlayerMesh.skin()
	_skeleton.add_child(part)
	part.skeleton = NodePath("..")


## The material of the body in the colours of a kit. Stripes and number take
## a colour that can be told from the cloth they are on.
func _body_colours(shirt: Color, shorts: Color, socks: Color, variant: int,
		number: int) -> ShaderMaterial:
	var light := Color(0.96, 0.96, 0.94)
	var dark := Color(0.1, 0.1, 0.14)
	var trim := light if shirt.get_luminance() < 0.55 else dark
	var boots := PlayerLook.boots(variant)
	var material := PlayerMesh.body_material()
	var colours := {
		"shirt": shirt, "shirt_trim": trim, "number_colour": trim, "shorts": shorts,
		"shorts_trim": shirt if TeamData.colour_distance(shirt, shorts) > 0.35 else trim,
		"socks": socks, "socks_trim": light if socks.get_luminance() < 0.55 else dark,
		"skin": PlayerLook.skin(variant), "boots": boots,
		"boots_trim": light if boots.get_luminance() < 0.4 else dark, "gloves": GLOVES}
	for key: String in colours:
		material.set_shader_parameter(key, colours[key])
	if number > 0:
		var shown := clampi(number, 1, 99)
		material.set_shader_parameter("number",
				Vector2(floorf(shown / 10.0) if shown > 9 else -1.0, shown % 10))
	return material


## Shows or hides the ring that marks a player controlled by a human.
func set_marker(shown: bool, colour := Color.WHITE) -> void:
	_marker.visible = shown
	if not shown:
		return
	var material := _marker.material_override as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_marker.material_override = material
	material.albedo_color = colour


## Tells a goalkeeper that he has the ball in his hands.
func set_holding(holding: bool) -> void:
	_holding = holding


## Swings the kicking leg through the ball. `power` runs from 0 to 1; a
## `side_foot` kick is the short push of a pass.
func play_kick(power := 0.7, side_foot := false) -> void:
	_kick_time = 0.0
	_kick_power = clampf(power, 0.0, 1.0)
	_kick_is_pass = side_foot


## A goalkeeper throws the ball out with one arm.
func play_throw() -> void:
	_throw_time = 0.0


## Arms up after a goal. The scorer jumps as well; the others, with `big`
## off, raise a fist.
func play_celebration(seconds := 2.3, big := true) -> void:
	_cheer_left = seconds
	_cheer_length = seconds
	_cheer_big = big


## Where the ball is between the hands of a goalkeeper who holds it, in the
## space this view stands in.
func held_ball_position() -> Vector3:
	return transform * ((_hand[0] + _hand[1]) * 0.5)


## Where the ankle of the left (0) or right (1) foot is, in the space this
## view stands in.
func foot_position(side: int) -> Vector3:
	return transform * _ankle[side]


## True while that foot stands on the ground and carries the player.
func is_foot_planted(side: int) -> bool:
	return _planted[side]


## Where a bone's joint is, in the space this view stands in.
func joint_position(bone: int) -> Vector3:
	return transform * _skeleton.get_bone_pose_position(bone)


## The meshes the figure is made of, for whoever wants to measure it.
func figure_meshes() -> Array[Mesh]:
	var meshes: Array[Mesh] = []
	for part: Node in _skeleton.get_children():
		meshes.append((part as MeshInstance3D).mesh)
	return meshes


## A colour of his kit, or the digits of his number (tens, ones), by its name
## in player.gdshader.
func kit_setting(setting: String) -> Variant:
	return (_body.material_override as ShaderMaterial).get_shader_parameter(setting)


## Call every frame with where the player is drawn and which way he faces.
func show_player(at: Vector3, heading: Vector3, p: PlayerSim, delta: float) -> void:
	position = at
	rotation.y = atan2(-heading.x, -heading.z)
	_time += delta
	_follow_state(p, heading, delta)
	_pose_upright(p, heading, delta)
	var down := _ground_weight(p)
	if down > 0.0:
		_pose_ground(p)
		_up.blend(_down, down)
		_keep_above_ground(_up)
	_apply(_up)
	if _has_tail:
		_swing_tail(p, delta)
	_shadow.position = Vector3(_up.hips.x, 0.012, _up.hips.z)
	var spread := lerpf(1.0, 1.5, down)
	_shadow.scale = Vector3(spread, 1.0, spread)


## A pony tail streams back with speed and sways with every step.
func _swing_tail(p: PlayerSim, delta: float) -> void:
	var speed := minf(p.velocity.length(), 8.0)
	var wanted := -(basis.inverse() * p.velocity).limit_length(8.0) * 0.011
	wanted.x += 0.006 * speed * sin(TAU * stride_phase)
	wanted.y += 0.004 * speed * (1.0 + sin(2.0 * TAU * stride_phase))
	_tail_swing = _tail_swing.lerp(wanted, 1.0 - exp(-9.0 * delta))
	(_hair.material_override as ShaderMaterial).set_shader_parameter("swing", _tail_swing)


# --- what he is doing -----------------------------------------------------------

func _follow_state(p: PlayerSim, heading: Vector3, delta: float) -> void:
	var right := Vector3(-heading.z, 0.0, heading.x)
	if p.slide_time > 0.0:
		_ground = Ground.SLIDE
	elif p.dive_time > 0.0:
		if _ground != Ground.DIVE and p.velocity.length() > 0.3:
			_ground_side = 1.0 if p.velocity.dot(right) >= 0.0 else -1.0
		_ground = Ground.DIVE
	elif p.down_time > 0.0:
		if _ground == Ground.NONE:
			_ground = Ground.FALL
			_fall_time = 0.0
		_fall_time += delta
	else:
		_ground = Ground.NONE

	var change := p.velocity - _smooth_velocity
	_smooth_velocity += change * (1.0 - exp(-8.0 * delta))
	var wanted := Vector2.ZERO
	if not p.is_busy() and not p.sent_off:
		wanted = Vector2(clampf(change.dot(right) * 0.2, -0.22, 0.22),
				clampf(change.dot(heading) * 0.16, -0.16, 0.2))
	_lean = _lean.lerp(wanted, 1.0 - exp(-10.0 * delta))
	var tired := 0.0 if p.sent_off else smoothstep(0.4, 0.1, p.stamina)
	_tired = move_toward(_tired, tired, delta * 0.8)
	_sulk = move_toward(_sulk, 1.0 if p.sent_off else 0.0, delta * 2.0)
	_hold = move_toward(_hold, 1.0 if _holding else 0.0, delta * 9.0)
	var winding := p.pending_action != PlayerCommand.Action.NONE and _kick_time < 0.0 \
			and p.velocity.length() < 3.0 and not _holding
	_wind_up = move_toward(_wind_up, 0.8 if winding else 0.0, delta * (7.0 if winding else 12.0))
	if _kick_time >= 0.0:
		_kick_time += delta
		if _kick_time > (PASS_SECONDS if _kick_is_pass else KICK_SECONDS):
			_kick_time = -1.0
	if _throw_time >= 0.0:
		_throw_time += delta
		if _throw_time > THROW_SECONDS:
			_throw_time = -1.0
	if _cheer_left > 0.0:
		_cheer_left -= delta
		if p.auto_move or p.is_busy():
			_cheer_left = minf(_cheer_left, 0.25)


## How much of the pose is the one on the ground, from 0 to 1.
func _ground_weight(p: PlayerSim) -> float:
	match _ground:
		Ground.SLIDE:
			if p.slide_time > 0.0:
				return smoothstep(0.0, 0.12, PlayerSim.SLIDE_SECONDS - p.slide_time)
			return smoothstep(0.0, GET_UP_SECONDS, p.down_time)
		Ground.DIVE:
			if p.dive_time > 0.0:
				return 1.0
			return smoothstep(0.0, GET_UP_SECONDS, p.down_time)
		Ground.FALL:
			return minf(smoothstep(0.0, 0.24, _fall_time),
					smoothstep(0.0, GET_UP_SECONDS, p.down_time))
	return 0.0


# --- on his feet ------------------------------------------------------------------

func _pose_upright(p: PlayerSim, heading: Vector3, delta: float) -> void:
	var velocity := Vector3.ZERO if p.sent_off or p.is_busy() else p.velocity
	var forward_speed := velocity.dot(heading)
	var right_speed := velocity.z * heading.x - velocity.x * heading.z
	var speed := sqrt(forward_speed * forward_speed + right_speed * right_speed)
	var stride := Vector3.FORWARD
	if speed > 0.05:
		stride = Vector3(right_speed, 0.0, -forward_speed) / speed
	var moving := smoothstep(0.15, 1.0, speed)
	var run := smoothstep(2.2, 5.5, speed)
	var cheer := _cheer_weight()
	var still := 1.0 - smoothstep(0.3, 1.4, speed)
	var alert := still * (1.0 - _hold) if _keeper and not p.sent_off else 0.0
	var spent := smoothstep(0.5, 1.0, _tired) * still
	var kick := _kick_weight()

	# The faster he goes, the quicker and the longer the steps. A foot on the
	# ground travels back under the body exactly as fast as he moves forward.
	var period := clampf(0.98 - 0.07 * speed, 0.42, 0.95)
	var duty := clampf(0.62 - 0.045 * speed, 0.3, 0.62)
	var travel := speed * period * duty
	if travel > MAX_TRAVEL:
		duty = MAX_TRAVEL / (speed * period)
		travel = MAX_TRAVEL
	stride_phase = fposmod(stride_phase + delta / period, 1.0)
	stride_duty = duty
	var front := travel * 0.45
	var back := travel * 0.55
	var heel := HEEL_RAISE * minf(1.0, travel / 0.5)
	var lift := lerpf(0.06, 0.3, run) * moving
	var land := lerpf(0.25, -0.08, run) * moving

	# The hips ride as high as the legs can reach, and bob with every step.
	var reach := (PlayerMesh.THIGH + PlayerMesh.SHIN) * 0.992
	var hip_y := minf(STAND_HIP, PlayerMesh.ANKLE + sqrt(maxf(reach * reach - front * front, 0.01)))
	hip_y = minf(hip_y,
			PlayerMesh.ANKLE + heel + sqrt(maxf(reach * reach - back * back, 0.01)))
	var highest := lerpf(duty * 0.5, (duty + 0.5) * 0.5, run)
	hip_y += lerpf(0.012, 0.034, run) * moving * cos(2.0 * TAU * (stride_phase - highest))
	hip_y -= 0.05 * alert + 0.05 * spent
	var jump := 0.0
	if cheer > 0.0 and _cheer_big:
		var hop := fposmod((_cheer_length - _cheer_left) / 0.55, 1.0)
		jump = 0.26 * 4.0 * hop * (1.0 - hop) * cheer * still
		hip_y -= 0.05 * cheer * still * (1.0 - smoothstep(0.0, 0.15, hop))

	var beat := cos(TAU * stride_phase)
	var lean := 0.03 + 0.017 * forward_speed + _lean.y + 0.12 * _tired
	lean += 0.5 * spent + 0.12 * alert + 0.05 * _sulk
	lean -= 0.16 * kick * (0.0 if _kick_is_pass else _kick_power)
	var breath := sin(_time * lerpf(1.7, 5.5, _tired) + _offset) * lerpf(0.012, 0.035, _tired)
	var twist := lerpf(0.06, 0.14, run) * moving * beat
	_up.hips = Vector3(0.5 * hip_y * sin(_lean.x) + 0.008 * sin(_time * 0.7 + _offset) * still,
			hip_y + PELVIS_RISE + jump, 0.0)
	_up.hips_turn = Quaternion.from_euler(Vector3(-lean * 0.35, -twist, -_lean.x * 0.6))
	_hips_basis = Basis(_up.hips_turn)
	_up.chest = Quaternion.from_euler(Vector3(-lean * 0.65 - breath, twist * 2.0, _lean.x * 0.25))
	_up.head = Quaternion.from_euler(Vector3(
			lean * 0.8 - 0.35 * _tired - 0.45 * _sulk + 0.3 * cheer, -twist, 0.0))
	_chest_basis = _hips_basis * Basis(_up.chest)
	_chest_at = _up.hips + _hips_basis * (PlayerMesh.CHEST_AT - PlayerMesh.HIPS_AT)

	for side in 2:
		var outward := -1.0 if side == 0 else 1.0
		var phi := fposmod(stride_phase + 0.5 * side, 1.0)
		_foot_path(phi, duty, front, back, heel, lift, land)
		_planted[side] = phi < duty or speed < 0.05
		var apart := lerpf(STANCE, 0.06, run) + 0.07 * alert + 0.03 * spent
		var target := Vector3(outward * apart, PlayerMesh.ANKLE + _path_height, 0.0) \
				+ stride * _path_along
		target.y += maxf(0.0, jump - 0.04)
		var leg_bone: int = B.THIGH_L + side * 3
		var hip := _up.hips + _hips_basis * (PlayerMesh.joint(leg_bone) - PlayerMesh.HIPS_AT)
		_solve(hip, target, Vector3(outward * 0.18, 0.0, -1.0) + stride * 0.4,
				PlayerMesh.THIGH, PlayerMesh.SHIN)
		_up.leg[side] = (_hips_basis.inverse() * _ik_upper).get_rotation_quaternion()
		_up.knee[side] = _ik_bend
		var shin := _ik_upper * Basis(Vector3.RIGHT, _ik_bend)
		var flat := Basis(Vector3.UP, -outward * lerpf(0.24, 0.06, moving)) \
				* Basis(Vector3.RIGHT, _path_pitch)
		_up.foot[side] = (shin.inverse() * flat).get_rotation_quaternion()
		_knee_at[side] = _ik_mid

		# The arm swings against the leg on the other side.
		var swing := -beat if side == 0 else beat
		var pump := lerpf(0.32, 0.85, run) * moving * (1.0 - 0.45 * _tired)
		_up.arm[side] = Quaternion.from_euler(Vector3(swing * pump - 0.12 * run, 0.0,
				outward * (0.13 + 0.03 * run)))
		_up.elbow[side] = 0.26 + lerpf(0.1, 1.28, run) * moving + swing * 0.25 * run
		# Loose wrists: they hang in a little and trail behind the swing.
		var trail := sin(TAU * stride_phase) * (-1.0 if side == 0 else 1.0)
		_up.hand[side] = Quaternion.from_euler(Vector3(0.12 + 0.16 * trail * moving, 0.0,
				-outward * (0.14 + 0.1 * run)))

	for side in 2:
		var outward := -1.0 if side == 0 else 1.0
		if alert > 0.0:
			_turn_arm(side, 0.5, outward * 0.55, 0.95, alert)
			_up.hand[side] = _up.hand[side].slerp(
					Quaternion.from_euler(Vector3(0.1, outward * 0.5, outward * 0.25)), alert)
		if spent > 0.0:
			# Hands on his knees.
			_reach_arm(side, _knee_at[side] + Vector3(outward * 0.02, 0.07, -0.05),
					Vector3(outward, 0.3, 0.6), spent)
		if cheer > 0.0:
			var wave := sin(_time * 11.0 + side * 1.3) * 0.18
			_up.hand[side] = _up.hand[side].slerp(
					Quaternion.from_euler(Vector3(0.0, 0.0, outward * (0.25 + wave))), cheer)
			if _cheer_big:
				_turn_arm(side, 2.75 + wave, outward * 0.42, 0.25, cheer)
			elif side == _kicking_side:
				_turn_arm(side, 2.6 + wave, outward * 0.25, 0.9 + wave, cheer)
		if _hold > 0.0:
			_reach_arm(side, Vector3(outward * 0.12, 1.1, -0.34), Vector3(outward, -0.6, 0.5),
					_hold)
			_up.hand[side] = _up.hand[side].slerp(
					Quaternion.from_euler(Vector3(0.15, 0.0, -outward * 0.2)), _hold)
	if kick > 0.0 or _wind_up > 0.0:
		_pose_kick(kick)
	if _throw_time >= 0.0:
		var weight := minf(smoothstep(0.0, 0.05, _throw_time),
				1.0 - smoothstep(THROW_SECONDS - 0.12, THROW_SECONDS, _throw_time))
		_turn_arm(_kicking_side, _key(_throw_time, THROW_TIMES, THROW_FLEX),
				0.25 if _kicking_side == 1 else -0.25,
				_key(_throw_time, THROW_TIMES, THROW_ELBOW), weight)


## Where the ankle is at one point of a step, measured along the stride from
## under the hips, with its height above standing and the tilt of the foot.
func _foot_path(phi: float, duty: float, front: float, back: float, heel: float,
		lift: float, land: float) -> void:
	var toe := TOE_OFF * heel / HEEL_RAISE
	if phi < duty:
		var s := phi / duty
		var leaving := smoothstep(0.5, 1.0, s)
		_path_along = lerpf(front, -back, s)
		_path_height = heel * leaving
		_path_pitch = land * (1.0 - smoothstep(0.0, 0.3, s)) - toe * leaving
		return
	var u := (phi - duty) / (1.0 - duty)
	var slope := -(front + back) * (1.0 - duty) / duty * 0.6
	var u2 := u * u
	var u3 := u2 * u
	_path_along = (2.0 * u3 - 3.0 * u2 + 1.0) * -back + (u3 - 2.0 * u2 + u) * slope \
			+ (3.0 * u2 - 2.0 * u3) * front + (u3 - u2) * slope
	_path_height = heel * (1.0 - smoothstep(0.0, 0.3, u)) + lift * sin(PI * pow(u, 0.8))
	_path_pitch = -toe * (1.0 - smoothstep(0.0, 0.45, u)) - 1.6 * lift * sin(PI * u) * (1.0 - u) \
			+ land * smoothstep(0.75, 1.0, u)


func _pose_kick(kick: float) -> void:
	var side := _kicking_side
	var outward := -1.0 if side == 0 else 1.0
	var thigh := -0.55
	var knee := -1.1
	var weight := _wind_up * (1.0 - kick)
	if kick > 0.0:
		var strength := 0.6 + 0.4 * _kick_power
		if _kick_is_pass:
			thigh = _key(_kick_time, PASS_TIMES, PASS_THIGH) * strength
			knee = _key(_kick_time, PASS_TIMES, PASS_KNEE)
		else:
			thigh = _key(_kick_time, KICK_TIMES, KICK_THIGH) * strength
			knee = _key(_kick_time, KICK_TIMES, KICK_KNEE)
		weight = maxf(weight, kick)
	# A pass is pushed with the inside of the foot: the leg is turned out.
	var turn_out := -outward * (0.6 if _kick_is_pass else 0.15)
	var swung := Quaternion.from_euler(Vector3(thigh, turn_out, outward * 0.06))
	_up.leg[side] = _up.leg[side].slerp(swung, weight)
	_up.knee[side] = lerpf(_up.knee[side], knee, weight)
	_up.foot[side] = _up.foot[side].slerp(Quaternion.from_euler(
			Vector3(0.1 if _kick_is_pass else -0.35, 0.0, 0.0)), weight)
	_planted[side] = _planted[side] and weight < 0.05
	_turn_arm(side, -0.7, outward * 0.45, 0.4, weight * 0.8)
	_turn_arm(1 - side, 0.55, -outward * 0.8, 0.5, weight * 0.8)


func _kick_weight() -> float:
	if _kick_time < 0.0:
		return 0.0
	var length := PASS_SECONDS if _kick_is_pass else KICK_SECONDS
	return minf(smoothstep(0.0, 0.035, _kick_time),
			1.0 - smoothstep(length - 0.18, length, _kick_time))


func _cheer_weight() -> float:
	if _cheer_left <= 0.0:
		return 0.0
	return minf(smoothstep(0.0, 0.25, _cheer_length - _cheer_left),
			smoothstep(0.0, 0.25, _cheer_left))


## Turns an arm joint by joint: `flex` swings it forward and up, `abduct`
## away from the body (positive is to his right), `elbow` bends it.
func _turn_arm(side: int, flex: float, abduct: float, elbow: float, weight: float) -> void:
	_up.arm[side] = _up.arm[side].slerp(Quaternion.from_euler(Vector3(flex, 0.0, abduct)), weight)
	_up.elbow[side] = lerpf(_up.elbow[side], elbow, weight)


## Puts a hand at `target`, given in the figure's space.
func _reach_arm(side: int, target: Vector3, elbow_towards: Vector3, weight: float) -> void:
	var arm_bone: int = B.ARM_L + side * 2
	var shoulder := _chest_at + _chest_basis * (PlayerMesh.joint(arm_bone) - PlayerMesh.CHEST_AT)
	_solve(shoulder, target, elbow_towards, PlayerMesh.UPPER_ARM,
			PlayerMesh.FOREARM + PlayerMesh.HAND)
	_up.arm[side] = _up.arm[side].slerp(
			(_chest_basis.inverse() * _ik_upper * HALF_TURN).get_rotation_quaternion(), weight)
	_up.elbow[side] = lerpf(_up.elbow[side], -_ik_bend, weight)


# --- on the ground ----------------------------------------------------------------

func _pose_ground(p: PlayerSim) -> void:
	match _ground:
		Ground.SLIDE:
			_pose_slide()
		Ground.DIVE:
			_pose_dive(p)
		_:
			_pose_fall()


## Feet first, leaning back on one hand, the other leg folded under.
func _pose_slide() -> void:
	var lead := _kicking_side
	var m := 1.0 if lead == 1 else -1.0
	_down.hips = Vector3(-m * 0.05, 0.2, 0.22)
	_down.hips_turn = Quaternion.from_euler(Vector3(1.05, 0.0, m * 0.3))
	_down.chest = Quaternion.from_euler(Vector3(-0.38, m * 0.2, 0.0))
	_down.head = Quaternion.from_euler(Vector3(-0.5, 0.0, 0.0))
	_down.leg[lead] = Quaternion.from_euler(Vector3(0.5, 0.0, m * 0.1))
	_down.knee[lead] = -0.08
	_down.foot[lead] = Quaternion.from_euler(Vector3(0.3, 0.0, 0.0))
	_down.leg[1 - lead] = Quaternion.from_euler(Vector3(0.95, 0.0, -m * 0.55))
	_down.knee[1 - lead] = -1.75
	_down.foot[1 - lead] = Quaternion.from_euler(Vector3(-0.4, 0.0, 0.0))
	_down.arm[1 - lead] = Quaternion.from_euler(Vector3(-1.05, 0.0, -m * 0.35))
	_down.elbow[1 - lead] = 0.15
	_down.arm[lead] = Quaternion.from_euler(Vector3(0.5, 0.0, m * 0.7))
	_down.elbow[lead] = 0.6
	_down.hand[lead] = Quaternion.from_euler(Vector3(0.0, 0.0, m * 0.3))
	_lay_hand(1 - lead, Vector3(-m * 0.5, 0.0, 0.8))


## A goalkeeper throws himself to one side, arms first, and lands on it.
func _pose_dive(p: PlayerSim) -> void:
	var m := _ground_side
	var low := 1 if m > 0.0 else 0
	var t := 1.0
	if p.dive_time > 0.0:
		t = 1.0 - clampf(p.dive_time / PlayerSim.DIVE_SECONDS, 0.0, 1.0)
	var roll := lerpf(0.0, 1.47, 1.0 - (1.0 - t) * (1.0 - t))
	var height := lerpf(STAND_HIP, 0.2, smoothstep(0.3, 1.0, t)) \
			+ 0.14 * sin(PI * minf(t / 0.7, 1.0))
	var stretch := smoothstep(0.0, 0.35, t)
	_down.hips = Vector3(-m * 0.28 * stretch, height, 0.0)
	_down.hips_turn = Quaternion.from_euler(Vector3(0.0, 0.0, -m * roll))
	# In the air he is stretched out; on the ground his shoulder lies on it.
	var side_bend := lerpf(-0.14, 0.2, smoothstep(0.6, 1.0, t)) * stretch
	_down.chest = Quaternion.from_euler(Vector3(-0.1, 0.0, m * side_bend))
	_down.head = Quaternion.from_euler(Vector3(-0.15, 0.0, m * 0.25 * stretch))
	for side in 2:
		var outward := -1.0 if side == 0 else 1.0
		var closing := lerpf(0.1, -0.3, _hold)
		_down.arm[side] = Quaternion.from_euler(
				Vector3(lerpf(0.4, 2.95, stretch), 0.0, outward * closing))
		_down.elbow[side] = lerpf(0.9, 0.12, stretch)
		_down.hand[side] = Quaternion.from_euler(Vector3(0.0, 0.0, outward * 0.25))
	_down.leg[low] = Quaternion.from_euler(Vector3(0.1, 0.0, 0.0))
	_down.knee[low] = -0.18
	_down.leg[1 - low] = Quaternion.from_euler(Vector3(0.55 * stretch, 0.0, 0.0))
	_down.knee[1 - low] = -0.85 * stretch
	_down.foot[0] = Quaternion.from_euler(Vector3(-0.5, 0.0, 0.0))
	_down.foot[1] = _down.foot[0]


## Brought down: he lands on his front, propped on his hands.
func _pose_fall() -> void:
	_down.hips = Vector3(0.0, 0.2, -0.35)
	_down.hips_turn = Quaternion.from_euler(Vector3(-1.38, 0.0, 0.0))
	_down.chest = Quaternion.from_euler(Vector3(0.28, 0.0, 0.0))
	_down.head = Quaternion.from_euler(Vector3(0.45, 0.0, 0.0))
	for side in 2:
		var outward := -1.0 if side == 0 else 1.0
		_reach_down(side, Vector3(outward * 0.24, HAND_CLEARANCE, -1.04 + 0.08 * side),
				Vector3(outward, -0.9, 0.3))
		_lay_hand(side, Vector3(-outward * 0.25, 0.0, -1.0))
		_down.leg[side] = Quaternion.from_euler(Vector3(0.02 + 0.1 * side, 0.0, outward * 0.12))
		_down.knee[side] = -0.2 - 0.35 * side
		_down.foot[side] = Quaternion.from_euler(Vector3(-0.7, 0.0, 0.0))


## Puts a hand of the pose on the ground at `target`, given in the figure's
## space.
func _reach_down(side: int, target: Vector3, elbow_towards: Vector3) -> void:
	var hips := Basis(_down.hips_turn)
	var chest := hips * Basis(_down.chest)
	var shoulder := _down.hips + hips * (PlayerMesh.CHEST_AT - PlayerMesh.HIPS_AT) \
			+ chest * (PlayerMesh.joint(B.ARM_L + side * 2) - PlayerMesh.CHEST_AT)
	_solve(shoulder, target, elbow_towards, PlayerMesh.UPPER_ARM,
			PlayerMesh.FOREARM + PlayerMesh.HAND)
	_down.arm[side] = (chest.inverse() * _ik_upper * HALF_TURN).get_rotation_quaternion()
	_down.elbow[side] = -_ik_bend


## Turns a hand of the pose until its palm is on the ground with the fingers
## towards `fingers`, as far as a wrist can.
func _lay_hand(side: int, fingers: Vector3) -> void:
	var outward := -1.0 if side == 0 else 1.0
	var forearm := Basis(_down.hips_turn) * Basis(_down.chest) * Basis(_down.arm[side]) \
			* Basis(Vector3.RIGHT, _down.elbow[side])
	var up_hand := -fingers.normalized()
	var across := Vector3.UP * outward
	var wanted := (forearm.inverse() * Basis(across, up_hand, across.cross(up_hand))) \
			.get_rotation_quaternion()
	var angle := wanted.get_angle()
	_down.hand[side] = Quaternion.IDENTITY.slerp(wanted, minf(1.0, 1.35 / maxf(angle, 0.01)))


## Bends arms and legs and, where that is not enough, raises the whole
## figure, so that nothing of a pose is under the ground.
func _keep_above_ground(pose: Pose) -> void:
	var hips := Basis(pose.hips_turn)
	var chest := hips * Basis(pose.chest)
	var chest_at := pose.hips + hips * (PlayerMesh.CHEST_AT - PlayerMesh.HIPS_AT)
	var sunk := maxf(TRUNK_CLEARANCE - pose.hips.y, TRUNK_CLEARANCE - chest_at.y)
	for side in 2:
		var arm_bone: int = B.ARM_L + side * 2
		var shoulder := chest_at + chest * (PlayerMesh.joint(arm_bone) - PlayerMesh.CHEST_AT)
		var arm := chest * Basis(pose.arm[side])
		var elbow := shoulder - arm.y * PlayerMesh.UPPER_ARM
		var forearm := PlayerMesh.FOREARM + PlayerMesh.HAND
		var hand := elbow - (arm * Basis(Vector3.RIGHT, pose.elbow[side])).y * forearm
		if hand.y < HAND_CLEARANCE:
			hand.y = HAND_CLEARANCE
			_solve(shoulder, hand, (hand - shoulder).cross(arm.x), PlayerMesh.UPPER_ARM, forearm)
			pose.arm[side] = (chest.inverse() * _ik_upper * HALF_TURN).get_rotation_quaternion()
			pose.elbow[side] = -_ik_bend
			elbow = _ik_mid
		sunk = maxf(sunk, maxf(SHOULDER_CLEARANCE - shoulder.y, ELBOW_CLEARANCE - elbow.y))

		var leg_bone: int = B.THIGH_L + side * 3
		var hip := pose.hips + hips * (PlayerMesh.joint(leg_bone) - PlayerMesh.HIPS_AT)
		var thigh := hips * Basis(pose.leg[side])
		var knee := hip - thigh.y * PlayerMesh.THIGH
		var ankle := knee - (thigh * Basis(Vector3.RIGHT, pose.knee[side])).y * PlayerMesh.SHIN
		if ankle.y < FOOT_CLEARANCE:
			ankle.y = FOOT_CLEARANCE
			_solve(hip, ankle, thigh.x.cross(ankle - hip), PlayerMesh.THIGH, PlayerMesh.SHIN)
			pose.leg[side] = (hips.inverse() * _ik_upper).get_rotation_quaternion()
			pose.knee[side] = _ik_bend
			knee = _ik_mid
		sunk = maxf(sunk, KNEE_CLEARANCE - knee.y)
	if sunk > 0.0:
		pose.hips.y += sunk


# --- from pose to bones -----------------------------------------------------------

func _stand(pose: Pose) -> void:
	pose.hips = PlayerMesh.HIPS_AT
	pose.hips_turn = Quaternion.IDENTITY
	pose.chest = Quaternion.IDENTITY
	pose.head = Quaternion.IDENTITY
	for side in 2:
		pose.arm[side] = Quaternion.IDENTITY
		pose.elbow[side] = 0.0
		pose.hand[side] = Quaternion.IDENTITY
		pose.leg[side] = Quaternion.IDENTITY
		pose.knee[side] = 0.0
		pose.foot[side] = Quaternion.IDENTITY


func _apply(pose: Pose) -> void:
	var hips := Transform3D(Basis(pose.hips_turn), pose.hips)
	var chest := hips * Transform3D(Basis(pose.chest), PlayerMesh.CHEST_AT - PlayerMesh.HIPS_AT)
	var head := chest * Transform3D(Basis(pose.head), PlayerMesh.HEAD_AT - PlayerMesh.CHEST_AT)
	_skeleton.set_bone_pose(B.HIPS, hips)
	_skeleton.set_bone_pose(B.CHEST, chest)
	_skeleton.set_bone_pose(B.HEAD, head)
	_skeleton.set_bone_pose(H.WAIST, _halfway(hips.basis, chest))
	_skeleton.set_bone_pose(H.NECK, _halfway(chest.basis, head))
	for side in 2:
		var outward := -1.0 if side == 0 else 1.0
		var arm_bone: int = B.ARM_L + side * 2
		var arm := chest * Transform3D(Basis(pose.arm[side]),
				PlayerMesh.joint(arm_bone) - PlayerMesh.CHEST_AT)
		var forearm := arm * Transform3D(Basis(Vector3.RIGHT, pose.elbow[side]),
				Vector3(0.0, -PlayerMesh.UPPER_ARM, 0.0))
		_skeleton.set_bone_pose(arm_bone, arm)
		_skeleton.set_bone_pose(arm_bone + 1, forearm)
		# The mesh is bound with the arms held out: the shoulder goes half the
		# way the arm has come from there.
		var unbound := Transform3D(arm.basis * PlayerMesh.arm_bind(outward).inverse(), arm.origin)
		_skeleton.set_bone_pose(H.SHOULDER_L + side, _halfway(chest.basis, unbound))
		_skeleton.set_bone_pose(H.ELBOW_L + side, _halfway(arm.basis, forearm))
		_skeleton.set_bone_pose(H.HAND_L + side,
				forearm * Transform3D(Basis(pose.hand[side]),
				Vector3(0.0, -PlayerMesh.FOREARM, 0.0)))
		_hand[side] = forearm * Vector3(0.0, -PlayerMesh.FOREARM - PlayerMesh.HAND, 0.0)

		var leg_bone: int = B.THIGH_L + side * 3
		var thigh := hips * Transform3D(Basis(pose.leg[side]),
				PlayerMesh.joint(leg_bone) - PlayerMesh.HIPS_AT)
		var shin := thigh * Transform3D(Basis(Vector3.RIGHT, pose.knee[side]),
				Vector3(0.0, -PlayerMesh.THIGH, 0.0))
		var foot := shin * Transform3D(Basis(pose.foot[side]),
				Vector3(0.0, -PlayerMesh.SHIN, 0.0))
		_skeleton.set_bone_pose(leg_bone, thigh)
		_skeleton.set_bone_pose(leg_bone + 1, shin)
		_skeleton.set_bone_pose(leg_bone + 2, foot)
		_skeleton.set_bone_pose(H.GROIN_L + side, _halfway(hips.basis, thigh))
		_skeleton.set_bone_pose(H.KNEE_L + side, _halfway(thigh.basis, shin))
		# With the heel off the ground the toes stay flat on it.
		var toe_bend := clampf(asin(clampf(foot.basis.z.y, -1.0, 1.0)), -0.1, 0.75)
		toe_bend *= smoothstep(0.34, 0.2, foot.origin.y) * maxf(foot.basis.y.y, 0.0)
		_skeleton.set_bone_pose(H.TOES_L + side, foot * Transform3D(
				Basis(Vector3.RIGHT, toe_bend),
				PlayerMesh.TOES * Vector3(outward, 1.0, 1.0)))
		_ankle[side] = foot.origin


## A part in the joint of `part`, turned half the way from `from` to it.
static func _halfway(from: Basis, part: Transform3D) -> Transform3D:
	return Transform3D(Basis(from.get_rotation_quaternion().slerp(
			part.basis.get_rotation_quaternion(), 0.5)), part.origin)


## Bends a limb of two parts so that it reaches from `root` to `target` with
## its middle joint pointing towards `bend_towards`. Leaves the turn of the
## upper part in `_ik_upper`, the bend of the joint in `_ik_bend` and the
## place of the joint in `_ik_mid`.
func _solve(root: Vector3, target: Vector3, bend_towards: Vector3, upper: float,
		lower: float) -> void:
	var to := target - root
	var length := to.length()
	var along := to / length if length > 1e-5 else Vector3.DOWN
	var distance := clampf(length, absf(upper - lower) + 0.01, (upper + lower) * 0.999)
	var bend := bend_towards - along * bend_towards.dot(along)
	if bend.length_squared() < 1e-6:
		bend = Vector3.FORWARD - along * Vector3.FORWARD.dot(along)
	bend = bend.normalized()
	var reach := (upper * upper - lower * lower + distance * distance) / (2.0 * distance)
	var out := sqrt(maxf(upper * upper - reach * reach, 0.0))
	_ik_mid = root + along * reach + bend * out
	var hinge := along.cross(bend)
	var up_1 := (root - _ik_mid).normalized()
	var up_2 := (_ik_mid - (root + along * distance)).normalized()
	_ik_upper = Basis(hinge, up_1, hinge.cross(up_1))
	_ik_bend = atan2(up_1.cross(up_2).dot(hinge), up_1.dot(up_2))


## Value at `time` on a line through the points (`times`, `values`).
func _key(time: float, times: Array[float], values: Array[float]) -> float:
	for i in times.size() - 1:
		if time <= times[i + 1]:
			var t := clampf((time - times[i]) / (times[i + 1] - times[i]), 0.0, 1.0)
			return lerpf(values[i], values[i + 1], t * t * (3.0 - 2.0 * t))
	return values[-1]


# --- shared resources -------------------------------------------------------------

static func _shared_shadow_mesh() -> PlaneMesh:
	if _shadow_mesh == null:
		_shadow_mesh = PlaneMesh.new()
		_shadow_mesh.size = Vector2(1.15, 1.15)
	return _shadow_mesh


static func _shared_shadow_material() -> ShaderMaterial:
	if _shadow_material == null:
		_shadow_material = BallView.blob_material(0.34)
	return _shadow_material


## A flat ring with a tip that shows which way the player faces.
static func _shared_marker_mesh() -> ArrayMesh:
	if _marker_mesh == null:
		var builder := MeshBuilder.new()
		var steps := 40
		for i in steps:
			var a := TAU * i / steps
			var b := TAU * (i + 1) / steps
			var from := Vector3(cos(a), 0.0, sin(a))
			var to := Vector3(cos(b), 0.0, sin(b))
			builder.quad(to * 0.5, to * 0.6, from * 0.6, from * 0.5, Color.WHITE)
		builder.triangle(Vector3(-0.13, 0.0, -0.66), Vector3(0.13, 0.0, -0.66),
				Vector3(0.0, 0.0, -0.84), Color.WHITE)
		_marker_mesh = builder.commit()
	return _marker_mesh
