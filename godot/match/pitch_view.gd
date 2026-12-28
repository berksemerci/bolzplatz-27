# SPDX-License-Identifier: GPL-2.0-or-later
class_name PitchView
extends Node3D
## Draws the floor of the cage with its lines, the goals and the fence from
## the dimensions in a `Pitch`, so that what is seen is where the simulation
## has its obstacles, and in the materials and colours of a ground. The goals,
## the nets and the fence are put together from parts modelled in Blender
## (see CageParts); the lines and what lies under them are drawn by a shader.
##
## Without a fence nothing stands around the pitch, and two bins take the
## place of a goal where the `Pitch` says so.
##
## The side of the fence nearest to the camera is cut down to its kerb, so
## that the camera can look in.

const TURF_SHADER := preload("res://match/shaders/turf.gdshader")
const EARTH_SHADER := preload("res://match/shaders/earth.gdshader")
const ASPHALT_SHADER := preload("res://match/shaders/asphalt.gdshader")
const WIRE_SHADER := preload("res://match/shaders/wire.gdshader")
const FLOOR_LIGHT := preload("res://art/models/pitch/floor_light.webp")
const COURT_SURFACE := preload("res://art/models/pitch/court_surface.webp")
const COURT_NORMAL := preload("res://art/models/pitch/court_normal.webp")
const COURT_MARKS := preload("res://art/models/pitch/court_marks.webp")
const EARTH_SURFACE := preload("res://art/models/pitch/earth_surface.webp")
const EARTH_NORMAL := preload("res://art/models/pitch/earth_normal.webp")
const EARTH_RELIEF := preload("res://art/models/pitch/earth_relief.webp")
const EARTH_MARKS := preload("res://art/models/pitch/earth_marks.webp")
## Where the pictures are that only some floors and lines need.
const PICTURES := "res://art/models/pitch/%s.webp"

const LINE_WIDTH := 0.12
const NET := Color(0.93, 0.92, 0.88)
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
## Length of the modelled parts of the fence and of the kerb. They are
## stretched a little to fill a side.
const BAY := 3.3
const KERBSTONE := 1.0
## How long a net swings after a ball has struck it, in seconds, and how far
## it gives way at most, in metres.
const NET_SWING := 0.9
const NET_GIVE := 0.42

## The parts, for whoever wants to look at them or hide one. Goals of bins
## have no nets, and an open pitch has no fence: those are null.
var turf: MeshInstance3D
var goals: MeshInstance3D
var nets: MeshInstance3D
var fence: MeshInstance3D
var fence_wire: MeshInstance3D

## The ground whose pitch and cage are drawn.
var _look: GroundData
var _net_material: ShaderMaterial
var _struck := Vector3.ZERO
var _swing := 0.0
var _swing_push := Vector3.ZERO


## Builds the pitch and the cage of a ground, or of the usual one if none is
## given. Building again replaces what was there.
func build(pitch: Pitch, ground: GroundData = null) -> void:
	for part in get_children():
		remove_child(part)
		part.free()
	nets = null
	fence = null
	fence_wire = null
	_net_material = null
	_swing = 0.0
	_look = ground if ground != null else GroundData.new()
	_build_floor(pitch)
	if pitch.bins:
		_build_bins(pitch)
	else:
		_build_goals(pitch)
	if pitch.fenced:
		_build_fence(pitch)


func _process(delta: float) -> void:
	if _swing <= 0.0:
		return
	_swing = maxf(0.0, _swing - delta / NET_SWING)
	# Out at once, then back and forth less and less.
	var time := (1.0 - _swing) * NET_SWING
	var give := cos(time * 13.0) * _swing * _swing if time > 0.12 else time / 0.12 * 0.5
	_net_material.set_shader_parameter("push", _swing_push * give)


## Lets the nets give way where a ball with this velocity has struck them.
func strike_net(at: Vector3, velocity: Vector3) -> void:
	if _net_material == null or velocity.length() < 1.0:
		return
	_struck = at
	_swing = 1.0
	_swing_push = velocity.normalized() * minf(NET_GIVE, velocity.length() * 0.022)
	_net_material.set_shader_parameter("struck_at", _struck)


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
		GroundData.PitchSurface.ASPHALT, GroundData.PitchSurface.PATCHED:
			return ground.colour.lerp(WORN_ASPHALT, 0.5)
		GroundData.PitchSurface.ASH:
			return ground.colour.lerp(WORN_ASH, 0.55)
		GroundData.PitchSurface.EARTH, GroundData.PitchSurface.LEVELLED, \
				GroundData.PitchSurface.PACKED:
			return ground.colour
	return WORN_TURF


func _build_floor(pitch: Pitch) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(pitch.half_length + pitch.run_off, pitch.half_width + pitch.run_off) * 2.0
	var material := ShaderMaterial.new()
	if _look.is_earth():
		_dress_earth(material, pitch)
	elif _look.surface in [GroundData.PitchSurface.ASPHALT, GroundData.PitchSurface.PATCHED]:
		_dress_asphalt(material, pitch)
	else:
		_dress_turf(material)
	material.set_shader_parameter("half_size", Vector2(pitch.half_length, pitch.half_width))
	material.set_shader_parameter("penalty_area",
			Vector2(pitch.penalty_area_depth, pitch.penalty_area_half_width))
	material.set_shader_parameter("penalty_spot", pitch.penalty_spot_distance)
	material.set_shader_parameter("centre_radius", pitch.centre_circle_radius)
	material.set_shader_parameter("line_width", LINE_WIDTH)
	material.set_shader_parameter("colour_a", _look.colour)
	material.set_shader_parameter("colour_b", _look.second_colour)
	material.set_shader_parameter("line_colour", _look.line_colour)
	material.set_shader_parameter("wear_amount", _look.wear)
	material.set_shader_parameter("noise", noise_texture(64, 27))
	material.set_shader_parameter("floor_half", plane.size * 0.5)
	# The boards and the goals keep some of the sky from the floor.
	if pitch.fenced:
		material.set_shader_parameter("floor_light", FLOOR_LIGHT)
	material.set_shader_parameter("line_kind", int(_look.lines))
	if _look.lines == GroundData.Lines.ROPE:
		material.set_shader_parameter("rope_surface", _picture("rope_surface"))
		material.set_shader_parameter("rope_normal", _picture("rope_normal"))
	else:
		material.set_shader_parameter("line_looks", _picture("line_looks"))
	turf = _show("Turf", plane, material, false)


## Earth as it was found, raked, or rolled.
func _dress_earth(material: ShaderMaterial, pitch: Pitch) -> void:
	material.shader = EARTH_SHADER
	material.set_shader_parameter("surface", int(_look.surface))
	material.set_shader_parameter("frayed", not pitch.fenced)
	material.set_shader_parameter("earth_surface", EARTH_SURFACE)
	material.set_shader_parameter("earth_normal", EARTH_NORMAL)
	match _look.surface:
		GroundData.PitchSurface.LEVELLED:
			material.set_shader_parameter("made_surface", _picture("raked_surface"))
			material.set_shader_parameter("made_normal", _picture("raked_normal"))
			material.set_shader_parameter("earth_marks", _picture("levelled_marks"))
		GroundData.PitchSurface.PACKED:
			material.set_shader_parameter("made_surface", _picture("rolled_surface"))
			material.set_shader_parameter("made_normal", _picture("rolled_normal"))
			material.set_shader_parameter("earth_marks", _picture("packed_marks"))
		_:
			material.set_shader_parameter("earth_relief", EARTH_RELIEF)
			material.set_shader_parameter("earth_marks", EARTH_MARKS)


## New asphalt, or old asphalt that was mended.
func _dress_asphalt(material: ShaderMaterial, pitch: Pitch) -> void:
	var patched := _look.surface == GroundData.PitchSurface.PATCHED
	material.shader = ASPHALT_SHADER
	material.set_shader_parameter("patched", patched)
	material.set_shader_parameter("open_edge", not pitch.fenced)
	material.set_shader_parameter("worn", worn_colour(_look))
	material.set_shader_parameter("asphalt_surface", _picture("asphalt_surface"))
	material.set_shader_parameter("asphalt_normal", _picture("asphalt_normal"))
	material.set_shader_parameter("marks_picture",
			_picture("patched_marks") if patched else COURT_MARKS)
	if patched:
		material.set_shader_parameter("relief", _picture("patched_relief"))


## Turf, a meadow, ash or a hard court.
func _dress_turf(material: ShaderMaterial) -> void:
	material.shader = TURF_SHADER
	material.set_shader_parameter("surface", int(_look.surface))
	material.set_shader_parameter("pattern", int(_look.pattern))
	material.set_shader_parameter("stripe_width", _look.stripe_width)
	material.set_shader_parameter("worn", worn_colour(_look))
	material.set_shader_parameter("court_surface", COURT_SURFACE)
	material.set_shader_parameter("court_normal", COURT_NORMAL)
	material.set_shader_parameter("court_marks", COURT_MARKS)


## A picture of the pitch, read when a ground needs it.
static func _picture(part: String) -> Texture2D:
	return load(PICTURES % part)


func _build_goals(pitch: Pitch) -> void:
	var parts := CageParts.new(_look)
	var netting := SurfaceTool.new()
	for side: float in [-1.0, 1.0]:
		var at := Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI),
				Vector3(side * pitch.half_length, 0.0, 0.0))
		parts.add("Goal", at)
		netting.append_from(CageParts.model("Net"), 0, at)
	goals = _show("Goals", parts.commit(), null, true)
	_net_material = _wire_material(NET, 0.105, 0.0085, 0.95, false, 0)
	nets = _show("Nets", netting.commit(), _net_material, false)


## Two bins for each goal: one bare and one painted, and each of them turned
## another way, so that no two look alike.
func _build_bins(pitch: Pitch) -> void:
	var parts := CageParts.new(_look)
	var count := 0
	for side: float in [-1.0, 1.0]:
		for z_sign: float in [-1.0, 1.0]:
			parts.add("BinPlain" if side * z_sign > 0.0 else "BinPainted",
					Transform3D(Basis(Vector3.UP, 0.7 + count * 1.9), pitch.bin_place(side, z_sign)))
			count += 1
	goals = _show("Goals", parts.commit(), null, true)


func _build_fence(pitch: Pitch) -> void:
	var parts := CageParts.new(_look)
	var wire := MeshBuilder.new()
	var x := pitch.half_length + pitch.run_off
	var z := pitch.half_width + pitch.run_off
	# The corners of the far side and of the two ends, from left to right for
	# somebody who stands in the cage.
	var corners: Array[Vector3] = [
		Vector3(-x, 0.0, z), Vector3(-x, 0.0, -z), Vector3(x, 0.0, -z), Vector3(x, 0.0, z)]
	for i in 3:
		var from := corners[i]
		var to := corners[i + 1]
		var length := from.distance_to(to)
		var along := (to - from) / length
		# Points away from the pitch.
		var out := Vector3(along.z, 0.0, -along.x)
		var turn := Basis(along, Vector3.UP, -out)
		var bays := maxi(1, roundi(length / BAY))
		var stretch := Basis.from_scale(Vector3(length / (bays * BAY), 1.0, 1.0))
		for j in bays:
			var foot := from + along * (length * j / bays)
			parts.add("Bay", Transform3D(turn * stretch, foot), (j * 2 + i) % CageParts.CUTS)
		parts.add("BraceFirst", Transform3D(turn * stretch, from))
		parts.add("BraceLast", Transform3D(turn * stretch, to - along * (length / bays)))
		if i != 1:
			parts.add("End", Transform3D(turn, from if i == 0 else to))
		var wire_from := from + out * BOARD_THICKNESS * 0.5 + Vector3.UP * BOARD_HEIGHT
		var rise := Vector3.UP * (pitch.fence_height - BOARD_HEIGHT)
		wire.quad(wire_from, wire_from + along * length, wire_from + along * length + rise,
				wire_from + rise, _look.wire_colour, Vector2.ZERO, Vector2(length, 0.0),
				Vector2(length, rise.y), Vector2(0.0, rise.y))
	var stones := maxi(1, roundi(x * 2.0 / KERBSTONE))
	var fit := Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(x * 2.0 / stones, 1.0, 1.0))
	for i in stones:
		parts.add("Kerb", Transform3D(fit, Vector3(x - x * 2.0 * i / stones, 0.0, z)),
				i * 2 % CageParts.CUTS)
	fence = _show("Fence", parts.commit(), null, true)
	fence_wire = _show("FenceWire", wire.commit(),
			_wire_material(_look.wire_colour, 0.075, 0.0065, 0.9, true, -1), false)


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
