# SPDX-License-Identifier: GPL-2.0-or-later
class_name CanalScenery
extends GroundScenery
## Beside a canal: where the far street would be there is water between
## banks of stone, with narrow boats moored along them, a footbridge across
## and a towpath under trees on either side. Houses look at the pitch from
## the far bank. Streets with houses run past the other three sides, and the
## two at the ends cross the canal on bridges.

const WIDTH := 11.0
const TOWPATH := 4.6
const WATER := Color(0.19, 0.33, 0.31)
const PATH := Color(0.71, 0.65, 0.53)
const STONE := Color(0.72, 0.7, 0.66)
const ROAD := Color(0.33, 0.34, 0.37)
const TARRED := Color(0.13, 0.14, 0.16)

## The far bank of the canal.
var _bank := 0.0
## The end the footbridge is nearer to: -1 the left, 1 the right.
var _side := 1.0
var _bridge_x := 0.0


func build(view: StadiumView) -> void:
	_side = 1.0 if view.rng.randf() < 0.5 else -1.0
	_bank = view.far - WIDTH
	_bridge_x = _side * view.rng.randf_range(13.0, 17.0)
	_lay_ground(view)
	_build_banks(view)
	_build_footbridge(view)
	_build_boats(view)
	_build_houses(view)
	_build_island(view)
	_build_lamps(view)
	_build_cars(view)
	_build_trees(view)
	Landmarks.build(view, Vector3(-_side * 14.0, 0.0, _bank - TOWPATH - 26.0))


func _lay_ground(view: StadiumView) -> void:
	view.streets = [false, true, true, true]
	view.add_patch(Vector2(0.0, (view.far + _bank) * 0.5), Vector2(400.0, WIDTH * 0.5 - 0.37),
			StadiumView.Floor.WATER, WATER)
	# The towpaths: one on the island, one along the far bank between the
	# streets and beyond them.
	view.add_patch(Vector2(0.0, view.far + 2.4), Vector2(view.east - 0.4, 2.0),
			StadiumView.Floor.GRAVEL, PATH)
	var beyond := view.east + StadiumView.STREET_WIDTH
	var path_z := _bank - TOWPATH * 0.5
	view.add_patch(Vector2(0.0, path_z), Vector2(view.east, TOWPATH * 0.5),
			StadiumView.Floor.GRAVEL, PATH)
	for end: float in [-1.0, 1.0]:
		view.add_patch(Vector2(end * (beyond + 100.0), path_z), Vector2(100.0, TOWPATH * 0.5),
				StadiumView.Floor.GRAVEL, PATH)
		# The bridge that carries the street over the canal.
		view.add_patch(Vector2(end * (view.east + StadiumView.STREET_WIDTH * 0.5),
				(view.far + _bank) * 0.5), Vector2(StadiumView.STREET_WIDTH * 0.5 + 1.3,
				WIDTH * 0.5 + 0.6), StadiumView.Floor.HARD, ROAD)
		view.add_lawn(Vector2(end * (view.cage.x + view.east + 1.8) * 0.5, 1.5),
				Vector2((view.east - view.cage.x - 3.4) * 0.5, view.cage.y - 2.5))


## The stones along both banks, the parapets of the two road bridges and a
## railing along the water on the island.
func _build_banks(view: StadiumView) -> void:
	var inner := view.east - 1.3
	var outer := view.east + StadiumView.STREET_WIDTH + 1.3
	HarbourScenery.coping(view, Vector3(-inner, 0.0, view.far), Vector3(inner, 0.0, view.far))
	HarbourScenery.coping(view, Vector3(inner, 0.0, _bank), Vector3(-inner, 0.0, _bank))
	for end: float in [-1.0, 1.0]:
		var a := Vector3(end * outer, 0.0, view.far)
		var b := Vector3(end * 170.0, 0.0, view.far)
		HarbourScenery.coping(view, a if end > 0.0 else b, b if end > 0.0 else a)
		a.z = _bank
		b.z = _bank
		HarbourScenery.coping(view, b if end > 0.0 else a, a if end > 0.0 else b)
		for x: float in [inner, outer]:
			view.house_builder.box_between(Vector3(end * x - 0.2, 0.0, _bank - 0.9),
					Vector3(end * x + 0.2, 0.95, view.far + 0.9), STONE, STONE.lightened(0.08))
	var paint := view.place.accent.darkened(0.25)
	var gap := 1.5
	var z := view.far + 0.55
	HarbourScenery.railing(view, Vector3(-inner + 0.4, 0.0, z),
			Vector3(_bridge_x - gap, 0.0, z), paint)
	HarbourScenery.railing(view, Vector3(_bridge_x + gap, 0.0, z),
			Vector3(inner - 0.4, 0.0, z), paint)


## A footbridge in one low arch from the island to the far bank.
func _build_footbridge(view: StadiumView) -> void:
	var builder := view.prop_builder
	var from := view.far + 0.9
	var to := _bank - 0.9
	var steps := 8
	var half := 1.15
	var rise := 1.5
	var paint := view.place.accent.darkened(0.25)
	var last := Vector3(_bridge_x, 0.0, from)
	for i in range(1, steps + 1):
		var share := float(i) / steps
		var next := Vector3(_bridge_x, rise * sin(share * PI), lerpf(from, to, share))
		var along := (next - last).normalized()
		builder.transform = Transform3D(Basis(Vector3.RIGHT, (-along).cross(Vector3.RIGHT), -along),
				last)
		var length := last.distance_to(next)
		builder.box(Vector3(0.0, -0.11, -length * 0.5), Vector3(half * 2.0, 0.22, length + 0.04),
				STONE.darkened(0.12), StadiumView.WOOD)
		builder.transform = Transform3D.IDENTITY
		for side: float in [-1.0, 1.0]:
			var offset := Vector3(side * (half - 0.06), 0.0, 0.0)
			builder.bar(last + offset + Vector3.UP * 0.95, next + offset + Vector3.UP * 0.95, 0.035,
					paint, 5)
			builder.bar(next + offset, next + offset + Vector3.UP * 0.95, 0.03, paint, 4)
			if i == 1:
				builder.bar(last + offset, last + offset + Vector3.UP * 0.95, 0.03, paint, 4)
		last = next
	# Stone under both ends of the arch.
	for foot: float in [from + 0.3, to - 0.3]:
		view.house_builder.box(Vector3(_bridge_x, 0.12, foot), Vector3(half * 2.0 + 0.5, 0.3, 1.4),
				STONE)


func _build_boats(view: StadiumView) -> void:
	var rng := view.rng
	var paints := YardScenery.shuffled(view, HarbourScenery.BOAT_PAINT)
	var accent := view.place.accent
	# Along the bank of the island, where the camera sees them best.
	var near := view.far - 1.55
	var away := _bank + 1.55
	var berths: Array[Vector3] = [
		Vector3(-_side * rng.randf_range(15.0, 18.0), 0.0, near),
		Vector3(_side * rng.randf_range(1.0, 3.5), 0.0, near),
		Vector3(-_side * rng.randf_range(3.0, 7.0), 0.0, away),
		Vector3(_side * rng.randf_range(23.0, 26.0), 0.0, away),
		Vector3(-_side * rng.randf_range(50.0, 60.0), 0.0, near),
		Vector3(_side * rng.randf_range(54.0, 64.0), 0.0, away),
	]
	for i in berths.size():
		var paint: Color = accent if i == 0 else paints[i % paints.size()]
		var trim: Color = paints[(i + 2) % paints.size()] if i == 0 else accent
		narrow_boat(view, berths[i], 0.0 if rng.randf() < 0.5 else PI,
				rng.randf_range(12.5, 16.0), paint, trim.lerp(HarbourScenery.CABIN, 0.3))
		var post := Vector3(berths[i].x, 0.0, view.far + 1.0 if berths[i].z == near else _bank - 1.0)
		for end: float in [-4.6, 4.6]:
			HarbourScenery.bollard(view, post + Vector3(end, 0.0, 0.0))
	HarbourScenery.dinghy(view, Vector3(_bridge_x + _side * 4.0, 0.0, away + 0.2),
			rng.randf_range(-0.2, 0.2), paints[1])


func _build_houses(view: StadiumView) -> void:
	var back := StadiumView.STREET_WIDTH + StadiumView.PAVEMENT_WIDTH
	var far_front := _bank - TOWPATH - 0.3
	var near_front := view.near + back
	var side_front := view.east + back
	var inner := view.east - StadiumView.PAVEMENT_WIDTH
	view.row(Vector3(-inner, 0.0, far_front), 0.0, inner * 2.0, 3, 5, true)
	view.row(Vector3(side_front, 0.0, far_front), 0.0, 56.0, 3, 5, true)
	view.row(Vector3(-side_front - 56.0, 0.0, far_front), 0.0, 56.0, 3, 5, true)
	# Both ends, from the canal to the street on the near side.
	var gap := StadiumView.PAVEMENT_WIDTH * 2.0 + StadiumView.STREET_WIDTH
	var far_end := view.far + 3.0
	var length := near_front - gap - far_end
	view.row(Vector3(side_front, 0.0, far_end), -PI * 0.5, length, 3, 5, true)
	view.row(Vector3(-side_front, 0.0, far_end + length), PI * 0.5, length, 3, 5, true)
	view.row(Vector3(side_front + 56.0, 0.0, near_front), PI, (side_front + 56.0) * 2.0,
			3, 5, false)
	# Further rows close the views down the streets; the canal runs out
	# between them.
	view.row(Vector3(-130.0, 0.0, far_front - 34.0), 0.0, 260.0, 4, 7, false)
	for end: float in [-1.0, 1.0]:
		var x := end * (side_front + 34.0)
		var turn := -end * PI * 0.5
		var north := 40.0
		var south := 60.0 - view.far - 2.0
		view.row(Vector3(x, 0.0, _bank - 2.0 - (north if end > 0.0 else 0.0)), turn, north, 4, 7,
				false)
		view.row(Vector3(x, 0.0, view.far + 2.0 + (0.0 if end > 0.0 else south)), turn, south, 4, 7,
				false)


## Benches behind the far fence and along the water, hedges at the ends.
func _build_island(view: StadiumView) -> void:
	var z := -view.cage.y - 2.1
	var seats: Array[Vector4] = [
		Vector4(-20.0, z, 0.0, 0.0), Vector4(9.5, z, 0.0, 0.0),
		Vector4(-_side * 8.0, view.far + 1.6, PI, 0.0), Vector4(20.0, z, 0.0, 0.0),
		Vector4(-9.5, z, 0.0, 0.0), Vector4(_side * 24.5, view.far + 1.6, PI, 0.0),
		Vector4(0.0, z, 0.0, 0.0), Vector4(-_side * 24.5, view.far + 1.6, PI, 0.0),
		Vector4(view.cage.x + 2.0, 4.0, -PI * 0.5, 0.0),
		Vector4(-view.cage.x - 2.0, -4.0, PI * 0.5, 0.0)]
	for seat: Vector4 in view.some(view.place.benches, seats):
		view.bench(Vector3(seat.x, 0.0, seat.y), seat.z)
	for end: float in [-1.0, 1.0]:
		view.hedge(Vector3(end * (view.east - 1.0), 0.0, -view.cage.y + 4.0),
				Vector3(end * (view.east - 1.7), 1.0, view.cage.y - 1.5))
		view.hedge(Vector3(end * 2.5, 0.0, view.near - 1.6),
				Vector3(end * (view.east - 1.6), 0.7, view.near - 1.0))


func _build_lamps(view: StadiumView) -> void:
	var kerb := StadiumView.STREET_WIDTH + 0.7
	for x: float in [-22.0, -7.5, 7.5, 22.0]:
		if absf(x - _bridge_x) > 2.5:
			TerracesScenery.lantern(view, Vector3(x, 0.0, view.far + 4.1))
	for x: float in [-66.0, -52.0, -24.0, -8.0, 8.0, 24.0, 52.0, 66.0]:
		TerracesScenery.lantern(view, Vector3(x, 0.0, _bank - TOWPATH + 0.5))
	for end: float in [-1.0, 1.0]:
		for z: float in [-12.0, 6.0, _bank - 14.0]:
			view.street_lamp(Vector3(end * (view.east + kerb), 0.0, z), Vector3(-end, 0.0, 0.0))
	for x: float in [-56.0, -28.0, 28.0, 56.0]:
		view.street_lamp(Vector3(x, 0.0, view.near + kerb), Vector3(0.0, 0.0, -1.0))


func _build_cars(view: StadiumView) -> void:
	var kerb := view.near + StadiumView.STREET_WIDTH - 1.15
	var spots: Array[Array] = [
		[Vector3(-18.0, 0.0, kerb), PI, "car"],
		[Vector3(view.east + 1.15, 0.0, 3.0), PI * 0.5, "car"],
		[Vector3(9.0, 0.0, kerb), PI, "car"],
		[Vector3(-view.east - 1.15, 0.0, -7.0), -PI * 0.5, "car"],
		[Vector3(27.0, 0.0, kerb), PI, "van"],
		[Vector3(view.east + StadiumView.STREET_WIDTH - 1.15, 0.0, _bank - 12.0), -PI * 0.5, "car"],
		[Vector3(-34.0, 0.0, kerb), PI, "car"],
		[Vector3(-view.east - 1.15, 0.0, 9.0), -PI * 0.5, "car"],
		[Vector3(-3.0, 0.0, kerb), PI, "car"],
		[Vector3(view.east + 1.15, 0.0, -9.0), PI * 0.5, "car"],
		[Vector3(-view.east - StadiumView.STREET_WIDTH + 1.15, 0.0, _bank - 15.0), PI * 0.5, "car"],
		[Vector3(44.0, 0.0, kerb), PI, "car"],
	]
	YardScenery.park(view, spots)


## Trees along both towpaths and at the ends of the cage.
func _build_trees(view: StadiumView) -> void:
	var rng := view.rng
	var near := view.far + 2.9
	var away := _bank - TOWPATH * 0.5 - 0.2
	var sites: Array[Vector3] = []
	for x: float in [-27.0, 27.0, -12.5, 12.5, -19.5, 19.5, 0.0]:
		if absf(x - _bridge_x) > 3.0:
			sites.append(Vector3(x, 0.0, near))
	for i in 15:
		var x := -70.0 + i * 10.0
		var on_street := absf(absf(x) - view.east - StadiumView.STREET_WIDTH * 0.5) < 6.0
		if not on_street and absf(x - _bridge_x) > 3.0:
			sites.append(Vector3(x, 0.0, away))
	for end: float in [-1.0, 1.0]:
		for z: float in [-6.0, 2.0, 9.5]:
			sites.append(Vector3(end * (view.east - 3.6), 0.0, z))
	for site: Vector3 in view.some(view.place.trees, sites):
		view.tree(site + Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.2, 0.3)),
				rng.randf_range(4.2, 5.6))


## A narrow boat with a long cabin, its bow towards positive x unless it
## is turned.
static func narrow_boat(view: StadiumView, at: Vector3, turn: float, length: float,
		paint: Color, trim: Color) -> void:
	var builder := view.house_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var half := length * 0.5
	var beam := 1.05
	var stations: Array[Vector3] = [
		Vector3(-half, beam * 0.55, 0.78), Vector3(-half + 0.9, beam, 0.66),
		Vector3(half - 2.8, beam, 0.66), Vector3(half - 1.1, beam * 0.62, 0.8),
		Vector3(half, 0.0, 0.92)]
	HarbourScenery.hull(builder, stations, TARRED, paint.darkened(0.3), HarbourScenery.DECK,
			0.3, 0.1)
	var from := -half + 2.4
	var to := half - 3.6
	builder.box_between(Vector3(from, 0.5, -beam + 0.2), Vector3(to, 1.72, beam - 0.2), paint,
			trim.lightened(0.05))
	builder.box_between(Vector3(from - 0.02, 1.5, -beam + 0.18), Vector3(to + 0.02, 1.62, beam - 0.18),
			trim)
	var windows := maxi(2, floori((to - from) / 2.3))
	var lit := view.rng.randf() < 0.7
	for i in windows:
		var x := from + (i + 0.5) * (to - from) / windows
		var mark := view.rng.randf_range(StadiumView.LIT_GLASS_FIRST, StadiumView.LIT_GLASS_LAST) \
				if lit else StadiumView.DARK_GLASS
		YardScenery.pane(builder, Vector3(x - 0.45, 0.92, beam - 0.19),
				Vector3(x + 0.45, 0.92, beam - 0.19), 0.42, StadiumView.GLASS, mark)
		YardScenery.pane(builder, Vector3(x + 0.45, 0.92, -beam + 0.19),
				Vector3(x - 0.45, 0.92, -beam + 0.19), 0.42, StadiumView.GLASS, mark)
	builder.bar(Vector3(to - 1.2, 1.72, 0.45), Vector3(to - 1.2, 2.25, 0.45), 0.07, TARRED, 6)
	builder.box(Vector3(from + 1.5, 1.82, 0.0), Vector3(1.1, 0.2, 0.7), trim.darkened(0.2))
	builder.bar(Vector3(-half + 0.5, 0.75, 0.0), Vector3(-half + 1.9, 1.25, 0.0), 0.035,
			HarbourScenery.CABIN, 4)
	builder.transform = Transform3D.IDENTITY
