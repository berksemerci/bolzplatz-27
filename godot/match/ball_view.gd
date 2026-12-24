# SPDX-License-Identifier: GPL-2.0-or-later
class_name BallView
extends MeshInstance3D
## The ball: a sphere with a patch pattern painted in code, so that its spin
## can be seen.

const LIGHT := Color(0.96, 0.96, 0.94)
const DARK := Color(0.1, 0.1, 0.12)
const TEXTURE_WIDTH := 128
## Angular radius of a dark patch, as a cosine.
const PATCH_COSINE := 0.925


func _init() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = Ball.RADIUS
	sphere.height = Ball.RADIUS * 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_texture = _paint()
	material.roughness = 0.55
	material_override = material


## Turns the ball by its spin (radians per second) for `delta` seconds.
func spin_by(spin: Vector3, delta: float) -> void:
	var speed := spin.length()
	if speed > 0.05:
		basis = (Basis(spin / speed, speed * delta) * basis).orthonormalized()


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
