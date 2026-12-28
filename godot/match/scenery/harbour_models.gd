# SPDX-License-Identifier: GPL-2.0-or-later
class_name HarbourModels
extends Node3D
## The Old Harbour as it was made in Blender (blender/harbour/): quay, boats,
## cargo, buildings and the shore across the water, with their light baked.
## Everything that stands still comes as a few large meshes; what a ground
## may have more or less of is placed here, each kind drawn in one go.

const FOLDER := "res://art/models/harbour/"
const SKIES := "res://art/sky/"
const BAKED_SHADER := "res://match/shaders/baked.gdshader"
const COPIES_SHADER := "res://match/shaders/baked_copies.gdshader"
const QUAY_SHADER := "res://match/shaders/quay.gdshader"
const WATER_SHADER := "res://match/shaders/water.gdshader"
const SKY_SHADER := "res://match/shaders/mirrored_sky.gdshader"
const LEAVES_SHADER := "res://match/shaders/leaves.gdshader"
const TIMES: PackedStringArray = ["day", "evening", "night"]
## The height of the water and the two quays, as in blender/harbour/plan.py.
const WATER := -0.95
const FAR_EDGE := -80.0
const EDGE := -21.14
## The meshes that stand in the water and are seen in it.
const REFLECTED: PackedStringArray = ["Boats", "Shore", "ShoreWalls"]
## The parts of the shaders' tile numbers that stand for blossom.
const BLOSSOM_TILE := 2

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

var _view: StadiumView
var _materials: Array[ShaderMaterial] = []
var _baked: Array[ShaderMaterial] = []
var _sky_materials: Array[ShaderMaterial] = []
var _paints := PackedColorArray()
var _extras := {}
var _standing: Array[PackedVector3Array] = []
## Where the copies of a MultiMesh stand: without a screen it forgets.
var _places := {}


func build(view: StadiumView) -> void:
	name = "Models"
	_view = view
	var fronts := view.plaster()
	var first := view.rng.randi_range(0, fronts.size() - 1)
	var second := (first + view.rng.randi_range(1, fronts.size() - 1)) % fronts.size()
	var boats: Array = BOAT_PAINT[view.rng.randi_range(0, BOAT_PAINT.size() - 1)]
	_paints = PackedColorArray([view.place.accent, fronts[first], fronts[second],
			boats[0], boats[1], boats[2]])
	var things := _material(BAKED_SHADER, "things")
	var ground := _material(QUAY_SHADER, "ground")
	var walls := _material(BAKED_SHADER, "ground")
	for part: Array in _meshes("harbour.glb"):
		var mesh: Mesh = part[1]
		var material := things
		if part[0] == "Paving":
			material = ground
		elif String(part[0]).ends_with("Walls"):
			material = walls
		_show(part[0], mesh, material)
		if REFLECTED.has(part[0]):
			var below := _show(String(part[0]) + "Mirrored", mesh, material)
			below.transform = Transform3D(Basis.from_scale(Vector3(1.0, -1.0, 1.0)),
					Vector3(0.0, 2.0 * WATER, 0.0))
	for part: Array in _meshes("extras.glb"):
		_extras[part[0]] = part[1]
	_build_water()
	_place_extras(things)
	set_lights(0.0, 0.0)


## What a ground can have more or less of: trees, cars, benches, a landmark.
func _place_extras(things: ShaderMaterial) -> void:
	var copies := _material(COPIES_SHADER, "things")
	var place := _view.place
	var rng := _view.rng
	var firs := place.tree_kind == GroundData.Trees.FIRS
	var trees: Array[Transform3D] = []
	for site: Vector2 in _view.some(place.trees, TREES):
		var size := rng.randf_range(0.88, 1.12)
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size),
				Vector3(site.x, 0.0, site.y)))
	_grow("Fir" if firs else "Tree", trees, copies)
	var far: Array[Transform3D] = []
	for site in FAR_TREES:
		var size := site.z / (7.4 if firs else 8.0)
		far.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size),
				Vector3(site.x, 0.0, site.y)))
	_grow("Fir" if firs else "FarTree", far, copies, "Far")

	var cars: Array[Transform3D] = []
	var vans: Array[Transform3D] = []
	for site: Vector3 in _view.some(place.cars, CARS):
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(site.z + rng.randf_range(-1.5, 1.5))),
				Vector3(site.x, -0.12, site.y))
		if absf(site.x) > _view.cage.x + 5.0 and rng.randf() < 0.5:
			vans.append(at)
		else:
			cars.append(at)
	var paints: Array[Color] = []
	for i in cars.size() + vans.size():
		paints.append(StadiumView.CAR_PAINT[rng.randi_range(0, StadiumView.CAR_PAINT.size() - 1)])
	_copies("Car", cars, copies, paints)
	_copies("Van", vans, copies, paints.slice(cars.size()))
	var benches: Array[Transform3D] = []
	for site: Vector3 in _view.some(place.benches, BENCHES):
		benches.append(Transform3D(Basis(Vector3.UP, deg_to_rad(site.z)),
				Vector3(site.x, 0.0, site.y)))
	_copies("Bench", benches, copies)
	if place.landmark == GroundData.Landmark.CRANE:
		var crane := _show("Crane", _extras["Crane"], things)
		crane.position = CRANE
		crane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	else:
		Landmarks.build(_view, LANDMARK, 17.0)


func _grow(kind: String, places: Array[Transform3D], wood: ShaderMaterial, prefix := "") -> void:
	if places.is_empty():
		return
	var colours := _view.foliage()
	var tints: Array[Color] = []
	for i in places.size():
		tints.append(colours[_view.rng.randi_range(0, colours.size() - 1)])
	_copies(kind + "Wood", places, wood, [], prefix)
	var leaves := ShaderMaterial.new()
	leaves.shader = load(LEAVES_SHADER)
	leaves.set_shader_parameter("twigs", load(FOLDER + "leaves.webp"))
	if _view.place.tree_kind == GroundData.Trees.BLOSSOM:
		leaves.set_shader_parameter("tile", BLOSSOM_TILE)
	_materials.append(leaves)
	_copies(kind + "Leaves", places, leaves, tints, prefix)


## Draws one of the extras at each of `places`, in its paint.
func _copies(part: String, places: Array[Transform3D], material: Material,
		paints: Array[Color] = [], prefix := "") -> void:
	if places.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _extras[part]
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		var paint := paints[i].srgb_to_linear() if i < paints.size() else Color.WHITE
		many.set_instance_custom_data(i, Color(sqrt(paint.r), sqrt(paint.g), sqrt(paint.b)))
	var node := MultiMeshInstance3D.new()
	node.name = prefix + part
	node.multimesh = many
	node.material_override = material
	node.layers = MatchLighting.SURROUNDINGS_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if prefix != "" \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(node)
	_places[node] = places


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


## As StadiumView.set_lights. Which of the baked lights is shown follows from
## the lamps: they are off by day, half on in the evening.
func set_lights(lamps: float, flood: float) -> void:
	var time := 0 if lamps < 0.25 else (1 if lamps < 0.8 else 2)
	for material in _materials:
		material.set_shader_parameter("lamps", lamps)
		material.set_shader_parameter("flood", flood)
		material.set_shader_parameter("night_strength", 2.4 if time == 2 else 0.0)
	for material in _baked:
		material.set_shader_parameter("light_time", time)
		material.set_shader_parameter("light_map", load(FOLDER + "light_%s.webp" % TIMES[time]))
	for material in _sky_materials:
		material.set_shader_parameter("sky", load(SKIES + TIMES[time] + ".webp"))


## The corners of everything that stands here: all but the paving, the water
## and what the water shows.
func standing() -> Array[PackedVector3Array]:
	if not _standing.is_empty():
		return _standing
	for child in get_children():
		if ["Paving", "Water", "MirroredSky"].has(String(child.name)) \
				or String(child.name).ends_with("Mirrored"):
			continue
		var many := (child as MultiMeshInstance3D).multimesh if child is MultiMeshInstance3D \
				else null
		var mesh := many.mesh if many != null else (child as MeshInstance3D).mesh
		var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		if many == null:
			_standing.append((child as Node3D).transform * points)
		else:
			for at: Transform3D in _places[child]:
				_standing.append(at * points)
	return _standing


## How many triangles all of this is.
func triangles() -> int:
	var count := 0
	for child in get_children():
		if child is MultiMeshInstance3D:
			var many := (child as MultiMeshInstance3D).multimesh
			count += many.mesh.get_faces().size() / 3 * many.instance_count
		else:
			count += (child as MeshInstance3D).mesh.get_faces().size() / 3
	return count


## As StadiumView.is_clear.
func is_clear(point: Vector3, margin: float) -> bool:
	for points in standing():
		for at in points:
			if absf(at.x - point.x) < margin and absf(at.z - point.z) < margin and at.y > 0.05:
				return false
	return true


func _material(shader: String, tiles: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(shader)
	material.set_shader_parameter("colour_tiles", load(FOLDER + tiles + "_colour.webp"))
	material.set_shader_parameter("surface_tiles", load(FOLDER + tiles + "_surface.webp"))
	material.set_shader_parameter("paints", _paints)
	if shader == QUAY_SHADER:
		material.set_shader_parameter("wear", load(FOLDER + "wear.webp"))
	_materials.append(material)
	_baked.append(material)
	_sky_materials.append(material)
	return material


## The meshes of a file with their names.
func _meshes(file: String) -> Array[Array]:
	var found: Array[Array] = []
	var scene := (load(FOLDER + file) as PackedScene).instantiate()
	for child in scene.find_children("*", "MeshInstance3D", true, false):
		found.append([String(child.name), (child as MeshInstance3D).mesh])
	scene.free()
	return found


func _show(part: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.layers = MatchLighting.SURROUNDINGS_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
