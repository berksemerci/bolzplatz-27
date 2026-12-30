# SPDX-License-Identifier: GPL-2.0-or-later
class_name HarbourModels
extends BakedPlace
## The Old Harbour as it was made in Blender (blender/harbour/): quay, boats,
## cargo, buildings and the shore across the water, with their light baked.
## Everything that stands still comes as a few large meshes; what a ground
## may have more or less of is placed here, each kind drawn in one go.

const FOLDER := "res://art/models/harbour/"
const QUAY_SHADER := "res://match/shaders/quay.gdshader"
const WATER_SHADER := "res://match/shaders/water.gdshader"
const SKY_SHADER := "res://match/shaders/mirrored_sky.gdshader"
## The height of the water and the two quays, as in blender/harbour/plan.py.
const WATER := -0.95
const FAR_EDGE := -80.0
const EDGE := -21.14
## The meshes that stand in the water and are seen in it.
const REFLECTED: PackedStringArray = ["Boats", "Shore", "ShoreWalls"]

## Where a tree can stand on this side: x, z.
const TREES: Array[Vector2] = [
	Vector2(-28.4, 17.2), Vector2(29.4, 16.4), Vector2(29.8, 4.4), Vector2(-46.0, 18.0),
	Vector2(40.0, 18.2), Vector2(29.6, -3.2), Vector2(-37.5, 18.0), Vector2(49.0, 18.0),
	Vector2(-55.0, 18.0), Vector2(33.6, 17.6)]
## Trees on the other shore, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-73.0, -94.0, 7.5), Vector3(-53.3, -91.0, 7.0), Vector3(-38.2, -92.0, 8.0),
	Vector3(-7.8, -91.5, 7.6), Vector3(15.4, -90.5, 7.2), Vector3(17.6, -95.0, 9.0),
	Vector3(45.0, -92.0, 7.8), Vector3(58.0, -92.5, 8.4), Vector3(79.0, -94.0, 8.0),
	Vector3(-94.0, -92.0, 9.0), Vector3(-66.0, -109.0, 11.0), Vector3(-49.0, -110.0, 10.0),
	Vector3(-41.0, -109.0, 11.5), Vector3(-10.0, -109.0, 11.0), Vector3(3.5, -108.0, 10.0),
	Vector3(26.0, -109.0, 11.0), Vector3(32.0, -110.0, 10.5), Vector3(61.0, -109.0, 11.5),
	Vector3(80.0, -110.0, 11.0), Vector3(100.0, -98.0, 9.0), Vector3(-104.0, -104.0, 10.0)]
## Where cars are parked: x, z, turn in degrees. Only those past the ends of
## the cage may be vans, which would stand between camera and pitch.
const CARS: Array[Vector3] = [
	Vector3(-10.5, 25.2, 0.0), Vector3(7.8, 25.2, 180.0), Vector3(31.5, 25.1, 0.0),
	Vector3(-17.4, 25.3, 0.0), Vector3(16.6, 25.2, 0.0), Vector3(-31.0, 25.1, 180.0),
	Vector3(1.4, 25.2, 0.0), Vector3(-39.0, 25.2, 0.0), Vector3(42.0, 25.2, 180.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-3.0, 17.7, 180.0), Vector3(27.2, 3.0, -90.0), Vector3(11.6, 17.7, 180.0),
	Vector3(-11.6, 17.7, 180.0), Vector3(3.0, 17.7, 180.0), Vector3(27.2, -1.0, -90.0),
	Vector3(-27.4, 7.2, 90.0)]
const CRANE := Vector3(30.6, 0.0, -17.65)
## Where any other landmark has its foot.
const LANDMARK := Vector3(57.0, 0.0, -9.0)
const BOAT_PAINT: Array[Array] = [
	[Color(0.22, 0.38, 0.52), Color(0.88, 0.86, 0.8), Color(0.32, 0.47, 0.4)],
	[Color(0.3, 0.46, 0.42), Color(0.86, 0.82, 0.72), Color(0.26, 0.36, 0.5)],
	[Color(0.26, 0.34, 0.46), Color(0.9, 0.88, 0.84), Color(0.72, 0.55, 0.24)],
	[Color(0.62, 0.3, 0.24), Color(0.84, 0.85, 0.82), Color(0.3, 0.42, 0.46)]]

func _build() -> void:
	folder = FOLDER
	flat = ["Paving", "Water", "MirroredSky"]
	var view := _view
	var fronts := view.plaster()
	var first := view.rng.randi_range(0, fronts.size() - 1)
	var second := (first + view.rng.randi_range(1, fronts.size() - 1)) % fronts.size()
	var boats: Array = BOAT_PAINT[view.rng.randi_range(0, BOAT_PAINT.size() - 1)]
	_paints = PackedColorArray([view.place.accent, fronts[first], fronts[second],
			boats[0], boats[1], boats[2]])
	var things := _material(BAKED_SHADER, "things")
	var ground := _material(QUAY_SHADER, "ground")
	ground.set_shader_parameter("wear", load(FOLDER + "wear.webp"))
	var walls := _material(BAKED_SHADER, "ground")
	for part: Array in _meshes(FOLDER + "harbour.glb"):
		var mesh: Mesh = part[1]
		var material := things
		if part[0] == "Paving":
			material = ground
		elif String(part[0]).ends_with("Walls"):
			material = walls
		_show(part[0], mesh, material)
		if REFLECTED.has(part[0]):
			var below := _show(String(part[0]) + "Mirrored", mesh, material)
			flat.append(String(below.name))
			below.transform = Transform3D(Basis.from_scale(Vector3(1.0, -1.0, 1.0)),
					Vector3(0.0, 2.0 * WATER, 0.0))
	for part: Array in _meshes(FOLDER + "extras.glb"):
		_extras[part[0]] = part[1]
	_build_water()
	_place_extras(things)


## What a ground can have more or less of: trees, cars, benches, a landmark.
func _place_extras(things: ShaderMaterial) -> void:
	var copies := _material(COPIES_SHADER, "things")
	var place := _view.place
	var firs := place.tree_kind == GroundData.Trees.FIRS
	_grow("Fir" if firs else "Tree", _some_trees(_view.some(place.trees, TREES)), copies)
	_grow("Fir" if firs else "FarTree", _tall_trees(FAR_TREES, 7.4 if firs else 8.0), copies, "Far")
	_park(_view.some(place.cars, CARS), copies, -0.12, _view.cage.x + 5.0)
	_put_benches(_view.some(place.benches, BENCHES), copies)
	if place.landmark == GroundData.Landmark.CRANE:
		var crane := _show("Crane", _extras["Crane"], things)
		crane.position = CRANE
		crane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	else:
		Landmarks.build(_view, LANDMARK, 17.0)


## The surface of the basin and the sky it shows.
func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(620.0, EDGE - FAR_EDGE + 0.4)
	var water := ShaderMaterial.new()
	water.shader = load(WATER_SHADER)
	water.set_shader_parameter("waves", load(FOLDER + "waves.webp"))
	water.set_shader_parameter("shore", load(FOLDER + "shore.webp"))
	_materials.append(water)
	var surface := _show("Water", plane, water)
	surface.position = Vector3(0.0, WATER, (EDGE + FAR_EDGE) * 0.5)
	var bowl := SphereMesh.new()
	bowl.radius = 330.0
	bowl.height = 660.0
	bowl.radial_segments = 24
	bowl.rings = 11
	var above := ShaderMaterial.new()
	above.shader = load(SKY_SHADER)
	_materials.append(above)
	_sky_materials.append(above)
	var below := _show("MirroredSky", _lower_half(bowl), above)
	below.position.y = WATER - 0.05


## The lower half of a ball.
func _lower_half(ball: SphereMesh) -> Mesh:
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for i in range(0, indices.size(), 3):
		if maxf(points[indices[i]].y, maxf(points[indices[i + 1]].y,
				points[indices[i + 2]].y)) < 1.0:
			kept.append_array([indices[i], indices[i + 1], indices[i + 2]])
	arrays[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
