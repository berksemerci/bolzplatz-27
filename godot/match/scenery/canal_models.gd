# SPDX-License-Identifier: GPL-2.0-or-later
class_name CanalModels
extends BakedPlace
## The banks of a canal as they were made in Blender (blender/canal/): paving,
## narrow boats, bridges, a café and a town of narrow houses, with their light
## baked. What a ground may have more or less of is placed here.

const FOLDER := "res://art/models/canal/"
## The height of the water, its banks, and what the maps of the ground and of
## the shores cover, as in blender/canal/spots.py.
const WATER := -0.95
const FAR_EDGE := -32.14
const EDGE := -21.14
const WEAR := Vector4(-64.0, -39.0, 128.0, 60.0)
const BASIN := Vector4(-64.0, -33.0, 128.0, 12.6)
## The meshes that are seen in the water.
const REFLECTED: PackedStringArray = ["Boats", "BankWalls", "Front", "FrontWalls"]

## Where a tree can stand on this side: x, z.
const TREES: Array[Vector2] = [
	Vector2(-22.6, -16.8), Vector2(18.6, -16.8), Vector2(27.2, 6.4), Vector2(-27.2, -6.2),
	Vector2(-29.0, 16.8), Vector2(29.0, 16.8), Vector2(-8.6, -16.8), Vector2(27.2, -7.4)]
## Trees further away, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-14.8, -34.0, 6.4), Vector3(12.9, -34.0, 6.0), Vector3(-28.8, -34.0, 6.6),
	Vector3(29.6, -34.0, 6.2), Vector3(-46.0, -34.4, 7.0), Vector3(-57.0, -34.4, 7.4),
	Vector3(-73.0, -34.4, 7.2), Vector3(45.0, -34.4, 7.2), Vector3(56.0, -34.4, 7.0),
	Vector3(72.0, -34.4, 7.4), Vector3(-49.0, -18.8, 7.4), Vector3(-65.0, -18.8, 7.8),
	Vector3(49.0, -18.8, 7.6), Vector3(64.0, -18.8, 7.4),
	Vector3(-24.0, -56.0, 13.0), Vector3(6.0, -57.0, 13.6), Vector3(31.0, -56.0, 13.0)]
## Where cars are parked: x, z, turn in degrees. Only those past the ends of
## the cage may be vans, which would stand between camera and pitch.
const CARS: Array[Vector3] = [
	Vector3(-9.0, 25.2, 0.0), Vector3(12.0, 25.2, 180.0), Vector3(37.4, 4.0, 90.0),
	Vector3(-37.4, -4.0, -90.0), Vector3(-19.0, 25.3, 0.0), Vector3(37.4, -10.5, 90.0),
	Vector3(-37.4, 11.0, -90.0), Vector3(-34.0, 25.2, 180.0)]
const BENCHES: Array[Vector3] = [
	Vector3(3.6, -18.7, 180.0), Vector3(-3.0, 17.7, 180.0), Vector3(-18.6, -18.7, 180.0),
	Vector3(24.6, 2.0, -90.0), Vector3(11.6, 17.7, 180.0), Vector3(-24.6, -1.0, 90.0),
	Vector3(-11.6, 17.7, 180.0)]
## Where a landmark has its foot: behind the first row of houses.
const LANDMARK := Vector3(-13.0, 0.0, -57.0)
## How much the walls fade towards the air, so that they stay behind the
## players.
const FADE := 0.12


func _build() -> void:
	folder = FOLDER
	_choose_paints(FADE, Color(0.8, 0.78, 0.74))
	_put_up("canal.glb", WEAR, REFLECTED, WATER)
	_fetch_extras()
	_pour(FAR_EDGE, EDGE, WATER).set_shader_parameter("shore_place", BASIN)
	_place_usual(_material(COPIES_SHADER, "things"), TREES, FAR_TREES, CARS, BENCHES)
	_raise_landmark(LANDMARK)
	_sow(FOLDER + "places.json")
