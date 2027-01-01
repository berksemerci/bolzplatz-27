# SPDX-License-Identifier: GPL-2.0-or-later
class_name BakedPlace
extends Node3D
## Surroundings that were made in Blender, with their light baked: what all
## such places share. Everything that stands still comes as a few large
## meshes; what a ground may have more or less of is placed in the game, each
## kind drawn in one go. There is one script for each place (HarbourModels,
## CanalModels and so on) that says what stands where.
##
## The materials, the twigs of the trees and some things every town has, such
## as cars, lie in the folder of the harbour and serve all places.

const SHARED := "res://art/models/harbour/"
const BAKED_SHADER := "res://match/shaders/baked.gdshader"
const COPIES_SHADER := "res://match/shaders/baked_copies.gdshader"
const LEAVES_SHADER := "res://match/shaders/leaves.gdshader"
const PAVING_SHADER := "res://match/shaders/quay.gdshader"
const TUFTS_SHADER := "res://match/shaders/tufts.gdshader"
const WATER_SHADER := "res://match/shaders/water.gdshader"
const SKY_SHADER := "res://match/shaders/mirrored_sky.gdshader"
## The kinds of tufts in a places.json, as in blender/lot/growth.py.
const TUFTS: PackedStringArray = ["Grass", "Tall", "Weed", "Dandelion", "Daisy"]
const TIMES: PackedStringArray = ["day", "evening", "night"]
## The tile of the picture of twigs that has blossom.
const BLOSSOM_TILE := 2

## Where the light maps and the models of this place are.
var folder := SHARED
## What the files of the light maps begin with: a place may have more than
## one set of them.
var light_set := "light"
## The names of children that are ground or water: nobody walks into them.
var flat := PackedStringArray()

var _view: StadiumView
var _materials: Array[ShaderMaterial] = []
## What casts shadows by day.
var _shading: Array[GeometryInstance3D] = []
var _baked: Array[ShaderMaterial] = []
var _sky_materials: Array[ShaderMaterial] = []
var _paints := PackedColorArray()
var _time := 0
var _weather := Weather.Kind.CLEAR
var _extras := {}
var _standing: Array[PackedVector3Array] = []
## Where the copies of a MultiMesh stand: without a screen it forgets.
var _places := {}
var _tufts: ShaderMaterial


## Puts everything up around the ground of `view`.
func build(view: StadiumView) -> void:
	name = "Models"
	_view = view
	_build()
	set_lights(0.0, 0.0)


## For the places: draw the paints of this ground and put everything up.
func _build() -> void:
	pass


## Draws the paints of this ground: its own, the colours of two kinds of
## houses, which fade by `fade` towards the `air` so that they stay behind the
## players, and three for whatever else is painted.
func _choose_paints(fade: float, air: Color, others: Array = [Color(0.86, 0.82, 0.72),
		Color(0.3, 0.42, 0.46), Color(0.62, 0.3, 0.24)]) -> void:
	var fronts := _view.plaster()
	var first := _view.rng.randi_range(0, fronts.size() - 1)
	var second := (first + _view.rng.randi_range(1, fronts.size() - 1)) % fronts.size()
	_paints = PackedColorArray([_view.place.accent, (fronts[first] as Color).lerp(air, fade),
			(fronts[second] as Color).lerp(air, fade), others[0], others[1], others[2]])


## Puts up what stands still at this place, the meshes of `file` in its
## folder: "Paving" is the ground, whose wear.webp covers `wear_place` (x, z,
## width, depth); what ends with "Walls" is made of the materials of the
## ground, everything else of those of things. Those among `reflected` are
## seen in the water at `level`. Returns the material of the things.
func _put_up(file: String, wear_place: Vector4, reflected := PackedStringArray(),
		level := 0.0) -> ShaderMaterial:
	var things := _material(BAKED_SHADER, "things")
	var walls := _material(BAKED_SHADER, "ground")
	var ground := _material(PAVING_SHADER, "ground")
	ground.set_shader_parameter("wear", load(folder + "wear.webp"))
	ground.set_shader_parameter("wear_place", wear_place)
	for part: Array in _meshes(folder + file):
		var material := things
		if part[0] == "Paving":
			material = ground
		elif String(part[0]).ends_with("Walls"):
			material = walls
		_show(part[0], part[1], material)
		if reflected.has(part[0]):
			_mirror(part[0], part[1], material, level)
	flat.append("Paving")
	return things


## Takes the meshes of more files, besides the trees, cars and benches every
## place has, for _copies to draw.
func _fetch_extras(files := PackedStringArray()) -> void:
	for file: String in PackedStringArray([SHARED + "extras.glb", LotModels.FOLDER
			+ "extras.glb"]) + files:
		for part: Array in _meshes(file):
			_extras[part[0]] = part[1]


## What a ground can have more or less of, at the sites a place has for it:
## `trees` (x, z), `cars` and `benches` (x, z, turn in degrees), and trees
## further away that are always there (x, z, height). The road lies at `road`.
func _place_usual(copies: ShaderMaterial, trees: Array[Vector2], far_trees: Array[Vector3],
		cars: Array[Vector3], benches: Array[Vector3], road := -0.1) -> void:
	var place := _view.place
	var firs := place.tree_kind == GroundData.Trees.FIRS
	_grow("Fir" if firs else "Tree", _some_trees(_view.some(place.trees, trees)), copies)
	_grow("Fir" if firs else "FarTree", _tall_trees(far_trees, 7.4 if firs else 8.0), copies, "Far")
	_park(_view.some(place.cars, cars), copies, road, _view.cage.x + 5.0)
	_put_benches(_view.some(place.benches, benches), copies)


## The landmark of this ground, if it has one, with its foot at `at`. It may
## be as wide as `room` metres along x and z.
func _raise_landmark(at: Vector3, room := 18.0) -> void:
	Landmarks.build(_view, at, room)


## Trees of a kind, their crowns in the colours of the ground's trees or all
## in `tint`.
func _grow(kind: String, places: Array[Transform3D], wood: ShaderMaterial, prefix := "",
		tint := Color.TRANSPARENT) -> void:
	if places.is_empty():
		return
	var colours := _view.foliage()
	var tints: Array[Color] = []
	for i in places.size():
		var own: Color = colours[_view.rng.randi_range(0, colours.size() - 1)]
		tints.append(own if tint.a == 0.0 else tint)
	_copies(kind + "Wood", places, wood, [], prefix)
	var leaves := ShaderMaterial.new()
	leaves.shader = load(LEAVES_SHADER)
	leaves.set_shader_parameter("twigs", load(SHARED + "leaves.webp"))
	if _view.place.tree_kind == GroundData.Trees.BLOSSOM:
		leaves.set_shader_parameter("tile", BLOSSOM_TILE)
	_materials.append(leaves)
	_copies(kind + "Leaves", places, leaves, tints, prefix)


## Trees of about their usual size, turned as chance has it, at `sites`.
func _some_trees(sites: Array) -> Array[Transform3D]:
	var trees: Array[Transform3D] = []
	for site: Vector2 in sites:
		var size := _view.rng.randf_range(0.88, 1.12)
		trees.append(_upright(site.x, site.y, _view.rng.randf() * TAU, size))
	return trees


## Trees of a height each: x, z, height. `usual` is how tall their mesh is.
func _tall_trees(sites: Array[Vector3], usual: float) -> Array[Transform3D]:
	var trees: Array[Transform3D] = []
	for site in sites:
		trees.append(_upright(site.x, site.y, _view.rng.randf() * TAU, site.z / usual))
	return trees


## Cars, and vans among those further than `vans_past` from the middle, at
## `sites`: x, z, turn in degrees. The road there lies at `road`.
func _park(sites: Array, copies: ShaderMaterial, road: float, vans_past: float) -> void:
	var rng := _view.rng
	var cars: Array[Transform3D] = []
	var vans: Array[Transform3D] = []
	for site: Vector3 in sites:
		var at := _upright(site.x, site.y, deg_to_rad(site.z + rng.randf_range(-1.5, 1.5)))
		at.origin.y = road
		if absf(site.x) > vans_past and rng.randf() < 0.5:
			vans.append(at)
		else:
			cars.append(at)
	var paints: Array[Color] = []
	for i in cars.size() + vans.size():
		paints.append(StadiumView.CAR_PAINT[rng.randi_range(0, StadiumView.CAR_PAINT.size() - 1)])
	_copies("Car", cars, copies, paints)
	_copies("Van", vans, copies, paints.slice(cars.size()))


func _put_benches(sites: Array, copies: ShaderMaterial) -> void:
	var benches: Array[Transform3D] = []
	for site: Vector3 in sites:
		benches.append(_upright(site.x, site.y, deg_to_rad(site.z)))
	_copies("Bench", benches, copies)


## Tufts of grass, weeds and flowers, or what else a place grows, where the
## ground has them. The file `sites` says for each: x and z in centimetres, a
## turn in degrees, a size in percent, a tone and, where not all of them stand
## on the ground, how high; and where the ground has its light on the light map.
func _sow(sites: String, kinds := TUFTS) -> void:
	var found: Dictionary = (load(sites) as JSON).data
	var material := ShaderMaterial.new()
	material.shader = load(TUFTS_SHADER)
	_tufts = material
	var light: Array = found["light"]
	material.set_shader_parameter("light_u", Vector3(light[0], light[1], light[2]))
	material.set_shader_parameter("light_v", Vector3(light[3], light[4], light[5]))
	_materials.append(material)
	_baked.append(material)
	for kind in kinds:
		var places: Array[Transform3D] = []
		var tones: Array[Color] = []
		for tuft: Array in found.get(kind, []):
			var place := _upright(tuft[0] * 0.01, tuft[1] * 0.01, deg_to_rad(tuft[2]),
					tuft[3] * 0.01)
			if tuft.size() > 5:
				place.origin.y = tuft[5] * 0.01
			places.append(place)
			tones.append(_tone(kind, tuft[4] * 0.01))
		if places.is_empty():
			continue
		flat.append(kind)
		_copies(kind, places, material, tones)
		(get_node(kind) as MultiMeshInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The colour over that of a tuft of a kind: no two are of the same green.
## `tone` is from 0 to 1.
func _tone(_kind: String, tone: float) -> Color:
	return Color(0.84 + 0.16 * tone, 0.92 + 0.08 * tone, 0.8 + 0.1 * tone)


## Shows a mesh a second time, upside down under the water at `level`, where
## the water finds its reflection.
func _mirror(part: String, mesh: Mesh, material: Material, level: float) -> void:
	var below := _show(part + "Mirrored", mesh, material)
	flat.append(String(below.name))
	below.transform = Transform3D(Basis.from_scale(Vector3(1.0, -1.0, 1.0)),
			Vector3(0.0, 2.0 * level, 0.0))


## Water at `level` between two banks, and the sky it shows.
func _pour(far_edge: float, edge: float, level: float) -> ShaderMaterial:
	var plane := PlaneMesh.new()
	plane.size = Vector2(620.0, edge - far_edge + 0.4)
	var water := ShaderMaterial.new()
	water.shader = load(WATER_SHADER)
	water.set_shader_parameter("waves", load(SHARED + "waves.webp"))
	water.set_shader_parameter("shore", load(folder + "shore.webp"))
	_materials.append(water)
	var surface := _show("Water", plane, water)
	surface.position = Vector3(0.0, level, (edge + far_edge) * 0.5)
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
	below.position.y = level - 0.05
	flat.append_array(["Water", "MirroredSky"])
	return water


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


static func _upright(x: float, z: float, turn: float, size := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(x, 0.0, z))


## Draws one of the extras at each of `places`, in its paint.
func _copies(part: String, places: Array[Transform3D], material: Material,
		paints: Array[Color] = [], prefix := "") -> void:
	if places.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	# The Compatibility renderer takes a colour from every copy, whether it has
	# one or not; without white ones all paint turns black there.
	many.use_colors = true
	many.mesh = _extras[part]
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, Color.WHITE)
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
	if prefix == "" and not flat.has(part):
		_shading.append(node)


## As StadiumView.set_weather.
func set_weather(weather: Weather.Kind) -> void:
	_weather = weather


## As StadiumView.set_lights. Which of the baked lights is shown follows from
## the lamps: they are off by day, half on in the evening.
func set_lights(lamps: float, flood: float) -> void:
	var time := 0 if lamps < 0.25 else (1 if lamps < 0.8 else 2)
	_time = time
	var air := get_viewport().find_world_3d().environment if is_inside_tree() else null
	for material in _materials:
		material.set_shader_parameter("lamps", lamps)
		material.set_shader_parameter("flood", flood)
		material.set_shader_parameter("night_strength", 2.4 if time == 2 else 0.0)
		if air != null:
			material.set_shader_parameter("air_colour", air.fog_light_color)
			material.set_shader_parameter("air_density", air.fog_density)
	_show_light()
	# At night all of it would be drawn once more for every floodlight, for
	# shadows nobody sees behind it. The lamps of the place are baked.
	for thing in _shading:
		thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if time == 2 \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var above := MatchLighting.SKIES if _weather == Weather.Kind.CLEAR else MatchLighting.CLOUDS
	for material in _sky_materials:
		material.set_shader_parameter("sky", above[time])


## Hands out the light map of this time of day.
func _show_light() -> void:
	var map: Texture2D = load(folder + "%s_%s.webp" % [light_set, TIMES[_time]])
	var by_day: Texture2D = load(folder + "%s_%s.webp" % [light_set, TIMES[0]])
	for material in _baked:
		material.set_shader_parameter("light_time", _time)
		material.set_shader_parameter("light_map", map)
		if _weather != Weather.Kind.CLEAR:
			material.set_shader_parameter("day_map", by_day)


## The corners of everything that stands here: all but what is `flat`.
func standing() -> Array[PackedVector3Array]:
	if not _standing.is_empty():
		return _standing
	for child in get_children():
		if flat.has(String(child.name)):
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


## A material whose light is baked, of one of the two shared sets of
## `tiles`: "things" or "ground".
func _material(shader: String, tiles: String, from := SHARED) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(shader)
	material.set_shader_parameter("colour_tiles", load(from + tiles + "_colour.webp"))
	material.set_shader_parameter("surface_tiles", load(from + tiles + "_surface.webp"))
	material.set_shader_parameter("paints", _paints)
	_materials.append(material)
	_baked.append(material)
	_sky_materials.append(material)
	return material


## The meshes of a file with their names.
func _meshes(path: String) -> Array[Array]:
	var found: Array[Array] = []
	var scene := (load(path) as PackedScene).instantiate()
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
