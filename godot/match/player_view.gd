# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerView
extends Node3D
## Placeholder figure for one player, built from primitive meshes. It shows
## where he is, which way he faces, how fast he runs and whether he is on the
## ground: after a dive, in a slide tackle or brought down. The figure looks
## along its negative z axis.

const SKIN_TONES: Array[Color] = [
	Color(0.93, 0.76, 0.62), Color(0.82, 0.62, 0.46), Color(0.62, 0.44, 0.31),
	Color(0.42, 0.29, 0.2), Color(0.88, 0.7, 0.55)]
const HAIR_COLOURS: Array[Color] = [
	Color(0.12, 0.09, 0.07), Color(0.3, 0.2, 0.1), Color(0.75, 0.6, 0.3),
	Color(0.05, 0.05, 0.05), Color(0.45, 0.25, 0.12)]
const HIP_HEIGHT := 0.84
const SHOULDER_HEIGHT := 1.42

var _tilt := Node3D.new()
## Left leg, right leg, left arm, right arm.
var _limbs: Array[Node3D] = []
var _marker: MeshInstance3D
var _stride := 0.0
var _swing := 0.0
var _tilt_angle := 0.0
var _dive_side := 1.0
## How far he leans back with his feet in front, as in a slide tackle.
var _slide_angle := 0.0
var _sliding := false


## `variant` picks skin and hair, so that players can be told apart.
func setup(shirt: Color, shorts: Color, variant: int) -> void:
	add_child(_tilt)
	var skin := SKIN_TONES[variant % SKIN_TONES.size()]
	var hair := HAIR_COLOURS[(variant * 3 + 1) % HAIR_COLOURS.size()]

	var torso := CapsuleMesh.new()
	torso.radius = 0.2
	torso.height = 0.74
	_part(_tilt, torso, shirt, Vector3(0.0, 1.17, 0.0)).scale = Vector3(1.0, 1.0, 0.68)
	var hips := BoxMesh.new()
	hips.size = Vector3(0.36, 0.26, 0.25)
	_part(_tilt, hips, shorts, Vector3(0.0, HIP_HEIGHT, 0.0))
	var head := SphereMesh.new()
	head.radius = 0.125
	head.height = 0.25
	_part(_tilt, head, skin, Vector3(0.0, 1.67, 0.0))
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.128
	hair_mesh.height = 0.256
	_part(_tilt, hair_mesh, hair, Vector3(0.0, 1.695, 0.03))

	for x: float in [-0.1, 0.1]:
		_limbs.append(_limb(Vector3(x, HIP_HEIGHT, 0.0), 0.078, HIP_HEIGHT, skin))
	for x: float in [-0.26, 0.26]:
		_limbs.append(_limb(Vector3(x, SHOULDER_HEIGHT, 0.0), 0.055, 0.62, skin))

	var ring := TorusMesh.new()
	ring.inner_radius = 0.44
	ring.outer_radius = 0.54
	_marker = MeshInstance3D.new()
	_marker.mesh = ring
	_marker.position = Vector3(0.0, 0.03, 0.0)
	_marker.scale = Vector3(1.0, 0.15, 1.0)
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	add_child(_marker)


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


func show_player(at: Vector3, heading: Vector3, p: PlayerSim, delta: float) -> void:
	position = at
	rotation.y = atan2(-heading.x, -heading.z)
	var speed := p.velocity.length()
	var on_ground := p.is_busy()
	if p.slide_time > 0.0:
		_sliding = true
	elif not on_ground:
		_sliding = false
	if p.dive_time > 0.0 and speed > 0.3:
		var right := Vector3(-heading.z, 0.0, heading.x)
		_dive_side = 1.0 if p.velocity.dot(right) >= 0.0 else -1.0
	_tilt_angle = move_toward(_tilt_angle,
			1.35 if on_ground and not _sliding else 0.0, delta * 6.0)
	_slide_angle = move_toward(_slide_angle, 1.2 if _sliding else 0.0, delta * 9.0)
	_tilt.rotation.z = -_dive_side * _tilt_angle
	_tilt.rotation.x = _slide_angle
	_tilt.position.z = -0.45 * _slide_angle

	var wanted := 0.0
	if not on_ground and speed > 0.2:
		var pace := clampf(speed / 8.0, 0.0, 1.0)
		_stride = fmod(_stride + speed * delta / lerpf(1.4, 3.5, pace) * TAU, TAU)
		wanted = sin(_stride) * lerpf(0.3, 0.95, pace)
	_swing = lerpf(_swing, wanted, 1.0 - exp(-25.0 * delta))
	_limbs[0].rotation.x = _swing
	_limbs[1].rotation.x = -_swing
	_limbs[2].rotation.x = -_swing * 0.8
	_limbs[3].rotation.x = _swing * 0.8


func _part(parent: Node3D, mesh: PrimitiveMesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.85
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


## A leg or arm that hangs from `joint` and swings around it.
func _limb(joint: Vector3, radius: float, length: float, colour: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = joint
	_tilt.add_child(pivot)
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length
	_part(pivot, mesh, colour, Vector3(0.0, -length * 0.5, 0.0))
	return pivot
