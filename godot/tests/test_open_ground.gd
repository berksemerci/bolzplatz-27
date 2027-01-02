# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The ground a career starts on: two rubbish bins for a goal, bare earth
## under the ball and no fence around it.

const TICK := 1.0 / 60.0


func _lot() -> Pitch:
	var pitch := Pitch.new()
	GroundDatabase.new().find("the-empty-lot").lay_out(pitch)
	return pitch


func _run(ball: Ball, pitch: Pitch, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		ball.step(TICK, pitch)


## Shoots at the right goal from 8 metres and returns what the ball did:
## "goal", "bin", "post", "crossbar" or "wide".
func _shoot(pitch: Pitch, at: Vector3) -> String:
	var ball := Ball.new()
	ball.position = Vector3(12.0, at.y, at.z)
	ball.velocity = Vector3(24.0, 1.5, 0.0)
	for i in 60:
		ball.step(TICK, pitch)
		if ball.hit_count > 0:
			return str(ball.last_hit_tag)
		if pitch.goal_side(ball.position, Ball.RADIUS) == 1:
			return "goal"
		if pitch.is_over_goal_line(ball.position, Ball.RADIUS):
			return "wide"
	return "nothing"


func test_a_ground_lays_out_the_pitch_of_its_match() -> void:
	var pitch := _lot()
	check(pitch.bins and not pitch.fenced and pitch.surface.name == "earth",
			"the empty lot has bins, no fence and bare earth")
	check(pitch.colliders.size() == 5, "nothing stands there but four bins and the gardens (%d)"
			% pitch.colliders.size())
	var usual := Pitch.new()
	GroundDatabase.new().find("old-harbour").lay_out(usual)
	check(usual.colliders.size() == Pitch.new().colliders.size() and usual.fenced
			and not usual.bins and usual.surface.name == "grass",
			"another ground has what every pitch had before")
	var teams := TeamDatabase.new()
	var setup := MatchSetup.new(teams.teams[0], teams.teams[1])
	setup.ground = GroundDatabase.new().find("the-empty-lot")
	check(setup.create_sim().pitch.bins, "and a match is played on what its ground has")


func test_a_goal_between_bins() -> void:
	var pitch := _lot()
	check(_shoot(pitch, Vector3(0.0, 0.5, 0.0)) == "goal", "between the bins is a goal")
	check(_shoot(pitch, Vector3(0.0, 1.3, 1.9)) == "goal", "so is just inside of one")
	check(_shoot(pitch, Vector3(0.0, 0.3, 2.24)) == "bin", "a bin is in the way")
	check(_shoot(pitch, Vector3(0.0, 1.5, 2.24)) == "wide", "over a bin is wide, and hits nothing")
	check(_shoot(pitch, Vector3(0.0, 2.5, 0.0)) == "wide", "too high is too high without a bar")
	check(_shoot(Pitch.new(), Vector3(0.0, 2.1, 0.0)) == "crossbar", "where a real goal has one")


func test_nothing_stops_the_ball() -> void:
	var pitch := _lot()
	var ball := Ball.new()
	ball.position = Vector3(0.0, 0.5, 8.0)
	ball.velocity = Vector3(2.0, 3.0, 16.0)
	_run(ball, pitch, 3.0)
	check(ball.position.z > 18.0, "the ball rolls away (%.1f m)" % ball.position.z)
	ball = Ball.new()
	ball.position = Vector3(0.0, 0.5, -8.0)
	ball.velocity = Vector3(2.0, 1.0, -24.0)
	_run(ball, pitch, 6.0)
	check(ball.position.z > -25.6 and ball.last_hit_tag == &"wall",
			"only the gardens behind stop it (%.1f m)" % ball.position.z)
	ball = Ball.new()
	ball.position = Vector3(0.0, 0.5, 8.0)
	ball.velocity = Vector3(2.0, 3.0, 16.0)
	_run(ball, Pitch.new(), 3.0)
	check(ball.position.z < 13.0, "a fence would have kept it (%.1f m)" % ball.position.z)


func test_earth_turns_the_ball_aside() -> void:
	var pitch := _lot()
	var most := 0.0
	for i in 12:
		var ends: Array[Vector3] = []
		for again in 2:
			var ball := Ball.new()
			ball.position = Vector3(-10.0, Ball.RADIUS, -6.0 + i)
			ball.velocity = Vector3(9.0, 0.0, 0.0)
			ball.spin = Ball.rolling_spin(ball.velocity)
			_run(ball, pitch, 25.0)
			check(ball.velocity == Vector3.ZERO, "a ball comes to rest on earth")
			ends.append(ball.position)
		check(ends[0] == ends[1], "the same way every time")
		most = maxf(most, absf(ends[0].z - (-6.0 + i)))
	check_between(most, 0.1, 2.5, "how far the ball strays, in metres")


func test_only_earth_has_bumps() -> void:
	check(Surface.grass().normal_at(Vector3(3.3, 0.0, 1.7)) == Vector3.UP, "grass is level")
	var earth := Surface.earth()
	var steepest := 1.0
	var sum := Vector3.ZERO
	for i in 2000:
		var up := earth.normal_at(Vector3(i * 0.173 - 90.0, 0.0, i * 0.097 - 60.0))
		steepest = minf(steepest, up.y)
		sum += up
	check(steepest < 0.9995 and steepest > 0.98, "bumps lean a little (%.4f)" % steepest)
	sum /= 2000.0
	check(absf(sum.x) < 0.01 and absf(sum.z) < 0.01, "and to all sides alike (%s)" % sum)


## The lot with some of its properties changed.
func _built(changes: Dictionary) -> Pitch:
	var ground := GroundDatabase.new().find("the-empty-lot").copy()
	for key: String in changes:
		ground.set(key, changes[key])
	var pitch := Pitch.new()
	ground.lay_out(pitch)
	return pitch


func test_goals_of_timber_and_steel() -> void:
	var timber := _built({"goals": GroundData.Goals.OLD_PLANKS})
	check(_shoot(timber, Vector3(0.0, 2.1, 0.0)) == "crossbar", "a goal of planks has a bar")
	check(_shoot(timber, Vector3(0.0, 0.5, 2.05)) == "post", "and posts")
	check(_shoot(timber, Vector3(0.0, 0.5, 0.0)) == "goal", "and lets a ball in")
	for ground: Array in [[GroundData.Goals.OLD_PLANKS, GroundData.Nets.FULL, false],
			[GroundData.Goals.RUSTY, GroundData.Nets.NONE, false],
			[GroundData.Goals.GALVANISED, GroundData.Nets.PATCHED, true]]:
		var pitch := _built({"goals": ground[0], "nets": ground[1]})
		var ball := Ball.new()
		ball.position = Vector3(12.0, 0.5, 0.0)
		ball.velocity = Vector3(24.0, 1.5, 0.0)
		_run(ball, pitch, 1.0)
		check((ball.position.x < 21.5) == ground[2], "only a net keeps the ball (%.1f m)"
				% ball.position.x)
	var speeds: Array[float] = []
	for goals: GroundData.Goals in [GroundData.Goals.PLANED_TIMBER, GroundData.Goals.STEEL]:
		var ball := Ball.new()
		ball.position = Vector3(19.0, 0.5, 2.05)
		ball.velocity = Vector3(20.0, 0.0, 0.0)
		_run(ball, _built({"goals": goals}), 0.1)
		speeds.append(-ball.velocity.x)
	check(speeds[0] > 4.0 and speeds[0] < speeds[1] * 0.85,
			"timber takes more out of a shot than steel (%.1f, %.1f)" % speeds)


## Boards stop a ball on the ground, and every fence one that is a little
## higher than the one before stopped.
func test_every_enclosure_keeps_more_in() -> void:
	var steps: Array[GroundData.Enclosure] = [GroundData.Enclosure.OPEN,
			GroundData.Enclosure.LOOSE_BOARDS, GroundData.Enclosure.BRACED_BOARDS,
			GroundData.Enclosure.SOLID_BOARDS, GroundData.Enclosure.LOW_FENCE,
			GroundData.Enclosure.HIGH_FENCE, GroundData.Enclosure.CAGE]
	var kept: Array[int] = []
	for step in steps:
		var pitch := _built({"enclosure": step})
		var count := 0
		for i in 12:
			var ball := Ball.new()
			ball.position = Vector3(0.0, 0.2 + i * 0.35, 11.0)
			ball.velocity = Vector3(0.0, 0.0, 18.0)
			_run(ball, pitch, 0.4)
			count += 1 if ball.position.z < 13.0 else 0
		kept.append(count)
	check(kept[0] == 0 and kept[1] >= 1 and kept[3] >= kept[1] and kept[4] > kept[3]
			and kept[5] > kept[4] and kept[6] > kept[5], "the higher, the more (%s)" % [kept])
	check(_built({"enclosure": GroundData.Enclosure.LOW_FENCE}).walls.size() == 1
			and _built({"enclosure": GroundData.Enclosure.CAGE}).walls.is_empty(),
			"the gardens stop what goes over a low fence")


func test_every_floor_is_truer_than_the_one_before() -> void:
	var bumps: Array[float] = []
	for surface: GroundData.PitchSurface in [GroundData.PitchSurface.EARTH,
			GroundData.PitchSurface.LEVELLED, GroundData.PitchSurface.PACKED,
			GroundData.PitchSurface.PATCHED, GroundData.PitchSurface.ASPHALT]:
		bumps.append(_built({"surface": surface}).surface.bumps)
	for i in range(1, bumps.size()):
		check(bumps[i] < bumps[i - 1], "floor %d has fewer bumps (%s)" % [i, bumps])
	check(bumps[-1] == 0.0, "smooth asphalt has none")


func test_a_whole_match_on_the_lot() -> void:
	var teams := TeamDatabase.new()
	# So short a match has one shot or nine: three of them say more than one.
	var matches := 3
	var shots := 0
	for i in matches:
		var setup := MatchSetup.new(teams.teams[2], teams.teams[5])
		setup.ground = GroundDatabase.new().find("the-empty-lot")
		setup.seed_value = 15 + i
		setup.half_seconds = 40.0
		var sim := setup.create_sim()
		for tick in 60 * 200:
			sim.tick()
			for event in sim.events:
				if event["type"] == &"shot":
					shots += 1
			if sim.phase == MatchSim.Phase.FULL_TIME:
				break
		check(sim.phase == MatchSim.Phase.FULL_TIME, "match %d comes to its end" % i)
	check(shots > 2 * matches, "and there were shots at the bins (%d)" % shots)
