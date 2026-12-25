# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerMesh
extends RefCounted
## Builds the figure of a player as one mesh that hangs on thirteen bones,
## with its colours in the vertices: one draw call for a whole player.
##
## The figure stands at the origin, is 1.8 m tall and looks along negative z;
## its right hand is on positive x. Every bone rests without a rotation, so a
## bone's pose is simply where its joint is and how its part is turned.

enum Bone {
	HIPS, CHEST, HEAD, ARM_L, FOREARM_L, ARM_R, FOREARM_R,
	THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R, COUNT }

enum Hair { SHORT, CROPPED, CURLS, BUN, LONG, BALD, COUNT }

## Joints of the standing figure. Left joints are mirrored in x.
const HIPS_AT := Vector3(0.0, 0.96, 0.0)
const CHEST_AT := Vector3(0.0, 1.1, 0.0)
const HEAD_AT := Vector3(0.0, 1.52, 0.0)
const SHOULDER_AT := Vector3(0.225, 1.43, 0.0)
const HIP_AT := Vector3(0.095, 0.92, 0.0)
const UPPER_ARM := 0.27
const FOREARM := 0.25
## From the wrist to the middle of the hand.
const HAND := 0.06
const THIGH := 0.42
const SHIN := 0.41
## Height of the ankle above the sole.
const ANKLE := 0.09
## From the ankle to the tip of the boot.
const TOE := 0.2
const HEAD_CENTRE := Vector3(0.0, 1.664, -0.005)
const HEAD_RADII := Vector3(0.109, 0.136, 0.121)

## Height, half width and half depth of the trunk from the crotch to the neck.
const TRUNK: Array[Vector3] = [
	Vector3(0.845, 0.085, 0.07), Vector3(0.885, 0.157, 0.108), Vector3(0.96, 0.172, 0.118),
	Vector3(1.03, 0.168, 0.114), Vector3(1.13, 0.156, 0.104), Vector3(1.3, 0.184, 0.122),
	Vector3(1.42, 0.182, 0.114), Vector3(1.478, 0.136, 0.094), Vector3(1.512, 0.066, 0.064)]
## The trunk is the shirt from this height up, and the shorts below it.
const SHIRT_HEM := 1.03

## Which strokes of a seven-stroke figure each digit lights: top, upper right,
## lower right, bottom, lower left, upper left, middle.
const DIGITS: Array[int] = [
	0b0111111, 0b0000110, 0b1011011, 0b1001111, 0b1100110,
	0b1101101, 0b1111101, 0b0000111, 0b1111111, 0b1101111]
const NUMBER_HEIGHT := 0.19
const NUMBER_BOTTOM := 1.19
const DIGIT_WIDTH := 0.088
const DIGIT_GAP := 0.03
const STROKE := 0.026


## Where the joint of `bone` is in the standing figure.
static func joint(bone: int) -> Vector3:
	match bone:
		Bone.HIPS:
			return HIPS_AT
		Bone.CHEST:
			return CHEST_AT
		Bone.HEAD:
			return HEAD_AT
		Bone.ARM_L, Bone.ARM_R:
			return _side(SHOULDER_AT, bone == Bone.ARM_R)
		Bone.FOREARM_L, Bone.FOREARM_R:
			return _side(SHOULDER_AT, bone == Bone.FOREARM_R) - Vector3(0.0, UPPER_ARM, 0.0)
		Bone.THIGH_L, Bone.THIGH_R:
			return _side(HIP_AT, bone == Bone.THIGH_R)
		Bone.SHIN_L, Bone.SHIN_R:
			return _side(HIP_AT, bone == Bone.SHIN_R) - Vector3(0.0, THIGH, 0.0)
	return _side(HIP_AT, bone == Bone.FOOT_R) - Vector3(0.0, THIGH + SHIN, 0.0)


## Half width and half depth of the trunk at a height.
static func trunk_radii(height: float) -> Vector2:
	for i in TRUNK.size() - 1:
		var low := TRUNK[i]
		var high := TRUNK[i + 1]
		if height <= high.x:
			var t := clampf((height - low.x) / (high.x - low.x), 0.0, 1.0)
			return Vector2(lerpf(low.y, high.y, t), lerpf(low.z, high.z, t))
	return Vector2(TRUNK[-1].y, TRUNK[-1].z)


## `look` holds the colours "shirt", "shorts", "socks", "trim", "skin", "hair",
## "boots" and "gloves", the "hair_style" (a `Hair`), the shirt "number"
## (0 for none) and "keeper" (long sleeves and gloves).
static func build(look: Dictionary) -> ArrayMesh:
	var builder := MeshBuilder.new(true)
	_trunk(builder, look)
	_head(builder, look)
	for right: bool in [false, true]:
		_arm(builder, look, right)
		_leg(builder, look, right)
	var number: int = look.get("number", 0)
	if number > 0:
		_number(builder, number, look["trim"])
	return builder.commit()


static func _side(point: Vector3, right: bool) -> Vector3:
	return point if right else Vector3(-point.x, point.y, point.z)


static func _trunk(builder: MeshBuilder, look: Dictionary) -> void:
	var rings: Array[MeshBuilder.Ring] = []
	var shorts: Color = look["shorts"]
	var shirt: Color = look["shirt"]
	for i in TRUNK.size():
		var entry := TRUNK[i]
		var colour := shorts if entry.x < SHIRT_HEM else shirt
		if i >= TRUNK.size() - 2:
			colour = look["trim"]
		# The waist bends: it follows the hips below and the chest above.
		var share := smoothstep(0.98, 1.2, entry.x)
		if is_equal_approx(entry.x, SHIRT_HEM):
			# The hem of the shirt hangs over the shorts.
			rings.append(MeshBuilder.Ring.new(entry.x - 0.012, entry.y, entry.z, shirt.darkened(0.3))
					.between(Bone.HIPS, Bone.CHEST, share))
			rings.append(MeshBuilder.Ring.new(entry.x - 0.012, entry.y + 0.008, entry.z + 0.008,
					shirt).between(Bone.HIPS, Bone.CHEST, share))
			continue
		rings.append(MeshBuilder.Ring.new(entry.x, entry.y, entry.z, colour)
				.between(Bone.HIPS, Bone.CHEST, share))
	builder.loft(rings, 12)
	# The neck.
	var skin: Color = look["skin"]
	var neck: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(1.5, 0.056, 0.058, skin).between(Bone.CHEST, Bone.HEAD, 0.3),
		MeshBuilder.Ring.new(1.6, 0.054, 0.056, skin).between(Bone.CHEST, Bone.HEAD, 1.0)]
	builder.loft(neck, 8)


static func _head(builder: MeshBuilder, look: Dictionary) -> void:
	var skin: Color = look["skin"]
	var hair: Color = look["hair"]
	builder.bone = Bone.HEAD
	builder.ellipsoid(HEAD_CENTRE, HEAD_RADII, 10, 6, skin)
	for x: float in [-1.0, 1.0]:
		builder.ellipsoid(HEAD_CENTRE + Vector3(x * HEAD_RADII.x, -0.005, 0.01),
				Vector3(0.016, 0.03, 0.022), 6, 3, skin.darkened(0.08))
		builder.box(HEAD_CENTRE + Vector3(x * 0.04, 0.012, -HEAD_RADII.z + 0.014),
				Vector3(0.022, 0.03, 0.02), Color(0.13, 0.1, 0.1))
		builder.box(HEAD_CENTRE + Vector3(x * 0.04, 0.05, -HEAD_RADII.z + 0.024),
				Vector3(0.042, 0.012, 0.02), hair.darkened(0.15))
	builder.box(HEAD_CENTRE + Vector3(0.0, -0.022, -HEAD_RADII.z + 0.002),
			Vector3(0.024, 0.04, 0.03), skin.darkened(0.06))

	# Hair is a cap that sits on the back of the top of the head.
	var style: int = look.get("hair_style", Hair.SHORT)
	if style == Hair.BALD:
		builder.bone = -1
		return
	var grow := 1.07
	var reach := 1.75
	var tilt := 0.62
	match style:
		Hair.CROPPED:
			grow = 1.05
			reach = 1.62
		Hair.CURLS:
			grow = 1.24
			reach = 1.7
			tilt = 0.5
		Hair.LONG:
			grow = 1.1
			reach = 2.0
			tilt = 0.8
	var saved := builder.transform
	builder.transform = saved * Transform3D(Basis(Vector3.RIGHT, tilt), HEAD_CENTRE)
	builder.ellipsoid(Vector3.ZERO, HEAD_RADII * grow, 10, 5, hair, 0.0, reach)
	builder.transform = saved
	if style == Hair.BUN:
		builder.ellipsoid(HEAD_CENTRE + Vector3(0.0, 0.085, 0.105), Vector3.ONE * 0.05, 8, 4, hair)
	elif style == Hair.LONG:
		builder.ellipsoid(HEAD_CENTRE + Vector3(0.0, -0.1, 0.085), Vector3(0.085, 0.11, 0.05),
				8, 4, hair)
	builder.bone = -1


static func _arm(builder: MeshBuilder, look: Dictionary, right: bool) -> void:
	var skin: Color = look["skin"]
	var shirt: Color = look["shirt"]
	var keeper: bool = look.get("keeper", false)
	var sleeve := shirt if keeper else skin
	var cuff: Color = shirt if keeper else look["trim"]
	var saved := builder.transform

	builder.bone = Bone.ARM_R if right else Bone.ARM_L
	builder.transform = saved * Transform3D(Basis.IDENTITY, joint(builder.bone))
	var upper: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(-UPPER_ARM - 0.046, 0.0, 0.0, sleeve),
		MeshBuilder.Ring.new(-UPPER_ARM - 0.033, 0.034, 0.034, sleeve),
		MeshBuilder.Ring.new(-UPPER_ARM, 0.048, 0.048, sleeve),
		MeshBuilder.Ring.new(-0.15, 0.053, 0.055, shirt.darkened(0.3)),
		MeshBuilder.Ring.new(-0.15, 0.062, 0.064, cuff),
		MeshBuilder.Ring.new(-0.125, 0.063, 0.065, shirt),
		MeshBuilder.Ring.new(-0.02, 0.066, 0.068, shirt),
		MeshBuilder.Ring.new(0.035, 0.05, 0.054, shirt),
		MeshBuilder.Ring.new(0.06, 0.0, 0.0, shirt)]
	builder.loft(upper, 8)

	builder.bone = Bone.FOREARM_R if right else Bone.FOREARM_L
	builder.transform = saved * Transform3D(Basis.IDENTITY, joint(builder.bone))
	var lower: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(-FOREARM, 0.036, 0.038, sleeve),
		MeshBuilder.Ring.new(-0.09, 0.046, 0.048, sleeve),
		MeshBuilder.Ring.new(0.0, 0.048, 0.048, sleeve),
		MeshBuilder.Ring.new(0.033, 0.032, 0.032, sleeve),
		MeshBuilder.Ring.new(0.044, 0.0, 0.0, sleeve)]
	builder.loft(lower, 8)
	if keeper:
		var gloves: Color = look["gloves"]
		builder.ellipsoid(Vector3(0.0, -FOREARM - HAND - 0.01, -0.005),
				Vector3(0.046, 0.094, 0.068), 8, 4, gloves)
		builder.bar(Vector3(0.0, -FOREARM + 0.035, 0.0), Vector3(0.0, -FOREARM - 0.02, 0.0),
				0.047, gloves.darkened(0.25), 8)
	else:
		builder.ellipsoid(Vector3(0.0, -FOREARM - HAND, -0.004), Vector3(0.032, 0.076, 0.052),
				8, 4, skin)
	builder.bone = -1
	builder.transform = saved


static func _leg(builder: MeshBuilder, look: Dictionary, right: bool) -> void:
	var skin: Color = look["skin"]
	var shorts: Color = look["shorts"]
	var socks: Color = look["socks"]
	var boots: Color = look["boots"]
	var saved := builder.transform

	builder.bone = Bone.THIGH_R if right else Bone.THIGH_L
	builder.transform = saved * Transform3D(Basis.IDENTITY, joint(builder.bone))
	var thigh: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(-THIGH - 0.055, 0.0, 0.0, skin),
		MeshBuilder.Ring.new(-THIGH - 0.04, 0.042, 0.044, skin),
		MeshBuilder.Ring.new(-THIGH, 0.064, 0.066, skin),
		MeshBuilder.Ring.new(-0.24, 0.079, 0.083, skin),
		MeshBuilder.Ring.new(-0.22, 0.081, 0.085, shorts.darkened(0.35)),
		MeshBuilder.Ring.new(-0.22, 0.096, 0.102, shorts),
		MeshBuilder.Ring.new(-0.06, 0.099, 0.107, shorts),
		MeshBuilder.Ring.new(0.02, 0.09, 0.096, shorts),
		MeshBuilder.Ring.new(0.07, 0.0, 0.0, shorts)]
	builder.loft(thigh, 8)

	builder.bone = Bone.SHIN_R if right else Bone.SHIN_L
	builder.transform = saved * Transform3D(Basis.IDENTITY, joint(builder.bone))
	var shin: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(-SHIN, 0.048, 0.05, socks),
		MeshBuilder.Ring.new(-0.3, 0.056, 0.06, socks),
		MeshBuilder.Ring.new(-0.16, 0.07, 0.076, socks),
		MeshBuilder.Ring.new(-0.11, 0.071, 0.076, look["trim"]),
		MeshBuilder.Ring.new(-0.085, 0.07, 0.074, look["trim"]),
		MeshBuilder.Ring.new(-0.085, 0.063, 0.067, skin),
		MeshBuilder.Ring.new(0.0, 0.063, 0.066, skin),
		MeshBuilder.Ring.new(0.038, 0.04, 0.042, skin),
		MeshBuilder.Ring.new(0.052, 0.0, 0.0, skin)]
	builder.loft(shin, 8)

	# The boot lies along the foot: its rings stand upright, from heel to toe.
	builder.bone = Bone.FOOT_R if right else Bone.FOOT_L
	builder.transform = saved * Transform3D(
			Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), joint(builder.bone))
	var boot: Array[MeshBuilder.Ring] = []
	var shape: Array[Vector3] = [
		Vector3(-0.084, 0.0, 0.04), Vector3(-0.07, 0.04, 0.052), Vector3(-0.02, 0.056, 0.066),
		Vector3(0.025, 0.06, 0.058), Vector3(0.08, 0.062, 0.042), Vector3(0.14, 0.058, 0.034),
		Vector3(0.182, 0.04, 0.026), Vector3(TOE, 0.0, 0.022)]
	for entry in shape:
		var half_width := entry.y
		var half_height := entry.z if half_width > 0.0 else 0.0
		boot.append(MeshBuilder.Ring.new(entry.x, half_width, half_height, boots,
				Vector2(0.0, -ANKLE + entry.z)))
	builder.loft(boot, 8)
	builder.bone = -1
	builder.transform = saved


## The shirt number, laid on the back of the shirt.
static func _number(builder: MeshBuilder, number: int, colour: Color) -> void:
	builder.bone = Bone.CHEST
	var text := str(clampi(number, 1, 99))
	var width := text.length() * DIGIT_WIDTH + (text.length() - 1) * DIGIT_GAP
	for i in text.length():
		# Seen from behind, the first digit is on the figure's left.
		var left := -width * 0.5 + i * (DIGIT_WIDTH + DIGIT_GAP)
		var strokes := DIGITS[text.unicode_at(i) - 48]
		var middle := NUMBER_BOTTOM + NUMBER_HEIGHT * 0.5
		var top := NUMBER_BOTTOM + NUMBER_HEIGHT
		var right := left + DIGIT_WIDTH
		if strokes & 1:
			_stroke(builder, left, top - STROKE, right, top, colour)
		if strokes & 2:
			_stroke(builder, right - STROKE, middle, right, top, colour)
		if strokes & 4:
			_stroke(builder, right - STROKE, NUMBER_BOTTOM, right, middle, colour)
		if strokes & 8:
			_stroke(builder, left, NUMBER_BOTTOM, right, NUMBER_BOTTOM + STROKE, colour)
		if strokes & 16:
			_stroke(builder, left, NUMBER_BOTTOM, left + STROKE, middle, colour)
		if strokes & 32:
			_stroke(builder, left, middle, left + STROKE, top, colour)
		if strokes & 64:
			_stroke(builder, left, middle - STROKE * 0.5, right, middle + STROKE * 0.5, colour)
	builder.bone = -1


## One bar of a digit between two corners given as seen from behind the
## figure, bent around the back in short pieces.
static func _stroke(builder: MeshBuilder, x_1: float, y_1: float, x_2: float, y_2: float,
		colour: Color) -> void:
	var pieces := maxi(1, ceili((x_2 - x_1) / 0.03))
	for i in pieces:
		var a := lerpf(x_1, x_2, float(i) / pieces)
		var b := lerpf(x_1, x_2, float(i + 1) / pieces)
		# Seen from behind, the figure's left (negative x) is on the left.
		builder.quad(_on_back(a, y_1), _on_back(b, y_1), _on_back(b, y_2), _on_back(a, y_2),
				colour)


static func _on_back(x: float, y: float) -> Vector3:
	var radii := trunk_radii(y)
	var inside := clampf(1.0 - (x / radii.x) * (x / radii.x), 0.05, 1.0)
	return Vector3(x, y, radii.y * sqrt(inside) + 0.007)
