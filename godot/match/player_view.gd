# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerView
extends Node3D
## The figure of one player and its movement. Nothing is played back from a
## recording: every frame the pose is worked out from what the simulation
## says about the player. He walks, runs and sprints with steps as long as
## the ground he covers, leans into turns and against his own speed when he
## brakes, keeps his eyes on the ball, and gets ready when it comes near.
##
## On top of that come the movements of PlayerMoves: a kick, a header, a
## challenge, a shove, a celebration (`play`, `celebrate`), and those that
## bring him to the ground: a slide, a dive, a fall the way he was knocked,
## and getting up again.
##
## The figure looks along its negative z axis. Legs and reaching arms are
## placed by their feet and hands; everything else is turned joint by joint.

const B = PlayerMesh.Bone
const H = PlayerMesh.Helper

const SKIN_TONES: Array[Color] = [
	Color(0.87, 0.68, 0.57), Color(0.78, 0.57, 0.43), Color(0.6, 0.42, 0.3),
	Color(0.4, 0.27, 0.19), Color(0.83, 0.62, 0.48)]
const HAIR_COLOURS: Array[Color] = [
	Color(0.5, 0.35, 0.18), Color(0.2, 0.13, 0.08), Color(0.09, 0.07, 0.06),
	Color(0.06, 0.055, 0.055), Color(0.3, 0.19, 0.1)]
const EYE_COLOURS: Array[Color] = [
	Color(0.32, 0.2, 0.12), Color(0.36, 0.45, 0.52), Color(0.24, 0.14, 0.08),
	Color(0.2, 0.12, 0.08), Color(0.38, 0.4, 0.26)]
const BOOT_COLOURS: Array[Color] = [
	Color(0.1, 0.1, 0.12), Color(0.93, 0.93, 0.9), Color(0.95, 0.5, 0.1),
	Color(0.12, 0.12, 0.14), Color(0.2, 0.75, 0.7)]
const GLOVES := Color(0.95, 0.95, 0.93)

## Socks in the colour of the shirt.
const AS_SHIRT := Color(0.0, 0.0, 0.0, 0.0)

## Height of the hip joints of a player who stands, with knees not quite
## straight.
const STAND_HIP := 0.914
## The pelvis turns about a point this far above the hip joints.
const PELVIS_RISE := 0.04
## Half the distance between the feet of a player who stands.
const STANCE := 0.105
## How people walk and run, at these speeds in metres per second: the steps
## they take in a second, the share of a stride a foot is on the ground, how
## much of the way it goes there is in front of the hips, and how far the knee
## bends (in degrees) while it carries them.
const GAIT_SPEEDS: Array[float] = [0.0, 1.4, 3.0, 5.0, 7.5, 9.0]
const GAIT_STEPS: Array[float] = [1.5, 2.05, 2.7, 3.1, 3.9, 4.3]
const GAIT_ON_GROUND: Array[float] = [0.64, 0.61, 0.36, 0.28, 0.22, 0.2]
const GAIT_IN_FRONT: Array[float] = [0.45, 0.4, 0.31, 0.27, 0.27, 0.27]
const GAIT_KNEE: Array[float] = [9.0, 17.0, 45.0, 49.0, 47.0, 45.0]
## Furthest a foot on the ground travels under the body, walking and running.
const MAX_TRAVEL := 0.8
const MAX_TRAVEL_RUNNING := 0.68
## How far the foot has rolled over the ball of the toes when it leaves the
## ground, walking and running, in radians.
const TOE_OFF := 0.8
const TOE_OFF_RUNNING := 0.98
## The ball of the foot in front of the ankle and below it, and the heel
## behind it.
const BALL_AHEAD := 0.105
const BALL_BELOW := 0.055
const HEEL_BEHIND := 0.045
## Toes bend no further, and a foot in the air comes up no further.
const TOES_BEND := 0.95
const FOOT_UP := 0.2
## A shin leans no further over a foot that is flat on the ground: then the
## heel comes up.
const SHIN_OVER_FOOT := 0.55
## Seconds a movement takes to come up and to fade away again.
const FADE_IN := 0.07
const FADE_OUT := 0.16
## A kick is there at once: the ball has already left.
const KICK_FADE_IN := 0.035
## The end of a movement on the ground runs over into running.
const UP_FADE := 0.14
## Nobody takes longer than this to get up.
const UP_SECONDS := 0.6
## From this force on a fall hurts, and he holds his shin for a while.
const HURTS := 0.55
## How far a goalkeeper reaches for a ball without diving.
const SAVE_SECONDS := 0.42
## The ball is worth getting ready for from this near.
const READY_DISTANCE := 7.0

enum Ground { NONE, SLIDE, DIVE, FALL }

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
var _variant := 0
var _speed := 0.0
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
## The movement he is in, how far, on which side, and how strongly.
var _act: PlayerMoves
var _act_name := &""
var _act_time := 0.0
## Seconds since it began.
var _act_age := 0.0
var _act_side := 1
var _act_strength := 1.0
## The pose he was in when a movement was cut short by the next.
var _before := PlayerPose.new()
var _before_left := 0.0
var _cheer: PlayerMoves
var _cheer_time := 0.0
var _cheer_left := 0.0
var _cheer_length := 1.0
## Where the ball is, for his eyes and hands, if anybody has said so.
var _ball := Vector3.ZERO
var _sees_ball := false
var _watch := 0.0
var _ready_for_it := 0.0
## A ball he puts his hands to without diving.
var _save_at := Vector3.ZERO
var _save_left := 0.0
var _gloomy := false
var _ground := Ground.NONE
var _fall: PlayerMoves
var _get_up: PlayerMoves
## The way he goes down, as an angle from the way he faces, and on which side.
var _way := 0.0
var _down_side := 1
var _lift := 0.0
var _hurt := false
var _fall_time := 0.0
var _last_down := 0.0
var _up := PlayerPose.new()
## The pose that is seen: it follows the one that is wanted.
var _seen := PlayerPose.new()
var _is_seen := false
var _was_down := 0.0
var _down := PlayerPose.new()
var _rising := PlayerPose.new()
## Where the joints ended up, in the figure's own space.
var _ankle: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _ball_of_foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hand: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _planted: Array[bool] = [true, true]
var _path_along := 0.0
var _path_height := 0.0
var _path_pitch := 0.0


## `variant` is the player's look: it picks his face, skin, hair and boots.
## Socks take the colour of the shirt unless one is given. A `number` above
## 0 is written on the back. A `keeper` wears long sleeves and gloves. The
## `age` shows in the face and in the hair.
func setup(shirt: Color, shorts: Color, variant: int, number := 0, keeper := false,
		socks := AS_SHIRT, age := float(PlayerData.USUAL_AGE)) -> void:
	_keeper = keeper
	_kicking_side = 0 if variant % 4 == 3 else 1
	_offset = variant * 1.7
	_variant = absi(variant)
	stride_phase = fposmod(variant * 0.37, 1.0)
	for bone in int(H.END):
		_skeleton.add_bone(PlayerMesh.bone_name(bone))
		var rest := Transform3D(Basis.IDENTITY, PlayerMesh.joint(bone))
		_skeleton.set_bone_rest(bone, rest)
		_skeleton.set_bone_pose(bone, rest)
	add_child(_skeleton)
	var face := PlayerFace.of(variant, age)
	_hang(_body, PlayerMesh.body(keeper), _body_colours(shirt,
			shorts, socks if socks.a > 0.0 else shirt, face, number))
	var style := PlayerLook.hair_style(variant)
	_hang(_head, FaceMaker.head(face), _head_colours(face, style != PlayerMesh.Hair.BALD))
	if style != PlayerMesh.Hair.BALD:
		var hair := PlayerMesh.hair_material(style)
		for key: String in ["hair", "grey", "receding"]:
			hair.set_shader_parameter(key, face.get(key))
		_hair = MeshInstance3D.new()
		_hang(_hair, FaceMaker.hair(face), hair)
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
	_apply(_up)


## Hangs a part of the figure on the bones.
func _hang(part: MeshInstance3D, mesh: Mesh, material: Material) -> void:
	part.mesh = mesh
	part.material_override = material
	part.custom_aabb = AABB(Vector3(-1.6, -0.3, -1.6), Vector3(3.2, 2.9, 3.2))
	part.skin = PlayerMesh.skin()
	_skeleton.add_child(part)
	part.skeleton = NodePath("..")


## The material of the head with everything about a face that is not its shape.
func _head_colours(face: PlayerFace, has_hair: bool) -> ShaderMaterial:
	var material := PlayerMesh.head_material()
	for key: String in ["skin", "hair", "grey", "receding", "beard_parts", "stubble", "brows",
			"freckles", "lips", "lined"]:
		material.set_shader_parameter(key, face.get(key))
	material.set_shader_parameter("iris", face.eyes)
	material.set_shader_parameter("fringe", float(has_hair))
	return material


## The material of the body in the colours of a kit. Stripes and number take
## a colour that can be told from the cloth they are on.
func _body_colours(shirt: Color, shorts: Color, socks: Color, face: PlayerFace,
		number: int) -> ShaderMaterial:
	var light := Color(0.96, 0.96, 0.94)
	var dark := Color(0.1, 0.1, 0.14)
	var trim := light if shirt.get_luminance() < 0.55 else dark
	var boots := PlayerLook.boots(face.look)
	var material := PlayerMesh.body_material()
	var colours := {
		"shirt": shirt, "shirt_trim": trim, "number_colour": trim, "shorts": shorts,
		"shorts_trim": shirt if TeamData.colour_distance(shirt, shorts) > 0.35 else trim,
		"socks": socks, "socks_trim": light if socks.get_luminance() < 0.55 else dark,
		"skin": face.skin, "boots": boots,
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


## Tells him where the ball is, so that his eyes, and a goalkeeper's hands,
## can follow it. Call it before `show_player`, or `forget_ball` once.
func watch(ball: Vector3) -> void:
	_ball = ball
	_sees_ball = true


func forget_ball() -> void:
	_sees_ball = false


## Lets him hang his head, as somebody does who has been sent off.
func set_gloomy(gloomy: bool) -> void:
	_gloomy = gloomy


## Starts one of the movements of PlayerMoves. `side` is the one that leads,
## 0 for left and 1 for right; without one it is the side he kicks with.
## `from` skips the time before it.
func play(move: StringName, side := -1, strength := 1.0, from := -INF) -> void:
	if _act != null:
		_before.copy_from(_up)
		_before_left = 1.0
	_act = PlayerMoves.named(move)
	_act_name = move
	_act_time = maxf(_act.begins, from)
	_act_age = 0.0
	_act_side = side if side >= 0 else _kicking_side
	_act_strength = strength


## Takes the ball along with the foot that is in the air.
func play_touch() -> void:
	if _act != null or _ground != Ground.NONE:
		return
	var side := 0 if fposmod(stride_phase + 0.5, 1.0) < stride_duty else 1
	play(&"TOUCH", side)


## How far he is in that movement, in seconds.
func play_time() -> float:
	return _act_time if _act != null else 0.0


## How long he will still be on the ground, as far as he knows.
func time_down() -> float:
	if _ground == Ground.SLIDE and _last_down <= 0.0:
		return PlayerSim.SLIDE_DOWN_SECONDS
	return _last_down if _ground != Ground.NONE else 0.0


## Where the left (0) or right (1) hand is and how it is turned, in the space
## this view stands in. The fingers point down its y axis.
func hand_transform(side: int) -> Transform3D:
	return transform * _skeleton.get_bone_pose(H.HAND_L + side)


## The movement he is in, or "".
func playing() -> StringName:
	return _act_name


## Kicks the ball that leaves him right now. `power` runs from 0 to 1; a
## `side_foot` kick is the short push of a pass. A player on the run takes
## the leg that is in the air.
func play_kick(power := 0.7, side_foot := false) -> void:
	var side := _kicking_side
	if _speed > 1.5:
		var phi := fposmod(stride_phase + 0.5 * side, 1.0)
		if phi < stride_duty * 0.8:
			side = 1 - side
	play(&"PASS" if side_foot else &"SHOT", side, clampf(power, 0.0, 1.0), -0.03)


## Heads the ball: `lead` seconds before it gets there, if it is not there
## yet.
func play_header(lead := 0.0) -> void:
	if _act_name == &"HEADER" and _act_time < 0.06:
		if lead <= 0.0:
			_act_time = maxf(_act_time, -0.01)
		return
	play(&"HEADER", -1, 1.0, -maxf(lead, 0.03))


## A goalkeeper throws the ball out with one arm.
func play_throw() -> void:
	play(&"THROW")


## A goalkeeper puts his hands to a ball at `at`, in the space this view
## stands in.
func play_save(at: Vector3) -> void:
	_save_at = at
	_save_left = SAVE_SECONDS


## Celebrates for some seconds, the scorer (`big`) more than the others.
func play_celebration(seconds := 2.3, big := true) -> void:
	_cheer_left = seconds
	_cheer_length = seconds
	_cheer_time = 0.0
	if big and _speed > 2.0:
		_cheer = PlayerMoves.named(&"WINGS")
	elif big:
		_cheer = PlayerMoves.named([&"LEAP", &"ARMS_UP"][_variant / 2 % 2])
	else:
		_cheer = PlayerMoves.named([&"FIST", &"ARMS_UP", &"LEAP"][_variant % 3])


## Where the ball is between the hands of a goalkeeper who holds it, in the
## space this view stands in.
func held_ball_position() -> Vector3:
	return transform * ((_hand[0] + _hand[1]) * 0.5)


## Where the ankle of the left (0) or right (1) foot is, in the space this
## view stands in.
func foot_position(side: int) -> Vector3:
	return transform * _ankle[side]


## Where the ball of a foot is, which it stands on and pushes off from, in the
## space this view stands in.
func ball_of_foot(side: int) -> Vector3:
	return transform * _ball_of_foot[side]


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
		_up.keep_above_ground()
	if _before_left > 0.0:
		_up.blend(_before, smoothstep(0.0, 1.0, _before_left))
		_before_left = maxf(0.0, _before_left - delta / FADE_IN)
	if _is_seen:
		_seen.follow(_up, delta)
		# He may still be on his way up when he is wanted on his feet.
		_was_down = 0.3 if down > 0.0 else maxf(0.0, _was_down - delta)
		if _was_down > 0.0:
			_seen.keep_above_ground()
	else:
		_seen.copy_from(_up)
		_is_seen = true
	_apply(_seen)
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
		_get_up = PlayerMoves.named(&"UP_FROM_SLIDE")
	elif p.dive_time > 0.0:
		if _ground != Ground.DIVE:
			_start_dive(p, heading, right)
	elif p.down_time > 0.0:
		# After a slide or a dive he is down for a moment anyway; longer means
		# that somebody ran into him.
		if _ground == Ground.NONE or (_ground != Ground.FALL and p.down_time > _last_down + 0.1
				and p.down_time > PlayerSim.DOWN_SECONDS + 0.05):
			_start_fall(p, heading, right)
		_fall_time += delta
	else:
		_ground = Ground.NONE
	_last_down = p.down_time

	var change := p.velocity - _smooth_velocity
	_smooth_velocity += change * (1.0 - exp(-8.0 * delta))
	var wanted := Vector2.ZERO
	if not p.is_busy() and not p.sent_off:
		wanted = Vector2(clampf(change.dot(right) * 0.24, -0.36, 0.36),
				clampf(change.dot(heading) * 0.17, -0.26, 0.24))
	_lean = _lean.lerp(wanted, 1.0 - exp(-10.0 * delta))
	var tired := 0.0 if p.sent_off else smoothstep(0.4, 0.1, p.stamina)
	_tired = move_toward(_tired, tired, delta * 0.8)
	_sulk = move_toward(_sulk, 1.0 if p.sent_off or _gloomy else 0.0, delta * 2.0)
	_hold = move_toward(_hold, 1.0 if _holding else 0.0, delta * 9.0)
	var winding := p.pending_action != PlayerCommand.Action.NONE and _act == null \
			and not _holding
	_wind_up = move_toward(_wind_up, 0.85 if winding else 0.0, delta * (8.0 if winding else 12.0))
	var watches := _sees_ball and not p.sent_off and not _gloomy
	_watch = move_toward(_watch, 1.0 if watches else 0.0, delta * 4.0)
	var near := watches and not _holding and _flat_distance(_ball) < READY_DISTANCE \
			and _flat_distance(_ball) > 1.1
	_ready_for_it = move_toward(_ready_for_it, 1.0 if near else 0.0, delta * 3.0)
	_save_left = maxf(0.0, _save_left - delta)
	if _act != null:
		_act_time += delta
		_act_age += delta
		if _act_time > _act.ends or p.is_busy():
			_act = null
			_act_name = &""
	if _cheer_left > 0.0:
		_cheer_left -= delta
		_cheer_time += delta
		if p.auto_move or p.is_busy():
			_cheer_left = minf(_cheer_left, 0.25)


func _flat_distance(to: Vector3) -> float:
	return Vector2(to.x - position.x, to.z - position.z).length()


## The angle of a direction from the way he faces, positive to his left.
static func _angle_from(heading: Vector3, right: Vector3, direction: Vector3) -> float:
	return atan2(-direction.dot(right), direction.dot(heading))


func _start_dive(p: PlayerSim, heading: Vector3, right: Vector3) -> void:
	_ground = Ground.DIVE
	_fall = PlayerMoves.named(&"DIVE")
	_get_up = PlayerMoves.named(&"UP_FROM_FRONT")
	var way := _angle_from(heading, right, p.velocity) if p.velocity.length() > 0.3 \
			else -PI * 0.5
	_down_side = 0 if way > 0.0 else 1
	_way = clampf(absf(way), 1.0, 2.1) * signf(way)
	# Higher for a higher ball.
	_lift = 0.2
	if _sees_ball:
		_lift = clampf((_ball.y - 0.35) * 0.6, 0.0, 0.62)


## Picks the fall that goes the way he was knocked.
func _start_fall(p: PlayerSim, heading: Vector3, right: Vector3) -> void:
	_ground = Ground.FALL
	_fall_time = 0.0
	var way := _angle_from(heading, right, p.fall_direction) if p.fall_direction != Vector3.ZERO \
			else 0.0
	_down_side = 0 if way > 0.0 else 1
	_hurt = p.fall_force > HURTS
	if absf(way) < 0.85:
		_fall = PlayerMoves.named(&"FALL_FORWARD")
		_get_up = PlayerMoves.named(&"UP_FROM_FRONT")
	elif absf(way) > 2.3:
		_fall = PlayerMoves.named(&"FALL_BACKWARD")
		_get_up = PlayerMoves.named(&"UP_FROM_BACK")
		_hurt = false
	else:
		_fall = PlayerMoves.named(&"FALL_SIDEWAYS")
		_get_up = PlayerMoves.named(&"UP_FROM_FRONT")
	_way = way


## How much of the pose is the one on the ground, from 0 to 1.
func _ground_weight(p: PlayerSim) -> float:
	var ends := smoothstep(0.0, UP_FADE, p.down_time)
	match _ground:
		Ground.SLIDE:
			if p.slide_time > 0.0:
				return smoothstep(0.0, 0.1, PlayerSim.SLIDE_SECONDS - p.slide_time)
			return ends
		Ground.DIVE:
			if p.dive_time > 0.0:
				return smoothstep(0.0, 0.07, PlayerSim.DIVE_SECONDS - p.dive_time)
			return ends
		Ground.FALL:
			return minf(smoothstep(0.0, 0.1, _fall_time), ends)
	return 0.0


# --- on his feet ------------------------------------------------------------------

func _pose_upright(p: PlayerSim, heading: Vector3, delta: float) -> void:
	var velocity := Vector3.ZERO if p.sent_off or p.is_busy() else p.velocity
	var forward_speed := velocity.dot(heading)
	var right_speed := velocity.z * heading.x - velocity.x * heading.z
	var speed := sqrt(forward_speed * forward_speed + right_speed * right_speed)
	_speed = speed
	var stride := Vector3.FORWARD
	if speed > 0.05:
		stride = Vector3(right_speed, 0.0, -forward_speed) / speed
	var moving := smoothstep(0.15, 1.0, speed)
	var run := smoothstep(2.2, 5.5, speed)
	var sprint := smoothstep(5.0, 7.5, speed)
	# Whoever runs at all bends his arms, however slowly.
	var jog := smoothstep(1.9, 3.3, speed)
	var still := 1.0 - smoothstep(0.3, 1.4, speed)
	var cheer := _cheer_weight()
	var alert := (1.0 - smoothstep(0.6, 2.6, speed)) * (1.0 - _hold) \
			if _keeper and not p.sent_off else 0.0
	alert *= lerpf(0.45, 1.0, _ready_for_it) if _sees_ball else 1.0
	# Knees bent and arms out while the ball is about.
	var poised := _ready_for_it * (1.0 - run) * (1.0 - alert) * (1.0 - cheer)
	var spent := smoothstep(0.5, 1.0, _tired) * still * (1.0 - _ready_for_it)
	var act := _act_weight()
	var braking := clampf(-_lean.y / 0.26, 0.0, 1.0)

	# The faster he goes, the quicker and the longer the steps. A foot on the
	# ground travels back under the body exactly as fast as he moves forward.
	var period := 2.0 / _gait(GAIT_STEPS, speed)
	var duty := _gait(GAIT_ON_GROUND, speed)
	var travel := speed * period * duty
	var longest := lerpf(MAX_TRAVEL, MAX_TRAVEL_RUNNING, jog)
	if travel > longest:
		duty = longest / (speed * period)
		travel = longest
	stride_phase = fposmod(stride_phase + delta / period, 1.0)
	stride_duty = duty
	var front := travel * _gait(GAIT_IN_FRONT, speed)
	var back := travel - front
	var toe := lerpf(TOE_OFF, TOE_OFF_RUNNING, jog) * minf(1.0, travel / 0.5)
	var lift := (lerpf(0.085, 0.19, jog) + 0.12 * run + 0.08 * sprint) * moving
	var land := lerpf(0.3, -0.05, jog) * moving

	# Walking he goes over a leg that is nearly straight and is highest there.
	# Running he sinks into it and is highest in the air.
	var bend := deg_to_rad(_gait(GAIT_KNEE, speed))
	var over := PlayerMesh.ANKLE + _leg_length(bend)
	var bob := lerpf(0.02, lerpf(0.03, 0.036, run) - 0.007 * sprint, jog)
	var hip_y := lerpf(STAND_HIP, over + lerpf(-bob, bob, jog), moving)
	var highest := lerpf(duty * 0.5, (duty + 0.5) * 0.5, jog)
	hip_y += bob * moving * cos(2.0 * TAU * (stride_phase - highest))
	# No higher than the legs on the ground can reach.
	for side in 2:
		var phi := fposmod(stride_phase + 0.5 * side, 1.0)
		if phi < duty:
			_foot_path(phi, duty, front, back, toe, lift, land)
			var straight := _leg_length(0.12)
			hip_y = minf(hip_y, PlayerMesh.ANKLE + _path_height
					+ sqrt(maxf(straight * straight - _path_along * _path_along, 0.01)))
	hip_y -= 0.09 * alert + 0.05 * spent + 0.045 * poised + 0.05 * braking * moving
	hip_y -= 0.12 * absf(_lean.x) * moving
	# On his toes: a goalkeeper never quite stands still.
	hip_y += 0.012 * alert * _ready_for_it * sin(_time * 9.0)

	var beat := cos(TAU * stride_phase)
	var stance := cos(TAU * (stride_phase - duty * 0.5))
	var lean := 0.03 + 0.018 * forward_speed + _lean.y + 0.12 * _tired
	lean += 0.5 * spent + 0.24 * alert + 0.05 * _sulk + 0.12 * poised
	var breath := sin(_time * lerpf(1.7, 5.5, _tired) + _offset) * lerpf(0.012, 0.035, _tired)
	var twist := lerpf(0.07, 0.17, run) * moving * beat
	# The pelvis sinks on the side of the leg in the air, and he shifts over
	# the one he stands on.
	var drop := lerpf(0.035, 0.07, run) * moving * stance
	var shift := -lerpf(0.022, 0.008, run) * moving * stance
	# Nobody stands on both legs alike: he rests on one of them, with that hip
	# up and the other knee loose, and changes over now and then.
	var rest := clampf(2.2 * sin(_time * 0.45 + _offset), -1.0, 1.0) * still \
			* (1.0 - poised) * (1.0 - alert) * (1.0 - spent) * (1.0 - act)
	shift += 0.034 * rest
	drop -= 0.07 * rest
	hip_y -= 0.006 * absf(rest)
	_up.hips = Vector3(0.5 * hip_y * sin(_lean.x) + shift, hip_y + PELVIS_RISE, 0.0)
	_up.hips_turn = Quaternion.from_euler(Vector3(-lean * 0.35, -twist, -_lean.x * 0.6 - drop))
	_up.chest = Quaternion.from_euler(
			Vector3(-lean * 0.65 - breath, twist * 2.0, _lean.x * 0.25 + drop * 1.3))
	_up.head = Quaternion.from_euler(
			Vector3(lean * 0.8 - 0.35 * _tired - 0.5 * _sulk, -twist, _lean.x * 0.3 - drop * 0.3))

	for side in 2:
		var outward := PlayerPose.outward(side)
		# The arm swings against the leg on the other side: in front across the
		# body with the elbow closed, behind it away from the body.
		var swing := -beat if side == 0 else beat
		var pump := (lerpf(0.34, 0.55, jog) + 0.25 * run + 0.2 * sprint) * moving \
				* (1.0 - 0.45 * _tired)
		_up.arm[side] = PlayerPose.arm_turn(side, swing * pump - 0.14 * run,
				0.13 + 0.05 * run - 0.1 * swing * run + 0.34 * poised + 0.4 * absf(_lean.x)
				+ 0.2 * braking, 0.35 * run * maxf(swing, 0.0))
		_up.elbow[side] = 0.26 + lerpf(0.12, 1.2, jog) * moving + 0.1 * run \
				+ swing * lerpf(0.2, 0.32, jog) * moving + 0.35 * poised
		# Loose wrists: they hang in a little and trail behind the swing.
		var trail := sin(TAU * stride_phase) * (-1.0 if side == 0 else 1.0)
		_up.hand[side] = Quaternion.from_euler(Vector3(0.12 + 0.16 * trail * moving, 0.0,
				-outward * (0.14 + 0.1 * run)))
		if alert > 0.0:
			_up.arm[side] = _up.arm[side].slerp(PlayerPose.arm_turn(side, 0.5, 0.6), alert)
			_up.elbow[side] = lerpf(_up.elbow[side], 0.95, alert)
			_up.hand[side] = _up.hand[side].slerp(
					Quaternion.from_euler(Vector3(0.1, outward * 0.5, outward * 0.25)), alert)

	if _watch > 0.0:
		var eyes := position + Vector3(0.0, 1.6, 0.0)
		_up.look(basis.inverse() * (_ball - eyes), 0.75 * _watch * (1.0 - _hold)
				* (1.0 - 0.3 * sprint) * (1.0 - 0.6 * spent))
	var jump := 0.0
	if cheer > 0.0:
		var at := fposmod(_cheer_time, _cheer.ends)
		_cheer.lay_over(_up, at, _kicking_side, cheer)
		if _cheer.has(&"jump"):
			jump = _cheer.at(&"jump", at).x * cheer
	if _wind_up > 0.0 and act < 1.0:
		var ready := PlayerMoves.named(&"SHOT")
		ready.lay_over(_up, ready.begins, _kicking_side, _wind_up * (1.0 - act) * 0.6)
	if act > 0.0:
		_act.lay_over(_up, _act_time, _act_side, act * _act_strength_for_body())
		if _act.has(&"jump"):
			jump = maxf(jump, _act.at(&"jump", _act_time).x * act)

	for side in 2:
		var outward := PlayerPose.outward(side)
		var phi := fposmod(stride_phase + 0.5 * side, 1.0)
		_foot_path(phi, duty, front, back, toe, lift, land)
		_planted[side] = (phi < duty or speed < 0.05) and jump < 0.02
		var apart := lerpf(STANCE, 0.06, run) + 0.1 * alert + 0.03 * spent + 0.05 * poised
		var target := Vector3(outward * apart, PlayerMesh.ANKLE + _path_height, 0.0) \
				+ stride * _path_along
		target.y += maxf(0.0, jump - 0.04)
		var sole := Basis(Vector3.UP, -outward * lerpf(0.24, 0.06, moving)) \
				* Basis(Vector3.RIGHT, _path_pitch - minf(jump * 2.5, 0.8))
		_up.reach_leg(side, target, Vector3(outward * 0.18, 0.0, -1.0) + stride * 0.4, sole)
		if phi >= duty and speed >= 0.05:
			_up.loosen_foot(side, FOOT_UP, smoothstep(duty, duty + 0.05, phi))
	if cheer > 0.0 and jump > 0.0:
		_cheer.lay_legs(_up, fposmod(_cheer_time, _cheer.ends), _kicking_side,
				smoothstep(0.02, 0.15, jump))
	if _wind_up > 0.0 and act < 1.0:
		var ready := PlayerMoves.named(&"SHOT")
		_planted[_kicking_side] = false
		ready.lay_legs(_up, ready.begins, _kicking_side, _wind_up * (1.0 - act) * 0.6)
	if act > 0.0:
		var legs := act * (lerpf(0.7, 1.0, _act_strength) if _act_name == &"SHOT" else 1.0)
		if _act_name == &"TOUCH":
			legs *= 0.6
		_act.lay_legs(_up, _act_time, _act_side, legs)
		for side in 2:
			if legs > 0.05 and _act.moves_leg(side, _act_side):
				_planted[side] = false
	if act > 0.0 or _wind_up > 0.0 or (cheer > 0.0 and jump > 0.0):
		_keep_feet_up()
	for side in 2:
		_raise_heel(side)

	for side in 2:
		var outward := PlayerPose.outward(side)
		if spent > 0.0:
			# Hands on his knees.
			_up.reach_arm(side, _up.knee_at(side) + Vector3(outward * 0.02, 0.07, -0.05),
					Vector3(outward, 0.3, 0.6), spent)
		if act > 0.0 and _act_name == &"DISMAY":
			# Hands on his hips.
			var hip := _up.hips + Basis(_up.hips_turn) * Vector3(outward * 0.2, 0.09, 0.0)
			_up.reach_arm(side, hip, Vector3(outward, 0.0, 0.5),
					act * smoothstep(0.1, 0.45, _act_time) * smoothstep(2.7, 2.2, _act_time))
		if act > 0.0 and _act_name == &"HEAD_IN_HANDS":
			var skull := _up.head_at() + _up.chest_basis() * Basis(_up.head) \
					* Vector3(outward * 0.11, 0.17, 0.03)
			_up.reach_arm(side, skull, Vector3(outward, -0.2, -0.4),
					act * smoothstep(0.1, 0.35, _act_time) * smoothstep(1.95, 1.55, _act_time))
		if _save_left > 0.0:
			var weight := minf(smoothstep(0.0, 0.05, SAVE_SECONDS - _save_left),
					smoothstep(0.0, 0.2, _save_left))
			var at := basis.inverse() * (_save_at - position)
			_up.reach_arm(side, at + Vector3(outward * 0.1, 0.0, 0.05),
					Vector3(outward, -0.6, 0.5), weight)
		if _hold > 0.0:
			_up.reach_arm(side, Vector3(outward * 0.12, 1.1, -0.34), Vector3(outward, -0.6, 0.5),
					_hold)
			_up.hand[side] = _up.hand[side].slerp(
					Quaternion.from_euler(Vector3(0.15, 0.0, -outward * 0.2)), _hold)


## A movement never puts a foot into the ground.
func _keep_feet_up() -> void:
	for side in 2:
		var ankle := _up.ankle_at(side)
		if ankle.y < PlayerMesh.ANKLE:
			ankle.y = PlayerMesh.ANKLE
			var knee := _up.knee_at(side) - _up.hip_at(side)
			var sole := Basis(_up.hips_turn) * Basis(_up.leg[side]) \
					* Basis(Vector3.RIGHT, _up.knee[side]) * Basis(_up.foot[side])
			_up.reach_leg(side, ankle, knee, sole)


## Rolls a foot over the ball of its toes as soon as the ankle would have to
## bend further than one does.
func _raise_heel(side: int) -> void:
	var over := _up.foot_lift(side) - SHIN_OVER_FOOT
	if over <= 0.0:
		_up.loosen_foot(side, SHIN_OVER_FOOT)
		return
	var ankle := _up.ankle_at(side)
	if ankle.y > PlayerMesh.ANKLE + 0.06:
		_up.loosen_foot(side, SHIN_OVER_FOOT)
		return
	for i in 2:
		var sole := Basis(_up.hips_turn) * Basis(_up.leg[side]) \
				* Basis(Vector3.RIGHT, _up.knee[side]) * Basis(_up.foot[side])
		var ball := Vector3(0.0, -BALL_BELOW, -BALL_AHEAD)
		var rolled := sole * Basis(Vector3.RIGHT, -maxf(0.0, over))
		var knee := _up.knee_at(side) - _up.hip_at(side)
		_up.reach_leg(side, _up.ankle_at(side) + sole * ball - rolled * ball, knee, rolled)
		over = _up.foot_lift(side) - SHIN_OVER_FOOT


## Where the ankle is at one point of a step, measured along the stride from
## under the hips, with its height above standing and the tilt of the foot.
## The foot comes down on its heel, or flat, and rolls off over the ball of
## the toes, which stays where it is.
func _foot_path(phi: float, duty: float, front: float, back: float, toe: float,
		lift: float, land: float) -> void:
	var left := BALL_AHEAD * (1.0 - cos(toe)) + BALL_BELOW * sin(toe)
	var heel := BALL_AHEAD * sin(toe) - BALL_BELOW * (1.0 - cos(toe))
	if phi < duty:
		var s := phi / duty
		var rolled := toe * smoothstep(0.42, 1.0, s)
		var heel_first := maxf(land, 0.0) * (1.0 - smoothstep(0.0, 0.28, s))
		_path_along = lerpf(front, -back, s) + BALL_AHEAD * (1.0 - cos(rolled)) \
				+ BALL_BELOW * sin(rolled) - PlayerMesh.ANKLE * sin(heel_first)
		_path_height = BALL_AHEAD * sin(rolled) - BALL_BELOW * (1.0 - cos(rolled)) \
				+ HEEL_BEHIND * sin(heel_first)
		_path_pitch = heel_first - rolled + minf(land, 0.0) * (1.0 - smoothstep(0.0, 0.2, s))
		return
	var landing := front - PlayerMesh.ANKLE * sin(maxf(land, 0.0))
	var u := (phi - duty) / (1.0 - duty)
	var slope := -(front + back) * (1.0 - duty) / duty * 0.4
	var u2 := u * u
	var u3 := u2 * u
	_path_along = (2.0 * u3 - 3.0 * u2 + 1.0) * (left - back) + (u3 - 2.0 * u2 + u) * slope \
			+ (3.0 * u2 - 2.0 * u3) * landing + (u3 - u2) * slope
	_path_height = heel * (1.0 - smoothstep(0.0, 0.4, u)) \
			+ lift * 4.9 * pow(u, 0.9) * pow(1.0 - u, 1.5) + HEEL_BEHIND * sin(maxf(land, 0.0)) \
			* smoothstep(0.7, 1.0, u)
	_path_pitch = -toe * (1.0 - smoothstep(0.0, 0.45, u)) - 1.7 * lift * sin(PI * u) * (1.0 - u) \
			+ land * smoothstep(0.75, 1.0, u)


## A value of one of the tables of how people run, for a speed.
static func _gait(table: Array[float], speed: float) -> float:
	for i in range(1, GAIT_SPEEDS.size()):
		if speed < GAIT_SPEEDS[i]:
			return lerpf(table[i - 1], table[i], inverse_lerp(GAIT_SPEEDS[i - 1], GAIT_SPEEDS[i],
					speed))
	return table[-1]


## From the hip to the ankle of a leg whose knee is bent this far.
static func _leg_length(bend: float) -> float:
	return sqrt(PlayerMesh.THIGH * PlayerMesh.THIGH + PlayerMesh.SHIN * PlayerMesh.SHIN
			+ 2.0 * PlayerMesh.THIGH * PlayerMesh.SHIN * cos(bend))


## How much of a movement there is, from 0 to 1.
func _act_weight() -> float:
	if _act == null:
		return 0.0
	var fade := KICK_FADE_IN if _act_name in [&"SHOT", &"PASS", &"HEADER"] else FADE_IN
	return minf(smoothstep(0.0, fade, _act_age), 1.0 - smoothstep(_act.ends - FADE_OUT, _act.ends,
			_act_time))


## A soft shot moves the body less than a hard one.
func _act_strength_for_body() -> float:
	return lerpf(0.55, 1.0, _act_strength) if _act_name == &"SHOT" else 1.0


func _cheer_weight() -> float:
	if _cheer_left <= 0.0:
		return 0.0
	return minf(smoothstep(0.0, 0.25, _cheer_length - _cheer_left),
			smoothstep(0.0, 0.25, _cheer_left))


# --- on the ground ----------------------------------------------------------------

func _pose_ground(p: PlayerSim) -> void:
	match _ground:
		Ground.SLIDE:
			_fall = PlayerMoves.named(&"SLIDE")
			_down_side = _kicking_side
			_way = 0.0
			var gone := PlayerSim.SLIDE_SECONDS - p.slide_time
			_fall.lie(_down, gone, _down_side)
			_down.lay_hand(1 - _down_side,
					Vector3(-PlayerPose.outward(_down_side) * 0.5, 0.0, 0.8),
					smoothstep(0.1, 0.24, gone))
		Ground.DIVE:
			_pose_dive(p)
		_:
			_fall.lie(_down, _fall_time, _down_side, _way)
			if _hurt:
				# He holds his shin until it is time to get up.
				var pain := smoothstep(0.35, 0.65, _fall_time)
				var hurt := PlayerMoves.named(&"HURT")
				hurt.lay_over(_down, fposmod(_fall_time, hurt.ends), _down_side, pain)
				hurt.lay_legs(_down, fposmod(_fall_time, hurt.ends), _down_side, pain)
				for side in 2:
					var shin := _down.knee_at(_down_side).lerp(_down.ankle_at(_down_side), 0.35)
					_down.reach_arm(side, shin, Vector3(PlayerPose.outward(side), 0.4, 0.4), pain)
	var up := _get_up.ends - p.down_time * maxf(1.0, _get_up.ends / UP_SECONDS)
	if p.slide_time <= 0.0 and p.dive_time <= 0.0 and up > -0.16:
		_get_up.lie(_rising, maxf(up, 0.0), _down_side)
		if _ground != Ground.SLIDE:
			# He pushes himself up with a hand.
			var far := 1 - _down_side
			var shoulder := _rising.shoulder_at(far)
			_rising.reach_arm(far, Vector3(shoulder.x, PlayerPose.HAND_CLEARANCE, shoulder.z - 0.08),
					Vector3(PlayerPose.outward(far), 0.0, 0.6), 1.0 - smoothstep(0.22, 0.4, up))
			_rising.lay_hand(far, Vector3(0.0, 0.0, -1.0), 1.0 - smoothstep(0.2, 0.32, up))
		_down.blend(_rising, smoothstep(-0.16, 0.06, up))


## A goalkeeper throws himself to one side, arms first, and lands on it.
func _pose_dive(p: PlayerSim) -> void:
	var gone := PlayerSim.DIVE_SECONDS - p.dive_time
	if p.dive_time <= 0.0:
		gone += maxf(0.0, PlayerSim.DOWN_SECONDS - p.down_time)
	_fall.lie(_down, gone, _down_side, _way)
	var rise := smoothstep(0.03, 0.2, gone) * (1.0 - smoothstep(0.24, 0.45, gone))
	_down.hips.y += _lift * rise
	if _hold > 0.0:
		# He has it and pulls it in.
		for side in 2:
			var chest := _down.chest_at() - _down.chest_basis().z * 0.3
			_down.reach_arm(side, chest + _down.chest_basis().x * 0.11 * PlayerPose.outward(side),
					_down.chest_basis() * Vector3(PlayerPose.outward(side), -0.7, 0.4), _hold)
	elif _sees_ball and p.dive_time > 0.0:
		# His hands go for the ball itself, if it is anywhere near.
		var at := basis.inverse() * (_ball - position)
		for side in 2:
			var away := at.distance_to(_down.shoulder_at(side))
			var near := smoothstep(1.3, 0.75, away) * smoothstep(0.08, 0.2, gone)
			if near > 0.0:
				_down.reach_arm(side, at + _down.chest_basis().x * 0.09 * PlayerPose.outward(side),
						_down.chest_basis() * Vector3(PlayerPose.outward(side), -0.5, 0.6), near)


# --- from pose to bones -----------------------------------------------------------

func _apply(pose: PlayerPose) -> void:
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
		var arm := chest * Transform3D(Basis(pose.arm[side]), pose.shoulder_on_chest(side))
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
		# A hand that turns over takes the forearm with it.
		var over := wrapf(2.0 * atan2(pose.hand[side].y, pose.hand[side].w), -PI, PI)
		_skeleton.set_bone_pose(H.TWIST_L + side,
				forearm * Transform3D(Basis(Vector3.UP, over * 0.5), Vector3.ZERO))
		_skeleton.set_bone_pose(H.WRIST_L + side, forearm * Transform3D(Basis(Vector3.UP, over),
				Vector3(0.0, -PlayerMesh.FOREARM, 0.0)))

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
		var toe_bend := clampf(asin(clampf(foot.basis.z.y, -1.0, 1.0)), -0.1, TOES_BEND)
		toe_bend *= smoothstep(0.34, 0.24, foot.origin.y) * maxf(foot.basis.y.y, 0.0)
		_skeleton.set_bone_pose(H.TOES_L + side, foot * Transform3D(
				Basis(Vector3.RIGHT, toe_bend),
				PlayerMesh.TOES * Vector3(outward, 1.0, 1.0)))
		_ankle[side] = foot.origin
		_ball_of_foot[side] = foot * (PlayerMesh.TOES * Vector3(outward, 1.0, 1.0))


## A part in the joint of `part`, turned half the way from `from` to it.
static func _halfway(from: Basis, part: Transform3D) -> Transform3D:
	return Transform3D(Basis(from.get_rotation_quaternion().slerp(
			part.basis.get_rotation_quaternion(), 0.5)), part.origin)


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
