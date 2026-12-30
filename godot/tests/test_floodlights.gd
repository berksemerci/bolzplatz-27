# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The masts of the floodlights that are drawn: where Seating has them, with
## their lamps as high as the light comes from, and cheap enough for old computers.

const FOLDER := "res://art/models/lights"
## What the masts of a complete ground may cost.
const MOST_TRIANGLES := 24000
const MOST_DRAWS := 5
const MOST_BYTES := 1024 * 1024
## As in stands.gdshaderinc.
const LAMP := 10


func test_every_step_puts_up_its_masts() -> void:
	for step in range(0, Seating.LAMP_HEIGHTS.size()):
		var ground := _ground(step)
		var view := _build(ground)
		var masts := Seating.masts(ground)
		if step == 0:
			check(view.get_child_count() == 0 and view.lamps.is_empty(), "no masts at first")
			view.free()
			continue
		var each: int = FloodlightsView.lamp_places(FloodlightsView.kind_of(ground)).size()
		check(masts.size() == mini(step, 4) and view.lamps.size() == masts.size() * each,
				"step %d has %d masts with %d lamps each" % [step, masts.size(), each])
		var bare := 0
		var stray := 0
		var middle := 0.0
		var spots := _glass(view)
		for lamp in view.lamps:
			bare += int(not spots.any(func(spot: Vector3) -> bool:
				return spot.distance_to(lamp.origin) < 0.16))
			middle += lamp.origin.y / view.lamps.size()
		for spot in spots:
			stray += int(not view.lamps.any(func(lamp: Transform3D) -> bool:
				return spot.distance_to(lamp.origin) < 0.42))
		check(bare == 0 and stray == 0,
				"step %d glows where its lamps are (%d without glass, %d points of glass elsewhere)"
				% [step, bare, stray])
		check_near(middle, Seating.LAMP_HEIGHTS[step], 0.05, "the lamps hang where the light is")
		for lamp in view.lamps:
			var way := lamp.basis.z
			check(way.y < -0.3 and way.dot(-lamp.origin) > 0.0, "a lamp looks down at the pitch")
		view.free()


func test_a_mast_is_in_nobodys_way() -> void:
	for step in range(1, Seating.LAMP_HEIGHTS.size()):
		var ground := _ground(step)
		for key in Seating.SIDE_KEYS + Seating.CORNER_KEYS:
			ground.set(key, Seating.TIERS)
		var view := _build(ground)
		var masts := Seating.masts(ground)
		var cage := Vector2(Seating.half_side(Seating.Stand.NORTH),
				Seating.half_side(Seating.Stand.WEST))
		var inside := 0
		var widest := 0.0
		for point in _solid_points(view):
			if point.y > 2.2:
				continue
			var out := Vector2(absf(point.x), absf(point.z)) - cage
			inside += int(minf(out.x, out.y) < 0.12)
			for mast in masts:
				var from := mast.affine_inverse() * point
				if from.length() < 5.0 and from.z < 0.0:
					widest = maxf(widest, Vector2(from.x, from.z).length())
		check(inside == 0, "no mast of step %d reaches into the cage or the way in" % step)
		check(widest <= (0.44 if step == 6 else 0.37),
				"the foot of step %d leaves room for the first row (%.2f m)" % [step, widest])
		view.free()


func test_a_wire_holds_a_pole_where_there_is_room() -> void:
	var ground := _ground(2)
	for key in Seating.SIDE_KEYS:
		ground.set(key, 1)
	var view := _build(ground)
	var free_ones := _triangles(view.get_node("Masts"))
	view.free()
	ground.corner_north_east = 1
	view = _build(ground)
	check(_triangles(view.get_node("Masts")) == free_ones
			- _mesh_triangles(FloodlightsView.model("Stay")),
			"a stand in the corner takes the place of the wire")
	view.free()


func test_lamps_glow_when_the_floodlights_are_on() -> void:
	var view := _build(_ground(6))
	var masts: MeshInstance3D = view.get_node("Masts")
	var halos: MeshInstance3D = view.get_node("Halos")
	var glass: ShaderMaterial = masts.get_surface_override_material(0)
	check(not halos.visible and glass.get_shader_parameter("shining") == 0.0
			and masts.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
			"by day lamps are dark and masts throw a shadow")
	var before := 0.0
	for on: float in [0.4, 1.0]:
		view.set_lights(1.0, on)
		var shining: float = glass.get_shader_parameter("shining")
		check(halos.visible and shining > before and shining >= on
				and (halos.material_override as ShaderMaterial).get_shader_parameter("shining")
				== shining, "the lamps shine the brighter the more the floodlights do")
		before = shining
		check(masts.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"no mast stands in its own light")
	view.set_lights(1.0, 0.0)
	check(not halos.visible, "there is no glow around a lamp that is off")
	view.free()


func test_other_masts_replace_the_old_ones() -> void:
	var view := _build(_ground(4))
	var old := _triangles(view.get_node("Masts"))
	view.build(_ground(5))
	check(view.get_child_count() == 2 and _triangles(view.get_node("Masts")) != old,
			"new masts stand in place of the old ones")
	view.set_lights(1.0, 1.0)
	var park := _ground(6)
	park.setting = GroundData.Setting.PARK
	view.build(park)
	view.set_lights(1.0, 1.0)
	check(view.get_child_count() == 0 and view.lamps.is_empty(), "they are for the empty lot only")
	view.free()


func test_masts_are_cheap() -> void:
	for step in range(1, Seating.LAMP_HEIGHTS.size()):
		var view := _build(_ground(step))
		var triangles := 0
		var draws := 0
		for node: MeshInstance3D in view.get_children():
			triangles += _triangles(node)
			draws += node.mesh.get_surface_count()
		check(triangles <= MOST_TRIANGLES and draws <= MOST_DRAWS,
				"step %d takes %d triangles in %d draws" % [step, triangles, draws])
		view.free()
	var bytes := 0
	for file in DirAccess.get_files_at(FOLDER):
		if not file.ends_with(".import") and not file.ends_with(".md"):
			bytes += FileAccess.get_file_as_bytes(FOLDER.path_join(file)).size()
	check(bytes > 0 and bytes <= MOST_BYTES, "their files take %d bytes" % bytes)


func _ground(step: int) -> GroundData:
	var ground := GroundData.new()
	ground.setting = GroundData.Setting.LOT
	ground.lights = step
	return ground


func _build(ground: GroundData) -> FloodlightsView:
	var view := FloodlightsView.new()
	view.build(ground)
	return view


## Every point of what is solid at the masts.
func _solid_points(view: FloodlightsView) -> PackedVector3Array:
	var mesh := (view.get_node("Masts") as MeshInstance3D).mesh
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


## The points of what glows.
func _glass(view: FloodlightsView) -> Array[Vector3]:
	var arrays := (view.get_node("Masts") as MeshInstance3D).mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var kinds: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var found: Array[Vector3] = []
	for i in points.size():
		if int(kinds[i].x * 16.0) == LAMP:
			found.append(points[i])
	return found


func _triangles(node: Node) -> int:
	return _mesh_triangles((node as MeshInstance3D).mesh)


func _mesh_triangles(mesh: Mesh) -> int:
	var count := 0
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var index: Variant = arrays[Mesh.ARRAY_INDEX]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		count += ((index as PackedInt32Array).size() if index != null else points.size()) / 3
	return count
