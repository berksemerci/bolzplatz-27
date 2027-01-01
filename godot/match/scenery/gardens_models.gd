# SPDX-License-Identifier: GPL-2.0-or-later
class_name GardensModels
extends BakedPlace
## The allotments as they were made in Blender (blender/gardens/): plots with
## sheds, greenhouses, beds and fences, the lanes around them and the backs of
## the terraces, with their light baked. Everything that grows is placed here.

const FOLDER := "res://art/models/gardens/"
## What the map of the ground covers, as in blender/gardens/plots.py.
const WEAR := Vector4(-48.0, -66.0, 96.0, 96.0)
## What grows in the beds, as in blender/gardens/crops.py.
const CROPS: PackedStringArray = ["Cabbage", "Lettuce", "Leek", "Carrot", "Potato", "Bean",
	"Strawberry", "Sunflower", "Dahlia", "Phlox", "Pumpkin", "Maize", "Rhubarb", "Meadow"]

## Where a fruit tree can stand: x, z.
const TREES: Array[Vector2] = [
	Vector2(-38.2, -30.6), Vector2(6.7, -31.4), Vector2(38.9, -28.0), Vector2(-6.2, -42.6),
	Vector2(-31.3, -30.6), Vector2(12.4, -31.6), Vector2(-18.8, -42.9), Vector2(38.9, -30.9),
	Vector2(10.9, -48.4), Vector2(-20.6, -43.2), Vector2(21.3, -49.2), Vector2(-43.0, -42.4),
	Vector2(-44.0, -20.0), Vector2(5.2, -43.0), Vector2(-31.4, -43.0), Vector2(27.6, -42.6),
	Vector2(-42.8, 1.6), Vector2(40.0, -43.0), Vector2(-38.4, -24.0), Vector2(44.4, 12.6),
	Vector2(-43.2, -4.6), Vector2(28.0, 6.0), Vector2(-31.2, 15.0), Vector2(31.4, 16.4),
	Vector2(-23.4, 33.8), Vector2(10.6, 34.4), Vector2(-1.0, 34.0)]
## The apple tree the hens live under, with a ladder in it. It is always there.
const APPLE_TREE: Array[Vector2] = [Vector2(24.3, -23.7)]
## Trees further away, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-41.0, -61.0, 11.0), Vector3(-25.0, -63.0, 12.0), Vector3(-9.0, -61.0, 11.4),
	Vector3(3.6, -64.0, 12.0), Vector3(25.4, -62.0, 11.6), Vector3(38.0, -62.0, 12.0),
	Vector3(8.4, -76.0, 11.0), Vector3(27.0, -80.0, 12.0), Vector3(-55.0, -44.0, 9.0),
	Vector3(56.0, -45.0, 9.4), Vector3(-69.0, -30.0, 10.0), Vector3(69.0, -32.0, 10.4),
	Vector3(-57.0, 24.0, 9.0), Vector3(56.0, 23.0, 9.6), Vector3(-42.0, 50.0, 10.0),
	Vector3(40.0, 51.0, 10.4), Vector3(0.0, 51.0, 9.4), Vector3(-90.0, -102.0, 12.0),
	Vector3(-52.0, -101.0, 11.0), Vector3(66.0, -102.0, 12.6), Vector3(98.0, -104.0, 11.4),
	Vector3(-105.0, -58.0, 11.0), Vector3(-106.0, 12.0, 12.0), Vector3(107.0, -48.0, 12.0),
	Vector3(108.0, 24.0, 11.0), Vector3(-72.0, 85.0, 12.0), Vector3(22.0, 86.0, 11.0),
	Vector3(84.0, 87.0, 12.4), Vector3(-124.0, 11.0, 10.0), Vector3(-47.0, -140.0, 12.0),
	Vector3(70.0, -150.0, 12.0)]
## Where cars are parked: between the two rows of houses, at the right end
## and in the lane. x, z, turn in degrees.
const CARS: Array[Vector3] = [
	Vector3(11.9, -39.6, 90.0), Vector3(40.8, -5.8, 180.0), Vector3(20.4, -40.2, -90.0),
	Vector3(40.9, -2.9, 0.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-7.6, -15.25, 0.0), Vector3(8.0, -15.25, 0.0), Vector3(-17.6, -15.25, 0.0),
	Vector3(17.6, -15.25, 0.0), Vector3(25.45, 4.6, -90.0), Vector3(-25.45, -3.0, 90.0),
	Vector3(-12.6, 15.2, 180.0), Vector3(6.6, 15.2, 180.0)]
## Where a landmark has its foot: between the two rows of houses.
const LANDMARK := Vector2(16.0, -55.0)
const LANDMARK_ROOM := 12.0
## The paints of the sheds: of the man with the pumpkins, of the flowers and
## of the family.
const SHEDS: Array[Array] = [
	[Color(0.84, 0.64, 0.33), Color(0.56, 0.7, 0.76), Color(0.68, 0.3, 0.24)],
	[Color(0.5, 0.62, 0.5), Color(0.9, 0.78, 0.5), Color(0.3, 0.46, 0.56)],
	[Color(0.66, 0.36, 0.3), Color(0.86, 0.83, 0.74), Color(0.42, 0.56, 0.44)],
	[Color(0.52, 0.58, 0.66), Color(0.8, 0.56, 0.48), Color(0.82, 0.68, 0.38)]]
## How much the walls fade towards the air, so that they stay behind the
## players.
const FADE := 0.3


func _build() -> void:
	folder = FOLDER
	var place := _view.place
	_choose_paints(FADE, Color(0.8, 0.8, 0.76),
			SHEDS[posmod(place.tree_kind + place.details, SHEDS.size())])
	_put_up("gardens.glb", WEAR)
	_fetch_extras([FOLDER + "extras.glb"])
	var copies := _material(COPIES_SHADER, "things")
	_plant_trees(copies)
	_park(_view.some(place.cars, CARS), copies, -0.03, _view.cage.x + 5.0)
	_put_benches(_view.some(place.benches, BENCHES), copies)
	_raise_landmark(Vector3(LANDMARK.x, 0.0, LANDMARK.y), LANDMARK_ROOM)
	_sow(FOLDER + "places.json", PackedStringArray(["Grass"]) + CROPS)


## Fruit trees in the gardens, and taller ones behind the houses. Among firs
## only the one with the ladder bears fruit.
func _plant_trees(copies: ShaderMaterial) -> void:
	var kind := _view.place.tree_kind
	var sites: Array[Vector2] = []
	sites.assign(_view.some(_view.place.trees, TREES).filter(_has_room))
	var trees := _some_trees(sites)
	var fruit := _some_trees(APPLE_TREE)
	var belt: Array[Vector3] = []
	belt.assign(FAR_TREES.filter(func(at: Vector3) -> bool: return _has_room(Vector2(at.x, at.y))))
	if kind == GroundData.Trees.FIRS:
		_grow("Fir", _smaller(trees) + _tall_trees(belt, 7.4), copies)
		_grow("Fruit", fruit, copies, "", Color(0.36, 0.47, 0.24))
	else:
		fruit += trees
		_grow("FarTree", _tall_trees(belt, 8.0), copies, "Far")
		_grow("Fruit", fruit, copies)
	if kind != GroundData.Trees.BLOSSOM:
		_copies("Apples", fruit, copies)


## Nobody lets a fir grow tall over his vegetables.
func _smaller(trees: Array[Transform3D]) -> Array[Transform3D]:
	var small: Array[Transform3D] = []
	for tree in trees:
		small.append(tree * Transform3D(Basis.from_scale(Vector3.ONE * 0.68), Vector3.ZERO))
	return small


## A landmark pushes the trees aside.
func _has_room(at: Vector2) -> bool:
	return _view.place.landmark == GroundData.Landmark.NONE \
			or at.distance_to(LANDMARK) > LANDMARK_ROOM * 0.5 + 2.5


## No two plants of a row are of the same green; some lettuce is red.
func _tone(kind: String, tone: float) -> Color:
	if kind == "Grass":
		return super(kind, tone)
	if kind == "Lettuce" and tone < 0.5:
		return Color(0.6 + 0.2 * tone, 0.31, 0.55)
	return Color.WHITE.darkened(0.16 * tone)
