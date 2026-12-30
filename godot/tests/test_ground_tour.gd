# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The camera that shows what is new at the ground of a career before the
## first match that is played on it.

const OWN := "canalside-otters"
const MATCH_SCENE := "res://match/match_scene.gd"


func test_the_next_home_match_shows_what_is_new_once() -> void:
	var career := Career.create(TeamDatabase.built_in_teams(), OWN, 5, "x")
	career.money = 5000
	var session := CareerSession.new(career)
	check(career.home.fresh().is_empty(), "nothing is new at the start")
	check(career.build([1, 2, 1, 0, 0, 3, 0, 1]), "several parts are built")
	check(career.home.fresh() == ([HomeGround.Part.STAND_EAST, HomeGround.Part.BENCHES,
			HomeGround.Part.SURFACE, HomeGround.Part.GOALS, HomeGround.Part.LINES]
			as Array[HomeGround.Part]), "the dearest comes first (%s)" % [career.home.fresh()])
	var copy := Career.from_dict(JSON.parse_string(JSON.stringify(career.to_dict())))
	check(copy.home.fresh() == career.home.fresh(), "a saved career remembers what is new")
	var shown := 0
	var matches := 0
	while career.due() == Career.Stage.SEASON:
		var setup := session.make_setup()
		if setup != null:
			var at_home := setup.teams[0].id == OWN
			matches += int(at_home)
			var stands := setup.news.filter(func(stop: Dictionary) -> bool:
				return stop["text"] == "East stand: one tier")
			check(stands.size() == int(at_home and matches == 1),
					"it is shown before the first match at home and no other")
			shown += stands.size()
			career.record_result(career.quick_result())
		career.finish_matchday()
	check(shown == 1, "once")


func test_the_camera_walks_from_stop_to_stop_and_home() -> void:
	var stops: Array[Dictionary] = []
	for i in 5:
		stops.append(GroundTour.stop(GroundTour.VIEWS[i][0], GroundTour.VIEWS[i][1], str(i)))
	var tour := GroundTour.new(stops)
	var said: Array[String] = []
	var over: Array[bool] = []
	tour.stopped.connect(func(_index: int) -> void: said.append(tour.text()))
	tour.finished.connect(func() -> void: over.append(true))
	tour._arrive(0)
	var home := Transform3D(Basis.IDENTITY, Vector3(0.0, 7.6, 20.5))
	var seconds := 0.0
	while over.is_empty() and seconds < 60.0:
		tour.follow(0.05, home, 36.0)
		seconds += 0.05
	check(said == (["0", "1", "2"] as Array[String]), "it stops three times (%s)" % [said])
	check(seconds < 11.0, "nobody waits longer than that (%.1f s)" % seconds)
	check(tour.transform.is_equal_approx(home) and is_equal_approx(tour.fov, 36.0),
			"and ends where the camera of the match is")
	tour.free()
	tour = GroundTour.new(stops)
	tour.follow(0.3, home, 36.0)
	tour.skip()
	check(tour.is_ending(), "whoever has seen enough goes on at once")
	tour.free()


func test_the_camera_never_flies_through_the_south_deck() -> void:
	var home := Transform3D(Basis.looking_at(Vector3(0.0, -7.0, -19.0)), Vector3(0.0, 8.6, 20.5))
	var half := tan(deg_to_rad(GroundTour.FIELD * 0.5)) * 16.0 / 9.0
	for view: Array in GroundTour.VIEWS + GroundTour.BENCH_VIEWS:
		# The benches in the south are only shown as long as there is no stand.
		if view == GroundTour.BENCH_VIEWS[1]:
			continue
		var stops: Array[Dictionary] = [GroundTour.stop(view[0], view[1], "")]
		var tour := GroundTour.new(stops)
		var hidden: Array[float] = []
		var seen: Array[int] = [0]
		tour.under_the_deck.connect(func() -> void:
			hidden.append(tour.position.z)
			for x in range(-20, 21, 4):
				var at := tour.transform.affine_inverse() * Vector3(x, 5.0, 16.0)
				seen[0] += int(at.z < 0.0 and absf(at.x / at.z) < half))
		tour.skip()
		for i in 60:
			tour.follow(1.0 / 60.0, home, 36.0)
		check(hidden.size() == 1 and hidden[0] < 13.2,
				"the deck is gone before the camera is there (%s)" % [hidden])
		check(seen[0] == 0, "and nobody sees it go (%d, from %s)" % [seen[0], view])
		tour.free()


func test_every_part_has_a_place_to_look_from() -> void:
	check(GroundTour.VIEWS.size() == HomeGround.PARTS.size(), "one for each part")
	for view: Array in GroundTour.VIEWS + GroundTour.BENCH_VIEWS \
			+ [GroundTour.KIOSK_VIEW, GroundTour.ADVERTS_VIEW]:
		var eye: Vector3 = view[0]
		check(absf(eye.x) < 22.0 and absf(eye.z) < 12.0 and eye.y > 1.5,
				"inside the cage, where nothing is in the way")


func test_every_step_of_the_benches_is_looked_at_where_it_stands() -> void:
	check(GroundTour.BENCH_VIEWS.size() == Seating.BENCHES.size(), "a view for every step")
	for part in HomeGround.PARTS.size():
		for step in HomeGround.step_count(part as HomeGround.Part) + 1:
			check(GroundTour.view(part, step).size() == 2, "part %d has one at step %d" % [part, step])
	var pitch := Pitch.new()
	var edge := pitch.half_width + pitch.run_off
	for step in range(1, Seating.BENCHES.size() + 1):
		var view := GroundTour.view(HomeGround.Part.BENCHES, step)
		var eye: Vector3 = view[0]
		var camera := Transform3D(Basis.looking_at(view[1] - eye, Vector3.UP), eye)
		var seen := 0
		for bench: Array in Seating.BENCHES[step - 1]:
			var clear := true
			for end: float in [-0.5, 0.5]:
				var seat := Seating.point(bench[0], bench[1] + end * Seating.BENCH_WIDTH,
						Seating.SEAT_HEIGHT, Seating.BENCH_BACK)
				var at := camera.affine_inverse() * seat
				var up := tan(deg_to_rad(GroundTour.FIELD) * 0.5)
				var inside := at.z < 0.0 and absf(at.y / at.z) < up * 0.95 \
						and absf(at.x / at.z) < up * 16.0 / 9.0 * 0.95
				# How high the look at the seat passes over the boards.
				var way := (edge - absf(eye.z)) / (absf(seat.z) - absf(eye.z))
				clear = clear and inside and signf(seat.z) == signf(eye.z) \
						and lerpf(eye.y, seat.y, way) > PitchView.BOARD_HEIGHT + 0.1
			seen += int(clear)
		# The corners are too far apart for one picture.
		var wanted := 2 if step < 3 else 1
		check(seen >= wanted, "new benches of step %d are in the picture (%d)" % [step, seen])


func test_nobody_plays_before_the_camera_is_back() -> void:
	Ui.controls.apply()
	var scene: Node = load(MATCH_SCENE).new()
	scene.setup = MatchSetup.friendly(TeamDatabase.new())
	scene.sim = scene.setup.create_sim()
	var news: Array[Dictionary] = [GroundTour.stop(GroundTour.VIEWS[0][0],
			GroundTour.VIEWS[0][1], "Goals: old planks")]
	scene.setup.news = news
	for part: Node in [scene._ball_view, scene._camera, scene._hud, scene._lighting,
			scene._stadium, scene._stands, scene._spectators, scene._audio]:
		scene.add_child(part)
	var root := Control.new()
	scene._hud.add_child(root)
	scene._hud._build_scoreboard(root)
	scene._hud._build_messages(root)
	scene._hud._build_people(root)
	scene._seat_people()
	scene._start_tour()
	var tour: GroundTour = scene._tour
	check(tour != null and tour.text() == "Goals: old planks" and not scene._hud.visible,
			"the camera shows what is new and says what it is")
	var ticks: int = scene.sim.tick_count
	for tick in 30:
		scene._physics_process(1.0 / 60.0)
	check(scene.sim.tick_count == ticks, "the match stands still meanwhile")
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	scene._unhandled_input(key)
	check(tour.is_ending() and tour.text() == "", "any key ends it")
	tour.follow(GroundTour.WALK, Transform3D.IDENTITY, 36.0)
	check(scene._tour == null and scene._camera.current and scene._hud.visible,
			"then the camera of the match takes over")
	scene.free()


func test_only_what_is_still_there_is_shown() -> void:
	var career := Career.create(TeamDatabase.built_in_teams(), OWN, 5, "x")
	var session := CareerSession.new(career)
	career.reputation.kiosk = 2
	career.home.steps[HomeGround.Part.BENCHES] = 1
	var texts := func() -> Array:
		return session._news_of_the_ground().map(func(stop: Dictionary) -> String:
			return stop["text"])
	check(texts.call().size() == 2 and session._news_outside() == "",
			"benches and a kiosk by the pitch are shown (%s)" % [texts.call()])
	for part: HomeGround.Part in [HomeGround.Part.STAND_NORTH, HomeGround.Part.STAND_WEST,
			HomeGround.Part.CORNER_NORTH_WEST]:
		career.home.steps[part] = 1
	var left: Array = texts.call()
	check(left.size() == 3 and not left.any(func(text: String) -> bool:
			return text.begins_with("Kiosk") or text.begins_with("Benches")),
			"but not behind or under a stand (%s)" % [left])
	check(session._news_outside() == "wooden hut", "the teams come past the kiosk instead")
