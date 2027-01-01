# SPDX-License-Identifier: GPL-2.0-or-later
class_name RooftopModels
extends BakedPlace
## The roof of a tower as it was made in Blender (blender/rooftop/): felt,
## pebbles, machines and what the people have carried up, and the city far
## below and around it, with their light baked. What a ground may have more or
## less of is placed here: trees in tubs up on the roof, trees and cars down
## in the streets, and the landmark, which stands on a house of its own.

const FOLDER := "res://art/models/rooftop/"
## What the map of the ground covers, how high the streets lie, and the middle
## of the house under the landmark, as in blender/rooftop/rooftop_plan.py.
const WEAR := Vector4(-32.0, -22.0, 64.0, 42.0)
const STREET := -41.6
const PLINTH := Vector2(-15.0, -78.0)

## How high the house under each landmark is, so that all of them end at about
## the same height, in the order of GroundData.Landmark; the first is for the
## garden that is there without one.
const FEET: Array[float] = [-8.0, -27.5, -22.0, -13.0, -23.5, -25.0, -26.0]
## Where a tree can stand in a tub on the roof: x, z, height.
const TUBS: Array[Vector3] = [
	Vector3(-21.9, -18.7, 2.9), Vector3(1.9, -19.4, 2.4), Vector3(24.6, -18.3, 2.7),
	Vector3(-28.6, -14.6, 2.7), Vector3(28.9, -12.0, 2.8), Vector3(-7.0, -19.5, 2.5),
	Vector3(-29.4, 2.0, 2.6), Vector3(29.4, 0.6, 2.7), Vector3(-29.0, 15.6, 2.6),
	Vector3(29.0, 16.4, 2.6)]
## In the garden where no landmark stands: x and z from its middle, height.
const GARDEN: Array[Vector3] = [
	Vector3(-6.4, 5.6, 5.0), Vector3(-1.8, 2.6, 6.2), Vector3(4.2, 5.2, 5.4),
	Vector3(6.2, -2.4, 6.0), Vector3(-5.2, -4.0, 6.4), Vector3(1.4, -5.4, 5.6)]
## Small trees in tubs on two roofs across the street, which are always there:
## x, height of the earth, z and height.
const SMALL: Array[Vector4] = [
	Vector4(-17.3, -2.95, -47.0, 2.4), Vector4(-5.9, -2.95, -38.1, 2.1),
	Vector4(-11.3, -2.95, -55.8, 2.9), Vector4(-5.9, -2.95, -49.4, 2.5),
	Vector4(-11.1, -2.95, -37.9, 2.0), Vector4(21.9, 5.15, -37.9, 2.2),
	Vector4(30.1, 5.15, -37.9, 2.3), Vector4(21.9, 5.15, -46.0, 2.4),
	Vector4(25.7, 5.15, -37.9, 2.0)]
## Trees along the streets, whatever the ground wants: x, z, height.
const STREET_TREES: Array[Vector3] = [
	Vector3(3.6, -48.0, 8.0), Vector3(22.4, -52.0, 8.4), Vector3(3.6, -66.0, 8.2),
	Vector3(22.4, -70.0, 7.8), Vector3(3.6, -84.0, 8.0), Vector3(22.4, -86.0, 8.2),
	Vector3(3.4, -112.0, 8.4), Vector3(22.6, -116.0, 8.0), Vector3(3.4, -130.0, 8.2),
	Vector3(22.6, -134.0, 8.4), Vector3(-45.4, -28.0, 8.0), Vector3(-45.4, -8.0, 8.4),
	Vector3(-45.4, 10.0, 7.8), Vector3(45.4, -30.0, 8.2), Vector3(45.4, -6.0, 8.0),
	Vector3(45.4, 12.0, 8.4)]
## Where cars are parked down there: x, z, turn in degrees.
const CARS: Array[Vector3] = [
	Vector3(-24.0, -23.6, 0.0), Vector3(-9.0, -34.6, 180.0), Vector3(7.6, -46.0, 90.0),
	Vector3(18.4, -54.0, -90.0), Vector3(33.6, -9.0, 90.0), Vector3(-33.6, 4.0, -90.0),
	Vector3(26.0, -34.6, 180.0), Vector3(-44.4, -2.0, 90.0), Vector3(7.6, -61.0, 90.0),
	Vector3(18.4, -75.0, -90.0), Vector3(44.4, 6.0, -90.0), Vector3(12.0, 21.6, 0.0)]
const BENCHES: Array[Vector3] = [
	Vector3(2.0, -16.0, 0.0), Vector3(-11.4, -15.3, 0.0), Vector3(11.0, -16.0, 0.0),
	Vector3(-25.8, 7.6, 90.0), Vector3(25.8, 1.6, -90.0), Vector3(-2.0, -16.0, 0.0),
	Vector3(-15.0, 16.0, 180.0), Vector3(25.8, -6.6, -90.0)]
## How much the walls fade towards the air, so that they stay behind the
## players.
const FADE := 0.1
## How tall the trees of extras.glb are: round ones and firs.
const TREE := 8.0
const FIR := 7.4


func _build() -> void:
	folder = FOLDER
	_choose_paints(FADE, Color(0.84, 0.81, 0.78))
	_put_up("rooftop.glb", WEAR)
	_fetch_extras([FOLDER + "extras.glb"])
	var copies := _material(COPIES_SHADER, "things")
	var landmark := int(_view.place.landmark)
	var foot := Vector3(PLINTH.x, FEET[landmark], PLINTH.y)
	_copies("Plinth", [Transform3D(Basis.IDENTITY, foot)], copies)
	var firs := _view.place.tree_kind == GroundData.Trees.FIRS
	var usual := FIR if firs else TREE
	var far := "Fir" if firs else "FarTree"
	# Down in the streets little light reaches the crowns.
	var trees: Array[Transform3D] = []
	for site in STREET_TREES:
		trees.append(_tree(Vector3(site.x, STREET, site.y), site.z / usual))
	_grow(far, trees, copies, "Street", (_view.foliage()[0] as Color).darkened(0.45))
	trees = []
	for site in SMALL:
		trees.append(_tree(Vector3(site.x, site.y, site.z), site.w / usual))
	if landmark == GroundData.Landmark.NONE:
		for site in GARDEN:
			trees.append(_tree(foot + Vector3(site.x, 0.0, site.y), site.z / usual))
	else:
		_raise_landmark(foot, 16.0)
	_grow(far, trees, copies, "Far")
	# Trees on the roof: small ones, each in a tub.
	var tubs: Array[Transform3D] = []
	var small: Array[Transform3D] = []
	for site: Vector3 in _view.some(_view.place.trees, TUBS):
		tubs.append(_upright(site.x, site.y, 0.0))
		small.append(_tree(Vector3(site.x, 0.6, site.y), site.z / usual))
	_copies("Tub", tubs, copies)
	_grow(far, small, copies, "Roof")
	_park(_view.some(_view.place.cars, CARS), copies, STREET, _view.cage.x + 5.0)
	_put_benches(_view.some(_view.place.benches, BENCHES), copies)
	_sow(FOLDER + "places.json")


func _tree(at: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _view.rng.randf() * TAU).scaled(Vector3.ONE * size), at)
