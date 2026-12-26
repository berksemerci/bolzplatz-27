# SPDX-License-Identifier: GPL-2.0-or-later
class_name SchoolScenery
extends GroundScenery
## A schoolyard: the cage stands on the tarred yard of a school. The long
## school building with its rows of large windows closes the far side and the
## gym the left end; a railing with a gate runs along the streets past the
## near side and the right end. On the yard stand a climbing frame on sand, a
## covered bicycle stand, table tennis tables, a basketball post, trees in
## planters and benches, and games are painted on the tar. Behind the school
## lies its sports ground, and terraced houses stand across the streets.

const STOREY := 3.4
const PLINTH := 0.3
const SCHOOL_DEPTH := 13.0
const GYM_WIDTH := 18.0
const GYM_HEIGHT := 7.4
## How far the school's land reaches beyond the gym.
const BESIDE_GYM := 12.0
const TAR := Color(0.5, 0.5, 0.51)
const ASPHALT := Color(0.33, 0.34, 0.37)
const MEADOW := Color(0.37, 0.52, 0.28)
const TURF := Color(0.42, 0.6, 0.3)
const SAND := Color(0.82, 0.74, 0.54)
const ASH := Color(0.68, 0.39, 0.3)
const CONCRETE := Color(0.66, 0.66, 0.64)
const CHALK := Color(0.93, 0.93, 0.9)
const TYRE := Color(0.12, 0.12, 0.13)
## The colours of things to play on and of the games on the tar.
const TOYS: Array[Color] = [
	Color(0.85, 0.27, 0.22), Color(0.2, 0.47, 0.75), Color(0.95, 0.75, 0.2),
	Color(0.3, 0.62, 0.35)]
const FIELDS: Array[Color] = [
	Color(0.8, 0.72, 0.42), Color(0.46, 0.36, 0.26), Color(0.5, 0.6, 0.3)]

## Where the front of the school stands, and its back.
var _front := 0.0
var _back := 0.0
## Where the school begins at the gym's wall to the yard, and where it ends.
var _left := 0.0
var _right := 0.0
## Where the gym ends towards the near side.
var _gym_end := 2.0
## The edge of the school's land beyond the gym.
var _block_left := 0.0
var _storeys := 2
var _wall := Color.WHITE
## Where along the school its entrance is.
var _entrance := 0.0


func build(view: StadiumView) -> void:
	var rng := view.rng
	var colours := view.plaster()
	view.streets = [false, true, false, true]
	view.island_floor = StadiumView.Floor.HARD
	view.island_colour = TAR
	view.outside_floor = StadiumView.Floor.GRASS
	view.outside_colour = MEADOW
	_front = view.far - StadiumView.STREET_WIDTH
	_back = _front - SCHOOL_DEPTH
	_left = -view.east - 0.6
	_right = view.east - 2.2
	_block_left = _left - GYM_WIDTH - BESIDE_GYM
	_storeys = rng.randi_range(2, 3)
	_wall = colours[rng.randi_range(0, colours.size() - 1)]
	var bays := maxi(5, roundi((_right - _left) / 3.0))
	var bay := (_right - _left) / bays
	_entrance = _left + (clampi(roundi(-_left / bay - 0.5), 1, bays - 2) + 0.5) * bay
	_pave(view)
	_build_school(view, bays)
	_build_gym(view)
	_build_frame(view, Vector3(-17.2, 0.0, view.far - 0.2))
	_build_shelter(view, 10.5, 22.5, _front + 2.3)
	_build_yard(view)
	_paint_games(view)
	_build_boundary(view)
	_build_lamps(view)
	_build_behind(view)
	_build_cars(view)
	_build_houses(view)
	_build_trees(view)


# --- the ground ---------------------------------------------------------------------

func _pave(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var hard := StadiumView.Floor.HARD
	var grass := StadiumView.Floor.GRASS
	var slabs := StadiumView.Floor.SLABS
	var lawn := StadiumView.LAWN
	# The yard beyond the island: up to the school and behind it, and round the gym.
	_patch(view, _block_left, view.east, _back - 3.0, view.far, hard, TAR)
	_patch(view, _block_left, -view.east, view.far, view.near, hard, TAR)
	_patch(view, _block_left + 1.4, -view.east - 1.2, _gym_end + 2.2, view.near - 1.6, grass,
			lawn)
	_patch(view, _block_left + 1.4, _left - GYM_WIDTH - 1.6, _back + 0.5, _gym_end + 0.6, grass,
			lawn)
	# Narrow lawns under the windows of the school, and along the near side.
	_patch(view, _left + 0.9, _entrance - 3.4, _front + 0.35, _front + 1.45, grass, lawn)
	_patch(view, _entrance + 3.4, _right - 0.5, _front + 0.35, _front + 1.45, grass, lawn)
	for side: float in [-1.0, 1.0]:
		_patch(view, side * 3.2, side * (view.east - 1.8), view.near - 3.5, view.near - 1.3,
				grass, lawn)
	# Sand under the climbing frame.
	_patch(view, -24.2, -12.4, view.far - 3.6, view.far + 3.2, StadiumView.Floor.GRAVEL, SAND)
	# The sports ground behind the school: a running track, a pit to jump
	# into and a field.
	_patch(view, _block_left + 3.0, 3.0, _back - 8.4, _back - 4.6, hard, ASH)
	_patch(view, 4.6, 9.6, _back - 8.0, _back - 5.0, StadiumView.Floor.GRAVEL, SAND)
	_patch(view, _block_left + 3.0, 3.0, _back - 38.0, _back - 10.0, grass, TURF)
	# The streets behind the school's land and past its left edge.
	var back_street := _back - 42.0
	_patch(view, _block_left - street, view.east, back_street - street, back_street, hard,
			ASPHALT)
	_patch(view, _block_left - street, _block_left, back_street, view.near, hard, ASPHALT)
	# Pavements under the houses across the streets.
	var reach := TerracesScenery.PAVEMENT + TerracesScenery.FRONT_GARDEN \
			+ TerracesScenery.HOUSE_DEPTH
	var paving := StadiumView.PAVING
	_patch(view, _block_left - street - reach, view.east, view.near + street,
			view.near + street + reach, slabs, paving)
	_patch(view, view.east + street, view.east + street + reach + 28.0, view.near + street,
			view.near + street + reach, slabs, paving)
	_patch(view, view.east + street, view.east + street + reach, back_street - street - 16.0,
			view.near, slabs, paving)
	_patch(view, _block_left - street - reach, _block_left - street, back_street, view.near,
			slabs, paving)
	# Fields, each sown with something else.
	var rng := view.rng
	var fields: Array[Vector4] = [
		Vector4(-60.0, back_street - 62.0, 56.0, 30.0), Vector4(62.0, back_street - 58.0, 52.0, 28.0),
		Vector4(144.0, -50.0, 36.0, 48.0), Vector4(-150.0, -20.0, 38.0, 56.0),
		Vector4(-20.0, 132.0, 64.0, 28.0)]
	for i in fields.size():
		var field := fields[i]
		var colour: Color = FIELDS[(i + view.place.details) % FIELDS.size()]
		var kind := StadiumView.Floor.BEDS if colour == FIELDS[1] else grass
		view.add_patch(Vector2(field.x + rng.randf_range(-4.0, 4.0),
				field.y + rng.randf_range(-4.0, 4.0)), Vector2(field.z, field.w), kind, colour)


## Paints the rectangle between two corners.
func _patch(view: StadiumView, x_1: float, x_2: float, z_1: float, z_2: float,
		kind: StadiumView.Floor, colour: Color) -> void:
	view.add_patch(Vector2((x_1 + x_2) * 0.5, (z_1 + z_2) * 0.5),
			Vector2(absf(x_2 - x_1) * 0.5, absf(z_2 - z_1) * 0.5), kind, colour)


# --- the school ---------------------------------------------------------------------

## The long building on the far side: classrooms behind large windows, panels
## in the ground's paint under them, the entrance under a canopy.
func _build_school(view: StadiumView, bays: int) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var accent := view.place.accent
	var length := _right - _left
	var depth := SCHOOL_DEPTH
	var bay := length / bays
	var top := PLINTH + _storeys * STOREY + 0.3
	var entrance := roundi((_entrance - _left) / bay - 0.5)
	builder.transform = Transform3D(Basis.IDENTITY, Vector3(_left, 0.0, _front))
	view.prop_builder.transform = builder.transform
	builder.box_between(Vector3(0.0, 0.0, -depth), Vector3(length, top, 0.0), _wall)
	builder.box_between(Vector3(-0.04, 0.0, -depth - 0.04), Vector3(length + 0.04, PLINTH, 0.06),
			StadiumView.STONE)
	builder.box_between(Vector3(-0.25, top, -depth - 0.25),
			Vector3(length + 0.25, top + 0.25, 0.25), StadiumView.FRAME)
	_hipped_roof(view, length, depth, top + 0.25)
	for i in bays:
		var x := (i + 0.5) * bay
		for storey in _storeys:
			var level := PLINTH + storey * STOREY
			var sill := level + 0.88
			TerracesScenery.pane(view, Vector3(x + 1.1, sill, -depth - 0.02),
					Vector3(x - 1.1, sill, -depth - 0.02), Vector3(x - 1.1, sill + 1.9, -depth - 0.02),
					Vector3(x + 1.1, sill + 1.9, -depth - 0.02), rng.randf() < 0.25)
			if i == entrance:
				continue
			builder.quad(Vector3(x - bay * 0.5 + 0.23, level + 0.08, 0.015),
					Vector3(x + bay * 0.5 - 0.23, level + 0.08, 0.015),
					Vector3(x + bay * 0.5 - 0.23, level + 0.78, 0.015),
					Vector3(x - bay * 0.5 + 0.23, level + 0.78, 0.015), accent)
			_classroom_window(view, x, sill, bay - 0.66, 2.05)
	_build_entrance(view, (entrance + 0.5) * bay, top)
	# Windows in the end of the building towards the street.
	for storey in _storeys:
		var sill := PLINTH + storey * STOREY + 0.88
		for z: float in [-depth * 0.3, -depth * 0.7]:
			var a := Vector3(length + 0.02, sill, z + 1.0)
			var b := Vector3(length + 0.02, sill, z - 1.0)
			TerracesScenery.pane(view, a, b, b + Vector3.UP * 2.05, a + Vector3.UP * 2.05,
					rng.randf() < 0.3)
	builder.transform = Transform3D.IDENTITY
	view.prop_builder.transform = Transform3D.IDENTITY


## A window of a classroom on a wall that faces positive z at the transform
## of `house_builder`: one large pane behind glazing bars.
func _classroom_window(view: StadiumView, x: float, sill: float, width: float,
		height: float) -> void:
	var builder := view.house_builder
	var frame := StadiumView.FRAME
	var half := width * 0.5
	builder.box_between(Vector3(x - half - 0.1, sill - 0.1, 0.0),
			Vector3(x + half + 0.1, sill + height + 0.1, 0.07), frame)
	view.glass(x, sill, width, height, 0.08, view.rng.randf() < 0.3)
	for part: float in [-1.0, 1.0]:
		var at := x + part * width / 6.0
		builder.quad(Vector3(at - 0.035, sill, 0.09), Vector3(at + 0.035, sill, 0.09),
				Vector3(at + 0.035, sill + height, 0.09), Vector3(at - 0.035, sill + height, 0.09),
				frame)
	var bar := sill + height * 0.68
	builder.quad(Vector3(x - half, bar - 0.035, 0.09), Vector3(x + half, bar - 0.035, 0.09),
			Vector3(x + half, bar + 0.035, 0.09), Vector3(x - half, bar + 0.035, 0.09), frame)


## Steps, a double door in the ground's paint under a canopy with a lamp, and
## the glass of the staircase above it.
func _build_entrance(view: StadiumView, x: float, top: float) -> void:
	var builder := view.house_builder
	var accent := view.place.accent
	var frame := StadiumView.FRAME
	for i in 3:
		builder.box_between(Vector3(x - 2.4 + 0.3 * i, 0.1 * i, 0.0),
				Vector3(x + 2.4 - 0.3 * i, 0.1 * (i + 1), 1.5 - 0.35 * i), StadiumView.STONE)
	builder.box_between(Vector3(x - 1.3, PLINTH, 0.0), Vector3(x + 1.3, 2.95, 0.1), frame)
	for side: float in [-1.0, 1.0]:
		builder.box_between(Vector3(x + side * 0.04, PLINTH, 0.07),
				Vector3(x + side * 1.14, 2.45, 0.14), accent)
		view.glass(x + side * 0.59, 1.25, 0.7, 0.95, 0.15, true)
	view.glass(x, 2.5, 2.28, 0.37, 0.11, true)
	builder.box_between(Vector3(x - 2.8, 3.04, 0.0), Vector3(x + 2.8, 3.26, 2.5), accent,
			StadiumView.ROOF)
	for side: float in [-1.0, 1.0]:
		view.prop_builder.bar(Vector3(x + side * 2.55, 0.0, 2.25),
				Vector3(x + side * 2.55, 3.04, 2.25), 0.07, StadiumView.METAL, 6)
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(Vector3(x, 3.02, 1.3), Vector3(1.4, 0.05, 0.22), Color.WHITE)
	builder.mark = 1.0
	view.pool(builder.transform * Vector3(x, 3.0, 1.6), 9.0)
	var from := 3.75
	var to := top - 0.5
	builder.box_between(Vector3(x - 1.2, from - 0.1, 0.0), Vector3(x + 1.2, to + 0.1, 0.07), frame)
	view.glass(x, from, 2.2, to - from, 0.08, true)
	for storey in range(1, _storeys):
		var level := PLINTH + storey * STOREY + STOREY * 0.5
		builder.quad(Vector3(x - 1.1, level - 0.06, 0.09), Vector3(x + 1.1, level - 0.06, 0.09),
				Vector3(x + 1.1, level + 0.06, 0.09), Vector3(x - 1.1, level + 0.06, 0.09), frame)
	builder.quad(Vector3(x - 0.04, from, 0.09), Vector3(x + 0.04, from, 0.09),
			Vector3(x + 0.04, to, 0.09), Vector3(x - 0.04, to, 0.09), frame)


## A low tiled roof with four slopes over a building `length` by `depth`
## at the transform of `house_builder`, and a small bell turret on its ridge.
func _hipped_roof(view: StadiumView, length: float, depth: float, eaves: float) -> void:
	var builder := view.house_builder
	var tile: Color = TerracesScenery.tiles(view)[0]
	var over := 0.5
	var ridge := eaves + 2.3
	var half := depth * 0.5
	var a := Vector3(-over, eaves, over)
	var b := Vector3(length + over, eaves, over)
	var c := Vector3(length + over, eaves, -depth - over)
	var d := Vector3(-over, eaves, -depth - over)
	var left := Vector3(half, ridge, -half)
	var right := Vector3(length - half, ridge, -half)
	builder.quad(a, b, right, left, tile)
	builder.quad(c, d, left, right, tile.darkened(0.06))
	builder.triangle(d, a, left, tile.darkened(0.1))
	builder.triangle(b, c, right, tile.darkened(0.03))
	var x := _entrance - _left
	var copper := Color(0.42, 0.62, 0.55)
	builder.box_between(Vector3(x - 0.8, ridge - 0.4, -half - 0.8),
			Vector3(x + 0.8, ridge + 1.3, -half + 0.8), _wall)
	for side: float in [-1.0, 1.0]:
		builder.quad(Vector3(x - 0.5 * side, ridge + 0.3, -half + 0.81 * side),
				Vector3(x + 0.5 * side, ridge + 0.3, -half + 0.81 * side),
				Vector3(x + 0.5 * side, ridge + 1.1, -half + 0.81 * side),
				Vector3(x - 0.5 * side, ridge + 1.1, -half + 0.81 * side), StadiumView.METAL)
	var rings: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(ridge + 1.3, 1.45, 1.45, copper, Vector2(x, -half)),
		MeshBuilder.Ring.new(ridge + 2.7, 0.0, 0.0, copper, Vector2(x, -half))]
	var saved := builder.transform
	builder.transform = saved * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3.ZERO)
	var turned := Vector2(x, -half).rotated(PI * 0.25)
	rings[0].offset = turned
	rings[1].offset = turned
	builder.loft(rings, 4, false)
	builder.transform = saved


## The gym at the left end of the yard: high windows, a door, and a goal
## and a target painted on its wall to kick a ball at.
func _build_gym(view: StadiumView) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var accent := view.place.accent
	var frame := StadiumView.FRAME
	var wall := _wall.darkened(0.06)
	var x_0 := _left - GYM_WIDTH
	var x_1 := _left
	var z_0 := _back
	var z_1 := _gym_end
	var top := GYM_HEIGHT
	builder.box_between(Vector3(x_0, 0.0, z_0), Vector3(x_1, top, z_1), wall)
	builder.box_between(Vector3(x_0 - 0.05, 0.0, z_0 - 0.05), Vector3(x_1 + 0.05, 0.7, z_1 + 0.05),
			StadiumView.STONE)
	# A roof with two shallow slopes.
	var over := 0.4
	var ridge_x := (x_0 + x_1) * 0.5
	var ridge := top + 1.5
	var roof := StadiumView.ROOF.lerp(StadiumView.METAL, 0.3)
	builder.quad(Vector3(x_1 + over, top, z_1 + over), Vector3(x_1 + over, top, z_0 - over),
			Vector3(ridge_x, ridge, z_0 - over), Vector3(ridge_x, ridge, z_1 + over), roof)
	builder.quad(Vector3(x_0 - over, top, z_0 - over), Vector3(x_0 - over, top, z_1 + over),
			Vector3(ridge_x, ridge, z_1 + over), Vector3(ridge_x, ridge, z_0 - over),
			roof.darkened(0.08))
	builder.triangle(Vector3(x_0, top, z_1), Vector3(x_1, top, z_1), Vector3(ridge_x, ridge, z_1),
			wall)
	builder.triangle(Vector3(x_1, top, z_0), Vector3(x_0, top, z_0), Vector3(ridge_x, ridge, z_0),
			wall)
	# A band of high windows towards the yard and towards the near side.
	var x := x_1 + 0.03
	var z := _front + 2.4
	while z < z_1 - 1.6:
		builder.box_between(Vector3(x_1, 3.3, z - 1.35), Vector3(x + 0.03, 5.7, z + 1.35), frame)
		var a := Vector3(x + 0.04, 3.4, z + 1.25)
		var b := Vector3(x + 0.04, 3.4, z - 1.25)
		TerracesScenery.pane(view, a, b, b + Vector3.UP * 2.2, a + Vector3.UP * 2.2,
				rng.randf() < 0.5)
		builder.quad(a + Vector3(0.01, 1.05, 0.0), b + Vector3(0.01, 1.05, 0.0),
				b + Vector3(0.01, 1.13, 0.0), a + Vector3(0.01, 1.13, 0.0), frame)
		z += 3.1
	var along := x_0 + 2.4
	while along < x_1 - 1.6:
		var a := Vector3(along - 1.25, 3.4, z_1 + 0.03)
		var b := Vector3(along + 1.25, 3.4, z_1 + 0.03)
		TerracesScenery.pane(view, a, b, b + Vector3.UP * 2.2, a + Vector3.UP * 2.2,
				rng.randf() < 0.5)
		along += 3.1
	# The door to the yard under a small canopy.
	var door := -9.0
	builder.box_between(Vector3(x_1, 0.0, door - 1.15), Vector3(x_1 + 0.08, 2.5, door + 1.15),
			frame)
	builder.box_between(Vector3(x_1, 0.0, door - 1.0), Vector3(x_1 + 0.12, 2.3, door + 1.0),
			accent)
	builder.box_between(Vector3(x_1, 2.62, door - 1.6), Vector3(x_1 + 1.5, 2.78, door + 1.6),
			accent, StadiumView.ROOF)
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(Vector3(x_1 + 0.7, 2.6, door), Vector3(0.2, 0.05, 1.0), Color.WHITE)
	builder.mark = 1.0
	view.pool(Vector3(x_1 + 1.2, 2.6, door), 8.0)
	# A goal and a target on the wall.
	var paint_x := x_1 + 0.02
	var goal := Vector2(_front + 3.4, _front + 8.4)
	for post: float in [goal.x, goal.y]:
		_wall_paint(view, paint_x, post + 0.07, post - 0.07, 0.0, 2.06, CHALK)
	_wall_paint(view, paint_x, goal.y, goal.x, 1.94, 2.06, CHALK)
	var centre := Vector3(paint_x, 1.5, _front + 11.6)
	var radii: Array[float] = [0.85, 0.57, 0.28]
	for i in radii.size():
		var colour := accent if i != 1 else CHALK
		var steps := 10
		for j in steps:
			var from := TAU * j / steps
			var to := TAU * (j + 1) / steps
			builder.triangle(centre + Vector3(0.004 * i, 0.0, 0.0),
					centre + Vector3(0.004 * i, sin(from), -cos(from)) * Vector3(1.0, radii[i],
					radii[i]), centre + Vector3(0.004 * i, sin(to), -cos(to)) * Vector3(1.0, radii[i],
					radii[i]), colour)


## A rectangle of paint on a wall that faces positive x.
func _wall_paint(view: StadiumView, x: float, z_1: float, z_2: float, y_1: float, y_2: float,
		colour: Color) -> void:
	view.house_builder.quad(Vector3(x, y_1, maxf(z_1, z_2)), Vector3(x, y_1, minf(z_1, z_2)),
			Vector3(x, y_2, minf(z_1, z_2)), Vector3(x, y_2, maxf(z_1, z_2)), colour)


# --- on the yard --------------------------------------------------------------------

## A climbing frame: a tower with a roof, a slide, a ladder, monkey bars and
## bars to turn over on.
func _build_frame(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	var accent := view.place.accent
	var steel := Color(0.7, 0.72, 0.74)
	builder.transform = Transform3D(Basis.IDENTITY, at)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.9, 0.9]:
			builder.bar(Vector3(x, 0.0, z), Vector3(x, 2.95, z), 0.07, accent, 5)
	builder.box_between(Vector3(-1.0, 1.42, -1.0), Vector3(1.0, 1.54, 1.0), StadiumView.WOOD)
	# The roof of the tower, in two colours.
	var apex := Vector3(0.0, 3.8, 0.0)
	var corners: Array[Vector3] = [Vector3(-1.25, 2.9, 1.25), Vector3(1.25, 2.9, 1.25),
			Vector3(1.25, 2.9, -1.25), Vector3(-1.25, 2.9, -1.25)]
	for i in 4:
		builder.triangle(corners[i], corners[(i + 1) % 4], apex, TOYS[0] if i % 2 == 0 else TOYS[2])
	for z: float in [-0.9, 0.9]:
		builder.bar(Vector3(-0.9, 2.25, z), Vector3(0.9, 2.25, z), 0.035, accent, 4)
	# The slide, to the right.
	var high := Vector3(1.0, 1.54, 0.0)
	var low := Vector3(3.7, 0.18, 0.0)
	var half := Vector3(0.0, 0.0, 0.42)
	builder.quad(high + half, low + half, low - half, high - half, steel)
	builder.quad(low + half, high + half, high - half, low - half, steel.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		builder.bar(high + half * side + Vector3.UP * 0.16, low + half * side + Vector3.UP * 0.16,
				0.05, TOYS[0], 4)
	# The ladder, towards the pitch.
	for x: float in [-0.32, 0.32]:
		builder.bar(Vector3(x, 0.0, 1.7), Vector3(x, 1.5, 1.0), 0.04, TOYS[1], 4)
	for i in 4:
		var step := (i + 0.6) / 4.6
		builder.bar(Vector3(-0.32, 1.5 * step, 1.7 - 0.7 * step),
				Vector3(0.32, 1.5 * step, 1.7 - 0.7 * step), 0.03, TOYS[1], 3)
	# Monkey bars, to the left.
	for z: float in [-0.42, 0.42]:
		builder.bar(Vector3(-0.9, 2.25, z), Vector3(-4.3, 2.25, z), 0.045, TOYS[1], 4)
		builder.bar(Vector3(-4.3, 0.0, z), Vector3(-4.3, 2.25, z), 0.06, accent, 5)
	for i in 6:
		var x := -1.45 - i * 0.5
		builder.bar(Vector3(x, 2.25, -0.42), Vector3(x, 2.25, 0.42), 0.03, TOYS[1], 3)
	# Three bars of different heights to turn over on.
	var heights: Array[float] = [1.0, 1.35, 1.7]
	for i in 4:
		var x := -5.4 + i * 1.3
		var height := 1.8 if i == 3 else heights[mini(i, 2)] + 0.12
		builder.bar(Vector3(x, 0.0, 2.3), Vector3(x, height, 2.3), 0.05, TOYS[3], 4)
		if i < 3:
			builder.bar(Vector3(x, heights[i], 2.3), Vector3(x + 1.3, heights[i], 2.3), 0.03,
					steel, 4)
	builder.transform = Transform3D.IDENTITY


## A covered bicycle stand along x: posts, a roof in the ground's paint that
## rises towards the pitch, a rail to lean bicycles against, and bicycles.
func _build_shelter(view: StadiumView, from: float, to: float, back: float) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	var accent := view.place.accent
	var metal := StadiumView.METAL
	var depth := 2.5
	var low := 2.05
	var high := 2.55
	var posts := 5
	for i in posts:
		var x := lerpf(from + 0.3, to - 0.3, float(i) / (posts - 1))
		builder.bar(Vector3(x, 0.0, back + 0.2), Vector3(x, low + 0.04, back + 0.2), 0.06, metal, 5)
		builder.bar(Vector3(x, low + 0.02, back + 0.2), Vector3(x, high - 0.06, back + depth - 0.2),
				0.04, metal, 4)
	var sheets := 8
	for i in sheets:
		var x_1 := lerpf(from, to, float(i) / sheets)
		var x_2 := lerpf(from, to, float(i + 1) / sheets)
		builder.quad(Vector3(x_1, high, back + depth), Vector3(x_2, high, back + depth),
				Vector3(x_2, low, back - 0.1), Vector3(x_1, low, back - 0.1),
				accent if i % 2 == 0 else accent.lightened(0.18))
	builder.quad(Vector3(from, low - 0.02, back - 0.1), Vector3(to, low - 0.02, back - 0.1),
			Vector3(to, high - 0.02, back + depth), Vector3(from, high - 0.02, back + depth),
			accent.darkened(0.35))
	builder.box_between(Vector3(from, high - 0.1, back + depth), Vector3(to, high + 0.02,
			back + depth + 0.05), accent.darkened(0.15))
	builder.box_between(Vector3(from + 0.3, 0.3, back + 0.14), Vector3(to - 0.3, 1.25, back + 0.18),
			CONCRETE.lightened(0.1))
	builder.box_between(Vector3(from + 0.4, 0.74, back + 1.0), Vector3(to - 0.4, 0.8, back + 1.06),
			metal)
	for i in 5:
		var x := lerpf(from + 0.4, to - 0.4, i / 4.0)
		builder.box_between(Vector3(x - 0.03, 0.0, back + 1.0), Vector3(x + 0.03, 0.74, back + 1.06),
				metal)
	# A strip light under the roof.
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(Vector3((from + to) * 0.5, low + 0.2, back + 1.1), Vector3((to - from) * 0.5, 0.05,
			0.12), Color.WHITE)
	builder.mark = 1.0
	for x: float in [lerpf(from, to, 0.25), lerpf(from, to, 0.75)]:
		view.pool(Vector3(x, 0.0, back + 1.6), 8.0)
	var usual: Array[float] = []
	var more: Array[float] = []
	var places := 11
	for i in places:
		var x := lerpf(from + 0.8, to - 0.8, float(i) / (places - 1))
		if i % 2 == 0:
			usual.append(x)
		else:
			more.append(x)
	var paints: Array[Color] = [TOYS[0], Color(0.3, 0.52, 0.52), TOYS[2], Color(0.55, 0.58, 0.62),
			TOYS[1], Color(0.2, 0.2, 0.22)]
	var chosen := TerracesScenery.sites(view, view.place.benches, usual, more)
	for i in chosen.size():
		var x: float = chosen[i]
		builder.transform = Transform3D(
				Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.12, 0.12))
				* Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1)), Vector3(x, 0.0, back + 1.25))
		_bicycle(view, paints[rng.randi_range(0, paints.size() - 1)])
	builder.transform = Transform3D.IDENTITY


## A bicycle at the transform of `prop_builder`, lighter than the view's, for
## a stand full of them. It stands at the origin and points along positive x.
func _bicycle(view: StadiumView, paint: Color) -> void:
	var builder := view.prop_builder
	var radius := 0.33
	var rear := Vector3(-0.52, radius, 0.0)
	var front := Vector3(0.52, radius, 0.0)
	var off := Vector3(0.0, 0.0, 0.022)
	for hub: Vector3 in [rear, front]:
		var steps := 8
		for i in steps:
			var a := TAU * i / steps
			var b := TAU * (i + 1) / steps
			var from := Vector3(cos(a), sin(a), 0.0)
			var to := Vector3(cos(b), sin(b), 0.0)
			var p_0 := hub + from * radius
			var p_1 := hub + to * radius
			var q_0 := hub + from * (radius - 0.07)
			var q_1 := hub + to * (radius - 0.07)
			builder.quad(p_0 + off, p_1 + off, q_1 + off, q_0 + off, TYRE)
			builder.quad(p_1 - off, p_0 - off, q_0 - off, q_1 - off, TYRE)
			builder.quad(p_0 + off, p_0 - off, p_1 - off, p_1 + off, TYRE)
	var crank := Vector3(-0.08, 0.3, 0.0)
	var seat := Vector3(-0.22, 0.84, 0.0)
	var steer := Vector3(0.36, 0.86, 0.0)
	builder.bar(crank, seat, 0.022, paint, 3)
	builder.bar(crank, steer + Vector3(0.02, -0.14, 0.0), 0.024, paint, 3)
	builder.bar(seat + Vector3(0.03, -0.1, 0.0), steer + Vector3(0.0, -0.06, 0.0), 0.022, paint, 3)
	builder.bar(seat + Vector3(0.03, -0.1, 0.0), rear, 0.016, paint, 3)
	builder.bar(steer + Vector3(-0.03, 0.08, 0.0), front, 0.02, paint, 3)
	builder.bar(steer + Vector3(-0.03, 0.08, -0.26), steer + Vector3(-0.03, 0.08, 0.26), 0.016,
			StadiumView.METAL, 3)
	builder.box(seat + Vector3(-0.02, 0.05, 0.0), Vector3(0.26, 0.05, 0.13), TYRE)


## Benches, table tennis tables, the basketball post and trees in planters.
func _build_yard(view: StadiumView) -> void:
	var z := -view.cage.y - 2.0
	for x: float in TerracesScenery.sites(view, view.place.benches, [-19.5, -9.5, 9.5, 19.5],
			[0.0, -26.6, 26.6]):
		view.bench(Vector3(x, 0.0, z))
	for spot: Vector3 in TerracesScenery.sites(view, view.place.benches,
			[Vector3(view.cage.x + 1.5, -1.0, 9.0), Vector3(-view.east + 0.9, 1.0, -2.5)],
			[Vector3(-view.east + 0.9, 1.0, -15.0), Vector3(view.cage.x + 1.5, -1.0, -1.5)]):
		view.bench(Vector3(spot.x, 0.0, spot.z), spot.y * PI * 0.5)
	for x: float in [13.5, 19.5]:
		_table(view, Vector3(x, 0.0, view.far + 1.4))
	_hoop(view, Vector3(view.cage.x + 4.0, 0.0, -10.4))


## A table tennis table of concrete with a net of steel.
func _table(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	builder.box(at + Vector3(0.0, 0.72, 0.0), Vector3(2.74, 0.09, 1.52), CONCRETE,
			Color(0.27, 0.45, 0.4))
	for x: float in [-0.85, 0.85]:
		builder.box(at + Vector3(x, 0.34, 0.0), Vector3(0.14, 0.68, 1.1), CONCRETE)
	builder.box(at + Vector3(0.0, 0.84, 0.0), Vector3(0.025, 0.15, 1.6), StadiumView.METAL)


## A basketball post whose board faces positive z, and its zone on the tar.
func _hoop(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	var metal := StadiumView.METAL
	var orange := Color(0.92, 0.42, 0.15)
	builder.bar(at, at + Vector3(0.0, 3.0, 0.0), 0.09, metal, 6)
	builder.bar(at + Vector3(0.0, 3.0, 0.0), at + Vector3(0.0, 3.45, 0.95), 0.07, metal, 5)
	var board := at + Vector3(0.0, 3.5, 1.0)
	builder.box(board, Vector3(1.8, 1.05, 0.05), CHALK)
	var square := board + Vector3(0.0, -0.15, 0.03)
	for side: float in [-1.0, 1.0]:
		builder.quad(square + Vector3(side * 0.3 - 0.025, -0.23, 0.0),
				square + Vector3(side * 0.3 + 0.025, -0.23, 0.0),
				square + Vector3(side * 0.3 + 0.025, 0.23, 0.0),
				square + Vector3(side * 0.3 - 0.025, 0.23, 0.0), orange)
		builder.quad(square + Vector3(-0.3, side * 0.23 - 0.025, 0.0),
				square + Vector3(0.3, side * 0.23 - 0.025, 0.0),
				square + Vector3(0.3, side * 0.23 + 0.025, 0.0),
				square + Vector3(-0.3, side * 0.23 + 0.025, 0.0), orange)
	var ring := board + Vector3(0.0, -0.42, 0.33)
	var steps := 8
	for i in steps:
		var a := TAU * i / steps
		var b := TAU * (i + 1) / steps
		builder.bar(ring + Vector3(cos(a), 0.0, sin(a)) * 0.23,
				ring + Vector3(cos(b), 0.0, sin(b)) * 0.23, 0.014, orange, 3)
	var net: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(ring.y - 0.4, 0.14, 0.14, CHALK, Vector2(ring.x, ring.z)),
		MeshBuilder.Ring.new(ring.y, 0.23, 0.23, CHALK, Vector2(ring.x, ring.z))]
	builder.loft(net, 6, false)
	# The zone under the basket and the circle to throw from.
	var front := at.z + 1.2
	var end := front + 5.8
	_painted(view, Vector2(at.x - 1.8, front), Vector2(at.x + 1.8, end),
			view.place.accent.lerp(TAR, 0.35))
	for side: float in [-1.0, 1.0]:
		_painted(view, Vector2(at.x + side * 1.8 - 0.05, front), Vector2(at.x + side * 1.8 + 0.05,
				end), CHALK, 0.012)
	_painted(view, Vector2(at.x - 1.8, end - 0.07), Vector2(at.x + 1.8, end + 0.07), CHALK, 0.012)
	_painted(view, Vector2(at.x - 3.6, front - 0.07), Vector2(at.x + 3.6, front + 0.07), CHALK,
			0.012)
	_ring(view, Vector2(at.x, end), 1.8, 0.1, CHALK, 14)


## Games painted on the tar: squares to hop along, a row of dots to jump
## from one to the next, a field of four squares and a sun.
func _paint_games(view: StadiumView) -> void:
	var rng := view.rng
	var first := rng.randi_range(0, TOYS.size() - 1)
	# Hopping squares: one, one, two, one, two, one, two.
	var z := view.far + 3.6
	var x := -7.6
	var size := 0.66
	var doubles: Array[bool] = [false, false, true, false, true, false, true]
	for i in doubles.size():
		var colour := _chalked(TOYS[(first + i) % TOYS.size()])
		if doubles[i]:
			_painted(view, Vector2(x, z - size), Vector2(x + size - 0.06, z - 0.03), colour)
			_painted(view, Vector2(x, z + 0.03), Vector2(x + size - 0.06, z + size), colour)
		else:
			_painted(view, Vector2(x, z - size * 0.5), Vector2(x + size - 0.06, z + size * 0.5),
					colour)
		x += size
	# A winding row of dots.
	for i in 9:
		var along := i / 8.0
		_disc(view, Vector2(lerpf(-9.0, 5.5, along), view.far - 2.6 + sin(along * TAU) * 0.9),
				0.4, _chalked(TOYS[(first + i + 1) % TOYS.size()]), 8)
	# Four squares, beyond the left end of the cage.
	var corner := Vector2(-view.east + 2.2, -view.cage.y - 4.4)
	var square := 1.7
	for i in 4:
		var from := corner + Vector2(i % 2, i / 2) * square
		_painted(view, from + Vector2(0.05, 0.05), from + Vector2(square - 0.05, square - 0.05),
				_chalked(TOYS[(first + i) % TOYS.size()]))
	# A sun before the entrance.
	var sun := Vector2(_entrance, _front + 4.6)
	var yellow := _chalked(TOYS[2])
	_disc(view, sun, 0.8, yellow, 12)
	var rays := 10
	for i in rays:
		var a := TAU * (i - 0.22) / rays
		var b := TAU * (i + 0.22) / rays
		var tip := TAU * float(i) / rays
		view.house_builder.triangle(
				Vector3(sun.x + cos(tip) * 1.75, 0.008, sun.y + sin(tip) * 1.75),
				Vector3(sun.x + cos(a) * 1.0, 0.008, sun.y + sin(a) * 1.0),
				Vector3(sun.x + cos(b) * 1.0, 0.008, sun.y + sin(b) * 1.0), yellow)


## A colour as paint on tar that many feet have run over.
func _chalked(colour: Color) -> Color:
	return colour.lerp(Color(0.78, 0.78, 0.76), 0.25)


## A rectangle of paint on the ground between two corners.
func _painted(view: StadiumView, from: Vector2, to: Vector2, colour: Color,
		height := 0.008) -> void:
	view.house_builder.quad(Vector3(from.x, height, to.y), Vector3(to.x, height, to.y),
			Vector3(to.x, height, from.y), Vector3(from.x, height, from.y), colour)


## A dot of paint on the ground.
func _disc(view: StadiumView, centre: Vector2, radius: float, colour: Color,
		sides: int) -> void:
	var middle := Vector3(centre.x, 0.008, centre.y)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		view.house_builder.triangle(middle, middle + Vector3(cos(b), 0.0, sin(b)) * radius,
				middle + Vector3(cos(a), 0.0, sin(a)) * radius, colour)


## A circle of paint on the ground.
func _ring(view: StadiumView, centre: Vector2, radius: float, width: float, colour: Color,
		sides: int) -> void:
	var middle := Vector3(centre.x, 0.012, centre.y)
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides))
		var b := Vector3(cos(TAU * (i + 1) / sides), 0.0, sin(TAU * (i + 1) / sides))
		view.house_builder.quad(middle + b * (radius - width * 0.5),
				middle + b * (radius + width * 0.5), middle + a * (radius + width * 0.5),
				middle + a * (radius - width * 0.5), colour)


# --- around the yard ----------------------------------------------------------------

## The railing along the streets, with the gate to the street past the right
## end and a way in from the near side, and hedges round the sports ground.
func _build_boundary(view: StadiumView) -> void:
	var x := view.east - 0.3
	var z := view.near - 0.3
	var west := _block_left + 0.3
	var behind := _back - 3.0
	var gate := Vector2(2.6, 7.2)
	_railing(view, Vector3(x, 0.0, behind), Vector3(x, 0.0, gate.x), 1.75, true)
	_railing(view, Vector3(x, 0.0, gate.y), Vector3(x, 0.0, z), 1.75, true)
	_railing(view, Vector3(x, 0.0, z), Vector3(1.7, 0.0, z), 1.3, false)
	_railing(view, Vector3(-1.7, 0.0, z), Vector3(west, 0.0, z), 1.3, false)
	_railing(view, Vector3(west, 0.0, z), Vector3(west, 0.0, behind), 1.3, false)
	# The gate: two piers with lamps, and its wings standing open.
	var builder := view.house_builder
	var wall := TerracesScenery.masonry(view)
	var coping := StadiumView.STONE.lightened(0.15)
	var accent := view.place.accent
	for end: float in [gate.x, gate.y]:
		var inward := 1.0 if end == gate.x else -1.0
		builder.box(Vector3(x, 1.15, end), Vector3(0.62, 2.3, 0.62), wall, coping)
		view.prop_builder.mark = StadiumView.LAMP_GLASS
		view.prop_builder.ellipsoid(Vector3(x, 2.52, end), Vector3(0.24, 0.24, 0.24), 8, 4,
				Color.WHITE)
		view.prop_builder.mark = 1.0
		view.pool(Vector3(x, 0.0, end), 7.0)
		# A wing, swung into the yard.
		var hinge := Vector3(x - 0.3, 0.0, end + inward * 0.32)
		var tip := hinge + Vector3(-2.0, 0.0, inward * 0.35)
		for height: float in [0.25, 1.65]:
			view.prop_builder.bar(hinge + Vector3.UP * height, tip + Vector3.UP * height, 0.035,
					accent, 4)
		for i in 7:
			var at := hinge.lerp(tip, i / 6.0)
			view.prop_builder.bar(at + Vector3.UP * 0.25, at + Vector3.UP * (1.65 + 0.12 * (i % 2)),
					0.022, accent, 3)
	var hedge_z := _back - 41.2
	view.hedge(Vector3(west - 0.3, 0.0, hedge_z), Vector3(x, 1.3, hedge_z + 0.8))
	view.hedge(Vector3(west - 0.3, 0.0, hedge_z + 0.8), Vector3(west + 0.5, 1.3, behind))


## A low wall with piers and a rail on top from `from` to `to`, `height`
## metres tall, with upright bars between wall and rail if it has `pickets`.
func _railing(view: StadiumView, from: Vector3, to: Vector3, height: float,
		pickets: bool) -> void:
	var builder := view.house_builder
	var wall := TerracesScenery.masonry(view)
	var coping := StadiumView.STONE.lightened(0.15)
	var metal := StadiumView.METAL
	var length := from.distance_to(to)
	if length < 0.5:
		return
	var along := (to - from) / length
	builder.transform = Transform3D(Basis(Vector3.UP, atan2(-along.z, along.x)), from)
	builder.box_between(Vector3(0.0, 0.0, -0.14), Vector3(length, 0.55, 0.14), wall, coping)
	var spans := maxi(1, roundi(length / (3.2 if pickets else 6.2)))
	var span := length / spans
	for i in spans + 1:
		builder.box(Vector3(i * span, height * 0.5, 0.0), Vector3(0.42, height, 0.42), wall, coping)
	builder.box_between(Vector3(0.0, height - 0.16, -0.03), Vector3(length, height - 0.1, 0.03),
			metal)
	if not pickets:
		builder.box_between(Vector3(0.0, 0.86, -0.02), Vector3(length, 0.91, 0.02), metal)
	else:
		var count := roundi(length / 0.34)
		for i in count:
			var x := (i + 0.5) * length / count
			var a := Vector3(x - 0.022, 0.55, 0.0)
			var b := Vector3(x + 0.022, 0.55, 0.0)
			var up := Vector3.UP * (height - 0.65)
			builder.quad(a, b, b + up, a + up, metal)
			builder.quad(b, a, a + up, b + up, metal)
	builder.transform = Transform3D.IDENTITY


func _build_lamps(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var back_street := _back - 42.0
	for z: float in [back_street - 6.0, -64.0, -46.0, -28.0, -10.0, 8.0, 34.0]:
		view.street_lamp(Vector3(view.east + street + 0.7, 0.0, z), Vector3(-1.0, 0.0, 0.0))
	for x: float in [-78.0, -60.0, -44.0, -27.5, 27.5, 46.0, 62.0]:
		view.street_lamp(Vector3(x, 0.0, view.near + street + 1.0), Vector3(0.0, 0.0, -1.0))
	for z: float in [-66.0, -44.0, -22.0, 0.0]:
		view.street_lamp(Vector3(_block_left - street - 0.7, 0.0, z), Vector3(1.0, 0.0, 0.0))
	for x: float in [-48.0, -24.0, 0.0, 24.0]:
		view.street_lamp(Vector3(x, 0.0, back_street - street - 0.7), Vector3(0.0, 0.0, 1.0))
	# Lamps on the yard.
	for spot: Vector2 in [Vector2(-26.5, _front + 2.6), Vector2(-11.2, _front + 2.6),
			Vector2(7.2, _front + 2.6), Vector2(26.4, _front + 2.6),
			Vector2(-view.east + 1.6, 6.5), Vector2(view.east - 1.8, -3.0),
			Vector2(-view.east + 1.2, view.near - 1.4), Vector2(view.east - 1.4, view.near - 1.4)]:
		view.globe_lamp(Vector3(spot.x, 0.0, spot.y))


## What lies behind the school: goals on the field, and a car park or, if
## the ground has one, its landmark.
func _build_behind(view: StadiumView) -> void:
	var builder := view.prop_builder
	var middle := (_block_left + 3.0 + 3.0) * 0.5
	var field_z := _back - 24.0
	for side: float in [-1.0, 1.0]:
		var x := middle + side * 22.0
		for z: float in [field_z - 2.5, field_z + 2.5]:
			builder.bar(Vector3(x, 0.0, z), Vector3(x, 2.0, z), 0.06, CHALK, 4)
		builder.bar(Vector3(x, 2.0, field_z - 2.5), Vector3(x, 2.0, field_z + 2.5), 0.06, CHALK, 4)
	var from := Vector2(11.5, _back - 22.0)
	var to := Vector2(view.east, _back - 4.6)
	if view.place.landmark == GroundData.Landmark.NONE:
		_patch(view, from.x, to.x, from.y, to.y, StadiumView.Floor.HARD, ASPHALT)
		for i in 7:
			var x := from.x + 1.4 + i * 2.6
			_painted(view, Vector2(x - 0.05, to.y - 5.0), Vector2(x + 0.05, to.y - 0.3), CHALK)
		return
	_patch(view, from.x, to.x - 0.4, from.y, to.y, StadiumView.Floor.GRASS, StadiumView.LAWN)
	Landmarks.build(view, Vector3((from.x + to.x) * 0.5, 0.0, (from.y + to.y) * 0.5), 18.0)


func _build_cars(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var paint := StadiumView.CAR_PAINT
	var here := view.east + 1.15
	var there := view.east + street - 1.15
	var near_there := view.near + street - 1.15
	var left := _block_left - 1.15
	var park := _back - 7.0
	# Where a car stands, and in `y` which way it points.
	var usual: Array[Vector3] = [
		Vector3(here, PI * 0.5, -15.0), Vector3(there, -PI * 0.5, -5.0),
		Vector3(here, PI * 0.5, 11.0), Vector3(there, -PI * 0.5, -33.0),
		Vector3(-27.0, PI, near_there), Vector3(12.0, PI, near_there),
		Vector3(left, PI * 0.5, -30.0), Vector3(-52.0, PI, near_there),
		Vector3(here, PI * 0.5, -40.0), Vector3(47.0, PI, near_there)]
	var more: Array[Vector3] = [
		Vector3(there, -PI * 0.5, 13.0), Vector3(here, PI * 0.5, -24.0),
		Vector3(-7.0, PI, near_there), Vector3(left, PI * 0.5, -8.0),
		Vector3(there, -PI * 0.5, -52.0), Vector3(-40.0, PI, near_there),
		Vector3(left, PI * 0.5, -55.0), Vector3(60.0, PI, near_there)]
	if view.place.landmark == GroundData.Landmark.NONE:
		# The car park of the teachers behind the school.
		for i in 6:
			var spot := Vector3(14.2 + i * 2.6, -PI * 0.5 if i % 2 == 0 else PI * 0.5, park)
			if i < 3:
				usual.insert(i * 2, spot)
			else:
				more.insert((i - 3) * 2, spot)
	var chosen := TerracesScenery.sites(view, view.place.cars, usual, more)
	for i in chosen.size():
		var spot: Vector3 = chosen[i]
		view.prop_builder.transform = Transform3D(
				Basis(Vector3.UP, spot.y + view.rng.randf_range(-0.03, 0.03)),
				Vector3(spot.x, 0.0, spot.z))
		view.car(paint[(i * 5 + view.place.details) % paint.size()])
	view.prop_builder.transform = Transform3D.IDENTITY


## Terraced houses across the streets on three sides, and beyond the street
## behind the sports ground.
func _build_houses(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var set_back := TerracesScenery.PAVEMENT + TerracesScenery.FRONT_GARDEN
	var yard := TerracesScenery.YARD
	var pavement := TerracesScenery.PAVEMENT
	var back_street := _back - 42.0
	var row := 7.0 * TerracesScenery.HOUSE_WIDTH
	# Past the right end, facing the school, and a row back to back with each.
	var right := view.east + street + set_back
	var behind := right + 2.0 * TerracesScenery.HOUSE_DEPTH + 2.0 * yard + TerracesScenery.ALLEY
	var starts: Array[float] = [view.near - pavement - row, view.far - 4.0 - row,
			view.far - 9.0 - 2.0 * row]
	for i in starts.size():
		TerracesScenery.terrace(view, Vector3(right, 0.0, starts[i]), -PI * 0.5, row,
				1 if i < 2 else 0, yard)
		TerracesScenery.terrace(view, Vector3(behind, 0.0, starts[i] + row), PI * 0.5, row, 0,
				yard)
	# Behind the camera.
	var near := view.near + street + set_back
	var second := near + 2.0 * TerracesScenery.HOUSE_DEPTH + 2.0 * yard + TerracesScenery.ALLEY
	var ends: Array[float] = [view.east - pavement, view.east - pavement - row - 5.0,
			view.east - pavement - 2.0 * row - 10.0, view.east + street + pavement + row]
	for i in ends.size():
		TerracesScenery.terrace(view, Vector3(ends[i], 0.0, near), PI, row, 1, yard)
		TerracesScenery.terrace(view, Vector3(ends[i] - row, 0.0, second), 0.0, row, 0, yard)
	# Past the street on the left.
	var left := _block_left - street - set_back
	for i in 2:
		TerracesScenery.terrace(view, Vector3(left, 0.0, view.near - pavement - i * (row + 5.0)),
				PI * 0.5, row, 1, yard)
	# Beyond the street behind the sports ground.
	var far := back_street - street - set_back
	for x: float in [_block_left - street - set_back - TerracesScenery.HOUSE_DEPTH, -row - 14.0,
			-9.0, view.east + street + pavement]:
		TerracesScenery.terrace(view, Vector3(x, 0.0, far), 0.0, row, 0, yard)


func _build_trees(view: StadiumView) -> void:
	var rng := view.rng
	var amount := view.place.trees
	var strip := view.far + 1.2
	var usual: Array[Vector3] = [
		Vector3(-9.6, 0.0, strip), Vector3(7.4, 0.0, strip), Vector3(26.6, 0.0, strip),
		Vector3(view.east - 3.6, 0.0, 10.4), Vector3(-view.east + 3.8, 0.0, 9.0)]
	var more: Array[Vector3] = [
		Vector3(-27.4, 0.0, view.far - 1.2), Vector3(view.east - 3.6, 0.0, 16.2),
		Vector3(-view.east + 3.8, 0.0, 16.2), Vector3(2.6, 0.0, _front + 4.2)]
	for spot: Vector3 in TerracesScenery.sites(view, amount, usual, more):
		_planter(view, spot)
		view.tree(spot, rng.randf_range(4.6, 5.8))
	# On the lawns round the gym.
	var beside := _block_left + 5.6
	var lawn: Array[Vector3] = [
		Vector3(-40.0, 0.0, 10.5), Vector3(-52.0, 0.0, 8.0), Vector3(beside, 0.0, -9.0),
		Vector3(beside, 0.0, -29.0), Vector3(-34.5, 0.0, 6.0)]
	var more_lawn: Array[Vector3] = [
		Vector3(-46.0, 0.0, 13.5), Vector3(beside + 0.6, 0.0, -19.0), Vector3(-57.0, 0.0, 14.0),
		Vector3(beside - 0.4, 0.0, -38.0)]
	for spot: Vector3 in TerracesScenery.sites(view, amount, lawn, more_lawn):
		view.tree(spot + Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.6, 0.6)),
				rng.randf_range(4.8, 6.2))
	# Shrubs under the windows of the school.
	var leaves := view.leaf_builder
	var x := _left + 2.0
	while x < _right - 1.0:
		if absf(x - _entrance) > 4.2 and rng.randf() < 0.3 + amount * 0.6:
			var size := rng.randf_range(0.45, 0.7)
			leaves.mark = 0.3
			leaves.ellipsoid(Vector3(x, size * 0.75, _front + 0.9), Vector3(size, size * 0.9, size),
					5, 3, StadiumView.HEDGE.lightened(rng.randf_range(0.0, 0.18)), 0.0, PI, false)
		x += rng.randf_range(1.8, 3.2)
	leaves.mark = 1.0
	# Round the sports ground and out by the fields.
	var back_street := _back - 42.0
	var far_off: Array[Vector3] = []
	var along := _block_left + 4.0
	while along < view.east - 2.0:
		far_off.append(Vector3(along, 0.0, back_street + 2.6))
		along += 8.5
	for z: float in [-52.0, -62.0, -72.0]:
		far_off.append(Vector3(_block_left + 1.6, 0.0, z))
		far_off.append(Vector3(6.5, 0.0, z - 3.0))
	var street := StadiumView.STREET_WIDTH
	var edge_far := back_street - street - 26.0
	var edge_near := view.near + street + 62.0
	var edge_left := _block_left - street - 32.0
	var edge_right := view.east + street + 62.0
	along = edge_left
	while along <= edge_right:
		far_off.append(Vector3(along, 0.0, edge_far))
		far_off.append(Vector3(along + 5.0, 0.0, edge_near))
		along += 12.0
	var z := edge_far + 9.0
	while z < edge_near:
		far_off.append(Vector3(edge_left, 0.0, z))
		far_off.append(Vector3(edge_right, 0.0, z + 4.0))
		z += 12.0
	for spot: Vector3 in view.some(0.25 + amount * 0.4, far_off):
		TerracesScenery.far_tree(view, spot + Vector3(rng.randf_range(-2.0, 2.0), 0.0,
				rng.randf_range(-2.0, 2.0)), rng.randf_range(5.5, 8.5))


## A round planter of stone for a tree on the yard.
func _planter(view: StadiumView, at: Vector3) -> void:
	var centre := Vector2(at.x, at.z)
	var rings: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(0.0, 1.15, 1.15, StadiumView.STONE, centre),
		MeshBuilder.Ring.new(0.42, 1.15, 1.15, StadiumView.EARTH, centre)]
	view.house_builder.loft(rings, 10)
