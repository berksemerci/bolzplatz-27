# SPDX-License-Identifier: GPL-2.0-or-later
class_name GardensScenery
extends GroundScenery
## Allotment gardens: the cage stands on grass between plots with beds, huts
## in all colours, greenhouses, bean poles and fruit trees. A gravel path
## runs around the cage and a lane past its far side; gardens go on as far
## as the trees, and a few roofs show behind those.

const MEADOW := Color(0.4, 0.56, 0.3)
const PATH := Color(0.72, 0.67, 0.56)
const LANE := Color(0.66, 0.61, 0.52)
const SOIL := Color(0.4, 0.3, 0.22)
const BUTT := Color(0.2, 0.36, 0.4)
const HUT_PAINT: Array[Color] = [
	Color(0.72, 0.3, 0.24), Color(0.3, 0.5, 0.62), Color(0.86, 0.74, 0.4),
	Color(0.42, 0.56, 0.36), Color(0.9, 0.88, 0.8), Color(0.55, 0.4, 0.28)]
const PLOT := 12.0

## The end the cross lane runs past: -1 the left, 1 the right.
var _side := 1.0


func build(view: StadiumView) -> void:
	_side = 1.0 if view.rng.randf() < 0.5 else -1.0
	_lay_ground(view)
	_build_island_plots(view)
	_build_plots_behind_the_lane(view)
	_build_end_plots(view)
	_build_near_side(view)
	_build_gardens_beyond(view)
	_build_lane(view)
	_build_edge(view)
	Landmarks.build(view, Vector3(-_side * 38.0, 0.0, view.far - 44.0), 18.0)


func _lay_ground(view: StadiumView) -> void:
	view.streets = [false, false, false, false]
	view.island_floor = StadiumView.Floor.GRASS
	view.island_colour = MEADOW
	view.outside_floor = StadiumView.Floor.GRASS
	view.outside_colour = MEADOW.darkened(0.06)
	# The lane on the far side and the one that crosses it at one end.
	view.add_patch(Vector2(0.0, view.far - 2.2), Vector2(260.0, 1.8),
			StadiumView.Floor.GRAVEL, LANE)
	view.add_patch(Vector2(_side * (view.east + 14.6), 0.0), Vector2(1.8, 260.0),
			StadiumView.Floor.GRAVEL, LANE)
	# A path around the cage.
	var half := 1.5
	for way: float in [-1.0, 1.0]:
		view.add_patch(Vector2(0.0, way * (view.cage.y + half)),
				Vector2(view.cage.x + half * 2.0, half), StadiumView.Floor.GRAVEL, PATH)
		view.add_patch(Vector2(way * (view.cage.x + half), 0.0), Vector2(half, view.cage.y),
				StadiumView.Floor.GRAVEL, PATH)


## The plots between the path behind the far fence and the lane.
func _build_island_plots(view: StadiumView) -> void:
	var rng := view.rng
	var count := 6
	var width := view.east * 2.0 / count
	var front := -view.cage.y - 3.5
	var back := view.far + 0.3
	var trees: Array[Vector3] = []
	for i in count:
		var left := -view.east + i * width
		var middle := left + width * 0.5
		var mirrored := i % 2 == 1
		var hut_x := left + 1.9 if not mirrored else left + width - 1.9
		var bed_x := middle + (1.5 if not mirrored else -1.5)
		view.add_patch(Vector2(bed_x, (front + back) * 0.5 - 0.1),
				Vector2(width * 0.5 - 2.9, (front - back) * 0.5 - 0.5), StadiumView.Floor.BEDS, SOIL)
		view.hedge(Vector3(left - 0.2, 0.0, back), Vector3(left + 0.2, 0.75, front))
		match (i + view.place.details) % 3:
			0:
				hut(view, Vector3(hut_x, 0.0, back + 1.5), 0.0, _paint(view), true)
				_butt(view, Vector3(hut_x + (1.5 if not mirrored else -1.5), 0.0, back + 0.9))
			1:
				greenhouse(view, Vector3(hut_x, 0.0, back + 1.9), 0.0)
			2:
				hut(view, Vector3(hut_x, 0.0, back + 1.5), 0.0, _paint(view), true)
				_bean_poles(view, Vector3(bed_x - 1.6, 0.0, back + 2.1), 3)
		if rng.randf() < 0.5:
			_bean_poles(view, Vector3(bed_x + rng.randf_range(0.5, 2.0), 0.0, back + 2.6), 2)
		trees.append(Vector3(hut_x + (2.6 if not mirrored else -2.6), 0.0, back + 0.9))
	view.hedge(Vector3(view.east - 0.2, 0.0, back), Vector3(view.east + 0.2, 0.75, front))
	_scarecrow(view, Vector3(-_side * 13.4, 0.0, back + 2.2))
	for foot: Vector3 in view.some(view.place.trees, trees):
		view.tree(foot, rng.randf_range(2.8, 3.5))
	var bench_z := -view.cage.y - 2.1
	var seats: Array[float] = [-20.0, 9.5, -9.5, 20.0, 0.0, 14.8, -14.8]
	for x: float in view.some(view.place.benches, seats):
		view.bench(Vector3(x, 0.0, bench_z))


func _build_plots_behind_the_lane(view: StadiumView) -> void:
	var rng := view.rng
	var front := view.far - 4.3
	var back := front - 12.5
	var trees: Array[Vector3] = []
	for i in 7:
		var left := -PLOT * 3.5 + i * PLOT
		var middle := left + PLOT * 0.5
		var mirrored := (i + view.place.details) % 2 == 1
		view.add_patch(Vector2(middle + (1.2 if mirrored else -1.2), front - 4.0),
				Vector2(PLOT * 0.5 - 2.4, 2.6), StadiumView.Floor.BEDS, SOIL.lightened(0.04))
		view.hedge(Vector3(left - 0.25, 0.0, back), Vector3(left + 0.25, 0.9, front))
		var gate := left + (1.0 if mirrored else PLOT - 2.4)
		HarbourScenery.railing(view, Vector3(left + 0.4, 0.0, front), Vector3(gate, 0.0, front),
				StadiumView.WOOD, 0.8)
		HarbourScenery.railing(view, Vector3(gate + 1.4, 0.0, front),
				Vector3(left + PLOT - 0.4, 0.0, front), StadiumView.WOOD, 0.8)
		var hut_x := left + (PLOT - 2.2 if mirrored else 2.2)
		hut(view, Vector3(hut_x, 0.0, back + 2.6), 0.0, _paint(view), true)
		if i % 3 == 1:
			greenhouse(view, Vector3(left + (2.6 if mirrored else PLOT - 2.6), 0.0, back + 3.0), 0.0)
		else:
			_bean_poles(view, Vector3(middle + rng.randf_range(-1.5, 1.5), 0.0, front - 4.0), 3)
		_butt(view, Vector3(hut_x + (-1.6 if mirrored else 1.6), 0.0, back + 2.0))
		trees.append(Vector3(left + (3.0 if mirrored else PLOT - 3.0), 0.0, back + 5.6))
		trees.append(Vector3(middle, 0.0, back + 1.2))
	view.hedge(Vector3(PLOT * 3.5 - 0.25, 0.0, back), Vector3(PLOT * 3.5 + 0.25, 0.9, front))
	view.hedge(Vector3(-PLOT * 3.5, 0.0, back - 0.25), Vector3(PLOT * 3.5, 1.1, back + 0.25))
	for foot: Vector3 in view.some(view.place.trees, trees):
		view.tree(foot, rng.randf_range(3.0, 4.2))


## The plots beyond both ends of the cage, and beds along the ends.
func _build_end_plots(view: StadiumView) -> void:
	var rng := view.rng
	var trees: Array[Vector3] = []
	for end: float in [-1.0, 1.0]:
		view.add_patch(Vector2(end * (view.east - 2.3), 0.0), Vector2(1.6, view.cage.y - 3.0),
				StadiumView.Floor.BEDS, SOIL)
		view.hedge(Vector3(end * (view.east + 0.2), 0.0, -view.cage.y),
				Vector3(end * (view.east + 0.6), 0.8, view.cage.y))
		# The lane runs past one end; the plots stand beyond it there.
		var from := view.east + (1.2 if end != _side else 17.0)
		for half: float in [-1.0, 1.0]:
			var middle := Vector2(end * (from + 5.4), half * 7.2)
			view.add_patch(middle + Vector2(end * 1.0, 0.0), Vector2(3.2, 4.6),
					StadiumView.Floor.BEDS, SOIL.lightened(0.03))
			hut(view, Vector3(end * (from + 1.9), 0.0, middle.y + half * 3.6), end * -PI * 0.5,
					_paint(view), true)
			_bean_poles(view, Vector3(middle.x + end * 1.0, 0.0, middle.y), 3)
			trees.append(Vector3(end * (from + 9.6), 0.0, middle.y - half * 2.0))
		view.hedge(Vector3(end * (from + 0.6), 0.0, -0.3), Vector3(end * (from + 10.6), 0.9, 0.3))
		view.hedge(Vector3(end * (from + 10.8), 0.0, -14.0),
				Vector3(end * (from + 11.3), 1.0, 14.0))
	for foot: Vector3 in view.some(view.place.trees, trees):
		view.tree(foot, rng.randf_range(3.0, 4.0))


## Low beds where the camera looks across, huts only further back.
func _build_near_side(view: StadiumView) -> void:
	var rng := view.rng
	for way: float in [-1.0, 1.0]:
		view.add_patch(Vector2(way * 12.0, view.near - 1.3), Vector2(10.0, 1.6),
				StadiumView.Floor.BEDS, SOIL)
	view.hedge(Vector3(-view.east, 0.0, view.near + 0.9), Vector3(view.east, 0.7, view.near + 1.4))
	var trees: Array[Vector3] = []
	for i in 7:
		var left := -PLOT * 3.5 + i * PLOT
		var back := view.near + 10.6
		hut(view, Vector3(left + PLOT * 0.5 + rng.randf_range(-3.0, 3.0), 0.0, back), PI,
				_paint(view), false)
		view.hedge(Vector3(left - 0.25, 0.0, view.near + 1.4), Vector3(left + 0.25, 0.9, back + 3.0))
		trees.append(Vector3(left + rng.randf_range(2.0, PLOT - 2.0), 0.0, back + 1.5))
	for foot: Vector3 in view.some(view.place.trees, trees):
		TerracesScenery.far_tree(view, foot, rng.randf_range(3.4, 4.6))


## More gardens behind the nearest ones, built plainly: a hedge, a hut, a
## tree.
func _build_gardens_beyond(view: StadiumView) -> void:
	var rng := view.rng
	var trees: Array[Vector3] = []
	for row in 5:
		var z := view.near + 32.0 + (row - 3) * PLOT
		if row < 3:
			z = view.far - 4.3 - row * (PLOT + 1.0)
		for column in 15:
			var x := -PLOT * 7.5 + column * PLOT
			var lane := absf(x + PLOT * 0.5 - _side * (view.east + 14.6)) < PLOT * 0.5 + 1.5
			if lane or (row == 0 and absf(x + PLOT * 0.5) < PLOT * 3.5):
				continue
			var centre := Vector3(x + PLOT * 0.5, 0.0, z - PLOT * 0.5)
			view.hedge(Vector3(x - 0.25, 0.0, z - PLOT), Vector3(x + 0.25, 0.9, z))
			if column % 2 == row % 2:
				view.hedge(Vector3(x, 0.0, z - 0.25), Vector3(x + PLOT, 0.9, z + 0.25))
			hut(view, centre + Vector3(rng.randf_range(-3.5, 3.5), 0.0, rng.randf_range(-3.5, 3.5)),
					PI * 0.5 * rng.randi_range(0, 3), _paint(view), false)
			trees.append(centre + Vector3(rng.randf_range(-4.0, 4.0), 0.0,
					rng.randf_range(-4.0, 4.0)))
	for end: float in [-1.0, 1.0]:
		for row in 5:
			for column in 3:
				var at := Vector3(end * (view.east + 34.0 + column * PLOT), 0.0, -24.0 + row * PLOT)
				hut(view, at + Vector3(rng.randf_range(-3.0, 3.0), 0.0, rng.randf_range(-3.0, 3.0)),
						PI * 0.5 * rng.randi_range(0, 3), _paint(view), false)
				view.hedge(at + Vector3(-PLOT * 0.5, 0.0, -PLOT * 0.5 - 0.25),
						at + Vector3(PLOT * 0.5, 0.9, -PLOT * 0.5 + 0.25))
				trees.append(at + Vector3(rng.randf_range(-4.0, 4.0), 0.0,
						rng.randf_range(-4.0, 4.0)))
	for foot: Vector3 in view.some(view.place.trees * 0.8, trees):
		TerracesScenery.far_tree(view, foot, rng.randf_range(3.2, 5.0))


## Lanterns and a fence along the lane, and whoever came by car.
func _build_lane(view: StadiumView) -> void:
	for x: float in [-56.0, -40.0, -24.0, -8.0, 8.0, 24.0, 40.0, 56.0]:
		TerracesScenery.lantern(view, Vector3(x, 0.0, view.far - 0.25))
	for z: float in [-12.0, 4.0, 20.0, 36.0]:
		TerracesScenery.lantern(view, Vector3(_side * (view.east + 12.6), 0.0, z))
	for end: float in [-1.0, 1.0]:
		view.globe_lamp(Vector3(end * (view.cage.x + 4.2), 0.0, view.cage.y + 4.0))
	var lane := view.far - 2.6
	var spots: Array[Array] = [
		[Vector3(-_side * 27.0, 0.0, lane), 0.0, "car"], [Vector3(_side * 6.0, 0.0, lane), PI, "car"],
		[Vector3(_side * (view.east + 14.2), 0.0, 9.0), PI * 0.5, "van"],
		[Vector3(-_side * 44.0, 0.0, lane), 0.0, "car"],
		[Vector3(_side * (view.east + 14.2), 0.0, 27.0), PI * 0.5, "car"],
		[Vector3(_side * 19.0, 0.0, lane), PI, "car"],
	]
	YardScenery.park(view, spots)


## Where the gardens end: trees all around, and the roofs of houses behind.
func _build_edge(view: StadiumView) -> void:
	var rng := view.rng
	var steps := 76
	for i in steps:
		var angle := TAU * i / steps
		var reach := rng.randf_range(0.94, 1.08)
		var foot := Vector3(cos(angle) * 108.0 * reach, 0.0, sin(angle) * 82.0 * reach - 4.0)
		if absf(foot.x - _side * (view.east + 14.6)) < 3.5 or absf(foot.z - view.far + 2.2) < 3.5:
			continue
		TerracesScenery.far_tree(view, foot, rng.randf_range(6.0, 9.5))
	TerracesScenery.terrace(view, Vector3(-96.0, 0.0, -101.0), 0.0, 192.0, 0)
	TerracesScenery.terrace(view, Vector3(96.0, 0.0, 93.0), PI, 192.0, 0)
	TerracesScenery.terrace(view, Vector3(-128.0, 0.0, 70.0), PI * 0.5, 140.0, 0)
	TerracesScenery.terrace(view, Vector3(128.0, 0.0, -70.0), -PI * 0.5, 140.0, 0)


func _paint(view: StadiumView) -> Color:
	var rng := view.rng
	if rng.randf() < 0.3:
		return view.place.accent
	return HUT_PAINT[rng.randi_range(0, HUT_PAINT.size() - 1)]


## A water butt.
func _butt(view: StadiumView, at: Vector3) -> void:
	view.prop_builder.bar(at, at + Vector3.UP * 0.9, 0.3, BUTT, 8)
	view.prop_builder.bar(at + Vector3.UP * 0.9, at + Vector3.UP * 0.93, 0.32, BUTT.darkened(0.3), 8)


## Poles tied together at the top, `count` of them in a row, with beans
## climbing up.
func _bean_poles(view: StadiumView, at: Vector3, count: int) -> void:
	var rng := view.rng
	for i in count:
		var foot := at + Vector3(i * 0.9, 0.0, 0.0)
		var top := foot + Vector3(0.0, 2.0, 0.0)
		for corner in 3:
			var angle := TAU * corner / 3.0 + 0.5
			view.prop_builder.bar(foot + Vector3(cos(angle), 0.0, sin(angle)) * 0.38,
					top + Vector3(cos(angle), 0.0, sin(angle)) * -0.04, 0.018, StadiumView.WOOD, 3)
		view.leaf_builder.mark = 0.25
		view.leaf_builder.ellipsoid(foot + Vector3.UP * 0.8, Vector3(0.36, 0.8, 0.36), 6, 3,
				Color(0.3, 0.5, 0.24).lightened(rng.randf_range(-0.05, 0.1)), 0.0, PI, false)
	view.leaf_builder.mark = 1.0


## Somebody of sticks in an old coat, to keep the birds off the beds.
func _scarecrow(view: StadiumView, at: Vector3) -> void:
	var builder := view.prop_builder
	builder.bar(at, at + Vector3.UP * 1.75, 0.03, StadiumView.WOOD, 4)
	builder.bar(at + Vector3(-0.7, 1.3, 0.0), at + Vector3(0.7, 1.3, 0.0), 0.025,
			StadiumView.WOOD, 4)
	builder.box(at + Vector3(0.0, 1.05, 0.0), Vector3(0.5, 0.6, 0.2), view.place.accent)
	builder.box(at + Vector3(-0.45, 1.3, 0.0), Vector3(0.42, 0.16, 0.16), view.place.accent)
	builder.box(at + Vector3(0.45, 1.3, 0.0), Vector3(0.42, 0.16, 0.16), view.place.accent)
	builder.ellipsoid(at + Vector3.UP * 1.6, Vector3(0.14, 0.16, 0.14), 6, 3,
			Color(0.85, 0.76, 0.56))
	builder.bar(at + Vector3.UP * 1.72, at + Vector3.UP * 1.75, 0.3, StadiumView.TRUNK, 8)
	builder.bar(at + Vector3.UP * 1.75, at + Vector3.UP * 1.92, 0.15, StadiumView.TRUNK, 8)


## A garden hut with its door towards positive z unless it is turned. One
## that is `detailed` has a door, a window and casts a shadow.
static func hut(view: StadiumView, at: Vector3, turn: float, paint: Color,
		detailed: bool) -> void:
	var builder := view.prop_builder if detailed else view.house_builder
	var saved := builder.transform
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var roof := StadiumView.ROOF.lerp(paint, 0.15)
	builder.box_between(Vector3(-1.2, 0.0, -1.0), Vector3(1.2, 1.9, 1.0), paint)
	builder.quad(Vector3(-1.4, 1.85, 1.2), Vector3(1.4, 1.85, 1.2), Vector3(1.4, 2.6, 0.0),
			Vector3(-1.4, 2.6, 0.0), roof)
	builder.quad(Vector3(1.4, 1.85, -1.2), Vector3(-1.4, 1.85, -1.2), Vector3(-1.4, 2.6, 0.0),
			Vector3(1.4, 2.6, 0.0), roof.darkened(0.12))
	builder.triangle(Vector3(1.2, 1.9, 1.0), Vector3(1.2, 1.9, -1.0), Vector3(1.2, 2.5, 0.0), paint)
	builder.triangle(Vector3(-1.2, 1.9, -1.0), Vector3(-1.2, 1.9, 1.0), Vector3(-1.2, 2.5, 0.0),
			paint)
	if detailed:
		builder.box_between(Vector3(-0.95, 0.0, 1.0), Vector3(-0.2, 1.7, 1.04),
				paint.darkened(0.35))
		builder.box_between(Vector3(0.2, 0.95, 1.0), Vector3(0.95, 1.55, 1.03), StadiumView.FRAME)
		builder.mark = view.rng.randf_range(StadiumView.LIT_GLASS_FIRST, StadiumView.LIT_GLASS_LAST) \
				if view.rng.randf() < 0.35 else StadiumView.DARK_GLASS
		builder.quad(Vector3(0.27, 1.02, 1.04), Vector3(0.88, 1.02, 1.04),
				Vector3(0.88, 1.48, 1.04), Vector3(0.27, 1.48, 1.04), StadiumView.GLASS)
		builder.mark = 1.0
	builder.transform = saved


## A small greenhouse, its door towards positive z unless it is turned.
static func greenhouse(view: StadiumView, at: Vector3, turn: float) -> void:
	var builder := view.prop_builder
	var saved := builder.transform
	builder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	var w := 1.3
	var d := 1.7
	var eaves := 1.7
	var ridge := 2.35
	var pane := StadiumView.GLASS.lightened(0.5)
	builder.box_between(Vector3(-w, 0.0, -d), Vector3(w, 0.35, d), StadiumView.STONE)
	builder.mark = StadiumView.DARK_GLASS
	builder.quad(Vector3(-w, 0.35, d), Vector3(w, 0.35, d), Vector3(w, eaves, d),
			Vector3(-w, eaves, d), pane)
	builder.quad(Vector3(w, 0.35, -d), Vector3(-w, 0.35, -d), Vector3(-w, eaves, -d),
			Vector3(w, eaves, -d), pane)
	builder.quad(Vector3(w, 0.35, d), Vector3(w, 0.35, -d), Vector3(w, eaves, -d),
			Vector3(w, eaves, d), pane)
	builder.quad(Vector3(-w, 0.35, -d), Vector3(-w, 0.35, d), Vector3(-w, eaves, d),
			Vector3(-w, eaves, -d), pane)
	builder.quad(Vector3(w, eaves, d), Vector3(w, eaves, -d), Vector3(0.0, ridge, -d),
			Vector3(0.0, ridge, d), pane.lightened(0.1))
	builder.quad(Vector3(-w, eaves, -d), Vector3(-w, eaves, d), Vector3(0.0, ridge, d),
			Vector3(0.0, ridge, -d), pane.lightened(0.1))
	builder.triangle(Vector3(-w, eaves, d), Vector3(w, eaves, d), Vector3(0.0, ridge, d), pane)
	builder.triangle(Vector3(w, eaves, -d), Vector3(-w, eaves, -d), Vector3(0.0, ridge, -d), pane)
	builder.mark = 1.0
	var frame := StadiumView.FRAME
	for x: float in [-w, w]:
		for z: float in [-d, 0.0, d]:
			builder.bar(Vector3(x, 0.35, z), Vector3(x, eaves, z), 0.03, frame, 4)
			builder.bar(Vector3(x, eaves, z), Vector3(0.0, ridge, z), 0.03, frame, 4)
		builder.bar(Vector3(x, eaves, -d), Vector3(x, eaves, d), 0.03, frame, 4)
	builder.bar(Vector3(0.0, ridge, -d), Vector3(0.0, ridge, d), 0.035, frame, 4)
	builder.transform = saved
