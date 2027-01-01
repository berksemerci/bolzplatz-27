# SPDX-License-Identifier: GPL-2.0-or-later
class_name HarbourModels
extends BakedPlace
## The Old Harbour as it was made in Blender (blender/harbour/): quay, boats,
## cargo, buildings and the shore across the water, with their light baked.
## Everything that stands still comes as a few large meshes; what a ground
## may have more or less of is placed here, each kind drawn in one go.

const FOLDER := "res://art/models/harbour/"
## The height of the water and the two quays, as in blender/harbour/plan.py.
const WATER := -0.95
const FAR_EDGE := -80.0
const EDGE := -21.14
## What the map of the ground's wear covers: x, z, width, depth.
const WEAR := Vector4(-64.0, -22.0, 128.0, 48.0)
## The meshes that stand in the water and are seen in it.
const REFLECTED: PackedStringArray = ["Boats", "Shore", "ShoreWalls"]

## Where a tree can stand on this side: x, z.
const TREES: Array[Vector2] = [
	Vector2(-28.4, 17.2), Vector2(29.4, 16.4), Vector2(29.8, 4.4), Vector2(-46.0, 18.0),
	Vector2(40.0, 18.2), Vector2(29.6, -3.2), Vector2(-37.5, 18.0), Vector2(49.0, 18.0),
	Vector2(-55.0, 18.0), Vector2(33.6, 17.6)]
## Trees on the other shore, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-73.0, -94.0, 7.5), Vector3(-53.3, -91.0, 7.0), Vector3(-38.2, -92.0, 8.0),
	Vector3(-7.8, -91.5, 7.6), Vector3(15.4, -90.5, 7.2), Vector3(17.6, -95.0, 9.0),
	Vector3(45.0, -92.0, 7.8), Vector3(58.0, -92.5, 8.4), Vector3(79.0, -94.0, 8.0),
	Vector3(-94.0, -92.0, 9.0), Vector3(-66.0, -109.0, 11.0), Vector3(-49.0, -110.0, 10.0),
	Vector3(-41.0, -109.0, 11.5), Vector3(-10.0, -109.0, 11.0), Vector3(3.5, -108.0, 10.0),
	Vector3(26.0, -109.0, 11.0), Vector3(32.0, -110.0, 10.5), Vector3(61.0, -109.0, 11.5),
	Vector3(80.0, -110.0, 11.0), Vector3(100.0, -98.0, 9.0), Vector3(-104.0, -104.0, 10.0)]
## Where cars are parked: x, z, turn in degrees. Only those past the ends of
## the cage may be vans, which would stand between camera and pitch.
const CARS: Array[Vector3] = [
	Vector3(-10.5, 25.2, 0.0), Vector3(7.8, 25.2, 180.0), Vector3(31.5, 25.1, 0.0),
	Vector3(-17.4, 25.3, 0.0), Vector3(16.6, 25.2, 0.0), Vector3(-31.0, 25.1, 180.0),
	Vector3(1.4, 25.2, 0.0), Vector3(-39.0, 25.2, 0.0), Vector3(42.0, 25.2, 180.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-3.0, 17.7, 180.0), Vector3(27.2, 3.0, -90.0), Vector3(11.6, 17.7, 180.0),
	Vector3(-11.6, 17.7, 180.0), Vector3(3.0, 17.7, 180.0), Vector3(27.2, -1.0, -90.0),
	Vector3(-27.4, 7.2, 90.0)]
const CRANE := Vector3(30.6, 0.0, -17.65)
## Where any other landmark has its foot.
const LANDMARK := Vector3(57.0, 0.0, -9.0)
const BOAT_PAINT: Array[Array] = [
	[Color(0.22, 0.38, 0.52), Color(0.88, 0.86, 0.8), Color(0.32, 0.47, 0.4)],
	[Color(0.3, 0.46, 0.42), Color(0.86, 0.82, 0.72), Color(0.26, 0.36, 0.5)],
	[Color(0.26, 0.34, 0.46), Color(0.9, 0.88, 0.84), Color(0.72, 0.55, 0.24)],
	[Color(0.62, 0.3, 0.24), Color(0.84, 0.85, 0.82), Color(0.3, 0.42, 0.46)]]


func _build() -> void:
	folder = FOLDER
	_choose_paints(0.0, Color.WHITE, BOAT_PAINT[_view.rng.randi_range(0, BOAT_PAINT.size() - 1)])
	var things := _put_up("harbour.glb", WEAR, REFLECTED, WATER)
	_fetch_extras()
	_pour(FAR_EDGE, EDGE, WATER)
	_place_usual(_material(COPIES_SHADER, "things"), TREES, FAR_TREES, CARS, BENCHES, -0.12)
	if _view.place.landmark == GroundData.Landmark.CRANE:
		var crane := _show("Crane", _extras["Crane"], things)
		crane.position = CRANE
		_shading.append(crane)
	else:
		_raise_landmark(LANDMARK, 17.0)
