# SPDX-License-Identifier: GPL-2.0-or-later
class_name PitchView
extends Node3D
## Draws the pitch, its lines, the goals and the fence from the dimensions in
## a `Pitch`. Everything is built from primitive meshes and textures made in
## code, so the project needs no art files yet.

const LINE_WIDTH := 0.1
const LINE_HEIGHT := 0.012
const STRIPES := 8
const GRASS_LIGHT := Color(0.25, 0.5, 0.2)
const GRASS_DARK := Color(0.21, 0.44, 0.17)
const RUN_OFF := Color(0.18, 0.36, 0.16)
const GROUND := Color(0.37, 0.35, 0.32)
const LINE := Color(0.93, 0.93, 0.9)
const GOAL_FRAME := Color(0.95, 0.95, 0.95)
const FENCE_FRAME := Color(0.22, 0.25, 0.24)


func build(pitch: Pitch) -> void:
	_build_ground(pitch)
	_build_lines(pitch)
	_build_goal(pitch, -1.0)
	_build_goal(pitch, 1.0)
	_build_fence(pitch)


func _build_ground(pitch: Pitch) -> void:
	var cage_x := pitch.half_length + pitch.run_off
	var cage_z := pitch.half_width + pitch.run_off
	_box(Vector3(0.0, -0.14, 0.0), Vector3(600.0, 0.2, 600.0), _solid(GROUND, 1.0), false)
	_box(Vector3(0.0, -0.07, 0.0), Vector3(cage_x * 2.0, 0.1, cage_z * 2.0),
			_solid(RUN_OFF, 1.0), false)
	var light := _solid(GRASS_LIGHT, 1.0)
	var dark := _solid(GRASS_DARK, 1.0)
	var stripe := pitch.half_length * 2.0 / STRIPES
	for i in STRIPES:
		_box(Vector3(-pitch.half_length + (i + 0.5) * stripe, -0.01, 0.0),
				Vector3(stripe, 0.02, pitch.half_width * 2.0), light if i % 2 == 0 else dark, false)


func _build_lines(pitch: Pitch) -> void:
	var material := _solid(LINE, 0.9)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hl := pitch.half_length
	var hw := pitch.half_width
	var inset := LINE_WIDTH * 0.5
	for s: float in [-1.0, 1.0]:
		_line(Vector3(-hl, 0.0, s * (hw - inset)), Vector3(hl, 0.0, s * (hw - inset)), material)
		_line(Vector3(s * (hl - inset), 0.0, -hw), Vector3(s * (hl - inset), 0.0, hw), material)
		var front := s * (hl - pitch.penalty_area_depth)
		var side := pitch.penalty_area_half_width
		_line(Vector3(front, 0.0, -side), Vector3(front, 0.0, side), material)
		for z: float in [-side, side]:
			_line(Vector3(s * hl, 0.0, z), Vector3(front, 0.0, z), material)
		for z_sign: float in [-1.0, 1.0]:
			# Quarter circle in each corner, opening towards the pitch.
			var start := atan2(-z_sign, 0.0)
			var end := atan2(0.0, -s)
			if absf(end - start) > PI:
				end += TAU if end < start else -TAU
			_arc(Vector3(s * hl, 0.0, z_sign * hw), 0.8, start, end, material)
	_line(Vector3(0.0, 0.0, -hw), Vector3(0.0, 0.0, hw), material)
	_arc(Vector3.ZERO, pitch.centre_circle_radius, 0.0, TAU, material)
	var spot := CylinderMesh.new()
	spot.top_radius = 0.14
	spot.bottom_radius = 0.14
	spot.height = LINE_HEIGHT
	_add(spot, Vector3(0.0, LINE_HEIGHT * 0.5, 0.0), material, false)


func _build_goal(pitch: Pitch, side: float) -> void:
	var frame := _solid(GOAL_FRAME, 0.4)
	var net := _mesh_material(Color(0.96, 0.96, 0.96), 0.12, 16, 2)
	var line := side * pitch.half_length
	var back := side * (pitch.half_length + pitch.goal_depth)
	var radius := pitch.post_radius
	var post_z := pitch.goal_half_width + radius
	var bar_y := pitch.goal_height + radius
	for z_sign: float in [-1.0, 1.0]:
		var z := z_sign * post_z
		_tube(Vector3(line, 0.0, z), Vector3(line, bar_y, z), radius, frame)
		_tube(Vector3(back, 0.0, z), Vector3(back, bar_y, z), radius * 0.6, frame)
		_tube(Vector3(line, bar_y, z), Vector3(back, bar_y, z), radius * 0.6, frame)
		_panel(Vector3(line, 0.0, z), Vector3(back, bar_y, z), net)
	_tube(Vector3(line, bar_y, -post_z), Vector3(line, bar_y, post_z), radius, frame)
	_tube(Vector3(back, bar_y, -post_z), Vector3(back, bar_y, post_z), radius * 0.6, frame)
	_panel(Vector3(back, 0.0, -post_z), Vector3(back, bar_y, post_z), net)
	_panel(Vector3(line, bar_y, -post_z), Vector3(back, bar_y, post_z), net)


func _build_fence(pitch: Pitch) -> void:
	var frame := _solid(FENCE_FRAME, 0.6)
	var wire := _mesh_material(Color(0.62, 0.68, 0.66), 0.2, 16, 2)
	var x := pitch.half_length + pitch.run_off
	var z := pitch.half_width + pitch.run_off
	var top := pitch.fence_height
	var corners: Array[Vector3] = [
		Vector3(-x, 0.0, -z), Vector3(x, 0.0, -z), Vector3(x, 0.0, z), Vector3(-x, 0.0, z)]
	for i in 4:
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		var up := Vector3(0.0, top, 0.0)
		if from.z > 0.0 and to.z > 0.0:
			# The camera looks over the near side: only its foot is drawn.
			_tube(from + Vector3(0.0, 0.05, 0.0), to + Vector3(0.0, 0.05, 0.0), 0.05, frame)
			continue
		_panel(from, to + up, wire)
		_tube(from + up, to + up, 0.04, frame)
		var posts := maxi(1, roundi(from.distance_to(to) / 4.0))
		for j in posts:
			var foot := from.lerp(to, float(j) / posts)
			_tube(foot, foot + up, 0.05, frame)


# --- building blocks ---------------------------------------------------------

func _solid(colour: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = roughness
	return material


## Material that looks like netting or wire mesh: a grid of thin lines with
## `cell` metres between them.
func _mesh_material(colour: Color, cell: float, pixels: int, line_pixels: int) -> StandardMaterial3D:
	var image := Image.create_empty(pixels, pixels, false, Image.FORMAT_RGBA8)
	image.fill(Color(colour.r, colour.g, colour.b, 0.0))
	for i in pixels:
		for l in line_pixels:
			image.set_pixel(i, l, colour)
			image.set_pixel(l, i, colour)
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / cell
	return material


func _add(mesh: Mesh, at: Vector3, material: Material, shadows: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _box(centre: Vector3, size: Vector3, material: Material, shadows: bool) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(mesh, centre, material, shadows)


## Flat line on the grass from `from` to `to`, along x or along z.
func _line(from: Vector3, to: Vector3, material: Material) -> void:
	var size := (to - from).abs() + Vector3(LINE_WIDTH, LINE_HEIGHT, LINE_WIDTH)
	_box((from + to) * 0.5 + Vector3(0.0, LINE_HEIGHT * 0.5, 0.0), size, material, false)


## Thin see-through wall between two opposite corners.
func _panel(corner_1: Vector3, corner_2: Vector3, material: Material) -> void:
	var size := (corner_2 - corner_1).abs().max(Vector3(0.01, 0.01, 0.01))
	_box((corner_1 + corner_2) * 0.5, size, material, false)


func _tube(from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 10
	var node := _add(mesh, (from + to) * 0.5, material, true)
	var direction := (to - from).normalized()
	if absf(direction.y) < 0.999:
		node.basis = Basis(Quaternion(Vector3.UP, direction))


## Part of a circle drawn as a line on the grass.
func _arc(centre: Vector3, radius: float, from: float, to: float, material: Material) -> void:
	# Always counted the same way round, so that the lit side faces up.
	if to < from:
		var swap := from
		from = to
		to = swap
	var steps := maxi(6, ceili((to - from) / TAU * 72.0))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in steps + 1:
		var angle := lerpf(from, to, float(i) / steps)
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		for r: float in [radius - LINE_WIDTH, radius]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(centre + direction * r + Vector3(0.0, LINE_HEIGHT, 0.0))
	_add(tool.commit(), Vector3.ZERO, material, false)
