# SPDX-License-Identifier: GPL-2.0-or-later
class_name YardScenery
extends GroundScenery
## A works yard: the cage stands between workshops of brick with large doors,
## inside a yard wall with a gate, among stacks of pallets, pipes, drums and
## containers. Which end the long workshop stands at, what the ground is made
## of, the order of the workshops on the far side and what is stacked where
## are drawn from the ground's `details`.
##
## The sheds, walls, containers, stacks and lorries of the other places where
## people work come from here too.

## How the roof of a shed is made: a ridge along its front, gables over its
## front, or a saw-tooth of roof lights.
enum Roof { RIDGE, GABLE, SAW_TOOTH }
## What stands in a stretch of the far side.
enum Plot { SHED, GATE, BAY }

const CONTAINER_PAINT: Array[Color] = [
	Color(0.2, 0.36, 0.5), Color(0.78, 0.62, 0.26), Color(0.3, 0.45, 0.4),
	Color(0.56, 0.57, 0.57), Color(0.44, 0.2, 0.18), Color(0.82, 0.8, 0.74)]
const ROOFING: Array[Color] = [
	Color(0.36, 0.37, 0.39), Color(0.45, 0.4, 0.38), Color(0.5, 0.36, 0.3)]
const CONCRETE := Color(0.66, 0.65, 0.62)
const CINDERS := Color(0.47, 0.45, 0.43)
const TARMAC := Color(0.34, 0.35, 0.37)
const TYRE := Color(0.1, 0.1, 0.11)
## What lies in heaps: coal, sand, grit, clay.
const LOOSE: Array[Color] = [
	Color(0.17, 0.17, 0.19), Color(0.78, 0.7, 0.52), Color(0.6, 0.58, 0.55),
	Color(0.6, 0.38, 0.28)]
const FIELD := Color(0.37, 0.47, 0.29)
const PLOTS: Array[Array] = [
	[Plot.SHED, Plot.GATE, Plot.SHED, Plot.BAY, Plot.SHED],
	[Plot.SHED, Plot.BAY, Plot.SHED, Plot.GATE, Plot.SHED],
	[Plot.BAY, Plot.SHED, Plot.GATE, Plot.SHED, Plot.SHED],
	[Plot.SHED, Plot.SHED, Plot.GATE, Plot.SHED, Plot.BAY]]
## How far the yard reaches along the far side, and where its walls stand.
const SPAN := 66.0
const END_WALL := 54.0
const NEAR_WALL := 28.0
const WALL_HEIGHT := 2.7
const GATE_WIDTH := 13.0

## The end the long workshop stands at: -1 the left, 1 the right. The
## containers stand at the other one.
var _side := 1.0
var _front := 0.0
var _gate_x := 0.0
## Where a lorry can stand in the lane on the far side without a gate or
## an open bay behind it.
var _lane: Array[float] = []


func build(view: StadiumView) -> void:
	var rng := view.rng
	_side = -1.0 if rng.randf() < 0.5 else 1.0
	_front = view.far - 9.9
	_lay_ground(view, view.place.details % 2 == 0)
	_build_far_side(view)
	_build_ends(view)
	_build_near_side(view)
	_build_stacks(view)
	_build_vehicles(view)
	_build_lamps_and_benches(view)
	_build_trees(view)
	_build_town(view)
	Landmarks.build(view, Vector3(_gate_x, 0.0, _front - 33.0), 24.0)


func _lay_ground(view: StadiumView, gravel: bool) -> void:
	view.streets = [false, false, false, false]
	view.island_kerb = true
	if gravel:
		view.island_floor = StadiumView.Floor.GRAVEL
		view.island_colour = Color(0.7, 0.65, 0.56)
		view.outside_floor = StadiumView.Floor.HARD
		view.outside_colour = CINDERS
	else:
		view.island_floor = StadiumView.Floor.SLABS
		view.island_colour = CONCRETE
		view.outside_floor = StadiumView.Floor.GRAVEL
		view.outside_colour = Color(0.56, 0.52, 0.46)
	fields(view, _front - 78.0, NEAR_WALL + 52.0, 134.0)
	# The street outside the near wall, the lane past the workshops on the
	# far side and a strip of concrete along their doors.
	view.add_patch(Vector2(0.0, NEAR_WALL + 6.5), Vector2(400.0, 3.5), StadiumView.Floor.HARD,
			TARMAC)
	view.add_patch(Vector2(0.0, (_front + view.far) * 0.5 - 0.05), Vector2(SPAN,
			(view.far - _front) * 0.5 - 0.05), StadiumView.Floor.HARD, TARMAC.lightened(0.06))
	view.add_patch(Vector2(0.0, _front + 1.6), Vector2(SPAN, 1.6), StadiumView.Floor.SLABS,
			CONCRETE.darkened(0.08))


func _build_far_side(view: StadiumView) -> void:
	var rng := view.rng
	var plots: Array = PLOTS[rng.randi_range(0, PLOTS.size() - 1)]
	var bay_width := rng.randf_range(15.0, 19.0)
	var shares: Array[float] = []
	var sum := 0.0
	for plot: int in plots:
		if plot == Plot.SHED:
			shares.append(rng.randf_range(0.8, 1.3))
			sum += shares[-1]
	var room := SPAN * 2.0 - GATE_WIDTH - bay_width
	var colours := view.plaster()
	var x := -SPAN
	var shed_index := 0
	var wall_z := _front - 2.5
	for plot: int in plots:
		match plot:
			Plot.SHED:
				var width := room * shares[shed_index] / sum
				var colour: Color = colours[(shed_index * 3 + rng.randi_range(0, 1))
						% colours.size()]
				shed(view, Vector3(x, 0.0, _front), 0.0, width, rng.randf_range(15.0, 19.0),
						rng.randf_range(5.6, 6.8), rng.randf_range(2.4, 3.4), colour,
						(shed_index + rng.randi_range(0, 2)) % 3 as Roof, roundi(width / 9.5))
				if width > 16.0:
					_lane.append(x + width * 0.5)
				shed_index += 1
				x += width
			Plot.GATE:
				_gate_x = x + GATE_WIDTH * 0.5
				var colour: Color = colours[rng.randi_range(0, colours.size() - 1)]
				wall(view, Vector3(x, 0.0, wall_z), Vector3(_gate_x - 3.4, 0.0, wall_z),
						WALL_HEIGHT, colour)
				wall(view, Vector3(_gate_x + 3.4, 0.0, wall_z),
						Vector3(x + GATE_WIDTH, 0.0, wall_z), WALL_HEIGHT, colour)
				gate(view, Vector3(_gate_x, 0.0, wall_z), 0.0, 6.0, WALL_HEIGHT, colour)
				view.add_patch(Vector2(_gate_x, wall_z - 9.0), Vector2(3.0, 9.0),
						StadiumView.Floor.HARD, TARMAC)
				x += GATE_WIDTH
			Plot.BAY:
				var colour: Color = colours[rng.randi_range(0, colours.size() - 1)]
				wall(view, Vector3(x, 0.0, wall_z), Vector3(x + bay_width, 0.0, wall_z),
						WALL_HEIGHT, colour)
				_fill_bay(view, x, x + bay_width, wall_z)
				x += bay_width


## An open bay between two workshops, where things are stored against the
## wall.
func _fill_bay(view: StadiumView, from: float, to: float, wall_z: float) -> void:
	var rng := view.rng
	view.add_patch(Vector2((from + to) * 0.5, wall_z + 2.4), Vector2((to - from) * 0.5 - 0.4, 2.2),
			StadiumView.Floor.SLABS, CONCRETE)
	var back := wall_z + 1.9
	var paint := _paints(view)
	container(view.prop_builder, Vector3(from + 4.2, 0.0, back),
			rng.randf_range(-0.03, 0.03), paint[0])
	if rng.randf() < 0.6:
		container(view.prop_builder, Vector3(from + 4.4, 2.59, back),
				rng.randf_range(-0.04, 0.04), paint[1])
	if rng.randf() < 0.5:
		pipes(view, Vector3(to - 4.6, 0.0, back + 0.3), rng.randf_range(-0.05, 0.05), 3)
	else:
		container(view.prop_builder, Vector3(to - 4.4, 0.0, back),
				rng.randf_range(-0.03, 0.03), paint[2])
	var count := floori((to - from - 3.0) / 2.0)
	for i in count:
		if rng.randf() < 0.3:
			continue
		var at := Vector3(from + 2.0 + i * 2.0 + rng.randf_range(-0.2, 0.2), 0.0, wall_z + 4.6)
		if rng.randf() < 0.25:
			drums(view, at, 2, 2, _drum_paint(view))
		else:
			pallets(view, at, rng.randf_range(-0.1, 0.1), rng.randi_range(1, 3),
					view.place.accent.darkened(rng.randf_range(0.0, 0.25)))


func _build_ends(view: StadiumView) -> void:
	var rng := view.rng
	var colours := view.plaster()
	var wall_colour: Color = colours[rng.randi_range(0, colours.size() - 1)]
	var wall_z := _front - 2.5
	for end: float in [-1.0, 1.0]:
		wall(view, Vector3(end * END_WALL, 0.0, wall_z), Vector3(end * END_WALL, 0.0, NEAR_WALL),
				WALL_HEIGHT, wall_colour)
	# The long workshop faces the cage across a strip of concrete.
	var front := view.east + 3.4
	var from := _front + 3.6
	var length := rng.randf_range(34.0, 40.0)
	var corner := Vector3(_side * front, 0.0, from if _side > 0.0 else from + length)
	shed(view, corner, -_side * PI * 0.5, length, 14.0, rng.randf_range(5.8, 6.6),
			rng.randf_range(2.6, 3.2), colours[rng.randi_range(0, colours.size() - 1)],
			rng.randi_range(0, 2) as Roof, 4)
	view.add_patch(Vector2(_side * (front - 1.5), from + length * 0.5),
			Vector2(1.5, length * 0.5), StadiumView.Floor.SLABS, CONCRETE.darkened(0.08))
	# At the other end stand the containers, and the hut of the yard.
	var other := -_side
	var paint := _paints(view)
	var number := 0
	for row in 6:
		for column in 2:
			var height := rng.randi_range(0, 3) if row > 0 else rng.randi_range(1, 2)
			var at := Vector3(other * (view.east + 5.6 + column * 6.5), 0.0, _front + 4.8
					+ row * 2.8)
			for level in height:
				container(view.prop_builder if column == 0 else view.house_builder,
						at + Vector3(rng.randf_range(-0.1, 0.1), level * 2.59, 0.0),
						rng.randf_range(-0.02, 0.02), paint[number % paint.size()], column == 0)
				number += 1
	cabin(view, Vector3(other * (view.east + 8.5), 0.0, 6.5), -other * PI * 0.5)
	view.add_patch(Vector2(other * (view.east + 8.0), -1.0), Vector2(7.0, 21.5),
			StadiumView.Floor.SLABS, CONCRETE.darkened(0.08))
	# Heaps of what the works take in.
	var first := rng.randi_range(0, LOOSE.size() - 1)
	for i in 3:
		heap(view, Vector3(other * (view.east + 17.6 + rng.randf_range(-0.5, 0.5)), 0.0,
				-6.5 + i * 7.6), rng.randf_range(2.6, 3.3),
				LOOSE[(first + (1 if i == 2 else 0)) % LOOSE.size()])


func _build_near_side(view: StadiumView) -> void:
	var rng := view.rng
	var colours := view.plaster()
	var colour: Color = colours[rng.randi_range(0, colours.size() - 1)]
	wall(view, Vector3(-END_WALL, 0.0, NEAR_WALL), Vector3(END_WALL, 0.0, NEAR_WALL),
			WALL_HEIGHT, colour)
	# Things that are kept low, where the camera looks across them.
	var z := NEAR_WALL - 2.4
	for x: float in [-19.0, -6.0, 8.5, 20.0]:
		var at := Vector3(x + rng.randf_range(-1.5, 1.5), 0.0, z)
		match rng.randi_range(0, 2):
			0:
				pipes(view, at, rng.randf_range(-0.04, 0.04), 2)
			1:
				pallets(view, at, rng.randf_range(-0.2, 0.2), rng.randi_range(3, 7))
				pallets(view, at + Vector3(1.6, 0.0, 0.1), rng.randf_range(-0.2, 0.2),
						rng.randi_range(2, 6))
			2:
				drums(view, at, 3, 2, _drum_paint(view))


## What stands about on the island behind the far fence and at its ends.
func _build_stacks(view: StadiumView) -> void:
	var rng := view.rng
	var kinds := shuffled(view, ["pallets", "pallets", "drums", "pipes", "skip", "crates",
			"pallets", "", ""])
	var z := view.far + 2.5
	for i in kinds.size():
		var at := Vector3(-28.0 + i * 7.0 + rng.randf_range(-0.8, 0.8), 0.0,
				z + rng.randf_range(-0.4, 0.5))
		_stack(view, kinds[i], at)
	for end: float in [-1.0, 1.0]:
		var more := shuffled(view, ["pallets", "drums", "crates", "", "pallets"])
		for i in more.size():
			_stack(view, more[i], Vector3(end * (view.east - 2.0 + rng.randf_range(-0.4, 0.4)),
					0.0, -9.0 + i * 4.6 + rng.randf_range(-0.6, 0.6)), end * PI * 0.5)


func _stack(view: StadiumView, kind: String, at: Vector3, turn := 0.0) -> void:
	var rng := view.rng
	var accent := view.place.accent
	match kind:
		"pallets":
			pallets(view, at, turn + rng.randf_range(-0.15, 0.15), rng.randi_range(2, 6),
					accent.darkened(rng.randf_range(0.0, 0.2)) if rng.randf() < 0.6
					else Color(0, 0, 0, 0))
			if rng.randf() < 0.6:
				var beside := Vector3(1.55, 0.0, rng.randf_range(-0.15, 0.15)).rotated(Vector3.UP,
						turn)
				pallets(view, at + beside, turn + rng.randf_range(-0.15, 0.15),
						rng.randi_range(1, 5))
		"drums":
			drums(view, at, rng.randi_range(2, 3), 2, _drum_paint(view))
		"pipes":
			pipes(view, at, turn + rng.randf_range(-0.05, 0.05), 3)
		"skip":
			skip(view, at, turn + rng.randf_range(-0.1, 0.1), accent)
		"crates":
			crates(view, at, turn + rng.randf_range(-0.2, 0.2), 3)


func _build_vehicles(view: StadiumView) -> void:
	var rng := view.rng
	var lane_z := view.far - 4.3
	var lorry_x := 0.0
	if not _lane.is_empty():
		lorry_x = _lane[rng.randi_range(0, _lane.size() - 1)]
	lorry_x = clampf(lorry_x + rng.randf_range(-4.0, 4.0), -24.0, 24.0)
	var other := -_side
	# Where something can be parked: a place, the way it points and what it is.
	var spots: Array[Array] = [
		[Vector3(other * (view.east + 4.0), 0.0, 11.0), PI * 0.5, "car"],
		[Vector3(-20.0, 0.0, NEAR_WALL - 4.6), 0.0, "car"],
		[Vector3(lorry_x - 11.0, 0.0, lane_z - 0.3), 0.0, "car"],
		[Vector3(lorry_x, 0.0, lane_z), 0.0 if rng.randf() < 0.5 else PI, "lorry"],
		[Vector3(other * (view.east + 7.2), 0.0, 13.6), PI * 0.5, "car"],
		[Vector3(15.0, 0.0, NEAR_WALL - 4.6), PI, "car"],
		[Vector3(other * (view.east + 4.4), 0.0, -2.5), PI * 0.5, "van"],
		[Vector3(lorry_x + 12.0, 0.0, lane_z - 0.5), PI, "car"],
		[Vector3(lorry_x + 17.5, 0.0, lane_z - 0.5), PI, "car"],
		[Vector3(other * (view.east + 10.4), 0.0, 13.2), PI * 0.5, "car"],
		[Vector3(-3.0, 0.0, NEAR_WALL - 4.6), 0.0, "car"],
		[Vector3(lorry_x - 17.0, 0.0, lane_z - 0.3), 0.0, "van"],
		[Vector3(-11.5, 0.0, NEAR_WALL - 4.6), 0.0, "car"],
		[Vector3(6.0, 0.0, NEAR_WALL - 4.6), PI, "car"],
	]
	park(view, spots)


## Parks as many of `spots` as the ground has cars: for each a place, the
## way it points and what it is ("car", "van" or "lorry").
static func park(view: StadiumView, spots: Array) -> void:
	var rng := view.rng
	var paint := StadiumView.CAR_PAINT
	var number := 0
	for spot: Array in view.some(view.place.cars, spots):
		var at: Vector3 = spot[0]
		var turn: float = spot[1] + rng.randf_range(-0.04, 0.04)
		var colour: Color = paint[(number * 5 + 2) % paint.size()]
		number += 1
		match spot[2]:
			"lorry":
				lorry(view, at, turn, view.place.accent.lerp(colour, 0.35), rng.randf() < 0.5)
			"van":
				van(view, at, turn, colour)
			_:
				view.prop_builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
				view.car(colour)
				view.prop_builder.transform = Transform3D.IDENTITY


func _build_lamps_and_benches(view: StadiumView) -> void:
	for x: float in [-23.5, -8.0, 8.0, 23.5]:
		view.street_lamp(Vector3(x, 0.0, view.far + 0.7), Vector3(0.0, 0.0, 1.0))
	for end: float in [-1.0, 1.0]:
		for z: float in [-6.7, 7.1]:
			view.street_lamp(Vector3(end * (view.east - 0.7), 0.0, z), Vector3(-end, 0.0, 0.0))
	for x: float in [-40.0, 40.0]:
		view.street_lamp(Vector3(x, 0.0, NEAR_WALL - 0.8), Vector3(0.0, 0.0, -1.0))
	var z := -view.cage.y - 2.1
	var seats: Array[Vector4] = [
		Vector4(-20.0, z, 0.0, 0.0), Vector4(9.5, z, 0.0, 0.0), Vector4(20.0, z, 0.0, 0.0),
		Vector4(-9.5, z, 0.0, 0.0), Vector4(view.cage.x + 2.0, 3.0, -PI * 0.5, 0.0),
		Vector4(-view.cage.x - 2.0, -3.0, PI * 0.5, 0.0), Vector4(0.0, z, 0.0, 0.0),
		Vector4(-15.0, z, 0.0, 0.0), Vector4(15.0, z, 0.0, 0.0)]
	for seat: Vector4 in view.some(view.place.benches, seats):
		view.bench(Vector3(seat.x, 0.0, seat.y), seat.z)


func _build_trees(view: StadiumView) -> void:
	var rng := view.rng
	var other := -_side
	var sites: Array[Vector3] = [
		Vector3(-46.0, 0.0, NEAR_WALL + 2.0), Vector3(30.0, 0.0, NEAR_WALL + 2.0),
		Vector3(other * 50.5, 0.0, 20.0), Vector3(other * (view.east - 5.1), 0.0, 10.5),
		Vector3(-14.0, 0.0, NEAR_WALL + 2.0), Vector3(_side * 51.0, 0.0, 22.0),
		Vector3(_side * (view.east - 5.1), 0.0, -17.6), Vector3(46.0, 0.0, NEAR_WALL + 2.0),
		Vector3(other * 50.5, 0.0, 4.0), Vector3(2.0, 0.0, NEAR_WALL + 2.0),
		Vector3(_side * 51.0, 0.0, -24.0), Vector3(other * (view.east - 5.1), 0.0, -12.5),
		Vector3(-30.0, 0.0, NEAR_WALL + 2.0), Vector3(other * 50.5, 0.0, -12.0),
		Vector3(_side * (view.east - 5.1), 0.0, 12.0), Vector3(16.0, 0.0, NEAR_WALL + 2.0),
		Vector3(_side * 51.0, 0.0, 6.0), Vector3(-60.0, 0.0, NEAR_WALL + 2.0),
		Vector3(60.0, 0.0, NEAR_WALL + 2.0), Vector3(other * (view.east - 5.1), 0.0, 0.0)]
	for site: Vector3 in view.some(view.place.trees, sites):
		view.tree(site + Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.4, 0.4)),
				rng.randf_range(4.2, 5.6))


## The works go on behind the workshops and outside the walls, and the town
## stands around it all.
func _build_town(view: StadiumView) -> void:
	var rng := view.rng
	var colours := view.plaster()
	for i in 7:
		var x := -105.0 + i * 35.0 + rng.randf_range(-6.0, 6.0)
		if x > _gate_x - 29.0 and x < _gate_x + 25.0:
			continue
		shed(view, Vector3(x - 12.0, 0.0, _front - rng.randf_range(24.0, 34.0)), 0.0,
				rng.randf_range(20.0, 28.0), rng.randf_range(14.0, 20.0),
				rng.randf_range(5.0, 7.5), rng.randf_range(2.4, 3.6),
				colours[rng.randi_range(0, colours.size() - 1)], rng.randi_range(0, 2) as Roof,
				0, false)
	for end: float in [-1.0, 1.0]:
		shed(view, Vector3(end * (SPAN + 20.0) - 14.0, 0.0, _front + 2.0), 0.0, 28.0, 18.0, 6.5,
				3.0, colours[rng.randi_range(0, colours.size() - 1)], Roof.SAW_TOOTH, 0, false)
		for i in 3:
			var width := rng.randf_range(17.0, 21.0)
			var from := -25.0 + i * 23.0
			shed(view, Vector3(end * (END_WALL + 6.0), 0.0, from if end > 0.0 else from + width),
					-end * PI * 0.5, width, rng.randf_range(16.0, 24.0), rng.randf_range(5.0, 7.0),
					rng.randf_range(2.4, 3.4), colours[rng.randi_range(0, colours.size() - 1)],
					rng.randi_range(0, 2) as Roof, 0, false)
	var right := 72.0
	while right > -50.0:
		var width := rng.randf_range(22.0, 30.0)
		shed(view, Vector3(right, 0.0, NEAR_WALL + 13.0), PI, width, rng.randf_range(14.0, 18.0),
				rng.randf_range(5.0, 6.5), rng.randf_range(2.4, 3.2),
				colours[rng.randi_range(0, colours.size() - 1)], rng.randi_range(0, 2) as Roof,
				0, false)
		right -= width + rng.randf_range(2.0, 5.0)
	view.row(Vector3(-140.0, 0.0, _front - 62.0), 0.0, 280.0, 4, 7, false)
	view.row(Vector3(140.0, 0.0, NEAR_WALL + 38.0), PI, 280.0, 3, 5, false)
	view.row(Vector3(118.0, 0.0, _front - 62.0), -PI * 0.5, 159.0, 4, 6, false)
	view.row(Vector3(-118.0, 0.0, _front + 97.0), PI * 0.5, 159.0, 4, 6, false)


## Colours for containers: the ground's paint among the usual ones, mixed
## anew each time.
func _paints(view: StadiumView) -> Array:
	var paint: Array = [view.place.accent, view.place.accent.darkened(0.25)]
	paint.append_array(CONTAINER_PAINT)
	return shuffled(view, paint)


func _drum_paint(view: StadiumView) -> Color:
	var paint: Array[Color] = [view.place.accent, Color(0.2, 0.36, 0.5), Color(0.5, 0.33, 0.24),
			Color(0.3, 0.32, 0.34)]
	return paint[view.rng.randi_range(0, paint.size() - 1)]


# --- for every place where people work -----------------------------------------------

## `items` in an order drawn from the ground's `details`.
static func shuffled(view: StadiumView, items: Array) -> Array:
	var result := items.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var j := view.rng.randi_range(0, i)
		var kept: Variant = result[i]
		result[i] = result[j]
		result[j] = kept
	return result


## Fields where the town ends: beyond `far` on the far side, beyond `near`
## on the near side and beyond `ends` at both ends.
static func fields(view: StadiumView, far: float, near: float, ends: float) -> void:
	view.add_patch(Vector2(0.0, far - 200.0), Vector2(600.0, 200.0), StadiumView.Floor.GRASS,
			FIELD)
	view.add_patch(Vector2(0.0, near + 200.0), Vector2(600.0, 200.0), StadiumView.Floor.GRASS,
			FIELD)
	for end: float in [-1.0, 1.0]:
		view.add_patch(Vector2(end * (ends + 200.0), (far + near) * 0.5),
				Vector2(200.0, (near - far) * 0.5 + 1.0), StadiumView.Floor.GRASS, FIELD)


## A heap of something loose, `radius` metres wide.
static func heap(view: StadiumView, at: Vector3, radius: float, colour: Color) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, view.rng.randf() * TAU), at)
	var rings: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(0.0, radius, radius * 0.86, colour),
		MeshBuilder.Ring.new(radius * 0.36, radius * 0.5, radius * 0.42, colour.lightened(0.06),
				Vector2(radius * 0.06, 0.0)),
		MeshBuilder.Ring.new(radius * 0.56, 0.0, 0.0, colour)]
	builder.loft(rings, 9, false)
	builder.transform = Transform3D.IDENTITY


## A pane that stands on the line from `a` to `b` and is `height` high. It
## is seen from the side on which `a` is on the left.
static func pane(builder: MeshBuilder, a: Vector3, b: Vector3, height: float, colour: Color,
		mark := StadiumView.DARK_GLASS) -> void:
	builder.mark = mark
	builder.quad(a, b, b + Vector3.UP * height, a + Vector3.UP * height, colour)
	builder.mark = 1.0


## A workshop with its `corner` on the ground. Its front is `width` wide,
## runs to the right of somebody who stands in front of it and faces positive
## z unless it is turned by `turn`; the shed reaches `depth` metres back. Its
## walls are `eaves` high and its roof rises `rise` above them. `doors` large
## doors in the ground's paint stand in the front.
static func shed(view: StadiumView, corner: Vector3, turn: float, width: float, depth: float,
		eaves: float, rise: float, colour: Color, roof: Roof, doors: int,
		detailed := true) -> void:
	var builder := view.house_builder
	var rng := view.rng
	builder.transform = Transform3D(Basis(Vector3.UP, turn), corner)
	var roofing: Color = ROOFING[rng.randi_range(0, ROOFING.size() - 1)]
	builder.box_between(Vector3(0.0, 0.0, -depth), Vector3(width, eaves, 0.0), colour, roofing)
	_shed_roof(view, width, depth, eaves, rise, colour, roofing, roof)
	if not detailed:
		builder.transform = Transform3D.IDENTITY
		return
	builder.box_between(Vector3(-0.06, 0.0, -depth - 0.06), Vector3(width + 0.06, 0.5, 0.08),
			colour.darkened(0.22))
	builder.box_between(Vector3(-0.06, eaves - 0.34, -0.05), Vector3(width + 0.06, eaves, 0.14),
			colour.lightened(0.14))
	var bays := maxi(2, roundi(width / 4.4))
	var bay := width / bays
	for i in bays + 1:
		builder.box_between(Vector3(i * bay - 0.28, 0.0, -0.05),
				Vector3(i * bay + 0.28, eaves, 0.16), colour.darkened(0.07))
	var with_door: Array[int] = []
	for i in doors:
		with_door.append(floori((i + 0.5) * bays / doors))
	for i in bays:
		var x := (i + 0.5) * bay
		if with_door.has(i):
			_shed_door(view, x, minf(bay - 1.2, 3.6), minf(eaves - 1.1, 3.9))
			if with_door.find(i) % 2 == 0:
				wall_lamp(view, x, minf(eaves - 0.5, 4.6))
		else:
			view.window(x, 2.2, minf(bay - 1.6, 1.9), 1.5, true)
	builder.transform = Transform3D.IDENTITY


## A large sliding door on a wall that faces positive z at the transform of
## `house_builder`, with a row of panes in each of its two leaves.
static func _shed_door(view: StadiumView, x: float, width: float, height: float) -> void:
	var builder := view.house_builder
	var paint := view.place.accent.darkened(0.1)
	var half := width * 0.5
	builder.box_between(Vector3(x - half - 0.14, 0.0, 0.0),
			Vector3(x + half + 0.14, height + 0.14, 0.09), StadiumView.STONE)
	builder.box_between(Vector3(x - half, 0.0, 0.05), Vector3(x + half, height, 0.14), paint)
	builder.box_between(Vector3(x - 0.03, 0.0, 0.1), Vector3(x + 0.03, height, 0.155),
			paint.darkened(0.4))
	for leaf: float in [-1.0, 1.0]:
		view.glass(x + leaf * half * 0.5, height - 1.2, half - 0.5, 0.75, 0.145, true)
	builder.box_between(Vector3(x - half - 0.6, height + 0.14, 0.0),
			Vector3(x + half + 0.6, height + 0.24, 0.2), StadiumView.METAL)


## A lamp on a wall that faces positive z at the transform of `house_builder`,
## and its light on the ground in front.
static func wall_lamp(view: StadiumView, x: float, height: float) -> void:
	var builder := view.house_builder
	builder.box_between(Vector3(x - 0.04, height, 0.0), Vector3(x + 0.04, height + 0.06, 0.6),
			StadiumView.METAL)
	builder.box_between(Vector3(x - 0.22, height - 0.1, 0.36), Vector3(x + 0.22, height, 0.8),
			StadiumView.METAL)
	builder.mark = StadiumView.LAMP_GLASS
	builder.box_between(Vector3(x - 0.15, height - 0.16, 0.43),
			Vector3(x + 0.15, height - 0.1, 0.73), Color.WHITE)
	builder.mark = 1.0
	view.pool(builder.transform * Vector3(x, 0.0, 2.0), 9.0)


static func _shed_roof(view: StadiumView, width: float, depth: float, eaves: float, rise: float,
		wall_colour: Color, roofing: Color, roof: Roof) -> void:
	var builder := view.house_builder
	var top := eaves + rise
	var over := 0.35
	match roof:
		Roof.RIDGE:
			var ridge := -depth * 0.5
			builder.quad(Vector3(-over, eaves, over), Vector3(width + over, eaves, over),
					Vector3(width + over, top, ridge), Vector3(-over, top, ridge), roofing)
			builder.quad(Vector3(width + over, eaves, -depth - over),
					Vector3(-over, eaves, -depth - over), Vector3(-over, top, ridge),
					Vector3(width + over, top, ridge), roofing.darkened(0.08))
			builder.triangle(Vector3(0.0, eaves, -depth), Vector3(0.0, eaves, 0.0),
					Vector3(0.0, top, ridge), wall_colour)
			builder.triangle(Vector3(width, eaves, 0.0), Vector3(width, eaves, -depth),
					Vector3(width, top, ridge), wall_colour)
		Roof.GABLE:
			var gables := maxi(1, roundi(width / 12.0))
			var span := width / gables
			for i in gables:
				var left := i * span
				var right := left + span
				var middle := left + span * 0.5
				builder.quad(Vector3(left, eaves, over), Vector3(middle, top, over),
						Vector3(middle, top, -depth - over), Vector3(left, eaves, -depth - over),
						roofing.darkened(0.08))
				builder.quad(Vector3(right, eaves, -depth - over),
						Vector3(middle, top, -depth - over), Vector3(middle, top, over),
						Vector3(right, eaves, over), roofing)
				builder.triangle(Vector3(left, eaves, 0.0), Vector3(right, eaves, 0.0),
						Vector3(middle, top, 0.0), wall_colour)
				builder.triangle(Vector3(right, eaves, -depth), Vector3(left, eaves, -depth),
						Vector3(middle, top, -depth), wall_colour)
		Roof.SAW_TOOTH:
			var teeth := maxi(2, roundi(width / 6.5))
			var tooth := width / teeth
			for i in teeth:
				var left := i * tooth
				var right := left + tooth
				pane(builder, Vector3(left, eaves + 0.3, -depth), Vector3(left, eaves + 0.3, 0.0),
						rise - 0.3, StadiumView.GLASS, StadiumView.LIT_GLASS_LAST
						if view.rng.randf() < 0.25 else StadiumView.DARK_GLASS)
				pane(builder, Vector3(left, eaves, -depth), Vector3(left, eaves, 0.0), 0.3,
						wall_colour, 1.0)
				builder.quad(Vector3(right, eaves, 0.0), Vector3(right, eaves, -depth),
						Vector3(left, top, -depth), Vector3(left, top, 0.0), roofing)
				builder.triangle(Vector3(left, eaves, 0.0), Vector3(right, eaves, 0.0),
						Vector3(left, top, 0.0), wall_colour)
				builder.triangle(Vector3(right, eaves, -depth), Vector3(left, eaves, -depth),
						Vector3(left, top, -depth), wall_colour)


## A wall of brick with piers and a coping of stone, from `from` to `to` on
## the ground.
static func wall(view: StadiumView, from: Vector3, to: Vector3, height: float,
		colour: Color) -> void:
	var builder := view.house_builder
	var length := from.distance_to(to)
	if length < 0.5:
		return
	var along := (to - from) / length
	builder.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), from)
	builder.box_between(Vector3(0.0, 0.0, -0.14), Vector3(length, height, 0.14), colour)
	builder.box_between(Vector3(-0.05, height, -0.2), Vector3(length + 0.05, height + 0.1, 0.2),
			StadiumView.STONE)
	var piers := maxi(1, roundi(length / 4.5))
	for i in piers + 1:
		var x := length * i / piers
		builder.box_between(Vector3(x - 0.25, 0.0, -0.25), Vector3(x + 0.25, height + 0.24, 0.25),
				colour.darkened(0.07), StadiumView.STONE)
	builder.transform = Transform3D.IDENTITY


## A gate in such a wall, `width` wide, seen from positive z unless it is
## turned: two posts with a lamp on each and two leaves of iron bars in the
## ground's paint, one of them ajar.
static func gate(view: StadiumView, at: Vector3, turn: float, width: float, height: float,
		colour: Color) -> void:
	var builder := view.house_builder
	var place := Transform3D(Basis(Vector3.UP, turn), at)
	var paint := view.place.accent.darkened(0.3)
	var half := width * 0.5
	for side: float in [-1.0, 1.0]:
		builder.transform = place
		var post := side * (half + 0.4)
		builder.box_between(Vector3(post - 0.4, 0.0, -0.4), Vector3(post + 0.4, height + 0.7, 0.4),
				colour.darkened(0.07))
		builder.box_between(Vector3(post - 0.5, height + 0.7, -0.5),
				Vector3(post + 0.5, height + 0.86, 0.5), StadiumView.STONE)
		builder.mark = StadiumView.LAMP_GLASS
		builder.ellipsoid(Vector3(post, height + 1.1, 0.0), Vector3(0.24, 0.24, 0.24), 8, 4,
				Color.WHITE)
		builder.mark = 1.0
		view.pool(place * Vector3(post, 0.0, 1.6), 8.0)
		# A leaf hangs on its post and swings into the yard.
		var swing := 0.0 if side < 0.0 else 0.9
		builder.transform = place * Transform3D(Basis(Vector3.UP, -side * swing),
				Vector3(side * half, 0.0, 0.0))
		var reach := -side * (half - 0.05)
		var leaf_height := height - 0.3
		for rail: float in [0.25, leaf_height]:
			builder.box_between(Vector3(0.0, rail - 0.05, -0.04), Vector3(reach, rail + 0.05, 0.04),
					paint)
		var bars := 8
		for i in bars + 1:
			var x := reach * i / bars
			builder.box_between(Vector3(x - 0.03, 0.1, -0.03),
					Vector3(x + 0.03, leaf_height + (0.25 if i % 2 == 0 else 0.1), 0.03), paint)
	builder.transform = Transform3D.IDENTITY


## A freight container on the ground at `at`, or on another one, its long
## side along x unless it is turned.
static func container(builder: MeshBuilder, at: Vector3, turn: float, colour: Color,
		detailed := true, length := 6.06) -> void:
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var half := length * 0.5
	builder.box_between(Vector3(-half, 0.0, -1.22), Vector3(half, 2.59, 1.22), colour,
			colour.darkened(0.18))
	var frame := colour.darkened(0.3)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			builder.box(Vector3(x * (half - 0.06), 1.295, z * 1.16), Vector3(0.16, 2.63, 0.16),
					frame)
	if detailed:
		var ribs := 5
		var shade := colour.darkened(0.14)
		for i in ribs:
			var x := -half + length * (i + 1) / (ribs + 1)
			pane(builder, Vector3(x - 0.09, 0.2, 1.225), Vector3(x + 0.09, 0.2, 1.225), 2.2, shade,
					1.0)
			pane(builder, Vector3(x + 0.09, 0.2, -1.225), Vector3(x - 0.09, 0.2, -1.225), 2.2,
					shade, 1.0)
		# The bars that lock its doors.
		for z: float in [-0.62, -0.2, 0.2, 0.62]:
			builder.box(Vector3(half + 0.015, 1.3, z), Vector3(0.03, 2.36, 0.045),
					Color(0.74, 0.74, 0.72))
	builder.transform = Transform3D.IDENTITY


## A stack of `count` pallets, with a load in `load` on top unless that has
## no colour.
static func pallets(view: StadiumView, at: Vector3, turn: float, count: int,
		load := Color(0, 0, 0, 0)) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var wood := StadiumView.WOOD.lerp(Color(0.75, 0.66, 0.5), 0.5)
	for i in count:
		builder.box(Vector3(rng.randf_range(-0.04, 0.04), 0.065 + i * 0.15,
				rng.randf_range(-0.04, 0.04)), Vector3(1.2, 0.11, 0.82),
				wood.darkened(rng.randf_range(0.0, 0.22)))
	if load.a > 0.0:
		var foot := count * 0.15
		builder.box(Vector3(0.0, foot + 0.33, 0.0), Vector3(1.08, 0.66, 0.74), load,
				load.lightened(0.12))
	builder.transform = Transform3D.IDENTITY


## Drums standing together, `along` by `across` of them.
static func drums(view: StadiumView, at: Vector3, along: int, across: int,
		colour: Color) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	for i in along:
		for j in across:
			if rng.randf() < 0.15:
				continue
			var foot := at + Vector3((i - (along - 1) * 0.5) * 0.64 + rng.randf_range(-0.03, 0.03),
					0.0, (j - (across - 1) * 0.5) * 0.64 + rng.randf_range(-0.03, 0.03))
			var paint := colour.darkened(rng.randf_range(0.0, 0.2))
			builder.bar(foot, foot + Vector3.UP * 0.88, 0.29, paint, 8)
			builder.bar(foot + Vector3.UP * 0.88, foot + Vector3.UP * 0.9, 0.25,
					paint.darkened(0.35), 8)


## A few wooden crates on and beside each other.
static func crates(view: StadiumView, at: Vector3, turn: float, count: int) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var x := -(count - 1) * 0.6
	for i in count:
		var size := Vector3(rng.randf_range(0.9, 1.25), rng.randf_range(0.6, 0.95),
				rng.randf_range(0.8, 1.1))
		var wood := StadiumView.WOOD.lightened(rng.randf_range(0.0, 0.25))
		builder.box(Vector3(x, size.y * 0.5, rng.randf_range(-0.15, 0.15)), size, wood,
				wood.lightened(0.1))
		if rng.randf() < 0.5:
			var small := size * rng.randf_range(0.55, 0.8)
			builder.box(Vector3(x + rng.randf_range(-0.1, 0.1), size.y + small.y * 0.5, 0.0), small,
					wood.darkened(0.12), wood)
		x += size.x * 0.5 + 0.7
	builder.transform = Transform3D.IDENTITY


## Pipes lying on each other along x, `bottom` of them in the lowest layer
## and one fewer in each layer above.
static func pipes(view: StadiumView, at: Vector3, turn: float, bottom: int) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var radius := 0.3
	var half := 3.0
	var colour := CONCRETE.darkened(0.05)
	for layer in bottom:
		for i in bottom - layer:
			var z := (i - (bottom - layer - 1) * 0.5) * radius * 2.0
			var y := radius + layer * radius * 1.732
			builder.bar(Vector3(-half, y, z), Vector3(half, y, z), radius, colour, 8)
			for end: float in [-1.0, 1.0]:
				builder.bar(Vector3(end * half, y, z), Vector3(end * (half + 0.01), y, z),
						radius * 0.78, Color(0.16, 0.16, 0.17), 6)
	for x: float in [-half * 0.6, half * 0.6]:
		builder.box(Vector3(x, 0.06, 0.0), Vector3(0.14, 0.12, bottom * radius * 2.0 + 0.3),
				StadiumView.WOOD)
	builder.transform = Transform3D.IDENTITY


## A skip for rubble in the ground's paint.
static func skip(view: StadiumView, at: Vector3, turn: float, colour: Color) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var low := Vector3(1.05, 0.12, 0.72)
	var high := Vector3(1.75, 1.22, 0.86)
	var inside := colour.darkened(0.35)
	var corners: Array[Vector2] = [Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, -1.0),
			Vector2(-1.0, -1.0)]
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var a_low := Vector3(a.x * low.x, low.y, a.y * low.z)
		var b_low := Vector3(b.x * low.x, low.y, b.y * low.z)
		var a_high := Vector3(a.x * high.x, high.y, a.y * high.z)
		var b_high := Vector3(b.x * high.x, high.y, b.y * high.z)
		builder.quad(a_low, b_low, b_high, a_high, colour)
		builder.quad(b_low, a_low, a_high, b_high, inside)
	# What has been thrown into it.
	var fill := 0.85
	var reach := low.lerp(high, (fill - low.y) / (high.y - low.y))
	builder.quad(Vector3(-reach.x, fill, reach.z), Vector3(reach.x, fill, reach.z),
			Vector3(reach.x, fill, -reach.z), Vector3(-reach.x, fill, -reach.z),
			Color(0.5, 0.47, 0.43))
	for z: float in [-high.z, high.z]:
		builder.box(Vector3(0.0, high.y, z), Vector3(high.x * 2.0 + 0.08, 0.07, 0.09),
				colour.darkened(0.2))
	builder.transform = Transform3D.IDENTITY


## A lorry without any lettering, its nose along positive x unless it is
## turned: a cab in `paint`, and behind it a closed body or a platform with
## a load.
static func lorry(view: StadiumView, at: Vector3, turn: float, paint: Color,
		closed: bool) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	builder.box_between(Vector3(-3.6, 0.55, -0.85), Vector3(3.3, 0.82, 0.85), StadiumView.METAL)
	builder.box_between(Vector3(1.75, 0.82, -1.15), Vector3(3.4, 2.6, 1.15), paint,
			paint.lightened(0.15))
	builder.box_between(Vector3(3.4, 0.45, -1.17), Vector3(3.52, 0.86, 1.17), StadiumView.METAL)
	var glass := StadiumView.GLASS.darkened(0.25)
	pane(builder, Vector3(3.41, 1.6, 1.0), Vector3(3.41, 1.6, -1.0), 0.78, glass)
	pane(builder, Vector3(2.35, 1.6, 1.16), Vector3(3.25, 1.6, 1.16), 0.78, glass)
	pane(builder, Vector3(3.25, 1.6, -1.16), Vector3(2.35, 1.6, -1.16), 0.78, glass)
	for z: float in [-0.85, 0.85]:
		builder.box(Vector3(3.41, 1.12, z), Vector3(0.05, 0.16, 0.3), StadiumView.FRAME)
		builder.box(Vector3(-3.61, 0.95, z), Vector3(0.05, 0.14, 0.26), Color(0.7, 0.2, 0.18))
	if closed:
		var body := Color(0.84, 0.83, 0.78).darkened(rng.randf_range(0.0, 0.15))
		builder.box_between(Vector3(-3.6, 0.82, -1.22), Vector3(1.6, 3.15, 1.22), body,
				body.lightened(0.1))
		builder.box_between(Vector3(-3.63, 0.9, -0.03), Vector3(-3.6, 3.05, 0.03),
				body.darkened(0.3))
	else:
		var boards := paint.darkened(0.25)
		builder.box_between(Vector3(-3.6, 0.82, -1.22), Vector3(1.6, 0.95, 1.22),
				StadiumView.WOOD.darkened(0.2))
		for z: float in [-1.2, 1.2]:
			builder.box(Vector3(-1.0, 1.18, z), Vector3(5.2, 0.46, 0.05), boards)
		builder.box(Vector3(-3.58, 1.18, 0.0), Vector3(0.05, 0.46, 2.4), boards)
		builder.box(Vector3(1.57, 1.5, 0.0), Vector3(0.06, 1.1, 2.4), boards)
		var x := -3.0
		while x < 0.6:
			var size := Vector3(rng.randf_range(0.9, 1.3), rng.randf_range(0.5, 1.0),
					rng.randf_range(1.2, 2.0))
			var wood := StadiumView.WOOD.lightened(rng.randf_range(0.0, 0.3))
			builder.box(Vector3(x + size.x * 0.5, 0.95 + size.y * 0.5, rng.randf_range(-0.1, 0.1)),
					size, wood, wood.lightened(0.1))
			x += size.x + 0.12
	for x: float in [2.5, -1.7, -2.8]:
		for z: float in [-1.0, 1.0]:
			builder.bar(Vector3(x, 0.5, z * 0.72), Vector3(x, 0.5, z * 1.1), 0.5, TYRE, 10)
	builder.transform = Transform3D.IDENTITY


## A delivery van without any lettering, its nose along positive x unless
## it is turned, `height` metres high.
static func van(view: StadiumView, at: Vector3, turn: float, paint: Color,
		height := 2.1) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var waist := minf(1.2, height * 0.62)
	builder.box_between(Vector3(-2.4, 0.32, -0.95), Vector3(1.15, height, 0.95), paint,
			paint.lightened(0.12))
	builder.box_between(Vector3(1.15, 0.32, -0.95), Vector3(2.4, waist, 0.95), paint)
	builder.box_between(Vector3(-2.45, 0.3, -0.9), Vector3(2.46, 0.5, 0.9), StadiumView.METAL)
	# The cab narrows towards its roof.
	var glass := StadiumView.GLASS.darkened(0.25)
	var foot := 2.05
	var head := 1.45
	builder.mark = StadiumView.DARK_GLASS
	builder.quad(Vector3(foot, waist, 0.9), Vector3(foot, waist, -0.9),
			Vector3(head, height - 0.04, -0.86), Vector3(head, height - 0.04, 0.86), glass)
	builder.quad(Vector3(1.15, waist, 0.93), Vector3(foot, waist, 0.93),
			Vector3(head, height - 0.04, 0.9), Vector3(1.15, height - 0.04, 0.93), glass)
	builder.quad(Vector3(foot, waist, -0.93), Vector3(1.15, waist, -0.93),
			Vector3(1.15, height - 0.04, -0.93), Vector3(head, height - 0.04, -0.9), glass)
	builder.mark = 1.0
	builder.quad(Vector3(1.15, height - 0.04, 0.93), Vector3(head, height - 0.04, 0.9),
			Vector3(head, height - 0.04, -0.9), Vector3(1.15, height - 0.04, -0.93), paint)
	for z: float in [-0.62, 0.62]:
		builder.box(Vector3(2.4, 0.78, z), Vector3(0.05, 0.14, 0.3), StadiumView.FRAME)
		builder.box(Vector3(-2.4, 0.9, z * 1.3), Vector3(0.05, 0.3, 0.12), Color(0.7, 0.2, 0.18))
	for x: float in [-1.5, 1.55]:
		for z: float in [-1.0, 1.0]:
			builder.bar(Vector3(x, 0.34, z * 0.66), Vector3(x, 0.34, z * 0.97), 0.34, TYRE, 10)
	builder.transform = Transform3D.IDENTITY


## The hut of a yard: a cabin with a door and two windows towards positive
## z unless it is turned, and a lamp over the door.
static func cabin(view: StadiumView, at: Vector3, turn: float) -> void:
	var builder := view.prop_builder
	var place := Transform3D(Basis(Vector3.UP, turn), at)
	builder.transform = place
	var wall_colour := Color(0.86, 0.85, 0.8)
	builder.box_between(Vector3(-3.0, 0.15, -1.25), Vector3(3.0, 2.75, 1.25), wall_colour,
			Color(0.62, 0.63, 0.64))
	builder.box_between(Vector3(-3.05, 0.0, -1.3), Vector3(3.05, 0.2, 1.3), StadiumView.METAL)
	builder.box_between(Vector3(-3.06, 2.62, -1.31), Vector3(3.06, 2.8, 1.31),
			view.place.accent.darkened(0.15), Color(0.62, 0.63, 0.64))
	builder.box_between(Vector3(1.4, 0.2, 1.25), Vector3(2.3, 2.2, 1.28),
			view.place.accent.darkened(0.15))
	for x: float in [-1.9, -0.1]:
		builder.box_between(Vector3(x - 0.62, 1.05, 1.25), Vector3(x + 0.62, 2.15, 1.275),
				StadiumView.FRAME)
		pane(builder, Vector3(x - 0.55, 1.12, 1.28), Vector3(x + 0.55, 1.12, 1.28), 0.96,
				StadiumView.GLASS, 0.32)
	builder.mark = StadiumView.LAMP_GLASS
	builder.box_between(Vector3(1.6, 2.3, 1.25), Vector3(2.1, 2.42, 1.4), Color.WHITE)
	builder.mark = 1.0
	builder.transform = Transform3D.IDENTITY
	view.pool(place * Vector3(1.4, 0.0, 2.6), 8.0)
