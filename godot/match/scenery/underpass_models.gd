# SPDX-License-Identifier: GPL-2.0-or-later
class_name UnderpassModels
extends BakedPlace
## The raised road and the life below it as they were made in Blender
## (blender/underpass/): piers and walls with what was painted on them, a
## place to skate, a snack stand, a workshop and garages, and behind them a
## railway and blocks of flats, with their light baked. What a ground may have
## more or less of is placed here.

const FOLDER := "res://art/models/underpass/"
## What the map of the ground covers, as in blender/underpass/underpass_plan.py.
const WEAR := Vector4(-64.0, -48.0, 128.0, 80.0)
## How high the water stands in the puddles below the deck. What they show is
## put up once more upside down, and seen through holes in the ground.
const WATER := -0.04
## How high the ground lies below the deck.
const GROUND := -0.03
const REFLECTED: PackedStringArray = ["Under", "Tubes"]
const WATER_COLOUR := Color(0.012, 0.014, 0.02, 0.45)
## The tubes below the deck are cold, where the other lamps of a place are
## warm, and on all day.
const TUBE_COLOUR := Color(0.84, 0.97, 1.0)
const TUBE_GLOW := 4.0
## Where a landmark stands: between the blocks of flats behind the railway.
const LANDMARK := Vector3(9.0, 0.0, -80.0)

## Where a tree can stand: x, z.
const TREES: Array[Vector2] = [
	Vector2(29.6, -1.0), Vector2(-10.5, -38.8), Vector2(-29.6, -12.6), Vector2(29.5, 16.6),
	Vector2(-29.6, 10.2), Vector2(-29.8, -1.4), Vector2(21.3, -39.3), Vector2(29.6, -13.6),
	Vector2(-26.4, -38.6), Vector2(29.6, 5.4), Vector2(4.0, -38.6), Vector2(-29.5, 16.4)]
## Trees further away, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-4.0, -61.0, 9.4), Vector3(20.5, -61.5, 8.6), Vector3(-36.0, -60.5, 9.0),
	Vector3(51.0, -60.8, 9.2), Vector3(-66.0, -61.0, 8.4), Vector3(79.0, -61.0, 9.0),
	Vector3(-45.0, 29.4, 6.6), Vector3(44.0, 29.6, 7.0), Vector3(14.0, 31.5, 6.8),
	Vector3(-18.0, 31.5, 7.2), Vector3(-45.6, 4.6, 7.6), Vector3(46.0, -17.0, 7.4)]
## Where cars are parked in the open: x, z, turn in degrees.
const CARS: Array[Vector3] = [
	Vector3(36.9, -3.4, 90.0), Vector3(-36.9, 8.0, -90.0), Vector3(-32.4, -10.6, 90.0),
	Vector3(36.9, 8.6, 90.0), Vector3(-36.9, -6.4, -90.0), Vector3(32.4, 2.4, -90.0),
	Vector3(-10.0, 24.9, 180.0), Vector3(14.0, 24.9, 180.0), Vector3(36.9, 14.6, 90.0),
	Vector3(-32.4, 12.0, 90.0), Vector3(3.0, 24.9, 180.0), Vector3(-26.0, 24.9, 180.0)]
## The same below the deck, where neither sun nor snow comes.
const SHELTERED: Array[Vector3] = [
	Vector3(23.3, -30.2, -90.0), Vector3(-27.6, -29.6, -90.0), Vector3(28.4, -30.1, 90.0),
	Vector3(13.8, -28.6, 12.0), Vector3(25.8, -30.3, 90.0), Vector3(-44.5, -23.0, 0.0),
	Vector3(44.5, -23.2, 180.0), Vector3(24.6, -22.0, 0.0), Vector3(-46.0, -29.4, 180.0),
	Vector3(47.0, -29.2, 0.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-9.6, -15.2, 180.0), Vector3(24.4, -1.0, -90.0), Vector3(-9.4, 14.6, 180.0),
	Vector3(11.4, -15.2, 180.0), Vector3(24.4, 6.6, -90.0), Vector3(9.4, 14.6, 180.0),
	Vector3(-24.4, 6.0, 90.0), Vector3(17.0, 14.6, 180.0)]
## The size of the dark spot below a car, across and along it.
const SHADE := Vector2(5.4, 2.9)
## How much the walls fade towards the air, so that they stay behind the
## players.
const FADE := 0.14
## About how much light a car gets below the deck by day, in the evening and at
## night, where the lamps are always on.
const BELOW: Array[float] = [0.045, 0.085, 0.1]
## The space below the deck, and how much light of the sky a corner there may
## have by day before snow would lie on it.
const DRY := AABB(Vector3(-330.0, -1.0, -32.75), Vector3(660.0, 7.0, 14.0))
const SNOWLESS := 0.04

## The meshes that stand below the deck, as they are without snow.
var _as_built: Dictionary[String, Mesh] = {}


func _build() -> void:
	folder = FOLDER
	_choose_paints(FADE, Color(0.72, 0.73, 0.74),
			[Color(0.66, 0.5, 0.38), Color(0.36, 0.52, 0.56), Color(0.34, 0.44, 0.46)])
	_put_up("underpass.glb", WEAR, REFLECTED, WATER)
	_fill_puddles()
	_light_tubes()
	_fetch_extras()
	var copies := _material(COPIES_SHADER, "things")
	_place_usual(copies, TREES, FAR_TREES, CARS, BENCHES, -0.07)
	_park_below(copies)
	_darken_below_cars()
	_raise_landmark(LANDMARK)
	_sow(FOLDER + "places.json")


## Makes the water clear: dark, and through it one sees what is upside down
## below.
func _fill_puddles() -> void:
	var water := StandardMaterial3D.new()
	water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = WATER_COLOUR
	(get_node("Puddles") as MeshInstance3D).material_override = water
	flat.append("Puddles")
	# Where nothing stands behind them they show the sky.
	var bowl := SphereMesh.new()
	bowl.radius = 330.0
	bowl.height = 660.0
	bowl.radial_segments = 24
	bowl.rings = 11
	var above := ShaderMaterial.new()
	above.shader = load(SKY_SHADER)
	_materials.append(above)
	_sky_materials.append(above)
	_show("MirroredSky", _lower_half(bowl), above).position.y = WATER - 0.1
	flat.append("MirroredSky")


func _light_tubes() -> void:
	var tube := StandardMaterial3D.new()
	tube.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tube.albedo_color = TUBE_COLOUR * TUBE_GLOW
	for part: String in ["Tubes", "TubesMirrored"]:
		(get_node(part) as MeshInstance3D).material_override = tube


## Parks the cars that stand below the deck. Cars carry the light of open
## ground with them; these get a copy of it that is right for their place.
func _park_below(copies: ShaderMaterial) -> void:
	var usual := {}
	for kind: String in ["Car", "Van"]:
		usual[kind] = _extras[kind]
		_extras[kind] = _below_deck(_extras[kind])
	var before := get_child_count()
	_park(_view.some(_view.place.cars, SHELTERED), copies, GROUND, _view.cage.x + 5.0)
	_extras.merge(usual, true)
	for i in range(before, get_child_count()):
		var cars := get_child(i) as MultiMeshInstance3D
		# The sun does not get there.
		cars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shading.erase(cars)
		cars.name = "Sheltered%d" % (i - before)


## Keeps the baked light, which knows no cars, off the ground below them.
func _darken_below_cars() -> void:
	var places: Array[Transform3D] = []
	for child in get_children():
		if child.name in ["Car", "Van", "Sheltered0", "Sheltered1"]:
			for at: Transform3D in _places[child]:
				places.append(at.translated(Vector3.UP * 0.012))
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.vertex_color_use_as_albedo = true
	_extras["Shade"] = _soft_spot()
	_copies("Shade", places, dark, [], "Car")
	if not places.is_empty():
		flat.append("CarShade")


## A flat dark spot about as long and wide as a car, that gets lighter towards
## its edge.
static func _soft_spot() -> Mesh:
	var spot := SurfaceTool.new()
	spot.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var ways: Array[Vector3] = []
		for k: int in [i, i + 1]:
			var turn := k * TAU / 16.0
			var way := Vector2(cos(turn), sin(turn))
			# Squarer than an oval.
			way *= pow(pow(absf(way.x), 4.0) + pow(absf(way.y), 4.0), -0.25)
			ways.append(Vector3(way.x * SHADE.x, 0.0, way.y * SHADE.y) * 0.5)
		for corner: Array in [[ways[0], 0.0], [ways[1], 0.0], [ways[1] * 0.62, 0.7],
				[ways[0], 0.0], [ways[1] * 0.62, 0.7], [ways[0] * 0.62, 0.7],
				[ways[0] * 0.62, 0.7], [ways[1] * 0.62, 0.7], [Vector3.ZERO, 0.8]]:
			spot.set_normal(Vector3.UP)
			spot.set_color(Color(0.0, 0.0, 0.0, corner[1]))
			spot.add_vertex(corner[0])
	return spot.commit()


## Snow lies wherever the light of the day gets to. What has that light in its
## corners instead of on the light map needs a little less of it to stay bare
## below the deck.
func set_weather(weather: Weather.Kind) -> void:
	super(weather)
	for part: String in ["Near", "Under"]:
		var node := get_node(part) as MeshInstance3D
		if not _as_built.has(part):
			_as_built[part] = node.mesh
		node.mesh = _as_built[part]
		if weather == Weather.Kind.SNOW:
			node.mesh = _without_snow(node.mesh)


static func _without_snow(mesh: Mesh) -> Mesh:
	var arrays := mesh.surface_get_arrays(0)
	var day: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in day.size():
		if day[i].x > 1.004 + SNOWLESS and ways[i].y > 0.0 and DRY.has_point(points[i]):
			day[i].x = 1.004 + SNOWLESS
	arrays[Mesh.ARRAY_TEX_UV2] = day
	var bare := ArrayMesh.new()
	bare.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return bare


## Hands out the light of this time of day. By the light of the lamps, which
## are on all day, one would take the place for one where rain and snow come.
func _show_light() -> void:
	super()
	if _weather != Weather.Kind.CLEAR:
		var open: Texture2D = load(FOLDER + "open_day.webp")
		for material in _baked:
			material.set_shader_parameter("day_map", open)


## A mesh whose corners have the light of a place below the deck.
static func _below_deck(mesh: Mesh) -> Mesh:
	var arrays := mesh.surface_get_arrays(0)
	var day: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var later := PackedFloat32Array()
	later.resize(day.size() * 4)
	for i in day.size():
		# How open this corner is, of its own car alone.
		var open := clampf((day[i].x - 1.004) / 0.25, 0.1, 1.4)
		day[i] = Vector2(1.004 + BELOW[0] * open, 1.0)
		later[i * 4] = 1.004 + BELOW[1] * open
		later[i * 4 + 1] = 1.0
		later[i * 4 + 2] = 1.004 + BELOW[2] * open
		later[i * 4 + 3] = 1.0
	arrays[Mesh.ARRAY_TEX_UV2] = day
	arrays[Mesh.ARRAY_CUSTOM0] = later
	var sheltered := ArrayMesh.new()
	sheltered.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return sheltered
