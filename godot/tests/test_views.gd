# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The views of the match, built and driven without a window: what they draw
## has to stand where the simulation has it, and the figures have to move as
## the players they show.

const DT := 1.0 / 60.0
const B = PlayerMesh.Bone
const LEFT := 0
const RIGHT := 1


# --- pitch and cage ---------------------------------------------------------------

func test_goal_frames_stand_on_their_colliders() -> void:
	var pitch := Pitch.new()
	var view := PitchView.new()
	view.build(pitch)
	var vertices := _vertices(view.goals)
	var radius := pitch.post_radius
	for collider in pitch.colliders:
		if collider.tag != &"post" and collider.tag != &"crossbar":
			continue
		# A bar as thick as the collider runs along all of it.
		var axis := collider.b - collider.a
		var from := 1.0
		var to := 0.0
		var thickest := 0.0
		for vertex in vertices:
			var share := (vertex - collider.a).dot(axis) / axis.length_squared()
			var off_axis := vertex.distance_to(collider.a + axis * clampf(share, 0.0, 1.0))
			if off_axis <= radius * 1.2:
				from = minf(from, share)
				to = maxf(to, share)
				thickest = maxf(thickest, off_axis)
		var where := "%s from %s" % [collider.tag, collider.a]
		check(from <= 0.01 and to >= 0.99, "metal along all of the %s" % where)
		check_near(thickest, radius, radius * 0.2, "thickness of the %s" % where)
	var mouth_blocked := 0
	for vertex in vertices:
		if absf(vertex.z) < pitch.goal_half_width - 0.002 \
				and vertex.y < pitch.goal_height - 0.002 \
				and absf(vertex.x) < pitch.half_length + radius + 0.01:
			mouth_blocked += 1
	check(mouth_blocked == 0, "the mouth of the goal is open (%d vertices in it)" % mouth_blocked)
	var box := view.goals.mesh.get_aabb()
	check_near(box.end.y, pitch.goal_height + 2.0 * radius, 0.005, "top of the crossbar")
	check_near(box.end.z, pitch.goal_half_width + 2.0 * radius, 0.005, "outside of a post")
	check_near(box.end.x, pitch.half_length + pitch.goal_depth, 0.04, "back of the goal")
	check_near(box.position.x, -box.end.x, 0.001, "both goals are the same")
	view.free()


func test_nets_hang_where_the_ball_is_stopped() -> void:
	var pitch := Pitch.new()
	var view := PitchView.new()
	view.build(pitch)
	var nets: Array[SimCollider] = []
	for collider in pitch.colliders:
		if collider.tag == &"net":
			nets.append(collider)
	check(nets.size() == 8, "four panels of netting for each goal")
	var outside := 0
	for vertex in _vertices(view.nets):
		if not _inside_one(nets, vertex, 0.15):
			outside += 1
	check(outside == 0, "the netting hangs close to where it stops the ball (%d do not)" % outside)
	var box := view.nets.mesh.get_aabb()
	check_near(box.end.x, pitch.half_length + pitch.goal_depth, 0.15, "depth of the net")
	check_near(box.end.y, pitch.goal_height + pitch.post_radius, 0.06, "height of the net")
	view.free()


func test_fence_stands_on_its_colliders() -> void:
	var pitch := Pitch.new()
	var view := PitchView.new()
	view.build(pitch)
	var x := pitch.half_length + pitch.run_off
	var z := pitch.half_width + pitch.run_off
	var walls: Array[SimCollider] = []
	for collider in pitch.colliders:
		if collider.tag == &"fence":
			walls.append(collider)
	check(walls.size() == 4, "four walls")

	var wire := _vertices(view.fence_wire)
	var outside := 0
	for vertex in wire:
		if not _inside_one(walls, vertex, 0.001):
			outside += 1
	check(outside == 0, "the wire is inside the walls the ball bounces off (%d not)" % outside)
	var wire_box := view.fence_wire.mesh.get_aabb()
	check_near(wire_box.end.y, pitch.fence_height, 0.001, "height of the wire")
	check_near(wire_box.position.y, PitchView.BOARD_HEIGHT, 0.001, "the wire starts on the board")
	check_between(wire_box.end.x, x, x + Pitch.FENCE_THICKNESS, "wire behind the goal")
	check_between(-wire_box.position.z, z, z + Pitch.FENCE_THICKNESS, "wire on the far side")
	check(wire_box.end.z <= z + 0.001, "no wire between the camera and the pitch")

	var inside := 0
	var near_side_top := 0.0
	var top := 0.0
	for vertex in _vertices(view.fence):
		if absf(vertex.x) < x - 0.001 and absf(vertex.z) < z - 0.001:
			inside += 1
		if vertex.z > z + 0.06:
			near_side_top = maxf(near_side_top, vertex.y)
		top = maxf(top, vertex.y)
	check(inside == 0, "nothing of the fence stands inside the cage (%d vertices)" % inside)
	check_near(near_side_top, PitchView.KERB_HEIGHT, 0.001, "only a kerb on the camera's side")
	check_between(top, pitch.fence_height, pitch.fence_height + 0.1, "height of the posts")
	view.free()


func test_every_kind_of_goal_stands_where_the_ball_hits_it() -> void:
	for kind in GroundData.GOALS_KEYS.size():
		if kind == GroundData.Goals.BINS:
			continue
		for net in GroundData.NETS_KEYS.size():
			var ground := GroundData.new()
			ground.goals = kind as GroundData.Goals
			ground.nets = net as GroundData.Nets
			var pitch := Pitch.new()
			ground.lay_out(pitch)
			var view := PitchView.new()
			view.build(pitch, ground)
			var what := "%s, net %s" % [GroundData.GOALS_NAMES[kind], GroundData.NETS_NAMES[net]]
			_check_goal(view, pitch, what)
			check((view.nets != null) == ground.has_nets(), "%s: a net only where one hangs" % what)
			if view.nets == null:
				view.free()
				continue
			var panels: Array[SimCollider] = []
			for collider in pitch.colliders:
				if collider.tag == &"net":
					panels.append(collider)
			var outside := 0
			for vertex in _vertices(view.nets):
				if not _inside_one(panels, vertex, 0.32):
					outside += 1
			check(outside == 0, "%s: it hangs where it stops the ball (%d do not)" % [what, outside])
			view.free()


## Something as thick as a post runs along each post and bar, and nothing
## stands in the mouth of the goal or in front of it.
func _check_goal(view: PitchView, pitch: Pitch, what: String) -> void:
	var vertices := _vertices(view.goals)
	for collider in pitch.colliders:
		if collider.tag != &"post" and collider.tag != &"crossbar":
			continue
		var axis := collider.b - collider.a
		var from := 1.0
		var to := 0.0
		for vertex in vertices:
			var share := (vertex - collider.a).dot(axis) / axis.length_squared()
			var near := vertex.distance_to(collider.a + axis * clampf(share, 0.0, 1.0))
			if near <= pitch.post_radius * 2.2:
				from = minf(from, share)
				to = maxf(to, share)
		check(from <= 0.02 and to >= 0.98, "%s: all of the %s is there (%.2f to %.2f)" % [
				what, collider.tag, from, to])
	var blocked := 0
	for vertex in vertices:
		if absf(vertex.z) < pitch.goal_half_width - 0.03 and vertex.y > 0.03 \
				and vertex.y < pitch.goal_height - 0.03 \
				and absf(vertex.x) < pitch.half_length + 0.3:
			blocked += 1
	check(blocked == 0, "%s: its mouth is open (%d vertices in it)" % [what, blocked])


func test_a_strong_net_gives_way_less() -> void:
	var pushes := {}
	for net: GroundData.Nets in [GroundData.Nets.FULL, GroundData.Nets.PATCHED,
			GroundData.Nets.STRONG]:
		var ground := GroundData.new()
		ground.nets = net
		var pitch := Pitch.new()
		ground.lay_out(pitch)
		var view := PitchView.new()
		view.build(pitch, ground)
		view.strike_net(Vector3(21.2, 1.0, 0.0), Vector3(15.0, 0.0, 0.0))
		view._process(0.1)
		var netting := view.nets.material_override as ShaderMaterial
		pushes[net] = (netting.get_shader_parameter("push") as Vector3).length()
		for i in 120:
			view._process(DT)
		check_near((netting.get_shader_parameter("push") as Vector3).length(), 0.0, 0.001,
				"a net comes to rest")
		view.free()
	check(pushes[GroundData.Nets.STRONG] < pushes[GroundData.Nets.FULL] * 0.7
			and pushes[GroundData.Nets.PATCHED] > pushes[GroundData.Nets.FULL],
			"a strong net gives way least, a patched one most")


func test_every_enclosure_stands_on_its_colliders() -> void:
	for kind in GroundData.ENCLOSURE_KEYS.size():
		var ground := GroundData.new()
		ground.enclosure = kind as GroundData.Enclosure
		# Of all goals these are made of the most parts.
		ground.goals = GroundData.Goals.GALVANISED
		ground.nets = GroundData.Nets.STRONG
		var pitch := Pitch.new()
		ground.lay_out(pitch)
		var view := PitchView.new()
		view.build(pitch, ground)
		var what := GroundData.ENCLOSURE_NAMES[kind]
		check((view.fence != null) == pitch.fenced, "%s: drawn if it is there" % what)
		var wired := kind in [GroundData.Enclosure.CAGE, GroundData.Enclosure.LOW_FENCE,
				GroundData.Enclosure.HIGH_FENCE]
		check((view.fence_wire != null) == wired, "%s: wire only on a fence" % what)
		if view.fence == null:
			view.free()
			continue
		var x := pitch.half_length + pitch.run_off
		var z := pitch.half_width + pitch.run_off
		var inside := 0
		var near_top := 0.0
		var top := 0.0
		# How far from its left end each side has something at least.
		var filled := [{}, {}, {}, {}]
		for vertex in _vertices(view.fence):
			if absf(vertex.x) < x - 0.02 and absf(vertex.z) < z - 0.02:
				inside += 1
			if vertex.z > z - 0.02 and absf(vertex.x) < x - 0.3:
				near_top = maxf(near_top, vertex.y)
			top = maxf(top, vertex.y)
			var side := 0 if vertex.x < -x + 0.1 else 2 if vertex.x > x - 0.1 \
					else 1 if vertex.z < 0.0 else 3
			var along := vertex.z if side % 2 == 0 else vertex.x
			filled[side][floori(along / 3.4)] = true
		check(inside == 0, "%s: nothing of it stands on the pitch (%d vertices)" % [what, inside])
		check_between(top, pitch.fence_height - 0.02, pitch.fence_height + 0.12, "%s: height" % what)
		check(near_top < 0.6, "%s: the camera looks over the near side (%.2f m)" % [what, near_top])
		for side in 4:
			var wanted := 6 if side % 2 == 0 else 12
			check((filled[side] as Dictionary).size() >= wanted, "%s: side %d is closed" % [what, side])
		var triangles := 0
		for part: MeshInstance3D in [view.goals, view.nets, view.fence, view.fence_wire]:
			if part != null:
				for surface in part.mesh.get_surface_count():
					triangles += (part.mesh as ArrayMesh).surface_get_array_index_len(surface) / 3
		if kind != GroundData.Enclosure.CAGE:
			check(triangles < 60000, "%s: %d triangles with goals and nets" % [what, triangles])
		view.free()


func test_pegs_hold_the_lines_of_rope() -> void:
	var ground := GroundData.new()
	var pitch := Pitch.new()
	var view := PitchView.new()
	view.build(pitch, ground)
	check(view.pegs == null, "painted lines need no pegs")
	ground.lines = GroundData.Lines.ROPE
	view.build(pitch, ground)
	var places := PitchView.peg_places(pitch)
	check(places.size() == 16, "a peg wherever two lines meet (%d)" % places.size())
	var strays := 0
	for vertex in _vertices(view.pegs):
		var nearest := 100.0
		for place in places:
			nearest = minf(nearest, Vector2(vertex.x - place.x, vertex.z - place.z).length())
		if nearest > 0.2 or vertex.y > 0.2:
			strays += 1
	check(strays == 0, "small ones, and nowhere else (%d vertices are)" % strays)
	view.free()


func test_turf_covers_the_cage_and_takes_its_lines_from_the_pitch() -> void:
	var pitch := Pitch.new()
	pitch.half_length = 18.0
	pitch.centre_circle_radius = 2.5
	pitch.rebuild_colliders()
	var view := PitchView.new()
	view.build(pitch)
	var plane := view.turf.mesh as PlaneMesh
	check_near(plane.size.x, 2.0 * (pitch.half_length + pitch.run_off), 0.001, "length of the turf")
	check_near(plane.size.y, 2.0 * (pitch.half_width + pitch.run_off), 0.001, "width of the turf")
	var material := view.turf.material_override as ShaderMaterial
	var half_size: Vector2 = material.get_shader_parameter("half_size")
	check_near(half_size.x, pitch.half_length, 0.001, "goal lines")
	check_near(half_size.y, pitch.half_width, 0.001, "touchlines")
	check_near(material.get_shader_parameter("centre_radius"), 2.5, 0.001, "centre circle")
	check_near(view.goals.mesh.get_aabb().end.x, 18.0 + pitch.goal_depth, 0.04,
			"the goals move with the goal line")
	view.free()


# --- surroundings, light and camera -----------------------------------------------

func test_neighbourhood_keeps_out_of_the_cage_and_out_of_the_camera() -> void:
	var pitch := Pitch.new()
	var view := StadiumView.new()
	view.build(pitch)
	var x := pitch.half_length + pitch.run_off
	var z := pitch.half_width + pitch.run_off
	var inside := 0
	var near_side_top := 0.0
	var count := 0
	for part: MeshInstance3D in [view.houses, view.props, view.leaves]:
		for vertex in _vertices(part):
			count += 1
			if absf(vertex.x) < x and absf(vertex.z) < z:
				inside += 1
			# Where the camera stands and moves, and what it looks across.
			if vertex.z > z and vertex.z < z + 14.0 and absf(vertex.x) < x:
				near_side_top = maxf(near_side_top, vertex.y)
	check(count > 2000, "there is a neighbourhood (%d vertices)" % count)
	check(inside == 0, "nothing of it stands inside the cage (%d vertices)" % inside)
	check(near_side_top < 1.5,
			"nothing tall between the camera and the pitch (%.2f m)" % near_side_top)
	check_near(view.ground.mesh.get_aabb().end.y, 0.0, 0.02, "the ground is not above the turf")
	check(view.ground.position.y < 0.0, "the ground lies under the turf")

	# Where the players who were sent off stand to watch.
	for sent_off_x: float in [-4.4, -3.2, 3.2, 4.4]:
		check(view.is_clear(Vector3(sent_off_x, 0.0, -(z + 1.2)), 0.45),
				"room behind the far fence at x %.1f" % sent_off_x)
	check(not view.pools.visible, "no pools of lamp light by day")
	view.set_lights(1.0, 1.0)
	check(view.pools.visible, "pools of lamp light at night")
	view.free()


func test_every_ground_keeps_out_of_the_cage_and_out_of_the_camera() -> void:
	var pitch := Pitch.new()
	var view := StadiumView.new()
	var x := pitch.half_length + pitch.run_off
	var z := pitch.half_width + pitch.run_off
	var places := GroundDatabase.built_in_grounds()
	# Once more with everything a ground can have around it.
	for ground in GroundDatabase.built_in_grounds():
		var full := ground.copy("", ground.name + ", full")
		full.trees = 1.0
		full.cars = 1.0
		full.benches = 1.0
		full.masts = true
		full.details = ground.details % GroundData.SEEDS + 1
		if full.landmark == GroundData.Landmark.NONE:
			full.landmark = GroundData.Landmark.WATER_TOWER
		places.append(full)
	for ground in places:
		view.build(pitch, ground)
		var inside := 0
		var near_side_top := 0.0
		var triangles := 0
		for part: MeshInstance3D in [view.houses, view.props, view.leaves]:
			if (part.mesh as ArrayMesh).get_surface_count() == 0:
				continue
			var arrays := (part.mesh as ArrayMesh).surface_get_arrays(0)
			triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				# What a rooftop stands on lies below the ground.
				if absf(vertex.x) < x and absf(vertex.z) < z and vertex.y > -1.0:
					inside += 1
				if vertex.z > z and vertex.z < z + 14.0 and absf(vertex.x) < x:
					near_side_top = maxf(near_side_top, vertex.y)
		if view.models != null:
			for points in view.models.standing():
				for vertex in points:
					if absf(vertex.x) < x and absf(vertex.z) < z:
						inside += 1
					if vertex.z > z and vertex.z < z + 14.0 and absf(vertex.x) < x:
						near_side_top = maxf(near_side_top, vertex.y)
			var heavy := view.models.triangles()
			check(heavy > 100000 and heavy <= 400000,
					"%s: its models are not too heavy (%d triangles)" % [ground.name, heavy])
			check(view.models.get_child_count() <= 30,
					"%s: and few enough to draw (%d)" % [ground.name, view.models.get_child_count()])
		check(inside == 0, "%s: nothing stands inside the cage (%d vertices)" % [ground.name, inside])
		check(near_side_top < 1.5, "%s: nothing tall between the camera and the pitch (%.2f m)"
				% [ground.name, near_side_top])
		check(view.ground.mesh.get_aabb().end.y <= 0.02 and view.ground.position.y < 0.0,
				"%s: the ground lies under the turf" % ground.name)
		for sent_off_x: float in [-4.4, -3.2, 3.2, 4.4]:
			check(view.is_clear(Vector3(sent_off_x, 0.0, -(z + 1.2)), 0.45),
					"%s: room behind the far fence at x %.1f" % [ground.name, sent_off_x])
		check(triangles <= 40000 and view.patch_count() <= StadiumView.MAX_PATCHES,
				"%s: not more than a frame can take (%d triangles, %d patches of ground)"
				% [ground.name, triangles, view.patch_count()])
		check(view.get_child_count() == 5 + int(view.models != null) + int(ground.masts),
				"%s: five meshes, the models of a place that has them, and the glow of masts"
				% ground.name)
	view.free()


func test_an_empty_lot_leaves_room_to_build() -> void:
	var view := StadiumView.new()
	var ground := GroundDatabase.new().find("the-empty-lot").copy("", "Full Lot")
	ground.trees = 1.0
	ground.cars = 1.0
	ground.benches = 1.0
	view.build(Pitch.new(), ground)
	var tallest := 0.0
	for points in view.models.standing():
		for point in points:
			if absf(point.x) < 34.0 and point.z > -24.0 and point.z < 19.0:
				tallest = maxf(tallest, point.y)
	check(tallest > 0.2 and tallest < 1.0,
			"nothing but junk lies where boards and stands will be (%.2f m)" % tallest)
	var lot := view.models as LotModels
	var clutter := lot.get_node("Clutter") as Node3D
	check(clutter.visible, "the junk is there at first")
	lot.clear_away()
	check(not clutter.visible, "and can be cleared away")
	var soil := (lot.get_node("Ground") as MeshInstance3D).material_override as ShaderMaterial
	for time in 3:
		lot.set_lights(time * 0.5, 0.0)
		for gone: bool in [true, false]:
			lot.clear_away(gone)
			check((soil.get_shader_parameter("light_map") as Texture2D).resource_path.get_file()
					== ("cleared_" if gone else "light_") + BakedPlace.TIMES[time] + ".webp",
					"its shadows go and come back with it at time %d" % time)
		var usual := ConfigFile.new()
		var cleared := ConfigFile.new()
		usual.load(LotModels.FOLDER + "light_%s.webp.import" % BakedPlace.TIMES[time])
		cleared.load(LotModels.FOLDER + "cleared_%s.webp.import" % BakedPlace.TIMES[time])
		var same := not usual.get_section_keys("params").is_empty()
		for key in usual.get_section_keys("params"):
			same = same and usual.get_value("params", key) == cleared.get_value("params", key)
		check(same, "both light maps of time %d are imported alike" % time)
	var tufts := (lot.get_node("Grass") as MultiMeshInstance3D).material_override as ShaderMaterial
	view.clear_away(ground)
	check(tufts.get_shader_parameter("floors")[0] == Vector4.ZERO, "grass grows everywhere")
	for key: String in ["stand_north", "stand_west", "corner_north_west"]:
		ground.set(key, 1)
	view.clear_away(ground)
	var laid: Vector4 = tufts.get_shader_parameter("floors")[0]
	check(laid.x < -22.0 and laid.z > -21.6 and laid.y < -20.0 and laid.w > -14.0,
			"but not in the way in (%s)" % laid)
	view.free()


func test_a_ground_gives_the_pitch_and_the_cage_their_colours() -> void:
	var pitch := Pitch.new()
	var usual := GroundData.new()
	var ground := GroundData.new()
	ground.surface = GroundData.PitchSurface.COURT
	ground.pattern = GroundData.Pattern.CHECKS
	ground.stripe_width = 2.5
	ground.wear = 0.2
	ground.colour = Color("2f6fb5")
	ground.second_colour = Color("27639f")
	ground.line_colour = Color("ffd23f")
	ground.goal_colour = Color("d6453d")
	ground.fence_colour = Color("23405e")
	ground.wire_colour = Color("9fb4c8")
	ground.board_colour = Color("e9e4d8")
	ground.accent = Color("7a3fa0")
	var view := PitchView.new()
	view.build(pitch, ground)
	var turf := view.turf.material_override as ShaderMaterial
	check(turf.get_shader_parameter("surface") == GroundData.PitchSurface.COURT
			and turf.get_shader_parameter("pattern") == GroundData.Pattern.CHECKS,
			"the pitch is of the kind the ground has, in its pattern")
	check_near(turf.get_shader_parameter("stripe_width"), 2.5, 0.001, "width of a stripe")
	check_near(turf.get_shader_parameter("wear_amount"), 0.2, 0.001, "wear")
	check(turf.get_shader_parameter("colour_a") == ground.colour
			and turf.get_shader_parameter("colour_b") == ground.second_colour
			and turf.get_shader_parameter("line_colour") == ground.line_colour,
			"in its two colours, with lines in theirs")
	check(turf.get_shader_parameter("worn") == PitchView.worn_colour(ground)
			and PitchView.worn_colour(ground) != PitchView.worn_colour(usual),
			"a court wears to another colour than turf")
	check(_has_colour(view.goals, ground.goal_colour)
			and not _has_colour(view.goals, usual.goal_colour), "the goals are painted in theirs")
	check(_has_colour(view.fence, ground.fence_colour)
			and _has_colour(view.fence, ground.board_colour)
			and _has_colour(view.fence, ground.accent)
			and not _has_colour(view.fence, usual.fence_colour),
			"posts and boards in theirs, the boards edged in the paint of the place")
	check((view.fence_wire.material_override as ShaderMaterial).get_shader_parameter("colour")
			== ground.wire_colour, "and the wire in its own")
	var cage := PitchView.new()
	cage.build(pitch)
	check(_vertices(view.fence) == _vertices(cage.fence)
			and _vertices(view.goals) == _vertices(cage.goals)
			and _vertices(view.nets) == _vertices(cage.nets),
			"the cage itself stands where it stands at every ground")
	view.build(pitch)
	turf = view.turf.material_override as ShaderMaterial
	check(view.get_child_count() == 6 and turf.get_shader_parameter("colour_a") == usual.colour
			and _has_colour(view.fence, usual.fence_colour),
			"building again puts the new cage in place of the old one")
	view.free()
	cage.free()


func test_masts_stand_only_where_a_ground_has_them() -> void:
	var pitch := Pitch.new()
	var view := StadiumView.new()
	var with_masts := GroundData.new()
	var without := GroundData.new()
	without.masts = false
	view.build(pitch, with_masts)
	var corner := Vector3(view.cage.x + 0.7, 0.0, -(view.cage.y + 0.7))
	var count := _vertices(view.props).size()
	check(not view.is_clear(corner, 0.3), "a mast stands at the corner of the cage")
	check(view.props.mesh.get_aabb().end.y > StadiumView.MAST_HEIGHT, "as tall as a mast is")
	view.build(pitch, without)
	check(view.is_clear(corner, 0.3) and _vertices(view.props).size() < count,
			"a ground without masts has none")
	check(_vertices(view.houses) == _vertices_of(pitch, with_masts),
			"and is the same place otherwise")
	var lighting := MatchLighting.new()
	lighting.show_ground(without, GroundData.Daytime.NIGHT)
	check(not lighting.masts and lighting.floodlights() > 0.0 and lighting.floodlights() < 1.0,
			"less light spills out of a cage without floodlights")
	check(lighting.key.light_energy > 0.5 and lighting.key.light_cull_mask
			== MatchLighting.PITCH_LAYER, "but the pitch is lit all the same, and only the pitch")
	lighting.free()
	view.free()


func test_a_ground_on_a_roof_has_its_streets_far_below() -> void:
	var pitch := Pitch.new()
	var view := StadiumView.new()
	var roof := GroundData.new()
	roof.setting = GroundData.Setting.ROOFTOP
	view.build(pitch, roof)
	check(view.ground_drop > 20.0, "the streets lie far below (%.1f m)" % view.ground_drop)
	var land := view.ground.mesh.get_aabb()
	check_near(land.position.y, -view.ground_drop, 0.01, "the land is down there")
	check_near(land.end.y, 0.0, 0.02, "and the roof is level with the turf")
	check_near(view.houses.mesh.get_aabb().position.y, -view.ground_drop, 0.05,
			"the houses stand on the land")
	check(view.houses.mesh.get_aabb().end.y > 0.0, "and some rise above the roof")
	view.build(pitch)
	check(view.ground_drop == 0.0 and view.ground.mesh.get_aabb().size.y < 0.02
			and view.houses.mesh.get_aabb().position.y > -0.5,
			"another ground in its place stands on the ground again")
	view.free()


func test_only_one_light_casts_shadows_at_any_time_of_day() -> void:
	var lighting := MatchLighting.new()
	for time: MatchLighting.TimeOfDay in [MatchLighting.TimeOfDay.DAY,
			MatchLighting.TimeOfDay.EVENING, MatchLighting.TimeOfDay.NIGHT]:
		lighting.set_time_of_day(time)
		var casting := 0
		for child in lighting.get_children():
			var light := child as Light3D
			if light != null and light.visible and light.shadow_enabled:
				casting += 1
		check(casting == 1, "one light with shadows at time %d (%d)" % [time, casting])
		check(lighting.key.light_energy > 0.5, "the pitch is lit at time %d" % time)
	check(lighting.lamps() == 1.0 and lighting.floodlights() == 1.0, "lamps are on at night")
	check(lighting.key.light_cull_mask == MatchLighting.PITCH_LAYER,
			"floodlights light the cage only")
	lighting.set_time_of_day(MatchLighting.TimeOfDay.DAY)
	check(lighting.lamps() == 0.0 and lighting.floodlights() == 0.0, "lamps are off by day")
	check(lighting.key.light_cull_mask & MatchLighting.SURROUNDINGS_LAYER != 0,
			"the sun lights the neighbourhood too")
	check(MatchLighting.time_from_name("Night") == MatchLighting.TimeOfDay.NIGHT, "night by name")
	check(MatchLighting.time_from_name("evening") == MatchLighting.TimeOfDay.EVENING,
			"evening by name")
	check(MatchLighting.time_from_name("") == MatchLighting.TimeOfDay.DAY, "day by default")
	lighting.free()


func test_camera_follows_smoothly_and_keeps_the_ball_in_view() -> void:
	var pitch := Pitch.new()
	var camera := CameraRig.new()
	var ball := Vector3(0.0, Ball.RADIUS, 0.0)
	camera.snap_to(ball, pitch)
	check_near(camera.focus.x, 0.0, 0.001, "starts on the ball")
	var start := camera.position
	check(_degrees_off_axis(camera, ball).length() < 3.0, "the ball is in the middle")

	# A ball played hard down the wing, which then stops.
	var widest := Vector2.ZERO
	var largest_step := 0.0
	var last_focus := camera.focus
	for i in 240:
		if i < 60:
			ball += Vector3(18.0, 0.0, -6.0) * DT
		camera.follow(ball, pitch, DT)
		widest = widest.max(_degrees_off_axis(camera, ball).abs())
		largest_step = maxf(largest_step, camera.focus.distance_to(last_focus))
		last_focus = camera.focus
	# The picture reaches about 30 degrees to either side and 18 up and down.
	check(widest.x < 20.0 and widest.y < 12.0,
			"the ball stays well inside the picture (%.1f and %.1f degrees off)"
			% [widest.x, widest.y])
	check(largest_step < 18.0 * DT, "the camera never moves faster than the ball")
	check(largest_step > 2.0 * DT, "the camera does move")
	check_near(camera.focus.x, minf(ball.x, pitch.half_length - CameraRig.END_MARGIN), 0.2,
			"comes to rest on the ball")
	check_near(camera.position.y, start.y, 0.15, "and at its usual height")

	# It does not look far beyond the goal line.
	for i in 240:
		camera.follow(Vector3(pitch.half_length + 2.0, Ball.RADIUS, 0.0), pitch, DT)
	check(camera.focus.x <= pitch.half_length - CameraRig.END_MARGIN + 0.001, "stops at the end")

	# A high ball makes it draw back.
	camera.snap_to(Vector3.ZERO, pitch)
	for i in 90:
		camera.follow(Vector3(0.0, 7.0, 0.0), pitch, DT)
	check(camera.position.y > start.y + 0.5, "higher for a high ball")
	check(camera.position.z > start.z + 0.5, "further back for a high ball")
	check(_degrees_off_axis(camera, Vector3(0.0, 7.0, 0.0)).y < 17.0, "the high ball is in view")
	camera.free()


func test_ball_shadow_lies_on_the_ground_under_the_ball() -> void:
	var view := BallView.new()
	var shadow := view.get_child(0) as MeshInstance3D
	view.position = Vector3(3.0, Ball.RADIUS, -2.0)
	view.place_shadow()
	var low_size := shadow.transform.basis.get_scale().x
	check_near(shadow.transform.origin.x, 3.0, 0.001, "under the ball")
	check_near(shadow.transform.origin.z, -2.0, 0.001, "under the ball")
	check_between(shadow.transform.origin.y, 0.001, 0.03, "just above the turf")
	view.position.y = 4.0
	view.place_shadow()
	check_between(shadow.transform.origin.y, 0.001, 0.03, "stays on the turf under a high ball")
	check(shadow.transform.basis.get_scale().x > low_size * 1.5, "wider under a high ball")
	var radius := view.mesh.get_aabb().size.x * 0.5
	check_between(radius, Ball.RADIUS, Ball.RADIUS * 1.25, "drawn about as large as it is")
	view.free()


# --- figures ----------------------------------------------------------------------

func test_figure_has_the_size_of_a_player() -> void:
	var view := _figure(false)
	var box := AABB()
	for mesh in view.figure_meshes():
		box = box.merge(mesh.get_aabb()) if box.has_volume() else mesh.get_aabb()
	check_between(box.end.y, 1.72, 1.95, "height")
	check_between(box.position.y, -0.005, 0.02, "soles on the ground")
	var across := view.joint_position(B.ARM_R) - view.joint_position(B.ARM_L)
	check_between(across.length(), 0.3, 0.45, "from shoulder to shoulder")
	var plain := PlayerView.new()
	plain.setup(Color(0.8, 0.1, 0.1), Color.WHITE, 3)
	check(view.kit_setting("number") != null and plain.kit_setting("number") == null,
			"only a player who has a number shows one")
	var keeper := _figure(true)
	check(keeper.figure_meshes()[0] != plain.figure_meshes()[0],
			"a goalkeeper is built differently")
	view.free()
	plain.free()
	keeper.free()


func test_every_look_has_a_figure() -> void:
	var triangles := 0
	for look in PlayerLook.COUNT:
		var view := PlayerView.new()
		view.setup(Color(0.8, 0.1, 0.1), Color.WHITE, PlayerLook.with_face(look, look * 977), 7,
				look % 2 == 0, Color(0.0, 0.0, 0.0, 0.0), 18.0 + look % 18)
		var count := 0
		for mesh in view.figure_meshes():
			check(mesh != null and mesh.get_surface_count() == 1, "look %d is drawn" % look)
			count += mesh.get_faces().size() / 3
		check(view.figure_meshes().size() <= 3, "look %d takes three meshes at most" % look)
		triangles = maxi(triangles, count)
		view.free()
	check(triangles <= 24000, "no figure is too heavy (%d triangles)" % triangles)


func test_the_head_has_every_trait() -> void:
	var head := PlayerMesh.file_mesh("head") as ArrayMesh
	var known := {}
	for i in head.get_blend_shape_count():
		known[str(head.get_blend_shape_name(i))] = true
	for hair_only: String in ["hair_full", "hair_top"]:
		known[hair_only] = true
	for trait_name in PlayerFace.TRAITS + PackedStringArray(["old", "beard"]):
		check(known.has(trait_name), "the head can be bent by %s" % trait_name)
	for style in PlayerMesh.Hair.BALD:
		var hair := PlayerMesh.file_mesh(PlayerMesh.hair_file(style)) as ArrayMesh
		var fits := {}
		for i in hair.get_blend_shape_count():
			fits[str(hair.get_blend_shape_name(i))] = true
		check(fits.has("head_wide") and fits.has("forehead_back") and fits.has("hair_full"),
				"hair style %d goes along with the head" % style)


func test_no_two_players_look_alike() -> void:
	var everybody: Array[PlayerData] = []
	for team in TeamDatabase.built_in_teams():
		everybody.append_array(team.players)
	check(everybody.size() == 256, "all squads are looked at")
	var faces: Array[PlayerFace] = []
	for player in everybody:
		faces.append(PlayerFace.of(player.look, PlayerFace.YOUNG))
	var least := INF
	for i in faces.size():
		for j in i:
			least = minf(least, faces[i].difference(faces[j]))
	check(least >= PlayerFace.LEAST_DIFFERENCE, "nobody looks like anybody else (%.2f)" % least)
	check(PlayerFace.tell_apart(everybody) == 0, "so there is nothing to change")


func test_players_who_look_alike_are_told_apart() -> void:
	var players: Array[PlayerData] = []
	for i in 40:
		var player := PlayerData.new()
		# As in games saved before there were faces: many have the same look.
		player.look = i % 4 * PlayerLook.COUNT + 7
		players.append(player)
	check(PlayerFace.tell_apart(players) == 36, "all but the first of each look get a new face")
	var faces: Array[PlayerFace] = []
	for player in players:
		check(posmod(player.look, PlayerLook.COUNT) == 7, "skin and hair stay as they were")
		var face := PlayerFace.of(player.look, PlayerFace.YOUNG)
		check(not face.resembles(faces), "he looks like none of the others")
		faces.append(face)
	check(PlayerFace.tell_apart(players) == 0, "which is done once")


func test_a_face_is_always_the_same() -> void:
	var one := PlayerFace.of(1234567, 24.0)
	var again := PlayerFace.of(1234567, 24.0)
	check(one.difference(again) == 0.0 and one.shape == again.shape and one.skin == again.skin,
			"the same look has the same face")
	var older := PlayerFace.of(1234567, 34.0)
	for trait_name in PlayerFace.TRAITS:
		check(older.shape[trait_name] == one.shape[trait_name],
				"%s stays while he gets older" % trait_name)


func test_hair_turns_grey_from_thirty_on() -> void:
	for look: int in [31, 4711, 90210, 777777]:
		var before := 0.0
		for age in range(16, 30):
			check(PlayerFace.of(look, age).grey == 0.0, "no grey hair at %d" % age)
		for age in range(30, 36):
			var grey := PlayerFace.of(look, age).grey
			check(grey > before, "more of it is grey at %d than the year before" % age)
			before = grey
		check(before > 0.6, "at 35 most of it is (%.2f)" % before)
	check(PlayerFace.of(4711, 17.0).beard_parts == Vector3.ZERO, "nobody has a beard at 17")


func test_faces_are_made_in_the_background() -> void:
	var faces: Array[PlayerFace] = []
	for i in 12:
		faces.append(PlayerFace.of(PlayerLook.with_face(i, 5000 + i), 25.0))
	FaceMaker.prepare(faces)
	var before := Vector3.ZERO
	for face in faces:
		var head := FaceMaker.head(face)
		check(head != null and head == FaceMaker.head(face), "a head is made once")
		var tip := Vector3.ZERO
		for point: Vector3 in head.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if point.z < tip.z:
				tip = point
		check(tip.is_finite() and tip != before, "everybody has a nose of his own")
		check_between(tip.y, 1.58, 1.68, "height of the nose")
		before = tip
		var hair := FaceMaker.hair(face)
		check((hair == null) == (PlayerLook.hair_style(face.look) == PlayerMesh.Hair.BALD),
				"and hair unless he is bald")


func test_the_lids_lie_on_every_eye() -> void:
	# Whatever a face looks like, its lids lie on the balls of the eyes as those
	# of the head they are all made from do: neither off them nor deeper in.
	var head := PlayerMesh.file_mesh("head") as ArrayMesh
	var arrays := head.surface_get_arrays(0)
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for side: float in [-1.0, 1.0]:
		var should := _lids(arrays[Mesh.ARRAY_VERTEX], colours, side)
		check_near(should.y, 0.0131, 0.0002, "radius of an eye")
		for look in range(300, 340):
			var face := PlayerFace.of(PlayerLook.with_face(look, look), 34.0)
			var points: PackedVector3Array = \
					FaceMaker.head(face).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var are := _lids(points, colours, side)
			check(absf(are.x - should.x) < 0.0004 and absf(are.y - should.y) < 0.0001,
					"the lids of face %d are %.2f mm from where they should be"
					% [look, absf(are.x - should.x) * 1000.0])


## How near the skin comes to the middle of the eye on one side, and how large
## that eye is.
func _lids(points: PackedVector3Array, colours: PackedColorArray, side: float) -> Vector2:
	var eye := AABB()
	for i in points.size():
		if roundi(colours[i].r * 15.0) == 7 and points[i].x * side > 0.0:
			eye = eye.expand(points[i]) if eye.position != Vector3.ZERO \
					else AABB(points[i], Vector3.ZERO)
	# The ball is half a sphere, open at the back.
	var middle := Vector3(eye.get_center().x, eye.get_center().y, eye.end.z)
	var nearest := INF
	for i in points.size():
		if roundi(colours[i].r * 15.0) == 4:
			nearest = minf(nearest, points[i].distance_to(middle))
	return Vector2(nearest, eye.size.x / 2.0)


func test_standing_player_has_both_feet_on_the_ground() -> void:
	var view := _figure(false)
	var p := PlayerSim.new()
	for i in 60:
		view.show_player(Vector3(2.0, 0.0, 1.0), p.heading, p, DT)
	for side in 2:
		check(view.is_foot_planted(side), "foot %d carries him" % side)
		check_near(view.foot_position(side).y, PlayerMesh.ANKLE, 0.005, "ankle height %d" % side)
	check_between(view.joint_position(B.HIPS).y, 0.85, 1.0, "hips at standing height")
	check_between(view.foot_position(LEFT).distance_to(view.foot_position(RIGHT)), 0.12, 0.35,
			"feet apart")
	view.free()


func test_feet_do_not_slide_while_running() -> void:
	for speed: float in [1.2, 3.0, 5.0, 6.5, 8.0]:
		var view := _figure(false)
		var p := PlayerSim.new()
		p.heading = Vector3(0.6, 0.0, 0.8)
		p.velocity = p.heading * speed
		var planted_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
		var was_planted: Array[bool] = [false, false]
		var worst := 0.0
		var highest := 0.0
		for i in 300:
			p.position += p.velocity * DT
			view.show_player(p.position, p.heading, p, DT)
			for side in 2:
				var foot := view.ball_of_foot(side)
				# Walking, the heel is there first.
				var planted := view.is_foot_planted(side) and foot.y < 0.04
				if planted and not was_planted[side]:
					planted_at[side] = foot
				elif planted and i > 60:
					worst = maxf(worst, Vector2(foot.x - planted_at[side].x,
							foot.z - planted_at[side].z).length())
				elif not planted:
					highest = maxf(highest, view.foot_position(side).y - PlayerMesh.ANKLE)
				was_planted[side] = planted
		check(worst < 0.012, "a foot on the ground stays where it is at %.1f m/s (moved %.3f m)"
				% [speed, worst])
		check(highest > 0.04, "feet are lifted at %.1f m/s (%.3f m)" % [speed, highest])
		view.free()


func test_stride_gets_longer_and_quicker_with_speed() -> void:
	var last_length := 0.0
	var last_rate := 0.0
	for speed: float in [1.5, 3.5, 5.5, 7.5]:
		var view := _figure(false)
		var p := PlayerSim.new()
		p.velocity = p.heading * speed
		var steps := 0
		var was_planted: Array[bool] = [true, true]
		var seconds := 6.0
		for i in int(seconds / DT):
			p.position += p.velocity * DT
			view.show_player(p.position, p.heading, p, DT)
			for side in 2:
				var planted := view.is_foot_planted(side)
				if planted and not was_planted[side]:
					steps += 1
				was_planted[side] = planted
		var length := speed * seconds / steps
		var rate := steps / seconds
		check_between(length, 0.5, 2.0, "length of a step at %.1f m/s" % speed)
		check_between(rate, 1.8, 5.0, "steps a second at %.1f m/s" % speed)
		check(length > last_length, "longer steps at %.1f m/s" % speed)
		check(rate > last_rate, "quicker steps at %.1f m/s" % speed)
		check_between(view.stride_duty, 0.1, 0.7, "share of a step on the ground")
		last_length = length
		last_rate = rate
		view.free()


func test_kick_swings_the_kicking_leg_through() -> void:
	var view := _figure(false)
	var p := PlayerSim.new()
	p.heading = Vector3(1.0, 0.0, 0.0)
	for i in 30:
		view.show_player(Vector3.ZERO, p.heading, p, DT)
	view.play_kick(1.0)
	var furthest := 0.0
	var highest := 0.0
	for i in 30:
		view.show_player(Vector3.ZERO, p.heading, p, DT)
		_check_figure(view, "kick")
		for side in 2:
			var foot := view.foot_position(side)
			if foot.x > furthest:
				furthest = foot.x
				highest = foot.y
	check(furthest > 0.45, "the foot goes through in front of him (%.2f m)" % furthest)
	check(highest > 0.3, "and comes up (%.2f m)" % highest)
	for i in 40:
		view.show_player(Vector3.ZERO, p.heading, p, DT)
	for side in 2:
		check_near(view.foot_position(side).y, PlayerMesh.ANKLE, 0.01, "back on both feet")
		check(absf(view.foot_position(side).x) < 0.2, "under him again")
	view.free()


func test_slide_dive_and_fall_bring_him_down_and_up_again() -> void:
	for state: String in ["slide", "dive", "fall"]:
		var view := _figure(state == "dive")
		var p := PlayerSim.new()
		p.heading = Vector3(0.0, 0.0, 1.0)
		for i in 20:
			view.show_player(p.position, p.heading, p, DT)
		match state:
			"slide":
				p.velocity = p.heading * 5.0
				p.start_slide(p.heading)
			"dive":
				p.start_dive(Vector3(4.0, 0.0, 0.0))
			"fall":
				p.knock_down()
		var lowest := 2.0
		var frames := 0
		while p.is_busy() and frames < 300:
			p.step(DT)
			view.show_player(p.position, p.heading, p, DT)
			_check_figure(view, state)
			lowest = minf(lowest, view.joint_position(B.HIPS).y)
			frames += 1
		check(frames > 20, "a %s takes time (%d frames)" % [state, frames])
		check(lowest < 0.55, "his hips come down in a %s (%.2f m)" % [state, lowest])
		for i in 40:
			p.step(DT)
			view.show_player(p.position, p.heading, p, DT)
			_check_figure(view, "after " + state)
		check_between(view.joint_position(B.HIPS).y, 0.8, 1.0, "on his feet after a %s" % state)
		check_between(view.joint_position(B.HEAD).y, 1.3, 1.6, "head up after a %s" % state)
		view.free()


func test_goalkeeper_holds_the_ball_in_front_of_him_and_throws_it() -> void:
	var view := _figure(true)
	var p := PlayerSim.new()
	p.role = PlayerSim.Role.KEEPER
	p.heading = Vector3(1.0, 0.0, 0.0)
	var at := Vector3(-17.0, 0.0, 1.0)
	view.set_holding(true)
	for i in 40:
		view.show_player(at, p.heading, p, DT)
		_check_figure(view, "holding")
	var ball := view.held_ball_position() - at
	check_between(ball.x, 0.2, 0.5, "the ball is in front of him")
	check_between(ball.y, 0.9, 1.3, "at chest height")
	check_near(ball.z, 0.0, 0.05, "in the middle")
	view.set_holding(false)
	view.play_throw()
	var highest := 0.0
	for i in 30:
		view.show_player(at, p.heading, p, DT)
		_check_figure(view, "throw")
		highest = maxf(highest, view.held_ball_position().y)
	check(highest > 1.25, "an arm comes up to throw (%.2f m)" % highest)
	view.free()


func test_every_other_state_keeps_the_figure_whole() -> void:
	var view := _figure(false)
	var p := PlayerSim.new()
	for i in 30:
		view.show_player(p.position, p.heading, p, DT)
	var standing_head := view.joint_position(B.HEAD).y
	p.command.move = Vector3(1.0, 0.0, 0.3).normalized()
	p.command.sprint = true
	for i in 240:
		if i == 120:
			p.command.move = Vector3(-1.0, 0.0, 0.0)
		p.step(DT)
		view.show_player(p.position, p.heading, p, DT)
		_check_figure(view, "running and turning")

	p.stamina = 0.02
	p.command.move = Vector3.ZERO
	p.command.sprint = false
	for i in 240:
		p.step(DT)
		p.stamina = 0.02
		view.show_player(p.position, p.heading, p, DT)
		_check_figure(view, "exhausted")
	check(view.joint_position(B.HEAD).y < standing_head - 0.1,
			"a spent player bends over (%.2f m against %.2f m)"
			% [view.joint_position(B.HEAD).y, standing_head])

	p.stamina = 1.0
	view.play_celebration(2.0, true)
	var highest := 0.0
	for i in 120:
		view.show_player(p.position, p.heading, p, DT)
		_check_figure(view, "celebration")
		highest = maxf(highest, view.joint_position(B.FOREARM_L).y)
	check(highest > 1.6, "arms up after a goal (elbow at %.2f m)" % highest)

	p.sent_off = true
	p.velocity = Vector3.ZERO
	for i in 120:
		view.show_player(Vector3(3.2, 0.0, -14.2), Vector3(0.0, 0.0, 1.0), p, DT)
		_check_figure(view, "sent off")
	check(view.is_foot_planted(LEFT) and view.is_foot_planted(RIGHT), "sent off, he stands")
	check_between(view.joint_position(B.HIPS).y, 0.85, 1.0, "upright behind the fence")
	view.set_marker(true, Color.YELLOW)
	view.set_marker(false)
	view.free()


# --- helpers ----------------------------------------------------------------------

func _figure(keeper: bool) -> PlayerView:
	var view := PlayerView.new()
	view.setup(Color(0.8, 0.1, 0.1), Color.WHITE, 3, 10, keeper)
	return view


## The joints are where a body can have them: above the ground, near the
## player, and as far from each other as the bones are long.
func _check_figure(view: PlayerView, state: String) -> void:
	var worst_stretch := 0.0
	var lowest := 10.0
	var furthest := 0.0
	var finite := true
	for bone in B.COUNT:
		var joint := view.joint_position(bone)
		finite = finite and joint.is_finite()
		lowest = minf(lowest, joint.y)
		furthest = maxf(furthest, Vector2(joint.x - view.position.x,
				joint.z - view.position.z).length())
	for side in 2:
		var hip := view.joint_position(B.THIGH_L + side * 3)
		var knee := view.joint_position(B.SHIN_L + side * 3)
		var ankle := view.joint_position(B.FOOT_L + side * 3)
		var shoulder := view.joint_position(B.ARM_L + side * 2)
		var elbow := view.joint_position(B.FOREARM_L + side * 2)
		worst_stretch = maxf(worst_stretch, absf(hip.distance_to(knee) - PlayerMesh.THIGH))
		worst_stretch = maxf(worst_stretch, absf(knee.distance_to(ankle) - PlayerMesh.SHIN))
		worst_stretch = maxf(worst_stretch,
				absf(shoulder.distance_to(elbow) - PlayerMesh.UPPER_ARM))
	var whole := finite and worst_stretch < 0.002 and lowest > 0.02 and furthest < 1.5
	if not whole or checks % 50 == 0:
		check(whole, "%s: stretch %.4f, lowest joint %.3f, reach %.2f" % [
				state, worst_stretch, lowest, furthest])


func _vertices(part: MeshInstance3D) -> PackedVector3Array:
	var mesh := part.mesh as ArrayMesh
	var vertices := PackedVector3Array()
	for surface in mesh.get_surface_count():
		vertices.append_array(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	return vertices


## The vertices of the houses around a ground, built for this alone.
func _vertices_of(pitch: Pitch, ground: GroundData) -> PackedVector3Array:
	var view := StadiumView.new()
	view.build(pitch, ground)
	var vertices := _vertices(view.houses)
	view.free()
	return vertices


## True if some vertex of the part has this colour.
func _has_colour(part: MeshInstance3D, colour: Color) -> bool:
	var mesh := part.mesh as ArrayMesh
	var colours := PackedColorArray()
	for surface in mesh.get_surface_count():
		colours.append_array(mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR])
	for painted in colours:
		if absf(painted.r - colour.r) + absf(painted.g - colour.g) + absf(painted.b - colour.b) < 0.02:
			return true
	return false


func _inside_one(boxes: Array[SimCollider], point: Vector3, margin: float) -> bool:
	for box in boxes:
		if AABB(box.a, box.b - box.a).grow(margin).has_point(point):
			return true
	return false


## How far to the side (x) and up (y) of the middle of the picture a point
## is, in degrees.
func _degrees_off_axis(camera: Camera3D, point: Vector3) -> Vector2:
	var local := camera.basis.inverse() * (point - camera.position)
	return Vector2(rad_to_deg(atan2(local.x, -local.z)), rad_to_deg(atan2(local.y, -local.z)))


func test_bins_are_drawn_where_they_stand() -> void:
	var pitch := Pitch.new()
	pitch.bins = true
	pitch.fenced = false
	pitch.rebuild_colliders()
	check(pitch.colliders.size() == 4, "four bins and nothing else")
	var view := PitchView.new()
	view.build(pitch)
	check(view.nets == null and view.fence == null and view.fence_wire == null,
			"an open pitch with bins has neither nets nor a fence")
	view.strike_net(Vector3(20.0, 1.0, 0.0), Vector3(20.0, 0.0, 0.0))
	for collider in pitch.colliders:
		var tallest := 0.0
		var widest := 0.0
		for vertex in _vertices(view.goals):
			var away := Vector2(vertex.x - collider.a.x, vertex.z - collider.a.z).length()
			if away < 1.0:
				tallest = maxf(tallest, vertex.y)
				widest = maxf(widest, away)
		check_near(tallest, Pitch.BIN_HEIGHT, 0.04, "how high a bin is drawn")
		check_near(widest, Pitch.BIN_RADIUS, 0.04, "and how wide, with its handles")
	var usual := Pitch.new()
	view.build(usual)
	check(view.nets != null and view.fence != null, "building again brings goals and fence back")
	view.free()


func test_every_mast_of_a_lot_is_a_light() -> void:
	var lighting := MatchLighting.new()
	var ground := GroundData.new()
	ground.setting = GroundData.Setting.LOT
	ground.masts = false
	var before := -1.0
	for step in 7:
		ground.lights = step
		lighting.show_ground(ground, GroundData.Daytime.NIGHT)
		var shining := lighting.spots.filter(func(spot: SpotLight3D) -> bool: return spot.visible)
		check(shining.size() == mini(step, 4), "step %d has %d lights" % [step, shining.size()])
		check(lighting.floodlights() > before, "and is brighter than the one before")
		before = lighting.floodlights()
		for spot: SpotLight3D in shining:
			var down := -spot.transform.basis.z
			var meets := spot.position - down * (spot.position.y / down.y)
			check(absf(meets.x) < 5.0 and absf(meets.z) < 5.0, "each shines at the middle")
			check_near(spot.position.y, Seating.LAMP_HEIGHTS[step], 0.01, "from its lamp")
	check_near(before, 1.0, 0.001, "at last it is a stadium")
	lighting.show_ground(ground, GroundData.Daytime.DAY)
	check(lighting.masts_on() == 0.0 and not lighting.spots[0].visible, "by day they are off")
	lighting.show_ground(ground, GroundData.Daytime.EVENING)
	check(lighting.spots[3].visible and lighting.masts_on() < 1.0, "at dusk they help a little")
	lighting.show_ground(null, GroundData.Daytime.NIGHT)
	check(lighting.spots[0].light_cull_mask & MatchLighting.SURROUNDINGS_LAYER != 0
			and lighting.floodlights() == 1.0, "those of a cage reach the street")
	lighting.show_ground(ground, GroundData.Daytime.NIGHT)
	check(lighting.spots[0].light_cull_mask == MatchLighting.PITCH_LAYER,
			"and nothing of that is left at the next lot")
	lighting.free()


func test_the_masts_of_a_cage_light_it_from_its_corners() -> void:
	var lighting := MatchLighting.new()
	lighting.show_ground(GroundData.new(), GroundData.Daytime.NIGHT)
	var corners := {}
	for i in 4:
		var spot := lighting.spots[i]
		check(spot.visible and spot.shadow_enabled, "mast %d shines and casts shadows" % i)
		var down := -spot.transform.basis.z
		var meets := spot.position - down * (spot.position.y / down.y)
		check(absf(meets.x) < 5.0 and absf(meets.z) < 5.0, "at the middle of the pitch")
		corners[Vector2(signf(spot.position.x), signf(spot.position.z))] = true
	check(corners.size() == 4, "one from each corner")
	check(not lighting.key.shadow_enabled, "and the light from above casts none beside them")
	lighting.show_ground(GroundData.new(), GroundData.Daytime.DAY)
	check(not lighting.spots[0].visible and lighting.key.shadow_enabled, "by day the sun does it")
	var dark := GroundData.new()
	dark.masts = false
	lighting.show_ground(dark, GroundData.Daytime.NIGHT)
	check(not lighting.spots[0].visible and lighting.key.shadow_enabled,
			"a cage without masts is lit from above")
	lighting.free()
