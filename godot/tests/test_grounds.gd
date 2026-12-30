# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Grounds: what a ground is as data, the grounds that come with the game,
## the ones people build themselves, and that a match always finds a ground
## to be played at.

const TEST_FOLDER := "user://test_grounds"


func _empty_test_folder() -> void:
	var folder := DirAccess.open(TEST_FOLDER)
	if folder == null:
		return
	for file in folder.get_files():
		folder.remove(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FOLDER))


func _write(file: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_FOLDER))
	var written := FileAccess.open(TEST_FOLDER.path_join(file), FileAccess.WRITE)
	written.store_string(text)
	written.close()


## A database that keeps what is saved in the folder of the tests.
func _database() -> GroundDatabase:
	var database := GroundDatabase.new()
	database.user_folder = TEST_FOLDER
	database.load_user_grounds()
	return database


func _own_ground(name: String) -> GroundData:
	var ground := GroundData.new()
	ground.id = GroundDatabase.make_id(name)
	ground.name = name
	ground.built_in = false
	return ground


func _vertices(part: MeshInstance3D) -> int:
	var mesh := part.mesh as ArrayMesh
	if mesh == null or mesh.get_surface_count() == 0:
		return 0
	return (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()


func _triangles(part: MeshInstance3D) -> int:
	var mesh := part.mesh as ArrayMesh
	if mesh == null or mesh.get_surface_count() == 0:
		return 0
	var count := 0
	for surface in mesh.get_surface_count():
		count += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


func _check_box(part: MeshInstance3D, from: Vector3, to: Vector3, what: String) -> void:
	var box := part.mesh.get_aabb()
	check(box.position.distance_to(from) < 0.01 and box.end.distance_to(to) < 0.01,
			"%s reach from %s to %s (%s to %s)" % [what, from, to, box.position, box.end])


func test_a_ground_comes_back_from_a_file_as_it_went_in() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 30:
		var ground := _own_ground("Ground %d" % i)
		ground.randomise(rng)
		check(ground.problem() == "", "ground %d can be played at (%s)" % [i, ground.problem()])
		var text := JSON.stringify(ground.to_dict())
		var back := GroundData.from_dict(JSON.parse_string(text))
		check(back.id == ground.id and back.name == ground.name, "ground %d keeps its name" % i)
		check(back.differences(ground).is_empty(),
				"ground %d keeps its looks (%s)" % [i, back.differences(ground)])
		check(JSON.stringify(back.to_dict()) == text, "and is written the same again")


func test_every_property_is_written_and_read() -> void:
	var usual := GroundData.new()
	var written := usual.to_dict()
	check(written.has("id") and written.has("name"), "the id and the name are written")
	check(GroundData.FIELDS.size() == 40, "a ground has 40 properties")
	for field in GroundData.FIELDS:
		var key: String = field["key"]
		check(written.has(key), "%s is written" % key)
		check(usual.get(key) != null, "%s is a property of a ground" % key)
		var changed := _own_ground("Changed")
		match field["kind"]:
			GroundData.Kind.CHOICE:
				changed.set(key, (field["keys"] as PackedStringArray).size() - 1)
			GroundData.Kind.COLOUR:
				changed.set(key, Color("ff00ff"))
			GroundData.Kind.AMOUNT:
				changed.set(key, float(field["low"]) + float(field["step"]))
			GroundData.Kind.SWITCH:
				changed.set(key, not usual.get(key))
			GroundData.Kind.NUMBER:
				changed.set(key, int(field["high"]))
		check(changed.differences(usual) == [key], "changing %s changes that and nothing else" % key)
		var back := GroundData.from_dict(JSON.parse_string(JSON.stringify(changed.to_dict())))
		check(back.differences(changed).is_empty(), "%s comes back from a file" % key)
		check(changed.copy().looks_like(changed), "and is in a copy")


func test_nonsense_in_a_file_is_passed_over() -> void:
	var usual := GroundData.new()
	var read := GroundData.from_dict({
		"id": 12, "name": ["a", "list"], "surface": "lava", "colour": "not a colour",
		"second_colour": 7, "pattern": 99, "stripe_width": "wide", "wear": NAN,
		"line_colour": null, "goal_colour": [], "setting": -3, "houses": 2.5, "landmark": {},
		"tree_kind": true, "trees": INF, "cars": [], "benches": "a few", "masts": "yes",
		"time_of_day": "noon", "details": "many", "something_else": true})
	check(read.id == "" and read.name == "", "an id or a name that is no text is none")
	check(read.differences(usual).is_empty(),
			"whatever makes no sense is left as it usually is (%s)" % [read.differences(usual)])
	check(read.problem() != "", "and a ground without a name cannot be played at")
	check(GroundData.from_dict({}).looks_like(usual), "nothing at all makes the usual ground")

	var far_out := GroundData.from_dict({"id": "far-out", "name": "Far Out", "trees": 40.0,
			"cars": -3, "wear": 7, "stripe_width": 1000, "details": 100000})
	check(far_out.trees == 1.0 and far_out.cars == 0.0 and far_out.wear == 1.0
			and far_out.stripe_width == 8.0 and far_out.details == GroundData.SEEDS,
			"numbers that are out of range are brought back into it")
	check(far_out.problem() == "", "and the ground can be played at")
	check(GroundData.from_dict({"name": "  %s  " % "x".repeat(80)}).name.length()
			== GroundData.MAX_NAME_LENGTH, "a name that is too long is cut")
	var loose := GroundData.from_dict({"surface": " Court ", "setting": 3, "colour": "#3366cc"})
	check(loose.surface == GroundData.PitchSurface.COURT, "a choice is read whatever its letters")
	check(loose.setting == GroundData.Setting.HARBOUR, "or by its number")
	check(loose.colour.is_equal_approx(Color("3366cc")), "and a colour as it is written on the web")

	var wrong := _own_ground("Wrong")
	check(wrong.problem() == "", "the usual ground is in order")
	wrong.trees = 3.0
	check(wrong.problem() != "", "an amount out of range is a problem")
	wrong.trees = 0.5
	wrong.set("setting", 99)
	check(wrong.problem() != "", "so is a choice there is not")
	wrong.set("setting", 0)
	wrong.name = "x".repeat(GroundData.MAX_NAME_LENGTH + 1)
	check(wrong.problem() != "", "and a name that is too long")


func test_the_game_comes_with_a_home_ground_for_every_team() -> void:
	var grounds := GroundDatabase.built_in_grounds()
	check(grounds.size() == 34, "thirty-two home grounds and the two that belong to nobody")
	var ids := {}
	var names := {}
	for ground in grounds:
		ids[ground.id] = true
		names[ground.name] = true
		check(ground.problem() == "", "%s can be played at (%s)" % [ground.name, ground.problem()])
		check(ground.id == GroundDatabase.make_id(ground.name),
				"%s: the id is made from the name" % ground.name)
		check(ground.built_in and GroundDatabase.is_of_the_game(ground.id),
				"%s is a ground of the game" % ground.name)
	check(ids.size() == 34 and names.size() == 34, "ids and names are all different")

	var database := GroundDatabase.new()
	var homes := {}
	for team in TeamDatabase.built_in_teams():
		var home := database.find(team.ground)
		check(home != null, "%s names a ground there is (%s)" % [team.name, team.ground])
		if home == null:
			continue
		check(home.name == team.home, "%s are at home at %s" % [team.name, team.home])
		check(home.id != GroundDatabase.DEFAULT_ID, "%s have a ground of their own" % team.name)
		check(database.home_of(team) == home, "and that is where their matches are played")
		homes[home.id] = true
	check(homes.size() == 32, "no two teams share a ground")
	var nobodys := database.default_ground()
	check(nobodys.id == GroundDatabase.DEFAULT_ID and not homes.has(nobodys.id),
			"one ground belongs to nobody")
	check(nobodys.looks_like(GroundData.new()), "and it is the place the game always had")


func test_the_grounds_are_the_same_every_time() -> void:
	var first := GroundDatabase.built_in_grounds()
	var second := GroundDatabase.built_in_grounds()
	var same := true
	for i in first.size():
		if JSON.stringify(first[i].to_dict()) != JSON.stringify(second[i].to_dict()):
			same = false
	check(same, "two calls make identical grounds")
	check(first[0] != second[0], "but not the same objects")


func test_no_two_home_grounds_look_alike() -> void:
	var grounds := GroundDatabase.built_in_grounds()
	var settings := {}
	var surfaces := {}
	for i in grounds.size():
		var one := grounds[i]
		settings[one.setting] = true
		surfaces[one.surface] = true
		for j in range(i + 1, grounds.size()):
			var other := grounds[j]
			var differing := one.differences(other)
			check(differing.size() >= 5, "%s and %s differ in a lot (%s)"
					% [one.name, other.name, differing])
			# What is seen first: where it is, what is played on, in which colour.
			check(one.setting != other.setting or one.surface != other.surface
					or TeamData.colour_distance(one.colour, other.colour) > 0.12,
					"%s and %s are told apart at a glance" % [one.name, other.name])
			# Two places of the same kind are not laid out alike either.
			if one.setting == other.setting:
				check(one.details != other.details and (one.houses != other.houses
						or one.landmark != other.landmark or one.tree_kind != other.tree_kind),
						"%s and %s differ in what stands around" % [one.name, other.name])
	check(settings.size() == GroundData.SETTING_KEYS.size(),
			"every kind of surroundings is somebody's home (%d)" % settings.size())
	check(surfaces.size() == GroundData.SURFACE_KEYS.size(),
			"and every surface is played on (%d)" % surfaces.size())


func test_every_ground_is_built_without_a_window() -> void:
	var pitch := Pitch.new()
	var stadium := StadiumView.new()
	var cage := PitchView.new()
	var lighting := MatchLighting.new()
	var built := {}
	var others := 0
	for ground in GroundDatabase.built_in_grounds():
		ground.lay_out(pitch)
		stadium.build(pitch, ground)
		cage.build(pitch, ground)
		lighting.show_ground(ground)
		var sizes: Array[int] = [_vertices(stadium.houses), _vertices(stadium.props),
				_vertices(stadium.leaves), _vertices(stadium.pools)]
		var made := stadium.models != null
		# What was made in Blender is not in these meshes.
		if not made:
			built[str(sizes)] = true
			others += 1
		check(made == [GroundData.Setting.HARBOUR, GroundData.Setting.CANAL,
				GroundData.Setting.TERRACES, GroundData.Setting.LOT].has(ground.setting),
				"%s has models made in Blender if it is a harbour, a canal, terraced houses"
				% ground.name + " or an empty lot")
		check(made or (sizes[0] > 2000 and sizes[1] > 2000),
				"%s has houses and things around it (%s vertices)" % [ground.name, sizes])
		check(stadium.get_child_count() == 5 + int(made) + int(ground.masts),
				"%s is drawn with five meshes around the cage, and one for the glow of its masts"
				% ground.name)
		var netted := pitch.netted and not pitch.bins and ground.has_nets()
		var wired := pitch.fenced and pitch.fence_height > PitchView.BOARD_HEIGHT + 0.1
		var parts := 2 + int(pitch.fenced)
		for there: bool in [netted, pitch.fenced, wired, ground.lines == GroundData.Lines.ROPE]:
			parts += 1 if there else 0
		check(cage.get_child_count() == parts and (cage.nets != null) == netted
				and (cage.fence == null) != pitch.fenced,
				"and what is on its pitch with %d" % parts)
		var triangles := _triangles(stadium.houses) + _triangles(stadium.props) \
				+ _triangles(stadium.leaves) + _triangles(stadium.pools)
		check(triangles <= 36000, "%s is not heavy (%d triangles)" % [ground.name, triangles])
		check(stadium.patch_count() <= StadiumView.MAX_PATCHES,
				"%s has no more patches of ground than there is room for" % ground.name)
		check(int(lighting.time_of_day) == int(ground.time_of_day) and lighting.masts == ground.masts,
				"%s is lit as it usually is" % ground.name)
	check(others == 13 and built.size() == others,
			"no two of the grounds built in code are alike (%d of %d)" % [built.size(), others])
	stadium.free()
	cage.free()
	lighting.free()


func test_a_ground_is_built_the_same_every_time() -> void:
	var pitch := Pitch.new()
	var ground := GroundDatabase.new().find("parkside")
	var first := StadiumView.new()
	first.build(pitch, ground)
	var second := StadiumView.new()
	second.build(pitch, GroundDatabase.new().find("old-market"))
	second.build(pitch, ground.copy())
	var same := true
	for part: String in ["houses", "props", "leaves", "pools"]:
		var one := (first.get(part) as MeshInstance3D).mesh.surface_get_arrays(0)
		var other := (second.get(part) as MeshInstance3D).mesh.surface_get_arrays(0)
		if one[Mesh.ARRAY_VERTEX] != other[Mesh.ARRAY_VERTEX] \
				or one[Mesh.ARRAY_COLOR] != other[Mesh.ARRAY_COLOR]:
			same = false
	check(same, "the same ground makes the same place, whatever stood there before")
	var other_details := ground.copy()
	other_details.details += 1
	second.build(pitch, other_details)
	check((first.props.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			!= (second.props.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array),
			"other details make another place of the same kind")
	# A place made in Blender: its trees, cars and benches.
	var canal := GroundDatabase.new().find("canalside")
	first.build(pitch, canal)
	second.build(pitch, canal.copy())
	check(first.models.standing() == second.models.standing(), "and so does one made in Blender")
	other_details = canal.copy()
	other_details.details += 1
	second.build(pitch, other_details)
	check(first.models.standing() != second.models.standing(), "where other details change it too")
	first.free()
	second.free()


func test_the_usual_ground_is_built_as_the_game_always_built_it() -> void:
	var pitch := Pitch.new()
	var grounds: Array[GroundData] = [null, GroundData.new(),
			GroundDatabase.new().default_ground()]
	for ground in grounds:
		var stadium := StadiumView.new()
		stadium.build(pitch, ground)
		var sizes: Array[int] = [_vertices(stadium.houses), _vertices(stadium.props),
				_vertices(stadium.leaves), _vertices(stadium.pools)]
		check(sizes == [25780, 10572, 7248, 64], "the neighbourhood has its vertices (%s)" % [sizes])
		_check_box(stadium.houses, Vector3(-130.15, 0.0, -78.713), Vector3(130.15, 27.4, 60.15),
				"the houses")
		_check_box(stadium.props, Vector3(-60.15, -0.0212, -29.26), Vector3(52.15, 7.4095, 14.6998),
				"the things in the street")
		_check_box(stadium.leaves, Vector3(-53.677, 0.0, -31.1508), Vector3(45.4099, 5.4013, 18.2),
				"the leaves")
		check(stadium.patch_count() == 8 and stadium.streets == [true, true, true, true]
				and stadium.ground_drop == 0.0, "eight lawns, and a street on every side")
		var cage := PitchView.new()
		cage.build(pitch, ground)
		sizes = [_triangles(cage.goals), _triangles(cage.nets), _triangles(cage.fence),
				_triangles(cage.fence_wire)]
		check(sizes[0] > 4000 and sizes[1] > 4000 and sizes[2] > 20000 and sizes[3] == 6
				and sizes[0] + sizes[1] + sizes[2] < 80000, "the cage is all there (%s)" % [sizes])
		_check_box(cage.fence, Vector3(-23.2, -0.02, -13.2), Vector3(23.2, 4.056, 13.2), "the fence")
		var turf := cage.turf.material_override as ShaderMaterial
		check(turf.shader == PitchView.TURF_SHADER
				and turf.get_shader_parameter("pattern") == GroundData.Pattern.ACROSS
				and is_equal_approx(turf.get_shader_parameter("stripe_width"), 4.0)
				and (turf.get_shader_parameter("colour_a") as Color).is_equal_approx(
				Color(0.36, 0.6, 0.28)), "striped turf in its green")
		stadium.free()
		cage.free()


func test_grounds_people_build_are_kept_in_their_folder() -> void:
	_empty_test_folder()
	var database := _database()
	check(database.grounds.size() == 34, "a folder that is not there is no ground and no harm")
	var own := _own_ground("Tin Yard")
	own.setting = GroundData.Setting.YARD
	own.colour = Color("c9703f")
	check(database.save_user_ground(own) == "", "a ground can be saved")
	check(FileAccess.file_exists(TEST_FOLDER.path_join("tin-yard.json")), "in a file of its own")
	check(database.find("tin-yard") == own and database.grounds.size() == 35,
			"and is one of the grounds from then on")

	var again := _database()
	var read := again.find("tin-yard")
	check(read != null and read.name == "Tin Yard" and read.looks_like(own),
			"it is there when the game starts the next time")
	check(read != null and not read.built_in and not GroundDatabase.is_of_the_game(read.id),
			"as one of the player's own")
	check(again.free_id("Tin Yard") == "tin-yard-2", "another one of that name gets another id")
	check(again.free_id("Old Harbour") == "old-harbour-2", "so does one named after a ground")
	check(again.free_id("New Place") == "new-place" and again.free_id("?!") == "ground",
			"and a name nobody has is its own id, as far as it has letters")

	own.surface = GroundData.PitchSurface.ASH
	check(again.save_user_ground(own) == "" and again.grounds.size() == 35,
			"saving it again takes the place of what was saved")
	check(_database().find("tin-yard").surface == GroundData.PitchSurface.ASH,
			"with what was changed")
	var nameless := _own_ground("Nameless")
	nameless.name = "  "
	check(again.save_user_ground(nameless) != "" and again.find("nameless") == null,
			"a ground that cannot be played at is not saved")

	again.delete_user_ground("tin-yard")
	check(again.find("tin-yard") == null and again.grounds.size() == 34, "a ground can be deleted")
	check(not FileAccess.file_exists(TEST_FOLDER.path_join("tin-yard.json")), "with its file")
	again.delete_user_ground("never-there")
	check(again.grounds.size() == 34, "deleting what is not there changes nothing")
	_empty_test_folder()


func test_a_damaged_file_costs_only_its_own_ground() -> void:
	_empty_test_folder()
	var good := _own_ground("Good One")
	good.setting = GroundData.Setting.PARK
	_write("good-one.json", JSON.stringify(good.to_dict()))
	_write("broken.json", "{ this is not what a ground looks like")
	_write("list.json", "[1, 2, 3]")
	_write("empty.json", "")
	_write("nameless.json", JSON.stringify({"id": "nameless", "surface": "ash"}))
	_write("notes.txt", JSON.stringify(_own_ground("Notes").to_dict()))
	_write("odd.json", JSON.stringify({"id": "odd", "name": "Odd", "surface": "lava",
			"trees": 99, "setting": "canal"}))
	_write("old-harbour.json", JSON.stringify({"id": "old-harbour", "name": "Mine Now",
			"surface": "ash"}))
	var database := _database()
	check(database.grounds.size() == 36, "two of the files are grounds (%d grounds)"
			% database.grounds.size())
	var read := database.find("good-one")
	check(read != null and read.setting == GroundData.Setting.PARK, "the good one is read")
	var odd := database.find("odd")
	check(odd != null and odd.surface == GroundData.PitchSurface.TURF and odd.trees == 1.0
			and odd.setting == GroundData.Setting.CANAL,
			"of the odd one what makes sense is taken and the rest is as usual")
	check(database.find("nameless") == null and database.find("notes") == null,
			"a ground without a name and a file that is not one are passed over")
	var harbour := database.find("old-harbour")
	check(harbour.name == "Old Harbour" and harbour.built_in
			and harbour.looks_like(GroundDatabase.built_in_grounds()[0]),
			"a file cannot take the place of a ground of the game")
	var reasons := {}
	for entry in database.refused:
		reasons[entry["file"]] = entry["reason"]
	check(reasons.size() == 5 and reasons.get("broken.json") == SavedFolder.UNREADABLE
			and reasons.get("old-harbour.json") == "A ground of the game has this id."
			and reasons.get("nameless.json") == GroundData.from_dict({"id": "nameless"}).problem(),
			"what is passed over is named, with the reason (%s)" % [reasons])
	_empty_test_folder()


func test_a_ground_stays_in_the_file_it_came_from() -> void:
	_empty_test_folder()
	_write("from a friend.json", JSON.stringify(_own_ground("Tin Yard").to_dict()))
	_write("second.json", JSON.stringify(_own_ground("Tin Yard").to_dict()))
	var database := _database()
	check(database.grounds.size() == 36 and database.find("tin-yard-2") != null,
			"two files with the same id are two grounds")
	var ground := database.find("tin-yard").copy()
	ground.name = "Iron Yard"
	check(database.save_user_ground(ground) == ""
			and DirAccess.get_files_at(TEST_FOLDER).size() == 2
			and _database().find("tin-yard").name == "Iron Yard",
			"a ground is saved to the file it came from")
	check(database.delete_user_ground("tin-yard") == ""
			and DirAccess.get_files_at(TEST_FOLDER) == PackedStringArray(["second.json"]),
			"and deleted with it, and with no other")
	var con := _own_ground("Con")
	check(database.save_user_ground(con) == "" and _database().find("con") != null,
			"a ground can have a name that Windows has no files for")
	_empty_test_folder()


func test_the_grounds_of_the_game_cannot_be_changed() -> void:
	_empty_test_folder()
	var database := _database()
	var changed := database.find("canalside").copy()
	changed.surface = GroundData.PitchSurface.ASPHALT
	check(changed.id == "canalside", "a copy keeps the id unless it is given another")
	check(database.save_user_ground(changed) != "", "a ground of the game cannot be saved over")
	check(database.find("canalside").surface != GroundData.PitchSurface.ASPHALT
			and not FileAccess.file_exists(TEST_FOLDER.path_join("canalside.json")),
			"it stays as it is, and no file is written")
	database.delete_user_ground("canalside")
	check(database.find("canalside") != null and database.grounds.size() == 34,
			"nor can it be deleted")
	var own := database.find("canalside").copy(database.free_id("Canalside"), "Canalside 2")
	own.surface = GroundData.PitchSurface.ASPHALT
	check(database.save_user_ground(own) == "" and database.find("canalside-2") == own,
			"but a copy with an id of its own is the player's to change")
	_empty_test_folder()


func test_a_match_always_finds_a_ground() -> void:
	_empty_test_folder()
	var database := _database()
	var teams := TeamDatabase.new()
	var setup := MatchSetup.new(teams.teams[0], teams.teams[1])
	check(setup.place(database) == database.find(teams.teams[0].ground),
			"a match is played at the home team's ground")
	check(MatchSetup.new(teams.teams[1], teams.teams[0]).place(database)
			== database.find(teams.teams[1].ground), "whoever that is")
	setup.ground = database.find("old-market")
	check(setup.place(database).id == "old-market", "or at the ground that was chosen")

	var own := _own_ground("Tin Yard")
	check(database.save_user_ground(own) == "", "a ground of one's own can be saved")
	var visitors := TeamData.from_dict(teams.teams[2].to_dict())
	visitors.ground = "tin-yard"
	check(TeamData.from_dict(visitors.to_dict()).ground == "tin-yard",
			"a team keeps the ground it names in its file")
	check(MatchSetup.new(visitors, teams.teams[0]).place(database) == own,
			"a team can be at home at a ground somebody built")
	database.delete_user_ground("tin-yard")
	var homeless := MatchSetup.new(visitors, teams.teams[0])
	check(homeless.place(database).id == GroundDatabase.DEFAULT_ID,
			"when that ground is gone, the match is played at the one that belongs to nobody")
	visitors.ground = ""
	check(homeless.place(database).id == GroundDatabase.DEFAULT_ID, "also for a team that names none")
	check(TeamData.from_dict({"name": "Old File"}).ground == "",
			"a team file from before there were grounds names none")
	var empty := MatchSetup.new()
	empty.teams.clear()
	check(empty.place(database).id == GroundDatabase.DEFAULT_ID, "and for a match without teams")
	database.grounds.clear()
	check(homeless.place(database) != null and homeless.place(database).problem() == "",
			"even a database without a single ground has one to play at")
	_empty_test_folder()


func test_a_match_is_played_at_the_time_that_is_usual_or_was_chosen() -> void:
	check(GroundData.TIME_KEYS.size() == 3
			and int(GroundData.Daytime.DAY) == int(MatchLighting.TimeOfDay.DAY)
			and int(GroundData.Daytime.EVENING) == int(MatchLighting.TimeOfDay.EVENING)
			and int(GroundData.Daytime.NIGHT) == int(MatchLighting.TimeOfDay.NIGHT),
			"a ground and the light count the times of day alike")
	for i in GroundData.TIME_KEYS.size():
		check(int(MatchLighting.time_from_name(GroundData.TIME_KEYS[i])) == i,
				"and call them alike (%s)" % GroundData.TIME_KEYS[i])
	var database := GroundDatabase.new()
	var teams := TeamDatabase.new()
	var setup := MatchSetup.new(teams.teams[0], teams.teams[1])
	var night := database.find("the-underpass")
	check(night.time_of_day == GroundData.Daytime.NIGHT, "the underpass is played at by night")
	check(setup.time_at(night) == GroundData.Daytime.NIGHT, "so a match there is, as a rule")
	setup.time_of_day = GroundData.Daytime.DAY
	check(setup.time_at(night) == GroundData.Daytime.DAY, "unless another time was chosen")
	for nonsense: int in [-1, -7, 3, 99]:
		setup.time_of_day = nonsense
		check(setup.time_at(night) == GroundData.Daytime.NIGHT,
				"a time there is not (%d) is the usual one" % nonsense)
	var lighting := MatchLighting.new()
	lighting.show_ground(night)
	check(lighting.time_of_day == MatchLighting.TimeOfDay.NIGHT, "the light takes a ground's time")
	lighting.show_ground(night, GroundData.Daytime.EVENING)
	check(lighting.time_of_day == MatchLighting.TimeOfDay.EVENING, "or the one it is given")
	lighting.show_ground(null)
	check(lighting.time_of_day == MatchLighting.TimeOfDay.DAY and lighting.masts,
			"and without a ground it is day under the masts")
	lighting.free()


func test_a_place_made_by_chance_can_be_played_at() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var pitch := Pitch.new()
	var stadium := StadiumView.new()
	var ground := _own_ground("By Chance")
	var settings := {}
	for i in 60:
		ground.randomise(rng)
		settings[ground.setting] = true
		check(ground.problem() == "" and ground.name == "By Chance" and ground.id == "by-chance",
				"draw %d is a ground, and still the same one (%s)" % [i, ground.problem()])
		if i % 5 == 0:
			stadium.build(pitch, ground)
			var triangles := _triangles(stadium.houses) + _triangles(stadium.props) \
					+ _triangles(stadium.leaves) + _triangles(stadium.pools)
			check((triangles > 3000 or stadium.models != null) and triangles <= 40000,
					"draw %d is built (%d triangles)" % [i, triangles])
	check(settings.size() >= 9, "chance gets around (%d kinds of surroundings)" % settings.size())
	stadium.free()
