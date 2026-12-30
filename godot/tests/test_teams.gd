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


## A database that reads the folder of these tests.
func _database() -> TeamDatabase:
	var database := TeamDatabase.new()
	database.user_folder = TEST_FOLDER
	database.load_user_teams()
	return database


func _own_team(name: String, id := "") -> TeamData:
	var team := TeamData.from_dict(TeamDatabase.built_in_teams()[5].to_dict())
	team.name = name
	team.id = id if id != "" else TeamDatabase.make_id(name)
	return team


func _write(file: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(TEST_FOLDER)
	var opened := FileAccess.open(TEST_FOLDER.path_join(file), FileAccess.WRITE)
	opened.store_string(text)
	opened.close()


func _files() -> Array:
	return Array(DirAccess.get_files_at(TEST_FOLDER))


func test_the_game_comes_with_thirty_two_complete_teams() -> void:
	var teams := TeamDatabase.built_in_teams()
	check(teams.size() == 32, "there are thirty-two teams")
	var ids := {}
	var names := {}
	var short_names := {}
	var player_names := {}
	for team in teams:
		ids[team.id] = true
		names[team.name] = true
		short_names[team.short_name] = true
		check(team.problem() == "", "%s can play (%s)" % [team.name, team.problem()])
		check(team.id == TeamDatabase.make_id(team.name),
				"%s: the id is made from the name" % team.name)
		check(team.short_name.length() == 3 and team.short_name == team.short_name.to_upper(),
				"%s: the short name is three capital letters" % team.name)
		check(team.players.size() == TeamDatabase.SQUAD_SIZE, "%s has a full squad" % team.name)
		check(TeamData.colour_distance(team.shirt, team.second_shirt) > TeamData.KIT_CLASH,
				"%s: the second shirt differs from the first" % team.name)
		for i in team.players.size():
			var player := team.players[i]
			player_names[player.name] = true
			check(int(player.role) == TeamDatabase.ROLES[i],
					"%s: player %d has his role" % [team.name, i])
			for rating in PlayerAttributes.NAMES:
				var value: float = player.attributes.get(rating)
				check(value >= 0.2 and value <= 0.95,
						"%s, %s: %s is in range (%.2f)" % [team.name, player.name, rating, value])
	check(ids.size() == 32 and names.size() == 32 and short_names.size() == 32,
			"ids, names and short names are all different")
	check(player_names.size() == 32 * TeamDatabase.SQUAD_SIZE, "no two players share a name")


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
	check(teams[0].rating() > teams[31].rating() + 0.3,
			"the first team is clearly better than the last (%.2f against %.2f)" % [
			teams[0].rating(), teams[31].rating()])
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


func test_a_team_of_an_earlier_version_is_given_the_ratings_it_lacks() -> void:
	for team in TeamDatabase.built_in_teams():
		var values: Dictionary = JSON.parse_string(JSON.stringify(team.to_dict()))
		var weights := {}
		for player: Dictionary in values["players"]:
			var saved: Dictionary = player["attributes"]
			weights[player["name"]] = _rating_before(saved, int(player["role"]))
			for rating: StringName in PlayerData.LATER_RATINGS:
				saved.erase(String(rating))
		var read := TeamData.from_dict(values)
		check(read.problem() == "" and TeamBudget.keeps_to(read),
				"%s can still be played with" % team.name)
		for player in read.players:
			var before: float = weights[player.name]
			check(player.rating() <= before + 0.00001 and player.rating() > before - 0.001,
					"%s is as good as he was (%.4f, %.4f)" % [player.name, player.rating(), before])
			for rating: StringName in PlayerData.LATER_RATINGS:
				check_between(player.attributes.get(rating), 0.15, 0.95,
						"with a sensible %s" % rating)
		check(TeamData.from_dict(JSON.parse_string(JSON.stringify(read.to_dict()))).to_dict()
				== read.to_dict(), "and is the same when it is saved and read again")
	var fast := PlayerData.from_dict({"name": "Fast", "role": 3, "attributes": {"pace": 0.5,
			"acceleration": 0.9, "stamina": 0.3, "control": 0.5, "passing": 0.5, "shooting": 0.5}})
	check(fast.attributes.jumping > fast.attributes.heading
			and fast.attributes.heading > fast.attributes.strength,
			"who has the legs for a sprint can jump, and who tires soon is not strong")


## How good a player was before he had strength, jumping and heading.
func _rating_before(saved: Dictionary, role: int) -> float:
	var weights := {"pace": 0.2, "acceleration": 0.15, "control": 0.2, "passing": 0.1,
			"stamina": 0.1, "shooting": 0.25}
	if role == PlayerSim.Role.KEEPER:
		weights = {"handling": 0.6, "acceleration": 0.15, "passing": 0.15, "control": 0.1}
	elif CareerPlayer.group_of(role as PlayerSim.Role) == CareerPlayer.Group.DEFENDER:
		weights = {"pace": 0.2, "acceleration": 0.15, "control": 0.2, "passing": 0.25,
				"stamina": 0.15, "shooting": 0.05}
	var sum := 0.0
	for rating: String in weights:
		sum += float(saved[rating]) * float(weights[rating])
	return sum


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
	check(other.teams.size() == 33, "another database finds it")
	var found := other.find(team.id)
	check(found != null and found.name == team.name and not found.built_in, "with its name")

	var changed := TeamData.from_dict(database.teams[0].to_dict())
	changed.name = "Harbour Herons Reloaded"
	check(other.save_user_team(changed) == "", "a changed team of the game is saved")
	check(other.teams.size() == 33 and other.find(changed.id).name == changed.name,
			"and takes the place of the original")

	var broken := TeamData.new()
	check(database.save_user_team(broken) != "", "a team that cannot play is not saved")

	other.delete_user_team(changed.id)
	other.delete_user_team(team.id)
	check(other.teams.size() == 32, "deleted teams are gone")
	check(other.find(changed.id).name == "Harbour Herons", "and the original is back")
	_empty_test_folder()


func test_a_team_stays_in_the_file_it_came_from() -> void:
	_empty_test_folder()
	_write("From a Friend.JSON", JSON.stringify(_own_team("Cool Team").to_dict()))
	var database := _database()
	var team := database.find("cool-team")
	check(team != null, "a file may have any name")
	team = TeamData.from_dict(team.to_dict())
	team.name = "Cooler Team"
	check(database.save_user_team(team) == "" and _files() == ["From a Friend.JSON"],
			"the team is saved to the file it came from (%s)" % [_files()])
	database = _database()
	check(database.find("cool-team").name == "Cooler Team" and database.teams.size() == 33,
			"and is there as it was saved when the game starts the next time")
	check(database.delete_user_team("cool-team") == "" and _files().is_empty()
			and database.find("cool-team") == null, "deleting it deletes that file")
	check(_database().teams.size() == 32, "for good")
	_empty_test_folder()


func test_two_files_with_the_same_id_are_two_teams() -> void:
	_empty_test_folder()
	_write("a copy.json", JSON.stringify(_own_team("The Copy", "twins").to_dict()))
	_write("another.json", JSON.stringify(_own_team("Another", "twins").to_dict()))
	_write("twins.json", JSON.stringify(_own_team("Twins").to_dict()))
	_write("harbour.json", JSON.stringify(_own_team("Mine", "harbour-herons").to_dict()))
	_write("harbour too.json", JSON.stringify(_own_team("Mine Too", "harbour-herons").to_dict()))
	var database := _database()
	check(database.teams.size() == 36 and database.refused.is_empty(),
			"none of them is lost (%d teams)" % database.teams.size())
	check(database.find("twins").name == "Twins", "the file named after the id keeps it")
	check(database.find("twins-2").name == "The Copy" and database.find("twins-3").name
			== "Another", "the others get a number")
	check(database.find("harbour-herons").name == "Mine Too"
			and database.find("harbour-herons-2").name == "Mine",
			"without such a file the first one keeps it, in place of the team of the game")
	check(_files().size() == 5, "reading changes no file")
	var copy := database.find("twins-2")
	check(database.save_user_team(copy) == "" and _files().size() == 5
			and _database().find("twins-2").name == "The Copy", "a copy is saved to its own file")
	check(database.delete_user_team("twins") == "" and not _files().has("twins.json")
			and _files().size() == 4, "deleting one leaves the others alone")
	check(_database().find("twins").name == "Another", "of which one gets the id that is free")
	_empty_test_folder()


func test_what_cannot_be_used_is_named_and_left_alone() -> void:
	_empty_test_folder()
	var text := JSON.stringify(_own_team("Cut Off").to_dict())
	var twice := _own_team("Twice Seven").to_dict()
	twice["players"][3]["number"] = twice["players"][4]["number"]
	var contents := {"cut-off.json": text.left(300), "empty.json": "", "list.json": "[1, 2]",
			"few.json": "{\"id\": \"few\", \"name\": \"Few\"}", "no-id.json": "{\"name\": \"Few\"}",
			"twice.json": JSON.stringify(twice), "notes.txt": "Buy a ball."}
	for file: String in contents:
		_write(file, contents[file])
	var database := _database()
	check(database.teams.size() == 32, "none of them is a team")
	var reasons := {}
	for entry in database.refused:
		reasons[entry["file"]] = entry["reason"]
	check(reasons.size() == 6 and not reasons.has("notes.txt"),
			"all that should be teams are named (%s)" % [reasons])
	check(reasons.get("cut-off.json") == SavedFolder.UNREADABLE
			and reasons.get("empty.json") == SavedFolder.UNREADABLE
			and reasons.get("list.json") == SavedFolder.UNREADABLE, "some cannot be read")
	check(reasons.get("few.json") == "The team needs at least 5 players."
			and reasons.get("no-id.json") == "The team needs an id."
			and str(reasons.get("twice.json")).contains("number"), "the others say what is wrong")
	check(database.save_user_team(_own_team("Cut Off")) == "", "a team of that name can be made")
	var kept := true
	for file: String in contents:
		kept = kept and FileAccess.get_file_as_string(TEST_FOLDER.path_join(file)) == contents[file]
	check(kept and _files().size() == 8 and _files().has("cut-off-2.json"),
			"and no file is written over (%s)" % [_files()])
	check(database.delete_user_team("cut-off") == "" and _files().has("cut-off.json")
			and _files().size() == 7, "nor deleted with it")
	_empty_test_folder()


## Windows has no files with the names of its old devices, and other systems
## have none with names that are too long.
func test_any_name_can_be_saved() -> void:
	_empty_test_folder()
	var names := ["Con", "PRN", "Aux", "nul", "Com1", "com9", "LPT1", "lpt9", "Con.",
			"a".repeat(300), "?!", "名前", "Team", "Console"]
	var database := _database()
	for name: String in names:
		var team := _own_team(name, database.free_id(name))
		check(database.save_user_team(team) == "", "a team can be called '%s'" % name.left(20))
	check(_files().size() == names.size(), "every one has its file (%s)" % [_files()])
	for file: String in _files():
		check(not SavedFolder.RESERVED.has(file.get_basename().to_lower()),
				"%s is a name for a file anywhere" % file)
	database = _database()
	check(database.teams.size() == 32 + names.size() and database.refused.is_empty(),
			"all are there when the game starts the next time")
	var found := {}
	for team in database.teams:
		found[team.name] = true
	check(names.all(func(name: String) -> bool: return found.has(name)), "with their names")
	_empty_test_folder()


## Whatever stands in a file, there is never a team that breaks a match.
func test_values_of_the_wrong_kind_never_make_a_broken_team() -> void:
	var usual: Dictionary = JSON.parse_string(
			JSON.stringify(TeamDatabase.built_in_teams()[5].to_dict()))
	var wrong: Array = [null, true, "seven", [], [1], {}, {"a": 1}, -5, 1.0e300, INF]
	for key: String in usual:
		for value: Variant in wrong:
			_check_team(usual, func(values: Dictionary) -> void: values[key] = value,
					"%s is %s" % [key, value])
	for key: String in usual["players"][2]:
		for value: Variant in wrong:
			_check_team(usual, func(values: Dictionary) -> void:
					values["players"][2][key] = value, "%s of a player is %s" % [key, value])
	for rating in PlayerAttributes.NAMES:
		for value: Variant in wrong:
			_check_team(usual, func(values: Dictionary) -> void:
					values["players"][2]["attributes"][String(rating)] = value,
					"%s is %s" % [rating, value])
	for value: Variant in wrong:
		_check_team(usual, func(values: Dictionary) -> void: values["players"][2] = value,
				"a player is %s" % [value])
	var team := TeamData.from_dict(usual)
	team.players[4] = null
	check(team.problem() == "One of the players is missing.", "a player who is missing is noticed")


func _check_team(usual: Dictionary, change: Callable, what: String) -> void:
	var values: Dictionary = usual.duplicate(true)
	change.call(values)
	var team := TeamData.from_dict(values)
	check(team != null and not team.players.has(null) and team.players.all(
			func(player: PlayerData) -> bool: return player.attributes != null),
			"%s: nobody is missing" % what)
	if team.problem() == "":
		check(TeamData.from_dict(team.to_dict()).to_dict() == team.to_dict(),
				"%s: the team can be saved and read again" % what)


func test_a_team_that_cannot_be_deleted_is_still_there() -> void:
	_empty_test_folder()
	var database := _database()
	check(database.save_user_team(_own_team("Stuck")) == "", "a team is saved")
	# On Windows another program that has the file open keeps it there.
	var other := FileAccess.open(TEST_FOLDER.path_join("stuck.json"), FileAccess.READ)
	var said := database.delete_user_team("stuck")
	other.close()
	check((said == "") == (database.find("stuck") == null), "what is said is what happened")
	check(said == "" or said == "The team could not be deleted.", "in a sentence (%s)" % said)
	_empty_test_folder()
