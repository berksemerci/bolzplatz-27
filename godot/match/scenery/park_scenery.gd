# SPDX-License-Identifier: GPL-2.0-or-later
class_name ParkScenery
extends GroundScenery
## A town park: lawns all around the cage, gravel around it and paths leading
## away, a bandstand, a fountain and a pond behind the far side, flower beds,
## hedges, benches and globe lamps along the paths, and trees in groups that
## close to a wood further out. The streets and houses of the town stand far
## away, behind the trees.

## How wide the gravel around the cage is, and half the width of a path.
const RING := 3.0
const PATH := 1.4
## Where the park ends: at both ends, behind the camera and on the far side.
const EDGE_X := 82.0
const EDGE_NEAR := 50.0
const EDGE_FAR := -96.0
## Where the paths run: two across behind the far side, one behind the
## camera, and one down each end of the park.
const CROSS := -34.0
const FAR_CROSS := -61.0
const NEAR_PATH := 33.5
const SIDE_PATH := 45.0
const BANDSTAND := Vector2(0.0, -34.0)
const FOUNTAIN := Vector2(-27.0, -34.0)
## The pond: its centre and half its size.
const POND := Vector4(28.0, -37.0, 13.0, 7.0)
## Where a landmark stands, and the room it gets.
const LANDMARK := Vector2(-58.0, -47.5)
const LANDMARK_ROOM := 18.0
const PATH_GRAVEL := Color(0.73, 0.7, 0.63)
const FLOWERS: Array[Color] = [
	Color(0.86, 0.24, 0.22), Color(0.97, 0.8, 0.22), Color(0.97, 0.96, 0.92),
	Color(0.93, 0.5, 0.68), Color(0.58, 0.42, 0.8), Color(0.96, 0.55, 0.18)]

## Where no tree may stand: paths, water, beds and whatever is built.
var _keep: Array[Rect2] = []


func build(view: StadiumView) -> void:
	view.streets = [false, false, false, false]
	view.island_floor = StadiumView.Floor.GRASS
	view.island_colour = StadiumView.LAWN
	view.outside_floor = StadiumView.Floor.GRASS
	view.outside_colour = StadiumView.LAWN
	_keep.clear()
	_lay_paths(view)
	_build_pond(view)
	_build_bandstand(view)
	_build_fountain(view)
	_build_beds(view)
	_build_hedges(view)
	_build_benches(view)
	_build_lamps(view)
	_build_town(view)
	if view.place.landmark != GroundData.Landmark.NONE:
		var half := Vector2(LANDMARK_ROOM, LANDMARK_ROOM) * 0.5 + Vector2(1.5, 1.5)
		_keep.append(Rect2(LANDMARK - half, half * 2.0))
		Landmarks.build(view, Vector3(LANDMARK.x, 0.0, LANDMARK.y), LANDMARK_ROOM)
	_build_trees(view)


## Gravel around the cage and along the paths that lead away from it.
func _lay_paths(view: StadiumView) -> void:
	var ring := view.cage + Vector2(RING, RING)
	var pond_walk := Vector2(POND.z, POND.w) + Vector2(2.5, 2.5)
	_path(view, -ring, ring)
	_path(view, Vector2(-PATH, BANDSTAND.y), Vector2(PATH, -ring.y))
	_path(view, BANDSTAND - Vector2(6.5, 6.5), BANDSTAND + Vector2(6.5, 6.5))
	_path(view, FOUNTAIN - Vector2(4.5, 4.5), FOUNTAIN + Vector2(4.5, 4.5))
	_path(view, Vector2(-EDGE_X, CROSS - PATH), Vector2(POND.x - pond_walk.x, CROSS + PATH))
	_path(view, Vector2(POND.x, POND.y) - pond_walk, Vector2(POND.x, POND.y) + pond_walk)
	_path(view, Vector2(-EDGE_X, FAR_CROSS - PATH), Vector2(EDGE_X, FAR_CROSS + PATH))
	_path(view, Vector2(-SIDE_PATH - PATH, NEAR_PATH - PATH),
			Vector2(SIDE_PATH + PATH, NEAR_PATH + PATH))
	for side: float in [-1.0, 1.0]:
		_path(view, Vector2(side * ring.x, -PATH), Vector2(side * EDGE_X, PATH))
		_path(view, Vector2(side * (SIDE_PATH - PATH), FAR_CROSS),
				Vector2(side * (SIDE_PATH + PATH), EDGE_NEAR))


## A gravel path between two opposite corners.
func _path(view: StadiumView, from: Vector2, to: Vector2) -> void:
	var centre := (from + to) * 0.5
	var half := ((to - from) * 0.5).abs()
	view.add_patch(centre, half, StadiumView.Floor.GRAVEL, PATH_GRAVEL)
	_keep.append(Rect2(centre - half, half * 2.0))


## The pond with reeds in a corner and a few ducks on it.
func _build_pond(view: StadiumView) -> void:
	var rng := view.rng
	var centre := Vector2(POND.x, POND.y)
	var half := Vector2(POND.z, POND.w)
	view.add_patch(centre, half, StadiumView.Floor.WATER, StadiumView.WATER)
	var leaves := view.leaf_builder
	var reed := Color(0.42, 0.5, 0.24)
	for corner: Vector2 in [Vector2(1.0, -1.0), Vector2(-1.0, 1.0)]:
		for i in 9:
			var at := centre + corner * (half - Vector2(0.5, 0.5)) \
					- Vector2(corner.x * rng.randf_range(0.0, 3.4), corner.y * rng.randf_range(0.0, 1.6))
			var tall := rng.randf_range(1.0, 1.7)
			var blade: Array[MeshBuilder.Ring] = [
				MeshBuilder.Ring.new(0.0, 0.16, 0.16, reed.lightened(rng.randf_range(-0.1, 0.12)), at),
				MeshBuilder.Ring.new(tall, 0.0, 0.0, reed, at)]
			leaves.mark = 0.6
			leaves.loft(blade, 4, false)
	leaves.mark = 1.0
	var props := view.prop_builder
	var plumage: Array[Color] = [Color(0.93, 0.92, 0.88), Color(0.45, 0.36, 0.28),
		Color(0.3, 0.42, 0.3)]
	for i in 4:
		var at := Vector3(centre.x + rng.randf_range(-0.7, 0.7) * half.x, 0.07,
				centre.y + rng.randf_range(-0.6, 0.6) * half.y)
		var heading := rng.randf() * TAU
		var colour: Color = plumage[i % plumage.size()]
		props.transform = Transform3D(Basis(Vector3.UP, heading), at)
		props.ellipsoid(Vector3.ZERO, Vector3(0.26, 0.13, 0.15), 5, 2, colour, 0.0, PI, false)
		props.ellipsoid(Vector3(0.22, 0.17, 0.0), Vector3(0.08, 0.08, 0.07), 4, 2,
				colour.darkened(0.25), 0.0, PI, false)
	props.transform = Transform3D.IDENTITY


## A bandstand with eight posts under a pointed roof, in the ground's paint.
func _build_bandstand(view: StadiumView) -> void:
	var props := view.prop_builder
	var paint := view.place.accent
	var white := StadiumView.FRAME
	var at := Vector3(BANDSTAND.x, 0.0, BANDSTAND.y)
	# Turned so that one of the eight sides looks at the pitch.
	props.transform = Transform3D(Basis(Vector3.UP, -PI / 8.0), at)
	var floor_rings: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(0.0, 3.5, 3.5, StadiumView.STONE),
		MeshBuilder.Ring.new(0.55, 3.5, 3.5, StadiumView.WOOD.lightened(0.12))]
	props.loft(floor_rings, 8, false)
	var roof: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(3.2, 4.1, 4.1, white),
		MeshBuilder.Ring.new(3.42, 4.1, 4.1, paint.darkened(0.12)),
		MeshBuilder.Ring.new(4.5, 1.2, 1.2, paint.darkened(0.2)),
		MeshBuilder.Ring.new(5.3, 0.0, 0.0, paint)]
	props.loft(roof, 8, false)
	props.transform = Transform3D(Basis.IDENTITY, at)
	props.bar(Vector3(0.0, 5.25, 0.0), Vector3(0.0, 5.9, 0.0), 0.07, white, 4, 0.02)
	var corners: Array[Vector3] = []
	for i in 8:
		var angle := TAU * (i + 0.5) / 8.0
		corners.append(Vector3(cos(angle) * 3.2, 0.55, sin(angle) * 3.2))
	for i in 8:
		var post := corners[i]
		var next := corners[(i + 1) % 8]
		props.bar(post, post + Vector3.UP * 2.7, 0.075, white, 5)
		# The side towards the pitch stays open, with steps up to it.
		if i == 1:
			continue
		var up := Vector3.UP * 0.8
		props.quad(post, next, next + up, post + up, paint)
		props.quad(next, post, post + up, next + up, paint)
	props.box_between(Vector3(-1.1, 0.0, 3.1), Vector3(1.1, 0.37, 3.65), StadiumView.STONE)
	props.box_between(Vector3(-1.1, 0.0, 3.65), Vector3(1.1, 0.18, 4.1), StadiumView.STONE)
	props.bar(Vector3(0.0, 3.2, 0.0), Vector3(0.0, 2.9, 0.0), 0.02, StadiumView.METAL, 4)
	props.mark = StadiumView.LAMP_GLASS
	props.ellipsoid(Vector3(0.0, 2.75, 0.0), Vector3(0.22, 0.22, 0.22), 6, 3, Color.WHITE)
	props.mark = 1.0
	props.transform = Transform3D.IDENTITY
	view.pool(at, 11.0)


## A round stone basin with a bowl on a column in its middle.
func _build_fountain(view: StadiumView) -> void:
	var props := view.prop_builder
	var stone := StadiumView.STONE.lightened(0.12)
	var centre := FOUNTAIN
	var basin: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(0.0, 2.7, 2.7, stone, centre),
		MeshBuilder.Ring.new(0.55, 2.6, 2.6, stone, centre)]
	props.loft(basin, 12, false)
	props.mark = StadiumView.DARK_GLASS
	var water: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(0.55, 2.3, 2.3, StadiumView.WATER, centre),
		MeshBuilder.Ring.new(0.57, 2.3, 2.3, StadiumView.WATER.lightened(0.12), centre)]
	props.loft(water, 12, false)
	props.mark = 1.0
	var column: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(0.5, 0.42, 0.42, stone, centre),
		MeshBuilder.Ring.new(0.75, 0.24, 0.24, stone, centre),
		MeshBuilder.Ring.new(1.55, 0.2, 0.2, stone, centre),
		MeshBuilder.Ring.new(1.85, 1.0, 1.0, stone.darkened(0.08), centre),
		MeshBuilder.Ring.new(1.9, 1.0, 1.0, StadiumView.WATER.lightened(0.2), centre)]
	props.loft(column, 8, false)
	props.bar(Vector3(centre.x, 1.9, centre.y), Vector3(centre.x, 2.5, centre.y), 0.09,
			Color(0.9, 0.95, 0.97), 5, 0.03)


## Flower beds along the gravel around the cage and beside the paths.
func _build_beds(view: StadiumView) -> void:
	var strip := view.far + 2.9
	for side: float in [-1.0, 1.0]:
		_bed(view, Vector2(side * 7.4, strip), Vector2(3.7, 1.1))
		_bed(view, Vector2(side * 19.6, strip), Vector2(4.0, 1.1))
		_bed(view, Vector2(side * 5.8, -24.2), Vector2(2.8, 1.5))
		_bed(view, Vector2(side * 12.0, view.near - 1.0), Vector2(7.2, 0.9))
		_bed(view, Vector2(side * (view.cage.x + RING + 4.2), -4.4), Vector2(3.2, 1.4))


## A bed of dug earth with flowers of two colours in it.
func _bed(view: StadiumView, centre: Vector2, half: Vector2) -> void:
	view.add_patch(centre, half, StadiumView.Floor.BEDS, StadiumView.EARTH)
	_keep.append(Rect2(centre - half, half * 2.0))
	var rng := view.rng
	var leaves := view.leaf_builder
	var first := rng.randi_range(0, FLOWERS.size() - 1)
	var second := (first + rng.randi_range(1, FLOWERS.size() - 1)) % FLOWERS.size()
	var columns := maxi(2, roundi(half.x * 2.0 / 1.05))
	var rows := maxi(1, roundi(half.y * 2.0 / 1.0))
	leaves.mark = 0.15
	for i in columns:
		for j in rows:
			var at := Vector3(centre.x - half.x + (i + 0.5) * half.x * 2.0 / columns
					+ rng.randf_range(-0.12, 0.12), 0.2,
					centre.y - half.y + (j + 0.5) * half.y * 2.0 / rows + rng.randf_range(-0.1, 0.1))
			var colour: Color = FLOWERS[first if (i / 2 + j) % 2 == 0 else second]
			var size := rng.randf_range(0.36, 0.48)
			leaves.ellipsoid(at, Vector3(size, 0.32, size), 5, 2,
					colour.lightened(rng.randf_range(-0.04, 0.1)), 0.0, PI, false)
	leaves.mark = 1.0


## Clipped hedges around the bandstand and behind the pond, and the hedge
## around the whole park with stone posts at its gates.
func _build_hedges(view: StadiumView) -> void:
	var b := BANDSTAND
	view.hedge(Vector3(b.x - 7.4, 0.0, b.y - 7.4), Vector3(b.x + 7.4, 0.9, b.y - 6.7))
	for side: float in [-1.0, 1.0]:
		view.hedge(Vector3(b.x + side * 6.7, 0.0, b.y - 7.4),
				Vector3(b.x + side * 7.4, 0.9, b.y - PATH - 0.4))
		view.hedge(Vector3(b.x + side * 6.7, 0.0, b.y + PATH + 0.4),
				Vector3(b.x + side * 7.4, 0.9, b.y + 6.5))
	view.hedge(Vector3(POND.x - POND.z - 2.0, 0.0, POND.y - POND.w - 3.4),
			Vector3(POND.x + POND.z + 2.0, 1.1, POND.y - POND.w - 2.7))
	var far_gates: Array[float] = []
	var near_gates: Array[float] = [-SIDE_PATH, SIDE_PATH]
	var left_gates: Array[float] = [FAR_CROSS, CROSS, 0.0]
	var right_gates: Array[float] = [FAR_CROSS, 0.0]
	_boundary(view, true, EDGE_FAR, far_gates)
	_boundary(view, true, EDGE_NEAR, near_gates)
	_boundary(view, false, -EDGE_X, left_gates)
	_boundary(view, false, EDGE_X, right_gates)


## One side of the hedge around the park, along x if `across`, at `where`
## on the other axis, open at each of `gates`.
func _boundary(view: StadiumView, across: bool, where: float, gates: Array[float]) -> void:
	var from := -EDGE_X if across else EDGE_FAR
	var to := EDGE_X if across else EDGE_NEAR
	var stops: Array[float] = [from]
	gates.sort()
	for gate in gates:
		stops.append(gate - 2.2)
		stops.append(gate + 2.2)
	stops.append(to)
	var stone := StadiumView.STONE.lightened(0.1)
	for i in range(0, stops.size(), 2):
		var a := stops[i]
		var b := stops[i + 1]
		if across:
			view.hedge(Vector3(a, 0.0, where - 0.5), Vector3(b, 1.4, where + 0.5))
		else:
			view.hedge(Vector3(where - 0.5, 0.0, a), Vector3(where + 0.5, 1.4, b))
	for gate in gates:
		for side: float in [-2.2, 2.2]:
			var at := Vector3(gate + side, 0.9, where) if across \
					else Vector3(where, 0.9, gate + side)
			view.house_builder.box(at, Vector3(0.6, 1.8, 0.6), stone)
			view.house_builder.box(at + Vector3.UP * 0.98, Vector3(0.8, 0.16, 0.8), stone)


func _build_benches(view: StadiumView) -> void:
	var ring := -view.cage.y - RING + 0.55
	var beside := PATH + 0.5
	var pond_bank := POND.y - POND.w - 1.7
	# Where a bench stands, and in `y` which way whoever sits on it looks.
	var usual: Array[Vector3] = [
		Vector3(-19.5, 0.0, ring), Vector3(-11.0, 0.0, ring), Vector3(11.0, 0.0, ring),
		Vector3(19.5, 0.0, ring), Vector3(-5.6, PI * 0.5, BANDSTAND.y - 3.6),
		Vector3(5.6, -PI * 0.5, BANDSTAND.y + 3.6), Vector3(22.0, 0.0, pond_bank),
		Vector3(34.0, 0.0, pond_bank), Vector3(-14.5, 0.0, CROSS - beside),
		Vector3(36.0, 0.0, -beside), Vector3(-36.0, 0.0, -beside),
		Vector3(-40.0, 0.0, CROSS - beside)]
	var more: Array[Vector3] = [
		Vector3(-7.3, 0.0, ring), Vector3(7.0, 0.0, ring),
		Vector3(FOUNTAIN.x, 0.0, FOUNTAIN.y - 3.9), Vector3(-12.0, PI, NEAR_PATH + beside),
		Vector3(14.0, PI, NEAR_PATH + beside), Vector3(SIDE_PATH + beside, -PI * 0.5, -15.0),
		Vector3(-SIDE_PATH - beside, PI * 0.5, 12.0), Vector3(10.0, 0.0, FAR_CROSS - beside),
		Vector3(-60.0, 0.0, CROSS - beside), Vector3(28.0, 0.0, pond_bank)]
	for spot: Vector3 in TerracesScenery.sites(view, view.place.benches, usual, more):
		view.bench(Vector3(spot.x, 0.0, spot.z), spot.y)
	# Bicycles lean against stands where the path leaves the cage at one end.
	var paints: Array[Color] = [Color(0.8, 0.3, 0.25), Color(0.3, 0.45, 0.62),
		Color(0.85, 0.7, 0.3)]
	var bicycles := 0
	if view.place.benches >= 0.4:
		bicycles = 2 if view.place.benches >= 0.8 else 1
	for i in 3:
		var at := Vector3(view.cage.x + RING + 1.4 + i * 0.8, 0.0, beside + 0.6)
		if view.place.benches > 0.0:
			view.bicycle_stand(at)
		if i >= bicycles:
			continue
		view.prop_builder.transform = Transform3D(
				Basis(Vector3.UP, PI * 0.5 + view.rng.randf_range(-0.1, 0.1))
				* Basis(Vector3.RIGHT, view.rng.randf_range(-0.08, 0.08)), at)
		view.bicycle(paints[i])
		view.prop_builder.transform = Transform3D.IDENTITY


## Globe lamps along the paths.
func _build_lamps(view: StadiumView) -> void:
	var ring := -view.cage.y - RING - 0.45
	var beside := PATH + 0.4
	var spots: Array[Vector2] = [
		Vector2(0.0, NEAR_PATH + beside), Vector2(-15.0, CROSS + beside),
		Vector2(-52.0, CROSS + beside), Vector2(-68.0, CROSS + beside),
		Vector2(-30.0, FAR_CROSS + beside), Vector2(14.0, FAR_CROSS + beside),
		Vector2(62.0, FAR_CROSS + beside), Vector2(-62.0, FAR_CROSS + beside)]
	for side: float in [-1.0, 1.0]:
		spots.append(Vector2(side * 2.1, ring))
		spots.append(Vector2(side * 15.0, ring))
		spots.append(Vector2(side * (view.cage.x + RING + 0.8), ring))
		spots.append(Vector2(side * 2.05, -26.3))
		spots.append(BANDSTAND + Vector2(side * 6.1, 6.1))
		spots.append(BANDSTAND + Vector2(side * 6.1, -6.1))
		spots.append(FOUNTAIN + Vector2(side * 4.9, 4.9))
		spots.append(Vector2(POND.x + side * (POND.z + 2.1), POND.y + POND.w + 2.1))
		spots.append(Vector2(POND.x + side * (POND.z + 2.1), POND.y - POND.w - 2.1))
		spots.append(Vector2(side * 33.5, beside))
		spots.append(Vector2(side * 60.0, beside))
		spots.append(Vector2(side * (SIDE_PATH - beside), -19.0))
		spots.append(Vector2(side * (SIDE_PATH - beside), 17.0))
		spots.append(Vector2(side * 28.0, NEAR_PATH + beside))
	for spot in spots:
		view.globe_lamp(Vector3(spot.x, 0.0, spot.y))


## The streets around the park and the houses on their far sides, with a few
## parked cars.
func _build_town(view: StadiumView) -> void:
	var street := StadiumView.STREET_WIDTH
	var verge := 2.0
	var pavement := 3.0
	var deep := 16.0
	var asphalt := Color(0.33, 0.34, 0.37)
	var kerb_x := EDGE_X + verge
	var kerb_far := EDGE_FAR - verge
	var kerb_near := EDGE_NEAR + verge
	var front_x := kerb_x + street + pavement
	var front_far := kerb_far - street - pavement
	var front_near := kerb_near + street + pavement
	var slabs := StadiumView.Floor.SLABS
	var hard := StadiumView.Floor.HARD
	var middle := (front_far + front_near) * 0.5
	var reach := (front_near - front_far) * 0.5
	view.add_patch(Vector2(0.0, front_far - deep * 0.5 + pavement * 0.5),
			Vector2(front_x + deep, (deep + pavement) * 0.5), slabs, StadiumView.PAVING)
	view.add_patch(Vector2(0.0, front_near + deep * 0.5 - pavement * 0.5),
			Vector2(front_x + deep, (deep + pavement) * 0.5), slabs, StadiumView.PAVING)
	for side: float in [-1.0, 1.0]:
		view.add_patch(Vector2(side * (front_x + deep * 0.5 - pavement * 0.5), middle),
				Vector2((deep + pavement) * 0.5, reach), slabs, StadiumView.PAVING)
	view.add_patch(Vector2(0.0, kerb_far - street * 0.5),
			Vector2(kerb_x + street, street * 0.5), hard, asphalt)
	view.add_patch(Vector2(0.0, kerb_near + street * 0.5),
			Vector2(kerb_x + street, street * 0.5), hard, asphalt)
	for side: float in [-1.0, 1.0]:
		view.add_patch(Vector2(side * (kerb_x + street * 0.5), (kerb_far + kerb_near) * 0.5),
				Vector2(street * 0.5, (kerb_near - kerb_far) * 0.5), hard, asphalt)

	var along := (front_x + deep) * 2.0
	view.row(Vector3(-front_x - deep, 0.0, front_far), 0.0, along, 4, 6, false)
	view.row(Vector3(front_x + deep, 0.0, front_near), PI, along, 4, 6, false)
	view.row(Vector3(front_x, 0.0, front_far), -PI * 0.5, front_near - front_far, 4, 6, false)
	view.row(Vector3(-front_x, 0.0, front_near), PI * 0.5, front_near - front_far, 4, 6, false)

	# Where a car stands, and in `y` which way it points.
	var here_x := kerb_x + 1.15
	var usual: Array[Vector3] = [
		Vector3(here_x, PI * 0.5, -8.0), Vector3(-here_x, PI * 0.5, 14.0),
		Vector3(here_x, PI * 0.5, -52.0), Vector3(-here_x, PI * 0.5, -40.0),
		Vector3(-24.0, 0.0, kerb_far - 1.15), Vector3(30.0, 0.0, kerb_far - 1.15),
		Vector3(-36.0, PI, kerb_near + 1.15), Vector3(18.0, PI, kerb_near + 1.15)]
	var more: Array[Vector3] = [
		Vector3(here_x, PI * 0.5, 22.0), Vector3(-here_x, PI * 0.5, -14.0),
		Vector3(here_x, PI * 0.5, -30.0), Vector3(-here_x, PI * 0.5, -66.0),
		Vector3(-56.0, 0.0, kerb_far - 1.15), Vector3(4.0, 0.0, kerb_far - 1.15),
		Vector3(58.0, PI, kerb_near + 1.15), Vector3(-8.0, PI, kerb_near + 1.15)]
	var chosen := TerracesScenery.sites(view, view.place.cars, usual, more)
	for i in chosen.size():
		var spot: Vector3 = chosen[i]
		view.prop_builder.transform = Transform3D(
				Basis(Vector3.UP, spot.y + view.rng.randf_range(-0.03, 0.03)),
				Vector3(spot.x, 0.0, spot.z))
		view.car(StadiumView.CAR_PAINT[(i * 5 + view.place.details) % StadiumView.CAR_PAINT.size()])
	view.prop_builder.transform = Transform3D.IDENTITY


## Trees in groups on the lawns, a wood beyond the far path and a row
## along the hedge around the park.
func _build_trees(view: StadiumView) -> void:
	var rng := view.rng
	var amount := view.place.trees
	var tall := Vector2(6.4, 8.6)
	var small := Vector2(4.4, 5.6)
	# What the match camera sees: these are trees with full crowns.
	var usual: Array[Vector3] = []
	var more: Array[Vector3] = []
	var strip := view.far + 2.6
	for x: float in [-13.4, 13.4, -25.6, 25.6]:
		usual.append(Vector3(x, rng.randf_range(small.x, small.y), strip))
	for side: float in [-1.0, 1.0]:
		var end := side * (view.cage.x + RING + 3.4)
		usual.append(Vector3(end, rng.randf_range(small.x, small.y), -9.5))
		usual.append(Vector3(end, rng.randf_range(small.x, small.y), 9.0))
		more.append(Vector3(end + side * 3.6, rng.randf_range(small.x, small.y), 4.6))
	_grove(view, Vector2(-15.0, -26.6), Vector2(8.5, 3.0), 7, tall, usual, more)
	_grove(view, Vector2(10.0, -24.4), Vector2(5.5, 2.2), 4, tall, usual, more)
	_grove(view, Vector2(0.0, -47.5), Vector2(13.0, 5.0), 9, tall, usual, more)
	_grove(view, Vector2(30.0, -53.0), Vector2(13.0, 4.0), 8, tall, usual, more)
	_grove(view, Vector2(-30.0, -47.0), Vector2(11.0, 6.0), 9, tall, usual, more)
	for side: float in [-1.0, 1.0]:
		_grove(view, Vector2(side * 38.0, -15.0), Vector2(5.0, 7.5), 6, tall, usual, more)
		_grove(view, Vector2(side * 38.5, 13.5), Vector2(5.0, 7.0), 5, tall, usual, more)
	for site: Vector3 in TerracesScenery.sites(view, amount, usual, more):
		view.tree(Vector3(site.x, 0.0, site.z), site.y)

	# Further out and behind the camera cheaper trees do.
	var far_usual: Array[Vector3] = []
	var far_more: Array[Vector3] = []
	_grove(view, Vector2(-58.0, -44.0), Vector2(9.0, 9.0), 9, tall, far_usual, far_more)
	_grove(view, Vector2(60.0, -38.0), Vector2(9.0, 14.0), 10, tall, far_usual, far_more)
	_grove(view, Vector2(-62.0, -10.0), Vector2(10.0, 12.0), 9, tall, far_usual, far_more)
	_grove(view, Vector2(63.0, 16.0), Vector2(10.0, 12.0), 9, tall, far_usual, far_more)
	_grove(view, Vector2(-22.0, 41.0), Vector2(14.0, 4.5), 7, tall, far_usual, far_more)
	_grove(view, Vector2(20.0, 41.5), Vector2(14.0, 4.5), 7, tall, far_usual, far_more)
	_grove(view, Vector2(-60.0, 32.0), Vector2(9.0, 10.0), 7, tall, far_usual, far_more)
	# The wood beyond the far path, and a row inside the hedge.
	var x := -EDGE_X + 5.0
	var index := 0
	while x < EDGE_X - 4.0:
		for row in 4:
			var spot := Vector2(x + rng.randf_range(-3.0, 3.0) + 4.2 * (row % 2),
					FAR_CROSS - 5.5 - row * 7.6 + rng.randf_range(-2.4, 2.4))
			var height := rng.randf_range(7.0, 10.0)
			if _free(view, spot, height):
				var site := Vector3(spot.x, height, spot.y)
				if index % 5 < 3:
					far_usual.append(site)
				else:
					far_more.append(site)
			index += 1
		x += 8.4
	var edge: Array[Vector2] = []
	var along := -EDGE_X + 6.0
	while along < EDGE_X - 4.0:
		edge.append(Vector2(along, EDGE_NEAR - 3.2))
		along += 10.5
	along = FAR_CROSS + 8.0
	while along < EDGE_NEAR - 6.0:
		edge.append(Vector2(-EDGE_X + 3.2, along))
		edge.append(Vector2(EDGE_X - 3.2, along + 5.0))
		along += 10.5
	for i in edge.size():
		var spot := edge[i] + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
		var height := rng.randf_range(6.5, 8.5)
		if _free(view, spot, height):
			if i % 5 < 3:
				far_usual.append(Vector3(spot.x, height, spot.y))
			else:
				far_more.append(Vector3(spot.x, height, spot.y))
	for site: Vector3 in TerracesScenery.sites(view, amount, far_usual, far_more):
		TerracesScenery.far_tree(view, Vector3(site.x, 0.0, site.z), site.y)

	# Shrubs grow whatever the trees do.
	for i in 26:
		var spot := Vector2(rng.randf_range(-EDGE_X + 6.0, EDGE_X - 6.0),
				rng.randf_range(EDGE_FAR + 6.0, EDGE_NEAR - 6.0))
		if _free(view, spot, 4.0):
			_shrub(view, Vector3(spot.x, 0.0, spot.y), rng.randf_range(0.8, 1.5))


## Adds the places of `count` trees that stand together around `centre`, as
## far from it as `radii` along x and z: most to `usual`, the rest to `more`.
## The `y` of a place is how tall its tree is, between `heights.x` and
## `heights.y`.
func _grove(view: StadiumView, centre: Vector2, radii: Vector2, count: int, heights: Vector2,
		usual: Array[Vector3], more: Array[Vector3]) -> void:
	var rng := view.rng
	var placed: Array[Vector2] = []
	for attempt in count * 10:
		if placed.size() >= count:
			break
		var angle := rng.randf() * TAU
		var away := sqrt(rng.randf())
		var spot := centre + Vector2(cos(angle) * radii.x, sin(angle) * radii.y) * away
		var height := rng.randf_range(heights.x, heights.y)
		if not _free(view, spot, height):
			continue
		var crowded := false
		for other in placed:
			if other.distance_to(spot) < 3.4:
				crowded = true
		if crowded:
			continue
		placed.append(spot)
		var site := Vector3(spot.x, height, spot.y)
		if placed.size() * 5 <= count * 3 + 2:
			usual.append(site)
		else:
			more.append(site)


## True if a tree `height` tall can stand at `spot`: inside the park, off
## the paths, the water and the beds, and with its crown clear of the cage
## and of what the camera looks across.
func _free(view: StadiumView, spot: Vector2, height: float) -> bool:
	var reach := height * 0.47
	if absf(spot.x) < view.cage.x + reach and spot.y > -view.cage.y - reach \
			and spot.y < view.cage.y + 14.0 + reach:
		return false
	if absf(spot.x) > EDGE_X - 2.0 or spot.y > EDGE_NEAR - 2.0 or spot.y < EDGE_FAR + 2.0:
		return false
	for taken in _keep:
		if taken.grow(1.0).has_point(spot):
			return false
	return true


## A round bush.
func _shrub(view: StadiumView, at: Vector3, size: float) -> void:
	var rng := view.rng
	var leaves := view.leaf_builder
	leaves.mark = 0.25
	leaves.ellipsoid(at + Vector3.UP * size * 0.55, Vector3(size, size * 0.75, size), 6, 3,
			StadiumView.HEDGE.lightened(rng.randf_range(0.0, 0.16)), 0.0, PI, false)
	leaves.mark = 1.0
