# SPDX-License-Identifier: GPL-2.0-or-later
class_name StadiumView
extends Node3D
## The neighbourhood around the cage: a paved island with lawns, trees,
## benches, a kiosk and floodlight masts, streets with lamps and parked cars
## on all four sides, and blocks of flats behind them. It is the same every
## time and is built once, as a handful of large meshes.
##
## Nothing taller than a hedge stands on the side the camera looks from.

const GROUND_SHADER := preload("res://match/shaders/ground.gdshader")
const SCENERY_SHADER := preload("res://match/shaders/scenery.gdshader")
const FOLIAGE_SHADER := preload("res://match/shaders/foliage.gdshader")
const GLOW_SHADER := preload("res://match/shaders/glow.gdshader")

## How far the paved island reaches beyond the fence.
const FAR_MARGIN := 8.0
const NEAR_MARGIN := 6.0
const END_MARGIN := 8.0
const STREET_WIDTH := 7.0
const PAVEMENT_WIDTH := 2.5
const STOREY := 3.0
const GROUND_FLOOR := 3.6
const MAST_HEIGHT := 7.2

## Marks in the alpha of a vertex colour that the scenery shader reads.
const DARK_GLASS := 0.75
const LAMP_GLASS := 0.0

const PLASTER: Array[Color] = [
	Color(0.93, 0.87, 0.75), Color(0.91, 0.78, 0.66), Color(0.78, 0.83, 0.76),
	Color(0.76, 0.81, 0.86), Color(0.86, 0.83, 0.79), Color(0.88, 0.72, 0.6),
	Color(0.9, 0.9, 0.86), Color(0.82, 0.76, 0.68)]
const AWNINGS: Array[Color] = [
	Color(0.78, 0.42, 0.3), Color(0.32, 0.5, 0.5), Color(0.86, 0.72, 0.38),
	Color(0.45, 0.52, 0.36), Color(0.62, 0.42, 0.52)]
const CAR_PAINT: Array[Color] = [
	Color(0.88, 0.88, 0.86), Color(0.58, 0.62, 0.66), Color(0.56, 0.64, 0.54),
	Color(0.8, 0.72, 0.56), Color(0.3, 0.33, 0.38), Color(0.72, 0.42, 0.32)]
const LEAVES: Array[Color] = [
	Color(0.28, 0.46, 0.25), Color(0.33, 0.52, 0.26), Color(0.24, 0.41, 0.27),
	Color(0.38, 0.54, 0.27)]
const STONE := Color(0.62, 0.6, 0.57)
const ROOF := Color(0.45, 0.4, 0.38)
const GLASS := Color(0.27, 0.36, 0.46)
const FRAME := Color(0.94, 0.93, 0.89)
const DOOR := Color(0.36, 0.25, 0.2)
const METAL := Color(0.22, 0.25, 0.27)
const WOOD := Color(0.63, 0.45, 0.28)
const TRUNK := Color(0.4, 0.31, 0.24)
const HEDGE := Color(0.25, 0.4, 0.24)
const LAMP_GLOW := Color(1.0, 0.86, 0.62)

## The parts, for whoever wants to look at them or hide one.
var ground: MeshInstance3D
var houses: MeshInstance3D
var props: MeshInstance3D
var leaves: MeshInstance3D
var pools: MeshInstance3D

var _rng := RandomNumberGenerator.new()
var _materials: Array[ShaderMaterial] = []
var _pool_material := ShaderMaterial.new()
## Half size of the cage with its fence.
var _cage := Vector2.ZERO
## Edges of the paved island: its ends at +-`_east`, the far side at `_far`
## (negative z), the near side at `_near`.
var _east := 0.0
var _far := 0.0
var _near := 0.0
var _lawns: Array[Vector4] = []


func build(pitch: Pitch) -> void:
	_rng.seed = 27
	_cage = Vector2(pitch.half_length + pitch.run_off + Pitch.FENCE_THICKNESS,
			pitch.half_width + pitch.run_off + Pitch.FENCE_THICKNESS)
	_east = _cage.x + END_MARGIN
	_far = -_cage.y - FAR_MARGIN
	_near = _cage.y + NEAR_MARGIN
	_plan_lawns()
	_build_ground()

	var house_builder := MeshBuilder.new()
	_build_blocks(house_builder)
	var scenery := _material(SCENERY_SHADER)
	houses = _show("Houses", house_builder.commit(), scenery, false)

	var prop_builder := MeshBuilder.new()
	var leaf_builder := MeshBuilder.new()
	var pool_builder := MeshBuilder.new()
	_build_masts(prop_builder)
	_build_street_lamps(prop_builder, pool_builder)
	_build_benches(prop_builder)
	_build_kiosk(prop_builder, pool_builder)
	_build_bicycles(prop_builder)
	_build_cars(prop_builder)
	_build_greenery(prop_builder, leaf_builder)
	props = _show("Props", prop_builder.commit(), scenery, true)
	leaves = _show("Leaves", leaf_builder.commit(), _material(FOLIAGE_SHADER), true)
	_pool_material.shader = GLOW_SHADER
	pools = _show("Pools", pool_builder.commit(), _pool_material, false)
	set_lights(0.0, 0.0)


## `lamps` is how brightly street lamps and windows shine, `flood` how much
## light spills out of the cage; both run from 0 to 1.
func set_lights(lamps: float, flood: float) -> void:
	for material in _materials:
		material.set_shader_parameter("lamps", lamps)
		material.set_shader_parameter("flood", flood)
	_pool_material.set_shader_parameter("strength", 0.5 * smoothstep(0.3, 1.0, lamps))
	if pools != null:
		pools.visible = lamps > 0.3


## True if nothing of the neighbourhood stands at this point of the ground,
## `margin` metres around it.
func is_clear(point: Vector3, margin: float) -> bool:
	if props == null:
		return true
	var mesh := props.mesh as ArrayMesh
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for vertex in vertices:
		if absf(vertex.x - point.x) < margin and absf(vertex.z - point.z) < margin \
				and vertex.y > 0.05:
			return false
	return true


# --- ground --------------------------------------------------------------------

func _plan_lawns() -> void:
	var strip := _far + 2.7
	for span: Vector2 in [Vector2(-24.5, -17.5), Vector2(-15.0, -3.5), Vector2(3.5, 15.0),
			Vector2(17.5, _east - 0.8)]:
		_lawns.append(Vector4((span.x + span.y) * 0.5, strip, (span.y - span.x) * 0.5, 2.0))
	for side: float in [-1.0, 1.0]:
		_lawns.append(Vector4(side * (_cage.x + _east + 1.8) * 0.5, 0.0,
				(_east - _cage.x - 3.4) * 0.5, _cage.y - 1.0))
		_lawns.append(Vector4(side * (_east + 1.2) * 0.5, _near - 2.2, (_east - 2.8) * 0.5, 1.4))


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(700.0, 700.0)
	var material := _material(GROUND_SHADER)
	var centre := Vector2(0.0, (_far + _near) * 0.5)
	material.set_shader_parameter("island",
			Vector4(centre.x, centre.y, _east, (_near - _far) * 0.5))
	material.set_shader_parameter("street_width", STREET_WIDTH)
	var lawns := PackedVector4Array(_lawns)
	lawns.resize(12)
	material.set_shader_parameter("lawns", lawns)
	material.set_shader_parameter("lawn_count", _lawns.size())
	material.set_shader_parameter("noise", PitchView.noise_texture(64, 9))
	ground = _show("Ground", plane, material, false)
	ground.position.y = -0.02


# --- houses ----------------------------------------------------------------------

func _build_blocks(builder: MeshBuilder) -> void:
	var back := STREET_WIDTH + PAVEMENT_WIDTH
	var far_front := _far - back
	var near_front := _near + back
	var side_front := _east + back
	var inner := _east - PAVEMENT_WIDTH
	# Far side, facing the pitch, with a street running away at either end.
	_row(builder, Vector3(-inner, 0.0, far_front), 0.0, inner * 2.0, 4, 6, true)
	_row(builder, Vector3(side_front, 0.0, far_front), 0.0, 56.0, 4, 6, true)
	_row(builder, Vector3(-side_front - 56.0, 0.0, far_front), 0.0, 56.0, 4, 6, true)
	# Both ends, facing the pitch.
	var length := (near_front - PAVEMENT_WIDTH * 2.0 - STREET_WIDTH) - (far_front
			+ PAVEMENT_WIDTH * 2.0 + STREET_WIDTH)
	var far_end := far_front + PAVEMENT_WIDTH * 2.0 + STREET_WIDTH
	_row(builder, Vector3(side_front, 0.0, far_end), -PI * 0.5, length, 3, 5, true)
	_row(builder, Vector3(-side_front, 0.0, far_end + length), PI * 0.5, length, 3, 5, true)
	# Behind the camera.
	_row(builder, Vector3(side_front + 56.0, 0.0, near_front), PI, (side_front + 56.0) * 2.0,
			4, 6, false)
	# A second row far away closes the views down the streets.
	_row(builder, Vector3(-130.0, 0.0, far_front - 34.0), 0.0, 260.0, 5, 8, false)
	_row(builder, Vector3(side_front + 34.0, 0.0, -70.0), -PI * 0.5, 130.0, 5, 8, false)
	_row(builder, Vector3(-side_front - 34.0, 0.0, 60.0), PI * 0.5, 130.0, 5, 8, false)


## A row of houses wall to wall. It starts at `corner` and runs `length`
## metres to the right of somebody who stands in front of it; `turn` 0 makes
## it face positive z.
func _row(builder: MeshBuilder, corner: Vector3, turn: float, length: float,
		least_storeys: int, most_storeys: int, detailed: bool) -> void:
	var done := 0.0
	var last_colour := -1
	while done < length - 1.0:
		var width := minf(_rng.randf_range(11.0, 17.0), length - done)
		if length - done - width < 8.0:
			width = length - done
		var colour := _rng.randi_range(0, PLASTER.size() - 1)
		if colour == last_colour:
			colour = (colour + 1) % PLASTER.size()
		last_colour = colour
		builder.transform = Transform3D(Basis(Vector3.UP, turn), corner) \
				* Transform3D(Basis.IDENTITY, Vector3(done, 0.0, 0.0))
		_house(builder, width, _rng.randf_range(11.0, 14.0),
				_rng.randi_range(least_storeys, most_storeys), PLASTER[colour], detailed)
		done += width
	builder.transform = Transform3D.IDENTITY


## One house. Its front is `width` wide, starts at the origin and faces
## positive z; the house reaches `depth` metres back.
func _house(builder: MeshBuilder, width: float, depth: float, storeys: int, plaster: Color,
		detailed: bool) -> void:
	var height := GROUND_FLOOR + (storeys - 1) * STOREY + 0.5
	builder.box_between(Vector3(0.0, 0.0, -depth), Vector3(width, height, 0.0), plaster, ROOF)
	var base := plaster.darkened(0.18).lerp(STONE, 0.35)
	builder.box_between(Vector3(-0.03, 0.0, -0.1), Vector3(width + 0.03, GROUND_FLOOR, 0.08), base)
	builder.box_between(Vector3(-0.06, GROUND_FLOOR - 0.1, -0.1),
			Vector3(width + 0.06, GROUND_FLOOR + 0.1, 0.16), FRAME)
	builder.box_between(Vector3(-0.15, height, -depth - 0.15),
			Vector3(width + 0.15, height + 0.45, 0.15), plaster.lightened(0.12), ROOF)
	if _rng.randf() < 0.7:
		var at := _rng.randf_range(2.0, width - 4.0)
		builder.box_between(Vector3(at, height, -depth * 0.7),
				Vector3(at + 2.6, height + 2.3, -depth * 0.35), plaster.darkened(0.1), ROOF)

	var bays := maxi(2, floori(width / 3.1))
	var bay := width / bays
	var balconies := _rng.randi_range(0, 2) if detailed else 0
	var entrance := _rng.randi_range(0, bays - 1)
	var awning := AWNINGS[_rng.randi_range(0, AWNINGS.size() - 1)]
	for b in bays:
		var x := (b + 0.5) * bay
		for storey in range(1, storeys):
			var sill := GROUND_FLOOR + (storey - 1) * STOREY + 0.95
			var with_balcony := balconies > 0 and b % (balconies + 1) == 0
			if with_balcony:
				_window(builder, x, sill - 0.75, 1.25, 2.25, detailed)
				builder.box_between(Vector3(x - 0.95, sill - 0.85, 0.0),
						Vector3(x + 0.95, sill - 0.73, 0.85), STONE)
				builder.box_between(Vector3(x - 0.95, sill - 0.73, 0.8),
						Vector3(x + 0.95, sill + 0.15, 0.85), METAL)
			else:
				_window(builder, x, sill, 1.25, 1.5, detailed)
		if not detailed:
			continue
		if b == entrance:
			builder.box_between(Vector3(x - 0.7, 0.0, 0.0), Vector3(x + 0.7, 2.5, 0.14), FRAME)
			builder.box_between(Vector3(x - 0.55, 0.0, 0.1), Vector3(x + 0.55, 2.2, 0.17), DOOR)
			_glass(builder, x, 2.24, 1.1, 0.2, 0.15, false)
		elif _rng.randf() < 0.75:
			# A shop front with an awning.
			builder.box_between(Vector3(x - bay * 0.4, 0.45, 0.0),
					Vector3(x + bay * 0.4, 2.75, 0.13), METAL)
			_glass(builder, x, 0.55, bay * 0.8 - 0.2, 2.1, 0.14, true)
			if _rng.randf() < 0.7:
				var stripes := 6
				for i in stripes:
					var from := x - bay * 0.42 + bay * 0.84 * i / stripes
					var to := from + bay * 0.84 / stripes
					builder.quad(Vector3(from, 2.6, 1.05), Vector3(to, 2.6, 1.05),
							Vector3(to, 3.05, 0.1), Vector3(from, 3.05, 0.1),
							awning if i % 2 == 0 else FRAME)
				builder.box_between(Vector3(x - bay * 0.42, 2.45, 1.02),
						Vector3(x + bay * 0.42, 2.6, 1.06), awning)
		else:
			_window(builder, x, 1.1, 1.25, 1.5, true)


## A window with its frame on a house front, its sill at height `sill`.
func _window(builder: MeshBuilder, x: float, sill: float, width: float, height: float,
		framed: bool) -> void:
	if framed:
		builder.box_between(Vector3(x - width * 0.5 - 0.09, sill - 0.09, 0.0),
				Vector3(x + width * 0.5 + 0.09, sill + height + 0.09, 0.06), FRAME)
	_glass(builder, x, sill, width, height, 0.07 if framed else 0.01, _rng.randf() < 0.5)


## A pane of glass on a house front. A pane that `lights` shines at night.
func _glass(builder: MeshBuilder, x: float, bottom: float, width: float, height: float,
		out: float, lights: bool) -> void:
	builder.mark = _rng.randf_range(0.3, 0.65) if lights else DARK_GLASS
	var colour := GLASS.lightened(_rng.randf_range(0.0, 0.16))
	builder.quad(Vector3(x - width * 0.5, bottom, out), Vector3(x + width * 0.5, bottom, out),
			Vector3(x + width * 0.5, bottom + height, out),
			Vector3(x - width * 0.5, bottom + height, out), colour)
	builder.mark = 1.0


# --- lights ----------------------------------------------------------------------

## A mast with three floodlights at every corner of the cage.
func _build_masts(builder: MeshBuilder) -> void:
	for x_sign: float in [-1.0, 1.0]:
		for z_sign: float in [-1.0, 1.0]:
			var foot := Vector3(x_sign * (_cage.x + 0.7), 0.0, z_sign * (_cage.y + 0.7))
			var top := foot + Vector3.UP * MAST_HEIGHT
			builder.box(foot + Vector3.UP * 0.2, Vector3(0.5, 0.4, 0.5), STONE)
			builder.bar(foot, top, 0.11, METAL, 8, 0.07)
			# The lights look at the middle of the pitch.
			var aim := Vector3(-foot.x, -MAST_HEIGHT, -foot.z).normalized()
			var across := aim.cross(Vector3.UP).normalized()
			builder.bar(top - across * 0.9, top + across * 0.9, 0.05, METAL, 6)
			for i in [-1, 0, 1]:
				var saved := builder.transform
				builder.transform = Transform3D(Basis(across, across.cross(aim), -aim),
						top + across * (i * 0.65) + aim * 0.12 + Vector3.UP * 0.05)
				builder.box(Vector3.ZERO, Vector3(0.5, 0.34, 0.2), METAL)
				builder.mark = LAMP_GLASS
				builder.quad(Vector3(-0.21, -0.13, -0.105), Vector3(-0.21, 0.13, -0.105),
						Vector3(0.21, 0.13, -0.105), Vector3(0.21, -0.13, -0.105), Color.WHITE)
				builder.mark = 1.0
				builder.transform = saved


func _build_street_lamps(builder: MeshBuilder, pool_builder: MeshBuilder) -> void:
	var kerb := STREET_WIDTH + 0.7
	for x: float in [-60.0, -44.0, -28.0, -12.0, 4.0, 20.0, 36.0, 52.0]:
		_street_lamp(builder, pool_builder, Vector3(x, 0.0, _far - kerb), Vector3(0.0, 0.0, 1.0))
	for side: float in [-1.0, 1.0]:
		for z: float in [-12.0, 6.0]:
			_street_lamp(builder, pool_builder, Vector3(side * (_east + kerb), 0.0, z),
					Vector3(-side, 0.0, 0.0))
	# Low lamps with a globe along the path behind the far fence.
	for x: float in [-16.25, 0.0, 16.25]:
		var foot := Vector3(x, 0.0, _far + 2.7)
		builder.bar(foot, foot + Vector3.UP * 3.0, 0.05, METAL, 6)
		builder.mark = LAMP_GLASS
		builder.ellipsoid(foot + Vector3.UP * 3.2, Vector3(0.24, 0.24, 0.24), 8, 4, Color.WHITE)
		builder.mark = 1.0
		_pool(pool_builder, foot, 7.0)


## A lamp on a post whose arm reaches `over` the street.
func _street_lamp(builder: MeshBuilder, pool_builder: MeshBuilder, foot: Vector3,
		over: Vector3) -> void:
	var top := foot + Vector3.UP * 5.4
	var head := top + over * 1.5 + Vector3.UP * 0.15
	builder.bar(foot, top, 0.085, METAL, 6, 0.06)
	builder.bar(top, head, 0.05, METAL, 6)
	var across := over.cross(Vector3.UP)
	var saved := builder.transform
	builder.transform = Transform3D(Basis(over, Vector3.UP, across), head)
	builder.box(Vector3(0.2, 0.0, 0.0), Vector3(0.75, 0.12, 0.3), METAL)
	builder.mark = LAMP_GLASS
	builder.box(Vector3(0.22, -0.075, 0.0), Vector3(0.6, 0.03, 0.22), Color.WHITE)
	builder.mark = 1.0
	builder.transform = saved
	_pool(pool_builder, head + over * 0.2, 11.0)


## A pool of light on the ground under `lamp`.
func _pool(builder: MeshBuilder, lamp: Vector3, size: float) -> void:
	var h := size * 0.5
	var at := Vector3(lamp.x, 0.0, lamp.z)
	builder.quad(at + Vector3(-h, 0.0, h), at + Vector3(h, 0.0, h), at + Vector3(h, 0.0, -h),
			at + Vector3(-h, 0.0, -h), LAMP_GLOW,
			Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0))


# --- street furniture --------------------------------------------------------------

func _build_benches(builder: MeshBuilder) -> void:
	var z := -_cage.y - 2.1
	for x: float in [-20.0, -9.5, 9.5, 20.0]:
		builder.transform = Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z))
		for side: float in [-0.75, 0.75]:
			builder.box(Vector3(side, 0.22, 0.0), Vector3(0.07, 0.44, 0.42), METAL)
			builder.box(Vector3(side, 0.66, -0.2), Vector3(0.07, 0.46, 0.06), METAL)
		for i in 3:
			builder.box(Vector3(0.0, 0.46, -0.13 + i * 0.14), Vector3(1.8, 0.04, 0.12), WOOD)
		for i in 2:
			builder.box(Vector3(0.0, 0.66 + i * 0.16, -0.23), Vector3(1.8, 0.12, 0.04), WOOD)
		# A litter bin beside it.
		builder.bar(Vector3(1.35, 0.0, -0.05), Vector3(1.35, 0.8, -0.05), 0.2, METAL, 8)
		builder.bar(Vector3(1.35, 0.8, -0.05), Vector3(1.35, 0.84, -0.05), 0.22, STONE, 8)
	builder.transform = Transform3D.IDENTITY


## A snack kiosk at the far left corner of the island, its hatch towards
## the pitch.
func _build_kiosk(builder: MeshBuilder, pool_builder: MeshBuilder) -> void:
	var wall := Color(0.9, 0.86, 0.76)
	var accent := Color(0.3, 0.5, 0.5)
	builder.transform = Transform3D(Basis.IDENTITY, Vector3(-_east + 3.2, 0.0, _far + 2.8))
	builder.box_between(Vector3(-2.0, 0.0, -1.4), Vector3(2.0, 0.9, 1.4), accent)
	builder.box_between(Vector3(-2.0, 0.9, -1.4), Vector3(2.0, 2.6, 1.4), wall)
	builder.box_between(Vector3(-2.3, 2.6, -1.7), Vector3(2.3, 2.78, 1.9), accent.darkened(0.2))
	# The hatch, a counter under it and a striped awning over it.
	builder.box_between(Vector3(-1.5, 0.98, 1.4), Vector3(1.5, 2.2, 1.43), METAL)
	builder.mark = 0.3
	builder.quad(Vector3(-1.4, 1.05, 1.44), Vector3(1.4, 1.05, 1.44), Vector3(1.4, 2.12, 1.44),
			Vector3(-1.4, 2.12, 1.44), Color(0.36, 0.3, 0.26))
	builder.mark = 1.0
	builder.box_between(Vector3(-1.6, 0.92, 1.4), Vector3(1.6, 0.99, 1.75), WOOD)
	var stripes := 8
	for i in stripes:
		var from := -1.8 + 3.6 * i / stripes
		var to := from + 3.6 / stripes
		builder.quad(Vector3(from, 2.05, 2.55), Vector3(to, 2.05, 2.55), Vector3(to, 2.55, 1.42),
				Vector3(from, 2.55, 1.42), accent if i % 2 == 0 else FRAME)
		builder.quad(Vector3(from, 2.55, 1.42), Vector3(to, 2.55, 1.42), Vector3(to, 2.05, 2.55),
				Vector3(from, 2.05, 2.55), (accent if i % 2 == 0 else FRAME).darkened(0.25))
	# A door at the side and a standing table in front.
	builder.box_between(Vector3(2.0, 0.0, -0.9), Vector3(2.03, 2.05, -0.05), DOOR)
	for x: float in [-1.2, 3.1]:
		builder.bar(Vector3(x, 0.0, 3.3), Vector3(x, 1.05, 3.3), 0.04, METAL, 6)
		builder.bar(Vector3(x, 1.05, 3.3), Vector3(x, 1.09, 3.3), 0.36, FRAME, 10)
		builder.bar(Vector3(x, 0.0, 3.3), Vector3(x, 0.03, 3.3), 0.24, METAL, 8)
	_pool(pool_builder, builder.transform * Vector3(0.0, 0.0, 2.6), 8.0)
	builder.transform = Transform3D.IDENTITY


## A rack with bicycles behind the far fence.
func _build_bicycles(builder: MeshBuilder) -> void:
	var z := -_cage.y - 2.2
	var paints: Array[Color] = [Color(0.85, 0.68, 0.25), Color(0.3, 0.52, 0.52),
		Color(0.55, 0.58, 0.62)]
	for i in 4:
		var x := 13.2 + i * 0.75
		builder.bar(Vector3(x - 0.2, 0.0, z - 0.5), Vector3(x - 0.2, 0.75, z - 0.5), 0.025,
				METAL, 5)
		builder.bar(Vector3(x - 0.2, 0.75, z - 0.5), Vector3(x - 0.2, 0.75, z + 0.1), 0.025,
				METAL, 5)
		if i == 2:
			continue
		builder.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 + _rng.randf_range(-0.1, 0.1))
				* Basis(Vector3.RIGHT, _rng.randf_range(-0.08, 0.08)), Vector3(x, 0.0, z))
		_bicycle(builder, paints[i % paints.size()])
		builder.transform = Transform3D.IDENTITY


## A bicycle that stands at the origin and points along positive x.
func _bicycle(builder: MeshBuilder, paint: Color) -> void:
	var radius := 0.33
	var rear := Vector3(-0.52, radius, 0.0)
	var front := Vector3(0.52, radius, 0.0)
	var tyre := Color(0.12, 0.12, 0.13)
	for hub: Vector3 in [rear, front]:
		var steps := 12
		for i in steps:
			var a := TAU * i / steps
			var b := TAU * (i + 1) / steps
			builder.bar(hub + Vector3(cos(a), sin(a), 0.0) * radius,
					hub + Vector3(cos(b), sin(b), 0.0) * radius, 0.022, tyre, 4)
		for i in 4:
			var a := PI * i / 4.0
			var spoke := Vector3(cos(a), sin(a), 0.0) * radius
			builder.bar(hub - spoke, hub + spoke, 0.006, STONE, 3)
	var crank := Vector3(-0.08, 0.3, 0.0)
	var seat := Vector3(-0.22, 0.84, 0.0)
	var steer := Vector3(0.36, 0.86, 0.0)
	builder.bar(crank, seat, 0.02, paint, 5)
	builder.bar(crank, steer + Vector3(0.02, -0.14, 0.0), 0.022, paint, 5)
	builder.bar(seat + Vector3(0.03, -0.1, 0.0), steer + Vector3(0.0, -0.06, 0.0), 0.02, paint, 5)
	builder.bar(crank, rear, 0.014, paint, 4)
	builder.bar(seat + Vector3(0.03, -0.1, 0.0), rear, 0.014, paint, 4)
	builder.bar(steer + Vector3(-0.03, 0.08, 0.0), front, 0.018, paint, 5)
	builder.bar(steer + Vector3(-0.03, 0.08, -0.26), steer + Vector3(-0.03, 0.08, 0.26), 0.014,
			METAL, 4)
	builder.box(seat + Vector3(-0.02, 0.05, 0.0), Vector3(0.26, 0.05, 0.13), tyre)


func _build_cars(builder: MeshBuilder) -> void:
	var near_kerb := _far - 1.15
	var far_kerb := _far - STREET_WIDTH + 1.15
	var spots: Array[Vector3] = [
		Vector3(-23.0, 0.0, near_kerb), Vector3(-8.5, 0.0, near_kerb),
		Vector3(11.0, 0.0, near_kerb), Vector3(26.5, 0.0, near_kerb),
		Vector3(-15.0, 0.0, far_kerb), Vector3(3.0, 0.0, far_kerb), Vector3(19.5, 0.0, far_kerb)]
	for i in spots.size():
		var turn := 0.0 if spots[i].z == near_kerb else PI
		builder.transform = Transform3D(Basis(Vector3.UP, turn + _rng.randf_range(-0.03, 0.03)),
				spots[i])
		_car(builder, CAR_PAINT[(i * 5 + 1) % CAR_PAINT.size()])
	for side: float in [-1.0, 1.0]:
		builder.transform = Transform3D(Basis(Vector3.UP, PI * 0.5),
				Vector3(side * (_east + 1.15), 0.0, side * 5.0 - 3.0))
		_car(builder, CAR_PAINT[int(side) + 3])
	builder.transform = Transform3D.IDENTITY


## A small car that stands at the origin and points along positive x.
func _car(builder: MeshBuilder, paint: Color) -> void:
	var tyre := Color(0.1, 0.1, 0.11)
	builder.box_between(Vector3(-2.0, 0.3, -0.84), Vector3(2.0, 0.86, 0.84), paint)
	builder.box_between(Vector3(-2.06, 0.3, -0.8), Vector3(2.06, 0.5, 0.8), METAL)
	# The cabin narrows towards its roof.
	var low := Vector3(1.25, 0.86, 0.8)
	var high := Vector3(0.85, 1.42, 0.68)
	var back := -0.25
	var glass := GLASS.darkened(0.25)
	builder.quad(Vector3(back - high.x, high.y, high.z), Vector3(back + high.x, high.y, high.z),
			Vector3(back + high.x, high.y, -high.z), Vector3(back - high.x, high.y, -high.z), paint)
	builder.mark = DARK_GLASS
	for z_sign: float in [-1.0, 1.0]:
		var a := Vector3(back - low.x, low.y, z_sign * low.z)
		var b := Vector3(back + low.x, low.y, z_sign * low.z)
		var c := Vector3(back + high.x, high.y, z_sign * high.z)
		var d := Vector3(back - high.x, high.y, z_sign * high.z)
		if z_sign > 0.0:
			builder.quad(a, b, c, d, glass)
		else:
			builder.quad(b, a, d, c, glass)
	builder.quad(Vector3(back + low.x, low.y, low.z), Vector3(back + low.x, low.y, -low.z),
			Vector3(back + high.x, high.y, -high.z), Vector3(back + high.x, high.y, high.z), glass)
	builder.quad(Vector3(back - low.x, low.y, -low.z), Vector3(back - low.x, low.y, low.z),
			Vector3(back - high.x, high.y, high.z), Vector3(back - high.x, high.y, -high.z), glass)
	builder.mark = 1.0
	for x: float in [-1.25, 1.25]:
		for z_sign: float in [-1.0, 1.0]:
			builder.bar(Vector3(x, 0.32, z_sign * 0.62), Vector3(x, 0.32, z_sign * 0.86), 0.32,
					tyre, 10)
	for z: float in [-0.6, 0.6]:
		builder.box(Vector3(2.0, 0.66, z), Vector3(0.05, 0.12, 0.3), FRAME)
		builder.box(Vector3(-2.0, 0.66, z), Vector3(0.05, 0.12, 0.3), Color(0.7, 0.2, 0.18))


# --- trees and hedges ----------------------------------------------------------------

func _build_greenery(builder: MeshBuilder, leaf_builder: MeshBuilder) -> void:
	var strip := _far + 2.7
	for x: float in [-21.0, -12.5, -6.0, 6.0, 12.5, 21.0, 27.5]:
		_tree(builder, leaf_builder, Vector3(x + _rng.randf_range(-0.4, 0.4), 0.0,
				strip + _rng.randf_range(-0.3, 0.5)), _rng.randf_range(4.4, 5.8))
	for side: float in [-1.0, 1.0]:
		for z: float in [-8.5, -0.5, 7.5]:
			_tree(builder, leaf_builder, Vector3(side * (_east - 3.1), 0.0,
					z + _rng.randf_range(-0.6, 0.6)), _rng.randf_range(4.2, 5.4))
	# Along the streets, beyond them.
	var beyond := STREET_WIDTH + 0.9
	for x: float in [-52.0, -36.0, -20.0, -4.0, 12.0, 28.0, 44.0]:
		_tree(builder, leaf_builder, Vector3(x, 0.0, _far - beyond), _rng.randf_range(4.6, 5.6))
	for side: float in [-1.0, 1.0]:
		for z: float in [-3.0, 13.0]:
			_tree(builder, leaf_builder, Vector3(side * (_east + beyond), 0.0, z),
					_rng.randf_range(4.6, 5.6))

	for i in 4:
		var lawn := _lawns[i]
		_hedge(leaf_builder, Vector3(lawn.x - lawn.z + 0.2, 0.0, lawn.y - 1.9),
				Vector3(lawn.x + lawn.z - 0.2, 1.05, lawn.y - 1.2))
	for side: float in [-1.0, 1.0]:
		_hedge(leaf_builder, Vector3(side * (_east - 1.0), 0.0, -_cage.y + 1.5),
				Vector3(side * (_east - 1.7), 1.0, _cage.y - 1.5))
		_hedge(leaf_builder, Vector3(side * 2.5, 0.0, _near - 1.6),
				Vector3(side * (_east - 1.6), 0.7, _near - 1.0))


func _tree(builder: MeshBuilder, leaf_builder: MeshBuilder, foot: Vector3, height: float) -> void:
	var fork := height * 0.42
	builder.bar(foot, foot + Vector3.UP * (fork + 0.6), 0.16, TRUNK, 6, 0.08)
	var crown := height - fork
	var colour := LEAVES[_rng.randi_range(0, LEAVES.size() - 1)]
	var blobs := 3
	for i in blobs:
		var size := crown * _rng.randf_range(0.42, 0.56) * (1.0 if i == 0 else 0.78)
		var centre := foot + Vector3.UP * (fork + crown * 0.5)
		if i > 0:
			var angle := _rng.randf() * TAU
			centre += Vector3(cos(angle), _rng.randf_range(-0.25, 0.3), sin(angle)) * crown * 0.3
		leaf_builder.transform = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), centre)
		leaf_builder.mark = clampf(0.45 + 0.2 * i, 0.0, 1.0)
		leaf_builder.ellipsoid(Vector3.ZERO, Vector3(size, size * 0.88, size), 7, 4,
				colour.lightened(_rng.randf_range(-0.05, 0.08)), 0.0, PI, false)
	leaf_builder.mark = 1.0
	leaf_builder.transform = Transform3D.IDENTITY


func _hedge(builder: MeshBuilder, corner_1: Vector3, corner_2: Vector3) -> void:
	builder.mark = 0.0
	builder.box_between(corner_1, corner_2, HEDGE, HEDGE.lightened(0.1))
	builder.mark = 1.0


# --- building blocks ---------------------------------------------------------------

func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("flood_reach", _cage * 1.75)
	_materials.append(material)
	return material


func _show(part: String, mesh: Mesh, material: Material, shadows: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.layers = MatchLighting.SURROUNDINGS_LAYER
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
