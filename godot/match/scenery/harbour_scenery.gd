# SPDX-License-Identifier: GPL-2.0-or-later
class_name HarbourScenery
extends GroundScenery
## A harbour: the cage stands on a quay paved with setts. Where the far
## street would be there is the water of a basin, with a barge and boats along
## the quay, a jetty, and the quay of the other side far across it. Brick
## stores stand at one end, containers at the other, where the landmark
## stands. All of that was made in Blender; HarbourModels puts it up and
## paints it.
##
## The copings, bollards, railings and rowing boats of other places by the
## water come from here too.

const APRON := Color(0.62, 0.61, 0.58)
const COPING := Color(0.74, 0.73, 0.7)
const IRON := Color(0.16, 0.17, 0.19)
const DECK := Color(0.52, 0.45, 0.38)
const CABIN := Color(0.9, 0.88, 0.82)
const PLANKS := Color(0.6, 0.53, 0.44)
const BOAT_PAINT: Array[Color] = [
	Color(0.2, 0.36, 0.5), Color(0.86, 0.84, 0.78), Color(0.3, 0.45, 0.4),
	Color(0.78, 0.62, 0.26), Color(0.25, 0.27, 0.3)]


func build(view: StadiumView) -> void:
	var half := view.cage + Vector2(0.1, 0.1)
	view.painted_ground = Rect2(-half, half * 2.0)
	view.island_floor = StadiumView.Floor.HARD
	view.island_colour = APRON
	view.streets = [false, false, false, false]
	view.add_models(HarbourModels.new())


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
