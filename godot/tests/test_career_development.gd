# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## How players change from one season to the next: growing, holding, giving
## way, the last season, the youngsters who come after them, what a player is
## worth and who plays.

const BODY: Array[StringName] = [&"pace", &"acceleration", &"stamina", &"strength", &"jumping"]
const SKILL: Array[StringName] = [&"control", &"passing", &"shooting", &"heading"]
## How many positions there are to be at home in; the first is in goal.
const POSITIONS := PlayerSim.Role.MIDFIELDER + 1
const OUTFIELD := POSITIONS - 1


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
		form := 1.0, count := 400) -> float:
	var sum := 0.0
	for i in count:
		var person := _player(rng, i % POSITIONS, age, 0.55, 0.55 + gap)
		var before := person.rating()
		Development.develop(person, share, form, rng)
		sum += person.rating() - before
	return sum / count


## The mean change of one rating of so many players of this age in one summer
## in which they had played every match.
func _mean_change_of(rng: RandomNumberGenerator, age: int, rating: StringName, keepers := false,
		level := 0.6, count := 400) -> float:
	var sum := 0.0
	for i in count:
		var person := _player(rng, 0 if keepers else 1 + i % OUTFIELD, age, level, level)
		var before: float = person.data.attributes.get(rating)
		Development.develop(person, 1.0, 1.0, rng)
		sum += person.data.attributes.get(rating) - before
	return sum / count


## The ratings of a player who plays every match with ordinary seasons, one for
## every age from 18 to 35, the mean of `count` of them: his rating, that of
## his body and that of his skill.
func _career_of(share: float, form: float, keepers := false, count := 200) -> Array[Array]:
	var rng := _rng(11)
	var sums: Array[Array] = []
	for age in range(Development.YOUNGEST, Development.LAST_AGE + 1):
		sums.append([0.0, 0.0, 0.0])
	for i in count:
		var role := 0 if keepers else 1 + i % OUTFIELD
		var person := Development.newcomer(rng, role as PlayerSim.Role,
				0.45 + Development.START_GAP)
		for sum in sums:
			sum[0] += person.rating() / count
			for rating in BODY:
				sum[1] += person.data.attributes.get(rating) / (BODY.size() * count)
			for rating in SKILL:
				sum[2] += person.data.attributes.get(rating) / (SKILL.size() * count)
			Development.develop(person, share, form, rng)
	return sums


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


func test_the_ratings_are_those_of_body_and_skill() -> void:
	var names: Array[StringName] = []
	names.append_array(BODY)
	names.append_array(SKILL)
	names.append(&"handling")
	check(PlayerAttributes.NAMES == names, "first the body, then the skill")
	for rating in names:
		check(PlayerAttributes.is_body(rating) == BODY.has(rating), "%s is told apart" % rating)
	check(PlayerScreen.RATING_NAMES.size() == names.size()
			and PlayerScreen.RATING_NAMES[names.find(&"control")] == "Technique"
			and PlayerScreen.RATING_NAMES[names.find(&"shooting")] == "Finishing"
			and PlayerScreen.RATING_NAMES[names.find(&"heading")] == "Heading",
			"and each has a word on the screens")


func test_a_career_goes_up_holds_and_comes_down() -> void:
	for keepers: bool in [false, true]:
		var years := _career_of(1.0, 1.0, keepers)
		var who := "a goalkeeper" if keepers else "a player"
		for i in range(1, years.size()):
			var age := Development.YOUNGEST + i
			var body: float = years[i][1] - years[i - 1][1]
			var skill: float = years[i][2] - years[i - 1][2]
			check(skill > 0.0, "at %d the skill of %s still grows (%+.3f)" % [age, who, skill])
			if age <= 28:
				check(body > 0.004, "at %d so does his body (%+.3f)" % [age, body])
			elif age <= 32:
				check(absf(body) < 0.0001, "at %d his body holds (%+.3f)" % [age, body])
			else:
				check_between(body, -0.065, -0.035, "at %d his body gives way" % age)
				check(body < years[i - 1][1] - years[i - 2][1] - 0.005, "more than a year before")
		check(years[1][0] - years[0][0] > (years[10][0] - years[9][0]) * 2.5,
				"the young grow the fastest (%+.3f at 19, %+.3f at 28)" % [
				years[1][0] - years[0][0], years[10][0] - years[9][0]])
		check_between(years[10][0] - years[0][0], 0.17, 0.23, "up to 28 %s gains 20 points" % who)
		check(years[14][0] > years[10][0] and years[17][0] < years[14][0] - 0.015
				and years[17][0] > years[4][0],
				"he is at his best at 32 (%.3f), and at 35 (%.3f) better than at 22" % [
				years[14][0], years[17][0]])


func test_the_young_grow_and_most_of_all_those_who_play() -> void:
	var rng := _rng(1)
	var played := 0.0
	var benched := 0.0
	var sound := true
	var count := 500
	for i in count:
		for share: float in [1.0, 0.0]:
			var person := _player(rng, i % POSITIONS, 18, 0.5, 0.7)
			var before := person.rating()
			Development.develop(person, share, 1.0, rng)
			var rise := person.rating() - before
			if person.age != 19 or rise <= 0.0 or person.rating() >= person.potential:
				sound = false
			if share > 0.5:
				played += rise / count
			else:
				benched += rise / count
	check(sound, "everybody is a year older, better than before and below what he can become")
	check_between(played, 0.025, 0.032, "who played every match gains three points at 18")
	check_near(benched, played * Development.BENCH_GROWTH, 0.002,
			"who sat on the bench two fifths of it")
	check_near(_mean_change(rng, 18, 0.2, 0.5), (played + benched) / 2.0, 0.003,
			"and who played every other match lies between them")
	check_near(_mean_change(rng, 18, 0.1, 1.0), played / 2.0, 0.003,
			"half as far from what he can become, a player grows half as much")
	for age in range(18, 28):
		check(_mean_change(rng, age, 0.0, 1.0) > 0.004, "but even somebody who is as good as he "
				+ "can become gets better at %d" % age)


func test_a_good_season_makes_a_player_learn_faster() -> void:
	var rng := _rng(2)
	for age: int in [18, 24, 29, 31]:
		var usual := _mean_change(rng, age, 0.1, 1.0)
		check_near(_mean_change(rng, age, 0.1, 1.0, 1.4), usual * 1.4, 0.003,
				"at %d a good season adds to what he learns" % age)
		check_near(_mean_change(rng, age, 0.1, 1.0, 0.7), usual * 0.7, 0.003,
				"and a poor one takes from it")
	var body := 0.0
	for form: float in [0.7, 1.4]:
		var sum := 0.0
		for i in 400:
			var person := _player(rng, 3, 33, 0.6, 0.6)
			Development.develop(person, 1.0, form, rng)
			sum += person.change_of(true) / 400
		check_near(sum, -0.05, 0.002, "what the body loses is the same after any season")
		body = sum
	check(body < 0.0, "it does lose something")
	var good := _career_of(1.0, 1.2)
	var poor := _career_of(1.0, 0.8)
	check_between(good[14][0] - poor[14][0], 0.05, 0.12, "who only had good seasons is better at "
			+ "32 than who only had poor ones (%.3f, %.3f)" % [good[14][0], poor[14][0]])


func test_what_is_missed_does_not_come_back() -> void:
	var rng := _rng(3)
	var missed := 0.0
	var won := 0.0
	for i in 400:
		var person := _player(rng, 3, 20, 0.5, 0.65)
		Development.develop(person, 0.0, 1.0, rng)
		missed += (0.65 - person.potential) / 400
		person = _player(rng, 3, 20, 0.5, 0.65)
		Development.develop(person, 1.0, 1.4, rng)
		won += (person.potential - 0.65) / 400
	check(missed > 0.008, "a summer after a season on the bench costs something for good (%.3f)"
			% missed)
	check(won > 0.004, "and one after a good season brings something for good (%.3f)" % won)
	var star := _player(rng, 3, 20, 0.9, 0.93)
	for year in 8:
		Development.develop(star, 1.0, 1.4, rng)
	check(star.potential <= maxf(Development.HIGHEST_PROMISE, star.rating() + 0.0006)
			and star.rating() < 0.99, "nobody is carried beyond the best there are (%.3f)"
			% star.rating())


func test_after_thirty_two_the_body_gives_way_and_skill_stays() -> void:
	var rng := _rng(4)
	for rating in BODY:
		for keepers: bool in [false, true]:
			check(_mean_change_of(rng, 28, rating, keepers) == 0.0
					and _mean_change_of(rng, 31, rating, keepers) == 0.0,
					"between 28 and 32 %s holds" % rating)
			check_near(_mean_change_of(rng, 32, rating, keepers), -0.04, 0.002,
					"in the summer in which he turns 33 four points of it go")
			check_near(_mean_change_of(rng, 33, rating, keepers), -0.05, 0.002, "then five")
			check_near(_mean_change_of(rng, 34, rating, keepers), -0.06, 0.002, "and then six")
	for rating in SKILL:
		var early := _mean_change_of(rng, 28, rating)
		var late := _mean_change_of(rng, 34, rating)
		check(early > 0.012 and late > 0.003 and late < early,
				"%s still grows, but more slowly (%.3f at 29, %.3f at 35)" % [rating, early, late])
	check(_mean_change_of(rng, 30, &"handling", true) > 0.005
			and _mean_change_of(rng, 34, &"handling", true) > 0.0,
			"and so do the hands of a goalkeeper")
	check(_mean_change_of(rng, 20, &"handling") == 0.0,
			"the hands of an outfield player do not count")
	var perfect := _player(rng, 3, 30, 0.97, 0.97)
	perfect.data.attributes.passing = 0.97
	Development.develop(perfect, 1.0, 1.4, rng)
	check(perfect.data.attributes.passing == 0.97, "who knows everything learns nothing more")


func test_a_summer_is_written_down_and_stays_within_bounds() -> void:
	var rng := _rng(5)
	var sound := true
	var said := ""
	for i in 300:
		var person := _player(rng, i % POSITIONS, 18 + i % 17, 0.3 + 0.002 * i, 0.5 + 0.0015 * i)
		var before := person.data.attributes.copy()
		var rating_before := person.rating()
		Development.develop(person, rng.randf(), rng.randf_range(0.7, 1.4), rng)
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
	var changed := CareerPlayer.new()
	changed.data.role = PlayerSim.Role.FORWARD_LEFT
	changed.changes = {"pace": -0.05, "stamina": -0.05, "passing": 0.02, "heading": 0.02}
	check_near(changed.change_of(true), -0.02, 0.00001, "the body changed by so much on average")
	check_near(changed.change_of(false), 0.01, 0.00001, "and the skill by so much")
	var weak := _player(rng, 3, 32, 0.06, 0.06)
	var strong := _player(rng, 3, 18, 0.98, 0.98)
	for year in 30:
		weak.age = 32
		strong.age = 18
		Development.develop(weak, 0.0, 0.7, rng)
		Development.develop(strong, 1.0, 1.4, rng)
	for rating in PlayerAttributes.NAMES:
		if rating == &"handling":
			continue
		check_between(weak.data.attributes.get(rating), Development.LOWEST, 1.0,
				"%s does not fall out of the bottom" % rating)
		check_between(strong.data.attributes.get(rating), 0.0, Development.HIGHEST,
				"%s does not go through the roof" % rating)
	check(weak.data.attributes.pace == Development.LOWEST
			and strong.data.attributes.pace == Development.HIGHEST, "the limits were reached")


func test_the_season_at_thirty_five_is_the_last() -> void:
	var rng := _rng(6)
	for role: int in [0, 1, 4, 5]:
		var person := _player(rng, role, 34, 0.6, 0.6)
		check(not Development.is_last_season(person), "at 34 there is another season")
		Development.develop(person, 1.0, 1.0, rng)
		check(person.age == 35 and Development.is_last_season(person)
				and not person.changes.is_empty(), "the one at 35 is the last")
		var before := person.data.attributes.to_dict()
		Development.develop(person, 1.0, 1.0, rng)
		check(person.age == 35 and person.changes.is_empty()
				and person.data.attributes.to_dict() == before,
				"and after it he stays as he is and never turns 36")


func test_a_newcomer_is_eighteen_and_good_at_one_thing() -> void:
	var rng := _rng(7)
	var sound := true
	var said := ""
	var standing_out := 0.0
	var usual := 0.0
	var count := 600
	for i in count:
		var promise := 0.5 + 0.25 * rng.randf()
		var person := Development.newcomer(rng, (i % POSITIONS) as PlayerSim.Role, promise)
		var words := person.data.name.split(" ")
		var gap := person.potential - person.rating()
		if person.age != 18 or int(person.data.role) != i % POSITIONS \
				or absf(person.potential - promise) > 0.0006 or words.size() != 2 \
				or not TeamDatabase.FIRST_NAMES.has(words[0]) or person.data.look < 0 \
				or person.data.look > PlayerLook.LAST or not person.changes.is_empty() \
				or person.matches != 0 \
				or absf(gap - Development.START_GAP) > Development.START_NOISE + 0.005:
			sound = false
			said = "%s, %d, %.3f below what he can become" % [person.data.name, person.age, gap]
			continue
		standing_out += _standing_out(person.data) / count
		usual += _standing_out(TeamDatabase.make_player(rng,
				(i % POSITIONS) as PlayerSim.Role, 0.5)) / count
	check(sound, "a newcomer has a name, a look, is 18 and has 20 points ahead of him (%s)"
			% said)
	check(standing_out > 0.13 and standing_out > usual + 0.03,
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
	check(Development.DIVISION_LEVELS.size() == Season.DIVISION_NAMES.size()
			and Development.USUAL_UP_TO.size() == Season.DIVISION_NAMES.size(),
			"every division has its level and its ages")
	for division in range(1, Development.DIVISION_LEVELS.size()):
		check(Development.promise(division, 0.2, 0.6) < Development.promise(division, 0.95, 0.6)
				and Development.DIVISION_LEVELS[division] < Development.DIVISION_LEVELS[division - 1]
				and Development.USUAL_UP_TO[division] < Development.USUAL_UP_TO[division - 1],
				"youngsters are better, and players older, where the division is better")
	check(Development.promise(3, 0.2, 0.6) > Development.LOWEST_PROMISE
			and Development.promise(0, 0.95, 0.6) + 3.0 * Development.PROMISE_SPREAD < 1.0,
			"nobody is lost and nobody runs away")


func test_the_ages_at_the_start_are_those_of_the_division() -> void:
	var rng := _rng(8)
	for division in Season.DIVISION_NAMES.size():
		var oldest := Development.USUAL_UP_TO[division]
		var teams_with: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
		var seen := {}
		for i in 400:
			var ages := Development.starting_ages(division, TeamDatabase.SQUAD_SIZE, rng)
			var older := 0
			for age in ages:
				seen[age] = true
				older += 1 if age > oldest else 0
			teams_with[older] += 1
		check(seen.keys().min() == 18 and seen.keys().max() == 35,
				"%s: from 18 to 35" % Season.DIVISION_NAMES[division])
		for age in range(18, oldest + 1):
			check(seen.has(age), "%d is among the ages" % age)
		if oldest == Development.LAST_AGE:
			check(teams_with[0] == 400, "nobody is older than he may be")
			continue
		for older in 4:
			check_between(teams_with[older], 60.0, 140.0, "a quarter of the teams has %d players "
					% older + "who are older than is usual")
		check(teams_with.slice(4).max() == 0, "and none has more than three")


func test_ratings_follow_from_the_ages_of_a_squad() -> void:
	var rng := _rng(9)
	var squad := _squad(rng, [0, 1, 2, 5, 3, 4, 0, 1, 4],
			[0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6])
	var ages: Array[int] = [18, 20, 22, 24, 25, 28, 30, 32, 35]
	for i in squad.size():
		squad[i].age = ages[i]
	var bodies: Array[float] = []
	var skills: Array[float] = []
	for person in squad:
		for part: Array in [[bodies, BODY], [skills, SKILL]]:
			var sum := 0.0
			for rating: StringName in part[1]:
				sum += person.data.attributes.get(rating) / (part[1] as Array).size()
			(part[0] as Array).append(sum)
	Development.suit_to_ages(squad)
	var mean := 0.0
	for i in squad.size():
		mean += squad[i].rating() / squad.size()
		var body := 0.0
		var skill := 0.0
		for rating in BODY:
			body += squad[i].data.attributes.get(rating) / BODY.size()
		for rating in SKILL:
			skill += squad[i].data.attributes.get(rating) / SKILL.size()
		bodies[i] = body - bodies[i]
		skills[i] = skill - skills[i]
	check_near(mean, 0.6, 0.01, "together they are as good as before")
	check(squad[0].rating() < squad[2].rating() and squad[2].rating() < squad[5].rating(),
			"the young are not as good yet")
	check(bodies[8] < bodies[6] - 0.12 and skills[8] > skills[6],
			"and the old have less of a body and more skill")
	check(squad[4].data.attributes.handling == 0.3, "the hands of a forward stay as they are")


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
	var rng := _rng(10)
	var ahead := {18: 0.0, 22: 0.0, 27: 0.0}
	var count := 300
	var sound := true
	for i in count:
		var player := TeamDatabase.make_player(rng, (i % POSITIONS) as PlayerSim.Role, 0.55)
		for age: int in ahead:
			var potential := Development.starting_potential(player, age, rng)
			ahead[age] += (potential - player.rating()) / count
			if potential < player.rating() - 0.0006 or potential > Development.HIGHEST_PROMISE:
				sound = false
		if absf(Development.starting_potential(player, 28, rng) - player.rating()) > 0.0006 \
				or absf(Development.starting_potential(player, 33, rng) - player.rating()) > 0.0006:
			sound = false
	check(sound, "nobody can become worse than he is, and from 28 on he is what he can be")
	check_near(ahead[18], Development.START_GAP, 0.012, "at 18 he has as much ahead as a newcomer")
	check(ahead[18] > ahead[22] * 1.5 and ahead[22] > ahead[27] * 5.0 and ahead[27] > 0.0,
			"the younger, the more is ahead of him: %s" % [ahead])
	check(Development.growth_left(18) == 1.0 and Development.growth_left(28) == 0.0
			and Development.growth_share(27) == 1.0 and Development.growth_share(28) == 0.0,
			"the last summer before 28 brings what is left")
	var star := TeamDatabase.make_player(rng, PlayerSim.Role.FORWARD_LEFT, 0.9)
	Development.set_rating(star, 0.96)
	check(Development.starting_potential(star, 18, rng) >= star.rating() - 0.0006,
			"also for somebody who is better than anybody can become")


func test_a_player_is_worth_his_rating_and_his_years() -> void:
	var rng := _rng(12)
	var person := _player(rng, 3, 28, 0.6, 0.6)
	check(person.value() == person.rating(), "at 28 a player is worth his rating")
	var last := 10.0
	for age in range(18, 36):
		person.age = age
		check(person.value() < last, "at %d he is worth less than a year before (%.3f)"
				% [age, person.value()])
		last = person.value()
	person.age = 18
	check_near(person.value() - person.rating(), 10 * Development.YOUTH_CREDIT, 0.0001,
			"every year of youth counts")
	person.age = 34
	check_near(person.value() - person.rating(), -4 * Development.AGE_DEBIT
			- 2 * Development.OLD_DEBIT, 0.0001, "and the last years count most")
	var keeper := _player(rng, 0, 34, 0.6, 0.6)
	check_near(keeper.value() - keeper.rating(), person.value() - person.rating(), 0.0001,
			"for a goalkeeper as for anybody else")
	person.age = 24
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


## The keys of these, in their order.
func _keys(people: Array[CareerPlayer]) -> Array[int]:
	var keys: Array[int] = []
	for person in people:
		keys.append(person.id)
	return keys


func test_the_best_six_are_chosen_by_position() -> void:
	var rng := _rng(8)
	var roles: Array[int] = [0, 1, 2, 5, 3, 4, 0, 1, 4]
	var squad := _squad(rng, roles, [0.5, 0.6, 0.48, 0.4, 0.6, 0.46, 0.7, 0.65, 0.7])
	var keys := _keys(Development.best_order(squad))
	check(keys == [7, 8, 2, 4, 5, 9, 1, 3, 6], "the best of each position play, each on his side, "
			+ "and the bench follows by rating: %s" % [keys])
	check(squad[0].id == 1 and squad.size() == 9, "the squad that was handed in is as it was")
	keys = _keys(Development.best_order(squad, Formation.Kind.THREE_TWO))
	check(keys == [7, 8, 2, 3, 5, 9, 1, 6, 4], "with three defenders the third best of them is "
			+ "between the two others, and the midfielder on the bench: %s" % [keys])
	keys = _keys(Development.best_order(squad, Formation.Kind.TWO_THREE))
	check(keys == [7, 8, 2, 6, 5, 9, 1, 3, 4], "and with three forwards it is the third best of "
			+ "those: %s" % [keys])
	var sides := _squad(rng, roles, [0.5, 0.5, 0.7, 0.5, 0.5, 0.7, 0.4, 0.6, 0.4])
	var order := Development.best_order(sides)
	check(order[1].id == 8 and order[2].id == 3 and order[4].id == 5 and order[5].id == 6,
			"a left one plays on the left even if the right one is better")
	var two_midfielders: Array[int] = [0, 1, 2, 5, 3, 4, 0, 5, 1]
	keys = _keys(Development.best_order(_squad(rng, two_midfielders,
			[0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.4, 0.6, 0.4])))
	check(keys[Formation.FIFTH] == 8 and keys[6] == 4, "of two midfielders the better one plays")


func test_a_squad_that_is_short_of_a_kind_lines_up_as_well() -> void:
	var rng := _rng(8)
	var ratings: Array[float] = [0.5, 0.52, 0.54, 0.56, 0.58, 0.6, 0.62, 0.64, 0.66]
	var forwards_only: Array[int] = [0, 3, 4, 3, 4, 3, 4, 3, 4]
	var order := Development.best_order(_squad(rng, forwards_only, ratings))
	check(order[0].id == 1 and order.size() == 9 and order[1].group()
			== CareerPlayer.Group.FORWARD, "without defenders the best who are left defend")
	var best_five := 0
	for person in order.slice(1, MatchSim.TEAM_SIZE):
		best_five += person.id
	check(best_five == 5 + 6 + 7 + 8 + 9, "and they are the best five")
	var no_keeper: Array[int] = [1, 2, 3, 4, 5, 1, 2, 3, 4]
	order = Development.best_order(_squad(rng, no_keeper, ratings))
	check(order[0].id == 9 and order.size() == 9, "without a goalkeeper the best goes in goal")
	var no_midfielder: Array[int] = [0, 1, 2, 3, 4, 0, 1, 4, 3]
	order = Development.best_order(_squad(rng, no_midfielder, ratings))
	check(order[Formation.FIFTH].id == 9 and order[0].id == 6 and not order[6].data.is_keeper(),
			"without a midfielder the best who is left stands in")
	var keepers_only: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
	order = Development.best_order(_squad(rng, keepers_only, ratings))
	check(order[0].id == 9 and order.size() == 9, "and a squad of goalkeepers still lines up")
	for formation: Formation.Kind in Formation.Kind.values():
		for count in range(0, 10):
			var few := _squad(rng, no_midfielder.slice(0, count), ratings.slice(0, count))
			var lined_up := _keys(Development.best_order(few, formation))
			lined_up.sort()
			check(lined_up == _keys(few), "in %s nobody of a squad of %d is lost or there twice"
					% [Formation.NAMES[formation], count])


func test_a_squad_has_enough_for_every_formation() -> void:
	var sum := 0
	for count in Development.SQUAD:
		sum += count
	check(sum == TeamDatabase.SQUAD_SIZE, "a full squad has as many as it should")
	for formation: Formation.Kind in Formation.Kind.values():
		var needed := Development.playing(formation)
		var playing := 0
		for kind in needed.size():
			playing += needed[kind]
			check(needed[kind] <= Development.SQUAD[kind], "%s needs %d of kind %d" % [
					Formation.NAMES[formation], needed[kind], kind])
		check(playing == MatchSim.TEAM_SIZE and needed[CareerPlayer.Group.KEEPER] == 1,
				"and six play, one of them in goal")
