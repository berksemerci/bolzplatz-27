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
## The side of the fence nearest to the camera is cut down so that the camera
## can look in: that of the cage to its kerb, a lower one to its boards.

const FIELD_SHADER := preload("res://match/shaders/turf.gdshader")
const TURF_SHADER := preload("res://match/shaders/artificial_turf.gdshader")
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
## The nets that can hang in a goal: their part, the colour of their twine, how
## thick it is in metres, how much of it one sees, how much further than the
## usual net they give way, and how much longer they swing.
const NETS := {
	GroundData.Nets.FULL: {"part": "Net", "colour": Color(0.93, 0.92, 0.88),
			"thickness": 0.0085, "opacity": 0.95, "give": 1.0, "swing": 1.0},
	GroundData.Nets.PATCHED: {"part": "PatchedNet", "colour": Color(0.79, 0.75, 0.63),
			"thickness": 0.0085, "opacity": 0.95, "give": 1.25, "swing": 1.25},
	GroundData.Nets.STRONG: {"part": "StrongNet", "colour": Color(0.99, 0.99, 0.98),
			"thickness": 0.0165, "opacity": 1.0, "give": 0.45, "swing": 0.7},
}
## What shows where a pitch is worn: the sand under artificial turf, earth,
## bare concrete, grit and dust.
const WORN_TURF := Color(0.52, 0.51, 0.41)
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
## What the boards around a pitch are put together from: the parts a bay can be,
## what is added to every bay on the sides away from the camera and on the near
## one, and what closes a side.
const BOARDS := {
	GroundData.Enclosure.LOOSE_BOARDS: {
			"bays": ["LooseA", "LooseB", "LooseC", "LooseD", "LooseE"]},
	GroundData.Enclosure.BRACED_BOARDS: {
			"bays": ["BracedA", "BracedB", "BracedC", "BracedD"], "end": "BracedEnd"},
	GroundData.Enclosure.SOLID_BOARDS: {
			"bays": ["SolidBoards"], "far": "SolidPost", "near": "SolidPost", "end": "SolidPost"},
	GroundData.Enclosure.LOW_FENCE: {
			"bays": ["SolidBoards"], "far": "LowRails", "near": "SolidPost", "end": "LowEnd"},
	GroundData.Enclosure.HIGH_FENCE: {
			"bays": ["SolidBoards"], "far": "HighRails", "near": "SolidPost", "end": "HighEnd",
			"brace": "HighBrace"},
}
## How long a net swings after a ball has struck it, in seconds, and how far
## it gives way at most, in metres.
const NET_SWING := 0.9
const NET_GIVE := 0.42
## Which side and which of its bays is the gate, and how far it opens, in
## degrees.
const GATE_SIDE := 1
const GATE_BAY := 0
const GATE_SWING := 90.0

## The parts, for whoever wants to look at them or hide one. Goals of bins
## have no nets, an open pitch has no fence, boards have no wire on them, and
## only lines of rope have pegs: those are null.
var turf: MeshInstance3D
var goals: MeshInstance3D
var nets: MeshInstance3D
var fence: MeshInstance3D
var fence_wire: MeshInstance3D
var pegs: MeshInstance3D
## The first bay of the far side, through which the teams come in. It hangs
## on the corner post and swings onto the pitch, see `open_gate`.
var gate: Node3D

## The ground whose pitch and cage are drawn.
var _look: GroundData
var _net_material: ShaderMaterial
## What the nets of this ground are, an entry of NETS.
var _net := {}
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
	pegs = null
	gate = null
	_net_material = null
	_swing = 0.0
	_look = ground if ground != null else GroundData.new()
	_build_floor(pitch)
	if pitch.bins:
		_build_bins(pitch)
	else:
		_build_goals(pitch)
	if pitch.fenced:
		if BOARDS.has(_look.enclosure):
			_build_boards(pitch, BOARDS[_look.enclosure])
		else:
			_build_fence(pitch)
	if _look.lines == GroundData.Lines.ROPE:
		_build_pegs(pitch)


## How damp the floor is, from 0 to 1.
func set_damp(amount: float) -> void:
	(turf.material_override as ShaderMaterial).set_shader_parameter("damp", amount)


## How far the gate in the corner is open, from 0 to 1.
func open_gate(share: float) -> void:
	if gate != null:
		gate.rotation.y = -deg_to_rad(GATE_SWING) * share


func _process(delta: float) -> void:
	if _swing <= 0.0:
		return
	var seconds: float = NET_SWING * _net["swing"]
	_swing = maxf(0.0, _swing - delta / seconds)
	# Out at once, then back and forth less and less.
	var time := (1.0 - _swing) * seconds
	var give := cos(time * 13.0) * _swing * _swing if time > 0.12 else time / 0.12 * 0.5
	_net_material.set_shader_parameter("push", _swing_push * give)


## Lets the nets give way where a ball with this velocity has struck them.
func strike_net(at: Vector3, velocity: Vector3) -> void:
	if _net_material == null or velocity.length() < 1.0:
		return
	_struck = at
	_swing = 1.0
	var give: float = _net["give"]
	_swing_push = velocity.normalized() * minf(NET_GIVE, velocity.length() * 0.022) * give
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
	elif _look.surface == GroundData.PitchSurface.TURF:
		_dress_turf(material)
	else:
		_dress_field(material)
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


## Artificial turf in its rolls.
func _dress_turf(material: ShaderMaterial) -> void:
	material.shader = TURF_SHADER
	material.set_shader_parameter("pattern", int(_look.pattern))
	material.set_shader_parameter("stripe_width", _look.stripe_width)
	material.set_shader_parameter("worn", worn_colour(_look))
	material.set_shader_parameter("turf_surface", _picture("turf_surface"))
	material.set_shader_parameter("turf_normal", _picture("turf_normal"))
	# Feet go the same ways here as on rolled earth.
	material.set_shader_parameter("marks_picture", _picture("packed_marks"))


## A meadow, ash or a hard court.
func _dress_field(material: ShaderMaterial) -> void:
	material.shader = FIELD_SHADER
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
	var netted := pitch.netted and _look.has_nets()
	for side: float in [-1.0, 1.0]:
		var at := _goal_place(pitch, side)
		match _look.goals:
			GroundData.Goals.OLD_PLANKS:
				# Nobody nails two of them together in the same way.
				parts.add("OldGoal" if side > 0.0 else "OtherOldGoal", at)
			GroundData.Goals.BRACED_TIMBER:
				parts.add("BracedGoal", at, 0 if side > 0.0 else 2)
			GroundData.Goals.PLANED_TIMBER:
				parts.add("PlanedGoal", at, 0 if side > 0.0 else 2)
			GroundData.Goals.RUSTY:
				parts.add("Goal" if netted else "OpenGoal", at, 0 if side > 0.0 else 3,
						CageParts.RUST)
				parts.add("Mended", at)
			GroundData.Goals.GALVANISED:
				parts.add("Goal" if netted else "OpenGoal", at, 0, CageParts.GALVANISED)
				parts.add("Clamps", at, 0, CageParts.GALVANISED)
				if netted:
					parts.add("BackClamps", at, 0, CageParts.GALVANISED)
			_:
				parts.add("Goal" if netted else "OpenGoal", at)
		if netted and _look.nets == GroundData.Nets.STRONG:
			parts.add("NetWeights", at)
	goals = _show("Goals", parts.commit(), null, true)
	if netted:
		_build_nets(pitch)


func _build_nets(pitch: Pitch) -> void:
	_net = NETS[_look.nets]
	var netting := SurfaceTool.new()
	for side: float in [-1.0, 1.0]:
		var at := _goal_place(pitch, side)
		if _look.nets == GroundData.Nets.PATCHED and side < 0.0:
			# The same net inside out, so that its holes are elsewhere.
			at = at * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, -1.0)), Vector3.ZERO)
		netting.append_from(CageParts.model(_net["part"]), 0, at)
	_net_material = _wire_material(_net["colour"], 0.105, _net["thickness"], _net["opacity"],
			false, 0)
	nets = _show("Nets", netting.commit(), _net_material, false)


## Where the parts of the goal on this side (-1 or 1) stand.
func _goal_place(pitch: Pitch, side: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI),
			Vector3(side * pitch.half_length, 0.0, 0.0))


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
	var leaf := CageParts.new(_look)
	var wire := MeshBuilder.new()
	var x := pitch.half_length + pitch.run_off
	var z := pitch.half_width + pitch.run_off
	for i in 3:
		var side := FenceSide.new(pitch, i)
		for j in side.bays:
			var is_gate := i == GATE_SIDE and j == GATE_BAY
			(leaf if is_gate else parts).add("Bay", side.place(j), (j * 2 + i) % CageParts.CUTS)
		(leaf if i == GATE_SIDE else parts).add("BraceFirst", side.place(0))
		parts.add("BraceLast", side.place(side.bays - 1))
		if i != 1:
			parts.add("End", side.start() if i == 0 else side.end())
		_add_wire(wire, side, pitch.fence_height, _past_gate(side, i))
	var stones := maxi(1, roundi(x * 2.0 / KERBSTONE))
	var fit := Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(x * 2.0 / stones, 1.0, 1.0))
	for i in stones:
		parts.add("Kerb", Transform3D(fit, Vector3(x - x * 2.0 * i / stones, 0.0, z)),
				i * 2 % CageParts.CUTS)
	fence = _show("Fence", parts.commit(), null, true)
	_show_wire(wire)
	_hang_gate(pitch, leaf, true)


## Boards on all four sides, and wire above them on three if the fence is
## higher than they are. `made_of` is an entry of BOARDS.
func _build_boards(pitch: Pitch, made_of: Dictionary) -> void:
	var parts := CageParts.new(_look)
	var leaf := CageParts.new(_look)
	var wire := MeshBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = _look.details
	var kinds: Array = made_of["bays"]
	var wired := pitch.fence_height > BOARD_HEIGHT + 0.1
	var last := -1
	for i in 4:
		var side := FenceSide.new(pitch, i)
		var near := i == 3
		var upright: String = made_of.get("near" if near else "far", "")
		for j in side.bays:
			# Never the same bay twice in a row, and each from other timber.
			var kind := rng.randi_range(0, kinds.size() - 1)
			if kind == last and kinds.size() > 1:
				kind = (kind + 1) % kinds.size()
			last = kind
			var made := leaf if i == GATE_SIDE and j == GATE_BAY else parts
			made.add(kinds[kind], side.place(j), rng.randi_range(0, CageParts.CUTS - 1))
			if upright != "":
				made.add(upright, side.place(j))
		if near:
			if made_of.has("near"):
				parts.add(made_of["near"], side.end())
			elif made_of.has("end"):
				parts.add(made_of["end"], side.end())
			continue
		if made_of.has("end") and (i != 1 or not wired):
			parts.add(made_of["end"], side.start() if wired and i == 0 else side.end())
		if made_of.has("brace"):
			(leaf if i == GATE_SIDE else parts).add(str(made_of["brace"]) + "First", side.place(0))
			parts.add(str(made_of["brace"]) + "Last", side.place(side.bays - 1))
		if wired:
			_add_wire(wire, side, pitch.fence_height, _past_gate(side, i))
	fence = _show("Fence", parts.commit(), null, true)
	if wired:
		_show_wire(wire)
	_hang_gate(pitch, leaf, wired)


## Hangs the gate on its post: `leaf` is what it is made of, still where it
## stands when it is closed.
func _hang_gate(pitch: Pitch, leaf: CageParts, wired: bool) -> void:
	var side := FenceSide.new(pitch, GATE_SIDE)
	gate = Node3D.new()
	gate.name = "Gate"
	gate.position = side.from
	add_child(gate)
	var made: Array[MeshInstance3D] = [_show("GateLeaf", leaf.commit(), null, true)]
	if wired:
		var wire := MeshBuilder.new()
		_add_wire(wire, side, pitch.fence_height, 0.0, side.length / side.bays)
		made.append(_show("GateWire", wire.commit(), fence_wire.material_override, false))
	for part in made:
		remove_child(part)
		gate.add_child(part)
		part.position = -side.from


## The wire of a side, or of the part of it between `from` and `to`.
func _add_wire(wire: MeshBuilder, side: FenceSide, height: float, from := 0.0,
		to := -1.0) -> void:
	var end := to if to >= 0.0 else side.length
	var foot := side.from + side.along * from + side.out * BOARD_THICKNESS * 0.5 \
			+ Vector3.UP * BOARD_HEIGHT
	var along := side.along * (end - from)
	var rise := Vector3.UP * (height - BOARD_HEIGHT)
	wire.quad(foot, foot + along, foot + along + rise, foot + rise, Color.WHITE,
			Vector2(from, 0.0), Vector2(end, 0.0), Vector2(end, rise.y), Vector2(from, rise.y))


## Where on a side the wire begins that does not hang on the gate.
static func _past_gate(side: FenceSide, number: int) -> float:
	return side.length / side.bays if number == GATE_SIDE else 0.0


func _show_wire(wire: MeshBuilder) -> void:
	fence_wire = _show("FenceWire", wire.commit(),
			_wire_material(_look.wire_colour, 0.075, 0.0065, 0.9, true, -1), false)


## The pegs that lines of rope run around: wherever two of them meet.
func _build_pegs(pitch: Pitch) -> void:
	var parts := CageParts.new(_look)
	var turn := 0.4
	for at in peg_places(pitch):
		parts.add("Peg", Transform3D(Basis(Vector3.UP, turn), at))
		turn += 2.4
	pegs = _show("Pegs", parts.commit(), null, true)


## Where two lines of the pitch meet, in the middle of both.
static func peg_places(pitch: Pitch) -> PackedVector3Array:
	var inset := LINE_WIDTH * 0.5
	var x := pitch.half_length - inset
	var z := pitch.half_width - inset
	var area_x := pitch.half_length - pitch.penalty_area_depth + inset
	var area_z := pitch.penalty_area_half_width - inset
	var places := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		places.append(Vector3(0.0, 0.0, s * z))
		places.append(Vector3(0.0, 0.0, s * (pitch.centre_circle_radius - inset)))
		for side: float in [-1.0, 1.0]:
			places.append(Vector3(side * x, 0.0, s * z))
			places.append(Vector3(side * x, 0.0, s * area_z))
			places.append(Vector3(side * area_x, 0.0, s * area_z))
	return places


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


## One side of what stands around the pitch, and where its bays are.
class FenceSide:
	extends RefCounted

	var from: Vector3
	## Along the side, from left to right for somebody who stands on the pitch,
	## and away from the pitch.
	var along: Vector3
	var out: Vector3
	var length: float
	var bays: int

	## The side with this number: 0 is the left end, 1 the far side, 2 the
	## right end and 3 the side of the camera.
	func _init(pitch: Pitch, number: int) -> void:
		var x := pitch.half_length + pitch.run_off
		var z := pitch.half_width + pitch.run_off
		var corners: Array[Vector3] = [Vector3(-x, 0.0, z), Vector3(-x, 0.0, -z),
				Vector3(x, 0.0, -z), Vector3(x, 0.0, z)]
		from = corners[number]
		var to := corners[(number + 1) % 4]
		length = from.distance_to(to)
		along = (to - from) / length
		out = Vector3(along.z, 0.0, -along.x)
		bays = maxi(1, roundi(length / BAY))

	func start() -> Transform3D:
		return Transform3D(Basis(along, Vector3.UP, -out), from)

	func end() -> Transform3D:
		return Transform3D(Basis(along, Vector3.UP, -out), from + along * length)

	## Where the bay with this number begins. Bays are stretched a little so
	## that they fill the side.
	func place(bay: int) -> Transform3D:
		var stretch := Basis.from_scale(Vector3(length / (bays * BAY), 1.0, 1.0))
		return Transform3D(Basis(along, Vector3.UP, -out) * stretch,
				from + along * (length * bay / bays))
