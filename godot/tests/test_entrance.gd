# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The teams on their way in before a match, and the gate they come through.

const MATCH_SCENE := "res://match/match_scene.gd"
const STEP := 1.0 / 30.0


func test_everybody_walks_in_and_ends_on_his_place() -> void:
	for tiers in 4:
		var ground := _ground(tiers)
		var sim := MatchSim.new(4)
		ground.lay_out(sim.pitch)
		var entrance := MatchEntrance.new(ground, sim.players)
		var out: Array[bool] = []
		var over: Array[bool] = []
		entrance.came_out.connect(func() -> void: out.append(true))
		entrance.finished.connect(func() -> void: over.append(true))
		var fastest := 0.0
		var blocked := 0
		var shut := 0
		var seconds := 0.0
		var before := PackedVector3Array()
		while over.is_empty() and seconds < 30.0:
			before.clear()
			for walker in entrance.walkers:
				before.append(walker.position)
			entrance.follow(STEP)
			seconds += STEP
			for i in entrance.walkers.size():
				var at := entrance.walkers[i].position
				fastest = maxf(fastest, at.distance_to(before[i]) / STEP)
				var hip := at + Vector3.UP
				for wall in sim.pitch.walls:
					blocked += int(wall.has_point(hip))
				if absf(at.z + 13.2) < 0.6 and absf(at.x) < 23.2:
					shut += int(entrance.gate_open() < 0.95 or at.x > -20.0)
		check(over.size() == 1 and out.size() == 1, "they come out once and it ends once")
		check(is_equal_approx(snappedf(seconds, 0.1), snappedf(entrance.length(), 0.1)),
				"after %.1f s" % seconds)
		check(fastest < MatchEntrance.JOG + 0.1, "nobody jumps (%.1f m/s)" % fastest)
		check(blocked == 0, "nobody walks through a stand or the kiosk (%d)" % blocked)
		check(shut == 0, "all go through the gate, which is open by then (%d)" % shut)
		for i in entrance.walkers.size():
			check(entrance.walkers[i].position.distance_to(sim.players[i].position) < 0.3
					and entrance.walkers[i].heading.dot(sim.players[i].heading) > 0.9,
					"player %d is where the match has him (%s, %s)" % [i,
					entrance.walkers[i].position - sim.players[i].position,
					entrance.walkers[i].heading])
		entrance.free()


func test_the_camera_has_room_all_the_way() -> void:
	for tiers in 4:
		var ground := _ground(tiers)
		ground.kiosk = 3
		var sim := MatchSim.new(4)
		var entrance := MatchEntrance.new(ground, sim.players)
		var hit := 0
		var seconds := 0.0
		var last := entrance.transform.origin
		var jump := 0.0
		while seconds < entrance.length() - 0.3:
			entrance.follow(STEP)
			seconds += STEP
			var at := entrance.transform.origin
			jump = maxf(jump, at.distance_to(last) / STEP)
			last = at
			for wall in Seating.walls(ground):
				hit += int(wall.grow(0.2).has_point(at))
		check(hit == 0, "it is never inside anything (%d)" % hit)
		check(jump < 14.0, "and flies no faster than one can follow (%.1f m/s)" % jump)
		entrance.free()


func test_whoever_has_seen_it_goes_on() -> void:
	var sim := MatchSim.new(4)
	var entrance := MatchEntrance.new(_ground(0), sim.players)
	var over: Array[bool] = []
	entrance.finished.connect(func() -> void: over.append(true))
	entrance.follow(0.5)
	entrance.skip()
	check(entrance.is_ending() and over.is_empty(), "the curtain closes first")
	for i in 10:
		entrance.follow(0.05)
	check(over.size() == 1, "then the match begins")
	entrance.free()


func test_only_a_match_that_is_asked_to_begins_with_it() -> void:
	var setup := MatchSetup.friendly(TeamDatabase.new())
	check(not setup.entrance, "matches that are only counted have none")
	var scene: Node = load(MATCH_SCENE).new()
	scene.setup = setup
	scene.sim = setup.create_sim()
	scene._ground = _ground(1)
	scene._start_entrance()
	check(scene._entrance == null, "nor has a match nobody asked it for")
	for part: Node in [scene._ball_view, scene._camera, scene._hud, scene._lighting,
			scene._stadium, scene._stands, scene._spectators, scene._audio, scene._pitch_view]:
		scene.add_child(part)
	var root := Control.new()
	scene._hud.add_child(root)
	scene._hud._build_scoreboard(root)
	scene._hud._build_messages(root)
	scene._hud._build_people(root)
	scene._seat_people()
	setup.entrance = true
	scene._start_entrance()
	check(scene._entrance != null and not scene._hud.visible, "this one does")
	var ticks: int = scene.sim.tick_count
	for tick in 30:
		scene._physics_process(1.0 / 60.0)
	check(scene.sim.tick_count == ticks, "and nobody plays before it is over")
	scene._entrance.skip()
	scene._entrance.follow(1.0)
	check(scene._entrance == null and scene._camera.current and scene._hud.visible,
			"then the match is there")
	scene.free()


func test_the_gate_is_part_of_the_fence() -> void:
	for enclosure: GroundData.Enclosure in GroundData.Enclosure.values():
		var ground := _ground(0)
		ground.enclosure = enclosure
		var pitch := Pitch.new()
		ground.lay_out(pitch)
		var view := PitchView.new()
		view.build(pitch, ground)
		check((view.gate != null) == pitch.fenced, "there is a gate where there is a fence")
		if view.gate != null:
			var leaf := view.gate.get_node(^"GateLeaf") as MeshInstance3D
			var closed := view.gate.transform * leaf.transform * leaf.get_aabb()
			check(absf(closed.get_center().z + 13.2) < 0.3 and closed.end.x < -19.0,
					"closed it is the last bay (%s)" % closed)
			view.open_gate(1.0)
			var swung := view.gate.transform * leaf.transform * leaf.get_aabb()
			check(swung.end.x < -22.1 and swung.end.z > -11.0,
					"open it stands along the end (%s)" % swung)
		view.free()


## A lot with stands of so many tiers all around.
func _ground(tiers: int) -> GroundData:
	var ground := GroundDatabase.new().find(GroundDatabase.LOT_ID).copy("lot", "Lot")
	ground.enclosure = GroundData.Enclosure.CAGE
	ground.side_benches = 3
	ground.kiosk = 3
	for key in Seating.SIDE_KEYS + Seating.CORNER_KEYS:
		ground.set(key, tiers)
	return ground


func test_the_card_tells_what_is_new_behind_the_stands() -> void:
	var setup := MatchSetup.friendly(TeamDatabase.new())
	var entrance := MatchEntrance.new(_ground(3), setup.create_sim().players)
	entrance.announce("Third Division", "A against B")
	check(not entrance._news.visible, "nothing new, nothing said")
	entrance.announce("Third Division", "A against B", "wooden hut")
	check(entrance._news.visible and entrance._news.text.ends_with("wooden hut"),
			"a new kiosk is named (%s)" % entrance._news.text)
	entrance.free()
