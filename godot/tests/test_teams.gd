# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase

const TEST_FOLDER := "user://test_teams"


func _empty_test_folder() -> void:
	var folder := DirAccess.open(TEST_FOLDER)
	if folder == null:
		return
	for file in folder.get_files():
		folder.remove(file)
	DirAccess.remove_absolute(TEST_FOLDER)


func test_the_game_comes_with_sixteen_complete_teams() -> void:
	var teams := TeamDatabase.built_in_teams()
	check(teams.size() == 16, "there are sixteen teams")
	var ids := {}
	var names := {}
	var short_names := {}
	var player_names := {}
	for team in teams:
		ids[team.id] = true
		names[team.name] = true
		short_names[team.short_name] = true
		check(team.problem() == "", "%s can play (%s)" % [team.name, team.problem()])
		check(team.id == TeamDatabase.make_id(team.name), "%s: the id is made from the name" % team.name)
		check(team.short_name.length() == 3 and team.short_name == team.short_name.to_upper(),
				"%s: the short name is three capital letters" % team.name)
		check(team.players.size() == TeamDatabase.SQUAD_SIZE, "%s has a full squad" % team.name)
		check(TeamData.colour_distance(team.shirt, team.second_shirt) > TeamData.KIT_CLASH,
				"%s: the second shirt differs from the first" % team.name)
		for i in team.players.size():
			var player := team.players[i]
			player_names[player.name] = true
			check(int(player.role) == TeamDatabase.ROLES[i], "%s: player %d has his role" % [team.name, i])
			for rating in PlayerAttributes.NAMES:
				var value: float = player.attributes.get(rating)
				check(value >= 0.2 and value <= 0.95,
						"%s, %s: %s is in range (%.2f)" % [team.name, player.name, rating, value])
	check(ids.size() == 16 and names.size() == 16 and short_names.size() == 16,
			"ids, names and short names are all different")
	check(player_names.size() == 16 * TeamDatabase.SQUAD_SIZE, "no two players share a name")


func test_the_teams_are_the_same_every_time() -> void:
	var first := TeamDatabase.built_in_teams()
	var second := TeamDatabase.built_in_teams()
	var same := true
	for i in first.size():
		if JSON.stringify(first[i].to_dict()) != JSON.stringify(second[i].to_dict()):
			same = false
	check(same, "two calls make identical teams")
	check(first[0].players[0] != second[0].players[0], "but not the same objects")


func test_the_table_orders_the_teams_by_strength() -> void:
	var teams := TeamDatabase.built_in_teams()
	check(teams[0].rating() > teams[15].rating() + 0.15,
			"the first team is clearly better than the last (%.2f against %.2f)" % [
			teams[0].rating(), teams[15].rating()])
	for team in teams:
		var keeper := team.players[0]
		var forward := team.players[3]
		check(keeper.attributes.handling > forward.attributes.handling,
				"%s: the goalkeeper has the better hands" % team.name)
		check(forward.attributes.shooting > keeper.attributes.shooting,
				"%s: the forward has the better shot" % team.name)


func test_a_team_survives_being_written_down_and_read_again() -> void:
	var team := TeamDatabase.built_in_teams()[3]
	var text := JSON.stringify(team.to_dict())
	var parsed: Variant = JSON.parse_string(text)
	check(parsed is Dictionary, "the team is written as an object")
	var copy := TeamData.from_dict(parsed)
	check(JSON.stringify(copy.to_dict()) == text, "the copy is written down the same way")
	check(copy.name == team.name and copy.shirt.is_equal_approx(team.shirt),
			"name and colours are the same")
	check(copy.players[4].name == team.players[4].name
			and copy.players[4].role == team.players[4].role
			and is_equal_approx(copy.players[4].attributes.shooting,
			snappedf(team.players[4].attributes.shooting, 0.001)), "and so are the players")


func test_a_broken_team_file_does_no_harm() -> void:
	var team := TeamData.from_dict({"name": "Half a team", "id": "half", "shirt": "not a colour",
			"players": [{"name": "Only One", "role": 7, "attributes": {"pace": 5.0}}, "rubbish"]})
	check(team.problem() != "", "a team with one player cannot play")
	check(team.players.size() == 1, "what is not a player is left out")
	check(team.players[0].attributes.pace <= 1.0, "ratings are kept in range")
	check(int(team.players[0].role) < MatchSim.TEAM_SIZE, "and so are roles")
	check(team.shirt == TeamData.new().shirt, "a colour that cannot be read keeps the default")
	check(TeamData.from_dict({}).problem() != "", "an empty file is no team")


func test_teams_people_make_are_saved_and_found_again() -> void:
	_empty_test_folder()
	var database := TeamDatabase.new()
	database.user_folder = TEST_FOLDER
	var team := TeamData.from_dict(database.teams[5].to_dict())
	team.name = "Backyard Test Eleven"
	team.id = database.free_id(team.name)
	check(team.id == "backyard-test-eleven", "the id is made from the name")
	check(database.save_user_team(team) == "", "the team is saved")
	check(database.find(team.id) == team and not team.built_in, "and in the list as a made team")
	check(database.free_id(team.name) == "backyard-test-eleven-2", "its id is taken now")

	var other := TeamDatabase.new()
	other.user_folder = TEST_FOLDER
	other.load_user_teams()
	check(other.teams.size() == 17, "another database finds it")
	var found := other.find(team.id)
	check(found != null and found.name == team.name and not found.built_in, "with its name")

	var changed := TeamData.from_dict(database.teams[0].to_dict())
	changed.name = "Harbour Herons Reloaded"
	check(other.save_user_team(changed) == "", "a changed team of the game is saved")
	check(other.teams.size() == 17 and other.find(changed.id).name == changed.name,
			"and takes the place of the original")

	var broken := TeamData.new()
	check(database.save_user_team(broken) != "", "a team that cannot play is not saved")

	other.delete_user_team(changed.id)
	other.delete_user_team(team.id)
	check(other.teams.size() == 16, "deleted teams are gone")
	check(other.find(changed.id).name == "Harbour Herons", "and the original is back")
	_empty_test_folder()
