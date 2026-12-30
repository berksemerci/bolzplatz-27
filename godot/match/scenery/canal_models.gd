# SPDX-License-Identifier: GPL-2.0-or-later
class_name CanalModels
extends BakedPlace
## The banks of a canal as they were made in Blender (blender/canal/): paving,
## narrow boats, bridges, a café and a town of narrow houses, with their light
## baked. What a ground may have more or less of is placed here.

const FOLDER := "res://art/models/canal/"
const PAVING_SHADER := "res://match/shaders/quay.gdshader"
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
	flat = ["Paving"]
	var view := _view
	var fronts := view.plaster()
	var first := view.rng.randi_range(0, fronts.size() - 1)
	var second := (first + view.rng.randi_range(1, fronts.size() - 1)) % fronts.size()
	var air := Color(0.8, 0.78, 0.74)
	_paints = PackedColorArray([view.place.accent, (fronts[first] as Color).lerp(air, FADE),
			(fronts[second] as Color).lerp(air, FADE), Color(0.86, 0.82, 0.72),
			Color(0.3, 0.42, 0.46), Color(0.62, 0.3, 0.24)])
	var things := _material(BAKED_SHADER, "things")
	var walls := _material(BAKED_SHADER, "ground")
	var ground := _material(PAVING_SHADER, "ground")
	ground.set_shader_parameter("wear", load(FOLDER + "wear.webp"))
	ground.set_shader_parameter("wear_place", WEAR)
	for part: Array in _meshes(FOLDER + "canal.glb"):
		var material := things
		if part[0] == "Paving":
			material = ground
		elif String(part[0]).ends_with("Walls"):
			material = walls
		_show(part[0], part[1], material)
		if REFLECTED.has(part[0]):
			_mirror(part[0], part[1], material, WATER)
	for file: String in [SHARED + "extras.glb", LotModels.FOLDER + "extras.glb"]:
		for part: Array in _meshes(file):
			_extras[part[0]] = part[1]
	_pour(FAR_EDGE, EDGE, WATER).set_shader_parameter("shore_place", BASIN)
	_place_extras()
	_sow(FOLDER + "places.json")


## What a ground can have more or less of: trees, cars, benches, a landmark.
func _place_extras() -> void:
	var copies := _material(COPIES_SHADER, "things")
	var place := _view.place
	var firs := place.tree_kind == GroundData.Trees.FIRS
	_grow("Fir" if firs else "Tree", _some_trees(_view.some(place.trees, TREES)), copies)
	_grow("Fir" if firs else "FarTree", _tall_trees(FAR_TREES, 7.4 if firs else 8.0), copies, "Far")
	_park(_view.some(place.cars, CARS), copies, -0.1, _view.cage.x + 5.0)
	_put_benches(_view.some(place.benches, BENCHES), copies)
	Landmarks.build(_view, LANDMARK, 18.0)
