# SPDX-License-Identifier: GPL-2.0-or-later
class_name FlatsModels
extends BakedPlace
## Streets between blocks of flats as they were made in Blender
## (blender/flats/), with their light baked: shops, balconies, a playground, a
## kiosk, a square with a fountain. What a ground may have more or less of is
## placed here, what stands on the square (a landmark or an old tree), and
## what goes on at the corner with the kiosk, which no two kinds of these
## grounds have alike.

const FOLDER := "res://art/models/flats/"
## What the map of the ground covers, and where the square has its middle, as
## in blender/flats/flat_plan.py.
const WEAR := Vector4(-64.0, -60.0, 128.0, 90.0)
const MIDDLE := Vector2(-22.4, -45.6)
const KIOSK := Vector2(18.4, -18.35)
## The pavement of the far street is a little higher than the pitch.
const KERB := 0.03

## Where a tree can stand in an iron grate along the far street: x, z.
const STREET_TREES: Array[Vector2] = [
	Vector2(-17.0, -28.95), Vector2(10.6, -28.95), Vector2(-1.2, -28.95), Vector2(19.4, -28.95),
	Vector2(28.0, -28.95), Vector2(6.3, -28.95)]
## And on the grass.
const LAWN_TREES: Array[Vector2] = [
	Vector2(-14.9, -18.3), Vector2(27.2, -17.6), Vector2(-27.7, 5.0), Vector2(27.7, -5.4),
	Vector2(-7.2, -18.5), Vector2(27.7, 5.6), Vector2(10.4, -18.2), Vector2(-27.7, -5.8)]
## Trees further away, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-9.0, -50.0, 8.6), Vector3(3.6, -50.5, 9.4), Vector3(16.0, -49.0, 8.2),
	Vector3(25.6, -50.6, 9.0), Vector3(-29.9, -51.4, 7.0), Vector3(-52.0, -49.0, 8.6),
	Vector3(-66.0, -48.0, 8.0), Vector3(50.0, -48.6, 8.8), Vector3(67.0, -49.4, 8.0),
	Vector3(59.0, -9.0, 8.4), Vector3(58.0, 8.0, 7.8), Vector3(-58.0, -8.0, 8.2),
	Vector3(-59.0, 9.0, 8.6), Vector3(-14.0, 46.0, 8.0),
	Vector3(12.0, 47.0, 8.6)]
## Where cars are parked: x, z, turn in degrees. Only those past the ends of
## the cage may be vans, which would stand between camera and pitch.
const CARS: Array[Vector3] = [
	Vector3(8.6, -22.2, 0.0), Vector3(-7.2, -22.2, 0.0), Vector3(-16.4, -27.05, 180.0),
	Vector3(20.6, -27.05, 180.0), Vector3(-20.2, -22.2, 0.0), Vector3(7.0, -27.05, 180.0),
	Vector3(32.3, -6.0, 90.0), Vector3(-32.3, 4.0, 90.0), Vector3(37.0, 8.0, -90.0),
	Vector3(-37.0, -9.0, -90.0), Vector3(-12.6, -22.2, 0.0), Vector3(26.0, -22.2, 0.0),
	Vector3(-10.0, 24.9, 180.0), Vector3(14.0, 24.9, 180.0), Vector3(48.0, -27.0, 180.0),
	Vector3(-32.3, -37.0, 90.0), Vector3(32.3, 11.0, 90.0), Vector3(-37.0, 12.0, -90.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-8.6, -15.9, 0.0), Vector3(10.4, -15.9, 0.0), Vector3(-16.4, -15.9, 0.0),
	Vector3(25.4, -15.9, 0.0), Vector3(24.7, 4.0, -90.0), Vector3(-24.7, -3.0, 90.0),
	Vector3(-11.6, 15.0, 180.0), Vector3(11.6, 15.0, 180.0), Vector3(-21.9, -29.7, 0.0)]
## Around the old tree, where no landmark has the square: x, z, turn.
const ROUND_THE_TREE: Array[Vector3] = [
	Vector3(-22.4, -43.2, 0.0), Vector3(-24.8, -45.6, -90.0), Vector3(-20.0, -45.6, 90.0)]
## Where taxis wait for the trains, along the near kerb.
const TAXIS: Array[Vector3] = [Vector3(13.4, -22.2, 0.0), Vector3(18.3, -22.2, 0.0)]
const TAXI := Color(0.93, 0.86, 0.66)
## What the corner with the kiosk is like: a market, the way to a station, or
## a place to sit under strings of lights.
enum Corner { MARKET, STATION, LIGHTS }
## The fronts that take no colour of the ground's two share these tones, and
## how much every front fades towards the air, so that it stays behind the
## players.
const AIR := Color(0.84, 0.81, 0.76)
const FADE := 0.14
const FADE_BRIGHT := 0.34


func _build() -> void:
	folder = FOLDER
	_paint_fronts()
	_put_up("flats.glb", WEAR)
	_fetch_extras([FOLDER + "extras.glb"])
	var copies := _material(COPIES_SHADER, "things")
	var place := _view.place
	var far_trees := FAR_TREES.duplicate()
	if place.landmark == GroundData.Landmark.NONE:
		far_trees.append(Vector3(MIDDLE.x, MIDDLE.y, 9.6))
		_put_benches_at("Square", ROUND_THE_TREE, copies)
	else:
		_raise_landmark(Vector3(MIDDLE.x, KERB, MIDDLE.y), 11.5)
	var street_trees := _view.some(place.trees, STREET_TREES)
	var trees: Array[Vector2] = []
	trees.assign(street_trees + _view.some(place.trees, LAWN_TREES))
	_set_grates(street_trees, copies)
	_furnish(posmod(place.details, Corner.size()) as Corner, copies)
	_place_usual(copies, [], far_trees, CARS, BENCHES)
	_plant(trees, copies)
	_sow(FOLDER + "places.json")


## The five fronts of the far row in five colours: the two the ground draws
## and three more of its own kind of houses, all a little faded by the sun.
func _paint_fronts() -> void:
	var fronts := _view.plaster()
	var fade := FADE_BRIGHT if _view.place.houses == GroundData.Houses.BRIGHT else FADE
	_choose_paints(fade, AIR)
	var others: Array[Color] = []
	for front: Color in fronts:
		var tone := front.lerp(AIR, fade)
		if not (tone.is_equal_approx(_paints[1]) or tone.is_equal_approx(_paints[2])):
			others.append(tone)
	for i in 3:
		if others.is_empty():
			break
		_paints[3 + i] = others[i % others.size()]


func _plant(trees: Array[Vector2], copies: ShaderMaterial) -> void:
	_grow("Fir" if _view.place.tree_kind == GroundData.Trees.FIRS else "Tree", _some_trees(trees),
			copies)


func _put_benches_at(prefix: String, sites: Array[Vector3], copies: ShaderMaterial) -> void:
	var benches: Array[Transform3D] = []
	for site in sites:
		benches.append(_raised(site.x, site.y, site.z))
	_copies("Bench", benches, copies, [], prefix)


func _set_grates(sites: Array, copies: ShaderMaterial) -> void:
	var grates: Array[Transform3D] = []
	for site: Vector2 in sites:
		grates.append(_raised(site.x, site.y))
	_copies("Grate", grates, copies, [], "Tree")


## What goes on around the kiosk.
func _furnish(corner: Corner, copies: ShaderMaterial) -> void:
	var paint: Array[Color] = [_view.place.accent]
	match corner:
		Corner.MARKET:
			_copies("Market", [_upright(-24.6, -30.6, 0.0)] as Array[Transform3D], copies, paint)
			_copies("FlowerCart", [_upright(14.6, -18.9, deg_to_rad(14.0))] as Array[Transform3D],
					copies, paint)
		Corner.STATION:
			_copies("StationClock", [_upright(13.9, -19.5, 0.0)] as Array[Transform3D], copies,
					paint)
			_copies("Pillar", [_upright(-19.4, -30.3, 0.0)] as Array[Transform3D], copies, paint)
			var ranks: Array[Transform3D] = []
			for site in TAXIS:
				var at := _upright(site.x, site.y, deg_to_rad(site.z))
				at.origin.y = -0.1
				ranks.append(at)
			_copies("Car", ranks, copies, [TAXI, TAXI] as Array[Color], "Taxi")
			_copies("TaxiLight", ranks, copies, [], "Lit")
		Corner.LIGHTS:
			_copies("Lights", [_upright(KIOSK.x, KIOSK.y, 0.0)] as Array[Transform3D], copies,
					paint)


static func _raised(x: float, z: float, turn := 0.0) -> Transform3D:
	var at := _upright(x, z, deg_to_rad(turn))
	at.origin.y = KERB
	return at
