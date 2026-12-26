# SPDX-License-Identifier: GPL-2.0-or-later
class_name HarbourScenery
extends GroundScenery
## A harbour: the cage stands on a quay paved with setts. Where the far
## street would be there is the water of a basin, with a barge moored along
## the quay, a jetty with small boats and the quay of the other side far
## across it. A brick store and a warehouse stand at one end, containers at
## the other, where the landmark stands at the water's edge. Which end is
## which, and where the boats lie, is drawn from the ground's `details`.
##
## The boats, bollards, copings and railings of other places by the water
## come from here too.

const WATER := Color(0.17, 0.31, 0.36)
const SETTS := Color(0.55, 0.53, 0.5)
const APRON := Color(0.62, 0.61, 0.58)
const COPING := Color(0.74, 0.73, 0.7)
const IRON := Color(0.16, 0.17, 0.19)
const TARRED := Color(0.13, 0.14, 0.16)
const DECK := Color(0.52, 0.45, 0.38)
const CABIN := Color(0.9, 0.88, 0.82)
const ROPE := Color(0.74, 0.65, 0.45)
const PILE := Color(0.33, 0.27, 0.22)
const PLANKS := Color(0.6, 0.53, 0.44)
const BOAT_PAINT: Array[Color] = [
	Color(0.2, 0.36, 0.5), Color(0.86, 0.84, 0.78), Color(0.3, 0.45, 0.4),
	Color(0.78, 0.62, 0.26), Color(0.25, 0.27, 0.3)]
## How wide the basin is.
const BASIN := 66.0

## The end the landmark and the containers stand at: -1 the left, 1 the
## right. The warehouse stands at the other one.
var _side := 1.0


func build(view: StadiumView) -> void:
	_side = 1.0 if view.rng.randf() < 0.5 else -1.0
	_lay_ground(view)
	_build_quay(view)
	_build_boats(view)
	_build_island(view)
	_build_ends(view)
	_build_near_side(view)
	_build_far_shore(view)
	_build_vehicles_and_trees(view)
	Landmarks.build(view, Vector3(_side * (view.east + 7.6), 0.0, view.far + 7.2), 13.0)


func _lay_ground(view: StadiumView) -> void:
	view.streets = [false, true, false, false]
	view.island_kerb = true
	view.island_floor = StadiumView.Floor.SETTS
	view.island_colour = SETTS
	view.outside_floor = StadiumView.Floor.HARD
	view.outside_colour = APRON
	var shore := view.far - BASIN
	YardScenery.fields(view, shore - 62.0, view.near + 62.0, 134.0)
	view.add_patch(Vector2(0.0, (view.far + shore) * 0.5), Vector2(700.0, BASIN * 0.5 - 0.37),
			StadiumView.Floor.WATER, WATER)
	# The setts of the quay go on along the water past both ends.
	for end: float in [-1.0, 1.0]:
		view.add_patch(Vector2(end * (view.east + 60.2), view.far + 4.6), Vector2(60.0, 4.6),
				StadiumView.Floor.SETTS, SETTS.darkened(0.06))


## The edge of the quay: its coping, bollards, lamps and the rails of a
## goods track.
func _build_quay(view: StadiumView) -> void:
	coping(view, Vector3(-160.0, 0.0, view.far), Vector3(160.0, 0.0, view.far))
	var edge := view.far + 0.95
	for i in 9:
		bollard(view, Vector3(-30.0 + i * 7.5, 0.0, edge))
	for x: float in [38.0, 53.0, 68.0, 83.0, 98.0]:
		bollard(view, Vector3(x, 0.0, edge))
		bollard(view, Vector3(-x, 0.0, edge))
	for x: float in [-26.25, -11.25, 11.25, 26.25, -48.0, 48.0, -70.0, 70.0]:
		view.street_lamp(Vector3(x, 0.0, edge), Vector3(0.0, 0.0, 1.0))
	for end: float in [-1.0, 1.0]:
		for z: float in [-6.7, 7.1]:
			view.street_lamp(Vector3(end * (view.east - 0.7), 0.0, z), Vector3(-end, 0.0, 0.0))
	for z: float in [view.far + 1.75, view.far + 3.25]:
		view.house_builder.box_between(Vector3(-118.0, -0.01, z - 0.04),
				Vector3(118.0, 0.025, z + 0.04), IRON.lightened(0.12))


func _build_boats(view: StadiumView) -> void:
	var rng := view.rng
	var paints := YardScenery.shuffled(view, BOAT_PAINT)
	var accent := view.place.accent
	# A barge lies along the quay, made fast to two bollards.
	var length := rng.randf_range(24.0, 28.0)
	var at := Vector3(rng.randf_range(-15.5, -4.0) - (length - 26.0) * 0.5, 0.0, view.far - 3.6)
	barge(view, at, 0.0 if rng.randf() < 0.5 else PI, length, accent, paints[0])
	for end: float in [-1.0, 1.0]:
		var bitt := at + Vector3(end * (length * 0.5 - 1.6), 1.15, 2.2)
		var post := Vector3(-30.0 + roundf((bitt.x + end * 3.0 + 30.0) / 7.5) * 7.5, 0.5,
				view.far + 0.95)
		view.prop_builder.bar(bitt, post, 0.03, ROPE, 4)
	# A jetty with a launch and a dinghy at it.
	var jetty_x := 19.0
	jetty(view, Vector3(jetty_x, 0.0, view.far + 0.3), Vector3(jetty_x, 0.0, view.far - 15.0), 2.4)
	launch(view, Vector3(jetty_x - 2.85, 0.0, view.far - rng.randf_range(5.5, 8.5)), PI * 0.5,
			paints[1], paints[2])
	dinghy(view, Vector3(jetty_x + 2.2, 0.0, view.far - rng.randf_range(9.0, 12.5)),
			PI * 0.5 + rng.randf_range(-0.15, 0.15), paints[3])
	if rng.randf() < 0.6:
		dinghy(view, Vector3(jetty_x + 2.3, 0.0, view.far - rng.randf_range(3.6, 5.6)),
				-PI * 0.5 + rng.randf_range(-0.15, 0.15), accent.lightened(0.2))
	# Another barge is under way out in the basin.
	barge(view, Vector3(rng.randf_range(-30.0, 6.0), 0.0, view.far - rng.randf_range(27.0, 36.0)),
			(0.0 if rng.randf() < 0.5 else PI) + rng.randf_range(-0.1, 0.1),
			rng.randf_range(20.0, 24.0), paints[4], accent)
	var marks: Array[Color] = [Color(0.72, 0.2, 0.16), Color(0.2, 0.5, 0.3)]
	var number := 0
	for spot: Vector2 in [Vector2(-38.0, -19.0), Vector2(33.0, -23.0), Vector2(-4.0, -46.0),
			Vector2(48.0, -40.0), Vector2(-56.0, -44.0)]:
		buoy(view, Vector3(spot.x + rng.randf_range(-3.0, 3.0), 0.0,
				view.far + spot.y + rng.randf_range(-2.0, 2.0)), marks[number % 2])
		number += 1


## What stands on the island: things landed on the quay behind the far
## fence, benches, a brick store at one end and containers at the other.
func _build_island(view: StadiumView) -> void:
	var rng := view.rng
	var z := view.far + 4.8
	var kinds := YardScenery.shuffled(view, ["crates", "coils", "drums", "boxes", "pallets",
			"coils", "crates", ""])
	var slots: Array[float] = [-27.5, -23.4, -15.2, -6.6, 6.6, 15.2, 23.4, 27.5]
	for i in slots.size():
		_landed(view, kinds[i], Vector3(slots[i] + rng.randf_range(-0.4, 0.4), 0.0,
				z + rng.randf_range(-0.2, 0.3)))
	var bench_z := -view.cage.y - 2.1
	var seats: Array[Vector3] = [Vector3(-19.3, 0.0, bench_z), Vector3(19.3, 0.0, bench_z),
			Vector3(0.0, 0.0, bench_z), Vector3(11.0, 0.0, bench_z), Vector3(-11.0, 0.0, bench_z)]
	for seat: Vector3 in view.some(view.place.benches, seats):
		view.bench(seat)
	# The store, its door towards the pitch.
	var colours := view.plaster()
	var store := -_side
	var width := 7.5
	var from := -11.5
	YardScenery.shed(view, Vector3(store * (view.east - 5.6), 0.0, from if store > 0.0
			else from + width), -store * PI * 0.5, width, 4.6, 3.3, 1.7,
			colours[rng.randi_range(0, colours.size() - 1)], YardScenery.Roof.RIDGE, 1)
	var more := YardScenery.shuffled(view, ["crates", "drums", "pallets", "coils"])
	for i in more.size():
		_landed(view, more[i], Vector3(store * (view.east - 2.4 + rng.randf_range(-0.4, 0.4)), 0.0,
				-1.2 + i * 3.6 + rng.randf_range(-0.4, 0.4)), store * PI * 0.5)
	# Containers, two high at most, beside the goal at the other end.
	var paints := _container_paints(view)
	for i in 3:
		var foot := Vector3(_side * (view.east - 2.5), 0.0, -9.6 + i * 6.5)
		for level in rng.randi_range(1, 2):
			YardScenery.container(view.prop_builder, foot + Vector3(rng.randf_range(-0.08, 0.08),
					level * 2.59, rng.randf_range(-0.1, 0.1)),
					PI * 0.5 + rng.randf_range(-0.02, 0.02), paints[(i * 2 + level) % paints.size()])


## Something that was landed on the quay.
func _landed(view: StadiumView, kind: String, at: Vector3, turn := 0.0) -> void:
	var rng := view.rng
	match kind:
		"crates":
			YardScenery.crates(view, at, turn + rng.randf_range(-0.2, 0.2), rng.randi_range(2, 3))
		"coils":
			coil(view, at + Vector3(-0.5, 0.0, 0.0).rotated(Vector3.UP, turn), 0.5)
			coil(view, at + Vector3(0.6, 0.0, 0.2).rotated(Vector3.UP, turn), 0.38)
		"drums":
			YardScenery.drums(view, at, rng.randi_range(2, 3), 2, view.place.accent
					if rng.randf() < 0.5 else Color(0.2, 0.36, 0.5))
		"boxes":
			boxes(view, at, turn + rng.randf_range(-0.2, 0.2))
		"pallets":
			YardScenery.pallets(view, at, turn + rng.randf_range(-0.15, 0.15),
					rng.randi_range(2, 5), view.place.accent.darkened(0.15))


func _build_ends(view: StadiumView) -> void:
	var rng := view.rng
	var colours := view.plaster()
	var store := -_side
	# The warehouse at the end of the store, its gable towards the water.
	var front := view.east + 3.4
	var from := view.far + 9.5
	var length := rng.randf_range(27.0, 31.0)
	YardScenery.shed(view, Vector3(store * front, 0.0, from if store > 0.0 else from + length),
			-store * PI * 0.5, length, 17.0, rng.randf_range(6.4, 7.2), rng.randf_range(3.0, 3.6),
			colours[rng.randi_range(0, colours.size() - 1)], YardScenery.Roof.RIDGE, 3)
	YardScenery.shed(view, Vector3(store * (front + 21.0) - 13.0, 0.0, view.far + 12.0), 0.0, 26.0,
			22.0, 6.0, 3.0, colours[rng.randi_range(0, colours.size() - 1)],
			YardScenery.Roof.SAW_TOOTH, 2)
	for i in 3:
		YardScenery.pallets(view, Vector3(store * (front + 6.0 + i * 1.7), 0.0, view.far + 6.6),
				rng.randf_range(-0.2, 0.2), rng.randi_range(2, 6), view.place.accent.darkened(0.2))
	YardScenery.crates(view, Vector3(store * (front + 13.0), 0.0, view.far + 6.4), 0.2, 3)
	# Containers beyond the landmark.
	var paints := _container_paints(view)
	var number := 0
	for column in 2:
		for row in 8:
			var height := rng.randi_range(0, 3)
			var at := Vector3(_side * (view.east + 19.5 + column * 6.6), 0.0,
					view.far + 4.6 + row * 2.85)
			for level in height:
				YardScenery.container(view.house_builder, at + Vector3(rng.randf_range(-0.1, 0.1),
						level * 2.59, 0.0), rng.randf_range(-0.02, 0.02),
						paints[number % paints.size()], false)
				number += 1
	if view.place.landmark == GroundData.Landmark.NONE:
		for i in 2:
			var at := Vector3(_side * (view.east + 5.0 + i * 6.4), 0.0, view.far + 6.0 + i * 3.0)
			for level in 2 - i:
				YardScenery.container(view.prop_builder, at + Vector3.UP * level * 2.59,
						rng.randf_range(-0.03, 0.03), paints[(i + level) % paints.size()])
	YardScenery.cabin(view, Vector3(_side * (view.east + 8.0), 0.0, 11.0), -_side * PI * 0.5)


func _build_near_side(view: StadiumView) -> void:
	var rng := view.rng
	var colours := view.plaster()
	var front := view.near + StadiumView.STREET_WIDTH + StadiumView.PAVEMENT_WIDTH
	var right := 78.0
	var number := 0
	while right > -56.0:
		var width := rng.randf_range(28.0, 36.0)
		YardScenery.shed(view, Vector3(right, 0.0, front), PI, width, rng.randf_range(18.0, 22.0),
				rng.randf_range(6.2, 7.4), rng.randf_range(2.6, 3.4),
				colours[rng.randi_range(0, colours.size() - 1)],
				(number + 2) % 3 as YardScenery.Roof, roundi(width / 10.0))
		right -= width + rng.randf_range(3.0, 6.0)
		number += 1
	for x: float in [-63.0, -45.0, -27.0, 27.0, 45.0, 63.0]:
		view.street_lamp(Vector3(x, 0.0, front - 1.6), Vector3(0.0, 0.0, -1.0))
	view.row(Vector3(140.0, 0.0, front + 36.0), PI, 280.0, 3, 5, false)
	view.row(Vector3(118.0, 0.0, view.far + 9.0), -PI * 0.5, front + 36.0 - view.far - 9.0, 3, 5,
			false)
	view.row(Vector3(-118.0, 0.0, front + 36.0), PI * 0.5, front + 36.0 - view.far - 9.0, 3, 5,
			false)
	for end: float in [-1.0, 1.0]:
		for i in 2:
			var width := rng.randf_range(20.0, 26.0)
			var from := view.far + 14.0 + i * 31.0
			YardScenery.shed(view, Vector3(end * 84.0, 0.0, from if end > 0.0 else from + width),
					-end * PI * 0.5, width, rng.randf_range(18.0, 24.0), rng.randf_range(6.0, 7.5),
					rng.randf_range(2.6, 3.4), colours[rng.randi_range(0, colours.size() - 1)],
					rng.randi_range(0, 2) as YardScenery.Roof, 0, false)


## The quay across the basin, with its sheds, cranes and the town behind.
func _build_far_shore(view: StadiumView) -> void:
	var rng := view.rng
	var colours := view.plaster()
	var shore := view.far - BASIN
	coping(view, Vector3(160.0, 0.0, shore - 0.45), Vector3(-160.0, 0.0, shore - 0.45))
	var left := -132.0
	while left < 110.0:
		var width := rng.randf_range(26.0, 38.0)
		var near := absf(left + width * 0.5) < 70.0
		YardScenery.shed(view, Vector3(left, 0.0, shore - 8.0), 0.0, width,
				rng.randf_range(18.0, 24.0), rng.randf_range(6.5, 8.5), rng.randf_range(2.8, 3.8),
				colours[rng.randi_range(0, colours.size() - 1)],
				rng.randi_range(0, 2) as YardScenery.Roof, roundi(width / 11.0) if near else 0,
				near)
		left += width + rng.randf_range(4.0, 9.0)
	var paints := _container_paints(view)
	for i in 10:
		var at := Vector3(-90.0 + i * 19.0 + rng.randf_range(-4.0, 4.0), 0.0, shore - 4.0)
		for level in rng.randi_range(0, 2):
			YardScenery.container(view.house_builder, at + Vector3.UP * level * 2.59,
					rng.randf_range(-0.05, 0.05), paints[(i + level) % paints.size()], false)
	for x: float in [-52.0, 61.0]:
		dock_crane(view, Vector3(x + rng.randf_range(-6.0, 6.0), 0.0, shore - 3.2),
				rng.randf_range(-0.5, 0.5))
	for x: float in [-70.0, -35.0, 0.0, 35.0, 70.0]:
		view.pool(Vector3(x, 0.0, shore - 4.0), 12.0)
	view.row(Vector3(-140.0, 0.0, shore - 46.0), 0.0, 280.0, 4, 7, false)


func _build_vehicles_and_trees(view: StadiumView) -> void:
	var rng := view.rng
	var store := -_side
	var kerb := view.near + 1.15
	var across := view.near + StadiumView.STREET_WIDTH - 1.15
	var spots: Array[Array] = [
		[Vector3(-13.0, 0.0, kerb), 0.0, "car"],
		[Vector3(_side * (view.east + 12.0), 0.0, 2.0), PI * 0.5, "car"],
		[Vector3(21.0, 0.0, across), PI, "car"],
		[Vector3(_side * (view.east + 6.0), 0.0, -0.5), _side * PI * 0.5 + PI * 0.5, "lorry"],
		[Vector3(-34.0, 0.0, across), PI, "car"],
		[Vector3(6.0, 0.0, kerb), 0.0, "car"],
		[Vector3(store * (view.east + 1.6), 0.0, view.far + 4.4), PI * 0.5, "van"],
		[Vector3(40.0, 0.0, kerb), 0.0, "car"],
		[Vector3(_side * (view.east + 15.0), 0.0, 2.4), PI * 0.5, "car"],
		[Vector3(-2.0, 0.0, across), PI, "car"],
		[Vector3(-46.0, 0.0, kerb), 0.0, "car"],
		[Vector3(_side * (view.east + 12.4), 0.0, 9.0), PI * 0.5, "van"],
		[Vector3(30.0, 0.0, across), PI, "car"],
		[Vector3(-22.0, 0.0, across), PI, "car"],
	]
	YardScenery.park(view, spots)
	var pavement := view.near + StadiumView.STREET_WIDTH + 1.0
	var sites: Array[Vector3] = [
		Vector3(-36.0, 0.0, pavement), Vector3(36.0, 0.0, pavement),
		Vector3(store * (view.east - 5.2), 0.0, 11.0), Vector3(-54.0, 0.0, pavement),
		Vector3(54.0, 0.0, pavement), Vector3(_side * (view.east - 5.4), 0.0, 13.0),
		Vector3(store * (view.east - 5.2), 0.0, -15.6), Vector3(-72.0, 0.0, pavement),
		Vector3(72.0, 0.0, pavement), Vector3(-27.0, 0.0, pavement),
		Vector3(27.0, 0.0, pavement), Vector3(store * (view.east + 2.0), 0.0, view.far + 7.0),
		Vector3(-45.0, 0.0, pavement), Vector3(45.0, 0.0, pavement),
		Vector3(_side * (view.east + 3.0), 0.0, 16.0), Vector3(store * (view.east - 5.2), 0.0, 4.0),
		Vector3(-63.0, 0.0, pavement), Vector3(63.0, 0.0, pavement),
		Vector3(_side * (view.east - 5.4), 0.0, -15.6), Vector3(store * (view.east + 2.2), 0.0, 14.0)]
	for site: Vector3 in view.some(view.place.trees, sites):
		view.tree(site + Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3)),
				rng.randf_range(4.0, 5.2))


func _container_paints(view: StadiumView) -> Array:
	var paints: Array = [view.place.accent, view.place.accent.darkened(0.25)]
	paints.append_array(YardScenery.CONTAINER_PAINT)
	return YardScenery.shuffled(view, paints)


# --- for every place by the water ---------------------------------------------------------

## The stones along the edge of a quay, from `from` to `to`. The water is on
## the left of somebody who walks that way.
static func coping(view: StadiumView, from: Vector3, to: Vector3) -> void:
	var builder := view.house_builder
	var length := from.distance_to(to)
	var along := (to - from) / length
	builder.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), from)
	builder.box_between(Vector3(0.0, -0.01, -0.2), Vector3(length, 0.24, 0.45), COPING,
			COPING.lightened(0.08))
	builder.transform = Transform3D.IDENTITY


## A bollard of cast iron to make a boat fast to.
static func bollard(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis.IDENTITY, at)
	var rings: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(0.0, 0.21, 0.21, IRON),
		MeshBuilder.Ring.new(0.1, 0.15, 0.15, IRON),
		MeshBuilder.Ring.new(0.42, 0.13, 0.13, IRON.lightened(0.1)),
		MeshBuilder.Ring.new(0.5, 0.23, 0.23, IRON.lightened(0.1)),
		MeshBuilder.Ring.new(0.62, 0.2, 0.2, IRON.lightened(0.16))]
	builder.loft(rings, 8)
	builder.transform = Transform3D.IDENTITY


## A railing from `from` to `to` on the ground: posts and two rails.
static func railing(view: StadiumView, from: Vector3, to: Vector3, colour: Color,
		height := 1.05) -> void:
	var builder := view.prop_builder
	var length := from.distance_to(to)
	if length < 0.3:
		return
	var along := (to - from) / length
	builder.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), from)
	var posts := maxi(1, roundi(length / 2.2))
	for i in posts + 1:
		builder.box(Vector3(length * i / posts, height * 0.5, 0.0), Vector3(0.07, height, 0.07),
				colour)
	builder.box(Vector3(length * 0.5, height, 0.0), Vector3(length + 0.1, 0.07, 0.09), colour)
	builder.box(Vector3(length * 0.5, height * 0.52, 0.0), Vector3(length, 0.045, 0.045), colour)
	builder.transform = Transform3D.IDENTITY


## The hull of a boat at the transform of `builder`, its bow towards
## positive x. `stations` are its cross-sections from stern to bow: where
## along the boat, half its width there, and how high its side stands out of
## the water. Up to `band` the hull is `low`, above that `paint`; the deck
## lies `drop` under the top of the side.
static func hull(builder: MeshBuilder, stations: Array[Vector3], low: Color, paint: Color,
		deck: Color, band: float, drop: float) -> void:
	for i in stations.size() - 1:
		var a := stations[i]
		var b := stations[i + 1]
		for side: float in [-1.0, 1.0]:
			var from := Vector3(a.x, -0.05, side * a.y)
			var to := Vector3(b.x, -0.05, side * b.y)
			_plank(builder, from, to, band, band, low, side < 0.0)
			from.y = band
			to.y = band
			_plank(builder, from, to, a.z, b.z, paint, side < 0.0)
			if drop > 0.0:
				from = Vector3(a.x, a.z - drop, side * maxf(a.y - 0.09, 0.0))
				to = Vector3(b.x, b.z - drop, side * maxf(b.y - 0.09, 0.0))
				_plank(builder, from, to, a.z, b.z, paint.darkened(0.25), side > 0.0)
		builder.quad(Vector3(a.x, a.z - drop, a.y), Vector3(b.x, b.z - drop, b.y),
				Vector3(b.x, b.z - drop, -b.y), Vector3(a.x, a.z - drop, -a.y), deck)
	var stern := stations[0]
	if stern.y > 0.0:
		builder.quad(Vector3(stern.x, -0.05, -stern.y), Vector3(stern.x, -0.05, stern.y),
				Vector3(stern.x, stern.z, stern.y), Vector3(stern.x, stern.z, -stern.y),
				paint.darkened(0.1))
		if drop > 0.0:
			builder.quad(Vector3(stern.x + 0.09, stern.z - drop, stern.y),
					Vector3(stern.x + 0.09, stern.z - drop, -stern.y),
					Vector3(stern.x, stern.z, -stern.y), Vector3(stern.x, stern.z, stern.y),
					paint.darkened(0.25))
	var bow := stations[-1]
	if bow.y > 0.0:
		builder.quad(Vector3(bow.x, -0.05, bow.y), Vector3(bow.x, -0.05, -bow.y),
				Vector3(bow.x, bow.z, -bow.y), Vector3(bow.x, bow.z, bow.y), paint)


## A strip of a boat's side between two cross-sections: it stands on the
## line from `from` to `to` and reaches up to `from_top` and `to_top`.
static func _plank(builder: MeshBuilder, from: Vector3, to: Vector3, from_top: float,
		to_top: float, colour: Color, flip: bool) -> void:
	var c := Vector3(to.x, to_top, to.z)
	var d := Vector3(from.x, from_top, from.z)
	if flip:
		builder.quad(to, from, d, c, colour)
	else:
		builder.quad(from, to, c, d, colour)


## A barge on the water at `at`, its bow towards positive x unless it is
## turned: hatches over the hold, a wheelhouse aft and a lamp on a mast.
static func barge(view: StadiumView, at: Vector3, turn: float, length: float, paint: Color,
		trim: Color) -> void:
	var builder := view.house_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var half := length * 0.5
	var beam := 2.6
	var stations: Array[Vector3] = [
		Vector3(-half, beam * 0.7, 1.2), Vector3(-half + 1.3, beam, 1.02),
		Vector3(half - 4.6, beam, 1.02), Vector3(half - 2.3, beam * 0.82, 1.14),
		Vector3(half - 0.7, beam * 0.45, 1.3), Vector3(half, 0.0, 1.4)]
	hull(builder, stations, TARRED, paint, DECK, 0.42, 0.24)
	# The hold, with a row of hatch covers.
	var hold_from := -half + 6.6
	var hold_to := half - 5.4
	builder.box_between(Vector3(hold_from, 0.78, -beam + 0.62), Vector3(hold_to, 1.22, beam - 0.62),
			paint.darkened(0.35))
	var covers := maxi(2, roundi((hold_to - hold_from) / 4.2))
	var cover := (hold_to - hold_from) / covers
	var canvas := Color(0.42, 0.47, 0.42).lerp(trim, 0.2)
	for i in covers:
		var from := hold_from + i * cover + 0.07
		builder.box_between(Vector3(from, 1.22, -beam + 0.5),
				Vector3(from + cover - 0.14, 1.38 + (0.07 if i % 2 == 0 else 0.0), beam - 0.5),
				canvas.darkened(0.08 * (i % 2)), canvas.lightened(0.1))
	# The wheelhouse, with windows all round.
	var aft := -half + 1.9
	builder.box_between(Vector3(aft, 0.78, -1.7), Vector3(aft + 3.5, 3.05, 1.7), CABIN)
	builder.box_between(Vector3(aft - 0.25, 3.05, -1.95), Vector3(aft + 3.8, 3.2, 1.95), trim,
			trim.lightened(0.1))
	var lit := view.rng.randf_range(StadiumView.LIT_GLASS_FIRST, 0.45)
	YardScenery.pane(builder, Vector3(aft + 3.51, 2.05, 1.5), Vector3(aft + 3.51, 2.05, -1.5), 0.75,
			StadiumView.GLASS, lit)
	YardScenery.pane(builder, Vector3(aft + 0.4, 2.05, 1.71), Vector3(aft + 3.2, 2.05, 1.71), 0.75,
			StadiumView.GLASS, lit)
	YardScenery.pane(builder, Vector3(aft + 3.2, 2.05, -1.71), Vector3(aft + 0.4, 2.05, -1.71), 0.75,
			StadiumView.GLASS, lit)
	builder.bar(Vector3(aft + 0.8, 3.2, 0.0), Vector3(aft + 0.8, 4.3, 0.0), 0.3, trim, 8)
	builder.bar(Vector3(aft + 0.8, 4.3, 0.0), Vector3(aft + 0.8, 4.5, 0.0), 0.31, TARRED, 8)
	# A mast with a lamp in the bow, and bitts fore and aft.
	var fore := half - 2.9
	builder.bar(Vector3(fore, 0.9, 0.0), Vector3(fore, 3.6, 0.0), 0.06, CABIN, 5)
	builder.mark = StadiumView.LAMP_GLASS
	builder.ellipsoid(Vector3(fore, 3.7, 0.0), Vector3(0.14, 0.14, 0.14), 6, 3, Color.WHITE)
	builder.mark = 1.0
	for x: float in [-half + 0.9, half - 1.7]:
		for z: float in [-1.0, 1.0]:
			var reach := beam * (0.55 if x > 0.0 else 0.62)
			builder.bar(Vector3(x, 0.8, z * reach), Vector3(x, 1.25, z * reach), 0.09, IRON, 6)
	# Old tyres hang along both sides.
	for i in 4:
		var x := -half + 3.0 + i * (length - 9.0) / 3.0
		for z: float in [-1.0, 1.0]:
			builder.bar(Vector3(x, 0.52, z * (beam - 0.02)), Vector3(x, 0.52, z * (beam + 0.2)), 0.32,
					Color(0.09, 0.09, 0.1), 8)
	builder.transform = Transform3D.IDENTITY


## A launch with a small cabin, its bow towards positive x unless it is
## turned.
static func launch(view: StadiumView, at: Vector3, turn: float, paint: Color,
		trim: Color) -> void:
	var builder := view.house_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var stations: Array[Vector3] = [
		Vector3(-3.6, 0.95, 0.74), Vector3(-2.9, 1.25, 0.72), Vector3(0.9, 1.25, 0.8),
		Vector3(2.4, 0.86, 0.94), Vector3(3.3, 0.36, 1.06), Vector3(3.65, 0.0, 1.12)]
	hull(builder, stations, paint.darkened(0.45), paint, PLANKS, 0.3, 0.2)
	builder.box_between(Vector3(-0.7, 0.55, -0.85), Vector3(1.5, 1.7, 0.85), CABIN)
	builder.box_between(Vector3(-0.9, 1.7, -0.98), Vector3(1.7, 1.8, 0.98), trim,
			trim.lightened(0.1))
	var lit := view.rng.randf_range(StadiumView.LIT_GLASS_FIRST, StadiumView.LIT_GLASS_LAST)
	YardScenery.pane(builder, Vector3(1.51, 1.05, 0.7), Vector3(1.51, 1.05, -0.7), 0.5,
			StadiumView.GLASS, lit)
	YardScenery.pane(builder, Vector3(-0.4, 1.05, 0.86), Vector3(1.3, 1.05, 0.86), 0.5,
			StadiumView.GLASS, lit)
	YardScenery.pane(builder, Vector3(1.3, 1.05, -0.86), Vector3(-0.4, 1.05, -0.86), 0.5,
			StadiumView.GLASS, lit)
	builder.box_between(Vector3(-2.7, 0.5, -0.5), Vector3(-1.6, 0.95, 0.5), trim.darkened(0.2))
	builder.bar(Vector3(0.2, 1.8, 0.0), Vector3(0.2, 2.9, 0.0), 0.035, CABIN, 5)
	builder.transform = Transform3D.IDENTITY


## An open rowing boat, its bow towards positive x unless it is turned.
static func dinghy(view: StadiumView, at: Vector3, turn: float, paint: Color) -> void:
	var builder := view.house_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var stations: Array[Vector3] = [
		Vector3(-1.9, 0.6, 0.5), Vector3(-1.2, 0.75, 0.48), Vector3(0.5, 0.75, 0.5),
		Vector3(1.4, 0.5, 0.56), Vector3(1.95, 0.0, 0.62)]
	hull(builder, stations, paint.darkened(0.3), paint, PLANKS.darkened(0.15), 0.18, 0.3)
	for x: float in [-1.0, 0.3]:
		builder.box(Vector3(x, 0.36, 0.0), Vector3(0.28, 0.04, 1.42), PLANKS)
	builder.transform = Transform3D.IDENTITY


## A wooden jetty on piles from `from` at the quay out to `to`.
static func jetty(view: StadiumView, from: Vector3, to: Vector3, width: float) -> void:
	var builder := view.prop_builder
	var length := from.distance_to(to)
	var along := (to - from) / length
	builder.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), from)
	var half := width * 0.5
	builder.box_between(Vector3(0.0, 0.2, -half), Vector3(length, 0.34, half), PLANKS.darkened(0.2),
			PLANKS)
	var boards := floori(length / 0.6)
	for i in boards:
		var x := (i + 0.5) * length / boards
		builder.quad(Vector3(x - 0.02, 0.343, half), Vector3(x + 0.02, 0.343, half),
				Vector3(x + 0.02, 0.343, -half), Vector3(x - 0.02, 0.343, -half),
				PLANKS.darkened(0.3))
	var piles := maxi(2, roundi(length / 3.2))
	for i in piles + 1:
		var x := maxf(0.9, length * i / piles - 0.15)
		for side: float in [-1.0, 1.0]:
			builder.bar(Vector3(x, -0.05, side * (half + 0.1)), Vector3(x, 0.9, side * (half + 0.1)),
					0.13, PILE, 6)
	builder.transform = Transform3D.IDENTITY


## A coil of rope lying on the ground.
static func coil(view: StadiumView, at: Vector3, radius: float) -> void:
	var builder := view.prop_builder
	builder.bar(at, at + Vector3.UP * 0.17, radius, ROPE, 9)
	builder.bar(at + Vector3.UP * 0.17, at + Vector3.UP * 0.175, radius * 0.45,
			ROPE.darkened(0.5), 7)


## Flat boxes for the catch, in stacks.
static func boxes(view: StadiumView, at: Vector3, turn: float) -> void:
	var builder := view.prop_builder
	var rng := view.rng
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var paints: Array[Color] = [Color(0.25, 0.42, 0.62), Color(0.86, 0.5, 0.2),
			view.place.accent.lightened(0.1), Color(0.85, 0.84, 0.8)]
	for stack in 3:
		var colour := paints[rng.randi_range(0, paints.size() - 1)]
		for level in rng.randi_range(1, 4):
			builder.box(Vector3(-0.9 + stack * 0.9 + rng.randf_range(-0.03, 0.03),
					0.11 + level * 0.22, rng.randf_range(-0.04, 0.04)), Vector3(0.8, 0.2, 0.55),
					colour.darkened(0.06 * (level % 2)), colour.darkened(0.3))
	builder.transform = Transform3D.IDENTITY


## A buoy with a light on top.
static func buoy(view: StadiumView, at: Vector3, colour: Color) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis.IDENTITY, at)
	var rings: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(-0.05, 0.5, 0.5, colour),
		MeshBuilder.Ring.new(0.45, 0.5, 0.5, colour.lightened(0.08)),
		MeshBuilder.Ring.new(1.7, 0.1, 0.1, colour)]
	builder.loft(rings, 8)
	builder.mark = StadiumView.LAMP_GLASS
	builder.ellipsoid(Vector3(0.0, 1.85, 0.0), Vector3(0.15, 0.15, 0.15), 6, 3, Color.WHITE)
	builder.mark = 1.0
	builder.transform = Transform3D.IDENTITY


## A crane on a portal, as they stand along a quay far away.
static func dock_crane(view: StadiumView, at: Vector3, turn: float) -> void:
	var builder := view.house_builder
	var steel := Color(0.36, 0.42, 0.46)
	builder.transform = Transform3D(Basis.IDENTITY, at)
	for x: float in [-3.5, 3.5]:
		for z: float in [-3.0, 3.0]:
			builder.bar(Vector3(x, 0.0, z), Vector3(x * 0.7, 10.0, z * 0.7), 0.3, steel, 4)
	builder.box_between(Vector3(-3.0, 10.0, -2.6), Vector3(3.0, 10.6, 2.6), steel.darkened(0.1))
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at + Vector3.UP * 10.6)
	builder.box_between(Vector3(-2.2, 0.0, -1.6), Vector3(2.0, 3.2, 1.6), steel.lightened(0.15),
			steel.darkened(0.2))
	builder.bar(Vector3(1.6, 2.4, 0.0), Vector3(1.6, 22.0, 13.0), 0.28, steel, 4, 0.14)
	builder.bar(Vector3(-1.4, 3.2, 0.0), Vector3(-1.4, 11.0, 0.0), 0.2, steel, 4)
	builder.bar(Vector3(-1.4, 11.0, 0.0), Vector3(1.6, 22.0, 13.0), 0.06, steel.darkened(0.2), 3)
	builder.bar(Vector3(1.6, 22.0, 13.0), Vector3(1.6, 9.0, 13.0), 0.04, steel.darkened(0.3), 3)
	builder.transform = Transform3D.IDENTITY
