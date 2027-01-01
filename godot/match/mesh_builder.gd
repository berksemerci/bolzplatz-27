# SPDX-License-Identifier: GPL-2.0-or-later
class_name MeshBuilder
extends RefCounted
## Collects coloured shapes and turns them into one mesh, so that all of them
## are a single draw call. The colour of a shape is stored in its vertices;
## materials that use the vertex colour as albedo show it. Front faces are the
## ones seen from outside a shape.

## Places the shapes that follow.
var transform := Transform3D.IDENTITY
## Written to the alpha of every vertex colour: a free value for shaders.
var mark := 1.0

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


func is_empty() -> bool:
	return _indices.is_empty()


## Corners in counter-clockwise order as seen from the front.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color,
		uv_a := Vector2.ZERO, uv_b := Vector2.ZERO, uv_c := Vector2.ZERO,
		uv_d := Vector2.ZERO) -> void:
	var normal := (b - a).cross(d - a).normalized()
	var first := _vertices.size()
	_add(a, normal, colour, uv_a)
	_add(b, normal, colour, uv_b)
	_add(c, normal, colour, uv_c)
	_add(d, normal, colour, uv_d)
	_triangle(first, first + 2, first + 1)
	_triangle(first, first + 3, first + 2)


## Corners in counter-clockwise order as seen from the front.
func triangle(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var first := _vertices.size()
	_add(a, normal, colour, Vector2.ZERO)
	_add(b, normal, colour, Vector2.ZERO)
	_add(c, normal, colour, Vector2.ZERO)
	_triangle(first, first + 2, first + 1)


## A box with flat faces. `top` gives the upper face its own colour.
func box(centre: Vector3, size: Vector3, colour: Color, top := Color(0, 0, 0, 0)) -> void:
	var h := size * 0.5
	var x := Vector3(h.x, 0.0, 0.0)
	var y := Vector3(0.0, h.y, 0.0)
	var z := Vector3(0.0, 0.0, h.z)
	quad(centre - x - y + z, centre + x - y + z, centre + x + y + z, centre - x + y + z, colour)
	quad(centre + x - y - z, centre - x - y - z, centre - x + y - z, centre + x + y - z, colour)
	quad(centre + x - y + z, centre + x - y - z, centre + x + y - z, centre + x + y + z, colour)
	quad(centre - x - y - z, centre - x - y + z, centre - x + y + z, centre - x + y - z, colour)
	quad(centre - x + y + z, centre + x + y + z, centre + x + y - z, centre - x + y - z,
			top if top.a > 0.0 else colour)
	quad(centre - x - y - z, centre + x - y - z, centre + x - y + z, centre - x - y + z, colour)


## A round bar from `from` to `to`, wherever they are, closed at both ends.
## Towards `to` it grows as thin or thick as `end_radius`.
func bar(from: Vector3, to: Vector3, radius: float, colour: Color, sides := 8,
		end_radius := -1.0) -> void:
	var length := from.distance_to(to)
	if length < 1e-5:
		return
	var last := radius if end_radius < 0.0 else end_radius
	var along := (to - from) / length
	var across := along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.FORWARD) \
			.normalized()
	var beside := across.cross(along)
	var first := _vertices.size()
	for i in sides + 1:
		var way := across * cos(TAU * i / sides) + beside * sin(TAU * i / sides)
		var normal := (way * length + along * (radius - last)).normalized()
		_add(from + way * radius, normal, colour, Vector2.ZERO)
		_add(to + way * last, normal, colour, Vector2.ZERO)
		_add(from + way * radius, -along, colour, Vector2.ZERO)
		_add(to + way * last, along, colour, Vector2.ZERO)
	for i in sides:
		var a := first + i * 4
		_triangle(a, a + 4, a + 5)
		_triangle(a, a + 5, a + 1)
		_triangle(first + 2, a + 6, a + 2)
		_triangle(first + 3, a + 3, a + 7)


## Builds the mesh. Returns an empty mesh if nothing was added.
func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if _indices.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add(point: Vector3, normal: Vector3, colour: Color, uv: Vector2) -> void:
	_vertices.append(transform * point)
	_normals.append((transform.basis * normal).normalized())
	_colours.append(Color(colour.r, colour.g, colour.b, mark))
	_uvs.append(uv)


func _triangle(a: int, b: int, c: int) -> void:
	_indices.append(a)
	_indices.append(b)
	_indices.append(c)
