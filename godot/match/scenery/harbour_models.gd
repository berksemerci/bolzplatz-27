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
const QUAY_SHADER := "res://match/shaders/quay.gdshader"
const WATER_SHADER := "res://match/shaders/water.gdshader"
const SKY_SHADER := "res://match/shaders/mirrored_sky.gdshader"
## The height of the water, as in blender/harbour/plan.py.
const WATER := -0.95
const FAR_EDGE := -80.0
const EDGE := -21.14
## The meshes that stand in the water and are seen in it.
const REFLECTED: PackedStringArray = ["Boats", "Shore", "ShoreWalls"]

var _materials: Array[ShaderMaterial] = []
var _paints := PackedColorArray()


func build(view: StadiumView) -> void:
	name = "Models"
	var accent := view.place.accent
	_paints = PackedColorArray([accent, Color(0.6, 0.35, 0.28), Color(0.56, 0.36, 0.3),
			Color(0.25, 0.38, 0.5), Color(0.82, 0.8, 0.74), Color(0.32, 0.46, 0.4)])
	var things := _material(BAKED_SHADER, "things")
	var ground := _material(QUAY_SHADER, "ground")
	var walls := _material(BAKED_SHADER, "ground")
	var scene := (load(FOLDER + "harbour.glb") as PackedScene).instantiate()
	for child in scene.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		var material := things
		if part.name == "Paving":
			material = ground
		elif String(part.name).ends_with("Walls"):
			material = walls
		var node := _show(part.name, part.mesh, material)
		if REFLECTED.has(String(part.name)):
			var below := _show(String(part.name) + "Mirrored", part.mesh, material)
			below.transform = Transform3D(Basis.from_scale(Vector3(1.0, -1.0, 1.0)),
					Vector3(0.0, 2.0 * WATER, 0.0))
		node.owner = null
	scene.free()
	_build_water()


## The surface of the basin and the sky it shows.
func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(620.0, EDGE - FAR_EDGE + 0.4)
	var water := ShaderMaterial.new()
	water.shader = load(WATER_SHADER)
	if ResourceLoader.exists(FOLDER + "waves.webp"):
		water.set_shader_parameter("waves", load(FOLDER + "waves.webp"))
	if ResourceLoader.exists(FOLDER + "shore.webp"):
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
	above.set_shader_parameter("sky", _sky("day"))
	_materials.append(above)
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


## As StadiumView.set_lights.
func set_lights(lamps: float, flood: float) -> void:
	for material in _materials:
		material.set_shader_parameter("lamps", lamps)
		material.set_shader_parameter("flood", flood)
		material.set_shader_parameter("night_light", Color(0.05, 0.075, 0.14) \
				* smoothstep(0.6, 1.0, lamps))


func _material(shader: String, tiles: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(shader)
	material.set_shader_parameter("colour_tiles", load(FOLDER + tiles + "_colour.webp"))
	material.set_shader_parameter("surface_tiles", load(FOLDER + tiles + "_surface.webp"))
	material.set_shader_parameter("light_map", load(FOLDER + "light_day.webp"))
	material.set_shader_parameter("sky", _sky("day"))
	material.set_shader_parameter("paints", _paints)
	if shader == QUAY_SHADER and ResourceLoader.exists(FOLDER + "wear.webp"):
		material.set_shader_parameter("wear", load(FOLDER + "wear.webp"))
	_materials.append(material)
	return material


func _sky(time: String) -> Texture2D:
	return load(SKIES + time + ".webp") if ResourceLoader.exists(SKIES + time + ".webp") else null


func _show(part: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.layers = MatchLighting.SURROUNDINGS_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
