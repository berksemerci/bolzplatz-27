# SPDX-License-Identifier: GPL-2.0-or-later
class_name MarketModels
extends BakedPlace
## An old market square as it was made in Blender (blender/market/): two rows
## of stalls, a fountain, a town hall, a café and tall houses over arcades,
## with their light baked. What a ground may have more or less of is placed
## here, and what stands on the plot beside the town hall: a clock tower,
## another landmark or an old tree with benches around it.

const FOLDER := "res://art/models/market/"
## What the map of the ground covers and where the plot has its middle, as in
## blender/market/market_plan.py.
const WEAR := Vector4(-56.0, -47.0, 112.0, 84.0)
const PLOT := Vector2(-7.2, -36.2)

## Where a tree can stand on the square: x, z.
const TREES: Array[Vector2] = [
	Vector2(-28.9, -20.6), Vector2(29.0, -20.4), Vector2(-33.4, -14.0), Vector2(33.6, -9.0),
	Vector2(33.4, 8.6), Vector2(-33.6, 6.0), Vector2(-29.0, 20.4), Vector2(29.0, 20.4),
	Vector2(-33.4, 16.0), Vector2(33.4, 16.4), Vector2(33.6, -16.8), Vector2(-27.9, 1.6)]
## Trees further away, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-26.0, -46.6, 7.4), Vector3(29.2, -46.8, 7.0), Vector3(-4.0, -46.4, 8.0),
	Vector3(-10.8, -46.8, 7.2), Vector3(50.0, -27.6, 7.0), Vector3(-52.0, -27.9, 7.4),
	Vector3(54.0, 27.8, 7.0), Vector3(-54.0, 27.8, 7.0)]
## Where cars are parked: x, z, turn in degrees. Only those past the ends of
## the cage may be vans, which would stand between camera and pitch.
const CARS: Array[Vector3] = [
	Vector3(-35.9, -19.2, 90.0), Vector3(35.9, -11.8, -90.0), Vector3(35.9, 5.4, 90.0),
	Vector3(-35.9, 2.0, -90.0), Vector3(-41.5, -27.8, 0.0), Vector3(42.0, -27.8, 180.0),
	Vector3(-16.0, 28.6, 0.0), Vector3(17.0, 28.6, 180.0), Vector3(35.9, 18.6, -90.0),
	Vector3(-35.9, 9.2, 90.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-19.6, -15.5, 0.0), Vector3(10.9, -15.5, 0.0), Vector3(-8.6, -15.5, 0.0),
	Vector3(20.0, -15.5, 0.0), Vector3(-25.4, 4.0, 90.0), Vector3(25.4, -4.0, -90.0),
	Vector3(-12.4, 15.4, 180.0), Vector3(12.4, 15.4, 180.0), Vector3(-32.0, 10.8, 90.0),
	Vector3(32.0, 12.4, -90.0)]
## Around the old tree, where no landmark has the plot: x, z, turn.
const ROUND_THE_TREE: Array[Vector3] = [
	Vector3(-7.2, -33.8, 0.0), Vector3(-9.6, -36.2, -90.0), Vector3(-4.8, -36.2, 90.0)]
## How much the walls fade towards the air, so that they stay behind the
## players.
const FADE := 0.08


func _build() -> void:
	folder = FOLDER
	_choose_paints(FADE, Color(0.86, 0.82, 0.75))
	_put_up("market.glb", WEAR)
	_fetch_extras()
	var copies := _material(COPIES_SHADER, "things")
	var far_trees := FAR_TREES.duplicate()
	if _view.place.landmark == GroundData.Landmark.NONE:
		far_trees.append(Vector3(PLOT.x, PLOT.y, 9.4))
		var benches: Array[Transform3D] = []
		for site in ROUND_THE_TREE:
			benches.append(_upright(site.x, site.y, deg_to_rad(site.z)))
		_copies("Bench", benches, copies, [], "Plot")
	else:
		_raise_landmark(Vector3(PLOT.x, 0.0, PLOT.y), 9.4)
	_place_usual(copies, TREES, far_trees, CARS, BENCHES, -0.03)
	_sow(FOLDER + "places.json")
