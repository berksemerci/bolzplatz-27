# SPDX-License-Identifier: GPL-2.0-or-later
class_name TerracesModels
extends BakedPlace
## Streets of terraced houses as they were made in Blender (blender/terraces/):
## a green with low walls, front gardens, a baker's and a tea room, with their
## light baked. What a ground may have more or less of is placed here, and what
## stands on the plot in the far row: a mill, another landmark or an old tree.

const FOLDER := "res://art/models/terraces/"
const PAVING_SHADER := "res://match/shaders/quay.gdshader"
## What the map of the ground covers and where the plot has its middle, as in
## blender/terraces/lanes.py.
const WEAR := Vector4(-64.0, -49.0, 128.0, 80.0)
const PLOT := Vector2(-21.7, -39.4)
## The shaft of the mill's sails, from the foot of the mill (mill.py), and how
## long they take for a turn.
const HUB := Vector3(0.0, 14.45, 4.4)
const SECONDS_A_TURN := 17.0

## Where a tree can stand on the green: x, z.
const TREES: Array[Vector2] = [
	Vector2(-7.2, -18.5), Vector2(8.2, -18.6), Vector2(21.8, -18.7), Vector2(15.0, -18.4),
	Vector2(27.6, 5.4), Vector2(-27.6, -5.0), Vector2(-26.6, -18.4), Vector2(-18.4, -18.6),
	Vector2(-27.6, 6.2), Vector2(27.6, -6.4), Vector2(-12.6, -18.4), Vector2(28.4, -18.4)]
## Trees further away, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-10.5, -44.6, 7.2), Vector3(4.0, -45.0, 6.4), Vector3(17.5, -44.4, 7.0),
	Vector3(27.0, -45.2, 6.6), Vector3(-26.4, -52.0, 7.6), Vector3(-45.0, -44.6, 7.0),
	Vector3(-60.0, -45.0, 6.6), Vector3(46.0, -45.0, 7.2), Vector3(63.0, -44.4, 6.8),
	Vector3(58.4, -8.0, 7.0), Vector3(58.4, 9.0, 6.6), Vector3(-58.4, -10.0, 6.8),
	Vector3(-58.4, 7.0, 7.2), Vector3(-36.0, -102.0, 12.0), Vector3(-8.0, -104.0, 13.0),
	Vector3(24.0, -101.0, 12.4), Vector3(70.0, -103.0, 12.6), Vector3(-74.0, -100.0, 12.0),
	Vector3(96.0, -52.0, 11.0), Vector3(98.0, -16.0, 12.0), Vector3(-97.0, -40.0, 11.6),
	Vector3(-98.0, -4.0, 11.0)]
## Where cars are parked: x, z, turn in degrees. Only those past the ends of
## the cage may be vans, which would stand between camera and pitch.
const CARS: Array[Vector3] = [
	Vector3(12.0, -22.4, 0.0), Vector3(-7.5, -22.4, 0.0), Vector3(-14.0, -26.9, 180.0),
	Vector3(19.0, -26.9, 180.0), Vector3(-21.0, -22.4, 0.0), Vector3(4.5, -26.9, 180.0),
	Vector3(32.4, -6.0, 90.0), Vector3(-32.4, 4.0, 90.0), Vector3(36.9, 8.0, -90.0),
	Vector3(-36.9, -9.0, -90.0), Vector3(-10.0, 24.9, 180.0), Vector3(14.0, 24.9, 180.0),
	Vector3(48.0, -26.9, 180.0), Vector3(-50.0, -22.4, 0.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-19.4, -15.7, 0.0), Vector3(9.6, -15.7, 0.0), Vector3(-9.4, -15.7, 0.0),
	Vector3(19.2, -15.7, 0.0), Vector3(24.7, 4.0, -90.0), Vector3(-24.7, -3.0, 90.0),
	Vector3(-11.6, 15.0, 180.0), Vector3(11.6, 15.0, 180.0)]
## Around the old tree, where no landmark has the plot: x, z, turn.
const ROUND_THE_TREE: Array[Vector3] = [
	Vector3(-21.7, -36.9, 0.0), Vector3(-24.2, -39.4, -90.0), Vector3(-19.2, -39.4, 90.0)]
## How much the walls fade towards the air, so that they stay behind the
## players.
const FADE := 0.1

var _sails: MultiMesh


func _build() -> void:
	folder = FOLDER
	flat = ["Paving"]
	var view := _view
	var fronts := view.plaster()
	var first := view.rng.randi_range(0, fronts.size() - 1)
	var second := (first + view.rng.randi_range(1, fronts.size() - 1)) % fronts.size()
	var air := Color(0.82, 0.8, 0.76)
	_paints = PackedColorArray([view.place.accent, (fronts[first] as Color).lerp(air, FADE),
			(fronts[second] as Color).lerp(air, FADE), Color(0.86, 0.82, 0.72),
			Color(0.3, 0.42, 0.46), Color(0.62, 0.3, 0.24)])
	var things := _material(BAKED_SHADER, "things")
	var walls := _material(BAKED_SHADER, "ground")
	var ground := _material(PAVING_SHADER, "ground")
	ground.set_shader_parameter("wear", load(FOLDER + "wear.webp"))
	ground.set_shader_parameter("wear_place", WEAR)
	for part: Array in _meshes(FOLDER + "terraces.glb"):
		var material := things
		if part[0] == "Paving":
			material = ground
		elif String(part[0]).ends_with("Walls"):
			material = walls
		_show(part[0], part[1], material)
	for file: String in [SHARED + "extras.glb", LotModels.FOLDER + "extras.glb",
			FOLDER + "mill.glb"]:
		for part: Array in _meshes(file):
			_extras[part[0]] = part[1]
	_place_extras()
	_sow(FOLDER + "places.json")


## What a ground can have more or less of: trees, cars, benches, a landmark.
func _place_extras() -> void:
	var copies := _material(COPIES_SHADER, "things")
	var place := _view.place
	var firs := place.tree_kind == GroundData.Trees.FIRS
	var far_trees := FAR_TREES.duplicate()
	var benches: Array = _view.some(place.benches, BENCHES)
	match place.landmark:
		GroundData.Landmark.NONE:
			far_trees.append(Vector3(PLOT.x, PLOT.y, 9.6))
			benches.append_array(ROUND_THE_TREE)
		GroundData.Landmark.WINDMILL:
			_raise_mill(copies)
		_:
			Landmarks.build(_view, Vector3(PLOT.x, 0.0, PLOT.y), 12.0)
	_grow("Fir" if firs else "Tree", _some_trees(_view.some(place.trees, TREES)), copies)
	_grow("Fir" if firs else "FarTree", _tall_trees(far_trees, 7.4 if firs else 8.0), copies, "Far")
	_park(_view.some(place.cars, CARS), copies, -0.1, _view.cage.x + 5.0)
	_put_benches(benches, copies)


func _raise_mill(copies: ShaderMaterial) -> void:
	var foot := _upright(PLOT.x, PLOT.y, 0.0)
	var paint: Array[Color] = [_view.place.accent]
	_copies("Mill", [foot] as Array[Transform3D], copies, paint)
	_copies("Sails", [foot.translated(HUB)] as Array[Transform3D], copies, paint)
	_sails = (get_node("Sails") as MultiMeshInstance3D).multimesh


## The wind turns the sails.
func _process(delta: float) -> void:
	if _sails != null:
		var at := _sails.get_instance_transform(0)
		at.basis = Basis(Vector3.BACK, -delta * TAU / SECONDS_A_TURN) * at.basis
		_sails.set_instance_transform(0, at.orthonormalized())
