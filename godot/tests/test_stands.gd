# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The stands, benches, kiosks and boards that are drawn: they have to be
## where Seating says that people sit, and cheap enough for old computers.

const FOLDER := "res://art/models/stands"
## What a complete ground may cost.
const MOST_TRIANGLES := 330000
const MOST_DRAWS := 40
const MOST_BYTES := 7 * 1024 * 1024


func test_people_sit_on_what_is_built() -> void:
	for kind in range(2, 2 * Seating.TIERS + 2):
		var reached := kind / 2
		var ground := _full(reached, kind % 2)
		var view := _build(ground)
		var solid := {}
		var off := 0
		var worst := 0.0
		for place in Seating.places(ground):
			if place.kind == Seating.Kind.STANDING:
				continue
			# Up to two tiers a seat is a plank or stands on the floor; what is
			# found from above is the one or the other.
			var bench := place.kind == Seating.Kind.BENCH
			var plank := bench or reached == 1
			# A little in front of the middle, where two planks may meet.
			var from := place.at * Vector3(0.0, 0.62 if plank else 0.3, 0.04)
			var names: PackedStringArray = ["Small"] if bench else PackedStringArray(
					[_node_of(place)])
			var height := _under(view, solid, names[0], from)
			var wanted := place.at.origin.y + (Seating.SEAT_HEIGHT if plank else 0.0)
			worst = maxf(worst, absf(height - wanted))
			off += int(absf(height - wanted) > 0.04)
		check(off == 0, "with %d tiers and shape %d every place is built (%d are not, up to %.2f m off)"
				% [reached, kind % 2, off, worst])
		view.free()


func test_every_seat_is_a_place() -> void:
	for shape: Seating.Shape in Seating.Shape.values():
		var ground := _full(3, shape)
		var view := _build(ground)
		var wanted := {}
		for place in Seating.places(ground):
			if place.kind == Seating.Kind.SEAT:
				wanted[place.at.origin.snappedf(0.01)] = place.at.basis.z
		var found := 0
		for seat in view.seats:
			var looks: Vector3 = wanted.get(seat.origin.snappedf(0.01), Vector3.ZERO)
			found += int(looks.dot(seat.basis.z) > 0.99)
		check(view.seats.size() == wanted.size() and found == wanted.size(),
				"a plastic seat for every place, looking at the pitch (%d of %d)"
				% [found, wanted.size()])
		view.free()


func test_a_stand_ends_where_no_corner_goes_on() -> void:
	# The north stand between corners that are higher and lower than each other:
	# its ends are there or not, and with them what stands beside them.
	for case: Array in [
			[1, 0, ["PlanksLeft", "PlanksRight", "PlanksBesideLeft", "PlanksBesideRight"]],
			[1, 1, []],
			[2, 0, ["SteelLeft", "SteelRight", "SteelBesideLeft", "SteelBesideRight"]],
			[2, 1, ["SteelLeft", "SteelRight"]],
			[2, 2, []],
			[3, 1, ["SteelLeft", "SteelRight", "UpperLeft", "UpperRight"]],
			[3, 2, ["UpperLeft", "UpperRight"]],
			[3, 3, []]]:
		var reached: int = case[0]
		var ground := _full(reached)
		ground.adverts = 0
		for key in Seating.CORNER_KEYS:
			ground.set(key, case[1])
		var view := _build(ground)
		var wanted := 0
		for look: String in [["Planks"], ["Steel"], ["Steel", "Upper"]][reached - 1]:
			wanted += 2 * _triangles(StandsView.model(look))
		if reached == Seating.TIERS:
			for i in 2:
				wanted += _triangles(StandsView.model(StandsView.foot_of(Seating.Stand.NORTH, i)))
		for part: String in case[2]:
			wanted += _triangles(StandsView.model(part))
		var built := _triangles((view.get_node("StandNorth") as MeshInstance3D).mesh)
		check(built == wanted, "%d tiers beside corners with %d (%d triangles, not %d)"
				% [reached, case[1], built, wanted])
		view.free()


func test_no_two_blocks_beside_each_other_look_the_same_outside() -> void:
	for side: Seating.Stand in Seating.Stand.values():
		for i in range(1, Seating.blocks(side).size()):
			check(StandsView.foot_of(side, i) != StandsView.foot_of(side, i - 1),
					"another door or poster behind the next block")


func test_the_teams_can_come_in() -> void:
	for kind in range(2, 2 * Seating.TIERS + 2):
		var view := _build(_full(kind / 2, kind % 2))
		var hits := 0
		for node in ["CornerNorthWest", "StandNorth", "StandWest", "Tunnel", "Kiosk"]:
			var part := view.get_node(node) as MeshInstance3D
			var solid := part.mesh.generate_triangle_mesh()
			var back := part.transform.affine_inverse()
			for across in 13:
				for up in 12:
					var at := Vector3(-22.98 + across * 2.36 / 12.0, 0.1 + up * 2.38 / 11.0, 0.0)
					var from := back * (at + Vector3(0.0, 0.0, -26.0))
					var to := back * (at + Vector3(0.0, 0.0, -13.25))
					hits += int(not solid.intersect_segment(from, to).is_empty())
		check(hits == 0, "nothing stands in the way in with %d tiers (%d hits)" % [kind / 2, hits])
		view.free()


func test_there_is_room_for_masts() -> void:
	# Between the corners of the cage and the first row of the corners.
	for kind in range(2, 2 * Seating.TIERS + 2):
		var view := _build(_full(kind / 2, kind % 2))
		var hits := 0
		for node: Node in view.get_children():
			if node is MultiMeshInstance3D or node.name == "KioskLight":
				continue
			var part := node as MeshInstance3D
			var solid := part.mesh.generate_triangle_mesh()
			var back := part.transform.affine_inverse()
			for i in 16:
				var corner := Vector2(-1.0 if i & 1 else 1.0, -1.0 if i & 2 else 1.0)
				var off := Vector2(-0.16 if i & 4 else 0.16, -0.16 if i & 8 else 0.16)
				var at := Vector3(corner.x * 23.9 + off.x, 0.0, corner.y * 13.9 + off.y)
				hits += int(not solid.intersect_segment(back * (at + Vector3.UP * 14.0),
						back * (at + Vector3.UP * 0.05)).is_empty())
		check(hits == 0, "a mast fits with %d tiers (%d hits)" % [kind / 2, hits])
		view.free()


func test_everything_keeps_to_its_room() -> void:
	var kiosk := Seating.KIOSK_SIZE
	for step in range(1, 4):
		var box := _size("Kiosk%d" % step)
		check(box.position.x >= -kiosk.x - 0.05 and box.end.x <= kiosk.x + 0.05
				and box.end.y <= kiosk.y + 0.4,
				"kiosk %d is no larger than its room (%s)" % [step, box])
		var bench := _size("Bench%d" % step)
		check_between(bench.size.x, Seating.BENCH_WIDTH - 0.1, Seating.BENCH_WIDTH + 0.1,
				"bench %d is as long as six people are wide" % step)
	for kind in range(1, StandsView.ADVERT_KINDS + 1):
		var board := StandsView.model("Advert%d" % kind).get_aabb()
		check(absf(board.size.x - Seating.ADVERT_SIZE.x) < 0.05
				and absf(board.size.y - Seating.ADVERT_SIZE.y) < 0.05,
				"board %d has its size" % kind)
	for kind in range(2, 2 * Seating.TIERS + 2):
		var view := _build(_full(kind / 2, kind % 2))
		var pitch := Pitch.new()
		var room := AABB(Vector3(-pitch.half_length, 0.05, -pitch.half_width),
				Vector3(pitch.half_length * 2.0, 20.0, pitch.half_width * 2.0))
		for node: Node in view.get_children():
			if node.name == "Small" or node.name == "KioskLight" or node is MultiMeshInstance3D:
				continue
			var inside := 0
			for point: Vector3 in (node as MeshInstance3D).mesh.surface_get_arrays(0)[
					Mesh.ARRAY_VERTEX]:
				inside += int(room.has_point((node as Node3D).transform * point))
			check(inside == 0, "%s stays off the pitch" % node.name)
		view.free()


func test_a_match_is_seen_over_the_south_stand() -> void:
	var ground := _full(3)
	var view := StandsView.new()
	view.build(ground, true)
	var over := _height(view, "South")
	check(over < 3.2, "nothing of the south stand is in front of the lens (%.1f m)" % over)
	check(_height(view, "North") > 7.0, "the stand opposite has its roof")
	var cut := view.get_node("CornerSouthEastCut") as Node3D
	var upper := view.get_node("CornerSouthEastUpper") as Node3D
	check(cut.visible and not upper.visible, "what is left of a corner has an end")
	view.set_in_match(false)
	check(_height(view, "South") > 7.0, "before a match the south stand is complete")
	check(upper.visible and not cut.visible, "and so are its corners")
	view.set_in_match(true)
	check(_height(view, "South") == over, "and is out of the way again when it begins")
	view.free()


func test_nothing_of_the_south_stand_is_in_the_picture() -> void:
	# Of all that is in it only how high and how far back it is matters: what
	# would come into the picture anywhere along the stand is too much.
	var outline := {}
	# Of its corners it matters where they are: the arms behind the goals may be
	# seen, as they are beside the pitch and not before it.
	var corners := {}
	for kind in range(2, 2 * Seating.TIERS + 2):
		var view := StandsView.new()
		view.build(_full(kind / 2, kind % 2), true)
		for node: Node in view.get_children():
			var corner := str(node.name).begins_with("CornerSouth")
			if not (corner or str(node.name).begins_with("StandSouth")) or not (node as Node3D).visible \
					or node is MultiMeshInstance3D:
				continue
			var points: PackedVector3Array = \
					(node as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for point in points:
				var at := (node as Node3D).transform * point
				if corner and at.z > 13.3:
					corners[at.snappedf(0.25)] = true
				elif not corner:
					outline[Vector2(at.z, at.y).snappedf(0.05)] = true
		view.free()
	for row: Vector2 in Seating.ROWS[0] + Seating.ROWS[1]:
		var seat := Seating.point(Seating.Stand.SOUTH, 0.0, row.y + 0.9, row.x + 0.3)
		outline[Vector2(seat.z, seat.y)] = true
	var pitch := Pitch.new()
	var fence := pitch.half_width + pitch.run_off
	var camera := CameraRig.new()
	var half := tan(deg_to_rad(camera.fov * 0.5))
	var seen := 0
	for z: float in [-pitch.half_width, -4.0, 0.0, 4.0, pitch.half_width]:
		for flight: Vector3 in [Vector3.ZERO, Vector3(0.0, 0.0, 22.0), Vector3(0.0, 0.0, -22.0),
				Vector3(18.0, 0.0, 0.0), Vector3(0.0, 9.0, 0.0)]:
			var ball := Vector3(0.0, 0.2, z)
			camera.snap_to(ball, pitch)
			for step in 40:
				ball += flight / 60.0
				ball.z = clampf(ball.z, -fence, fence)
				camera.follow(ball, pitch, 1.0 / 60.0)
				if step % 8 > 0:
					continue
				var back := camera.transform.affine_inverse()
				for spot: Vector2 in outline:
					var at := back * Vector3(camera.position.x, spot.y, spot.x)
					seen += int(at.z < 0.0 and absf(at.y) < -at.z * half)
	check(not outline.is_empty() and seen == 0,
			"wherever the ball is and whatever is built (%d points are in the picture)" % seen)
	seen = 0
	for x: float in [-pitch.half_length, -12.0, 12.0, pitch.half_length]:
		for z: float in [-pitch.half_width, 0.0, pitch.half_width]:
			camera.snap_to(Vector3(x, 0.2, z), pitch)
			var back := camera.transform.affine_inverse()
			for spot: Vector3 in corners:
				var at := back * spot
				seen += int(at.z < 0.0 and absf(at.y) < -at.z * half
						and absf(at.x) < -at.z * half * 16.0 / 9.0)
	check(not corners.is_empty() and seen == 0, "nor of its corners (%d points are)" % seen)
	camera.free()


func test_the_boards_are_those_of_the_ground() -> void:
	var ground := _full(1)
	var seen := {}
	for details in 60:
		ground.details = details
		var picked := StandsView.adverts(ground)
		check(picked == StandsView.adverts(ground), "the same boards every time")
		var different := {}
		for kind in picked:
			different[kind] = true
			seen[kind] = true
		check(different.size() == Seating.ADVERTS.size(), "no board is there twice")
	check(seen.size() == StandsView.ADVERT_KINDS, "every board is somewhere")
	ground.adverts = 3
	var three := StandsView.adverts(ground)
	ground.adverts = 4
	check(StandsView.adverts(ground).slice(0, 3) == three, "one more leaves the others alone")


func test_another_step_replaces_the_one_before() -> void:
	var view := _build(_full(3))
	var ground := _full(1)
	view.build(ground, false)
	check(view.seats.is_empty() and view.find_child("*South*Upper*", false, false) == null,
			"nothing is left of what was there")
	ground = _full(0)
	ground.side_benches = 0
	ground.kiosk = 0
	ground.adverts = 0
	view.build(ground, false)
	check(view.get_child_count() == 0, "an empty lot is empty")
	ground = _full(3)
	ground.setting = GroundData.Setting.CANAL
	view.build(ground, false)
	check(view.get_child_count() == 0, "and there is nothing anywhere else")
	view.set_lights(1.0, 1.0)
	view.free()


func test_a_complete_ground_is_cheap_enough() -> void:
	var view := _build(_full(3))
	var triangles := 0
	var draws := 0
	for node in view.get_children():
		# What closes a corner in a match is there instead of another part.
		if not (node as Node3D).visible:
			continue
		var copies := 1
		var mesh: Mesh
		if node is MultiMeshInstance3D:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
			copies = (node as MultiMeshInstance3D).multimesh.instance_count
		else:
			mesh = (node as MeshInstance3D).mesh
		for surface in mesh.get_surface_count():
			draws += 1
			var arrays := mesh.surface_get_arrays(surface)
			var points: int = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() \
					if arrays[Mesh.ARRAY_INDEX] != null \
					else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			triangles += points / 3 * copies
	print("  stands: %d triangles, %d draws" % [triangles, draws])
	check(triangles <= MOST_TRIANGLES, "%d triangles" % triangles)
	check(draws <= MOST_DRAWS, "%d draws" % draws)
	view.free()
	var bytes := 0
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension() in ["glb", "webp"]:
			bytes += FileAccess.get_file_as_bytes(FOLDER.path_join(file)).size()
	check(bytes > 0 and bytes <= MOST_BYTES, "the files are %d bytes" % bytes)


func _full(reached: int, shape := Seating.Shape.ANGULAR) -> GroundData:
	var ground := GroundData.new()
	ground.setting = GroundData.Setting.LOT
	for key in Seating.SIDE_KEYS:
		ground.set(key, reached)
	for key in Seating.CORNER_KEYS:
		ground.set(key, reached)
	ground.corner_shape = shape
	ground.side_benches = 3
	ground.kiosk = 3
	ground.adverts = Seating.ADVERTS.size()
	return ground


func _build(ground: GroundData) -> StandsView:
	var view := StandsView.new()
	view.build(ground, false)
	return view


## The room a part takes up, without the shade it lays on the ground.
func _size(part: String) -> AABB:
	var mesh := StandsView.model(part)
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


func _triangles(mesh: Mesh) -> int:
	return (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3


## The node that has the tier of a place.
func _node_of(place: Seating.Place) -> String:
	var node := (Seating.SIDE_KEYS[place.side] if place.corner < 0
			else Seating.CORNER_KEYS[place.corner]).to_pascal_case()
	var over := place.tier == Seating.TIERS and place.side == Seating.Stand.SOUTH
	return node + "Upper" if over else node


## How high what is under a point is, or a long way down if there is nothing.
func _under(view: StandsView, solid: Dictionary, node: String, from: Vector3) -> float:
	var part := view.get_node(node) as MeshInstance3D
	if not solid.has(node):
		solid[node] = part.mesh.generate_triangle_mesh()
	var back := part.transform.affine_inverse()
	var hit: Dictionary = (solid[node] as TriangleMesh).intersect_ray(back * from,
			back.basis * Vector3.DOWN)
	return (part.transform * (hit["position"] as Vector3)).y if not hit.is_empty() else -100.0


## How high what is shown of a side reaches.
func _height(view: StandsView, side: String) -> float:
	var top := 0.0
	for node: Node in view.get_children():
		if (node as Node3D).visible and str(node.name).begins_with("Stand" + side):
			top = maxf(top, ((node as Node3D).transform
					* (node as GeometryInstance3D).get_aabb()).end.y)
	return top
