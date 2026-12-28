# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Where people watch a match at a lot that has been built up.


func test_what_is_built_makes_room() -> void:
	var ground := _lot()
	check(Seating.capacity(ground) == Seating.STANDING, "a few people stand at an empty lot")
	check(not Seating.is_built_up(ground), "where nothing has been built")
	ground.side_benches = 1
	check(Seating.capacity(ground) == 24 and Seating.is_built_up(ground), "two benches seat 12")
	ground.side_benches = 3
	check(Seating.capacity(ground) == 60, "all the benches seat 48")
	ground.stand_east = 1
	check(Seating.capacity(ground) == 100, "a tier behind a goal seats 40")
	ground.stand_north = 1
	check(Seating.capacity(ground) == 180, "one along a touchline 80")
	for key in Seating.SIDE_KEYS:
		ground.set(key, Seating.TIERS)
	check(Seating.capacity(ground) == 900, "and a complete ground 900 in all")
	ground.setting = GroundData.Setting.CANAL
	check(Seating.capacity(ground) == 0 and Seating.places(ground).is_empty()
			and Seating.walls(ground).is_empty(), "there is no room for any of it elsewhere")


func test_everybody_has_a_place_of_their_own_and_sees_the_pitch() -> void:
	var ground := _full()
	var places := Seating.places(ground)
	check(places.size() == Seating.capacity(ground), "there are as many places as it says")
	var pitch := Pitch.new()
	ground.lay_out(pitch)
	var crowded := 0
	var inside := 0
	var away := 0
	for i in places.size():
		var at := places[i].at.origin
		if absf(at.x) < pitch.half_length + pitch.run_off \
				and absf(at.z) < pitch.half_width + pitch.run_off:
			inside += 1
		if places[i].at.basis.z.dot(-Vector3(at.x / 23.0, 0.0, at.z / 13.0)) <= 0.0:
			away += 1
		for j in range(i + 1, places.size()):
			if at.distance_to(places[j].at.origin) < 0.5:
				crowded += 1
	check(crowded == 0, "nobody sits on somebody else (%d)" % crowded)
	check(inside == 0, "nobody is inside the cage (%d)" % inside)
	check(away == 0, "nobody looks away from the pitch (%d)" % away)


func test_the_places_fill_the_same_way_every_time() -> void:
	var first := Seating.places(_full())
	var again := Seating.places(_full())
	var same := first.size() == again.size()
	for i in first.size():
		same = same and first[i].at == again[i].at
	check(same, "the same ground fills in the same order")
	var standing := 0
	for i in Seating.STANDING:
		standing += int(first[i].kind == Seating.Kind.STANDING)
	check(standing == Seating.STANDING, "those who stand by the lines are always there")


func test_a_ball_stops_at_what_is_built() -> void:
	var ground := _full()
	ground.enclosure = GroundData.Enclosure.OPEN
	var sim := MatchSim.new(3)
	ground.lay_out(sim.pitch)
	check(sim.pitch.walls.size() > 10, "the stands are in the way of the ball")
	for aim: Vector3 in [Vector3(0.6, 0.0, -1.0), Vector3(1.0, 0.0, 0.1), Vector3(-1.0, 0.0, 0.2),
			Vector3(0.3, 0.0, 1.0)]:
		var ball := Ball.new()
		ball.position = Vector3(0.0, 0.3, 0.0)
		ball.velocity = aim.normalized() * 24.0 + Vector3.UP * 2.0
		for tick in 60 * 6:
			ball.step(1.0 / 60.0, sim.pitch)
		check(absf(ball.position.x) < 30.5 and absf(ball.position.z) < 20.5,
				"a ball struck towards %s stays in the ground (%s)" % [aim, ball.position])


func _lot() -> GroundData:
	return GroundDatabase.new().find(GroundDatabase.LOT_ID).copy("lot", "Lot")


func _full() -> GroundData:
	var ground := _lot()
	for key in Seating.SIDE_KEYS:
		ground.set(key, Seating.TIERS)
	ground.side_benches = 3
	ground.kiosk = 3
	ground.adverts = 4
	return ground
