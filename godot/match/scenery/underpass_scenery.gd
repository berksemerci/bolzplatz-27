# SPDX-License-Identifier: GPL-2.0-or-later
class_name UnderpassScenery
extends GroundScenery
## Beside a road bridge: the road crosses on a deck high above the street
## past the far side of the cage, on two rows of massive pillars. Under it
## are parked cars, lamps and a long wall; pillars and walls carry large
## blocks of paint. Walled yards lie beyond the ends, and blocks of flats
## stand behind everything.

## From one pillar to the next along the road.
const SPAN := 12.0
## How high the deck is above the street, and how thick.
const CLEARANCE := 7.2
const DECK := 1.1
## How far the bridge runs to either side.
const REACH := 330.0
const CONCRETE := Color(0.64, 0.64, 0.62)
const TARMAC := Color(0.3, 0.31, 0.34)
const ZINC := Color(0.66, 0.69, 0.71)
## What walls and pillars are painted in, besides the ground's own paint.
const PAINTS: Array[Color] = [
	Color(0.88, 0.3, 0.5), Color(0.18, 0.62, 0.74), Color(0.93, 0.55, 0.15),
	Color(0.92, 0.92, 0.88), Color(0.3, 0.34, 0.72), Color(0.94, 0.8, 0.2)]

## Where the two rows of pillars stand.
var _near_row := 0.0
var _far_row := 0.0
var _painted := 0


func build(view: StadiumView) -> void:
	_near_row = view.far + 0.9
	_far_row = view.far - StadiumView.STREET_WIDTH - 2.6
	view.island_floor = StadiumView.Floor.SLABS
	view.island_colour = Color(0.6, 0.6, 0.58)
	view.outside_floor = StadiumView.Floor.HARD
	view.outside_colour = Color(0.5, 0.5, 0.49)
	view.shelter = AABB(Vector3(-REACH, 0.0, _far_row), Vector3(REACH * 2.0, CLEARANCE + 0.05,
			_near_row - _far_row))
	_build_bridge(view)
	_build_far_wall(view)
	_build_strip(view)
	_build_ends(view)
	_build_blocks(view)
	_build_cars(view)
	_build_trees(view)


## The deck with its parapets, lamps and lane markings, and the pillars
## under it.
func _build_bridge(view: StadiumView) -> void:
	var builder := view.prop_builder
	var front := _near_row + 1.5
	var back := _far_row - 1.5
	var middle := (front + back) * 0.5
	var top := CLEARANCE + DECK
	builder.box_between(Vector3(-REACH, CLEARANCE, back), Vector3(REACH, top, front), CONCRETE,
			TARMAC)
	for z: float in [front - 0.2, back + 0.2]:
		builder.box(Vector3(0.0, top + 0.5, z), Vector3(REACH * 2.0, 1.0, 0.4),
				CONCRETE.lightened(0.1))
		builder.box(Vector3(0.0, top + 1.05, z), Vector3(REACH * 2.0, 0.1, 0.14), ZINC)
	builder.box(Vector3(0.0, top + 0.15, middle), Vector3(REACH * 2.0, 0.3, 0.8),
			CONCRETE.darkened(0.08))
	# Long blocks of paint on the side that looks at the cage.
	var x := -58.0
	while x < 50.0:
		var length := view.rng.randf_range(7.0, 15.0)
		builder.box(Vector3(x + length * 0.5, top + 0.45, front + 0.02),
				Vector3(length, 0.9, 0.04), _paint(view))
		x += length + view.rng.randf_range(4.0, 12.0)
	# Broken lines down both carriageways.
	var lane := (front - back - 1.6) * 0.25
	for z: float in [middle - 0.4 - lane, middle + 0.4 + lane]:
		for i in range(-15, 16):
			builder.quad(Vector3(i * 9.0 - 1.5, top + 0.02, z + 0.07),
					Vector3(i * 9.0 + 1.5, top + 0.02, z + 0.07),
					Vector3(i * 9.0 + 1.5, top + 0.02, z - 0.07),
					Vector3(i * 9.0 - 1.5, top + 0.02, z - 0.07), Color(0.85, 0.85, 0.82))
	# Lamps on the strip between the carriageways.
	view.pool_builder.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, top + 0.04, 0.0))
	for i in range(-5, 6):
		var foot := Vector3(i * 24.0 + 6.0, top + 0.3, middle)
		var head := foot + Vector3.UP * 7.0
		builder.bar(foot, head, 0.1, StadiumView.METAL, 6, 0.07)
		builder.bar(head + Vector3(0.0, 0.0, -2.5), head + Vector3(0.0, 0.0, 2.5), 0.06,
				StadiumView.METAL, 5)
		for side: float in [-1.0, 1.0]:
			builder.mark = StadiumView.LAMP_GLASS
			builder.box(head + Vector3(0.0, -0.08, side * 2.3), Vector3(0.34, 0.12, 0.8),
					Color.WHITE)
			builder.mark = 1.0
			view.pool(Vector3(foot.x, 0.0, middle + side * 2.6), 9.0)
	view.pool_builder.transform = Transform3D.IDENTITY

	for i in range(-17, 17):
		var at := (i + 0.5) * SPAN
		var close := absf(at) < 60.0
		_pier(view, Vector3(at, 0.0, _near_row), close, true)
		_pier(view, Vector3(at, 0.0, _far_row), close, false)
		if close:
			builder.box_between(Vector3(at - 0.8, CLEARANCE - 1.4, back + 0.3),
					Vector3(at + 0.8, CLEARANCE, front - 0.3), CONCRETE.darkened(0.05))


## One pillar of the bridge. A `close` one has a foot, a head and paint; one
## in the row at the cage also has a lamp that looks at it.
func _pier(view: StadiumView, foot: Vector3, close: bool, lamp: bool) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	var shade := CONCRETE.darkened(rng.randf_range(0.0, 0.08))
	builder.box_between(foot + Vector3(-1.0, 0.0, -0.8), foot + Vector3(1.0, CLEARANCE, 0.8), shade)
	if not close:
		return
	builder.box_between(foot + Vector3(-1.15, 0.0, -0.95), foot + Vector3(1.15, 0.4, 0.95),
			shade.darkened(0.2))
	builder.box_between(foot + Vector3(-1.3, CLEARANCE - 2.0, -1.1),
			foot + Vector3(1.3, CLEARANCE - 1.4, 1.1), shade.lightened(0.06))
	if lamp or rng.randf() < 0.6:
		var style := rng.randf()
		var tall := rng.randf_range(2.0, 3.5)
		var colour := _paint(view)
		if style < 0.3:
			# Two colours, one above the other.
			tall = rng.randf_range(1.3, 2.1)
			var above := tall + rng.randf_range(0.8, 1.5)
			builder.box_between(foot + Vector3(-1.02, tall, -0.82),
					foot + Vector3(1.02, above, 0.82), _paint(view))
		elif style < 0.5:
			# A stripe above the block.
			builder.box_between(foot + Vector3(-1.02, tall + 0.35, -0.82),
					foot + Vector3(1.02, tall + 0.65, 0.82), colour)
		builder.box_between(foot + Vector3(-1.02, 0.4, -0.82), foot + Vector3(1.02, tall, 0.82),
				colour)
	if lamp:
		builder.box(foot + Vector3(0.0, 4.62, 0.92), Vector3(0.7, 0.16, 0.26), StadiumView.METAL)
		builder.mark = StadiumView.LAMP_GLASS
		builder.box(foot + Vector3(0.0, 4.5, 0.92), Vector3(0.56, 0.1, 0.18), Color.WHITE)
		builder.mark = 1.0
		view.pool(foot + Vector3(0.0, 0.0, 2.6), 8.0)
		_wash(view, foot + Vector3(0.0, 2.5, 0.85), Vector2(3.0, 5.0))


## The wall that closes the bridge on its far side, from pillar to pillar,
## open only where the streets at the ends pass through.
func _build_far_wall(view: StadiumView) -> void:
	for i in range(-9, 8):
		var from := (i + 0.5) * SPAN
		var middle := from + SPAN * 0.5
		if absf(absf(middle) - (view.east + StadiumView.STREET_WIDTH * 0.5)) < SPAN * 0.5:
			continue
		var corner := Vector3(from + 1.0, 0.0, _far_row + 0.2)
		if absf(middle) < 60.0 and view.rng.randf() < 0.25:
			_shutters(view, corner, 0.0, SPAN - 2.0, 4.3)
		else:
			_wall(view, corner, 0.0, SPAN - 2.0, 4.3, absf(middle) < 66.0)


## What stands on the island behind the far fence and at its ends.
func _build_strip(view: StadiumView) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	var paint := view.place.accent
	var strip := (view.far - view.cage.y) * 0.5 - 0.4
	view.add_patch(Vector2(-17.0, strip), Vector2(8.5, 2.3), StadiumView.Floor.HARD,
			paint.lerp(view.island_colour, 0.45))
	view.add_patch(Vector2(16.0, strip), Vector2(6.5, 2.3), StadiumView.Floor.HARD,
			PAINTS[1].lerp(view.island_colour, 0.45))
	# A crash barrier along the kerb between the pillars.
	for middle: float in [-24.0, -12.0, 12.0, 24.0]:
		var rail := _near_row - 0.45
		builder.box(Vector3(middle, 0.62, rail), Vector3(SPAN - 2.6, 0.3, 0.07), ZINC)
		for i in 5:
			builder.box(Vector3(middle - 4.4 + i * 2.2, 0.4, rail - 0.08), Vector3(0.1, 0.8, 0.12),
					ZINC.darkened(0.2))
	# Painted blocks of concrete to sit on.
	for from: float in [-16.8, 14.2]:
		for i in 3:
			builder.box(Vector3(from + i * 1.3, 0.3, view.far + 3.4), Vector3(0.62, 0.6, 0.62),
					_paint(view))
	var bench_z := -view.cage.y - 2.1
	var benches: Array[Vector3] = [Vector3(-9.5, 0.0, bench_z), Vector3(20.0, 0.0, bench_z),
			Vector3(-20.0, 0.0, bench_z), Vector3(9.5, 0.0, bench_z), Vector3(-25.0, 0.0, bench_z),
			Vector3(25.5, 0.0, bench_z)]
	for site: Vector3 in view.some(view.place.benches, benches):
		view.bench(site)
	var colours: Array[Color] = [Color(0.85, 0.68, 0.25), Color(0.3, 0.52, 0.52),
			Color(0.55, 0.58, 0.62), Color(0.75, 0.3, 0.3)]
	for i: int in view.some(view.place.benches, [0, 1, 2, 3]):
		var at := Vector3(7.6 + i * 0.75, 0.0, view.far + 3.3)
		view.bicycle_stand(at)
		builder.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.1, 0.1))
				* Basis(Vector3.RIGHT, rng.randf_range(-0.08, 0.08)), at)
		view.bicycle(colours[i])
		builder.transform = Transform3D.IDENTITY

	# The ends: a ramp and a box to skate on, and tables for table tennis.
	var left := -(view.cage.x + view.east) * 0.5
	view.add_patch(Vector2(left, -1.0), Vector2(3.0, 9.0), StadiumView.Floor.HARD,
			PAINTS[2].lerp(view.island_colour, 0.5))
	_ramp(view, Vector3(left - 1.8, 0.0, -9.5), 0.0)
	builder.box(Vector3(left + 0.6, 0.22, 2.0), Vector3(1.1, 0.44, 3.6), _paint(view),
			CONCRETE.lightened(0.1))
	builder.box(Vector3(left - 1.0, 0.15, 7.6), Vector3(2.4, 0.3, 2.4), CONCRETE.darkened(0.06))
	var right := -left
	view.add_patch(Vector2(right, 0.0), Vector2(3.0, 7.5), StadiumView.Floor.HARD,
			paint.lerp(view.island_colour, 0.5))
	for z: float in [-4.2, 4.2]:
		_table(view, Vector3(right, 0.0, z))
	# A low wall along the near side, behind the camera.
	for i in range(-7, 7):
		builder.box(Vector3(i * 4.2 + 2.1, 0.4, view.near - 0.6), Vector3(3.9, 0.8, 0.4),
				CONCRETE if i % 3 != 0 else _paint(view))


## A wall and a yard full of cars beyond one end, garages beyond the other.
func _build_ends(view: StadiumView) -> void:
	var front := view.east + StadiumView.STREET_WIDTH + StadiumView.PAVEMENT_WIDTH + 0.2
	var from := view.far + 4.6
	var length := 47.0
	_wall(view, Vector3(-front, 0.0, from + length), PI * 0.5, length, 3.2, true)
	view.add_patch(Vector2(-front - 8.0, from + length * 0.5), Vector2(7.6, length * 0.5),
			StadiumView.Floor.HARD, TARMAC.lightened(0.12))
	_garages(view, Vector3(front, 0.0, from), -PI * 0.5, length)


## Blocks of flats behind the bridge, beyond the ends and behind the camera,
## and the landmark in a gap of the row behind the bridge.
func _build_blocks(view: StadiumView) -> void:
	var behind := _far_row - 6.5
	view.row(Vector3(-130.0, 0.0, behind), 0.0, 134.0, 5, 8, false)
	view.row(Vector3(24.0, 0.0, behind), 0.0, 106.0, 5, 8, false)
	if view.place.landmark == GroundData.Landmark.NONE:
		view.row(Vector3(4.0, 0.0, behind), 0.0, 20.0, 5, 8, false)
	else:
		Landmarks.build(view, Vector3(14.0, 0.0, behind - 9.6), 18.0)
	view.row(Vector3(-130.0, 0.0, behind - 34.0), 0.0, 260.0, 6, 9, false)
	var side := view.east + StadiumView.STREET_WIDTH + StadiumView.PAVEMENT_WIDTH + 16.6
	view.row(Vector3(side, 0.0, view.far + 4.0), -PI * 0.5, 62.0, 5, 8, false)
	view.row(Vector3(-side, 0.0, view.far + 66.0), PI * 0.5, 62.0, 5, 8, false)
	var near_front := view.near + StadiumView.STREET_WIDTH + StadiumView.PAVEMENT_WIDTH
	view.row(Vector3(side + 40.0, 0.0, near_front), PI, (side + 40.0) * 2.0, 4, 7, false)


func _build_cars(view: StadiumView) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	var paint := StadiumView.CAR_PAINT
	var near_kerb := view.far - 1.15
	var far_kerb := view.far - StadiumView.STREET_WIDTH + 1.15
	var kerb := view.east + 1.15
	# Parked under the bridge and along the streets at the ends.
	var parked: Array[Transform3D] = []
	for x: float in [-12.0, 12.5, -24.0, 0.5, 24.5, -48.0, 49.0]:
		parked.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, near_kerb)))
	for x: float in [3.0, -15.5, 20.5, -27.0, 9.0, 61.0, -60.0]:
		parked.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.0, far_kerb)))
	for z: float in [-6.5, 5.0]:
		parked.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(kerb, 0.0, z)))
		parked.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-kerb, 0.0, z + 2.0)))
	var count := 0
	for spot: Transform3D in view.some(view.place.cars, parked):
		builder.transform = spot * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)),
				Vector3.ZERO)
		view.car(paint[(count * 5 + 1) % paint.size()])
		count += 1

	# On the bridge and in the yard, where they are only seen from far away.
	var far_away: Array[Transform3D] = []
	var top := CLEARANCE + DECK
	var middle := (_near_row + _far_row) * 0.5
	for i in 10:
		var lane := 1.9 if i % 2 == 0 else 4.6
		var onward := i % 3 != 0
		far_away.append(Transform3D(Basis(Vector3.UP, 0.0 if onward else PI),
				Vector3(-84.0 + i * 19.0 + rng.randf_range(-4.0, 4.0), top,
				middle + (lane if onward else -lane))))
	var yard := -(view.east + StadiumView.STREET_WIDTH + StadiumView.PAVEMENT_WIDTH + 0.2)
	for i in 14:
		var row := i % 2
		far_away.append(Transform3D(Basis(Vector3.UP, 0.0 if row == 0 else PI),
				Vector3(yard - 3.0 - row * 9.6, 0.0, view.far + 8.0 + floori(i * 0.5) * 5.6 + row * 2.8)))
	for spot: Transform3D in view.some(view.place.cars, far_away):
		builder.transform = spot
		_far_car(view, paint[(count * 5 + 1) % paint.size()])
		count += 1
	builder.transform = Transform3D.IDENTITY


## The few trees of the place, each in a pit with a kerb of concrete.
func _build_trees(view: StadiumView) -> void:
	var strip := view.far + 4.3
	var end := (view.cage.x + view.east) * 0.5 + 1.6
	var beyond := view.east + StadiumView.STREET_WIDTH + 1.2
	var sites: Array[Vector3] = [
		Vector3(12.0, 0.0, strip), Vector3(-end, 0.0, -1.5), Vector3(end, 0.0, 9.8),
		Vector3(-12.0, 0.0, strip), Vector3(beyond, 0.0, 3.0), Vector3(-beyond, 0.0, -7.0),
		Vector3(24.0, 0.0, strip), Vector3(end, 0.0, -9.8), Vector3(-end, 0.0, 10.5),
		Vector3(-24.0, 0.0, strip), Vector3(-beyond, 0.0, 13.0), Vector3(beyond, 0.0, -11.0),
		Vector3(end, 0.0, 0.0), Vector3(-end, 0.0, 16.0), Vector3(end, 0.0, 16.0),
		Vector3(beyond, 0.0, 11.0), Vector3(beyond, 0.0, 19.0), Vector3(-beyond, 0.0, 24.0),
		Vector3(0.0, 0.0, strip - 0.4), Vector3(-beyond, 0.0, 3.0)]
	for site: Vector3 in view.some(view.place.trees, sites):
		view.prop_builder.box(site + Vector3(0.0, 0.11, 0.0), Vector3(1.5, 0.22, 1.5),
				CONCRETE.lightened(0.08), StadiumView.EARTH)
		view.tree(site, view.rng.randf_range(4.0, 5.2))


# --- parts ---------------------------------------------------------------------------

## The ground's own paint as often as not, else another colour.
func _paint(view: StadiumView) -> Color:
	_painted += 1
	if _painted % 2 == 1:
		return view.place.accent
	return PAINTS[view.rng.randi_range(0, PAINTS.size() - 1)]


## A concrete wall with blocks of paint on it. It starts at `corner` and runs
## `length` metres to the right of somebody who stands in front of it; `turn`
## 0 makes it face positive z. A `lit` one has lamps that shine down it.
func _wall(view: StadiumView, corner: Vector3, turn: float, length: float, height: float,
		lit: bool) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var place := Transform3D(Basis(Vector3.UP, turn), corner)
	builder.transform = place
	view.pool_builder.transform = place
	var shade := CONCRETE.darkened(rng.randf_range(0.02, 0.12))
	builder.box_between(Vector3(0.0, 0.0, -0.4), Vector3(length, height, 0.0), shade)
	builder.box_between(Vector3(-0.05, height, -0.46), Vector3(length + 0.05, height + 0.14, 0.06),
			shade.lightened(0.18))
	var x := rng.randf_range(0.2, 1.6)
	while x < length - 2.6:
		var width := minf(rng.randf_range(2.4, 6.0), length - x - 0.2)
		var tall := height * rng.randf_range(0.42, 0.9)
		builder.quad(Vector3(x, 0.02, 0.03), Vector3(x + width, 0.02, 0.03),
				Vector3(x + width, tall, 0.03), Vector3(x, tall, 0.03), _paint(view))
		x += width + (0.0 if rng.randf() < 0.4 else rng.randf_range(0.8, 2.6))
	if lit:
		var lamps := maxi(1, roundi(length / 12.0))
		for i in lamps:
			_tube(view, Vector3(length * (i + 0.5) / lamps, height - 0.3, 0.0), height)
	builder.transform = Transform3D.IDENTITY
	view.pool_builder.transform = Transform3D.IDENTITY


## A wall like `_wall` with two roller shutters in it, each under a lamp.
func _shutters(view: StadiumView, corner: Vector3, turn: float, length: float,
		height: float) -> void:
	var builder := view.house_builder
	var place := Transform3D(Basis(Vector3.UP, turn), corner)
	builder.transform = place
	view.pool_builder.transform = place
	var shade := CONCRETE.darkened(view.rng.randf_range(0.02, 0.12))
	builder.box_between(Vector3(0.0, 0.0, -0.4), Vector3(length, height, 0.0), shade)
	builder.box_between(Vector3(-0.05, height, -0.46), Vector3(length + 0.05, height + 0.14, 0.06),
			shade.lightened(0.18))
	for share: float in [0.27, 0.73]:
		_shutter(view, length * share, 3.6, 3.1)
		_tube(view, Vector3(length * share, height - 0.3, 0.0), height)
	builder.transform = Transform3D.IDENTITY
	view.pool_builder.transform = Transform3D.IDENTITY


## A roller shutter in some paint on a wall that faces positive z at the
## transform of the houses, its middle at `x`.
func _shutter(view: StadiumView, x: float, width: float, height: float) -> void:
	var builder := view.house_builder
	var colour := _paint(view)
	builder.box_between(Vector3(x - width * 0.5 - 0.12, 0.0, 0.0),
			Vector3(x + width * 0.5 + 0.12, height + 0.12, 0.05), StadiumView.METAL)
	builder.box_between(Vector3(x - width * 0.5, 0.0, 0.0),
			Vector3(x + width * 0.5, height, 0.09), colour)
	var slats := 6
	for i in range(1, slats):
		var y := height * i / slats
		builder.quad(Vector3(x - width * 0.5, y - 0.03, 0.095),
				Vector3(x + width * 0.5, y - 0.03, 0.095), Vector3(x + width * 0.5, y + 0.03, 0.095),
				Vector3(x - width * 0.5, y + 0.03, 0.095), colour.darkened(0.25))


## A tube lamp on a wall that faces positive z at the transform of the houses,
## with its light on the wall, `height` tall, and on the ground before it.
func _tube(view: StadiumView, at: Vector3, height: float) -> void:
	var builder := view.house_builder
	builder.box(at + Vector3(0.0, 0.1, 0.12), Vector3(2.5, 0.1, 0.2), StadiumView.METAL)
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(at + Vector3(0.0, 0.0, 0.12), Vector3(2.3, 0.1, 0.12), Color.WHITE)
	builder.mark = 1.0
	view.pool(Vector3(at.x, 0.0, 2.6), 11.0)
	_wash(view, Vector3(at.x, height * 0.5, 0.07), Vector2(11.0, height))


## Light on a wall that faces positive z at the transform of the pools.
func _wash(view: StadiumView, centre: Vector3, size: Vector2) -> void:
	var h := Vector3(size.x * 0.5, size.y * 0.5, 0.0)
	view.pool_builder.quad(centre + Vector3(-h.x, -h.y, 0.0), centre + Vector3(h.x, -h.y, 0.0),
			centre + Vector3(h.x, h.y, 0.0), centre + Vector3(-h.x, h.y, 0.0),
			StadiumView.LAMP_GLOW, Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0),
			Vector2(0.0, 0.0))


## A row of lock-up garages with doors in many paints, laid out like a
## `_wall`.
func _garages(view: StadiumView, corner: Vector3, turn: float, length: float) -> void:
	var builder := view.house_builder
	var place := Transform3D(Basis(Vector3.UP, turn), corner)
	builder.transform = place
	view.pool_builder.transform = place
	var height := 2.9
	builder.box_between(Vector3(0.0, 0.0, -6.0), Vector3(length, height, 0.0),
			CONCRETE.darkened(0.06))
	builder.box_between(Vector3(-0.2, height, -6.2), Vector3(length + 0.2, height + 0.25, 0.35),
			CONCRETE.lightened(0.1), TARMAC.lightened(0.2))
	var doors := floori(length / 3.6)
	var step := length / doors
	for i in doors:
		_shutter(view, (i + 0.5) * step, 2.8, 2.3)
		if i % 3 == 1:
			_tube(view, Vector3((i + 0.5) * step, height - 0.32, 0.0), height)
	builder.transform = Transform3D.IDENTITY
	view.pool_builder.transform = Transform3D.IDENTITY


## A quarter pipe to skate on, `turn` 0 making it rise towards positive z.
func _ramp(view: StadiumView, at: Vector3, turn: float) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var width := 3.6
	var radius := 2.4
	var steps := 4
	var last := Vector2.ZERO
	var side := _paint(view)
	for i in range(1, steps + 1):
		var angle := deg_to_rad(64.0) * i / steps
		var point := Vector2(radius * sin(angle), radius * (1.0 - cos(angle)))
		builder.quad(Vector3(0.0, last.y, last.x), Vector3(width, last.y, last.x),
				Vector3(width, point.y, point.x), Vector3(0.0, point.y, point.x),
				CONCRETE.lightened(0.05))
		builder.quad(Vector3(width, 0.0, last.x), Vector3(width, 0.0, point.x),
				Vector3(width, point.y, point.x), Vector3(width, last.y, last.x), side)
		builder.quad(Vector3(0.0, 0.0, point.x), Vector3(0.0, 0.0, last.x),
				Vector3(0.0, last.y, last.x), Vector3(0.0, point.y, point.x), side)
		last = point
	builder.box_between(Vector3(0.0, 0.0, last.x), Vector3(width, last.y, last.x + 1.3), side,
			CONCRETE.lightened(0.05))
	builder.bar(Vector3(0.0, last.y, last.x), Vector3(width, last.y, last.x), 0.05, ZINC, 5)
	builder.transform = Transform3D.IDENTITY


## A table for table tennis, cast in concrete, its net across x.
func _table(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	builder.box(at + Vector3(0.0, 0.72, 0.0), Vector3(1.52, 0.1, 2.74), CONCRETE.darkened(0.1),
			Color(0.24, 0.42, 0.4))
	for z: float in [-0.85, 0.85]:
		builder.box(at + Vector3(0.0, 0.34, z), Vector3(1.2, 0.68, 0.3), CONCRETE.darkened(0.15))
	builder.box(at + Vector3(0.0, 0.85, 0.0), Vector3(1.66, 0.16, 0.03), ZINC)


## A car as it is seen from far away, at the transform of the props: a body
## and a cabin, pointing along positive x.
func _far_car(view: StadiumView, paint: Color) -> void:
	var builder := view.prop_builder
	builder.box_between(Vector3(-2.0, 0.22, -0.84), Vector3(2.0, 0.86, 0.84), paint)
	builder.box_between(Vector3(-1.4, 0.86, -0.72), Vector3(0.8, 1.38, 0.72),
			StadiumView.GLASS.darkened(0.3), paint)
