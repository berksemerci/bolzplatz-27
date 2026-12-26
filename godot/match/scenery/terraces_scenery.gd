# SPDX-License-Identifier: GPL-2.0-or-later
class_name TerracesScenery
extends GroundScenery
## Streets of terraced houses: two storeys under tiled roofs, wall to wall,
## with front doors in the ground's paint and in other colours, small front
## gardens behind low walls, back gardens, parked cars and a corner shop.
## The cage stands on a cobbled green with lawns, trees and lanterns. A few
## streets away the fields begin.
##
## `terrace`, `lantern` and `far_tree` are there for other places too that
## want a few such houses, lamps or cheap trees.

## The size of one house of a terrace.
const HOUSE_WIDTH := 5.2
const HOUSE_DEPTH := 8.0
const EAVES := 5.4
const RIDGE := 7.8
## How far a front garden reaches from the house to its low wall.
const FRONT_GARDEN := 1.6
const PAVEMENT := 2.2
## How deep a back garden is, and how wide the alley between two rows of them.
const YARD := 8.0
const ALLEY := 3.0

const BRICK := Color(0.6, 0.39, 0.31)
const WHITEWASH := Color(0.9, 0.89, 0.85)
const POT := Color(0.74, 0.45, 0.32)
const COBBLES := Color(0.66, 0.62, 0.57)
const MEADOW := Color(0.37, 0.52, 0.28)
const ASPHALT := Color(0.33, 0.34, 0.37)
const RED_TILES: Array[Color] = [
	Color(0.66, 0.37, 0.27), Color(0.6, 0.33, 0.25), Color(0.7, 0.42, 0.3)]
const SLATES: Array[Color] = [
	Color(0.36, 0.38, 0.43), Color(0.41, 0.42, 0.46), Color(0.33, 0.35, 0.39)]
const DOOR_PAINTS: Array[Color] = [
	Color(0.2, 0.36, 0.3), Color(0.56, 0.2, 0.18), Color(0.2, 0.28, 0.46),
	Color(0.86, 0.74, 0.3), Color(0.16, 0.16, 0.18), Color(0.5, 0.33, 0.2)]
const WASHING: Array[Color] = [
	Color(0.95, 0.95, 0.93), Color(0.75, 0.3, 0.28), Color(0.35, 0.5, 0.72),
	Color(0.93, 0.82, 0.45), Color(0.9, 0.9, 0.95)]
const FIELDS: Array[Color] = [
	Color(0.8, 0.72, 0.42), Color(0.46, 0.36, 0.26), Color(0.5, 0.6, 0.3)]

var _far_front := 0.0
var _near_front := 0.0
var _side_front := 0.0
## Half the length of the rows between the two streets at the ends.
var _inner := 0.0
## Where the rows beyond those streets begin and end.
var _beyond := 0.0
var _outer := 0.0
## The middle of the green that is left free for a landmark, and its width.
var _plot := 0.0


func build(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	view.island_floor = StadiumView.Floor.SETTS
	view.island_colour = COBBLES
	view.outside_floor = StadiumView.Floor.GRASS
	view.outside_colour = MEADOW
	_far_front = view.far - street - PAVEMENT - FRONT_GARDEN
	_near_front = view.near + street + PAVEMENT + FRONT_GARDEN
	_side_front = view.east + street + PAVEMENT + FRONT_GARDEN
	_inner = view.east - PAVEMENT
	_beyond = view.east + street + PAVEMENT
	_outer = _beyond + 7.0 * HOUSE_WIDTH
	if view.place.landmark != GroundData.Landmark.NONE:
		_plot = 4.0 * _inner * 2.0 / 11.0
	_pave(view)
	_build_rows(view)
	_build_green(view)
	_build_lanterns(view)
	_build_cars(view)
	_build_trees(view)
	if _plot > 0.0:
		_build_plot(view)


## The ground under the houses along the streets, the streets and alleys
## further out, and fields beyond them.
func _pave(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var paving := StadiumView.PAVING
	var slabs := StadiumView.Floor.SLABS
	var hard := StadiumView.Floor.HARD
	var kerb := view.east + street
	var block := (_outer + PAVEMENT - kerb) * 0.5
	for side: float in [-1.0, 1.0]:
		var z_kerb := (view.far - street) if side < 0.0 else (view.near + street)
		var z_back := (_far_front - HOUSE_DEPTH) if side < 0.0 else (_near_front + HOUSE_DEPTH)
		var centre_z := (z_kerb + z_back) * 0.5
		var half_z := absf(z_kerb - z_back) * 0.5
		view.add_patch(Vector2(0.0, centre_z), Vector2(view.east, half_z), slabs, paving)
		for end: float in [-1.0, 1.0]:
			view.add_patch(Vector2(end * (kerb + block), centre_z), Vector2(block, half_z),
					slabs, paving)
		view.add_patch(Vector2(side * (kerb + _side_front + HOUSE_DEPTH) * 0.5,
				(view.far + view.near) * 0.5), Vector2((_side_front + HOUSE_DEPTH - kerb) * 0.5,
				(view.near - view.far) * 0.5), slabs, paving)
	# A ring of streets further out, and the alleys between the back gardens.
	var ring_x := _outer + PAVEMENT + street * 0.5
	var far_ring := _second_front_far() - FRONT_GARDEN - PAVEMENT - street * 0.5
	var near_ring := _second_front_near() + FRONT_GARDEN + PAVEMENT + street * 0.5
	var reach := ring_x + street * 0.5
	view.add_patch(Vector2(0.0, far_ring), Vector2(reach, street * 0.5), hard, ASPHALT)
	view.add_patch(Vector2(0.0, near_ring), Vector2(reach, street * 0.5), hard, ASPHALT)
	for side: float in [-1.0, 1.0]:
		view.add_patch(Vector2(side * ring_x, (far_ring + near_ring) * 0.5),
				Vector2(street * 0.5, (near_ring - far_ring) * 0.5), hard, ASPHALT)
	var gravel := StadiumView.GRAVEL.darkened(0.12)
	var far_alley := _far_front - HOUSE_DEPTH - YARD - ALLEY * 0.5
	var near_alley := _near_front + HOUSE_DEPTH + YARD + ALLEY * 0.5
	view.add_patch(Vector2(0.0, far_alley), Vector2(_outer + PAVEMENT, ALLEY * 0.5),
			StadiumView.Floor.GRAVEL, gravel)
	view.add_patch(Vector2(0.0, near_alley), Vector2(_outer + PAVEMENT, ALLEY * 0.5),
			StadiumView.Floor.GRAVEL, gravel)
	# Fields, each sown with something else.
	var rng := view.rng
	var beyond_x := reach + 12.0
	var beyond_far := far_ring - street * 0.5 - 2.0 * HOUSE_DEPTH - 18.0
	var beyond_near := near_ring + street * 0.5 + 12.0
	var fields: Array[Vector4] = [
		Vector4(-70.0, beyond_far - 34.0, 52.0, 30.0), Vector4(48.0, beyond_far - 30.0, 58.0, 26.0),
		Vector4(beyond_x + 42.0, -52.0, 38.0, 44.0), Vector4(beyond_x + 36.0, 46.0, 32.0, 46.0),
		Vector4(-beyond_x - 40.0, -30.0, 36.0, 56.0), Vector4(-beyond_x - 34.0, 70.0, 30.0, 36.0),
		Vector4(-30.0, beyond_near + 30.0, 60.0, 26.0)]
	for i in fields.size():
		var field := fields[i]
		var colour: Color = FIELDS[(i + view.place.details) % FIELDS.size()]
		var kind := StadiumView.Floor.BEDS if colour == FIELDS[1] else StadiumView.Floor.GRASS
		view.add_patch(Vector2(field.x, field.y) + Vector2(rng.randf_range(-4.0, 4.0),
				rng.randf_range(-4.0, 4.0)), Vector2(field.z, field.w), kind, colour)


## Where the fronts of the second row beyond the far side stand: back to
## back with the first one, across two gardens and an alley.
func _second_front_far() -> float:
	return _far_front - 2.0 * HOUSE_DEPTH - 2.0 * YARD - ALLEY


func _second_front_near() -> float:
	return _near_front + 2.0 * HOUSE_DEPTH + 2.0 * YARD + ALLEY


func _build_rows(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var block := _outer - _beyond
	# The far side: the row that is seen in a match, with the corner shop.
	terrace(view, Vector3(-_inner + _plot, 0.0, _far_front), 0.0, _inner * 2.0 - _plot, 2,
			YARD, 1)
	terrace(view, Vector3(_beyond, 0.0, _far_front), 0.0, block, 1, YARD)
	terrace(view, Vector3(-_outer, 0.0, _far_front), 0.0, block, 1, YARD)
	# Both ends, facing the pitch, and a row back to back with each.
	var length := view.near - view.far - 2.0 * PAVEMENT
	var end_yard := 7.6
	var behind := _side_front + 2.0 * HOUSE_DEPTH + 2.0 * end_yard + 2.0
	terrace(view, Vector3(_side_front, 0.0, view.far + PAVEMENT), -PI * 0.5, length, 2, end_yard)
	terrace(view, Vector3(-_side_front, 0.0, view.near - PAVEMENT), PI * 0.5, length, 2, end_yard)
	terrace(view, Vector3(behind, 0.0, view.near - PAVEMENT), PI * 0.5, length, 0, end_yard)
	terrace(view, Vector3(-behind, 0.0, view.far + PAVEMENT), -PI * 0.5, length, 0, end_yard)
	# Behind the camera.
	terrace(view, Vector3(_inner, 0.0, _near_front), PI, _inner * 2.0, 1, YARD)
	terrace(view, Vector3(_outer, 0.0, _near_front), PI, block, 1, YARD)
	terrace(view, Vector3(-_beyond, 0.0, _near_front), PI, block, 1, YARD)
	# Further out: rows back to back with these, and one more across the next
	# street on the far side.
	var second_far := _second_front_far()
	var second_near := _second_front_near()
	var third := second_far - 2.0 * (FRONT_GARDEN + PAVEMENT) - street
	for span: Vector2 in [Vector2(-_inner, _inner), Vector2(_beyond, _outer),
			Vector2(-_outer, -_beyond)]:
		terrace(view, Vector3(span.y, 0.0, second_far), PI, span.y - span.x, 0, YARD)
		terrace(view, Vector3(span.x, 0.0, third), 0.0, span.y - span.x, 0, YARD)
		terrace(view, Vector3(span.x, 0.0, second_near), 0.0, span.y - span.x, 0, YARD)


## The island the cage stands on: lawns, low walls along its edges, benches
## and a pump.
func _build_green(view: StadiumView) -> void:
	var strip := view.far + 3.1
	var wall := masonry(view)
	var coping := StadiumView.STONE.lightened(0.15)
	var builder := view.house_builder
	for side: float in [-1.0, 1.0]:
		view.add_lawn(Vector2(side * 14.5, strip), Vector2(10.5, 1.9))
		view.add_lawn(Vector2(side * (view.cage.x + view.east + 0.6) * 0.5, 0.0),
				Vector2((view.east - view.cage.x - 3.8) * 0.5, view.cage.y - 1.0))
		view.add_lawn(Vector2(side * (view.east + 2.0) * 0.5, view.near - 2.4),
				Vector2((view.east - 4.6) * 0.5, 1.2))
		# Low walls along the streets, open in the middle of each side.
		builder.box_between(Vector3(side * 2.2, 0.0, view.far + 0.25),
				Vector3(side * (view.east - 0.25), 0.55, view.far + 0.5), wall, coping)
		builder.box_between(Vector3(side * 2.6, 0.0, view.near - 0.5),
				Vector3(side * (view.east - 0.25), 0.55, view.near - 0.25), wall, coping)
		for part: Vector2 in [Vector2(view.far + 0.25, -2.0), Vector2(2.0, view.near - 0.25)]:
			builder.box_between(Vector3(side * (view.east - 0.5), 0.0, part.x),
					Vector3(side * (view.east - 0.25), 0.55, part.y), wall, coping)
		for x: float in [side * 2.2, side * 2.6]:
			var z := view.far + 0.375 if x == side * 2.2 else view.near - 0.375
			builder.box(Vector3(x, 0.4, z), Vector3(0.4, 0.8, 0.4), wall, coping)
	var z := -view.cage.y - 2.0
	for x: float in sites(view, view.place.benches, [-19.5, -10.0, 10.0, 19.5],
			[0.0, -26.5, 26.5]):
		view.bench(Vector3(x, 0.0, z))
	for side: float in sites(view, view.place.benches, [1.0], [-1.0]):
		view.bench(Vector3(side * (view.cage.x + 1.6), 0.0, 4.0), side * PI * 0.5)
	_pump(view, Vector3(-view.east + 3.4, 0.0, view.far + 3.2))


## A village pump over a stone trough.
func _pump(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	var iron := view.place.accent.darkened(0.35)
	builder.box(at + Vector3(0.75, 0.25, 0.0), Vector3(1.3, 0.5, 0.7), StadiumView.STONE,
			StadiumView.WATER)
	builder.box(at + Vector3(0.0, 0.07, 0.0), Vector3(0.6, 0.14, 0.6), StadiumView.STONE)
	builder.bar(at, at + Vector3.UP * 1.35, 0.11, iron, 6, 0.09)
	builder.bar(at + Vector3.UP * 1.35, at + Vector3.UP * 1.5, 0.14, iron, 6, 0.02)
	builder.bar(at + Vector3(0.0, 0.95, 0.0), at + Vector3(0.45, 0.85, 0.0), 0.04, iron, 5)
	builder.bar(at + Vector3(0.0, 1.2, 0.0), at + Vector3(-0.2, 1.3, 0.0), 0.03, iron, 4)
	builder.bar(at + Vector3(-0.2, 1.3, 0.0), at + Vector3(-0.5, 0.75, 0.0), 0.03, iron, 4)


func _build_lanterns(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var far_kerb := view.far - street - 0.6
	for x: float in [-66.0, -52.0, -40.5, -27.0, -13.5, 0.0, 13.5, 27.0, 40.5, 52.0, 66.0]:
		lantern(view, Vector3(x, 0.0, far_kerb))
	for side: float in [-1.0, 1.0]:
		for z: float in [-12.0, 3.0, 17.0]:
			lantern(view, Vector3(side * (view.east + street + 0.6), 0.0, z))
		for x: float in [27.0, 40.5, 56.0]:
			lantern(view, Vector3(side * x, 0.0, view.near + street + 1.0))
		lantern(view, Vector3(side * (view.east - 3.6), 0.0, view.far + 1.6))
		lantern(view, Vector3(side * (view.east - 1.4), 0.0, view.near - 1.4))
	lantern(view, Vector3(0.0, 0.0, view.far + 1.6))


func _build_cars(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var paint := StadiumView.CAR_PAINT
	var here := view.far - 1.15
	var there := view.far - street + 1.15
	var end_here := view.east + 1.15
	var end_there := view.east + street - 1.15
	var near_here := view.near + 1.15
	# Where a car stands, and in `y` which way it points.
	var usual: Array[Vector3] = [
		Vector3(-21.0, 0.0, here), Vector3(-7.5, 0.0, here), Vector3(12.0, 0.0, here),
		Vector3(-14.0, PI, there), Vector3(4.5, PI, there), Vector3(19.0, PI, there),
		Vector3(end_here, PI * 0.5, -6.0), Vector3(-end_here, PI * 0.5, 4.0),
		Vector3(end_there, -PI * 0.5, 8.0), Vector3(-end_there, -PI * 0.5, -9.0),
		Vector3(46.0, PI, there), Vector3(-50.0, 0.0, here)]
	var more: Array[Vector3] = [
		Vector3(25.0, 0.0, here), Vector3(-26.0, PI, there), Vector3(-1.0, 0.0, here),
		Vector3(10.5, PI, there), Vector3(end_there, -PI * 0.5, -10.0),
		Vector3(-end_here, PI * 0.5, -5.0), Vector3(-16.0, PI, near_here),
		Vector3(9.0, PI, near_here), Vector3(58.0, 0.0, here), Vector3(-44.0, PI, there)]
	var chosen := sites(view, view.place.cars, usual, more)
	for i in chosen.size():
		var spot: Vector3 = chosen[i]
		view.prop_builder.transform = Transform3D(
				Basis(Vector3.UP, spot.y + view.rng.randf_range(-0.03, 0.03)),
				Vector3(spot.x, 0.0, spot.z))
		view.car(paint[(i * 5 + view.place.details) % paint.size()])
	view.prop_builder.transform = Transform3D.IDENTITY


func _build_trees(view: StadiumView) -> void:
	var rng := view.rng
	var amount := view.place.trees
	var strip := view.far + 3.1
	var usual: Array[Vector3] = []
	var more: Array[Vector3] = []
	for x: float in [-21.5, -14.5, -7.5, 7.5, 14.5, 21.5]:
		usual.append(Vector3(x, 0.0, strip))
	for x: float in [-18.0, -11.0, 11.0, 18.0, -24.6, 24.6]:
		more.append(Vector3(x, 0.0, strip + 0.5))
	for side: float in [-1.0, 1.0]:
		for z: float in [-8.0, 0.0, 8.0]:
			usual.append(Vector3(side * (view.east - 3.4), 0.0, z))
		for z: float in [-4.0, 4.0]:
			more.append(Vector3(side * (view.east - 5.4), 0.0, z))
	for spot: Vector3 in sites(view, amount, usual, more):
		view.tree(spot + Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.3, 0.3)),
				rng.randf_range(4.2, 5.6))
	# Along the hedges of the fields.
	var street := StadiumView.STREET_WIDTH
	var edge_x := _outer + PAVEMENT + street + 5.0
	var edge_far := _second_front_far() - 2.0 * (FRONT_GARDEN + PAVEMENT) - street \
			- HOUSE_DEPTH - YARD - 4.0
	var edge_near := _second_front_near() + FRONT_GARDEN + PAVEMENT + street + 5.0
	var far_off: Array[Vector3] = []
	var x := -edge_x
	while x <= edge_x:
		far_off.append(Vector3(x, 0.0, edge_far))
		far_off.append(Vector3(x + 5.0, 0.0, edge_near))
		x += 11.0
	var z := edge_far + 9.0
	while z < edge_near:
		far_off.append(Vector3(edge_x, 0.0, z))
		far_off.append(Vector3(-edge_x, 0.0, z + 4.0))
		z += 11.0
	for spot: Vector3 in view.some(0.35 + amount * 0.65, far_off):
		far_tree(view, spot + Vector3(rng.randf_range(-3.0, 3.0), 0.0, rng.randf_range(-3.0, 3.0)),
				rng.randf_range(6.0, 9.0))


## The green that is kept free in the far row, with the landmark on it.
func _build_plot(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var front := view.far - street - PAVEMENT
	var back := _far_front - HOUSE_DEPTH - YARD
	var left := -_inner
	var right := -_inner + _plot - 0.8
	view.add_lawn(Vector2((left + right) * 0.5, (front + back) * 0.5),
			Vector2((right - left) * 0.5, (front - back) * 0.5))
	var wall := masonry(view)
	var coping := StadiumView.STONE.lightened(0.15)
	var middle := (left + right) * 0.5
	var builder := view.house_builder
	for span: Vector2 in [Vector2(left, middle - 1.4), Vector2(middle + 1.4, right)]:
		builder.box_between(Vector3(span.x, 0.0, front - 0.25), Vector3(span.y, 0.6, front),
				wall, coping)
	builder.box_between(Vector3(left, 0.0, back), Vector3(left + 0.25, 0.6, front), wall, coping)
	Landmarks.build(view, Vector3(middle, 0.0, (front + back) * 0.5 - 0.5), 15.0)


## The sites that are used at a ground with this `amount` of something: of
## the `usual` ones all from 0.5 on, of `more` none up to 0.5 and all at 1.
static func sites(view: StadiumView, amount: float, usual: Array, more: Array) -> Array:
	return view.some(amount * 2.0, usual) + view.some(amount * 2.0 - 1.0, more)


## What low walls and chimneys are built of where the houses look like this.
static func masonry(view: StadiumView) -> Color:
	match view.place.houses:
		GroundData.Houses.WHITE:
			return WHITEWASH
		GroundData.Houses.CONCRETE:
			return Color(0.68, 0.67, 0.65)
	return BRICK


## The colours of roofs where the houses look like this.
static func tiles(view: StadiumView) -> Array[Color]:
	match view.place.houses:
		GroundData.Houses.WARM, GroundData.Houses.WHITE, GroundData.Houses.PASTEL:
			return RED_TILES
	return SLATES


## A terrace: houses of two storeys wall to wall under one roof. It starts at
## `corner` and runs `length` metres to the right of somebody who stands in
## front of it; `turn` 0 makes it face positive z, and it reaches
## `HOUSE_DEPTH` back. `detail` 0 is for far away (walls, roofs, chimneys), 1
## adds doors, windows and a low wall in front, 2 everything: frames, steps,
## shutters, bay windows and front gardens. `yard` is how deep the walled
## gardens behind the houses are, 0 for none. `shop` makes a corner shop of
## the first (-1) or the last (1) house.
static func terrace(view: StadiumView, corner: Vector3, turn: float, length: float,
		detail: int, yard := 0.0, shop := 0) -> void:
	var rng := view.rng
	var count := maxi(1, roundi(length / HOUSE_WIDTH))
	var width := length / count
	var colours := view.plaster()
	var roofs := tiles(view)
	var row := Transform3D(Basis(Vector3.UP, turn), corner)
	var trees: Array[Vector3] = []
	var last_colour := -1
	for i in count:
		var pick := rng.randi_range(0, colours.size() - 1)
		if pick == last_colour:
			pick = (pick + 1) % colours.size()
		last_colour = pick
		var colour: Color = colours[pick]
		var tile: Color = roofs[rng.randi_range(0, roofs.size() - 1)]
		var at := row * Transform3D(Basis.IDENTITY, Vector3(i * width, 0.0, 0.0))
		view.house_builder.transform = at
		view.prop_builder.transform = at
		view.leaf_builder.transform = at
		var mirrored := i % 2 == 1
		var is_shop := (shop < 0 and i == 0) or (shop > 0 and i == count - 1)
		_shell(view, width, colour, tile.lightened(rng.randf_range(-0.05, 0.06)), detail,
				i == 0, i == count - 1)
		_chimney(view, width, mirrored, detail)
		if detail > 0:
			if is_shop:
				_shop_front(view, width, shop)
			else:
				_front(view, width, colour, mirrored, detail)
				_front_garden(view, width, mirrored, detail, i == count - 1)
			_back(view, width, colour, mirrored)
		if yard > 0.0:
			_yard(view, width, yard, detail, i == count - 1)
			trees.append(at * Vector3(width * rng.randf_range(0.3, 0.7), 0.0,
					-HOUSE_DEPTH - yard * rng.randf_range(0.45, 0.75)))
	# What the whole row shares: the tiles along its ridge and a wall along
	# the alley behind its gardens.
	view.house_builder.transform = row
	view.house_builder.box_between(Vector3(0.0, RIDGE - 0.04, -HOUSE_DEPTH * 0.5 - 0.13),
			Vector3(length, RIDGE + 0.1, -HOUSE_DEPTH * 0.5 + 0.13), roofs[0].darkened(0.2))
	if yard > 0.0:
		view.house_builder.box_between(Vector3(0.0, 0.0, -HOUSE_DEPTH - yard),
				Vector3(length, 1.6, -HOUSE_DEPTH - yard + 0.18), masonry(view).darkened(0.06),
				StadiumView.STONE)
	view.house_builder.transform = Transform3D.IDENTITY
	view.prop_builder.transform = Transform3D.IDENTITY
	view.leaf_builder.transform = Transform3D.IDENTITY
	var share := view.place.trees * (0.9 if detail > 0 else 0.6)
	for foot: Vector3 in view.some(share, trees):
		if detail > 0:
			view.tree(foot, rng.randf_range(3.4, 4.6))
		else:
			far_tree(view, foot, rng.randf_range(3.6, 5.0))


## An old street lantern on a post, with its light on the ground.
static func lantern(view: StadiumView, foot: Vector3) -> void:
	var builder := view.prop_builder
	var metal := StadiumView.METAL
	var top := foot + Vector3.UP * 3.5
	var centre := Vector2(foot.x, foot.z)
	builder.bar(foot, foot + Vector3.UP * 0.9, 0.11, metal, 6, 0.07)
	builder.bar(foot + Vector3.UP * 0.9, top, 0.055, metal, 6)
	builder.bar(top + Vector3(-0.32, -0.3, 0.0), top + Vector3(0.32, -0.3, 0.0), 0.025, metal, 4)
	builder.mark = StadiumView.LAMP_GLASS
	var glass: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(top.y, 0.13, 0.13, Color.WHITE, centre),
		MeshBuilder.Ring.new(top.y + 0.42, 0.23, 0.23, Color.WHITE, centre)]
	builder.loft(glass, 4, false)
	builder.mark = 1.0
	var cap: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(top.y + 0.42, 0.3, 0.3, metal, centre),
		MeshBuilder.Ring.new(top.y + 0.66, 0.0, 0.0, metal, centre)]
	builder.loft(cap, 4, false)
	view.pool(top, 9.0)


## A tree of the ground's kind with a crown of one piece, for where nobody
## comes close.
static func far_tree(view: StadiumView, foot: Vector3, height: float) -> void:
	var rng := view.rng
	var colours := view.foliage()
	var colour: Color = colours[rng.randi_range(0, colours.size() - 1)]
	var leaves := view.leaf_builder
	view.prop_builder.bar(foot, foot + Vector3.UP * height * 0.45, 0.2, StadiumView.TRUNK, 4,
			0.12)
	leaves.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), foot)
	leaves.mark = 0.5
	if view.place.tree_kind == GroundData.Trees.FIRS:
		var rings: Array[MeshBuilder.Ring] = [
			MeshBuilder.Ring.new(height * 0.25, height * 0.3, height * 0.3, colour),
			MeshBuilder.Ring.new(height * 1.5, 0.0, 0.0, colour)]
		leaves.loft(rings, 6, false)
	else:
		var size := height * rng.randf_range(0.34, 0.42)
		leaves.ellipsoid(Vector3(0.0, height * 0.68, 0.0), Vector3(size, size * 0.85, size), 6, 3,
				colour.lightened(rng.randf_range(-0.05, 0.08)), 0.0, PI, false)
	leaves.mark = 1.0
	leaves.transform = Transform3D.IDENTITY


## A pane of glass on any wall at the transform of `house_builder`, its
## corners counter-clockwise as seen from outside.
static func pane(view: StadiumView, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		lights: bool) -> void:
	var builder := view.house_builder
	builder.mark = view.rng.randf_range(StadiumView.LIT_GLASS_FIRST,
			StadiumView.LIT_GLASS_LAST) if lights else StadiumView.DARK_GLASS
	builder.quad(a, b, c, d, StadiumView.GLASS.lightened(view.rng.randf_range(0.0, 0.16)))
	builder.mark = 1.0


## Walls and roof of one house of a terrace. `first` and `last` close the
## gable at that end of the row.
static func _shell(view: StadiumView, width: float, colour: Color, tile: Color, detail: int,
		first: bool, last: bool) -> void:
	var builder := view.house_builder
	var depth := HOUSE_DEPTH
	var middle := -depth * 0.5
	var rear := colour.darkened(0.07)
	builder.quad(Vector3(0.0, 0.0, 0.0), Vector3(width, 0.0, 0.0), Vector3(width, EAVES, 0.0),
			Vector3(0.0, EAVES, 0.0), colour)
	builder.quad(Vector3(width, 0.0, -depth), Vector3(0.0, 0.0, -depth),
			Vector3(0.0, EAVES, -depth), Vector3(width, EAVES, -depth), rear)
	if first:
		builder.quad(Vector3(0.0, 0.0, -depth), Vector3(0.0, 0.0, 0.0), Vector3(0.0, EAVES, 0.0),
				Vector3(0.0, EAVES, -depth), rear)
		builder.triangle(Vector3(0.0, EAVES, -depth), Vector3(0.0, EAVES, 0.0),
				Vector3(0.0, RIDGE, middle), rear)
	if last:
		builder.quad(Vector3(width, 0.0, 0.0), Vector3(width, 0.0, -depth),
				Vector3(width, EAVES, -depth), Vector3(width, EAVES, 0.0), rear)
		builder.triangle(Vector3(width, EAVES, 0.0), Vector3(width, EAVES, -depth),
				Vector3(width, RIDGE, middle), rear)
	# The roof hangs over the walls a little; in front its tiles show in courses.
	var over := 0.28
	var courses := 4 if detail == 2 else 1
	for i in courses:
		var low := float(i) / courses
		var high := float(i + 1) / courses
		var from := Vector3(0.0, lerpf(EAVES, RIDGE, low), lerpf(over, middle, low))
		var to := Vector3(0.0, lerpf(EAVES, RIDGE, high), lerpf(over, middle, high))
		builder.quad(from, from + Vector3(width, 0.0, 0.0), to + Vector3(width, 0.0, 0.0), to,
				tile.darkened(0.07) if i % 2 == 1 else tile)
	builder.quad(Vector3(width, EAVES, -depth - over), Vector3(0.0, EAVES, -depth - over),
			Vector3(0.0, RIDGE, middle), Vector3(width, RIDGE, middle), tile.darkened(0.04))
	if detail > 0:
		builder.quad(Vector3(0.0, EAVES - 0.17, over), Vector3(width, EAVES - 0.17, over),
				Vector3(width, EAVES, over), Vector3(0.0, EAVES, over), StadiumView.FRAME)
		builder.quad(Vector3(0.0, 0.0, 0.012), Vector3(width, 0.0, 0.012),
				Vector3(width, 0.42, 0.012), Vector3(0.0, 0.42, 0.012),
				colour.darkened(0.2).lerp(StadiumView.STONE, 0.3))


## The stack on the ridge, on the side of the house away from its door, so
## that two neighbours share one.
static func _chimney(view: StadiumView, width: float, mirrored: bool, detail: int) -> void:
	var builder := view.house_builder
	var x := width - 0.42 if mirrored else 0.42
	var z := -HOUSE_DEPTH * 0.5
	builder.box_between(Vector3(x - 0.42, RIDGE - 0.7, z - 0.5),
			Vector3(x + 0.42, RIDGE + 1.0, z + 0.5), masonry(view).darkened(0.05))
	if detail < 2:
		builder.box_between(Vector3(x - 0.2, RIDGE + 1.0, z - 0.34),
				Vector3(x + 0.2, RIDGE + 1.3, z + 0.34), POT)
		return
	builder.box_between(Vector3(x - 0.48, RIDGE + 1.0, z - 0.56),
			Vector3(x + 0.48, RIDGE + 1.1, z + 0.56), StadiumView.STONE)
	for side: float in [-0.25, 0.25]:
		builder.bar(Vector3(x, RIDGE + 1.1, z + side), Vector3(x, RIDGE + 1.52, z + side), 0.12,
				POT, 5, 0.09)


## Door and windows of a house, seen from the street.
static func _front(view: StadiumView, width: float, colour: Color, mirrored: bool,
		detail: int) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var accent := view.place.accent
	var paint: Color = accent if rng.randf() < 0.4 \
			else DOOR_PAINTS[rng.randi_range(0, DOOR_PAINTS.size() - 1)]
	var door := 0.95 if mirrored else width - 0.95
	var room := (width - 1.9) * 0.5 + 0.1
	var window := width - room if mirrored else room
	var upstairs: Array[float] = [width * 0.27, width * 0.73]
	if detail < 2:
		builder.quad(Vector3(door - 0.47, 0.0, 0.03), Vector3(door + 0.47, 0.0, 0.03),
				Vector3(door + 0.47, 2.05, 0.03), Vector3(door - 0.47, 2.05, 0.03), paint)
		view.window(window, 0.95, 1.5, 1.45, false)
		for x in upstairs:
			view.window(x, 3.5, 1.0, 1.35, false)
		return
	builder.box_between(Vector3(door - 0.62, 0.0, 0.0), Vector3(door + 0.62, 2.46, 0.08),
			StadiumView.FRAME)
	builder.box_between(Vector3(door - 0.47, 0.12, 0.05), Vector3(door + 0.47, 2.0, 0.12), paint)
	view.glass(door, 2.06, 0.94, 0.3, 0.1, rng.randf() < 0.6)
	builder.box_between(Vector3(door - 0.72, 0.0, 0.0), Vector3(door + 0.72, 0.12, 0.42),
			StadiumView.STONE)
	var look := rng.randf()
	if look < 0.3:
		# A bay window under a roof of its own.
		builder.box_between(Vector3(window - 0.98, 0.0, 0.0), Vector3(window + 0.98, 2.5, 0.56),
				colour.lightened(0.08))
		builder.box_between(Vector3(window - 0.86, 0.84, 0.5),
				Vector3(window + 0.86, 2.36, 0.575), StadiumView.FRAME)
		view.glass(window, 0.92, 1.56, 1.36, 0.585, rng.randf() < 0.6)
		for side: float in [-1.0, 1.0]:
			var x := window + side * 0.99
			var near := Vector3(x, 0.92, 0.5)
			var far := Vector3(x, 0.92, 0.08)
			if side < 0.0:
				pane(view, far, near, near + Vector3.UP * 1.36, far + Vector3.UP * 1.36, false)
			else:
				pane(view, near, far, far + Vector3.UP * 1.36, near + Vector3.UP * 1.36, false)
		builder.box_between(Vector3(window - 1.08, 2.5, 0.0), Vector3(window + 1.08, 2.64, 0.68),
				tiles(view)[0].darkened(0.1))
	else:
		view.window(window, 0.95, 1.5, 1.45, true)
		builder.box_between(Vector3(window - 0.92, 0.85, 0.0), Vector3(window + 0.92, 0.94, 0.16),
				StadiumView.STONE)
	var shutters := look > 0.55
	for x in upstairs:
		view.window(x, 3.5, 1.0, 1.35, true)
		if shutters:
			for side: float in [-1.0, 1.0]:
				var from := x + side * 0.6
				var to := x + side * 0.98
				builder.quad(Vector3(minf(from, to), 3.44, 0.03), Vector3(maxf(from, to), 3.44, 0.03),
						Vector3(maxf(from, to), 4.91, 0.03), Vector3(minf(from, to), 4.91, 0.03),
						paint)
	if not mirrored:
		builder.bar(Vector3(0.1, 0.0, 0.1), Vector3(0.1, EAVES - 0.1, 0.1), 0.05,
				StadiumView.METAL, 4)


## The strip between a house and the pavement: a low wall with a gap for
## the gate, and behind it a hedge, a few shrubs or nothing but paving.
static func _front_garden(view: StadiumView, width: float, mirrored: bool, detail: int,
		last: bool) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var wall := masonry(view)
	var coping := StadiumView.STONE.lightened(0.15)
	var out := FRONT_GARDEN
	if detail < 2:
		builder.box_between(Vector3(0.0, 0.0, out - 0.2), Vector3(width, 0.6, out), wall, coping)
		return
	var door := 0.95 if mirrored else width - 0.95
	var from := 0.0 if not mirrored else door + 0.55
	var to := door - 0.55 if not mirrored else width
	builder.box_between(Vector3(from, 0.0, out - 0.2), Vector3(to, 0.6, out), wall, coping)
	var stub_from := door + 0.55 if not mirrored else 0.0
	var stub_to := width if not mirrored else door - 0.55
	builder.box_between(Vector3(stub_from, 0.0, out - 0.2), Vector3(stub_to, 0.6, out), wall,
			coping)
	builder.box_between(Vector3(-0.09, 0.0, 0.0), Vector3(0.09, 0.6, out), wall, coping)
	if last:
		builder.box_between(Vector3(width - 0.18, 0.0, 0.0), Vector3(width, 0.6, out), wall,
				coping)
	if rng.randf() < 0.45:
		var paint: Color = view.place.accent if rng.randf() < 0.5 else StadiumView.METAL
		builder.box_between(Vector3(door - 0.52, 0.1, out - 0.13), Vector3(door + 0.52, 0.86,
				out - 0.08), paint)
	var look := rng.randf()
	var leaves := view.leaf_builder
	if look < 0.4:
		leaves.mark = 0.0
		leaves.box_between(Vector3(from + 0.12, 0.0, out - 0.78), Vector3(to - 0.12,
				rng.randf_range(0.85, 1.15), out - 0.24), StadiumView.HEDGE,
				StadiumView.HEDGE.lightened(0.1))
		leaves.mark = 1.0
	elif look < 0.8:
		var colours := view.foliage()
		var shrubs := rng.randi_range(1, 2)
		for i in shrubs:
			var colour: Color = colours[rng.randi_range(0, colours.size() - 1)] \
					if rng.randf() < 0.5 else StadiumView.HEDGE.lightened(rng.randf_range(0.0, 0.15))
			var size := rng.randf_range(0.38, 0.55)
			var x := lerpf(from + 0.6, to - 0.6, (i + 0.5) / shrubs)
			leaves.mark = 0.3
			leaves.ellipsoid(Vector3(x, size * 0.8, out - 0.8), Vector3(size, size * 0.9, size), 5,
					3, colour, 0.0, PI, false)
		leaves.mark = 1.0


## A corner shop: a wide window under a striped awning, a blank board over
## it, and crates on the pavement.
static func _shop_front(view: StadiumView, width: float, shop: int) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var accent := view.place.accent
	var frame := StadiumView.FRAME
	var door := width - 0.85 if shop > 0 else 0.85
	var pane_from := 0.3 if shop > 0 else 1.6
	var pane_to := width - 1.6 if shop > 0 else width - 0.3
	var middle := (pane_from + pane_to) * 0.5
	builder.box_between(Vector3(pane_from, 0.0, 0.0), Vector3(pane_to, 0.55, 0.1),
			accent.darkened(0.3))
	builder.box_between(Vector3(pane_from, 0.55, 0.0), Vector3(pane_to, 2.6, 0.07), frame)
	view.glass(middle, 0.63, pane_to - pane_from - 0.16, 1.89, 0.08, true)
	builder.box_between(Vector3(door - 0.55, 0.0, 0.0), Vector3(door + 0.55, 2.6, 0.07), frame)
	builder.box_between(Vector3(door - 0.45, 0.1, 0.05), Vector3(door + 0.45, 2.1, 0.1),
			accent.darkened(0.3))
	view.glass(door, 0.9, 0.62, 1.1, 0.11, true)
	builder.box_between(Vector3(0.0, 2.68, 0.0), Vector3(width, 3.14, 0.14), accent)
	for x: float in [width * 0.27, width * 0.73]:
		view.window(x, 3.6, 1.0, 1.3, true)
	# The awning, striped in the ground's paint.
	var stripes := 7
	for i in stripes:
		var from := 0.1 + (width - 0.2) * i / stripes
		var to := from + (width - 0.2) / stripes
		var colour := accent if i % 2 == 0 else frame
		builder.quad(Vector3(from, 2.2, 1.5), Vector3(to, 2.2, 1.5), Vector3(to, 2.68, 0.14),
				Vector3(from, 2.68, 0.14), colour)
		builder.quad(Vector3(from, 2.68, 0.14), Vector3(to, 2.68, 0.14), Vector3(to, 2.2, 1.5),
				Vector3(from, 2.2, 1.5), colour.darkened(0.25))
	builder.box_between(Vector3(0.1, 2.06, 1.47), Vector3(width - 0.1, 2.2, 1.5), accent)
	# A window on the street round the corner.
	var side := width + 0.02 if shop > 0 else -0.02
	var a := Vector3(side, 0.63, -0.6)
	var b := Vector3(side, 0.63, -3.4)
	if shop > 0:
		pane(view, a, b, b + Vector3.UP * 1.89, a + Vector3.UP * 1.89, true)
	else:
		pane(view, b, a, a + Vector3.UP * 1.89, b + Vector3.UP * 1.89, true)
	# Crates of fruit and vegetables under the awning.
	var goods: Array[Color] = [Color(0.86, 0.3, 0.2), Color(0.93, 0.62, 0.2), Color(0.45, 0.62, 0.25),
		Color(0.9, 0.82, 0.3)]
	for i in 4:
		var x := pane_from + 0.45 + i * (pane_to - pane_from - 0.9) / 3.0
		view.prop_builder.box_between(Vector3(x - 0.32, 0.0, 0.3), Vector3(x + 0.32,
				0.5 + 0.12 * (i % 2), 0.95), StadiumView.WOOD,
				goods[(i + rng.randi_range(0, 3)) % goods.size()])


## The back of a house: a lean-to and a few windows.
static func _back(view: StadiumView, width: float, colour: Color, mirrored: bool) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var depth := HOUSE_DEPTH
	var rear := colour.darkened(0.07)
	var from := width - 2.9 if mirrored else 0.3
	var to := from + 2.6
	var out := -depth - 2.8
	builder.quad(Vector3(to, 0.0, out), Vector3(from, 0.0, out), Vector3(from, 2.5, out),
			Vector3(to, 2.5, out), rear)
	builder.quad(Vector3(from, 0.0, out), Vector3(from, 0.0, -depth), Vector3(from, 3.3, -depth),
			Vector3(from, 2.5, out), rear)
	builder.quad(Vector3(to, 0.0, -depth), Vector3(to, 0.0, out), Vector3(to, 2.5, out),
			Vector3(to, 3.3, -depth), rear)
	builder.quad(Vector3(to + 0.1, 2.46, out - 0.15), Vector3(from - 0.1, 2.46, out - 0.15),
			Vector3(from - 0.1, 3.34, -depth), Vector3(to + 0.1, 3.34, -depth),
			tiles(view)[0].darkened(0.12))
	var middle := (from + to) * 0.5
	pane(view, Vector3(middle + 0.5, 1.0, out - 0.02), Vector3(middle - 0.5, 1.0, out - 0.02),
			Vector3(middle - 0.5, 2.1, out - 0.02), Vector3(middle + 0.5, 2.1, out - 0.02),
			rng.randf() < 0.5)
	for x: float in [width * 0.27, width * 0.73]:
		pane(view, Vector3(x + 0.5, 3.6, -depth - 0.02), Vector3(x - 0.5, 3.6, -depth - 0.02),
				Vector3(x - 0.5, 4.85, -depth - 0.02), Vector3(x + 0.5, 4.85, -depth - 0.02),
				rng.randf() < 0.4)


## The walled garden behind a house, with a shed or a washing line in some.
static func _yard(view: StadiumView, width: float, yard: float, detail: int,
		last: bool) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var wall := masonry(view).darkened(0.06)
	var back := -HOUSE_DEPTH - yard
	var edges: Array[float] = [0.0]
	if last:
		edges.append(width)
	for x in edges:
		var a := Vector3(x, 0.0, back)
		var b := Vector3(x, 0.0, -HOUSE_DEPTH)
		var up := Vector3.UP * 1.5
		builder.quad(a, b, b + up, a + up, wall)
		builder.quad(b, a, a + up, b + up, wall)
	if detail == 0:
		return
	var look := rng.randf()
	if look < 0.35:
		# A shed in the corner by the alley.
		var paint: Color = view.place.accent if rng.randf() < 0.4 \
				else StadiumView.WOOD.darkened(rng.randf_range(0.0, 0.3))
		var x := 0.3 if rng.randf() < 0.5 else width - 2.1
		builder.box_between(Vector3(x, 0.0, back + 0.3), Vector3(x + 1.8, 1.9, back + 2.0), paint)
		builder.quad(Vector3(x - 0.1, 1.9, back + 2.1), Vector3(x + 1.9, 1.9, back + 2.1),
				Vector3(x + 1.9, 2.2, back + 0.2), Vector3(x - 0.1, 2.2, back + 0.2),
				StadiumView.ROOF)
	elif look < 0.6 and detail == 2:
		# Washing on a line.
		var props := view.prop_builder
		var z := back + yard * 0.45
		props.bar(Vector3(0.6, 0.0, z), Vector3(0.6, 1.9, z), 0.04, StadiumView.METAL, 4)
		props.bar(Vector3(width - 0.6, 0.0, z), Vector3(width - 0.6, 1.9, z), 0.04,
				StadiumView.METAL, 4)
		var pieces := rng.randi_range(2, 4)
		for i in pieces:
			var x := 1.0 + (width - 2.0) * (i + rng.randf_range(0.1, 0.5)) / pieces
			var size := Vector2(rng.randf_range(0.45, 0.8), rng.randf_range(0.6, 1.0))
			var colour: Color = WASHING[rng.randi_range(0, WASHING.size() - 1)]
			var a := Vector3(x, 1.86 - size.y, z)
			var b := Vector3(x + size.x, 1.86 - size.y, z)
			props.quad(a, b, b + Vector3.UP * size.y, a + Vector3.UP * size.y, colour)
			props.quad(b, a, a + Vector3.UP * size.y, b + Vector3.UP * size.y, colour)
