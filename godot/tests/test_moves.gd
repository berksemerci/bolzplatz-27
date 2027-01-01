# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The movements that go with the events of a match, the referee, and the way
## off the pitch after a red card.

const B = PlayerMesh.Bone
const DT := 1.0 / 60.0
const MOVES: Array[StringName] = [&"PASS", &"SHOT", &"TOUCH", &"HEADER", &"LUNGE", &"BEATEN",
	&"PUSH", &"PULL", &"STUMBLE", &"THROW", &"DISMAY", &"HEAD_IN_HANDS", &"PROTEST", &"WHISTLE",
	&"SHOW_CARD", &"POINT", &"PLAY_ON"]


func test_a_move_passes_through_its_keys_without_a_jerk() -> void:
	for move: StringName in MOVES + ([&"SLIDE", &"UP_FROM_SLIDE", &"FALL_FORWARD",
			&"FALL_BACKWARD", &"FALL_SIDEWAYS", &"UP_FROM_FRONT", &"UP_FROM_BACK", &"DIVE",
			&"LEAP", &"ARMS_UP", &"WINGS", &"FIST", &"HURT"] as Array[StringName]):
		var moves := PlayerMoves.named(move)
		check(moves.ends > moves.begins, "%s takes time" % move)
		for part in moves.tracks:
			var track := moves.tracks[part]
			var on_key := true
			for i in track.times.size():
				on_key = on_key and track.at(track.times[i]).is_equal_approx(track.values[i])
				if i > 0:
					on_key = on_key and track.times[i] > track.times[i - 1]
			check(on_key, "%s: %s is where its keys say" % [move, part])
	for move: StringName in [&"LEAP", &"ARMS_UP", &"WINGS", &"FIST", &"HURT"]:
		var moves := PlayerMoves.named(move)
		for part in moves.tracks:
			var track := moves.tracks[part]
			if track.times[0] == moves.begins and track.times[-1] == moves.ends:
				check(track.values[0].is_equal_approx(track.values[-1]),
						"%s: %s ends where it begins, so that it can go round" % [move, part])


func test_every_move_keeps_the_figure_whole() -> void:
	for look: int in [2, 3]:
		for speed: float in [0.0, 5.0]:
			for move in MOVES:
				var view := _figure(look)
				var p := PlayerSim.new()
				p.velocity = p.heading * speed
				_run(view, p, 0.3)
				view.play(move)
				check(view.playing() == move, "he plays %s" % move)
				var worst := _run(view, p, PlayerMoves.named(move).ends + 0.6)
				check(worst < 0.002, "%s at %.0f m/s: no bone is stretched (%.4f m)"
						% [move, speed, worst])
				check(_lowest > 0.02, "%s: nothing goes into the ground (%.3f m)" % [move, _lowest])
				check(view.playing() == &"", "%s comes to an end" % move)
				view.free()


func test_he_falls_the_way_he_is_knocked() -> void:
	for case: Array in [[Vector3(0, 0, 1), "forward"], [Vector3(0, 0, -1), "backward"],
			[Vector3(1, 0, 0), "sideways"], [Vector3(-1, 0, 0), "to the other side"]]:
		for force: float in [0.0, 1.0]:
			var view := _figure(2)
			var p := PlayerSim.new()
			p.heading = Vector3(0, 0, 1)
			_run(view, p, 0.3)
			p.knock_down(case[0], force)
			var worst := _run(view, p, 0.42)
			var way := view.joint_position(B.HEAD) - view.joint_position(B.HIPS)
			check(way.dot(case[0]) > 0.35, "knocked %s he lies that way (%s)" % [case[1], way])
			check(view.joint_position(B.HIPS).y < 0.4, "and on the ground")
			worst = maxf(worst, _run(view, p, 2.0))
			check(worst < 0.002 and _lowest > 0.02, "whole on the way down and up again")
			check_between(view.joint_position(B.HEAD).y, 1.35, 1.6, "back on his feet")
			view.free()


func test_a_slide_is_not_taken_for_a_fall() -> void:
	var view := _figure(2)
	var p := PlayerSim.new()
	p.start_slide(p.heading)
	_run(view, p, PlayerSim.SLIDE_SECONDS + 0.1)
	var way := view.joint_position(B.HEAD) - view.joint_position(B.HIPS)
	check(way.dot(p.heading) < 0.5 and p.down_time > 0.0, "he gets up from sitting (%s)" % way)
	p.knock_down(p.heading, 1.0)
	_run(view, p, 0.45)
	way = view.joint_position(B.HEAD) - view.joint_position(B.HIPS)
	check(way.dot(p.heading) > 0.3, "but whoever is run over then falls after all (%s)" % way)
	view.free()


func test_a_goalkeeper_dives_to_the_ball() -> void:
	for side: float in [-1.0, 1.0]:
		var heights: Array[float] = []
		for height: float in [0.2, 1.6]:
			var view := _figure(2, true)
			var p := PlayerSim.new()
			p.role = PlayerSim.Role.KEEPER
			p.heading = Vector3(1, 0, 0)
			_run(view, p, 0.2)
			var ball := Vector3(0.2, height, side * 1.5)
			p.start_dive(Vector3(0, 0, side * 4.0))
			var highest := 0.0
			var nearest := INF
			for i in 27:
				p.step(DT)
				view.watch(ball)
				view.show_player(p.position, p.heading, p, DT)
				highest = maxf(highest, view.joint_position(B.HIPS).y)
				nearest = minf(nearest, view.held_ball_position().distance_to(ball))
			check(nearest < 0.45, "his hands get to a ball at %.1f m (%.2f m)" % [height, nearest])
			heights.append(nearest)
			view.free()


func test_eyes_follow_the_ball() -> void:
	var view := _figure(2)
	var p := PlayerSim.new()
	p.heading = Vector3(0, 0, -1)
	var skeleton := view.get_child(0) as Skeleton3D
	var turned: Array[float] = []
	for x: float in [-4.0, 4.0]:
		for i in 60:
			view.watch(Vector3(x, 0.1, -3.0))
			view.show_player(Vector3.ZERO, p.heading, p, DT)
		turned.append(-skeleton.get_bone_pose_rotation(B.HEAD).get_euler().y
				if skeleton.get_bone_parent(B.HEAD) >= 0
				else skeleton.get_bone_pose(B.HEAD).basis.z.x)
	check(turned[0] * turned[1] < 0.0 and absf(turned[0]) > 0.3,
			"he turns his head to the left and to the right (%s)" % [turned])
	view.free()


func test_a_kick_on_the_run_takes_the_leg_in_the_air() -> void:
	for start in 12:
		var view := _figure(2)
		var p := PlayerSim.new()
		p.velocity = p.heading * 5.0
		_run(view, p, 0.5 + start * 0.04)
		var stands := [view.is_foot_planted(0), view.is_foot_planted(1)]
		view.play_kick(1.0)
		_run(view, p, 0.05)
		if stands[0] != stands[1]:
			var standing := 0 if stands[0] else 1
			check(not view.is_foot_planted(1 - standing), "the other leg stays in the air")
		view.free()


func test_the_referee_stays_out_of_the_way_and_follows() -> void:
	var sim := MatchSim.new(5)
	var referee := _referee(sim)
	var worst := INF
	var furthest := 0.0
	for i in 3000:
		sim.tick()
		for event in sim.events:
			referee.handle_event(event, sim)
		referee.update(sim, sim.ball.position, DT)
		if referee.is_busy() or i < 120:
			continue
		worst = minf(worst, -referee.walker.position.z)
		furthest = maxf(furthest, absf(referee.walker.position.x - sim.ball.position.x))
	check(worst > sim.pitch.half_width - 3.5, "he keeps to the touchline (%.1f m)" % worst)
	check(furthest < 15.0, "and never far from the ball (%.1f m)" % furthest)
	referee.free()


func test_the_referee_shows_what_has_been_decided() -> void:
	for case: Array in [[false, false, 1], [true, false, 1], [true, true, 2]]:
		var sim := MatchSim.new(3)
		sim.phase = MatchSim.Phase.OUT
		var referee := _referee(sim)
		var offender := sim.players[10]
		var place := Vector3(4.0, 0.0, -3.0)
		offender.position = place
		referee.handle_event({"type": &"foul", "team": 1, "player": 10,
				"restart": MatchSim.Restart.FREE_KICK}, sim)
		referee.handle_event({"type": &"card", "team": 1, "player": 10, "red": case[0],
				"second_yellow": case[1], "place": place, "reason": &"late"}, sim)
		var card := _card_of(referee)
		var colours: Array[Color] = []
		var highest := 0.0
		var nearest := INF
		var first := -1.0
		for i in roundi(MatchSim.RED_SECONDS / DT):
			referee.update(sim, place, DT)
			if card.visible:
				if first < 0.0:
					first = i * DT
				var colour := (card.material_override as StandardMaterial3D).albedo_color
				if not colours.has(colour):
					colours.append(colour)
				highest = maxf(highest, card.position.y)
				nearest = minf(nearest, referee.walker.position.distance_to(place))
		check(colours.size() == case[2], "%d card(s), not %d" % [case[2], colours.size()])
		check(not colours.is_empty() and colours[-1]
				== (RefereeView.RED if case[0] else RefereeView.YELLOW), "of the right colour")
		check(highest > 1.9, "high above his head (%.2f m)" % highest)
		check(nearest < 4.0, "in front of whoever it is for (%.1f m)" % nearest)
		check(first > 0.0 and first < MatchSim.YELLOW_SECONDS - 0.8,
				"while play has stopped (after %.1f s)" % first)
		referee.free()


func test_the_referee_is_not_mistaken_for_a_player() -> void:
	for shirts: Array in [[Color.BLACK, Color.WHITE], [Color.YELLOW, Color.BLACK],
			[Color.SKY_BLUE, Color.YELLOW]]:
		var referee := RefereeView.new()
		referee.build([shirts[0], shirts[1]] as Array[Color], Pitch.new())
		var kit: Color = (referee.get_child(0) as PlayerView).kit_setting("shirt")
		for shirt: Color in shirts:
			check(TeamData.colour_distance(kit, shirt) > 0.3, "%s is not %s" % [kit, shirt])
		referee.free()


func test_a_player_sent_off_walks_out_through_the_gate() -> void:
	for fenced: bool in [true, false]:
		var sim := MatchSim.new(2)
		sim.pitch.fenced = fenced
		var p := sim.players[8]
		var from := Vector3(12.0, 0.0, 6.0)
		p.position = from
		sim._send_off(p)
		var way := WalkOff.new(p, from, Vector3.RIGHT, sim.pitch, 0.5)
		var line := sim.pitch.half_width + sim.pitch.run_off
		var last := from
		var fastest := 0.0
		var through := Vector3.ZERO
		var opened := 0.0
		var seconds := 0.0
		var understood := 0
		while not way.is_done() and seconds < 60.0:
			way.step(DT)
			understood += int(way.understands())
			seconds += DT
			fastest = maxf(fastest, way.walker.position.distance_to(last) / DT)
			if last.z > -line and way.walker.position.z <= -line:
				through = way.walker.position
				opened = way.gate_open()
			last = way.walker.position
		check(way.is_done() and last.distance_to(p.position) < 0.05, "he ends up where he is")
		check(fastest < WalkOff.HURRIED + 0.1, "walking all the way (%.1f m/s)" % fastest)
		check(seconds < 35.0, "in %.0f s" % seconds)
		check(understood == 1, "he takes it in once")
		if fenced:
			check(through.distance_to(MatchEntrance.GATE) < 1.2, "through the gate (%s)" % through)
			check(opened > 0.95, "which is open")
		check(way.walker.velocity == Vector3.ZERO, "and there he stands")


func test_nothing_stands_on_the_way_behind_the_fence() -> void:
	for id: String in ["old-harbour", "canalside"]:
		var ground := GroundDatabase.new().find(id)
		var pitch := Pitch.new()
		ground.lay_out(pitch)
		var view := StadiumView.new()
		view.build(pitch, ground)
		var z := -(pitch.half_width + pitch.run_off + WalkOff.BEHIND_FENCE)
		for x in range(-21, 5, 2):
			check(view.is_clear(Vector3(x, 0.0, z), 0.22), "%s at %d m" % [id, x])
		view.free()


func test_he_walks_and_runs_like_a_human() -> void:
	# Speed, then steps in a second, how far the knee closes in the air and is
	# bent while it carries him, and how far the hips go up and down, from the
	# least to the most, as they are measured on people.
	for case: Array in [[1.4, 1.7, 2.2, 45, 68, 5, 28, 0.02, 0.055],
			[3.0, 2.4, 3.0, 78, 108, 32, 52, 0.045, 0.1],
			[5.0, 2.7, 3.4, 95, 125, 35, 55, 0.045, 0.1],
			[7.5, 3.4, 4.6, 108, 138, 32, 55, 0.035, 0.09]]:
		var view := _figure(2)
		var p := PlayerSim.new()
		p.velocity = p.heading * float(case[0])
		_run(view, p, 1.0)
		var steps := 0
		var closed := 0.0
		var carrying := 0.0
		var nearest := INF
		var low := INF
		var high := -INF
		var lifted := 0.0
		var stood := [view.is_foot_planted(0), view.is_foot_planted(1)]
		for i in 360:
			_run(view, p, DT)
			var bend := _knee_bend(view, 0)
			closed = maxf(closed, bend)
			var ahead := absf((view.foot_position(0) - view.joint_position(B.THIGH_L)).dot(p.heading))
			if view.is_foot_planted(0):
				if ahead < nearest:
					nearest = ahead
					carrying = bend
				lifted = maxf(lifted, _foot_lift(view, 0))
			low = minf(low, view.joint_position(B.HIPS).y)
			high = maxf(high, view.joint_position(B.HIPS).y)
			for side in 2:
				var stands := view.is_foot_planted(side)
				steps += int(stands and not stood[side])
				stood[side] = stands
		var what := "at %.1f m/s: " % case[0]
		check_between(steps / 6.0, case[1], case[2], what + "steps in a second")
		check_between(closed, case[3], case[4], what + "knee in the air")
		check_between(carrying, case[5], case[6], what + "knee that carries him")
		check_between(high - low, case[7], case[8], what + "up and down")
		check(lifted < 40.0, what + "no ankle bends further than one does (%.0f)" % lifted)
		view.free()


func test_no_joint_goes_further_or_faster_than_one_can() -> void:
	for what: StringName in MOVES + ([&"slide", &"fall", &"dive"] as Array[StringName]):
		for speed: float in [0.0, 5.0]:
			var view := _figure(2)
			var p := PlayerSim.new()
			p.velocity = p.heading * speed
			_run(view, p, 0.4)
			match what:
				&"slide":
					p.start_slide(p.heading)
				&"fall":
					p.knock_down(Vector3(1.0, 0.0, 0.2), 1.0)
				&"dive":
					p.start_dive(Vector3(4.0, 0.0, 0.0))
				_:
					view.play(what)
			var bent := 0.0
			var fastest := 0.0
			var before := _knee_bend(view, 1)
			for i in 100:
				_run(view, p, DT)
				var knee := _knee_bend(view, 1)
				fastest = maxf(fastest, absf(knee - before) / DT)
				before = knee
				bent = maxf(bent, maxf(knee, _elbow_bend(view, 1)))
			check(bent < 151.0, "%s at %.0f m/s: bent by %.0f degrees" % [what, speed, bent])
			check(fastest < 2050.0, "%s at %.0f m/s: a knee turns at %.0f degrees a second"
					% [what, speed, fastest])
			view.free()


func test_a_shoulder_comes_up_with_the_arm() -> void:
	var pose := PlayerPose.new()
	var hanging := pose.shoulder_at(1).y
	pose.arm[1] = PlayerPose.arm_turn(1, 0.0, 2.9)
	check_between(pose.shoulder_at(1).y - hanging, 0.03, 0.08, "raised arm")
	pose.arm[1] = Quaternion.IDENTITY
	for target: Vector3 in [Vector3(0.3, 1.8, -0.2), Vector3(0.4, 1.3, -0.35)]:
		pose.reach_arm(1, target, Vector3(1.0, -0.5, 0.5))
		var upper := pose.chest_basis() * Basis(pose.arm[1])
		var hand := pose.shoulder_at(1) - upper.y * PlayerMesh.UPPER_ARM \
				- (upper * Basis(Vector3.RIGHT, pose.elbow[1])).y \
				* (PlayerMesh.FOREARM + PlayerMesh.HAND)
		check(hand.distance_to(target) < 0.01, "and the hand still gets where it should (%.3f m)"
				% hand.distance_to(target))


# --- helpers ----------------------------------------------------------------------

var _lowest := INF


func _figure(look: int, keeper := false) -> PlayerView:
	var view := PlayerView.new()
	view.setup(Color(0.8, 0.1, 0.1), Color.WHITE, look, 10, keeper)
	return view


func _angle(view: PlayerView, a: int, b: int, c: int) -> float:
	return rad_to_deg((view.joint_position(b) - view.joint_position(a)).angle_to(
			view.joint_position(c) - view.joint_position(b)))


func _knee_bend(view: PlayerView, side: int) -> float:
	return _angle(view, B.THIGH_L + side * 3, B.SHIN_L + side * 3, B.FOOT_L + side * 3)


func _elbow_bend(view: PlayerView, side: int) -> float:
	var skeleton := view.get_child(0) as Skeleton3D
	return rad_to_deg(skeleton.get_bone_pose_rotation(B.ARM_L + side * 2).angle_to(
			skeleton.get_bone_pose_rotation(B.FOREARM_L + side * 2)))


func _foot_lift(view: PlayerView, side: int) -> float:
	var skeleton := view.get_child(0) as Skeleton3D
	var foot := Basis(skeleton.get_bone_pose_rotation(B.SHIN_L + side * 3).inverse()
			* skeleton.get_bone_pose_rotation(B.FOOT_L + side * 3))
	return rad_to_deg(asin(clampf(-foot.z.y, -1.0, 1.0)))


func _referee(sim: MatchSim) -> RefereeView:
	var referee := RefereeView.new()
	referee.build([Color.RED, Color.BLUE] as Array[Color], sim.pitch)
	return referee


func _card_of(referee: RefereeView) -> MeshInstance3D:
	return referee.get_child(1) as MeshInstance3D


## Shows him for some seconds. Returns how much a bone was stretched at the
## most, and leaves the height of the lowest joint in `_lowest`.
func _run(view: PlayerView, p: PlayerSim, seconds: float) -> float:
	var worst := 0.0
	_lowest = INF
	for i in roundi(seconds / DT):
		if p.is_busy():
			p.step(DT)
		else:
			p.position += p.velocity * DT
		view.show_player(p.position, p.heading, p, DT)
		for bone in B.COUNT:
			_lowest = minf(_lowest, view.joint_position(bone).y)
		for side in 2:
			var hip := view.joint_position(B.THIGH_L + side * 3)
			var knee := view.joint_position(B.SHIN_L + side * 3)
			var ankle := view.joint_position(B.FOOT_L + side * 3)
			worst = maxf(worst, absf(hip.distance_to(knee) - PlayerMesh.THIGH))
			worst = maxf(worst, absf(knee.distance_to(ankle) - PlayerMesh.SHIN))
	return worst
