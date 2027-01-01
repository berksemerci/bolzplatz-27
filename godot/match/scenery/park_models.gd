# SPDX-License-Identifier: GPL-2.0-or-later
class_name ParkModels
extends BakedPlace
## An old town park as it was made in Blender (blender/park/): lawns, winding
## paths, a pond with a bridge and a boat house, a bandstand, a round garden
## and flower beds, with their light baked. Trees, shrubs and the plants of
## the beds are placed here, and what only some parks have: an ice-cream man
## and a picnic under green trees, a hut with a stove among firs.

const FOLDER := "res://art/models/park/"
## The height of the water, how far behind the cage it begins and ends, and
## what the maps of the ground and of the shores cover, as in
## blender/park/walks.py.
const WATER := -0.42
const FAR_EDGE := -47.0
const EDGE := -18.3
const WEAR := Vector4(-48.0, -66.0, 96.0, 96.0)
const BASIN := Vector4(-20.0, -47.5, 40.0, 30.0)
const REFLECTED: PackedStringArray = ["Shore", "ShoreWalls"]
const BED_KINDS: PackedStringArray = ["Tulips", "Roses", "Lavender", "Border"]

## Where a large tree can stand: x, z.
const TREES: Array[Vector2] = [
	Vector2(17.8, -34.4), Vector2(-3.4, -44.2), Vector2(-19.8, -39.8), Vector2(10.4, -46.4),
	Vector2(31.4, -40.6), Vector2(-30.8, -43.2), Vector2(38.0, -26.6), Vector2(-45.2, -40.0),
	Vector2(17.4, -52.4), Vector2(-10.4, -56.0), Vector2(34.0, -51.0), Vector2(-27.0, -53.6),
	Vector2(46.0, -42.6), Vector2(36.6, -12.6), Vector2(-38.0, -12.8), Vector2(34.0, 13.4),
	Vector2(-36.6, 28.6), Vector2(46.0, 15.0), Vector2(-47.0, -14.6)]
## Where a slender one can: birches, or pines in a park of firs.
const SLENDER: Array[Vector2] = [
	Vector2(-20.2, -28.6), Vector2(24.6, -30.0), Vector2(-27.4, -41.0), Vector2(20.2, -41.8),
	Vector2(6.8, -51.0), Vector2(34.8, -20.4), Vector2(-43.4, -24.6), Vector2(29.0, 8.4),
	Vector2(-29.4, -10.4), Vector2(-39.4, -47.6), Vector2(40.0, -49.0), Vector2(-20.4, -53.4),
	Vector2(28.6, -11.6)]
## The old trees with a bench around each, whatever the ground wants, and
## the willows at the pond.
const OLD_TREES: Array[Vector2] = [Vector2(28.4, -26.4), Vector2(-35.6, -19.4)]
const WILLOWS: Array[Vector2] = [Vector2(-19.3, -25.6), Vector2(-15.8, -47.6)]
## The belt of trees inside the railings: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-55.0, -66.0, 10.0), Vector3(-48.5, -62.5, 9.0), Vector3(-42.0, -67.0, 10.6),
	Vector3(-35.0, -63.0, 9.4), Vector3(-29.0, -67.4, 10.2), Vector3(-22.0, -63.6, 9.0),
	Vector3(-15.6, -67.0, 10.8), Vector3(-8.6, -64.0, 9.2), Vector3(-2.0, -67.4, 10.4),
	Vector3(4.6, -63.4, 9.0), Vector3(11.0, -67.0, 10.0), Vector3(17.0, -63.8, 9.6),
	Vector3(32.0, -66.4, 10.4), Vector3(38.6, -62.6, 9.2), Vector3(45.0, -67.0, 10.6),
	Vector3(51.6, -63.0, 9.6), Vector3(56.0, -56.0, 10.4), Vector3(54.0, -46.0, 9.4),
	Vector3(57.0, -28.0, 10.2), Vector3(53.6, -19.0, 9.2), Vector3(56.6, -9.0, 10.4),
	Vector3(54.6, 12.0, 9.4), Vector3(56.6, 33.0, 10.0), Vector3(-56.0, -54.0, 10.2),
	Vector3(-53.6, -44.0, 9.2), Vector3(-56.8, -22.0, 10.4), Vector3(-53.4, -12.0, 9.4),
	Vector3(-56.6, 3.0, 10.0), Vector3(-54.4, 13.0, 9.2), Vector3(-56.4, 33.0, 10.4),
	Vector3(-41.0, 38.0, 9.6), Vector3(-27.0, 34.0, 9.0), Vector3(-12.0, 39.0, 9.6),
	Vector3(3.0, 35.0, 9.0), Vector3(17.0, 39.0, 9.8), Vector3(31.0, 34.0, 9.2),
	Vector3(44.0, 38.0, 9.8), Vector3(-82.0, -64.0, 12.0), Vector3(-78.0, -84.0, 13.0),
	Vector3(-60.0, -99.0, 13.0), Vector3(-34.0, -101.0, 12.4), Vector3(-6.0, -100.0, 13.2),
	Vector3(22.0, -101.0, 12.6), Vector3(50.0, -99.0, 13.0), Vector3(77.0, -85.0, 12.4),
	Vector3(83.0, -63.0, 13.0), Vector3(88.0, -20.0, 12.0), Vector3(-88.0, -24.0, 12.4),
	Vector3(86.0, 34.0, 12.0), Vector3(-86.0, 32.0, 12.6)]
## Shrubs: x, z, size.
const SHRUBS: Array[Vector3] = [
	Vector3(17.0, -33.0, 1.0), Vector3(10.3, -33.4, 0.9), Vector3(10.9, -40.4, 1.1),
	Vector3(-45.6, -36.6, 1.3), Vector3(-42.4, -29.6, 1.0), Vector3(-35.0, -33.9, 1.1),
	Vector3(-7.0, -47.4, 1.3), Vector3(-15.8, -33.8, 0.8), Vector3(-17.4, -42.6, 1.2),
	Vector3(9.4, -43.8, 1.2), Vector3(7.0, -45.4, 1.4), Vector3(-2.4, -46.6, 1.1),
	Vector3(27.4, -41.4, 1.4), Vector3(18.6, -46.0, 1.3), Vector3(14.8, -42.2, 1.0),
	Vector3(33.0, -28.6, 1.2), Vector3(36.4, -30.4, 1.0), Vector3(35.0, -16.4, 1.2),
	Vector3(-44.6, -17.6, 1.3), Vector3(-29.6, -15.0, 0.9), Vector3(29.4, -14.6, 1.0),
	Vector3(-33.4, -50.0, 1.5), Vector3(-13.6, -60.0, 1.6), Vector3(-25.6, -60.4, 1.5),
	Vector3(-37.0, -59.6, 1.6), Vector3(0.6, -60.4, 1.5), Vector3(8.4, -59.6, 1.6),
	Vector3(20.2, -60.0, 1.5), Vector3(30.6, -60.4, 1.6), Vector3(42.0, -59.4, 1.5),
	Vector3(29.4, 5.8, 1.0), Vector3(-30.0, -7.6, 1.0), Vector3(-29.0, 1.4, 1.1),
	Vector3(30.0, -4.4, 1.1), Vector3(-30.6, 21.0, 1.1), Vector3(30.4, 20.6, 1.0),
	Vector3(-17.0, 30.0, 1.3), Vector3(-6.6, 28.6, 1.1), Vector3(5.4, 29.4, 1.3),
	Vector3(16.0, 28.8, 1.1), Vector3(-38.0, 29.4, 1.3), Vector3(38.6, 29.0, 1.3)]
## Where cars are parked: in the street behind the railings.
const CARS: Array[Vector3] = [
	Vector3(-34.0, -76.0, 0.0), Vector3(12.0, -76.0, 180.0), Vector3(-12.0, -76.0, 0.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-7.6, -16.0, 0.0), Vector3(7.6, -16.0, 0.0), Vector3(-16.4, -16.0, 0.0),
	Vector3(15.6, -16.0, 0.0), Vector3(-21.0, -34.0, 0.0), Vector3(26.4, -31.9, 0.0),
	Vector3(25.5, 4.0, -90.0), Vector3(-25.5, 3.0, 90.0), Vector3(25.5, -6.0, -90.0),
	Vector3(-13.4, 15.6, 180.0), Vector3(6.6, 15.6, 180.0), Vector3(17.6, 15.6, 180.0),
	Vector3(-25.5, -8.0, 90.0), Vector3(-26.4, -30.4, 180.0)]
## Where a landmark has its foot, and the room it gets among the trees.
const LANDMARK := Vector2(13.6, -57.0)
const LANDMARK_ROOM := 15.0
## The boards of the boat house and the paints of the boats, under green
## trees, in autumn, among blossom and among firs.
const BOARDS: Array[Array] = [
	[Color(0.64, 0.29, 0.23), Color(0.36, 0.5, 0.42), Color(0.27, 0.42, 0.54)],
	[Color(0.74, 0.56, 0.32), Color(0.5, 0.26, 0.2), Color(0.3, 0.42, 0.36)],
	[Color(0.58, 0.69, 0.72), Color(0.86, 0.82, 0.72), Color(0.66, 0.34, 0.3)],
	[Color(0.3, 0.36, 0.36), Color(0.62, 0.3, 0.22), Color(0.78, 0.74, 0.64)]]
## The shrubs stand low and dense, and closer to the lamps than any crown.
const SHRUBS_BY_NIGHT := 3.0
## How much the walls fade towards the air, so that they stay behind the
## players.
const FADE := 0.22

var _land := {}


func _build() -> void:
	folder = FOLDER
	var place := _view.place
	var firs := place.tree_kind == GroundData.Trees.FIRS
	_choose_paints(FADE, Color(0.8, 0.8, 0.76), BOARDS[clampi(place.tree_kind, 0, 3)])
	_put_up("park.glb", WEAR, REFLECTED, WATER)
	_fetch_extras([FOLDER + "extras.glb", FOLDER + "seasons.glb"])
	_pour(FAR_EDGE, EDGE, WATER).set_shader_parameter("shore_place", BASIN)
	_land = (load(FOLDER + "places.json") as JSON).data
	var copies := _material(COPIES_SHADER, "things")
	var large: Array[Vector2] = []
	var slender: Array[Vector2] = []
	large.assign(_view.some(place.trees, TREES).filter(_has_room))
	slender.assign(_view.some(place.trees, SLENDER).filter(_has_room))
	_grow("Spruce" if firs else "Oak", _some_trees(large + OLD_TREES), copies)
	_grow("Pine" if firs else "Birch", _some_trees(slender), copies)
	if not firs:
		_grow("Willow", _some_trees(WILLOWS), copies, "", Color(0.45, 0.53, 0.29))
	var belt: Array[Vector3] = []
	belt.assign(FAR_TREES.filter(func(at: Vector3) -> bool: return _has_room(Vector2(at.x, at.y))))
	_grow("Spruce" if firs else "FarTree", _tall_trees(belt, 12.0 if firs else 8.0), copies, "Far")
	_plant_shrubs(firs)
	_park(_view.some(place.cars, CARS), copies, -0.08, _view.cage.x + 5.0)
	_put_benches(_view.some(place.benches, BENCHES), copies)
	super._copies("Winter" if firs else "Summer", [Transform3D.IDENTITY] as Array[Transform3D],
			copies, [place.accent] as Array[Color])
	_raise_landmark(Vector3(LANDMARK.x, 0.0, LANDMARK.y), LANDMARK_ROOM)
	_sow(FOLDER + "places.json", PackedStringArray(["Grass", "Daisy"]) + BED_KINDS)


## A landmark pushes the trees aside.
func _has_room(at: Vector2) -> bool:
	return _view.place.landmark == GroundData.Landmark.NONE \
			or at.distance_to(LANDMARK) > LANDMARK_ROOM * 0.5 + 3.0


## How high the lawns are at x, z: blender/park/walks.py has written it down
## on a grid.
func _ground(x: float, z: float) -> float:
	var grid: Array = _land["ground"]
	var high: Array = _land["high"]
	var across := int(grid[3])
	var u := clampf((x - float(grid[0])) / float(grid[2]), 0.0, across - 1.001)
	var v := clampf((z - float(grid[1])) / float(grid[2]), 0.0, high.size() / across - 1.001)
	var i := int(v) * across + int(u)
	var near := lerpf(high[i], high[i + 1], u - floorf(u))
	var away := lerpf(high[i + across], high[i + across + 1], u - floorf(u))
	return lerpf(near, away, v - floorf(v)) * 0.01


## Whatever has no height of its own stands on the lawns.
func _copies(part: String, places: Array[Transform3D], material: Material,
		paints: Array[Color] = [], prefix := "") -> void:
	for i in places.size():
		if places[i].origin.y == 0.0:
			places[i].origin.y = _ground(places[i].origin.x, places[i].origin.z)
	super._copies(part, places, material, paints, prefix)


func _plant_shrubs(firs: bool) -> void:
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	var greens: Array = [Color(0.3, 0.42, 0.22), Color(0.36, 0.47, 0.26), Color(0.26, 0.38, 0.24)]
	for site in SHRUBS:
		if _has_room(Vector2(site.x, site.y)):
			places.append(_upright(site.x, site.y, _view.rng.randf() * TAU, site.z))
			var tint: Color = greens[_view.rng.randi_range(0, greens.size() - 1)]
			tints.append(tint.darkened(0.25) if firs else tint)
	var leaves := ShaderMaterial.new()
	leaves.shader = load(LEAVES_SHADER)
	leaves.set_shader_parameter("twigs", load(SHARED + "leaves.webp"))
	leaves.set_shader_parameter("night_share", SHRUBS_BY_NIGHT)
	_materials.append(leaves)
	_copies("Shrub", places, leaves, tints)


## Whatever was planted in a bed has the colour it was painted in.
func _tone(kind: String, tone: float) -> Color:
	return Color.WHITE.darkened(0.12 * tone) if BED_KINDS.has(kind) else super(kind, tone)
