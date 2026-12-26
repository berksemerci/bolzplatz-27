# SPDX-License-Identifier: GPL-2.0-or-later
class_name MarketScenery
extends GroundScenery
## A market square: setts from the cage to the houses that stand around it
## wall to wall, market stalls under striped awnings behind the far fence and
## at both ends, crates, a fountain and lanterns. No street comes near.

const SETTS := Color(0.62, 0.59, 0.54)
const STONE := Color(0.74, 0.72, 0.67)
const WATER := Color(0.3, 0.5, 0.56)
const AWNING_PAINT: Array[Color] = [
	Color(0.74, 0.25, 0.2), Color(0.25, 0.45, 0.6), Color(0.3, 0.5, 0.33),
	Color(0.85, 0.66, 0.25), Color(0.5, 0.34, 0.5)]
## What lies on the stalls: apples, oranges, greens, lemons, plums, bread.
const GOODS: Array[Color] = [
	Color(0.75, 0.2, 0.16), Color(0.92, 0.55, 0.15), Color(0.35, 0.58, 0.25),
	Color(0.93, 0.82, 0.3), Color(0.45, 0.25, 0.5), Color(0.8, 0.62, 0.38)]
## How far the square reaches beyond the island on every side.
const SQUARE := 14.0

## The end the fountain is nearer to: -1 the left, 1 the right. The landmark
## stands at the other one.
var _side := 1.0


func build(view: StadiumView) -> void:
	_side = 1.0 if view.rng.randf() < 0.5 else -1.0
	view.streets = [false, false, false, false]
	view.island_floor = StadiumView.Floor.SETTS
	view.island_colour = SETTS
	view.outside_floor = StadiumView.Floor.SETTS
	view.outside_colour = SETTS.darkened(0.07)
	# Flagstones along the houses on the far side and around the cage.
	view.add_patch(Vector2(0.0, view.far - SQUARE + 1.6), Vector2(view.east + SQUARE, 1.6),
			StadiumView.Floor.SLABS, STONE)
	_build_houses(view)
	_build_stalls(view)
	_build_fountain(view, Vector3(_side * 9.0, 0.0, view.far - 6.6))
	_build_lamps_and_benches(view)
	_build_trees_and_vans(view)
	Landmarks.build(view, Vector3(-_side * (view.east + 6.5), 0.0, view.far - 6.0), 9.0)


func _build_houses(view: StadiumView) -> void:
	var far_front := view.far - SQUARE
	var near_front := view.near + SQUARE
	var end_front := view.east + SQUARE
	var reach := end_front + 13.0
	view.row(Vector3(-reach, 0.0, far_front), 0.0, reach * 2.0, 3, 5, true)
	view.row(Vector3(end_front, 0.0, far_front), -PI * 0.5, near_front - far_front, 3, 4, true)
	view.row(Vector3(-end_front, 0.0, near_front), PI * 0.5, near_front - far_front, 3, 4, true)
	view.row(Vector3(reach, 0.0, near_front), PI, reach * 2.0, 3, 5, false)
	# The town behind them.
	view.row(Vector3(-130.0, 0.0, far_front - 30.0), 0.0, 260.0, 4, 6, false)
	view.row(Vector3(end_front + 34.0, 0.0, -70.0), -PI * 0.5, 130.0, 4, 6, false)
	view.row(Vector3(-end_front - 34.0, 0.0, 60.0), PI * 0.5, 130.0, 4, 6, false)
	view.row(Vector3(130.0, 0.0, near_front + 34.0), PI, 260.0, 4, 6, false)


func _build_stalls(view: StadiumView) -> void:
	var rng := view.rng
	var paints: Array = [view.place.accent]
	paints.append_array(AWNING_PAINT)
	# A row behind the far fence, its counters towards the pitch.
	var count := 0
	for i in 11:
		var x := -27.5 + i * 5.5
		if rng.randf() < 0.22:
			if rng.randf() < 0.6:
				YardScenery.crates(view, Vector3(x, 0.0, view.far + 2.6), rng.randf_range(-0.3, 0.3),
						rng.randi_range(2, 3))
			continue
		stall(view, Vector3(x + rng.randf_range(-0.3, 0.3), 0.0, view.far + 2.9),
				rng.randf_range(-0.05, 0.05), paints[count % paints.size()])
		count += 1
	# A second row across the square, and stalls that look at both ends.
	for i in 9:
		var x := -33.0 + i * 8.2 + rng.randf_range(-0.8, 0.8)
		if absf(x - _side * 9.0) < 6.5 or absf(x + _side * (view.east + 6.5)) < 8.0:
			continue
		stall(view, Vector3(x, 0.0, view.far - 5.2), rng.randf_range(-0.08, 0.08),
				paints[(count * 2 + 1) % paints.size()])
		count += 1
	for end: float in [-1.0, 1.0]:
		for i in 4:
			if rng.randf() < 0.2:
				continue
			stall(view, Vector3(end * (view.east + 3.6), 0.0, -9.0 + i * 5.6),
					-end * PI * 0.5 + rng.randf_range(-0.06, 0.06), paints[count % paints.size()])
			count += 1
		YardScenery.crates(view, Vector3(end * (view.east + 1.6), 0.0, 12.4), 0.3, 3)
		_barrow(view, Vector3(end * (view.east - 3.6), 0.0, -16.0 - end * 1.5), end * 0.6)


## A market stall, its counter towards positive z unless it is turned: four
## posts, a table with goods and a striped awning in `paint`.
static func stall(view: StadiumView, at: Vector3, turn: float, paint: Color) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	var saved := builder.transform
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	for x: float in [-1.4, 1.4]:
		builder.bar(Vector3(x, 0.0, 0.75), Vector3(x, 2.1, 0.75), 0.04, StadiumView.WOOD, 4)
		builder.bar(Vector3(x, 0.0, -0.75), Vector3(x, 2.5, -0.75), 0.04, StadiumView.WOOD, 4)
	builder.box(Vector3(0.0, 0.86, 0.1), Vector3(2.8, 0.08, 1.4), StadiumView.WOOD)
	builder.box(Vector3(0.0, 0.46, 0.79), Vector3(2.8, 0.76, 0.03), paint.darkened(0.15))
	for i in 4:
		var goods: Color = GOODS[rng.randi_range(0, GOODS.size() - 1)]
		builder.box(Vector3(-1.02 + i * 0.68, 1.0, 0.25), Vector3(0.56, 0.2, 0.62),
				StadiumView.WOOD.darkened(0.2), goods)
		if rng.randf() < 0.5:
			builder.box(Vector3(-1.02 + i * 0.68, 1.02, -0.35), Vector3(0.56, 0.24, 0.42),
					StadiumView.WOOD.darkened(0.2), GOODS[rng.randi_range(0, GOODS.size() - 1)])
	var stripes := 6
	var width := 3.3
	for i in stripes:
		var from := -width * 0.5 + width * i / stripes
		var to := from + width / stripes
		var colour: Color = paint if i % 2 == 0 else StadiumView.FRAME
		builder.quad(Vector3(from, 2.02, 1.4), Vector3(to, 2.02, 1.4), Vector3(to, 2.56, -0.95),
				Vector3(from, 2.56, -0.95), colour)
		builder.quad(Vector3(from, 2.56, -0.95), Vector3(to, 2.56, -0.95), Vector3(to, 2.02, 1.4),
				Vector3(from, 2.02, 1.4), colour.darkened(0.3))
	builder.box(Vector3(0.0, 1.94, 1.4), Vector3(width, 0.18, 0.03), paint)
	# A lamp under the awning.
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(Vector3(0.0, 2.05, 0.3), Vector3(0.22, 0.12, 0.22), Color.WHITE)
	builder.mark = 1.0
	view.pool(builder.transform * Vector3(0.0, 0.0, 1.2), 5.0)
	builder.transform = saved


## A hand barrow with a load.
func _barrow(view: StadiumView, at: Vector3, turn: float) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	builder.box(Vector3(0.0, 0.62, 0.0), Vector3(1.7, 0.08, 0.95), StadiumView.WOOD)
	builder.box(Vector3(0.0, 0.84, 0.0), Vector3(1.4, 0.36, 0.7), StadiumView.WOOD.darkened(0.2),
			GOODS[view.rng.randi_range(0, GOODS.size() - 1)])
	for z: float in [-0.5, 0.5]:
		builder.bar(Vector3(-0.2, 0.42, z), Vector3(-0.2, 0.42, z + signf(z) * 0.07), 0.42,
				StadiumView.METAL, 10)
		builder.bar(Vector3(0.8, 0.62, z * 0.8), Vector3(1.75, 0.8, z * 0.8), 0.025,
				StadiumView.WOOD, 4)
	builder.bar(Vector3(0.75, 0.0, 0.0), Vector3(0.75, 0.6, 0.0), 0.03, StadiumView.WOOD, 4)
	builder.transform = Transform3D.IDENTITY


## A round basin of stone with a bowl on a column in its middle.
func _build_fountain(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis.IDENTITY, at)
	var basin: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(0.0, 2.7, 2.7, STONE.darkened(0.08)),
		MeshBuilder.Ring.new(0.16, 2.7, 2.7, STONE),
		MeshBuilder.Ring.new(0.16, 2.5, 2.5, STONE),
		MeshBuilder.Ring.new(0.62, 2.5, 2.5, STONE.lightened(0.06)),
		MeshBuilder.Ring.new(0.62, 2.2, 2.2, STONE.darkened(0.15)),
		MeshBuilder.Ring.new(0.48, 2.2, 2.2, WATER)]
	builder.loft(basin, 12, false)
	var column: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(0.48, 0.42, 0.42, STONE),
		MeshBuilder.Ring.new(1.55, 0.26, 0.26, STONE),
		MeshBuilder.Ring.new(1.75, 1.0, 1.0, STONE.lightened(0.05)),
		MeshBuilder.Ring.new(1.9, 1.05, 1.05, STONE.lightened(0.05)),
		MeshBuilder.Ring.new(1.9, 0.9, 0.9, STONE.darkened(0.15)),
		MeshBuilder.Ring.new(1.82, 0.9, 0.9, WATER)]
	builder.loft(column, 10, false)
	builder.bar(Vector3(0.0, 1.82, 0.0), Vector3(0.0, 2.5, 0.0), 0.12, STONE, 6, 0.05)
	builder.transform = Transform3D.IDENTITY
	for i in 4:
		var angle := TAU * i / 4.0 + PI * 0.25
		var foot := at + Vector3(cos(angle), 0.0, sin(angle)) * 4.3
		if view.place.benches > 0.2 + i * 0.2:
			view.bench(foot, atan2(-cos(angle), -sin(angle)))


func _build_lamps_and_benches(view: StadiumView) -> void:
	var far_front := view.far - SQUARE
	var end_front := view.east + SQUARE
	for x: float in [-36.0, -18.0, 0.0, 18.0, 36.0]:
		if view.place.landmark == GroundData.Landmark.NONE or x * _side > -30.0:
			TerracesScenery.lantern(view, Vector3(x, 0.0, far_front + 3.6))
	for end: float in [-1.0, 1.0]:
		for z: float in [-17.0, -3.0, 11.0, 25.0]:
			TerracesScenery.lantern(view, Vector3(end * (end_front - 3.0), 0.0, z))
		view.globe_lamp(Vector3(end * (view.east - 0.9), 0.0, view.far + 0.9))
		view.globe_lamp(Vector3(end * (view.east - 0.9), 0.0, 4.0))
	var z := -view.cage.y - 2.1
	var seats: Array[float] = [-20.0, 9.5, -9.5, 20.0, 0.0, 14.8, -14.8]
	for x: float in view.some(view.place.benches * 0.6, seats):
		view.bench(Vector3(x, 0.0, z))


## A few trees in the corners of the square, and the vans of the market
## people where the camera does not look.
func _build_trees_and_vans(view: StadiumView) -> void:
	var rng := view.rng
	var far_front := view.far - SQUARE
	var end_front := view.east + SQUARE
	var sites: Array[Vector3] = [
		Vector3(end_front - 5.0, 0.0, far_front + 6.0), Vector3(-end_front + 5.0, 0.0, 29.0),
		Vector3(-end_front + 5.0, 0.0, far_front + 6.0), Vector3(end_front - 5.0, 0.0, 29.0),
		Vector3(end_front - 5.0, 0.0, 6.0), Vector3(-end_front + 5.0, 0.0, 6.0),
		Vector3(_side * 20.0, 0.0, far_front + 5.0), Vector3(-_side * 3.0, 0.0, far_front + 5.0),
		Vector3(end_front - 5.0, 0.0, 18.0), Vector3(-end_front + 5.0, 0.0, 18.0)]
	for site: Vector3 in view.some(view.place.trees, sites):
		if site.distance_to(Vector3(-_side * (view.east + 6.5), 0.0, view.far - 6.0)) < 9.0 \
				and view.place.landmark != GroundData.Landmark.NONE:
			continue
		view.prop_builder.bar(site, site + Vector3.UP * 0.5, 0.9, STONE, 8)
		view.tree(site + Vector3.UP * 0.3, rng.randf_range(4.2, 5.4))
	var z := view.near + 10.6
	var spots: Array[Array] = [
		[Vector3(-30.0, 0.0, z), 0.0, "van"], [Vector3(34.0, 0.0, z), PI, "van"],
		[Vector3(-41.0, 0.0, 12.0), PI * 0.5, "car"], [Vector3(-12.0, 0.0, z), 0.0, "van"],
		[Vector3(41.0, 0.0, 16.0), PI * 0.5, "van"], [Vector3(16.0, 0.0, z), PI, "lorry"],
		[Vector3(0.0, 0.0, z + 0.4), 0.0, "car"], [Vector3(-41.0, 0.0, 22.0), PI * 0.5, "van"],
	]
	YardScenery.park(view, spots)
