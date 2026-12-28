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

func build(view: StadiumView) -> void:
	view.painted_ground = Rect2(-view.cage - Vector2(0.1, 0.1), (view.cage + Vector2(0.1, 0.1)) * 2.0)
	view.island_floor = StadiumView.Floor.HARD
	view.island_colour = APRON
	view.streets = [false, false, false, false]
	view.add_models()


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
