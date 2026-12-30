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
	check(Seating.capacity(ground) == 98, "a tier behind a goal seats 40, where 2 stood")
	ground.stand_north = 1
	check(Seating.capacity(ground) == 160,
			"one along a touchline 80, where two benches were and 6 stood")
	for key in Seating.SIDE_KEYS:
		ground.set(key, Seating.TIERS)
	check(Seating.capacity(ground) == 864, "a stand on every side makes room for 864")
	for key in Seating.CORNER_KEYS:
		ground.set(key, Seating.TIERS)
	check(Seating.capacity(ground) == 1732, "and a complete ground for 1732 (%d)"
			% Seating.capacity(ground))
	ground.setting = GroundData.Setting.CANAL
	check(Seating.capacity(ground) == 0 and Seating.places(ground).is_empty()
			and Seating.walls(ground).is_empty(), "there is no room for any of it elsewhere")


func test_a_corner_joins_the_stands_beside_it() -> void:
	var ground := _lot()
	ground.corner_north_east = 3
	check(Seating.corner_tiers(ground, Seating.Quarter.NORTH_EAST) == 0, "nothing holds it")
	ground.stand_north = 3
	ground.stand_east = 2
	check(Seating.corner_tiers(ground, Seating.Quarter.NORTH_EAST) == 2,
			"it is as high as the lower of the two")
	for shape: Seating.Shape in Seating.Shape.values():
		for corner: Seating.Quarter in Seating.Quarter.values():
			var full := _full(shape)
			var here := Seating.places(full).filter(func(place: Seating.Place) -> bool:
				return place.corner == corner)
			var wanted := 0
			for tier in range(1, Seating.TIERS + 1):
				wanted += Seating.corner_seats(corner, tier)
			check(here.size() == wanted and wanted == (217 if corner == Seating.TUNNEL else 225),
					"both shapes seat as many (%d)" % here.size())


func test_what_is_built_takes_the_place_of_what_was_there() -> void:
	var ground := _lot()
	ground.side_benches = 3
	ground.kiosk = 2
	check(Seating.benches(ground, 1).size() == 2 and Seating.benches(ground, 3).size() == 4,
			"all the benches stand")
	var before := Seating.kiosk_place(ground)
	check(Seating.vendors(ground).is_empty(), "the kiosk is by the pitch, nobody carries a tray")
	ground.stand_north = 1
	ground.stand_west = 1
	check(Seating.benches(ground, 1).is_empty() and Seating.benches(ground, 2).size() == 2
			and Seating.benches(ground, 3).size() == 4, "a stand replaces the benches in front of it")
	ground.corner_north_west = 1
	check(Seating.benches(ground, 3).size() == 3, "a corner the bench there")
	var after := Seating.kiosk_place(ground)
	check(not before.is_equal_approx(after)
			and after.origin.z < -(13.2 + Seating.STAND_DEPTH), "the kiosk is behind the stands")
	check(Seating.vendors(ground).size() == 2, "and two vendors stand in front of them")


func test_the_teams_have_a_way_in() -> void:
	for shape: Seating.Shape in Seating.Shape.values():
		var ground := _full(shape)
		var middle := -(Seating.half_side(Seating.Stand.NORTH) - Seating.TUNNEL_WIDTH * 0.5)
		for back: float in [0.6, 2.0, 4.0, 6.0]:
			var at := Seating.point(Seating.Stand.NORTH, middle, 1.0, back)
			var free := Seating.walls(ground).all(func(wall: AABB) -> bool:
				return back > 6.3 or not wall.has_point(at))
			check(free, "nothing stands in the way %.1f m from the pitch" % back)
		for place in Seating.places(ground):
			var at := place.at.origin
			check(place.tier == Seating.TIERS or absf(at.x - middle) > 1.3 or at.z > -13.2
					or place.kind == Seating.Kind.STANDING, "nobody sits in it")


func test_everybody_has_a_place_of_their_own_and_sees_the_pitch() -> void:
	for shape: Seating.Shape in Seating.Shape.values():
		_check_places(_full(shape))


func _check_places(ground: GroundData) -> void:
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
	var stands := func(place: Seating.Place) -> bool: return place.kind == Seating.Kind.STANDING
	var lot := _lot()
	lot.side_benches = 3
	var there := Seating.places(lot)
	check(there.slice(0, Seating.STANDING).all(stands)
			and there.filter(stands).size() == Seating.STANDING,
			"those who stand by the lines come first")
	lot.stand_north = 1
	check(not Seating.places(lot).any(func(place: Seating.Place) -> bool:
			return stands.call(place) and place.side == Seating.Stand.NORTH)
			and Seating.places(lot).any(stands), "but not where a stand has been built")
	check(not first.any(stands), "nobody stands in front of the seats of a complete ground")


func test_lights_and_the_scoreboard_have_room() -> void:
	for tiers in Seating.TIERS + 1:
		var ground := _lot()
		ground.side_benches = 3
		ground.kiosk = 3
		for key in Seating.SIDE_KEYS + Seating.CORNER_KEYS:
			ground.set(key, tiers)
		var before := Seating.walls(ground)
		var places := Seating.places(ground)
		for lights in range(1, 7):
			ground.lights = lights
			ground.scoreboard = mini(lights, 3)
			var added := Seating.walls(ground).slice(before.size())
			check(added.size() == mini(lights, 4) + 1, "a body for every mast and the board")
			var met := 0
			for body: AABB in added:
				check(maxf(body.position.x, -body.end.x) > 23.1
						or maxf(body.position.z, -body.end.z) > 13.1, "none in the cage")
				for other in before:
					met += int(body.intersects(other))
				for place in places:
					var head := place.at.origin + Vector3.UP * (1.6 if place.kind
							== Seating.Kind.STANDING else 0.8)
					met += int(body.grow(0.15).has_point(head))
			check(met == 0, "nothing and nobody is in their way (%d tiers, step %d: %d)"
					% [tiers, lights, met])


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


func _full(shape := Seating.Shape.ANGULAR) -> GroundData:
	var ground := _lot()
	for key in Seating.SIDE_KEYS:
		ground.set(key, Seating.TIERS)
	ground.side_benches = 3
	ground.kiosk = 3
	ground.adverts = 4
	for key in Seating.CORNER_KEYS:
		ground.set(key, Seating.TIERS)
	ground.corner_shape = shape
	return ground
