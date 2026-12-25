# SPDX-License-Identifier: GPL-2.0-or-later
class_name BallView
extends MeshInstance3D
## The ball: a sphere with a patch pattern painted in code, so that its spin
## can be seen, drawn a little larger than it is so that it can be found at a
## distance. A soft spot on the ground under it shows how high it is.

const BLOB_SHADER := preload("res://match/shaders/blob.gdshader")

const LIGHT := Color(0.97, 0.97, 0.95)
const DARK := Color(0.1, 0.1, 0.13)
const TEXTURE_WIDTH := 128
## Angular radius of a dark patch, as a cosine.
const PATCH_COSINE := 0.925
## How much larger than the real ball it is drawn.
const DRAWN_SCALE := 1.1
const SHADOW_SIZE := 0.62

var _shadow := MeshInstance3D.new()


func _init() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = Ball.RADIUS * DRAWN_SCALE
	sphere.height = sphere.radius * 2.0
	sphere.radial_segments = 20
	sphere.rings = 10
	mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_texture = _paint()
	material.roughness = 0.5
	material.rim_enabled = true
	material.rim = 0.3
	material.emission_enabled = true
	material.emission = Color(1.0, 1.0, 1.0)
	material.emission_energy_multiplier = 0.06
	material.emission_texture = material.albedo_texture
	material_override = material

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


## Twelve dark patches at the corners of an icosahedron, as on a classic ball.
func _paint() -> ImageTexture:
	var phi := (1.0 + sqrt(5.0)) * 0.5
	var centres: Array[Vector3] = []
	for a: float in [-1.0, 1.0]:
		for b: float in [-phi, phi]:
			centres.append(Vector3(0.0, a, b).normalized())
			centres.append(Vector3(a, b, 0.0).normalized())
			centres.append(Vector3(b, 0.0, a).normalized())
	var height := TEXTURE_WIDTH / 2
	var image := Image.create_empty(TEXTURE_WIDTH, height, false, Image.FORMAT_RGB8)
	for y in height:
		var latitude := (0.5 - (y + 0.5) / height) * PI
		for x in TEXTURE_WIDTH:
			var longitude := (x + 0.5) / TEXTURE_WIDTH * TAU
			var direction := Vector3(cos(latitude) * cos(longitude), sin(latitude),
					cos(latitude) * sin(longitude))
			var colour := LIGHT
			for centre in centres:
				if direction.dot(centre) > PATCH_COSINE:
					colour = DARK
					break
			image.set_pixel(x, y, colour)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
