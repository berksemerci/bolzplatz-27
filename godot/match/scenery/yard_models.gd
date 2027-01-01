# SPDX-License-Identifier: GPL-2.0-or-later
class_name YardModels
extends BakedPlace
## A works yard as it was made in Blender (blender/yard/): workshops of brick
## around the cage, a narrow track with a turntable, a loading dock, with
## their light baked. What only a gasworks or a brickyard has stands in
## extras.glb; the landmark of the ground says which of the two it is.

const FOLDER := "res://art/models/yard/"
## What the map of the ground covers and where a landmark has its foot, as in
## blender/yard/works_plan.py.
const WEAR := Vector4(-64.0, -50.0, 128.0, 80.0)
const LANDMARK := Vector3(-25.4, 0.0, -63.0)
## The paving lies this much under the pitch.
const GROUND := -0.03

## Where goods are stored behind the far fence and at its corners: x, z, turn
## in degrees.
const GOODS: Array[Vector3] = [
	Vector3(-4.7, -17.6, -2.0), Vector3(0.2, -17.3, 1.0), Vector3(5.1, -17.6, 3.0),
	Vector3(23.9, -17.2, -3.0), Vector3(-27.9, -16.9, 4.0), Vector3(28.6, -17.3, -2.0),
	Vector3(27.0, 4.0, 88.0), Vector3(-27.2, 2.6, 92.0)]
## What a gasworks stores and what a brickyard does, the same number as there
## are places; an empty name leaves one free.
const AT_THE_GASWORKS: PackedStringArray = [
	"Drums", "Timber", "Drums", "Timber", "Drums", "Drums", "", ""]
const AT_THE_BRICKYARD: PackedStringArray = [
	"Timber", "Drums", "Timber", "Coils", "Coils", "Timber", "", ""]
const TREES: Array[Vector2] = [
	Vector2(-33.6, -17.2), Vector2(33.8, -17.3), Vector2(27.6, 12.4), Vector2(-27.4, 13.0),
	Vector2(-34.4, 14.6), Vector2(34.6, 15.2), Vector2(-27.0, 17.4), Vector2(27.6, 17.6),
	Vector2(-38.0, 6.8), Vector2(37.6, 11.4)]
## Trees further away, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-60.0, -56.0, 9.0), Vector3(-36.0, -94.0, 11.0), Vector3(-12.0, -95.0, 10.4),
	Vector3(22.0, -93.0, 11.4), Vector3(66.0, -92.0, 11.0), Vector3(40.0, -72.0, 8.6),
	Vector3(-90.0, -60.0, 11.0), Vector3(90.0, -62.0, 11.4), Vector3(-56.0, 0.0, 8.0),
	Vector3(56.5, -4.0, 8.4), Vector3(-44.0, 44.0, 8.0), Vector3(20.0, 45.0, 7.6)]
## Where cars are parked: x, z, turn in degrees.
const CARS: Array[Vector3] = [
	Vector3(30.6, -25.0, 0.0), Vector3(-41.4, -25.2, 180.0), Vector3(28.4, -9.0, 90.0),
	Vector3(-28.4, -9.8, 90.0), Vector3(44.0, -25.0, 180.0), Vector3(-28.0, 9.8, -90.0),
	Vector3(-10.0, 26.9, 180.0), Vector3(14.0, 26.9, 180.0), Vector3(-26.0, 23.4, 0.0),
	Vector3(36.0, 23.4, 0.0), Vector3(36.4, -11.6, 90.0), Vector3(-44.0, -2.4, 0.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-18.0, -15.3, 0.0), Vector3(7.4, -15.3, 0.0), Vector3(-6.2, -15.3, 0.0),
	Vector3(21.0, -15.3, 0.0), Vector3(24.6, -3.0, -90.0), Vector3(-24.6, 5.0, 90.0),
	Vector3(-11.0, 16.6, 180.0), Vector3(11.0, 16.6, 180.0)]
## The paints of the lorry and of the crane, and the bricks of the three gables.
const GASWORKS_PAINTS: Array[Color] = [
	Color(0.84, 0.8, 0.68), Color(0.36, 0.47, 0.5), Color(0.78, 0.44, 0.31)]
const BRICKYARD_PAINTS: Array[Color] = [
	Color(0.38, 0.52, 0.53), Color(0.8, 0.62, 0.32), Color(0.85, 0.66, 0.46)]
## How much the walls fade towards the air, so that they stay behind the
## players.
const FADE := 0.1
const FADED := Color(0.55, 0.55, 0.52)


func _build() -> void:
	folder = FOLDER
	var gasworks := is_gasworks(_view.place)
	_choose_paints(FADE, Color(0.82, 0.8, 0.76), GASWORKS_PAINTS if gasworks else BRICKYARD_PAINTS)
	_put_up("yard.glb", WEAR)
	_fetch_extras([FOLDER + "extras.glb"])
	var copies := _material(COPIES_SHADER, "things")
	_put_up_works("Gas" if gasworks else "Kiln", copies)
	_store_goods(AT_THE_GASWORKS if gasworks else AT_THE_BRICKYARD, copies)
	_raise_landmark(LANDMARK, 18.0)
	_place_usual(copies, TREES, FAR_TREES, CARS, BENCHES, GROUND)
	_sow(FOLDER + "places.json")


## What is made here: the landmark tells it, or else it is drawn from the
## ground's `details`.
static func is_gasworks(place: GroundData) -> bool:
	match place.landmark:
		GroundData.Landmark.GAS_HOLDER:
			return true
		GroundData.Landmark.CHIMNEYS:
			return false
	return place.details % 2 == 1


## All that only this kind of works has: it was modelled where it stands.
func _put_up_works(part: String, copies: ShaderMaterial) -> void:
	var here: Array[Transform3D] = [Transform3D.IDENTITY]
	_copies(part + "Walls", here, _material(COPIES_SHADER, "ground"))
	_copies(part, here, copies)


func _store_goods(kinds: PackedStringArray, copies: ShaderMaterial) -> void:
	var left := Array(kinds)
	var places := {}
	for site in GOODS:
		var kind: String = left.pop_at(_view.rng.randi_range(0, left.size() - 1))
		if kind == "":
			continue
		var at := _upright(site.x, site.y, deg_to_rad(site.z + _view.rng.randf_range(-3.0, 3.0)))
		at.origin.y = GROUND
		if not places.has(kind):
			places[kind] = [] as Array[Transform3D]
		(places[kind] as Array[Transform3D]).append(at)
	# Paint that has stood in the sun: quiet enough to stay behind the players.
	var paints: Array[Color] = [
		_view.place.accent.lerp(FADED, 0.45), Color(0.36, 0.45, 0.5), Color(0.54, 0.4, 0.33)]
	for kind: String in places:
		var some: Array[Color] = []
		for i in (places[kind] as Array).size():
			some.append(paints[(i + _view.place.details) % paints.size()])
		_copies(kind, places[kind], copies, some)
