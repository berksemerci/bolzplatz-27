# SPDX-License-Identifier: GPL-2.0-or-later
class_name DepotModels
extends BakedPlace
## The tram depot as it was made in Blender (blender/depot/): a car shed with
## arched gates, a workshop and offices, the tracks that fan out of the gates
## and the cars on them, with their light baked. Its lamps are on before it is
## dark. What a ground may have more or less of is placed here.

const FOLDER := "res://art/models/depot/"
## What the map of the ground covers, as in blender/depot/depot_plan.py.
const WEAR := Vector4(-64.0, -52.0, 128.0, 80.0)
## Where a landmark stands: behind the gap between the shed and the offices.
const LANDMARK := Vector3(21.0, 0.0, -84.0)

## Where a tree can stand: x, z.
const TREES: Array[Vector2] = [
	Vector2(27.6, -7.4), Vector2(27.9, 4.6), Vector2(24.6, -40.5), Vector2(27.4, 16.9),
	Vector2(-24.1, -39.0), Vector2(-29.0, 26.9), Vector2(27.6, 10.2), Vector2(27.7, -1.6),
	Vector2(-28.9, 15.6), Vector2(29.0, 26.9), Vector2(-41.6, 26.9), Vector2(41.6, 26.9)]
## Trees further away, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(24.7, -47.0, 8.4), Vector3(-49.4, -37.0, 8.0), Vector3(48.0, -38.5, 7.6),
	Vector3(25.4, -62.0, 9.2), Vector3(-39.6, -66.5, 8.6), Vector3(40.0, -66.0, 9.0),
	Vector3(-58.0, -14.6, 6.8),
	Vector3(58.0, -14.8, 7.0), Vector3(-70.0, -15.0, 6.6), Vector3(71.0, -14.6, 6.8)]
## Where cars are parked: x, z, turn in degrees.
const CARS: Array[Vector3] = [
	Vector3(36.9, -3.4, 90.0), Vector3(-36.9, 8.0, -90.0), Vector3(41.9, -27.6, 178.0),
	Vector3(36.9, 8.6, 90.0), Vector3(-36.9, -6.4, -90.0), Vector3(-36.9, 1.4, -90.0),
	Vector3(36.9, 2.4, 90.0), Vector3(-10.0, 24.9, 180.0), Vector3(14.0, 24.9, 180.0),
	Vector3(36.9, 14.6, 90.0), Vector3(-36.9, 14.4, -90.0), Vector3(3.0, 24.9, 180.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-10.4, -15.4, 180.0), Vector3(24.4, -4.0, -90.0), Vector3(-9.4, 14.6, 180.0),
	Vector3(24.4, 5.6, -90.0), Vector3(9.4, 14.6, 180.0), Vector3(-12.0, -15.4, 180.0),
	Vector3(-16.0, 14.6, 180.0), Vector3(17.0, 14.6, 180.0)]
## How much the walls fade towards the air, so that they stay behind the
## players.
const FADE := 0.16


func _build() -> void:
	folder = FOLDER
	_choose_paints(FADE, Color(0.8, 0.77, 0.72))
	_put_up("depot.glb", WEAR)
	_fetch_extras()
	_place_usual(_material(COPIES_SHADER, "things"), TREES, FAR_TREES, CARS, BENCHES)
	_raise_landmark(LANDMARK)
	_sow(FOLDER + "places.json")
