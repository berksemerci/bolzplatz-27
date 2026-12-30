# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## How players change from one season to the next: growing, slowing down,
## stopping, the youngsters who come after them, what a player is worth and
## who plays.

const LEGS: Array[StringName] = [&"pace", &"acceleration", &"stamina"]


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## A player for this position of this age and rating, who can grow to
## `potential`.
func _player(rng: RandomNumberGenerator, role: int, age: int, rating: float,
		potential: float) -> CareerPlayer:
	var person := CareerPlayer.new()
	person.data = TeamDatabase.make_player(rng, role as PlayerSim.Role, rating)
	Development.set_rating(person.data, rating)
	person.age = age
	person.potential = potential
	return person


## The mean change of the rating of so many players in one summer.
func _mean_change(rng: RandomNumberGenerator, age: int, gap: float, share: float,
		count := 400, keepers := false) -> float:
	var sum := 0.0
	for i in count:
		var person := _player(rng, 0 if keepers else 1 + i % 4, age, 0.55, 0.55 + gap)
		var before := person.rating()
		Development.develop(person, share, rng)
		sum += person.rating() - before
	return sum / count


## The mean change of one rating of so many players in one summer.
func _mean_loss(rng: RandomNumberGenerator, age: int, rating: StringName, keepers := false,
		count := 400) -> float:
	var sum := 0.0
	for i in count:
		var person := _player(rng, 0 if keepers else 1 + i % 4, age, 0.6, 0.6)
		var before: float = person.data.attributes.get(rating)
		Development.develop(person, 1.0, rng)
		sum += person.data.attributes.get(rating) - before
	return sum / count


## How far the best rating of a player lies above the mean of his others.
func _standing_out(player: PlayerData) -> float:
	var values: Array[float] = []
	for rating in PlayerAttributes.NAMES:
		if rating != &"handling" or player.is_keeper():
			values.append(player.attributes.get(rating))
	values.sort()
	var others := 0.0
	for value in values.slice(0, values.size() - 1):
		others += value / (values.size() - 1)
	return values[-1] - others


## A squad of players with these positions and ratings, with keys from 1 up.
func _squad(rng: RandomNumberGenerator, roles: Array[int],
		ratings: Array[float]) -> Array[CareerPlayer]:
	var squad: Array[CareerPlayer] = []
	for i in roles.size():
		var person := _player(rng, roles[i], 25, ratings[i], ratings[i])
		person.id = i + 1
		squad.append(person)
	return squad


func test_the_young_grow_and_most_of_all_those_who_play() -> void:
	var rng := _rng(1)
	var played := 0.0
	var benched := 0.0
	var sound := true
	var count := 500
	for i in count:
		for share: float in [1.0, 0.0]:
			var person := _player(rng, i % 5, 18, 0.5, 0.7)
			var before := person.rating()
			Development.develop(person, share, rng)
			var rise := person.rating() - before
			if person.age != 19 or rise <= 0.0 or person.rating() > person.potential:
				sound = false
			if share > 0.5:
				played += rise / count
			else:
				benched += rise / count
	check(sound, "everybody is a year older, better than before and below what he can become")
	check_between(played, 0.066, 0.086, "who played every match covers 38 % of the way")
	check_between(benched, 0.025, 0.036, "who sat on the bench covers 15 % of it")
	check_near(_mean_change(rng, 18, 0.2, 0.5), (played + benched) / 2.0, 0.008,
			"and who played every other match lies between them")
	check_near(_mean_change(rng, 18, 0.1, 1.0), played / 2.0, 0.006,
			"half as far from his potential, a player grows half as much")
	check(_mean_change(rng, 18, 0.0, 1.0) == 0.0 and _mean_change(rng, 18, -0.1, 1.0) == 0.0,
			"somebody who is where he can get stays there")


func test_growing_ends_with_the_years() -> void:
	var rng := _rng(2)
	var last := 1.0
	for age: int in [17, 20, 22, 24, 26]:
		var rise := _mean_change(rng, age, 0.2, 1.0)
		check(rise < last + 0.004 and rise > 0.01,
				"at %d a player still grows, but no more than before (%.3f)" % [age, rise])
		last = rise
	check_near(_mean_change(rng, 17, 0.2, 1.0), _mean_change(rng, 19, 0.2, 1.0), 0.008,
			"up to nineteen everybody grows as fast")
	check(_mean_change(rng, 28, 0.2, 1.0) == 0.0, "at twenty-eight nobody grows any more")
	check(_mean_change(rng, 31, 0.2, 1.0) < -0.005, "and after thirty a player gets worse")
	check(Development.growth_rate(16) == Development.GROWTH
			and Development.growth_rate(19) == Development.GROWTH
			and Development.growth_rate(28) == 0.0 and Development.growth_rate(40) == 0.0
			and Development.growth_rate(23) < Development.growth_rate(22),
			"the share of the way a player covers shrinks from nineteen to twenty-eight")


func test_around_thirty_the_legs_go_first() -> void:
	var rng := _rng(3)
	for rating in LEGS:
		var at_29 := _mean_loss(rng, 29, rating)
		var at_32 := _mean_loss(rng, 32, rating)
		var at_35 := _mean_loss(rng, 35, rating)
		check_between(at_29, -0.010, -0.004, "at 29 a little %s is lost" % rating)
		check_between(at_32, -0.032, -0.024, "at 32 more")
		check(at_35 < at_32 - 0.01, "and at 35 more still (%.3f)" % at_35)
		check(_mean_loss(rng, 27, rating) == 0.0, "at 27 no %s is lost" % rating)
	for rating: StringName in [&"passing", &"control"]:
		check(_mean_loss(rng, 36, rating) == 0.0, "%s holds at any age" % rating)
	check(_mean_loss(rng, 31, &"shooting") == 0.0, "the shot holds until thirty-one")
	check_between(_mean_loss(rng, 34, &"shooting"), -0.016, -0.008, "and then goes slowly")
	check(_mean_loss(rng, 38, &"handling") == 0.0, "the hands of an outfield player do not count")
	var fielder := _mean_change(rng, 33, 0.0, 1.0)
	var keeper := _mean_change(rng, 33, 0.0, 1.0, 400, true)
	check(fielder < -0.012 and keeper > fielder * 0.5 and keeper <= 0.0,
			"a goalkeeper of 33 loses much less than the others (%.3f, %.3f)" % [keeper, fielder])
	check(_mean_loss(rng, 32, &"handling", true) == 0.0
			and _mean_loss(rng, 36, &"handling", true) < -0.015,
			"his hands hold until thirty-two and go after that")
	check_near(_mean_loss(rng, 33, &"pace", true), _mean_loss(rng, 31, &"pace"), 0.004,
			"and his legs are those of somebody two years younger")


func test_a_summer_is_written_down_and_stays_within_bounds() -> void:
	var rng := _rng(4)
	var sound := true
	var said := ""
	for i in 300:
		var person := _player(rng, i % 5, 17 + i % 20, 0.3 + 0.002 * i, 0.5 + 0.0015 * i)
		var before := person.data.attributes.copy()
		var rating_before := person.rating()
		Development.develop(person, rng.randf(), rng)
		for rating in PlayerAttributes.NAMES:
			var now: float = person.data.attributes.get(rating)
			var change: float = person.changes.get(String(rating), 0.0)
			if absf(before.get(rating) + change - now) > 0.0000001 \
					or now != SavedValues.thousandth(now) \
					or change != SavedValues.thousandth(change) \
					or person.changes.get(String(rating), 1.0) == 0.0:
				sound = false
				said = "%s of player %d" % [rating, i]
		if absf(person.rating_before() - rating_before) > 0.000001 \
				or absf(person.rating_change() - (person.rating() - rating_before)) > 0.000001:
			sound = false
			said = "the rating of player %d" % i
	check(sound, "what changed in a summer is written down to three decimals (%s)" % said)
	var weak := _player(rng, 3, 30, 0.02, 0.02)
	var strong := _player(rng, 3, 17, 0.99, 2.0)
	for year in 12:
		Development.develop(weak, 1.0, rng)
		Development.develop(strong, 1.0, rng)
		strong.age = 17
	for rating in PlayerAttributes.NAMES:
		if rating == &"handling":
			continue
		check_between(weak.data.attributes.get(rating), Development.LOWEST, 1.0,
				"%s does not fall out of the bottom" % rating)
		check_between(strong.data.attributes.get(rating), 0.0, Development.HIGHEST,
				"%s does not go through the roof" % rating)
	check(weak.data.attributes.pace == Development.LOWEST
			and strong.data.attributes.pace == Development.HIGHEST and weak.age == 42,
			"the limits were reached")


func test_the_old_stop() -> void:
	var person := CareerPlayer.new()
	person.data.role = PlayerSim.Role.FORWARD_LEFT
	var last := 0.0
	for age in range(17, 45):
		person.age = age
		var chance := Development.retire_chance(person)
		check(chance >= last and chance >= 0.0 and chance <= 1.0,
				"at %d the chance to stop is no smaller than before (%.2f)" % [age, chance])
		last = chance
	person.age = 32
	check(Development.retire_chance(person) == 0.0, "nobody stops before thirty-three")
	person.age = 33
	check_near(Development.retire_chance(person), 0.12, 0.0001, "at 33 one in eight stops")
	person.age = 36
	check_near(Development.retire_chance(person), 0.6, 0.0001, "at 36 three in five")
	person.age = 39
	check(Development.retire_chance(person) == 1.0, "nobody plays at thirty-nine")
	person.data.role = PlayerSim.Role.KEEPER
	check_near(Development.retire_chance(person), 0.76, 0.0001,
			"but a goalkeeper, who goes two years later")
	person.age = 34
	check(Development.retire_chance(person) == 0.0 and Development.years(person) == 32,
			"and never before thirty-five")


func test_a_newcomer_is_young_and_good_at_one_thing() -> void:
	var rng := _rng(5)
	var ages := {16: 0, 17: 0, 18: 0}
	var sound := true
	var said := ""
	var standing_out := 0.0
	var usual := 0.0
	var gaps := {16: 0.0, 17: 0.0, 18: 0.0}
	var count := 600
	for i in count:
		var promise := 0.5 + 0.25 * rng.randf()
		var person := Development.newcomer(rng, (i % 5) as PlayerSim.Role, promise)
		var words := person.data.name.split(" ")
		if not ages.has(person.age) or int(person.data.role) != i % 5 \
				or absf(person.potential - promise) > 0.0006 or words.size() != 2 \
				or not TeamDatabase.FIRST_NAMES.has(words[0]) or person.data.look < 0 \
				or person.data.look > PlayerLook.LAST or not person.changes.is_empty() \
				or person.matches != 0:
			sound = false
			said = "%s, %d" % [person.data.name, person.age]
			continue
		ages[person.age] += 1
		var gap := person.potential - person.rating()
		gaps[person.age] += gap
		if absf(gap - Development.START_GAP - 0.03 * (17 - person.age)) > 0.045:
			sound = false
			said = "%s is %.3f below his potential at %d" % [person.data.name, gap, person.age]
		standing_out += _standing_out(person.data) / count
		usual += _standing_out(TeamDatabase.make_player(rng, (i % 5) as PlayerSim.Role,
				0.5)) / count
	check(sound, "a newcomer has a name, a look, an age and ratings below his potential (%s)"
			% said)
	check(ages[16] > 100 and ages[18] > 100 and ages[17] > ages[16] and ages[17] > ages[18],
			"he is around seventeen: %s" % [ages])
	check(gaps[16] / ages[16] > gaps[17] / ages[17] + 0.02
			and gaps[17] / ages[17] > gaps[18] / ages[18] + 0.02,
			"the younger he is, the more he has ahead of him")
	check(standing_out > 0.13 and standing_out > usual + 0.04,
			"his best rating stands out by %.3f, that of any player by %.3f" % [standing_out,
			usual])
	check(Development.newcomer(rng, PlayerSim.Role.KEEPER, 0.1).potential
			== Development.LOWEST_PROMISE and Development.newcomer(rng, PlayerSim.Role.KEEPER,
			1.5).potential == Development.HIGHEST_PROMISE, "what he can become has its limits")
	var keeper := Development.newcomer(rng, PlayerSim.Role.KEEPER, 0.7)
	var forward := Development.newcomer(rng, PlayerSim.Role.FORWARD_LEFT, 0.7)
	check(keeper.data.attributes.handling > forward.data.attributes.handling + 0.1
			and forward.data.attributes.handling == 0.3, "and a goalkeeper has hands")


func test_a_good_team_draws_good_youngsters() -> void:
	var pull := func(rating: float) -> float: return Development.promise(1, rating, 0.6)
	check(pull.call(0.6) == Development.DIVISION_LEVELS[1],
			"an average team draws the youngsters of its division")
	check_near(pull.call(0.7) - pull.call(0.6), 0.1 * Development.PULL, 0.0001,
			"a better team draws better ones, but not by as much")
	check_near(pull.call(0.5) - pull.call(0.6), -0.1 * Development.PULL, 0.0001,
			"and a worse team worse ones")
	check(pull.call(0.95) == pull.call(0.6 + Development.PULL_REACH)
			and pull.call(0.2) == pull.call(0.6 - Development.PULL_REACH),
			"beyond a point it makes no difference")
	check(Development.DIVISION_LEVELS.size() == Season.DIVISION_NAMES.size(),
			"every division has its level")
	for division in range(1, Development.DIVISION_LEVELS.size()):
		check(Development.promise(division, 0.2, 0.6) < Development.promise(division, 0.95, 0.6)
				and Development.promise(division, 0.5, 0.5)
				< Development.promise(division - 1, 0.6, 0.6) - 0.04,
				"youngsters are better where the division is better")
	check(Development.promise(3, 0.2, 0.6) > Development.LOWEST_PROMISE
			and Development.promise(0, 0.95, 0.6) + 3.0 * Development.PROMISE_SPREAD < 1.0,
			"nobody is lost and nobody runs away")


func test_a_whole_team_is_brought_to_a_level() -> void:
	var first := TeamDatabase.built_in_teams()[0]
	for wanted: float in [0.39, 0.85, first.rating()]:
		var team := TeamData.from_dict(first.to_dict())
		Development.set_level(team, wanted)
		check_near(team.rating(), wanted, 0.012, "the team is as good as was asked for")
		var in_range := true
		var in_order := true
		var hands := true
		for i in team.players.size():
			var player := team.players[i]
			var before := first.players[i]
			for one in PlayerAttributes.NAMES:
				var now: float = player.attributes.get(one)
				if now < Development.LOWEST or now > Development.HIGHEST:
					in_range = false
				for other in PlayerAttributes.NAMES:
					if one != &"handling" and other != &"handling" and before.attributes.get(one) \
							> before.attributes.get(other) and now < player.attributes.get(other):
						in_order = false
			if not player.is_keeper() \
					and player.attributes.handling != before.attributes.handling:
				hands = false
		check(in_range, "no rating leaves its range")
		check(in_order, "everybody keeps his strengths and his weaknesses")
		check(hands, "and nobody outside the goal learns to catch or forgets it")


func test_who_is_there_at_the_start_has_what_his_age_leaves_him() -> void:
	var rng := _rng(6)
	var ahead := {17: 0.0, 22: 0.0, 27: 0.0}
	var count := 300
	var sound := true
	for i in count:
		var player := TeamDatabase.make_player(rng, (i % 5) as PlayerSim.Role, 0.6)
		for age: int in ahead:
			var potential := Development.starting_potential(player, age, rng)
			ahead[age] += (potential - player.rating()) / count
			if potential < player.rating() - 0.0006 or potential > Development.HIGHEST_PROMISE:
				sound = false
		if absf(Development.starting_potential(player, 28, rng) - player.rating()) > 0.0006 \
				or absf(Development.starting_potential(player, 33, rng) - player.rating()) > 0.0006:
			sound = false
	check(sound, "nobody can become worse than he is, and from 28 on he is what he can be")
	check(ahead[17] > 0.09 and ahead[17] > ahead[22] * 3.0 and ahead[22] > ahead[27] * 3.0
			and ahead[27] > 0.0, "the younger, the more is ahead of him: %s" % [ahead])
	var star := TeamDatabase.make_player(rng, PlayerSim.Role.FORWARD_LEFT, 0.9)
	Development.set_rating(star, 0.96)
	check(Development.starting_potential(star, 18, rng) >= star.rating() - 0.0006,
			"also for somebody who is better than anybody can become")


func test_a_player_is_worth_his_rating_and_his_years() -> void:
	var rng := _rng(7)
	var person := _player(rng, 3, 24, 0.6, 0.6)
	check(person.value() == person.rating(), "at twenty-four a player is worth his rating")
	var last := 10.0
	for age in range(16, 40):
		person.age = age
		check(person.value() < last, "at %d he is worth less than a year before (%.3f)"
				% [age, person.value()])
		last = person.value()
	person.age = 17
	check_near(person.value() - person.rating(), 7 * Development.YOUTH_CREDIT, 0.0001,
			"every year of youth counts")
	person.age = 33
	check_near(person.value() - person.rating(), -4 * Development.AGE_DEBIT
			- 5 * Development.OLD_DEBIT, 0.0001, "and the last years count most")
	var keeper := _player(rng, 0, 26, 0.6, 0.6)
	person.age = 24
	check_near(keeper.value() - keeper.rating(), person.value() - person.rating(), 0.0001,
			"a goalkeeper is worth what somebody two years younger is")
	var better := _player(rng, 3, 24, 0.61, 0.61)
	better.id = 2
	person.id = 1
	check(Development.is_better(better, person) and not Development.is_better(person, better)
			and Development.is_worth_more(better, person), "the better of two comes first")
	better.age = 30
	check(Development.is_better(better, person) and Development.is_worth_more(person, better),
			"but six years can be worth more than a hundredth")
	var twin := _player(rng, 3, 24, 0.6, 0.6)
	twin.data.attributes = person.data.attributes.copy()
	twin.id = 3
	check(Development.is_better(person, twin) and not Development.is_better(twin, person)
			and Development.is_worth_more(person, twin), "of two equals the one with the lower key")


func test_the_best_five_are_chosen_by_position() -> void:
	var rng := _rng(8)
	var roles: Array[int] = [0, 1, 2, 3, 4, 0, 1, 4]
	var squad := _squad(rng, roles, [0.5, 0.6, 0.48, 0.6, 0.46, 0.7, 0.65, 0.7])
	var order := Development.best_order(squad)
	var keys: Array[int] = []
	for person in order:
		keys.append(person.id)
	check(keys == [6, 7, 2, 4, 8, 1, 3, 5], "the best of each position play, each on his side, "
			+ "and the bench follows by rating: %s" % [keys])
	check(squad[0].id == 1 and squad.size() == 8, "the squad that was handed in is as it was")
	var sides := _squad(rng, roles, [0.5, 0.5, 0.7, 0.5, 0.7, 0.4, 0.6, 0.4])
	order = Development.best_order(sides)
	check(order[1].id == 7 and order[2].id == 3 and order[3].id == 4 and order[4].id == 5,
			"a left one plays on the left even if the right one is better")
	var forwards_only: Array[int] = [0, 3, 4, 3, 4, 3, 4, 3]
	order = Development.best_order(_squad(rng, forwards_only,
			[0.5, 0.52, 0.54, 0.56, 0.58, 0.6, 0.62, 0.64]))
	check(order[0].id == 1 and order.size() == 8 and order[1].group()
			== CareerPlayer.Group.FORWARD, "without defenders the best who are left defend")
	var best_four := 0
	for person in order.slice(1, 5):
		best_four += person.id
	check(best_four == 5 + 6 + 7 + 8, "and they are the best four")
	var no_keeper: Array[int] = [1, 2, 3, 4, 1, 2, 3, 4]
	order = Development.best_order(_squad(rng, no_keeper,
			[0.5, 0.52, 0.54, 0.56, 0.58, 0.6, 0.62, 0.64]))
	check(order[0].id == 8 and order.size() == 8, "without a goalkeeper the best goes in goal")
	var keepers_only: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	order = Development.best_order(_squad(rng, keepers_only,
			[0.5, 0.52, 0.54, 0.56, 0.58, 0.6, 0.62, 0.64]))
	var seen := {}
	for person in order:
		seen[person.id] = true
	check(order[0].id == 8 and seen.size() == 8, "and a squad of goalkeepers still lines up")
	check(Development.best_order([]).is_empty(), "nobody lines up as nobody")
