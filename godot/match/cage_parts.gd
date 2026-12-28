# SPDX-License-Identifier: GPL-2.0-or-later
class_name CageParts
extends RefCounted
## The parts of the cage and of the goals that were modelled in Blender
## (cage.py, bins.py, frames.py and boards.py in blender/pitch), painted in the
## colours of a ground and put together into one mesh. Its surfaces are what
## the parts are made of.
##
## The models carry codes instead of colours: red for the paint of the fence,
## green for that of the boards, blue for the second paint of the place,
## white for that of the goals and black for what is not painted. Timber may
## also have a colour of its own, that of a paint older than the ground.

const MODELS: Array[PackedScene] = [
	preload("res://art/models/pitch/cage.glb"),
	preload("res://art/models/pitch/bins.glb"),
	preload("res://art/models/pitch/frames.glb"),
	preload("res://art/models/pitch/boards.glb"),
	preload("res://art/models/pitch/nets.glb"),
]
const PAINTED_SHADER := preload("res://match/shaders/painted.gdshader")
const TIMBER_SHADER := preload("res://match/shaders/timber.gdshader")

const STEEL := "steel"
const PLANKS := "planks"
const CONCRETE := "concrete"
## Steel eaten by rust, steel dipped in zinc, and timber of any age.
const RUST := "rust"
const GALVANISED := "zinc"
const TIMBER := "timber"
## How many cuts of a part there are, see `add`.
const CUTS := 5
## The colours of what is not painted.
const ZINC := Color(0.62, 0.63, 0.63)
const STONE := Color(0.66, 0.64, 0.6)
const FRESH_ZINC := Color(0.6, 0.63, 0.66)
const OLD_RUST := Color(0.3, 0.16, 0.1)
const YOUNG_RUST := Color(0.74, 0.42, 0.2)

const SURFACES := {
	STEEL: preload("res://art/models/pitch/steel_surface.webp"),
	PLANKS: preload("res://art/models/pitch/planks_surface.webp"),
	CONCRETE: preload("res://art/models/pitch/concrete_surface.webp"),
	RUST: preload("res://art/models/pitch/rust_surface.webp"),
	GALVANISED: preload("res://art/models/pitch/zinc_surface.webp"),
	TIMBER: preload("res://art/models/pitch/timber_surface.webp"),
}
const NORMALS := {
	STEEL: preload("res://art/models/pitch/steel_normal.webp"),
	PLANKS: preload("res://art/models/pitch/planks_normal.webp"),
	CONCRETE: preload("res://art/models/pitch/concrete_normal.webp"),
	RUST: preload("res://art/models/pitch/rust_normal.webp"),
	GALVANISED: preload("res://art/models/pitch/zinc_normal.webp"),
	TIMBER: preload("res://art/models/pitch/timber_normal.webp"),
}
## What shows where the paint is gone: rust, grey wood and stone.
const UNDER := {
	STEEL: Color(0.42, 0.25, 0.16),
	PLANKS: Color(0.56, 0.5, 0.43),
	CONCRETE: STONE,
	RUST: OLD_RUST,
	GALVANISED: FRESH_ZINC,
}

static var _models := {}

## The paints of a ground, for each code.
var _fence: Color
var _board: Color
var _accent: Color
var _goal: Color
var _tools := {}
var _painted := {}


func _init(ground: GroundData) -> void:
	_fence = ground.fence_colour
	_board = ground.board_colour
	_accent = ground.accent
	_goal = ground.goal_colour


## One of the modelled parts as it is, by the name it has in the model.
static func model(part: String) -> Mesh:
	if _models.is_empty():
		for file in MODELS:
			var scene := file.instantiate()
			for node in scene.find_children("*", "MeshInstance3D", true, false):
				_models[str(node.name)] = (node as MeshInstance3D).mesh
			scene.free()
	return _models[part]


## Adds a part at `at`. Parts with another `cut` (0 to `CUTS` - 1) look as if
## they were cut from another place of the same stuff. What is steel in the
## model can be rusty or galvanised instead: `finish`.
func add(part: String, at: Transform3D, cut := 0, finish := STEEL) -> void:
	var key := "%s %d %s" % [part, cut, finish]
	if not _painted.has(key):
		_painted[key] = _paint(model(part), Vector2(0.37, 0.61) * cut, finish)
	var mesh: ArrayMesh = _painted[key]
	for surface in mesh.get_surface_count():
		var stuff := mesh.surface_get_name(surface)
		if not _tools.has(stuff):
			_tools[stuff] = SurfaceTool.new()
		(_tools[stuff] as SurfaceTool).append_from(mesh, surface, at)


## Everything that was added, as one mesh with its materials.
func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for stuff: String in _tools:
		(_tools[stuff] as SurfaceTool).commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count() - 1, stuff)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(stuff))
	return mesh


## The material of steel, planks, concrete or timber. The colour of the paint
## comes from the vertices.
static func material(stuff: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = TIMBER_SHADER if stuff == TIMBER else PAINTED_SHADER
	made.set_shader_parameter("surface", SURFACES[stuff])
	made.set_shader_parameter("normals", NORMALS[stuff])
	if stuff == TIMBER:
		return made
	made.set_shader_parameter("under", UNDER[stuff])
	if stuff == RUST:
		made.set_shader_parameter("two_tones", true)
		made.set_shader_parameter("under_young", YOUNG_RUST)
	elif stuff == GALVANISED:
		made.set_shader_parameter("metal", 0.5)
	return made


## A copy of a part with colours in place of the codes, its place on the
## textures moved by `shift`.
func _paint(part: Mesh, shift: Vector2, finish: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for surface in part.get_surface_count():
		var stuff := part.surface_get_material(surface).resource_name
		if stuff == STEEL:
			stuff = finish
		var arrays := part.surface_get_arrays(surface)
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in colours.size():
			colours[i] = _colour_of(colours[i], stuff)
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_TEX_UV] = Transform2D(0.0, shift) \
				* (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(surface, stuff)
	return mesh


func _colour_of(code: Color, stuff: String) -> Color:
	if stuff == GALVANISED:
		return Color(FRESH_ZINC, code.a)
	if stuff == TIMBER and not _is_code(code):
		return code
	var paint := STONE if stuff == CONCRETE else OLD_RUST if stuff == RUST else ZINC
	if code.r > 0.5:
		paint = _goal if code.g > 0.5 else _fence
	elif code.g > 0.5:
		paint = _board
	elif code.b > 0.5:
		paint = _accent
	return Color(paint, code.a)


## True if the colour is nothing but ones and zeros.
static func _is_code(colour: Color) -> bool:
	for channel: float in [colour.r, colour.g, colour.b]:
		if absf(channel - roundf(channel)) > 0.01:
			return false
	return true
