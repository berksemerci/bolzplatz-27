# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The scoreboard at an empty lot: that each of its steps shows how the match
## stands, that it is where Seating says, and that it costs little.

const FOLDER := "res://art/models/scoreboard"
const MOST_TRIANGLES := 12000
const MOST_DRAWS := 3
const MOST_BYTES := 1024 * 1024


func _ground(step: int, tiers := 0) -> GroundData:
	var ground := GroundData.new()
	ground.setting = GroundData.Setting.LOT
	ground.stand_north = tiers
	ground.scoreboard = step
	return ground


func _board(step: int, tiers := 0, names: Array[String] = ["HAR", "GAS"]) -> ScoreboardView:
	var view := ScoreboardView.new()
	view.build(_ground(step, tiers), names)
	return view


## What the chalk or the plates say: now, or before the last change.
func _says(view: ScoreboardView, which := "shown") -> Vector4i:
	return view._face.get_shader_parameter(which)


## Reads a large figure from the lamps, or -1 if there is none.
func _figure_at(view: ScoreboardView, x: int) -> int:
	var size := LampLetters.FIGURE_SIZE
	var seen := view._field.get_region(Rect2i(Vector2i(x, ScoreboardView.FIELD_SCORE), size))
	for figure in 10:
		var wanted := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		LampLetters.write_figure(wanted, figure, Vector2i.ZERO,
				Color(ScoreboardView.SCORE_LIGHT, 1.0))
		if _same_lamps(seen, wanted):
			return figure
	return -1


func _same_lamps(one: Image, other: Image) -> bool:
	for y in one.get_height():
		for x in one.get_width():
			if (one.get_pixel(x, y).r > 0.1) != (other.get_pixel(x, y).r > 0.1):
				return false
	return true


## The goals of a team as the lamps show them.
func _lamps_say(view: ScoreboardView, team: int) -> int:
	var middle := ScoreboardView.FIELD_TEAM if team == 0 \
			else ScoreboardView.FIELD_LAMPS.x - ScoreboardView.FIELD_TEAM
	var wide := LampLetters.FIGURE_SIZE.x
	var one := _figure_at(view, middle - wide / 2)
	if one >= 0:
		return one
	var tens := _figure_at(view, middle - (2 * wide + 3) / 2)
	var ones := _figure_at(view, middle - (2 * wide + 3) / 2 + wide + 3)
	return tens * 10 + ones if tens >= 0 and ones >= 0 else -1


func test_a_goal_is_shown_at_every_step() -> void:
	for step in range(1, 4):
		var view := _board(step)
		check(_says(view) == Vector4i(-1, 0, -1, 0) and not view.is_moving(),
				"board %d begins without a goal, and still" % step)
		view.show_score(0, 0, 12)
		check(not view.is_moving(), "a minute moves nothing")
		view.show_score(1, 0, 12)
		check(_says(view) == Vector4i(-1, 1, -1, 0), "board %d shows one to nil" % step)
		check(_says(view, "before") == Vector4i(-1, 0, -1, 0), "and knows what was there")
		check(view.is_moving(), "it takes a moment")
		view._process(0.2)
		var turned: Vector4 = view._face.get_shader_parameter("turned")
		if step == ScoreboardView.LAMPS:
			check(_lamps_say(view, 0) == 1 and _lamps_say(view, 1) == 0, "the lamps say so")
			check(turned == Vector4.ONE, "and nothing flips over")
			var dark := 0
			for i in 60:
				view._process(1.0 / 60.0)
				dark += int(view._face.get_shader_parameter("blink") < 1.0)
			check(dark > 15 and dark < 45, "they blink (dark for %d of 60)" % dark)
		else:
			check(turned.y > 0.0 and turned.y < 1.0, "one figure is on its way")
			check(turned.z == 1.0 and turned.w == 1.0, "those of the other team are not")
		view._process(2.0)
		check(not view.is_moving(), "then it is still again")
		check(view._face.get_shader_parameter("turned") == Vector4.ONE
				and view._face.get_shader_parameter("blink") == 1.0, "and complete")
		view.show_score(1, 1, 30)
		check(_says(view) == Vector4i(-1, 1, -1, 1), "the guests score, too")
		if step == ScoreboardView.LAMPS:
			check(_lamps_say(view, 1) == 1, "the lamps show it")
		view.free()


func test_plates_flip_within_half_a_second() -> void:
	var view := _board(ScoreboardView.PLATES)
	view.show_score(0, 1, 5)
	for i in 30:
		view._process(1.0 / 60.0)
	check(not view.is_moving(), "half a second is enough")
	view.free()


func test_scores_of_two_figures() -> void:
	check(ScoreboardView.figures([10, 7]) == Vector4i(1, 0, -1, 7), "ten to seven")
	check(ScoreboardView.figures([9, 99]) == Vector4i(-1, 9, 9, 9), "nine to ninety-nine")
	check(ScoreboardView.figures([120, -1]) == Vector4i(9, 9, -1, 0), "there is no room for more")
	for step in range(1, 4):
		var view := _board(step)
		view.show_score(9, 3, 80)
		view._process(9.0)
		view.show_score(10, 3, 81)
		check(_says(view, "before") == Vector4i(-1, 9, -1, 3), "from nine")
		check(_says(view) == Vector4i(1, 0, -1, 3), "to ten")
		view._process(0.1)
		var turned: Vector4 = view._face.get_shader_parameter("turned")
		if step != ScoreboardView.LAMPS:
			check(turned.x < 1.0 and turned.y < 1.0, "both of its figures change")
			check(turned.w == 1.0, "and no other")
		view.free()
	var lamps := _board(ScoreboardView.LAMPS)
	for goals: Array in [[10, 23], [45, 67], [89, 5], [99, 99]]:
		lamps.show_score(goals[0], goals[1], 90)
		check(_lamps_say(lamps, 0) == goals[0] and _lamps_say(lamps, 1) == goals[1],
				"the lamps say %d to %d" % goals)
	lamps.free()


func test_lamps_show_the_minute_and_stay_apart() -> void:
	var view := _board(ScoreboardView.LAMPS, 0, ["WWW", "MMM"])
	var minutes := {}
	for now: int in [0, 7, 45, 90, 120]:
		view.show_score(12, 88, now)
		# Between the names and between the scores nothing touches.
		var names := view._field.get_region(Rect2i(0, 0, view._field.get_width(), 11))
		var empty := 0
		for x in range(20, 68):
			var dark := true
			for y in names.get_height():
				dark = dark and names.get_pixel(x, y).get_luminance() < 0.01
			empty += int(dark)
		check(empty >= 4, "minute %d has room between the names" % now)
		minutes[hash(names.get_data())] = true
	check(minutes.size() == 5, "every minute looks different")
	view.free()


func test_every_letter_and_figure_can_be_shown() -> void:
	var seen := {}
	var signs := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	for sign_ in signs:
		check(ScoreboardView._cell(sign_) == signs.find(sign_), "%s has a plate" % sign_)
		var rows := (LampLetters.LETTERS.get(sign_, "") as String).split(" ")
		check(rows.size() == LampLetters.LETTER_SIZE.y and Array(rows).all(
				func(row: String) -> bool: return row.length() == LampLetters.LETTER_SIZE.x),
				"%s is as large as the others" % sign_)
		seen[" ".join(rows)] = true
	check(seen.size() == signs.length(), "no two are the same")
	for sign_ in "0123456789'":
		var rows := (LampLetters.SMALL.get(sign_, "") as String).split(" ")
		check(rows.size() == LampLetters.SMALL_SIZE.y, "%s is there for the minute" % sign_)
	check(ScoreboardView._cell("?") == 36, "anything else is an empty plate")
	# Names of any length, and of signs there are none for.
	for name: String in ["", "A", "É7", "WM?"]:
		for step in range(1, 4):
			var names: Array[String] = [name, "GAS"]
			var view := _board(step, 0, names)
			view.show_score(1, 2, 3)
			check(view.get_child_count() == 2, "board %d can be built for '%s'" % [step, name])
			view.free()


func test_it_is_where_seating_says_and_cheap() -> void:
	for step in range(1, 4):
		for tiers in Seating.TIERS + 1:
			var ground := _ground(step, tiers)
			var view := _board(step, tiers)
			var place := Seating.scoreboard_place(ground)
			var size := Seating.SCOREBOARD_SIZES[step]
			var triangles := 0
			var draws := 0
			for part: MeshInstance3D in view.get_children():
				check(part.transform.is_equal_approx(place), "%s is in its place" % part.name)
				for surface in part.mesh.get_surface_count():
					var arrays := part.mesh.surface_get_arrays(surface)
					var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] \
							if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
					var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					triangles += (order.size() if not order.is_empty() else points.size()) / 3
					draws += 1
			check(triangles < MOST_TRIANGLES and draws <= MOST_DRAWS,
					"board %d with %d tiers: %d triangles in %d draws"
					% [step, tiers, triangles, draws])
			var shows := (view.get_node("Face") as MeshInstance3D).mesh.get_aabb()
			check(shows.position.x > -size.x * 0.5 and shows.end.x < size.x * 0.5
					and shows.position.y > 0.0 and shows.end.y < size.y,
					"what it shows is on the board")
			var body := (view.get_node("Board") as MeshInstance3D).mesh.get_aabb()
			var low := place.origin.y + body.position.y
			if Seating.has_scoreboard_legs(ground):
				check(low < 0.02 and low > -0.1, "it stands on the ground (%.2f m)" % low)
			else:
				check(low > 2.9,
						"it hangs above the heads of those below (%.2f m)" % low)
			view.free()


func test_there_is_none_without_a_step_or_a_lot() -> void:
	var view := _board(0)
	view.show_score(3, 2, 1)
	view.set_lights(1.0, 1.0)
	check(view.get_child_count() == 0 and not view.is_moving(), "nothing is built, nothing breaks")
	var park := _ground(2)
	park.setting = GroundData.Setting.PARK
	view.build(park)
	check(view.get_child_count() == 0, "there is none in a park")
	view.build(_ground(3))
	check(view.get_child_count() == 2, "it can be put up later")
	check(_lamps_say(view, 0) == 3 and _lamps_say(view, 1) == 2, "and shows how it stands")
	view.free()


func test_the_files_are_small() -> void:
	var bytes := 0
	for file in DirAccess.get_files_at(FOLDER):
		if not file.ends_with(".import"):
			bytes += FileAccess.get_file_as_bytes(FOLDER.path_join(file)).size()
	check(bytes > 0 and bytes < MOST_BYTES, "the files have %d KB" % (bytes / 1024))
