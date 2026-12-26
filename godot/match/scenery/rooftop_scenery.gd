# SPDX-License-Identifier: GPL-2.0-or-later
class_name RooftopScenery
extends GroundScenery
## On the roof of a large building: the cage stands on roofing felt inside a
## low parapet, among ventilators, pipes, tanks, aerials and the hut over the
## stairs. The streets lie far below. Across them stand lower houses one
## looks down on, and behind those towers that rise above this roof.

## How far below the roof the streets lie.
const DROP := 42.0
const FELT := Color(0.4, 0.41, 0.43)
const SLABS := Color(0.66, 0.65, 0.62)
const CONCRETE := Color(0.7, 0.69, 0.66)
const DUCT := Color(0.74, 0.76, 0.77)
const PARAPET := 1.05
const STOREY := 3.2

## The end the hut over the stairs stands at: -1 the left, 1 the right. The
## tanks stand at the other one.
var _side := 1.0


func build(view: StadiumView) -> void:
	_side = 1.0 if view.rng.randf() < 0.5 else -1.0
	view.ground_drop = DROP
	view.island_floor = StadiumView.Floor.FELT
	view.island_colour = FELT
	# Slabs to walk on around the cage.
	var half := 1.5
	for way: float in [-1.0, 1.0]:
		view.add_patch(Vector2(0.0, way * (view.cage.y + half)),
				Vector2(view.cage.x + half * 2.0, half), StadiumView.Floor.SLABS, SLABS)
		view.add_patch(Vector2(way * (view.cage.x + half), 0.0), Vector2(half, view.cage.y),
				StadiumView.Floor.SLABS, SLABS)
	_build_building(view)
	_build_roof_things(view)
	_build_lamps_and_benches(view)
	_build_town(view)
	_build_street(view)


## The building under the roof, with its windows, and the parapet around the
## roof.
func _build_building(view: StadiumView) -> void:
	var builder := view.house_builder
	var colours := view.plaster()
	var colour: Color = colours[view.rng.randi_range(0, colours.size() - 1)]
	var east := view.east
	builder.box_between(Vector3(-east, -DROP, view.far), Vector3(east, -0.06, view.near), colour)
	var storeys := floori((DROP - 2.0) / STOREY)
	# Each face: where it starts, which way it looks and how long it is.
	var faces: Array[Array] = [
		[Vector3(-east, 0.0, view.near), 0.0, east * 2.0],
		[Vector3(east, 0.0, view.far), PI, east * 2.0],
		[Vector3(east, 0.0, view.near), PI * 0.5, view.near - view.far],
		[Vector3(-east, 0.0, view.far), -PI * 0.5, view.near - view.far]]
	for face: Array in faces:
		builder.transform = Transform3D(Basis(Vector3.UP, face[1]), face[0])
		var length: float = face[2]
		var bays := floori(length / 3.4)
		for storey in storeys:
			var sill := -DROP + 1.4 + storey * STOREY
			for bay in bays:
				view.window((bay + 0.5) * length / bays, sill, 1.5, 1.6, false)
		for band in storeys + 1:
			var y := -DROP + 0.7 + band * STOREY
			builder.box_between(Vector3(0.0, y, 0.0), Vector3(length, y + 0.3, 0.05),
					colour.lightened(0.1))
	builder.transform = Transform3D.IDENTITY
	var coping := CONCRETE.lightened(0.1)
	builder.box_between(Vector3(-east, -0.06, view.far), Vector3(east, PARAPET, view.far + 0.35),
			CONCRETE, coping)
	builder.box_between(Vector3(-east, -0.06, view.near - 0.35), Vector3(east, PARAPET, view.near),
			CONCRETE, coping)
	for end: float in [-1.0, 1.0]:
		builder.box_between(Vector3(end * east, -0.06, view.far + 0.35),
				Vector3(end * (east - 0.35), PARAPET, view.near - 0.35), CONCRETE, coping)


func _build_roof_things(view: StadiumView) -> void:
	var rng := view.rng
	var z := view.far + 2.4
	# Ventilators behind the far fence, and a duct along the parapet.
	var slots: Array[float] = [-27.0, -21.5, -15.5, -9.5, 9.5, 15.5, 21.5, 27.0]
	var number := 0
	for x: float in YardScenery.shuffled(view, slots):
		number += 1
		if number > 5:
			break
		if number % 2 == 0:
			_ventilator(view, Vector3(x, 0.0, z + rng.randf_range(-0.2, 0.3)))
		else:
			_cowl(view, Vector3(x, 0.0, z + rng.randf_range(-0.2, 0.3)))
	var duct := view.far + 0.85
	view.prop_builder.bar(Vector3(-view.east + 2.0, 0.42, duct), Vector3(_side * 12.0, 0.42, duct),
			0.16, DUCT, 6)
	view.prop_builder.bar(Vector3(_side * 12.0, 0.42, duct), Vector3(_side * 12.0, 0.0, duct), 0.16,
			DUCT, 6)
	for x: float in [-24.0, -16.0, -8.0, 0.0, 8.0]:
		view.prop_builder.box(Vector3(x, 0.13, duct), Vector3(0.12, 0.26, 0.5), StadiumView.METAL)
	_build_stair_hut(view, Vector3(_side * (view.east - 3.2), 0.0, -2.0))
	for i in 2:
		_tank(view, Vector3(-_side * (view.east - 3.0), 0.0, -7.0 + i * 4.4))
	for end: float in [-1.0, 1.0]:
		_aerial(view, Vector3(end * (view.east - 1.4), 0.0, view.far + 1.6),
				rng.randf_range(5.0, 7.5))
		# Lights in the roof over the stairwells.
		var light := Vector3(end * (view.east - 3.4), 0.0, 9.0)
		view.prop_builder.box(light + Vector3.UP * 0.2, Vector3(2.4, 0.4, 1.6), CONCRETE)
		view.prop_builder.mark = rng.randf_range(StadiumView.LIT_GLASS_FIRST, 0.45)
		view.prop_builder.box(light + Vector3.UP * 0.45, Vector3(2.1, 0.12, 1.3),
				StadiumView.GLASS.lightened(0.3))
		view.prop_builder.mark = 1.0
	# Trees in tubs, if the ground has any.
	var tubs: Array[Vector3] = [
		Vector3(-4.0, 0.0, z + 0.4), Vector3(4.0, 0.0, z + 0.4),
		Vector3(_side * (view.east - 3.2), 0.0, -9.5), Vector3(-_side * (view.east - 3.2), 0.0, 3.5),
		Vector3(-12.5, 0.0, z + 0.4), Vector3(12.5, 0.0, z + 0.4),
		Vector3(_side * (view.east - 3.2), 0.0, 4.5), Vector3(-_side * (view.east - 3.2), 0.0, -12.5)]
	for tub: Vector3 in view.some(view.place.trees, tubs):
		view.prop_builder.box(tub + Vector3.UP * 0.35, Vector3(1.3, 0.7, 1.3), StadiumView.WOOD,
				StadiumView.EARTH)
		view.tree(tub + Vector3.UP * 0.6, rng.randf_range(2.6, 3.4))


## A box with a fan under a grille on top.
func _ventilator(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	builder.box(at + Vector3.UP * 0.6, Vector3(1.9, 1.2, 1.3), DUCT, DUCT.darkened(0.1))
	builder.box(at + Vector3(0.0, 0.62, 0.66), Vector3(1.5, 0.8, 0.03), StadiumView.METAL)
	builder.bar(at + Vector3.UP * 1.2, at + Vector3.UP * 1.26, 0.5, StadiumView.METAL, 10)
	builder.box(at + Vector3.UP * 0.05, Vector3(2.1, 0.1, 1.5), CONCRETE)


## A pipe out of the roof with a cowl that turns in the wind.
func _cowl(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	builder.bar(at, at + Vector3.UP * 1.1, 0.26, DUCT, 8)
	builder.ellipsoid(at + Vector3.UP * 1.35, Vector3(0.42, 0.34, 0.42), 8, 4, DUCT.lightened(0.08))
	builder.box(at + Vector3.UP * 0.05, Vector3(0.9, 0.1, 0.9), CONCRETE)


## The hut over the stairs, its door towards the cage.
func _build_stair_hut(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, -_side * PI * 0.5), at)
	builder.box_between(Vector3(-2.2, 0.0, -1.6), Vector3(2.2, 2.6, 1.6), CONCRETE)
	builder.box_between(Vector3(-2.4, 2.6, -1.8), Vector3(2.4, 2.78, 1.9), FELT.lightened(0.1))
	builder.box_between(Vector3(-0.6, 0.0, 1.6), Vector3(0.5, 2.1, 1.64), view.place.accent)
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(Vector3(0.0, 2.3, 1.68), Vector3(0.5, 0.14, 0.12), Color.WHITE)
	builder.mark = 1.0
	view.pool(builder.transform * Vector3(0.0, 0.0, 2.6), 6.0)
	builder.transform = Transform3D.IDENTITY


## A water tank on a frame.
func _tank(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.9, 0.9]:
			builder.bar(at + Vector3(x, 0.0, z), at + Vector3(x, 1.0, z), 0.06, StadiumView.METAL, 4)
	builder.box(at + Vector3.UP * 1.0, Vector3(2.3, 0.1, 2.3), StadiumView.METAL)
	builder.bar(at + Vector3.UP * 1.05, at + Vector3.UP * 3.0, 1.2, view.place.accent.darkened(0.2),
			10)
	builder.bar(at + Vector3.UP * 3.0, at + Vector3.UP * 3.3, 1.22, StadiumView.METAL, 10, 0.2)


## An aerial without anything written on it.
func _aerial(view: StadiumView, at: Vector3, height: float) -> void:
	var builder := view.prop_builder
	builder.bar(at, at + Vector3.UP * height, 0.05, StadiumView.METAL, 4, 0.03)
	for i in 3:
		var y := height - 0.4 - i * 0.6
		builder.bar(at + Vector3(-0.7 + i * 0.15, y, 0.0), at + Vector3(0.7 - i * 0.15, y, 0.0), 0.02,
				StadiumView.METAL, 3)
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(at + Vector3.UP * (height + 0.08), Vector3(0.14, 0.14, 0.14), Color(1.0, 0.3, 0.25))
	builder.mark = 1.0


func _build_lamps_and_benches(view: StadiumView) -> void:
	for x: float in [-24.5, -6.5, 6.5, 24.5]:
		view.globe_lamp(Vector3(x, 0.0, view.far + 1.5))
	for end: float in [-1.0, 1.0]:
		view.globe_lamp(Vector3(end * (view.east - 1.2), 0.0, 12.5))
	var z := -view.cage.y - 2.1
	var seats: Array[float] = [-20.0, 9.5, -9.5, 20.0, 0.0, 14.8, -14.8]
	for x: float in view.some(view.place.benches, seats):
		view.bench(Vector3(x, 0.0, z))


## The town around: lower houses across the streets, towers behind them, and
## the roof the landmark stands on.
func _build_town(view: StadiumView) -> void:
	var back := StadiumView.STREET_WIDTH + StadiumView.PAVEMENT_WIDTH
	var far_front := view.far - back
	var near_front := view.near + back
	var side_front := view.east + back
	var inner := view.east - StadiumView.PAVEMENT_WIDTH
	var low := -DROP
	# Across the far street: a house with a flat roof for the landmark, and
	# rows on both sides of it.
	var width := 20.0
	var from := -_side * 10.0 - width * 0.5
	var storeys := 10
	var colours := view.plaster()
	view.house_builder.transform = Transform3D(Basis.IDENTITY, Vector3(from, low, far_front))
	view.house(width, 15.0, storeys, colours[view.rng.randi_range(0, colours.size() - 1)], false)
	view.house_builder.transform = Transform3D.IDENTITY
	var top := low + StadiumView.GROUND_FLOOR + (storeys - 1) * StadiumView.STOREY + 0.95
	Landmarks.build(view, Vector3(from + width * 0.5, top, far_front - 7.5), 13.0)
	view.row(Vector3(-inner, low, far_front), 0.0, from + inner, 7, 11, false)
	view.row(Vector3(from + width, low, far_front), 0.0, inner - from - width, 7, 11, false)
	view.row(Vector3(side_front, low, far_front), 0.0, 56.0, 8, 13, false)
	view.row(Vector3(-side_front - 56.0, low, far_front), 0.0, 56.0, 8, 13, false)
	var gap := StadiumView.PAVEMENT_WIDTH * 2.0 + StadiumView.STREET_WIDTH
	var far_end := far_front + gap
	var length := near_front - gap - far_end
	view.row(Vector3(side_front, low, far_end), -PI * 0.5, length, 8, 13, false)
	view.row(Vector3(-side_front, low, far_end + length), PI * 0.5, length, 8, 13, false)
	view.row(Vector3(side_front + 56.0, low, near_front), PI, (side_front + 56.0) * 2.0, 8, 12,
			false)
	# Towers behind them rise above this roof.
	view.row(Vector3(-130.0, low, far_front - 34.0), 0.0, 260.0, 13, 19, false)
	view.row(Vector3(side_front + 34.0, low, -70.0), -PI * 0.5, 130.0, 12, 18, false)
	view.row(Vector3(-side_front - 34.0, low, 60.0), PI * 0.5, 130.0, 12, 18, false)


## What is down in the streets: trees and parked cars.
func _build_street(view: StadiumView) -> void:
	var rng := view.rng
	var paint := StadiumView.CAR_PAINT
	var kerb := view.far - 1.15
	var across := view.far - StadiumView.STREET_WIDTH + 1.15
	var spots: Array[Vector4] = [
		Vector4(-23.0, kerb, 0.0, 0.0), Vector4(11.0, kerb, 0.0, 0.0),
		Vector4(-15.0, across, PI, 0.0), Vector4(19.5, across, PI, 0.0),
		Vector4(view.east + 1.15, -3.0, PI * 0.5, 0.0), Vector4(-8.5, kerb, 0.0, 0.0),
		Vector4(-view.east - 1.15, 2.0, PI * 0.5, 0.0), Vector4(3.0, across, PI, 0.0),
		Vector4(26.5, kerb, 0.0, 0.0), Vector4(-30.0, across, PI, 0.0)]
	var number := 0
	for spot: Vector4 in view.some(view.place.cars, spots):
		view.prop_builder.transform = Transform3D(Basis(Vector3.UP, spot.z),
				Vector3(spot.x, -DROP, spot.y))
		view.car(paint[(number * 5 + 1) % paint.size()])
		number += 1
	view.prop_builder.transform = Transform3D.IDENTITY
	var beyond := StadiumView.STREET_WIDTH + 0.9
	var sites: Array[Vector3] = []
	for x: float in [-52.0, -36.0, -20.0, -4.0, 12.0, 28.0, 44.0]:
		sites.append(Vector3(x, -DROP, view.far - beyond))
	for end: float in [-1.0, 1.0]:
		for z: float in [-12.0, 0.0, 12.0]:
			sites.append(Vector3(end * (view.east + beyond), -DROP, z))
	for site: Vector3 in view.some(view.place.trees + 0.3, sites):
		view.tree(site, rng.randf_range(4.6, 5.8))
