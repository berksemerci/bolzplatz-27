# SPDX-License-Identifier: GPL-2.0-or-later
class_name BallView
extends MeshInstance3D
## The ball: thirty-two sewn panels modelled in Blender (blender/pitch), so
## that its spin can be seen, drawn a little larger than it is so that it can
## be found at a distance. A soft spot on the ground under it shows how high it is.

const BLOB_SHADER := preload("res://match/shaders/blob.gdshader")
## The ball, `DRAWN_SCALE` times as large as it is.
const MODEL := preload("res://art/models/pitch/ball.glb")
const COLOUR := preload("res://art/models/pitch/ball_colour.webp")
const NORMAL := preload("res://art/models/pitch/ball_normal.webp")
## How much larger than the real ball it is drawn.
const DRAWN_SCALE := 1.1
const SHADOW_SIZE := 0.62
## In snow a white ball is not to be found.
const WINTER_BALL := Color(1.0, 0.36, 0.05)

var _shadow := MeshInstance3D.new()
var _leather := StandardMaterial3D.new()


func _init() -> void:
	var scene := MODEL.instantiate()
	mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	_leather.albedo_texture = COLOUR
	_leather.normal_enabled = true
	_leather.normal_texture = NORMAL
	_leather.normal_scale = 0.8
	_leather.roughness = 0.46
	_leather.emission_enabled = true
	_leather.emission_energy_multiplier = 0.05
	_leather.emission_texture = COLOUR
	material_override = _leather

	var plane := PlaneMesh.new()
	plane.size = Vector2(SHADOW_SIZE, SHADOW_SIZE)
	_shadow.mesh = plane
	_shadow.material_override = blob_material(0.5)
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.top_level = true
	add_child(_shadow)
	place_shadow()


func _process(_delta: float) -> void:
	place_shadow()


## Snow is played in with an orange ball; rain makes the usual one shine.
func set_weather(weather: Weather.Kind) -> void:
	var snows := weather == Weather.Kind.SNOW
	_leather.albedo_color = WINTER_BALL if snows else Color.WHITE
	_leather.emission = WINTER_BALL if snows else Color.BLACK
	_leather.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY if snows \
			else BaseMaterial3D.EMISSION_OP_ADD
	_leather.emission_energy_multiplier = 0.16 if snows else 0.05
	_leather.roughness = 0.2 if weather == Weather.Kind.RAIN else 0.46


## Turns the ball by its spin (radians per second) for `delta` seconds.
func spin_by(spin: Vector3, delta: float) -> void:
	var speed := spin.length()
	if speed > 0.05:
		basis = (Basis(spin / speed, speed * delta) * basis).orthonormalized()


## Puts the spot on the ground under the ball: wider and fainter the higher
## the ball is.
func place_shadow() -> void:
	var height := maxf(0.0, position.y - Ball.RADIUS)
	var spread := 1.0 + minf(height * 0.45, 2.0)
	_shadow.transform = Transform3D(Basis.from_scale(Vector3(spread, 1.0, spread)),
			Vector3(position.x, 0.014, position.z))
	_shadow.set_instance_shader_parameter("fade", 1.0 / (1.0 + height * 0.55))


## Material for a soft dark spot on the ground. Use it on a flat square.
static func blob_material(strength: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BLOB_SHADER
	material.set_shader_parameter("strength", strength)
	material.render_priority = -2
	return material
