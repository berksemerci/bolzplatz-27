# SPDX-License-Identifier: GPL-2.0-or-later
class_name FloodlightsView
extends Node3D
## The floodlight masts of an empty lot that is built up: where they stand and
## how high their lamps hang says Seating. The light itself is made by
## MatchLighting; here are the masts and the glow of their lamps.
##
## The masts were modelled in Blender (blender/lights/) and are drawn in the
## stuffs of the stands: all of them are one mesh, and all the glow is another.

const MODELS := preload("res://art/models/lights/masts.glb")
const SHADER := preload("res://match/shaders/floodlights.gdshader")
const HALO_SHADER := preload("res://match/shaders/lamp_halo.gdshader")

enum Kind { TIMBER, STEEL, LATTICE }

## So many steps put up one old pole each; the next one replaces them all.
const POLES := 4
## The colour in which each kind shines: that of the light it throws.
const SHINE: Array[Color] = [
	MatchLighting.SMALL_LAMP, MatchLighting.STRONG_LAMP, MatchLighting.STADIUM_LAMP]
## The glow around every lamp and around all lamps of a mast: how far it
## reaches, in metres, and how strong it is.
const HALOS: Array[Vector2] = [Vector2(1.5, 0.75), Vector2(1.5, 0.6), Vector2(1.3, 0.3)]
const WIDE_HALOS: Array[Vector2] = [Vector2(3.4, 0.22), Vector2(4.2, 0.3), Vector2(5.4, 0.34)]
## How far down the lamps look, in degrees.
const DOWN := 30.0

## The modelled parts by name, and what was put together from them.
static var _parts := {}
static var _composed := {}

## The middle of every lamp that was put up, and where it shines to.
var lamps: Array[Transform3D] = []

var _material := ShaderMaterial.new()
var _veil := ShaderMaterial.new()
var _halo_material := ShaderMaterial.new()
var _masts: MeshInstance3D
var _halos: MeshInstance3D


func _init() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter("look_tiles", StandsView.LOOK_TILES)
	_material.set_shader_parameter("surface_tiles", StandsView.SURFACE_TILES)
	_material.set_shader_parameter("signs", StandsView.SIGNS)
	# They stand outside the corner, where outside is away from both sides.
	_material.set_shader_parameter("round_corners", 1.0)
	_veil.shader = StandsView.VEIL_SHADER
	_halo_material.shader = HALO_SHADER


## Puts up the masts of this ground, in place of those that were there.
func build(ground: GroundData) -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	lamps.clear()
	_masts = null
	_halos = null
	var places := Seating.masts(ground)
	if places.is_empty():
		return
	var kind := kind_of(ground)
	var parts: Array[Array] = []
	var key := "%d" % kind
	for i in places.size():
		var part := part_of(kind, i)
		parts.append([part, places[i]])
		key += " " + part
		if kind == Kind.TIMBER and has_stay(ground, i):
			parts.append(["Stay", places[i]])
			key += " Stay"
		for lamp in lamp_places(kind):
			lamps.append(places[i] * lamp)
	_material.set_shader_parameter("board_paint", ground.board_colour)
	_material.set_shader_parameter("accent_paint", ground.accent)
	_material.set_shader_parameter("shine", SHINE[kind])
	_halo_material.set_shader_parameter("shine", SHINE[kind])
	_masts = MeshInstance3D.new()
	_masts.name = "Masts"
	_masts.mesh = _compose(key, parts)
	for surface in _masts.mesh.get_surface_count():
		var is_veil: bool = _masts.mesh.surface_get_name(surface) == StandsView.VEIL
		_masts.set_surface_override_material(surface, _veil if is_veil else _material)
	add_child(_masts)
	_build_halos(kind, places)
	set_lights(0.0, 0.0)


## As StadiumView.set_lights, but `on` is how brightly the floodlights
## shine, from 0 to 1. A lamp at half its power is still far brighter than
## the evening around it.
func set_lights(lamps_on: float, on: float) -> void:
	_material.set_shader_parameter("lamps", lamps_on)
	_material.set_shader_parameter("shining", sqrt(on))
	_halo_material.set_shader_parameter("shining", sqrt(on))
	if _masts == null:
		return
	# A lamp does not throw the shadow of its own mast on the pitch.
	_masts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on > 0.0 \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_halos.visible = on > 0.0


## What the masts of a ground are.
static func kind_of(ground: GroundData) -> Kind:
	return Kind.TIMBER if ground.lights <= POLES else (ground.lights - POLES) as Kind


## The name of the model for the mast that came at place `i`.
static func part_of(kind: Kind, i: int) -> String:
	return ["Timber%d" % (1 + i % 2), "Steel", "Lattice"][kind]


## True if there is room behind a mast for the wire that holds it.
static func has_stay(ground: GroundData, i: int) -> bool:
	return Seating.corner_tiers(ground, Seating.MASTS[i]) == 0


## Where the lamps of a mast are, seen from its foot, shining along positive z
## (see blender/lights/masts.py).
static func lamp_places(kind: Kind) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	match kind:
		Kind.TIMBER:
			for x: float in [-0.66, 0.66]:
				found.append(_lamp(x, 0.0, 0.3, kind))
		Kind.STEEL:
			for i in 4:
				found.append(_lamp((i - 1.5) * 0.585, -0.03, 0.21, kind))
		Kind.LATTICE:
			for i in 12:
				found.append(_lamp((i % 4 - 1.5) * 0.66, (1 - floori(i / 4.0)) * 0.6, 0.3, kind))
	return found


static func _lamp(x: float, up: float, out: float, kind: Kind) -> Transform3D:
	var height: float = Seating.LAMP_HEIGHTS[POLES + kind]
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(DOWN)), Vector3(x, height + up, out))


## One of the modelled parts, by its name in the model.
static func model(part: String) -> Mesh:
	if _parts.is_empty():
		var scene := MODELS.instantiate()
		for node in scene.find_children("*", "MeshInstance3D", true, false):
			_parts[str(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _parts[part]


## Puts parts (their name and where they go) together into one mesh with a
## surface for what is solid and one for the shade around the feet.
static func _compose(key: String, parts: Array[Array]) -> ArrayMesh:
	if _composed.has(key):
		return _composed[key]
	var tools := {}
	for part in parts:
		var mesh := model(part[0])
		for surface in mesh.get_surface_count():
			var stuff := mesh.surface_get_material(surface).resource_name
			if not tools.has(stuff):
				tools[stuff] = SurfaceTool.new()
			(tools[stuff] as SurfaceTool).append_from(mesh, surface, part[1])
	var made := ArrayMesh.new()
	for stuff: String in tools:
		(tools[stuff] as SurfaceTool).commit(made)
		made.surface_set_name(made.get_surface_count() - 1, stuff)
	_composed[key] = made
	return made


## A sheet for the glow of every lamp and a wide one for each mast. Its shader
## turns them to the camera.
func _build_halos(kind: Kind, places: Array[Transform3D]) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lamp in lamps:
		add_halo(tool, lamp, HALOS[kind])
	for place in places:
		add_halo(tool, place * _lamp(0.0, 0.0, 0.3, kind), WIDE_HALOS[kind])
	_halos = MeshInstance3D.new()
	_halos.name = "Halos"
	_halos.mesh = tool.commit()
	_halos.material_override = _halo_material
	_halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halos.custom_aabb = _halos.mesh.get_aabb().grow(WIDE_HALOS[kind].x + 1.0)
	add_child(_halos)


## A sheet for the glow of one lamp, see lamp_halo.gdshader for `look`.
static func add_halo(tool: SurfaceTool, lamp: Transform3D, look: Vector2) -> void:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1),
			Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		tool.set_normal(lamp.basis.z)
		tool.set_uv(corner)
		tool.set_uv2(look)
		tool.add_vertex(lamp.origin)
