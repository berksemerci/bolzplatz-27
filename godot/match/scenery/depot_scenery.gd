# SPDX-License-Identifier: GPL-2.0-or-later
class_name DepotScenery
extends GroundScenery
## A tram depot: where the far street would be, two tracks run past the cage
## under their overhead wire, with trams standing on them. Behind them the
## long depot shed with a gate for every track that curves into it. Streets
## with houses run past the other three sides.

const SETTS := Color(0.57, 0.55, 0.51)
const CONCRETE := Color(0.63, 0.62, 0.59)
const IRON := Color(0.2, 0.2, 0.22)
const BAND := Color(0.93, 0.9, 0.82)
const SHED_WIDTH := 88.0
const SHED_DEPTH := 26.0
const GATES := 8
const GAUGE := 0.72
const WIRE_HEIGHT := 5.5

## The line that runs through, the siding beside it and the front of the
## shed.
var _line := 0.0
var _siding := 0.0
var _front := 0.0
var _side := 1.0


func build(view: StadiumView) -> void:
	_side = 1.0 if view.rng.randf() < 0.5 else -1.0
	_line = view.far - 2.3
	_siding = view.far - 5.7
	_front = view.far - 12.0
	view.streets = [false, true, true, true]
	view.island_floor = StadiumView.Floor.SETTS
	view.island_colour = SETTS
	view.island_kerb = true
	view.add_patch(Vector2(0.0, (view.far + _front) * 0.5 - 0.05),
			Vector2(260.0, (view.far - _front) * 0.5 - 0.05), StadiumView.Floor.HARD, CONCRETE)
	_build_shed(view)
	_build_tracks(view)
	_build_wire(view)
	_build_trams(view)
	_build_houses(view)
	_build_island(view)
	_build_cars_and_trees(view)
	Landmarks.build(view, Vector3(-_side * 22.0, 0.0, _front - SHED_DEPTH - 16.0))


## Where the gates of the shed are, along x.
func _gates() -> Array[float]:
	var bays := maxi(2, roundi(SHED_WIDTH / 4.4))
	var found: Array[float] = []
	for i in GATES:
		found.append(-SHED_WIDTH * 0.5
				+ (floori((i + 0.5) * bays / GATES) + 0.5) * SHED_WIDTH / bays)
	return found


func _build_shed(view: StadiumView) -> void:
	var rng := view.rng
	var colours := view.plaster()
	YardScenery.shed(view, Vector3(-SHED_WIDTH * 0.5, 0.0, _front), 0.0, SHED_WIDTH, SHED_DEPTH,
			7.2, 3.0, colours[rng.randi_range(0, colours.size() - 1)], YardScenery.Roof.GABLE,
			GATES)
	# Workshops beside it and behind it.
	for end: float in [-1.0, 1.0]:
		var width := rng.randf_range(24.0, 30.0)
		var from := end * (SHED_WIDTH * 0.5 + 5.0)
		YardScenery.shed(view, Vector3(from if end > 0.0 else from - width, 0.0, _front - 1.5),
				0.0, width, rng.randf_range(16.0, 20.0), rng.randf_range(5.4, 6.4), 2.8,
				colours[rng.randi_range(0, colours.size() - 1)], YardScenery.Roof.SAW_TOOTH, 2)
	var right := 60.0
	while right > -50.0:
		var width := rng.randf_range(24.0, 34.0)
		var roof := rng.randi_range(0, 2) as YardScenery.Roof
		YardScenery.shed(view, Vector3(right - width, 0.0, _front - SHED_DEPTH - 8.0), 0.0, width,
				rng.randf_range(15.0, 20.0), rng.randf_range(5.0, 6.5), rng.randf_range(2.4, 3.2),
				colours[rng.randi_range(0, colours.size() - 1)], roof, 0, false)
		right -= width + rng.randf_range(3.0, 6.0)


## Rails set in the ground: the line, the siding and a track from every gate
## that curves into the siding.
func _build_tracks(view: StadiumView) -> void:
	var builder := view.house_builder
	for z: float in [_line, _siding]:
		var reach := 150.0 if z == _line else 56.0
		for rail: float in [-GAUGE, GAUGE]:
			builder.box_between(Vector3(-reach, -0.01, z + rail - 0.04),
					Vector3(reach, 0.03, z + rail + 0.04), IRON)
	for end: float in [-1.0, 1.0]:
		builder.box(Vector3(end * 56.4, 0.4, _siding), Vector3(0.5, 0.8, 2.2), IRON,
				Color(0.72, 0.2, 0.16))
	var radius := 3.4
	var turn_at := _siding - radius
	for x: float in _gates():
		var way := -signf(x)
		for rail: float in [-GAUGE, GAUGE]:
			builder.box_between(Vector3(x + rail - 0.04, -0.01, _front),
					Vector3(x + rail + 0.04, 0.03, turn_at), IRON)
			var centre := Vector3(x + way * radius, 0.01, turn_at)
			var reach := radius + rail * way
			var last := centre + Vector3(-way * reach, 0.0, 0.0)
			for step in range(1, 5):
				var angle := PI * 0.5 * step / 4.0
				var next := centre + Vector3(-way * cos(angle), 0.0, sin(angle)) * reach
				builder.bar(last, next, 0.04, IRON, 4)
				last = next


## Poles on both sides of the tracks with a wire across, and the wire the
## trams run under.
func _build_wire(view: StadiumView) -> void:
	var builder := view.prop_builder
	var near := view.far - 0.5
	var away := _siding - 2.0
	for i in 9:
		var x := -68.0 + i * 17.0
		for z: float in [near, away]:
			builder.bar(Vector3(x, 0.0, z), Vector3(x, WIRE_HEIGHT + 0.7, z), 0.09, IRON, 6, 0.06)
		builder.bar(Vector3(x, WIRE_HEIGHT + 0.5, near), Vector3(x, WIRE_HEIGHT + 0.5, away), 0.02,
				IRON, 3)
	for z: float in [_line, _siding]:
		var reach := 150.0 if z == _line else 64.0
		builder.bar(Vector3(-reach, WIRE_HEIGHT, z), Vector3(reach, WIRE_HEIGHT, z), 0.02, IRON, 3)
	for x: float in [-24.0, -8.0, 8.0, 24.0, -48.0, 48.0]:
		view.street_lamp(Vector3(x, 0.0, view.far + 0.7), Vector3(0.0, 0.0, -1.0))


func _build_trams(view: StadiumView) -> void:
	var rng := view.rng
	var paint := view.place.accent
	tram(view, Vector3(-_side * rng.randf_range(4.0, 12.0), 0.0, _line),
			0.0 if rng.randf() < 0.5 else PI, paint, BAND)
	tram(view, Vector3(_side * rng.randf_range(15.0, 20.0), 0.0, _siding), 0.0, paint, BAND)
	if rng.randf() < 0.7:
		tram(view, Vector3(-_side * rng.randf_range(27.0, 34.0), 0.0, _siding), PI,
				paint.darkened(0.3).lerp(Color(0.3, 0.36, 0.3), 0.4), BAND.darkened(0.1))
	if rng.randf() < 0.5:
		tram(view, Vector3(_side * rng.randf_range(70.0, 90.0), 0.0, _line), 0.0, paint, BAND)


func _build_houses(view: StadiumView) -> void:
	var back := StadiumView.STREET_WIDTH + StadiumView.PAVEMENT_WIDTH
	var near_front := view.near + back
	var side_front := view.east + back
	var gap := StadiumView.PAVEMENT_WIDTH * 2.0 + StadiumView.STREET_WIDTH
	var far_end := view.far + 2.5
	var length := near_front - gap - far_end
	view.row(Vector3(side_front, 0.0, far_end), -PI * 0.5, length, 3, 5, true)
	view.row(Vector3(-side_front, 0.0, far_end + length), PI * 0.5, length, 3, 5, true)
	view.row(Vector3(side_front + 56.0, 0.0, near_front), PI, (side_front + 56.0) * 2.0,
			3, 5, false)
	view.row(Vector3(-130.0, 0.0, _front - SHED_DEPTH - 44.0), 0.0, 260.0, 4, 7, false)
	view.row(Vector3(side_front + 38.0, 0.0, far_end), -PI * 0.5, 60.0 - far_end, 4, 6, false)
	view.row(Vector3(-side_front - 38.0, 0.0, 60.0), PI * 0.5, 60.0 - far_end, 4, 6, false)
	for end: float in [-1.0, 1.0]:
		for z: float in [-12.0, 6.0]:
			view.street_lamp(Vector3(end * (view.east + StadiumView.STREET_WIDTH + 0.7), 0.0, z),
					Vector3(-end, 0.0, 0.0))


## What stands on the island: a shelter to wait for the tram in, benches,
## hedges at the ends.
func _build_island(view: StadiumView) -> void:
	_build_shelter(view, Vector3(_side * 14.5, 0.0, view.far + 1.5))
	var z := -view.cage.y - 2.1
	var seats: Array[float] = [-20.0, 9.5, -9.5, 20.0, 0.0, -14.8]
	for x: float in view.some(view.place.benches, seats):
		view.bench(Vector3(x, 0.0, z))
	for end: float in [-1.0, 1.0]:
		view.add_lawn(Vector2(end * (view.cage.x + view.east + 1.8) * 0.5, 0.0),
				Vector2((view.east - view.cage.x - 3.4) * 0.5, view.cage.y - 1.0))
		view.hedge(Vector3(end * 2.5, 0.0, view.near - 1.6),
				Vector3(end * (view.east - 1.6), 0.7, view.near - 1.0))


## A roof on posts with panes of glass at its back and a bench under it. It
## looks at the tracks.
func _build_shelter(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, PI), at)
	var paint := view.place.accent.darkened(0.2)
	for x: float in [-2.2, 0.0, 2.2]:
		builder.bar(Vector3(x, 0.0, -0.6), Vector3(x, 2.4, -0.6), 0.05, paint, 5)
	builder.box(Vector3(0.0, 2.45, 0.0), Vector3(5.0, 0.1, 1.7), paint, StadiumView.METAL)
	YardScenery.pane(builder, Vector3(2.2, 0.5, -0.6), Vector3(-2.2, 0.5, -0.6), 1.7,
			StadiumView.GLASS.lightened(0.35))
	YardScenery.pane(builder, Vector3(-2.2, 0.5, -0.62), Vector3(2.2, 0.5, -0.62), 1.7,
			StadiumView.GLASS.lightened(0.35))
	builder.box(Vector3(0.0, 0.46, -0.3), Vector3(3.6, 0.06, 0.4), StadiumView.WOOD)
	for x: float in [-1.6, 1.6]:
		builder.box(Vector3(x, 0.22, -0.3), Vector3(0.07, 0.44, 0.36), StadiumView.METAL)
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(Vector3(0.0, 2.38, 0.0), Vector3(1.6, 0.05, 0.2), Color.WHITE)
	builder.mark = 1.0
	view.pool(builder.transform * Vector3(0.0, 0.0, 0.6), 7.0)
	builder.transform = Transform3D.IDENTITY


func _build_cars_and_trees(view: StadiumView) -> void:
	var rng := view.rng
	var kerb := view.near + StadiumView.STREET_WIDTH - 1.15
	var spots: Array[Array] = [
		[Vector3(-18.0, 0.0, kerb), PI, "car"],
		[Vector3(view.east + 1.15, 0.0, 3.0), PI * 0.5, "car"],
		[Vector3(9.0, 0.0, kerb), PI, "car"],
		[Vector3(-view.east - 1.15, 0.0, -7.0), -PI * 0.5, "van"],
		[Vector3(27.0, 0.0, kerb), PI, "car"],
		[Vector3(-34.0, 0.0, kerb), PI, "car"],
		[Vector3(view.east + 1.15, 0.0, -9.0), PI * 0.5, "car"],
		[Vector3(-3.0, 0.0, kerb), PI, "car"],
		[Vector3(-view.east - 1.15, 0.0, 9.0), -PI * 0.5, "car"],
		[Vector3(44.0, 0.0, kerb), PI, "car"],
	]
	YardScenery.park(view, spots)
	var sites: Array[Vector3] = []
	for end: float in [-1.0, 1.0]:
		for z: float in [-8.5, 7.5, -0.5]:
			sites.append(Vector3(end * (view.east - 3.1), 0.0, z))
	for x: float in [-27.0, 27.0, -52.0, 52.0, -40.0, 40.0]:
		sites.append(Vector3(x, 0.0, view.near + StadiumView.STREET_WIDTH + 1.2))
	for site: Vector3 in view.some(view.place.trees, sites):
		view.tree(site + Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.4, 0.4)),
				rng.randf_range(4.2, 5.4))


## A tram without any lettering on rails that run along x, its front towards
## positive x unless it is turned: `paint` below its windows, a `band` above
## them, and a pantograph up to the wire.
static func tram(view: StadiumView, at: Vector3, turn: float, paint: Color, band: Color) -> void:
	var builder := view.prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var half := 5.6
	var wide := 1.15
	builder.box_between(Vector3(-half + 0.9, 0.1, -wide + 0.2), Vector3(half - 0.9, 0.5, wide - 0.2),
			IRON)
	builder.box_between(Vector3(-half, 0.42, -wide), Vector3(half, 1.55, wide), paint)
	builder.box_between(Vector3(-half - 0.02, 1.55, -wide - 0.02),
			Vector3(half + 0.02, 1.7, wide + 0.02), band)
	builder.box_between(Vector3(-half + 0.03, 1.7, -wide + 0.03),
			Vector3(half - 0.03, 2.62, wide - 0.03), band.darkened(0.06))
	builder.box_between(Vector3(-half + 0.2, 2.62, -wide + 0.12),
			Vector3(half - 0.2, 2.84, wide - 0.12),
			Color(0.5, 0.5, 0.52), Color(0.58, 0.58, 0.6))
	var lit := view.rng.randf_range(StadiumView.LIT_GLASS_FIRST, 0.4)
	for i in 6:
		var x := -half + 1.25 + i * 1.7
		YardScenery.pane(builder, Vector3(x - 0.68, 1.8, wide - 0.02),
				Vector3(x + 0.68, 1.8, wide - 0.02), 0.7, StadiumView.GLASS, lit)
		YardScenery.pane(builder, Vector3(x + 0.68, 1.8, -wide + 0.02),
				Vector3(x - 0.68, 1.8, -wide + 0.02), 0.7, StadiumView.GLASS, lit)
	for door: float in [-2.55, 2.55]:
		for z: float in [-1.0, 1.0]:
			builder.box(Vector3(door, 1.02, z * wide), Vector3(0.9, 1.1, 0.03), paint.darkened(0.25))
	YardScenery.pane(builder, Vector3(half - 0.02, 1.75, 0.9), Vector3(half - 0.02, 1.75, -0.9),
			0.78, StadiumView.GLASS, lit)
	YardScenery.pane(builder, Vector3(-half + 0.02, 1.75, -0.9), Vector3(-half + 0.02, 1.75, 0.9),
			0.78, StadiumView.GLASS, lit)
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(Vector3(half, 0.95, 0.0), Vector3(0.04, 0.2, 0.3), Color.WHITE)
	builder.mark = 1.0
	builder.box(Vector3(-half, 0.95, 0.0), Vector3(0.04, 0.16, 0.5), Color(0.7, 0.2, 0.18))
	# The pantograph.
	var elbow := Vector3(0.9, 4.1, 0.0)
	var top := Vector3(-0.1, WIRE_HEIGHT - 0.06, 0.0)
	for z: float in [-0.35, 0.35]:
		builder.bar(Vector3(-0.5, 2.84, z), elbow + Vector3(0.0, 0.0, z), 0.03, IRON, 4)
		builder.bar(elbow + Vector3(0.0, 0.0, z), top + Vector3(0.0, 0.0, z * 0.5), 0.03, IRON, 4)
	builder.bar(top + Vector3(0.0, 0.0, -0.7), top + Vector3(0.0, 0.0, 0.7), 0.035, IRON, 4)
	builder.transform = Transform3D.IDENTITY
