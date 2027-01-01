# SPDX-License-Identifier: GPL-2.0-or-later
class_name SchoolModels
extends BakedPlace
## A school of the fifties and its yard as they were made in Blender
## (blender/school/), with their light baked: classrooms behind glass, a gym,
## climbing frames, games on the ground, a garden. What a ground may have more or
## less of is placed here, what stands behind the school, and what goes on in
## the yard, which not all of these grounds have alike.

const FOLDER := "res://art/models/school/"
## What the map of the ground covers, and where a landmark stands between the
## gym and the school, as in blender/school/school_plan.py.
const WEAR := Vector4(-64.0, -66.0, 128.0, 96.0)
const MIDDLE := Vector2(-22.0, -45.0)
## The trees with a bench around them, whatever the ground wants: x, z, height.
const OLD_TREES: Array[Vector3] = [Vector3(-5.2, -23.0, 7.4), Vector3(10.0, -25.2, 6.6)]

## Where a tree can stand: x, z.
const TREES: Array[Vector2] = [
	Vector2(27.6, 9.2), Vector2(26.6, -29.4), Vector2(-15.6, -24.2), Vector2(27.6, -3.4),
	Vector2(20.6, -25.4), Vector2(-29.4, -13.4), Vector2(27.6, 3.2), Vector2(-27.6, 15.6)]
## Trees further away, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-29.4, -36.0, 8.6), Vector3(26.4, -38.2, 9.2), Vector3(-27.6, -63.4, 8.4),
	Vector3(-16.0, -63.8, 9.0), Vector3(-4.0, -63.2, 8.2), Vector3(8.0, -63.8, 9.4),
	Vector3(20.0, -63.4, 8.8), Vector3(29.0, -62.6, 8.2), Vector3(46.6, -66.0, 8.8),
	Vector3(-51.0, -20.0, 8.6),
	Vector3(-52.0, -4.0, 9.2), Vector3(-50.5, 12.0, 8.4), Vector3(-38.0, -34.0, 8.0),
	Vector3(-46.0, -46.0, 9.0), Vector3(56.0, -14.0, 8.4), Vector3(57.0, 6.0, 8.8),
	Vector3(-38.0, 14.2, 7.6), Vector3(-16.0, 46.0, 8.0), Vector3(14.0, 47.0, 8.6)]
## Where cars are parked: x, z, turn in degrees.
const CARS: Array[Vector3] = [
	Vector3(32.3, 4.6, 90.0), Vector3(36.9, -19.0, -90.0), Vector3(-12.0, 24.9, 180.0),
	Vector3(32.3, -24.0, 90.0), Vector3(36.9, -2.0, -90.0), Vector3(15.0, 24.9, 180.0),
	Vector3(36.9, 9.0, -90.0), Vector3(32.3, -36.0, 90.0), Vector3(-34.0, 24.9, 180.0),
	Vector3(36.9, -33.0, -90.0), Vector3(50.0, 24.9, 180.0), Vector3(32.3, 11.6, 90.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-7.4, -14.9, 0.0), Vector3(10.5, -14.9, 0.0), Vector3(-19.0, -14.7, 180.0),
	Vector3(24.3, 6.2, -90.0), Vector3(21.4, -21.6, -90.0), Vector3(-25.0, -14.7, 180.0),
	Vector3(-12.4, 14.8, 180.0), Vector3(12.4, 14.8, 180.0), Vector3(24.3, -6.0, -90.0),
	Vector3(7.0, -26.4, 0.0)]
## What goes on in the yard: lessons, a day with pennants, or a game of chess
## with figures as tall as the pupils.
enum Day { LESSONS, FESTIVAL, CHESS }
## The fronts of the blocks far away: none of them may outdo the school.
const FAR_FRONTS: Array[Color] = [
	Color(0.84, 0.78, 0.68), Color(0.7, 0.74, 0.7), Color(0.78, 0.65, 0.57)]
## How much the fronts fade towards the air, so that they stay behind the
## players.
const AIR := Color(0.86, 0.84, 0.79)
const FADE := 0.16
const FADE_BRIGHT := 0.4


func _build() -> void:
	folder = FOLDER
	var place := _view.place
	_choose_paints(FADE_BRIGHT if place.houses == GroundData.Houses.BRIGHT else FADE, AIR,
			FAR_FRONTS)
	_put_up("school.glb", WEAR)
	_fetch_extras([FOLDER + "extras.glb"])
	var copies := _material(COPIES_SHADER, "things")
	var far_trees := FAR_TREES.duplicate()
	far_trees.append_array(OLD_TREES)
	if place.landmark == GroundData.Landmark.NONE:
		far_trees.append(Vector3(MIDDLE.x, MIDDLE.y - 1.0, 9.8))
	else:
		_raise_landmark(Vector3(MIDDLE.x, 0.0, MIDDLE.y), 9.0)
	_hold(posmod(place.details, Day.size()) as Day, copies)
	_place_usual(copies, TREES, far_trees, CARS, BENCHES)
	_sow(FOLDER + "places.json")


func _hold(day: Day, copies: ShaderMaterial) -> void:
	var paint: Array[Color] = [_view.place.accent]
	match day:
		Day.FESTIVAL:
			_copies("Pennants", [_upright(1.2, -25.5, 0.0)] as Array[Transform3D], copies, paint,
					"High")
		Day.CHESS:
			_copies("Chess", [_upright(18.0, -21.6, 0.0)] as Array[Transform3D], copies, paint)
