# SPDX-License-Identifier: GPL-2.0-or-later
class_name WeatherView
extends Node3D
## The weather of a match as it is seen: rain or snow that falls around the
## camera, drops that splash on the pitch, and the word to every shader of the
## game that the world is wet or lies under snow (match/shaders/
## weather.gdshaderinc). Sky and light are the work of MatchLighting.
##
## The word is said to all shaders at once. So it is taken back as soon as the
## match leaves: the menus, and the grounds that are looked at there, always
## have fine weather.

const RAIN_SHADER := preload("res://match/shaders/rain.gdshader")
const SNOW_SHADER := preload("res://match/shaders/snowfall.gdshader")
const SPLASH_SHADER := preload("res://match/shaders/splashes.gdshader")

## What falls, near the camera and further away: how many, the box they fill,
## and how a drop or a flake looks there.
const RAIN: Array[Dictionary] = [
	{"count": 2200, "room": Vector3(16.0, 12.0, 16.0), "long": 0.3, "wide": 0.0032,
			"strength": 0.34, "nearest": 1.4},
	{"count": 6500, "room": Vector3(56.0, 20.0, 44.0), "long": 0.62, "wide": 0.0085,
			"strength": 0.3, "nearest": 9.0}]
const SNOW: Array[Dictionary] = [
	{"count": 1700, "room": Vector3(16.0, 11.0, 16.0), "wide": 0.024, "strength": 0.95,
			"nearest": 1.8},
	{"count": 12000, "room": Vector3(56.0, 20.0, 46.0), "wide": 0.05, "strength": 0.95,
			"nearest": 7.0}]
const SPLASHES := 3200
## How much is seen of a drop that strikes stone, bare earth and grass.
const ON_STONE := 0.4
const ON_EARTH := 0.26
const ON_GRASS := 0.13
## An old computer has enough to do with the players.
const COMPATIBILITY_SHARE := 0.4
## The most places that a roof keeps dry, as the shaders count them.
const MOST_DRY := 6
## How far behind the cage the roof of a stand begins, and how high the way in
## for the teams is.
const ROOF_FRONT := 3.3
const TUNNEL_HEIGHT := 3.6

## The view that has told the shaders last, and what they have been told.
static var _teller: WeatherView
static var told := {"wetness": 0.0, "snow": 0.0, "cloud_light": 1.0}

var weather := Weather.Kind.CLEAR


func _exit_tree() -> void:
	# The next match may have begun already.
	if _teller == self:
		clear_up()


## Lets it rain or snow, or stop, over this ground. `cloud_light` is what
## MatchLighting says of its sky, `shelter` what the surroundings keep dry.
func show_weather(wanted: Weather.Kind, ground: GroundData, cloud_light: float,
		shelter := AABB()) -> void:
	if wanted != weather or get_child_count() == 0:
		weather = wanted
		_build(ground, dry_places(ground, shelter))
	_teller = self
	_tell(1.0 if weather == Weather.Kind.RAIN else 0.0,
			1.0 if weather == Weather.Kind.SNOW else 0.0,
			cloud_light if weather != Weather.Kind.CLEAR else 1.0)


## Fine weather for every shader.
static func clear_up() -> void:
	_teller = null
	_tell(0.0, 0.0, 1.0)


static func _tell(wetness: float, snow: float, cloud_light: float) -> void:
	told = {"wetness": wetness, "snow": snow, "cloud_light": cloud_light}
	for key: String in told:
		RenderingServer.global_shader_parameter_set(key, told[key])


func _build(ground: GroundData, dry: Array[AABB]) -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	if weather == Weather.Kind.CLEAR:
		return
	var rains := weather == Weather.Kind.RAIN
	for layer: Dictionary in RAIN if rains else SNOW:
		var material := ShaderMaterial.new()
		material.shader = RAIN_SHADER if rains else SNOW_SHADER
		for key: String in layer:
			if key != "count":
				material.set_shader_parameter(key, layer[key])
		_keep_dry(material, dry)
		_show(_sheets(layer["count"], -1.0), material)
	if rains:
		var material := ShaderMaterial.new()
		material.shader = SPLASH_SHADER
		material.set_shader_parameter("strength", _splash(ground))
		_show(_sheets(SPLASHES, 0.0), material)


func _show(mesh: Mesh, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.layers = MatchLighting.PITCH_LAYER | MatchLighting.SURROUNDINGS_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader puts them around the camera, wherever that is.
	node.custom_aabb = AABB(Vector3(-400.0, -100.0, -400.0), Vector3(800.0, 300.0, 800.0))
	add_child(node)


static func _splash(ground: GroundData) -> float:
	if ground == null:
		return ON_GRASS
	if ground.is_earth():
		return ON_EARTH
	return ON_GRASS if ground.surface in [GroundData.PitchSurface.TURF,
			GroundData.PitchSurface.MEADOW] else ON_STONE


## Many small sheets, each at a place of its own between 0 and 1. The lower
## edge of a sheet is at `below`, its upper one at 1.
static func _sheets(count: int, below: float) -> ArrayMesh:
	if MatchLighting.in_compatibility_renderer():
		count = int(count * COMPATIBILITY_SHARE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	var places := PackedVector3Array()
	var corners := PackedVector2Array()
	var chances := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in count:
		var place := Vector3(rng.randf(), rng.randf(), rng.randf())
		var own := Vector2(rng.randf(), rng.randf())
		for corner: Vector2 in [Vector2(-1.0, below), Vector2(1.0, below), Vector2(1.0, 1.0),
				Vector2(-1.0, 1.0)]:
			places.append(place)
			corners.append(corner)
			chances.append(own)
		for k: int in [0, 1, 2, 0, 2, 3]:
			indices.append(i * 4 + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_TEX_UV] = corners
	arrays[Mesh.ARRAY_TEX_UV2] = chances
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Nothing falls through the roofs of the stands, nor into the way in.
static func _keep_dry(material: ShaderMaterial, boxes: Array[AABB]) -> void:
	var places: Array[Vector4] = []
	var heights := PackedFloat32Array()
	for i in MOST_DRY:
		var box := boxes[i] if i < boxes.size() else AABB()
		places.append(Vector4(box.position.x, box.position.z, box.end.x, box.end.z))
		heights.append(box.end.y if i < boxes.size() else -1000.0)
	material.set_shader_parameter("dry", places)
	material.set_shader_parameter("dry_up_to", heights)


## What the roofs of this ground cover, as boxes, and the shelter around it.
static func dry_places(ground: GroundData, shelter := AABB()) -> Array[AABB]:
	var found: Array[AABB] = []
	if shelter.has_volume():
		found.append(shelter)
	if ground == null or not Seating.is_open(ground):
		return found
	for side: Seating.Stand in Seating.Stand.values():
		if Seating.tiers(ground, side) < Seating.TIERS:
			continue
		# The roof of a corner goes on as far as that of the next side.
		var ends: Array[float] = []
		for corner: int in [(side + 3) % 4, side]:
			var reached := Seating.corner_tiers(ground, corner as Seating.Quarter)
			ends.append(Seating.half_side(side) + Seating.STAND_DEPTH
					if reached == Seating.TIERS else Seating.half_stand(side))
		var box := AABB(Seating.point(side, -ends[0], 0.0, ROOF_FRONT), Vector3.ZERO)
		found.append(box.expand(Seating.point(side, ends[1], Seating.ROOF, Seating.STAND_DEPTH)))
	if Seating.corner_tiers(ground, Seating.TUNNEL) > 0:
		var half := Seating.TUNNEL_WIDTH * 0.5
		var middle := MatchEntrance.GATE.x
		found.append(AABB(Vector3(middle - half, 0.0, MatchEntrance.GATE.z - Seating.TUNNEL_DEPTH),
				Vector3(half * 2.0, TUNNEL_HEIGHT, Seating.TUNNEL_DEPTH)))
	return found
