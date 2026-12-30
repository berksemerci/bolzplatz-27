# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## What the players of a career look like: as old as they are, and none like
## anybody else, for as long as the career lasts.

const OWN := "canalside-otters"


func _career(seed_value := 1) -> Career:
	return Career.create(TeamDatabase.built_in_teams(), OWN, seed_value, "Test")


func _play_the_season(career: Career) -> void:
	while career.due() == Career.Stage.SEASON:
		if career.season.awaits_result():
			career.record_result(career.quick_result())
		career.finish_matchday()


## The career as it comes back from a file.
func _saved_and_loaded(career: Career) -> Career:
	return Career.from_dict(JSON.parse_string(JSON.stringify(career.to_dict())))


## Everybody a career knows, the youngsters who would like to come included.
func _everybody(career: Career) -> Array[CareerPlayer]:
	var result: Array[CareerPlayer] = []
	for team in career.teams:
		result.append_array(career.squad(team.id))
	result.append_array(career.newcomers())
	return result


## How many of them are drawn at another age than their own.
func _drawn_wrong(career: Career) -> int:
	return _everybody(career).filter(
			func(member: CareerPlayer) -> bool: return member.data.age != member.age).size()


## How many of them somebody could take for one of the others.
func _alike(career: Career) -> int:
	var copies: Array[PlayerData] = []
	for member in _everybody(career):
		copies.append(PlayerData.from_dict(member.data.to_dict()))
	return PlayerFace.tell_apart(copies)


func test_a_player_is_drawn_at_his_age() -> void:
	var career := _career(4)
	check(_drawn_wrong(career) == 0, "as the career starts")
	for year in 4:
		_play_the_season(career)
		while career.stage != Career.Stage.SEASON or career.due() != Career.Stage.SEASON:
			career.advance()
			check(_drawn_wrong(career) == 0, "summer %d, %s" % [year + 1,
					Career.stage_title(career.stage).to_lower()])
			if career.stage == Career.Stage.NEWCOMERS:
				check(not career.newcomers().is_empty() and career.newcomers().all(
						func(member: CareerPlayer) -> bool: return member.data.age == 18),
						"the newcomers look 18")
				career = _saved_and_loaded(career)
				check(_drawn_wrong(career) == 0, "and again when that summer has been saved")
	career = _saved_and_loaded(career)
	check(_drawn_wrong(career) == 0, "after four years, saved and loaded")
	var ages := {}
	for member in _everybody(career):
		ages[member.data.age] = true
	check(ages.size() >= 15, "and they are of all ages (%d)" % ages.size())


func test_the_age_goes_with_whoever_is_given_to_a_player() -> void:
	var member := CareerPlayer.new()
	check(member.data.age == member.age, "somebody new")
	member.age = 33
	check(member.data.age == 33, "a birthday")
	member.data = PlayerData.new()
	check(member.data.age == 33, "another player for the same person")
	var read := CareerPlayer.from_dict({"id": 1, "age": 31}, PlayerData.new())
	check(read.data.age == 31, "somebody who was saved")
	check(not PlayerData.new().to_dict().has("age"), "it is not saved with the player")


func test_swapped_players_keep_their_faces_and_ages() -> void:
	var career := _career(6)
	var swapped := 0
	for year in 6:
		_play_the_season(career)
		while career.stage != Career.Stage.OFFERS:
			career.advance()
		for offer in career.offers():
			var before := [offer.theirs.data.look, offer.theirs.age, offer.yours.data.look,
					offer.yours.age]
			if career.accept_offer(offer):
				swapped += 1
				check([offer.theirs.data.look, offer.theirs.data.age, offer.yours.data.look,
						offer.yours.data.age] == before, "a swap changes neither look nor age")
		check(_drawn_wrong(career) == 0, "everybody is drawn at his age after the swaps")
		career.finish_summer()
	check(swapped > 0, "there were swaps (%d)" % swapped)


## Every match of a season, at home, away and in the cup, as the hub starts it.
func test_a_match_of_a_career_shows_the_players_at_their_ages() -> void:
	var career := _career(3)
	for year in 3:
		_play_the_season(career)
		career.finish_summer()
	career = _saved_and_loaded(career)
	var session := CareerSession.new(career)
	var ages := {}
	var matches := 0
	var wrong := 0
	while career.due() == Career.Stage.SEASON:
		var setup := session.make_setup()
		if setup != null:
			matches += 1
			for team in setup.teams:
				check(team.line_up().size() == MatchSim.TEAM_SIZE, "%s have five" % team.name)
				for player in team.line_up():
					var member := career.person(player)
					if member == null or player.age != member.age:
						wrong += 1
					ages[player.age] = true
			career.record_result(career.quick_result())
		career.finish_matchday()
	check(matches > 14 and wrong == 0, "in %d matches of a season everybody who starts is as old "
			% matches + "as the career says (%d are not)" % wrong)
	check(ages.size() > 4 and ages.keys().min() >= 18 and ages.keys().max() <= 35,
			"and they are of many ages (%s)" % [ages.keys()])


func test_nobody_looks_like_anybody_else_and_nobody_changes() -> void:
	for seed_value in [1, 2]:
		var career := _career(seed_value)
		var own := career.own_team()
		for player in TeamDatabase.built_in_teams().filter(
				func(team: TeamData) -> bool: return team.id == OWN)[0].players:
			check(own.players.any(func(mine: PlayerData) -> bool:
					return mine.name == player.name and mine.look == player.look),
					"%s keeps the face he has in the game" % player.name)
		var looks := {}
		var changed := 0
		var alike := 0
		for year in 10:
			_play_the_season(career)
			while career.stage != Career.Stage.SEASON or career.due() != Career.Stage.SEASON:
				career.advance()
				alike += _alike(career)
				for member in _everybody(career):
					if looks.get(member.id, member.data.look) != member.data.look:
						changed += 1
					looks[member.id] = member.data.look
			if year % 3 == 1:
				career = _saved_and_loaded(career)
		check(alike == 0, "career %d: nobody looks like anybody else (%d did)" % [seed_value,
				alike])
		check(changed == 0, "career %d: nobody's face changes (%d did)" % [seed_value, changed])
		check(looks.size() > 400, "career %d: many came and went (%d)" % [seed_value,
				looks.size()])


func test_a_career_from_before_there_were_faces_gets_them_when_it_is_loaded() -> void:
	var values: Dictionary = JSON.parse_string(JSON.stringify(_career(5).to_dict()))
	var count := 0
	for entry: Dictionary in values["teams"]:
		for player: Dictionary in entry["team"]["players"]:
			player["look"] = count * 7 % 100
			count += 1
	var career := Career.from_dict(values)
	check(career != null and _alike(career) == 0, "nobody looks like anybody else")
	var same_skin_and_hair := true
	count = 0
	for team in career.teams:
		for player in team.players:
			if posmod(player.look, PlayerLook.COUNT) != posmod(count * 7 % 100, PlayerLook.COUNT):
				same_skin_and_hair = false
			count += 1
	check(same_skin_and_hair, "and everybody keeps his skin and his hair")
	var looks := func(of: Career) -> Array: return _everybody(of).map(
			func(member: CareerPlayer) -> int: return member.data.look)
	check(looks.call(Career.from_dict(values)) == looks.call(career),
			"the faces are the same whenever it is loaded")
	check(looks.call(_saved_and_loaded(career)) == looks.call(career),
			"and stay when it is saved")


func test_a_newcomer_gets_another_face_and_not_the_one_he_looks_like() -> void:
	var career := _career(8)
	_play_the_season(career)
	while career.stage != Career.Stage.NEWCOMERS:
		career.advance()
	var values: Dictionary = JSON.parse_string(JSON.stringify(career.to_dict()))
	var known := career.squad()[2].data.look
	values["newcomers"][0]["player"]["look"] = known
	var loaded := Career.from_dict(values)
	check(loaded.squad()[2].data.look == known, "the player of the team keeps his face")
	check(loaded.newcomers()[0].data.look != known
			and PlayerLook.complexion(loaded.newcomers()[0].data.look)
			== PlayerLook.complexion(known), "the newcomer gets one of his own")
	check(_alike(loaded) == 0, "and nobody else looks like him either")
