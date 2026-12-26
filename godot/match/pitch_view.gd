# SPDX-License-Identifier: GPL-2.0-or-later
class_name PitchView
extends Node3D
## Draws the floor of the cage with its lines, the goals and the fence from
## the dimensions in a `Pitch`, so that what is seen is where the simulation
## has its obstacles, and in the materials and colours of a ground. Meshes,
## textures and shaders are all made in code.
##
## The side of the fence nearest to the camera is cut down to its kerb, so
## that the camera can look in.

const TURF_SHADER := preload("res://match/shaders/turf.gdshader")
const WIRE_SHADER := preload("res://match/shaders/wire.gdshader")

const LINE_WIDTH := 0.12
const NET := Color(0.97, 0.97, 0.97)
const KERB := Color(0.7, 0.69, 0.66)
## What shows where a pitch is worn: the sand under artificial turf, earth,
## bare concrete, grit and dust.
const WORN_TURF := Color(0.56, 0.52, 0.34)
const WORN_MEADOW := Color(0.47, 0.37, 0.25)
const WORN_COURT := Color(0.64, 0.63, 0.6)
const WORN_ASPHALT := Color(0.62, 0.6, 0.56)
const WORN_ASH := Color(0.84, 0.74, 0.62)
## Height of the board along the foot of the fence.
const BOARD_HEIGHT := 0.5
const BOARD_THICKNESS := 0.05
const KERB_HEIGHT := 0.14
const POST_SIZE := 0.09
## Most metres between two fence posts.
const POST_SPACING := 3.3

## The parts, for whoever wants to look at them or hide one.
var turf: MeshInstance3D
var goals: MeshInstance3D
var nets: MeshInstance3D
var fence: MeshInstance3D
var fence_wire: MeshInstance3D

## The ground whose pitch and cage are drawn.
var _look: GroundData


## Builds the pitch and the cage of a ground, or of the usual one if none is
## given. Building again replaces what was there.
func build(pitch: Pitch, ground: GroundData = null) -> void:
	for part in get_children():
		remove_child(part)
		part.free()
	_look = ground if ground != null else GroundData.new()
	_build_turf(pitch)
	_build_goals(pitch)
	_build_fence(pitch)


## A square grey texture of random values that repeats without a seam.
static func noise_texture(size: int, seed_value: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var image := Image.create_empty(size, size, false, Image.FORMAT_L8)
	for y in size:
		for x in size:
			var value := rng.randf()
			image.set_pixel(x, y, Color(value, value, value))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Material for everything that carries its colour in its vertices.
static func solid_material(roughness := 0.8) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = roughness
	material.metallic_specular = 0.3
	return material


## The colour that shows where a pitch of this ground is worn.
static func worn_colour(ground: GroundData) -> Color:
	match ground.surface:
		GroundData.PitchSurface.MEADOW:
			return WORN_MEADOW
		GroundData.PitchSurface.COURT:
			return ground.colour.lerp(WORN_COURT, 0.65)
		GroundData.PitchSurface.ASPHALT:
			return ground.colour.lerp(WORN_ASPHALT, 0.5)
		GroundData.PitchSurface.ASH:
			return ground.colour.lerp(WORN_ASH, 0.55)
	return WORN_TURF


func _build_turf(pitch: Pitch) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(pitch.half_length + pitch.run_off, pitch.half_width + pitch.run_off) * 2.0
	var material := ShaderMaterial.new()
	material.shader = TURF_SHADER
	material.set_shader_parameter("half_size", Vector2(pitch.half_length, pitch.half_width))
	material.set_shader_parameter("penalty_area",
			Vector2(pitch.penalty_area_depth, pitch.penalty_area_half_width))
	material.set_shader_parameter("penalty_spot", pitch.penalty_spot_distance)
	material.set_shader_parameter("centre_radius", pitch.centre_circle_radius)
	material.set_shader_parameter("line_width", LINE_WIDTH)
	material.set_shader_parameter("surface", int(_look.surface))
	material.set_shader_parameter("pattern", int(_look.pattern))
	material.set_shader_parameter("stripe_width", _look.stripe_width)
	material.set_shader_parameter("colour_a", _look.colour)
	material.set_shader_parameter("colour_b", _look.second_colour)
	material.set_shader_parameter("worn", worn_colour(_look))
	material.set_shader_parameter("line_colour", _look.line_colour)
	material.set_shader_parameter("wear_amount", _look.wear)
	material.set_shader_parameter("noise", noise_texture(64, 27))
	turf = _show("Turf", plane, material, false)


func _build_goals(pitch: Pitch) -> void:
	var frame := MeshBuilder.new()
	var net := MeshBuilder.new()
	var paint := _look.goal_colour
	var radius := pitch.post_radius
	var thin := radius * 0.6
	var post_z := pitch.goal_half_width + radius
	var bar_y := pitch.goal_height + radius
	for side: float in [-1.0, 1.0]:
		var line := side * pitch.half_length
		var back := side * (pitch.half_length + pitch.goal_depth)
		for z_sign: float in [-1.0, 1.0]:
			var z := z_sign * post_z
			frame.bar(Vector3(line, 0.0, z), Vector3(line, bar_y, z), radius, paint, 10)
			frame.bar(Vector3(back, 0.0, z), Vector3(back, bar_y, z), thin, paint, 6)
			frame.bar(Vector3(line, bar_y, z), Vector3(back, bar_y, z), thin, paint, 6)
			frame.bar(Vector3(line, thin, z), Vector3(back, thin, z), thin, paint, 6)
			frame.ellipsoid(Vector3(line, bar_y, z), Vector3.ONE * radius, 10, 4, paint)
			_net_panel(net, Vector3(line, 0.0, z), Vector3(back, 0.0, z), Vector3.UP * bar_y)
		frame.bar(Vector3(line, bar_y, -post_z), Vector3(line, bar_y, post_z), radius, paint, 10)
		frame.bar(Vector3(back, bar_y, -post_z), Vector3(back, bar_y, post_z), thin, paint, 6)
		frame.bar(Vector3(back, thin, -post_z), Vector3(back, thin, post_z), thin, paint, 6)
		_net_panel(net, Vector3(back, 0.0, -post_z), Vector3(back, 0.0, post_z), Vector3.UP * bar_y)
		_net_panel(net, Vector3(line, bar_y, -post_z), Vector3(line, bar_y, post_z),
				Vector3(back - line, 0.0, 0.0))
	goals = _show("Goals", frame.commit(), solid_material(0.45), true)
	nets = _show("Nets", net.commit(), _wire_material(NET, 0.13, 0.016, 0.95, false, 0), false)


func _build_fence(pitch: Pitch) -> void:
	var solid := MeshBuilder.new()
	var wire := MeshBuilder.new()
	var steel := _look.fence_colour
	var x := pitch.half_length + pitch.run_off
	var z := pitch.half_width + pitch.run_off
	var top := pitch.fence_height
	var corners: Array[Vector3] = [
		Vector3(-x, 0.0, -z), Vector3(x, 0.0, -z), Vector3(x, 0.0, z), Vector3(-x, 0.0, z)]
	for i in 4:
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		var along := (to - from).normalized()
		# Points away from the pitch.
		var out := Vector3(along.z, 0.0, -along.x)
		if from.z > 0.0 and to.z > 0.0:
			solid.box_between(from, to + out * Pitch.FENCE_THICKNESS
					+ Vector3.UP * KERB_HEIGHT, KERB)
			continue
		var board := out * BOARD_THICKNESS
		solid.box_between(from, to + board + Vector3.UP * BOARD_HEIGHT, _look.board_colour,
				_look.accent)
		var wire_from := from + board * 0.5 + Vector3.UP * BOARD_HEIGHT
		var length := from.distance_to(to)
		wire.quad(wire_from, wire_from + along * length,
				wire_from + along * length + Vector3.UP * (top - BOARD_HEIGHT),
				wire_from + Vector3.UP * (top - BOARD_HEIGHT), _look.wire_colour,
				Vector2(0.0, 0.0), Vector2(length, 0.0), Vector2(length, top - BOARD_HEIGHT),
				Vector2(0.0, top - BOARD_HEIGHT))
		var post_offset := out * (BOARD_THICKNESS + POST_SIZE * 0.5)
		var posts := maxi(1, ceili(length / POST_SPACING))
		for j in posts + 1:
			var foot := from.lerp(to, float(j) / posts) + post_offset
			solid.box(foot + Vector3.UP * (top * 0.5 + 0.03),
					Vector3(POST_SIZE, top + 0.06, POST_SIZE), steel)
		for height: float in [top, top * 0.5]:
			solid.box_between(from + post_offset + Vector3.UP * (height - 0.03) - out * 0.025,
					to + post_offset + Vector3.UP * (height + 0.03) + out * 0.025, steel)
	fence = _show("Fence", solid.commit(), solid_material(0.7), true)
	fence_wire = _show("FenceWire", wire.commit(),
			_wire_material(_look.wire_colour, 0.11, 0.011, 0.85, true, -1), false)


## A see-through wall of netting from `from` to `to`, `rise` high or deep.
func _net_panel(builder: MeshBuilder, from: Vector3, to: Vector3, rise: Vector3) -> void:
	var size := Vector2(from.distance_to(to), rise.length())
	builder.quad(from, to, to + rise, from + rise, NET,
			Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y))


func _wire_material(colour: Color, cell: float, thickness: float, opacity: float,
		diagonal: bool, priority: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WIRE_SHADER
	material.set_shader_parameter("colour", colour)
	material.set_shader_parameter("cell", cell)
	material.set_shader_parameter("thickness", thickness)
	material.set_shader_parameter("opacity", opacity)
	material.set_shader_parameter("diagonal", diagonal)
	material.render_priority = priority
	return material


func _show(part: String, mesh: Mesh, material: Material, shadows: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
