# SPDX-License-Identifier: GPL-2.0-or-later
class_name Landmarks
extends RefCounted
## The one tall thing a ground can have behind its houses: chimneys, a gas
## holder, a windmill, a crane, a water tower or a clock tower. All were made
## in Blender (blender/landmarks/, the mill in blender/terraces/), 20 to 40 m
## tall. Each takes its brickwork and plaster from the houses of the ground
## and its paint from the ground's paint, and has lamps or lit glass so that
## it is there at night.

const MODELS := "res://art/models/landmarks/landmarks.glb"
## The mill and the shaft of its sails, from its foot (blender/terraces/mill.py),
## and how long they take for a turn.
const MILL := "res://art/models/terraces/mill.glb"
const HUB := Vector3(0.0, 14.45, 4.4)
const SECONDS_A_TURN := 17.0
## How wide each landmark is where it has all the room it wants, in the order
## of GroundData.Landmark.
const WIDTHS: Array[float] = [0.0, 18.0, 18.4, 15.4, 18.0, 11.4, 7.9]
## With less room than this chimneys stand there without their boiler house.
const ROOM_FOR_A_HALL := 15.0
## Where chimneys stand behind the boiler house, and how large each is; then
## without it.
const STACKS: Array[Vector4] = [
	Vector4(-4.6, 0.0, -4.9, 1.06), Vector4(4.9, 0.0, -5.2, 0.76), Vector4(0.3, 0.0, -6.0, 0.9)]
const LONE_STACKS: Array[Vector4] = [Vector4(-2.6, 0.0, 0.6, 1.0), Vector4(2.9, 0.0, -1.2, 0.8)]
## The dials of the clock tower: how high they are and how far out the hands
## hang; how long those are.
const DIAL := Vector3(0.0, 25.2, 3.36)
const HOUR_HAND := 1.0
const MINUTE_HAND := 1.5
const BRICK := Color(0.6, 0.35, 0.27)
const STEEL := Color(0.55, 0.57, 0.56)
const CREAM := Color(0.95, 0.92, 0.85)
## What the clock tower is made of where the houses are not of brick: the
## dressed stone among the materials of the ground (blender/harbour/textures.py).
const STONE_LAYER := 1


## Builds the landmark of `view.place`, if it has one, with its foot at `at`.
## It may be as wide as `room` metres along x and z.
static func build(view: StadiumView, at: Vector3, room := 18.0) -> void:
	var kind := int(view.place.landmark)
	if kind <= GroundData.Landmark.NONE or kind >= WIDTHS.size():
		return
	# With less room than it wants a landmark is as tall, but narrower.
	var squeeze := clampf(room / WIDTHS[kind], 0.3, 1.0)
	var foot := Transform3D(Basis.from_scale(Vector3(squeeze, 1.0, squeeze)), at)
	match kind:
		GroundData.Landmark.CHIMNEYS:
			_raise_chimneys(view, at, room)
		GroundData.Landmark.GAS_HOLDER:
			_raise(view, ["GasHolderWalls", "GasHolder"], foot)
		GroundData.Landmark.WINDMILL:
			_raise_mill(view, at, room)
		GroundData.Landmark.CRANE:
			_raise(view, ["TallCrane"], foot)
		GroundData.Landmark.WATER_TOWER:
			_raise(view, ["WaterTowerWalls", "WaterTower"], foot)
		GroundData.Landmark.CLOCK_TOWER:
			_raise(view, ["ClockTowerWalls", "ClockTower"], foot)
			_hang_hands(view, foot)


## Puts up meshes of the file as they are.
static func _raise(view: StadiumView, parts: Array[String], foot: Transform3D) -> void:
	var meshes := _meshes(view, MODELS)
	for part in parts:
		var node := view.models._show(part, meshes[part],
				_material(view, "ground" if part.ends_with("Walls") else "things"))
		node.transform = foot
		_cast_shadow(view, node, foot.origin)


## Two or three chimneys, each of another size, behind the boiler house they
## belong to, or alone where there is no room for it.
static func _raise_chimneys(view: StadiumView, at: Vector3, room: float) -> void:
	var stacks := STACKS
	var squeeze := minf(room / WIDTHS[GroundData.Landmark.CHIMNEYS], 1.0)
	if room < ROOM_FOR_A_HALL:
		stacks = LONE_STACKS
		squeeze = minf(room / 11.5, 1.0)
	else:
		_raise(view, ["BoilerHouseWalls", "BoilerHouse"],
				Transform3D(Basis.from_scale(Vector3(squeeze, 1.0, squeeze)), at))
	var places: Array[Transform3D] = []
	for stack in stacks:
		places.append(Transform3D(Basis.from_scale(Vector3.ONE * stack.w),
				at + Vector3(stack.x, stack.y, stack.z) * squeeze))
	_draw_copies(view, "ChimneyWalls", places, "ground")


## The mill of the terraces, and the wind that turns its sails.
static func _raise_mill(view: StadiumView, at: Vector3, room: float) -> void:
	var size := clampf(room / WIDTHS[GroundData.Landmark.WINDMILL], 0.6, 1.2)
	var foot := Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	_draw_copies(view, "Mill", [foot], "things", MILL)
	var hub := foot.translated_local(HUB)
	var sails := Sails.new()
	_draw_copies(view, "Sails", [hub], "things", MILL, sails)


## The hands of the clock on all four sides, at a time that is this ground's.
static func _hang_hands(view: StadiumView, foot: Transform3D) -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = view.place.details
	var minutes := chance.randi_range(0, 143) * 5
	var places: Array[Transform3D] = []
	for side in 4:
		var face := foot * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		for hand: Vector2 in [Vector2(minutes / 720.0, HOUR_HAND),
				Vector2(minutes / 60.0, MINUTE_HAND)]:
			var out := DIAL + Vector3(0.0, 0.0, 0.05 if hand.y == MINUTE_HAND else 0.0)
			places.append(face * Transform3D(Basis(Vector3.BACK, -TAU * hand.x)
					* Basis.from_scale(Vector3(1.0, hand.y, 1.0)), out))
	_draw_copies(view, "ClockHand", places, "things")


## Draws a mesh at each of `places` in one go, painted like the ground.
static func _draw_copies(view: StadiumView, part: String, places: Array[Transform3D],
		tiles: String, file := MODELS, node := MultiMeshInstance3D.new()) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = true
	many.mesh = _meshes(view, file)[part]
	many.instance_count = places.size()
	var paint := view.place.accent.srgb_to_linear()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, Color.WHITE)
		many.set_instance_custom_data(i, Color(sqrt(paint.r), sqrt(paint.g), sqrt(paint.b)))
	node.name = part
	node.multimesh = many
	node.material_override = _material(view, tiles, BakedPlace.COPIES_SHADER)
	node.layers = MatchLighting.SURROUNDINGS_LAYER
	_cast_shadow(view, node, places[0].origin)
	view.models.add_child(node)
	view.models._places[node] = places


static func _meshes(view: StadiumView, file: String) -> Dictionary:
	var found := {}
	for part: Array in view.models._meshes(file):
		found[part[0]] = part[1]
	return found


## A material with the paints of a landmark, which are not those of the place:
## the accent, brick, stone and the bell of a gas holder.
static func _material(view: StadiumView, tiles: String,
		shader := BakedPlace.BAKED_SHADER) -> ShaderMaterial:
	var material := view.models._material(shader, tiles)
	var accent := view.place.accent
	var front := _front(view)
	material.set_shader_parameter("paints", PackedColorArray([accent, front,
			front.lightened(0.2), accent.lerp(STEEL, 0.55).lightened(0.12), Color.WHITE,
			Color.WHITE]))
	if view.place.landmark == GroundData.Landmark.CLOCK_TOWER and tiles == "ground" \
			and view.place.houses != GroundData.Houses.BRICK:
		material.set_shader_parameter("wall_material", STONE_LAYER)
	return material


## The colour of a landmark's walls: that of the ground's houses. Those of
## brick stay brick where the houses are plastered, with a little of their
## colour; the clock tower is of stone there and, like the mill, a little paler
## than they are.
static func _front(view: StadiumView) -> Color:
	var colours := view.plaster()
	var colour: Color = colours[view.place.details % colours.size()]
	if view.place.houses == GroundData.Houses.BRICK:
		return colour
	match view.place.landmark:
		GroundData.Landmark.CLOCK_TOWER:
			return colour.lerp(CREAM, 0.8)
		GroundData.Landmark.WINDMILL:
			return colour.lerp(CREAM, 0.45)
	return BRICK.lerp(colour, 0.35)


## The sun stands behind the camera and to its left: only what is on that side
## and no further back than the pitch would throw its shadow on it.
static func _cast_shadow(view: StadiumView, node: GeometryInstance3D, at: Vector3) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if at.z < -view.cage.y - 2.0 or at.x > 0.0:
		view.models._shading.append(node)


## The sails of a mill, which the wind turns.
class Sails:
	extends MultiMeshInstance3D

	func _process(delta: float) -> void:
		var at := multimesh.get_instance_transform(0)
		at.basis *= Basis(Vector3.BACK, -delta * TAU / SECONDS_A_TURN)
		multimesh.set_instance_transform(0, at)
