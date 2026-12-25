# SPDX-License-Identifier: GPL-2.0-or-later
class_name MeshBuilder
extends RefCounted
## Collects coloured shapes and turns them into one mesh, so that a whole
## figure, goal or street is a single draw call. The colour of a shape is
## stored in its vertices; materials that use the vertex colour as albedo
## show it. Front faces are the ones seen from outside a shape.
##
## Set `transform` to place the shapes that follow, and `bone` to hang them
## on a bone of a skeleton.

## One cross-section of a `loft`: an ellipse in the local xz plane.
class Ring:
	extends RefCounted
	var height := 0.0
	var radius_x := 0.0
	var radius_z := 0.0
	var offset := Vector2.ZERO
	## Colour of the band from this ring up to the next one.
	var colour := Color.WHITE
	## Bones of a skinned mesh: `blend` is the share of `bone_b`.
	var bone_a := -1
	var bone_b := -1
	var blend := 0.0

	func _init(y: float, rx: float, rz: float, band_colour: Color,
			centre := Vector2.ZERO) -> void:
		height = y
		radius_x = rx
		radius_z = rz
		colour = band_colour
		offset = centre

	## Lets the ring follow two bones; `share` is how much it follows `second`.
	func between(first: int, second: int, share: float) -> Ring:
		bone_a = first
		bone_b = second
		blend = share
		return self


var transform := Transform3D.IDENTITY
var bone := -1
## Second bone of the shapes that follow and its share, for soft joints.
var bone_b := -1
var blend := 0.0
## Written to the alpha of every vertex colour: a free value for shaders.
var mark := 1.0

var _skinned := false
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _uvs := PackedVector2Array()
var _bones := PackedInt32Array()
var _weights := PackedFloat32Array()
var _indices := PackedInt32Array()


## `skinned` meshes store bones and weights for a `Skeleton3D`.
func _init(skinned := false) -> void:
	_skinned = skinned


func vertex_count() -> int:
	return _vertices.size()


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


## A box between two opposite corners.
func box_between(corner_1: Vector3, corner_2: Vector3, colour: Color,
		top := Color(0, 0, 0, 0)) -> void:
	box((corner_1 + corner_2) * 0.5, (corner_2 - corner_1).abs(), colour, top)


## A round bar from `from` to `to`, wherever they are.
func bar(from: Vector3, to: Vector3, radius: float, colour: Color, sides := 8,
		end_radius := -1.0) -> void:
	var length := from.distance_to(to)
	if length < 1e-5:
		return
	var up := (to - from) / length
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	var saved := transform
	transform = transform * Transform3D(Basis(side, up, side.cross(up)), from)
	var rings: Array[Ring] = [
		Ring.new(0.0, radius, radius, colour),
		Ring.new(length, radius if end_radius < 0.0 else end_radius,
				radius if end_radius < 0.0 else end_radius, colour)]
	loft(rings, sides)
	transform = saved


## A skin over the given rings, from the first to the last, with `sides`
## corners each. The ends are closed with flat caps unless their radius is 0.
## Without `smooth` every face is flat and shows its edges; such a skin
## hangs on the builder's bone only.
func loft(rings: Array[Ring], sides: int, smooth := true) -> void:
	var count := rings.size()
	if not smooth:
		_loft_faceted(rings, sides)
		return
	for i in count - 1:
		var low := rings[i]
		var high := rings[i + 1]
		var first := _vertices.size()
		for j in sides + 1:
			var angle := TAU * j / sides
			_add_ring_vertex(rings, i, angle, low.colour, smooth, i, i + 1)
			_add_ring_vertex(rings, i + 1, angle, low.colour, smooth, i, i + 1)
		for j in sides:
			var a := first + j * 2
			if high.radius_x > 0.0 or high.radius_z > 0.0:
				_triangle(a, a + 2, a + 3)
			if low.radius_x > 0.0 or low.radius_z > 0.0:
				_triangle(a, a + 3, a + 1)
	_cap(rings[0], sides, -1.0)
	_cap(rings[count - 1], sides, 1.0)


## An ellipsoid, or the part of it between two angles from its top (0) to
## its bottom (PI).
func ellipsoid(centre: Vector3, radii: Vector3, sides: int, stacks: int, colour: Color,
		from_angle := 0.0, to_angle := PI, smooth := true) -> void:
	var rings: Array[Ring] = []
	for i in stacks + 1:
		var angle := lerpf(to_angle, from_angle, float(i) / stacks)
		var ring := Ring.new(centre.y + cos(angle) * radii.y, sin(angle) * radii.x,
				sin(angle) * radii.z, colour, Vector2(centre.x, centre.z))
		if ring.radius_x < 1e-4:
			ring.radius_x = 0.0
			ring.radius_z = 0.0
		rings.append(ring)
	loft(rings, sides, smooth)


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
	if _skinned:
		arrays[Mesh.ARRAY_BONES] = _bones
		arrays[Mesh.ARRAY_WEIGHTS] = _weights
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Smallest box around everything added so far.
func bounds() -> AABB:
	if _vertices.is_empty():
		return AABB()
	var box_ := AABB(_vertices[0], Vector3.ZERO)
	for v in _vertices:
		box_ = box_.expand(v)
	return box_


func _loft_faceted(rings: Array[Ring], sides: int) -> void:
	for i in rings.size() - 1:
		var low := rings[i]
		var high := rings[i + 1]
		var low_open := low.radius_x > 0.0 or low.radius_z > 0.0
		var high_open := high.radius_x > 0.0 or high.radius_z > 0.0
		for j in sides:
			var a := TAU * j / sides
			var b := TAU * (j + 1) / sides
			if low_open and high_open:
				quad(_ring_point(low, a), _ring_point(high, a), _ring_point(high, b),
						_ring_point(low, b), low.colour)
			elif low_open:
				triangle(_ring_point(low, a), _ring_point(high, a), _ring_point(low, b), low.colour)
			elif high_open:
				triangle(_ring_point(low, a), _ring_point(high, a), _ring_point(high, b),
						low.colour)
	_cap(rings[0], sides, -1.0)
	_cap(rings[rings.size() - 1], sides, 1.0)


func _add_ring_vertex(rings: Array[Ring], index: int, angle: float, colour: Color,
		smooth: bool, band_low: int, band_high: int) -> void:
	var ring := rings[index]
	var point := _ring_point(ring, angle)
	var normal: Vector3
	if smooth:
		var before := rings[maxi(index - 1, 0)]
		var after := rings[mini(index + 1, rings.size() - 1)]
		normal = _loft_normal(ring, before, after, angle)
	else:
		normal = _loft_normal(ring, rings[band_low], rings[band_high], angle)
	var saved_a := bone
	var saved_b := bone_b
	var saved_blend := blend
	if ring.bone_a >= 0:
		bone = ring.bone_a
		bone_b = ring.bone_b
		blend = ring.blend
	_add(point, normal, colour, Vector2.ZERO)
	bone = saved_a
	bone_b = saved_b
	blend = saved_blend


func _ring_point(ring: Ring, angle: float) -> Vector3:
	return Vector3(ring.offset.x + cos(angle) * ring.radius_x, ring.height,
			ring.offset.y + sin(angle) * ring.radius_z)


## Normal of a loft at one corner of `ring`, from the slope between the
## rings on either side of it.
func _loft_normal(ring: Ring, before: Ring, after: Ring, angle: float) -> Vector3:
	var along := _ring_point(after, angle) - _ring_point(before, angle)
	var around := Vector3(-sin(angle) * maxf(ring.radius_x, 1e-4), 0.0,
			cos(angle) * maxf(ring.radius_z, 1e-4))
	if ring.radius_x <= 0.0 and ring.radius_z <= 0.0:
		return Vector3(0.0, signf(ring.height - (before.height + after.height) * 0.5 + 1e-9), 0.0)
	var normal := along.cross(around)
	if normal.length_squared() < 1e-12:
		return Vector3(cos(angle), 0.0, sin(angle))
	return normal.normalized()


func _cap(ring: Ring, sides: int, direction: float) -> void:
	if ring.radius_x <= 0.0 and ring.radius_z <= 0.0:
		return
	var saved_a := bone
	var saved_b := bone_b
	var saved_blend := blend
	if ring.bone_a >= 0:
		bone = ring.bone_a
		bone_b = ring.bone_b
		blend = ring.blend
	var normal := Vector3(0.0, direction, 0.0)
	var first := _vertices.size()
	_add(Vector3(ring.offset.x, ring.height, ring.offset.y), normal, ring.colour, Vector2.ZERO)
	for j in sides + 1:
		_add(_ring_point(ring, TAU * j / sides), normal, ring.colour, Vector2.ZERO)
	for j in sides:
		if direction > 0.0:
			_triangle(first, first + j + 1, first + j + 2)
		else:
			_triangle(first, first + j + 2, first + j + 1)
	bone = saved_a
	bone_b = saved_b
	blend = saved_blend


func _add(point: Vector3, normal: Vector3, colour: Color, uv: Vector2) -> void:
	_vertices.append(transform * point)
	_normals.append((transform.basis * normal).normalized())
	_colours.append(Color(colour.r, colour.g, colour.b, mark))
	_uvs.append(uv)
	if _skinned:
		var second := bone_b if bone_b >= 0 and blend > 0.0 else 0
		_bones.append(maxi(bone, 0))
		_bones.append(second)
		_bones.append(0)
		_bones.append(0)
		_weights.append(1.0 - blend if bone_b >= 0 else 1.0)
		_weights.append(blend if bone_b >= 0 else 0.0)
		_weights.append(0.0)
		_weights.append(0.0)


func _triangle(a: int, b: int, c: int) -> void:
	_indices.append(a)
	_indices.append(b)
	_indices.append(c)
