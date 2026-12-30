# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The ground of a career: what it starts as, building it up step by step and
## several steps at once, the money that pays for it and where that comes
## from, and saving both.

const OWN := "canalside-otters"
const COURT := HomeGround.Floor.COURT
const TURF := HomeGround.Floor.TURF
const FULL: Array[int] = [9, 6, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 6, 3]


func _career(seed_value := 1, own := OWN) -> Career:
	return Career.create(TeamDatabase.built_in_teams(), own, seed_value, "Test")


## A result of the next match of the person's team with so many goals for
## and against it.
func _result(career: Career, scored: int, conceded: int) -> MatchResult:
	var fixture := career.season.next_fixture()
	var home := fixture.home == career.own_id
	var result := MatchResult.new()
	result.team_ids = [fixture.home, fixture.away]
	result.score = [scored if home else conceded, conceded if home else scored]
	return result


## Plays on to the next match of the person's team and gives it this result.
func _play(career: Career, scored: int, conceded: int, given_up := false) -> void:
	while not career.season.awaits_result():
		career.finish_matchday()
	var result := _result(career, scored, conceded)
	result.given_up = given_up
	career.record_result(result)
	career.finish_matchday()


## What the last match was worth without what those who watched paid.
func _pay(career: Career) -> int:
	var sum := 0
	for entry in career.latest_income():
		if not (entry["text"] as String).begins_with("Gate") \
				and not entry["text"] in ["Kiosk", "Advertising"]:
			sum += entry["amount"]
	return sum


func _copy(career: Career) -> Career:
	return Career.from_dict(JSON.parse_string(JSON.stringify(career.to_dict())))


func test_a_career_starts_on_an_empty_lot() -> void:
	var career := _career()
	var ground := career.home_ground()
	check(career.money == 0 and career.home.built() == 0 and career.income.is_empty(),
			"there is no money yet and nothing is built")
	check(ground.problem() == "" and ground.goals == GroundData.Goals.BINS
			and ground.surface == GroundData.PitchSurface.EARTH
			and ground.lines == GroundData.Lines.SCRAPED
			and ground.enclosure == GroundData.Enclosure.OPEN
			and ground.setting == GroundData.Setting.LOT,
			"bins, earth, lines scraped with a heel and nothing around")
	check(HomeGround.all_steps() == 60 and not career.home.is_complete(),
			"there are 60 steps to build (%d)" % HomeGround.all_steps())
	var cost := career.home.cost([9, 6, 3, 3, 3])
	check(cost == 8610, "those of the pitch cost 8,610 (%d)" % cost)
	cost = career.home.cost(FULL)
	check(cost == 38550, "and all of them 38,550 (%d)" % cost)
	check(career.home.capacity() == Seating.STANDING and career.usual_crowd() > 0,
			"and a few people come all the same")


## Every step changes something that can be seen, and makes a ground a match
## can be played at.
func test_every_step_is_a_ground_of_its_own() -> void:
	for floor: HomeGround.Floor in [COURT, TURF]:
		for part in HomeGround.PARTS.size():
			var before := HomeGround.new()
			before.steps[HomeGround.Part.BOARDS] = 3 if part == HomeGround.Part.FENCE else 0
			before.floor = floor
			if HomeGround.CORNERS.has(part):
				for stand in HomeGround.STANDS:
					before.steps[stand] = 3
			for step in range(1, HomeGround.step_count(part as HomeGround.Part) + 1):
				var wanted := before.steps.duplicate()
				wanted[part] = step
				var after := before.preview(wanted, floor)
				var label := "%s, step %d" % [HomeGround.PARTS[part]["name"], step]
				check(after.ground().problem() == "", "%s is a sound ground" % label)
				check(not after.ground().looks_like(before.ground()),
						"%s looks different from the one before" % label)
				check(HomeGround.step_name(part as HomeGround.Part, step, floor) != ""
						and HomeGround.price(part as HomeGround.Part, step) > 0,
						"%s has a name and a price" % label)
				before = after


func test_building_needs_money_and_what_it_stands_on() -> void:
	var career := _career()
	career.money = 100
	check(not career.build([2, 0, 0, 0, 0]) and career.money == 100
			and career.home.built() == 0, "150 are not there")
	check(career.build([1, 0, 1, 0, 0]) and career.money == 20 and career.home.built() == 2,
			"60 and 20 are, and pay for two parts at once")
	check(career.home_ground().goals == GroundData.Goals.OLD_PLANKS
			and career.home_ground().lines == GroundData.Lines.ROPE, "both are there")
	check(not career.build([1, 0, 1, 0, 0]), "building nothing is no building")
	career.money = 5000
	check(not career.build([0, 0, 1, 0, 0]), "nothing is taken down")
	check(not career.build([1, 0, 1, 2, 1]) and career.home.problem([1, 0, 1, 2, 1])
			== HomeGround.NEEDS_BOARDS, "a fence needs solid boards")
	check(career.build([1, 0, 1, 3, 1]) and career.money == 5000 - 80 - 120 - 180 - 300,
			"which can be built in the same go")
	check(career.home_ground().enclosure == GroundData.Enclosure.LOW_FENCE, "a low fence stands")
	check(not career.build([1, 0, 1, 3, 1, 2, 0, 1])
			and career.home.problem([1, 0, 1, 3, 1, 2, 0, 1]) == HomeGround.NEEDS_BENCHES,
			"a stand needs benches in every corner")
	check(career.build([1, 0, 1, 3, 1, 3, 0, 1]) and career.home_ground().stand_east == 1
			and career.home_ground().side_benches == 3 and career.home.capacity() == 98,
			"which can be built with it")
	check(not career.build([1, 7, 1, 3, 1]) and not career.build([1, 0]),
			"there is no step after the last")
	check(not _career(1, "").build([1, 0, 0, 0, 0]), "whoever only watches has no ground")


func test_the_floor_is_chosen_once() -> void:
	var career := _career()
	career.money = 10000
	check(career.build([0, 5, 0, 0, 0], TURF)
			and career.home_ground().surface == GroundData.PitchSurface.TURF, "turf is laid")
	check(career.build([0, 6, 0, 0, 0], COURT)
			and career.home_ground().surface == GroundData.PitchSurface.TURF,
			"and stays, whatever is asked for with the next step")


func test_a_corner_needs_its_neighbours_and_one_shape() -> void:
	var career := _career()
	career.money = 45000
	var wanted: Array[int] = [0, 0, 0, 0, 0, 3, 1, 0, 0, 0, 1, 0]
	check(career.home.problem(wanted) == HomeGround.NEEDS_NEIGHBOURS
			and not career.build(wanted), "the east stand is missing")
	wanted[HomeGround.Part.STAND_EAST] = 2
	wanted[HomeGround.Part.CORNER_NORTH_EAST] = 2
	check(career.home.problem(wanted) == HomeGround.TOO_HIGH, "the north stand is too low")
	wanted[HomeGround.Part.CORNER_NORTH_EAST] = 1
	check(career.home.is_shape_open() and career.build(wanted, COURT, Seating.Shape.ROUND),
			"one tier can stand between them, built in the same go")
	check(career.home_ground().corner_shape == Seating.Shape.ROUND
			and not career.home.is_shape_open(), "it is round")
	wanted[HomeGround.Part.STAND_SOUTH] = 1
	wanted[HomeGround.Part.CORNER_SOUTH_EAST] = 1
	check(career.build(wanted, COURT, Seating.Shape.ANGULAR)
			and career.home_ground().corner_shape == Seating.Shape.ROUND,
			"and so are all that come after it")
	check(_copy(career).home_ground().looks_like(career.home_ground()), "and after a break")
	var values := career.home.to_dict()
	values["stand_north"] = 0
	check(HomeGround.from_dict(values).steps[HomeGround.Part.CORNER_NORTH_EAST] == 0,
			"a saved corner without its stands is gone")


func test_matches_bring_in_money() -> void:
	var career := _career(3)
	var pay: Array = Earnings.MATCH_PAY[career.season.division_of(OWN)]
	_play(career, 2, 1)
	check(_pay(career) == pay[0] + 2 * Earnings.GOAL, "a win and two goals (%d)" % _pay(career))
	check(Earnings.sum(career.latest_income()) == career.money, "is what there is now")
	_play(career, 0, 1)
	check(_pay(career) == pay[2], "a defeat brings less (%d)" % _pay(career))
	_play(career, 9, 0)
	check(_pay(career) == pay[0] + Earnings.MOST_GOALS * Earnings.GOAL + Earnings.CLEAN_SHEET,
			"nine goals are paid as five (%d)" % _pay(career))
	_play(career, 1, 0)
	var second := _pay(career)
	_play(career, 1, 0)
	check(_pay(career) - second == Earnings.RUN,
			"the third win in a row brings something on top")


func test_those_who_watch_pay_at_home() -> void:
	var career := _career(7)
	career.money = 45000
	check(career.build(FULL), "everything is built")
	var room := career.home.capacity()
	check(room == 1732 and career.home.is_complete(), "with room for 1732")
	var had := career.money
	var gates := 0
	var last_day := -1
	while career.due() == Career.Stage.SEASON:
		if career.season.awaits_result():
			var at_home := career.season.next_fixture().home == OWN
			var crowd := career.crowd(career.season.day)
			var kiosk := career.reputation.kiosk
			var adverts := career.reputation.adverts
			check(crowd == career.crowd(career.season.day) and crowd > room / 2 and crowd <= room,
					"%d come" % crowd)
			career.record_result(_result(career, 1, 0))
			var paid := Earnings.sum(career.latest_income()) - _pay(career)
			check(paid == (Earnings.sum(Earnings.gate_lines(crowd, kiosk, adverts)) if at_home
					else 0), "and pay at home only (%d)" % paid)
			gates += paid
			last_day = career.season.day
		career.finish_matchday()
	check(last_day > 0 and gates > 7 * 450 and career.money - had > gates,
			"the gate is a good part of the income (%d of %d)" % [gates, career.money - had])
	check(career.reputation.kiosk == 3 and career.reputation.adverts == 4,
			"and who wins all the time has it all")


func test_giving_up_brings_nothing() -> void:
	var career := _career(3)
	_play(career, 0, 3, true)
	check(career.money == 0 and career.income.is_empty(), "no money for a match given up")
	_play(career, 3, 0, true)
	check(career.money > 0, "but for one the others gave up")
	var values := MatchResult.new()
	values.given_up = true
	check(MatchResult.from_dict(values.to_dict()).given_up, "which a saved result remembers")


func test_a_season_ends_with_a_prize() -> void:
	var career := _career(3)
	var division := career.season.division_of(OWN)
	while career.due() == Career.Stage.SEASON:
		if career.season.awaits_result():
			career.record_result(_result(career, 2, 0))
		career.finish_matchday()
	var last := career.latest_income()
	check(Earnings.sum(last) == Earnings.PRIZES[division][0] + Earnings.CUP,
			"for the title and the cup (%s)" % [last])
	check(Earnings.season_lines(0, 8, "Round of 16").is_empty(), "the last get nothing")
	var had := career.money
	career.finish_summer()
	check(career.money == had, "and the summer costs nothing")
	check(career.income.size() <= Career.INCOME_KEPT, "old lines are forgotten")


func test_ground_and_money_are_saved() -> void:
	var career := _career(4)
	career.money = 9000
	check(career.build([4, 5, 2, 3, 2], TURF), "a good part of it is built")
	_play(career, 4, 0)
	_play(career, 3, 2)
	var copy := _copy(career)
	check(copy.money == career.money and copy.home.steps == career.home.steps
			and copy.home.floor == TURF and copy.income == career.income,
			"they come back (%d, %s, %s, %s)" % [copy.money, copy.home.steps, copy.income,
			career.income])
	_play(career, 1, 0)
	_play(copy, 1, 0)
	check(copy.money == career.money, "and so does how often the team has won in a row")
	var old := career.to_dict()
	for key: String in ["home", "money", "income", "run"]:
		old.erase(key)
	var before := Career.from_dict(JSON.parse_string(JSON.stringify(old)))
	check(before != null and before.money == 0 and before.home.built() == 0,
			"a career from before there was money starts on the lot")
	var odd := HomeGround.from_dict({"goals": 99, "surface": -4, "boards": "x", "fence": 3})
	check(odd.steps == ([9, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] as Array[int]),
			"steps that do not exist are put right")


func test_home_matches_are_played_on_it() -> void:
	var career := _career(5)
	career.money = 60
	career.build([1, 0, 0, 0, 0])
	var session := CareerSession.new(career)
	var at_home := 0
	var away := 0
	while career.due() == Career.Stage.SEASON:
		var setup := session.make_setup()
		if setup != null and setup.teams[0].id == OWN:
			at_home += 1
			check(setup.ground != null and setup.ground.goals == GroundData.Goals.OLD_PLANKS,
					"a home match is played between planks")
			check(setup.create_sim().pitch.wooden, "which the ball feels")
		elif setup != null:
			away += 1
			check(setup.ground == null, "away it is the ground of the others")
		if setup != null:
			career.record_result(career.quick_result())
		career.finish_matchday()
	check(at_home >= 7 and away >= 7, "both happen (%d, %d)" % [at_home, away])


func test_a_better_division_pays_better() -> void:
	for rows: Array[Array] in [Earnings.MATCH_PAY, Earnings.PRIZES]:
		check(rows.size() == Season.DIVISION_NAMES.size(), "every division has its row")
		for division in rows.size():
			var row := rows[division]
			for i in row.size():
				check(row[i] > 0 and (i == 0 or row[i] <= row[i - 1]),
						"a better result is never worth less")
				check(division == 0 or row[i] < rows[division - 1][i],
						"and it is worth more a division higher")
	check(Earnings.CROWDS.size() == Season.DIVISION_NAMES.size(), "every division draws its crowd")
	for division in range(1, Earnings.CROWDS.size()):
		check(Earnings.crowd(1000, 1.0, division, 1.0) < Earnings.crowd(1000, 1.0, division - 1,
				1.0), "more people come a division higher")
	check(Earnings.season_lines(3, 1, "").size() == 1
			and Earnings.season_lines(3, 8, "").is_empty(),
			"the last of all go home with nothing")


func test_lights_let_matches_be_played_later() -> void:
	var home := HomeGround.new()
	var played := func() -> Array:
		var season := Season.create(TeamDatabase.built_in_teams(), "canalside-otters", 1)
		var found := {}
		for day in season.matchday_count():
			found[season.time_on(day, home.times())] = true
		var keys := found.keys()
		keys.sort()
		return keys
	for lights in 7:
		home.steps[HomeGround.Part.FLOODLIGHTS] = lights
		var wanted := range(1 if lights < 2 else 2 if lights < 4 else 3)
		check(played.call() == wanted, "%d lights: %s" % [lights, played.call()])
	var ground := home.ground()
	check(ground.lights == 6 and ground.scoreboard == 0, "the ground has them")
	home.steps[HomeGround.Part.SCOREBOARD] = 2
	check(home.ground().scoreboard == 2, "and a scoreboard")
	check(HomeGround.from_dict(home.to_dict()).steps == home.steps, "both are saved")
	home.steps.assign(FULL)
	check_between(home.appeal(), 0.95, 1.0, "a complete ground is nearly full")


func test_a_corner_costs_a_little_less_than_a_stand() -> void:
	for step in range(1, Seating.TIERS + 1):
		for corner in HomeGround.CORNERS:
			for stand in HomeGround.STANDS:
				var less := HomeGround.price(corner, step)
				var more := HomeGround.price(stand, step)
				check(less < more and less > more * 0.45, "%s, tier %d: %d, %s: %d" % [
						HomeGround.PARTS[corner]["name"], step, less,
						HomeGround.PARTS[stand]["name"], more])
