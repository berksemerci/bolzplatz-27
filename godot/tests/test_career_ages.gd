# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## How old the players of a town are: at the start of a career, by division, and
## after years in which the teams have renewed themselves. How one player
## ages is checked in test_career_development.gd.

const OWN := "canalside-otters"
const DIVISIONS := 4


func _career(seed_value := 1, own := OWN) -> Career:
	return Career.create(TeamDatabase.built_in_teams(), own, seed_value, "Test")


func _play_a_year(career: Career) -> void:
	while career.due() == Career.Stage.SEASON:
		if career.season.awaits_result():
			career.record_result(career.quick_result())
		career.finish_matchday()
	career.finish_summer()


## How many players of a team are older than is usual in its division.
func _too_old(career: Career, team_id: String) -> int:
	var oldest := Development.USUAL_UP_TO[career.season.division_of(team_id)]
	return career.squad(team_id).filter(
			func(member: CareerPlayer) -> bool: return member.age > oldest).size()


func test_at_the_start_the_ages_are_those_of_the_division() -> void:
	var first := {}
	for team in TeamDatabase.built_in_teams():
		first[team.id] = team
	var seen: Array[Dictionary] = [{}, {}, {}, {}]
	var older: Array[Dictionary] = [{}, {}, {}, {}]
	for seed_value in range(1, 7):
		var career := _career(seed_value)
		check(career.season.division_of(OWN) == 3, "the person's team starts in the Third Division")
		for team in career.teams:
			var division := career.season.division_of(team.id)
			older[division][_too_old(career, team.id)] = true
			var known := {}
			for player: PlayerData in first[team.id].players:
				known[player.name] = [player.look, player.number, player.role]
			var as_ever: bool = team.name == first[team.id].name \
					and known.size() == TeamDatabase.SQUAD_SIZE
			for member in career.squad(team.id):
				seen[division][member.age] = true
				if known.get(member.data.name) != [member.data.look, member.data.number,
						member.data.role]:
					as_ever = false
			check(as_ever, "%s have the players they always had" % team.name)
			if team.id != OWN:
				check_near(team.rating(), first[team.id].rating(), 0.035,
						"%s are about as good as in the game" % team.name)
	for division in DIVISIONS:
		var name := Season.DIVISION_NAMES[division]
		check(seen[division].keys().min() == 18 and seen[division].keys().max() <= 35,
				"%s: from 18 to 35 at most" % name)
		if division == 0:
			check(older[0].keys() == [0] and seen[0].keys().max() >= 34, "%s: any age" % name)
			continue
		check(older[division].keys().max() <= Development.MOST_VETERANS
				and older[division].size() >= 3,
				"%s: the number of players who are older than usual differs (%s)" % [name,
				older[division].keys()])


func test_the_person_starts_with_a_young_team_of_the_division() -> void:
	for seed_value in range(1, 9):
		var career := _career(seed_value)
		var ratings: Array[float] = []
		for team in career.season.divisions[3].teams:
			ratings.append(team.rating())
		check(_too_old(career, OWN) <= Development.MOST_VETERANS,
				"most of them are 21 at most")
		check_between(career.own_team().rating(), ratings.min(), ratings.max(),
				"and they are as good as teams of the division are")


func test_the_town_renews_itself() -> void:
	var career := _career(3, "")
	var usual: Array[int] = [0, 0, 0, 0]
	var players: Array[int] = [0, 0, 0, 0]
	var teams := 0
	var overaged := 0
	var ages := 0.0
	for year in 20:
		var before := {}
		for team in career.teams:
			for member in career.squad(team.id):
				before[member.id] = member
		_play_a_year(career)
		if year < 4:
			continue
		for team in career.teams:
			var division := career.season.division_of(team.id)
			var old := _too_old(career, team.id)
			usual[division] += TeamDatabase.SQUAD_SIZE - old
			players[division] += TeamDatabase.SQUAD_SIZE
			teams += 1
			overaged += 1 if old > Development.MOST_VETERANS else 0
			for member in career.squad(team.id):
				ages += member.age
				if not before.has(member.id) and member.age != 18:
					check(false, "%s came to town at %d" % [member.data.name, member.age])
	for division in DIVISIONS:
		var share := float(usual[division]) / players[division]
		check(share >= 0.68, "%s: %d in 100 are of the usual ages" % [
				Season.DIVISION_NAMES[division], roundi(share * 100.0)])
	check(overaged <= teams * 0.08, "hardly any team has more than three who are older (%d of %d)"
			% [overaged, teams])
	check_between(ages / (teams * TeamDatabase.SQUAD_SIZE), 21.5, 25.5,
			"the town is neither young nor old on average")
	var means: Array[float] = []
	for league in career.season.divisions:
		var sum := 0.0
		for team in league.teams:
			for member in career.squad(team.id):
				sum += float(member.age) / (Season.DIVISION_SIZE * TeamDatabase.SQUAD_SIZE)
		means.append(sum)
	check(means[0] > means[2] + 2.0 and means[1] > means[3] + 1.0,
			"and the better the division, the older its players (%s)" % [means])


func test_players_who_are_too_old_for_a_division_may_move_up() -> void:
	var career := _career(4)
	var moved := 0
	var sound := true
	for year in 6:
		while career.due() == Career.Stage.SEASON:
			career.play_matchday(career.quick_result())
		while career.due() != Career.Stage.RETIREMENTS:
			career.advance()
		var teams := {}
		for team in career.teams:
			for member in career.squad(team.id):
				teams[member.id] = team.id
		career.advance()
		for team in career.teams:
			for member in career.squad(team.id):
				if not teams.has(member.id) or teams[member.id] == team.id:
					continue
				moved += 1
				if absi(career.season.next_division_of(teams[member.id])
						- career.season.next_division_of(team.id)) != 1 or team.id == OWN \
						or teams[member.id] == OWN or member.joined != career.season.number + 1:
					sound = false
		career.finish_summer()
	check(moved >= 20 and moved % 2 == 0, "in six summers %d players changed teams" % moved)
	check(sound, "always between two divisions that lie next to each other, and never from or to "
			+ "the team of the person")


func test_nobody_leaves_the_persons_team_but_by_stopping() -> void:
	var career := _career(8)
	for year in 14:
		while career.due() == Career.Stage.SEASON:
			career.play_matchday(career.quick_result())
		var before := career.squad()
		career.finish_summer(false)
		var after := career.squad()
		for member in before:
			check(after.has(member) or member.age == 35,
					"%s, %d, stays unless he stops" % [member.data.name, member.age])
		check(after.size() == TeamDatabase.SQUAD_SIZE, "and there are always nine")


func test_the_summer_is_the_same_every_time() -> void:
	var texts: Array[String] = []
	for i in 2:
		var career := _career(21)
		for year in 4:
			_play_a_year(career)
			if i == 1:
				career = Career.from_dict(JSON.parse_string(JSON.stringify(career.to_dict())))
		texts.append(JSON.stringify(career.to_dict()))
	check(texts[0] == texts[1], "also if the career is saved and read every year")


func test_older_players_of_an_earlier_version_stop_the_next_summer() -> void:
	var career := _career(5)
	career.squad()[2].age = 38
	career.squad()[6].age = 36
	var old: Array[CareerPlayer] = [career.squad()[2], career.squad()[6]]
	var read := Career.from_dict(JSON.parse_string(JSON.stringify(career.to_dict())))
	check(read != null and read.squad()[2].age == 38 and read.last_seasons().size() >= 2,
			"players older than 35 can still be read, and play their last season")
	_play_a_year(read)
	var names := {}
	for member in read.squad():
		names[member.data.name] = member.age
	check(not names.has(old[0].data.name) and not names.has(old[1].data.name)
			and names.size() == TeamDatabase.SQUAD_SIZE and names.values().max() <= 35,
			"and after it they are gone, and youngsters have their places")


func test_a_summer_that_was_saved_half_way_by_an_earlier_version_goes_on() -> void:
	var career := _career(5)
	while career.due() == Career.Stage.SEASON:
		career.play_matchday(career.quick_result())
	while career.due() != Career.Stage.RETIREMENTS:
		career.advance()
	# Then somebody who stopped kept his place until the newcomers came.
	var leaving := career.squad()[4]
	leaving.age = 37
	leaving.retiring = true
	var read := Career.from_dict(JSON.parse_string(JSON.stringify(career.to_dict())))
	check(read != null and read.squad()[4].retiring, "a career of that summer can be read")
	read.advance()
	check(read.squad().size() == TeamDatabase.SQUAD_SIZE and not read.squad().any(
			func(member: CareerPlayer) -> bool: return member.retiring),
			"and with the newcomers a youngster has his place")
	check(read.finish_summer(false) and read.own_team().problem() == "", "then the summer goes on")
