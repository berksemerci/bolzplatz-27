# SPDX-License-Identifier: GPL-2.0-or-later
class_name StadiumView
extends Node3D
## What stands around the cage of a ground. Each kind of surroundings was made
## in Blender and is put up by a BakedPlace; its GroundScenery (see
## match/scenery/) says which, and what lies under the cage. This class adds the
## masts of the cage and the piece of ground below it, hands the weather and the
## lights on, and knows the colours of fronts and crowns that go with a ground.

const GROUND_SHADER := preload("res://match/shaders/ground.gdshader")
const MAST_SHADER := preload("res://match/shaders/scenery.gdshader")

const MAST_HEIGHT := 7.2
## The mark in the alpha of a vertex colour that stands for the glass of a lamp.
const LAMP_GLASS := 0.0

## The colours of house fronts, for each GroundData.Houses.
const PLASTER: Array[Array] = [
	[Color(0.93, 0.87, 0.75), Color(0.91, 0.78, 0.66), Color(0.78, 0.83, 0.76),
			Color(0.76, 0.81, 0.86), Color(0.86, 0.83, 0.79), Color(0.88, 0.72, 0.6),
			Color(0.9, 0.9, 0.86), Color(0.82, 0.76, 0.68)],
	[Color(0.62, 0.33, 0.26), Color(0.55, 0.3, 0.24), Color(0.68, 0.4, 0.3),
			Color(0.5, 0.28, 0.22), Color(0.72, 0.5, 0.38), Color(0.6, 0.38, 0.3),
			Color(0.58, 0.34, 0.3), Color(0.66, 0.44, 0.34)],
	[Color(0.72, 0.72, 0.7), Color(0.64, 0.65, 0.66), Color(0.78, 0.77, 0.74),
			Color(0.6, 0.62, 0.63), Color(0.7, 0.68, 0.66), Color(0.82, 0.82, 0.8),
			Color(0.66, 0.68, 0.7), Color(0.74, 0.73, 0.72)],
	[Color(0.93, 0.8, 0.52), Color(0.9, 0.68, 0.45), Color(0.86, 0.58, 0.4),
			Color(0.95, 0.87, 0.66), Color(0.82, 0.6, 0.42), Color(0.92, 0.74, 0.5),
			Color(0.88, 0.64, 0.5), Color(0.96, 0.84, 0.6)],
	[Color(0.9, 0.45, 0.4), Color(0.4, 0.62, 0.8), Color(0.95, 0.8, 0.35),
			Color(0.5, 0.75, 0.55), Color(0.85, 0.55, 0.75), Color(0.95, 0.62, 0.35),
			Color(0.45, 0.7, 0.72), Color(0.7, 0.6, 0.85)],
	[Color(0.95, 0.94, 0.9), Color(0.92, 0.9, 0.84), Color(0.9, 0.92, 0.92),
			Color(0.96, 0.93, 0.86), Color(0.88, 0.88, 0.86), Color(0.94, 0.92, 0.9),
			Color(0.9, 0.88, 0.82), Color(0.97, 0.96, 0.93)],
]
const CAR_PAINT: Array[Color] = [
	Color(0.88, 0.88, 0.86), Color(0.58, 0.62, 0.66), Color(0.56, 0.64, 0.54),
	Color(0.8, 0.72, 0.56), Color(0.3, 0.33, 0.38), Color(0.72, 0.42, 0.32)]
## The colours of tree crowns, for each GroundData.Trees.
const LEAVES: Array[Array] = [
	[Color(0.28, 0.46, 0.25), Color(0.33, 0.52, 0.26), Color(0.24, 0.41, 0.27),
			Color(0.38, 0.54, 0.27)],
	[Color(0.8, 0.5, 0.18), Color(0.72, 0.32, 0.16), Color(0.85, 0.66, 0.22),
			Color(0.6, 0.47, 0.2)],
	[Color(0.95, 0.72, 0.8), Color(0.97, 0.86, 0.88), Color(0.9, 0.62, 0.74),
			Color(0.98, 0.93, 0.92)],
	[Color(0.16, 0.33, 0.24), Color(0.2, 0.38, 0.26), Color(0.14, 0.3, 0.22),
			Color(0.22, 0.4, 0.28)],
]
const STONE := Color(0.62, 0.6, 0.57)
const METAL := Color(0.22, 0.25, 0.27)
const PAVING := Color(0.7, 0.68, 0.64)

## The parts, for whoever wants to look at them or hide one.
var ground: MeshInstance3D
## The masts at the corners of the cage and the glow of their lamps, or null.
var masts: MeshInstance3D
var halos: MeshInstance3D
## What was made in Blender.
var models: BakedPlace

## The ground whose surroundings are built.
var place: GroundData
## What a bridge or a roof of the surroundings keeps dry.
var shelter := AABB()
## Where every choice that is left to chance comes from. It starts from the
## ground's `details`, so a ground looks the same every time.
var rng := RandomNumberGenerator.new()
## Half size of the cage with its fence.
var cage := Vector2.ZERO
## How far below the cage the land around it lies: 0 for a cage on the ground,
## some forty metres for one on a roof.
var ground_drop := 0.0
## The piece of ground that is drawn here, only what lies under the cage, and
## its colour. The models bring the rest.
var painted_ground := Rect2()
var ground_colour := PAVING

var _materials: Array[ShaderMaterial] = []
var _halo_material := ShaderMaterial.new()


## Builds the surroundings of a ground, or of the usual one if none is
## given. Building again replaces what was there.
func build(pitch: Pitch, ground_data: GroundData = null) -> void:
	_clear()
	place = ground_data if ground_data != null else GroundData.new()
	rng.seed = place.details
	cage = Vector2(pitch.half_length + pitch.run_off + Pitch.FENCE_THICKNESS,
			pitch.half_width + pitch.run_off + Pitch.FENCE_THICKNESS)
	if place.masts:
		_build_masts()
	scenery_for(place.setting).build(self)
	_build_ground()
	clear_away(place)
	set_lights(0.0, 0.0)


## The scenery that lays out surroundings of this kind (a
## GroundData.Setting).
static func scenery_for(setting: int) -> GroundScenery:
	match setting:
		GroundData.Setting.TERRACES:
			return TerracesScenery.new()
		GroundData.Setting.PARK:
			return ParkScenery.new()
		GroundData.Setting.HARBOUR:
			return HarbourScenery.new()
		GroundData.Setting.CANAL:
			return CanalScenery.new()
		GroundData.Setting.YARD:
			return YardScenery.new()
		GroundData.Setting.DEPOT:
			return DepotScenery.new()
		GroundData.Setting.SCHOOL:
			return SchoolScenery.new()
		GroundData.Setting.GARDENS:
			return GardensScenery.new()
		GroundData.Setting.UNDERPASS:
			return UnderpassScenery.new()
		GroundData.Setting.ROOFTOP:
			return RooftopScenery.new()
		GroundData.Setting.MARKET:
			return MarketScenery.new()
		GroundData.Setting.LOT:
			return LotScenery.new()
	return FlatsScenery.new()


## What falls on the surroundings, for those that have to know before the
## lights are set.
func set_weather(weather: Weather.Kind) -> void:
	for material in _materials:
		material.set_shader_parameter("shelter",
				Vector3(shelter.position.z, shelter.end.z, shelter.end.y))
	if models != null:
		models.set_weather(weather)


## `lamps` is how brightly street lamps and windows shine, `flood` how much
## light spills out of the cage; both run from 0 to 1.
func set_lights(lamps: float, flood: float) -> void:
	for material in _materials:
		material.set_shader_parameter("lamps", lamps)
		material.set_shader_parameter("flood", flood)
	if halos != null:
		# The masts are switched on with the lamps of the street.
		_halo_material.set_shader_parameter("shining", lamps)
		halos.visible = lamps > 0.3
	if models != null:
		models.set_lights(lamps, flood)


## Takes away what lies about and what grows where something has been built
## at this ground, or brings it back.
func clear_away(built: GroundData) -> void:
	if models is LotModels:
		(models as LotModels).clear_away(Seating.is_built_up(built))
		(models as LotModels).lay_floors(Seating.floors(built))


## True if nothing of the surroundings stands at this point of the ground,
## `margin` metres around it.
func is_clear(point: Vector3, margin: float) -> bool:
	if masts != null:
		for vertex: Vector3 in masts.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(vertex.x - point.x) < margin and absf(vertex.z - point.z) < margin \
					and vertex.y > 0.05:
				return false
	return models == null or models.is_clear(point, margin)


# --- for the sceneries ------------------------------------------------------------

## Some of `sites`, in their order: all of them for an `amount` of 1, about
## half for 0.5, none for 0, thinned out evenly and the same way every time.
func some(amount: float, sites: Array) -> Array:
	var chosen := []
	for i in sites.size():
		if fposmod(i * 0.618034 + 0.31, 1.0) < amount:
			chosen.append(sites[i])
	return chosen


## The colours of house fronts at this ground.
func plaster() -> Array:
	return PLASTER[clampi(place.houses, 0, PLASTER.size() - 1)]


## The colours of tree crowns at this ground.
func foliage() -> Array:
	return LEAVES[clampi(place.tree_kind, 0, LEAVES.size() - 1)]


## A mast with three floodlights at every corner of the cage.
func _build_masts() -> void:
	var builder := MeshBuilder.new()
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x_sign: float in [-1.0, 1.0]:
		for z_sign: float in [-1.0, 1.0]:
			var foot := Vector3(x_sign * (cage.x + 0.7), 0.0, z_sign * (cage.y + 0.7))
			var top := foot + Vector3.UP * MAST_HEIGHT
			builder.box(foot + Vector3.UP * 0.2, Vector3(0.5, 0.4, 0.5), STONE)
			builder.bar(foot, top, 0.11, METAL, 8, 0.07)
			# The lights look at the middle of the pitch.
			var aim := Vector3(-foot.x, -MAST_HEIGHT, -foot.z).normalized()
			var across := aim.cross(Vector3.UP).normalized()
			builder.bar(top - across * 0.9, top + across * 0.9, 0.05, METAL, 6)
			var facing := Basis(across, across.cross(aim), aim)
			FloodlightsView.add_halo(glow, Transform3D(facing, top + aim * 0.3), Vector2(5.0, 0.3))
			for i in [-1, 0, 1]:
				var saved := builder.transform
				builder.transform = Transform3D(Basis(across, across.cross(aim), -aim),
						top + across * (i * 0.65) + aim * 0.12 + Vector3.UP * 0.05)
				builder.box(Vector3.ZERO, Vector3(0.5, 0.34, 0.2), METAL)
				builder.mark = LAMP_GLASS
				FloodlightsView.add_halo(glow, Transform3D(facing,
						builder.transform.origin + aim * 0.15), Vector2(1.3, 0.55))
				builder.quad(Vector3(-0.21, -0.13, -0.105), Vector3(-0.21, 0.13, -0.105),
						Vector3(0.21, 0.13, -0.105), Vector3(0.21, -0.13, -0.105), Color.WHITE)
				builder.mark = 1.0
				builder.transform = saved
	masts = _show("Masts", builder.commit(), _material(MAST_SHADER), true)
	_halo_material.shader = FloodlightsView.HALO_SHADER
	_halo_material.set_shader_parameter("shine", MatchLighting.CAGE_LAMP)
	halos = MeshInstance3D.new()
	halos.name = "MastHalos"
	halos.mesh = glow.commit()
	halos.material_override = _halo_material
	halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halos.custom_aabb = halos.mesh.get_aabb().grow(6.0)
	add_child(halos)


## Puts up what was made in Blender for this place.
func add_models(made: BakedPlace) -> void:
	models = made
	add_child(models)
	models.build(self)


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = painted_ground.size
	var material := _material(GROUND_SHADER)
	material.set_shader_parameter("colour", ground_colour)
	material.set_shader_parameter("noise", PitchView.noise_texture(64, 9))
	ground = _show("Ground", plane, material, false)
	var middle := painted_ground.get_center()
	ground.position = Vector3(middle.x, -0.02, middle.y)


func _clear() -> void:
	masts = null
	halos = null
	for part in get_children():
		remove_child(part)
		part.free()
	models = null
	_materials.clear()
	shelter = AABB()
	ground_drop = 0.0
	painted_ground = Rect2()
	ground_colour = PAVING


func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("flood_reach", cage * 1.75)
	_materials.append(material)
	return material


func _show(part: String, mesh: Mesh, material: Material, shadows: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.layers = MatchLighting.SURROUNDINGS_LAYER
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
