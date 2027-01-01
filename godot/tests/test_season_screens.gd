# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The screens of a season and of a cup on its own, as far as they can be
## tested without a window: where a season is kept, that every screen can be
## built from a season at any point and walked through with the keyboard,
## what the screens make of the season they are given, and that playing on
## moves the season on and saves it.

const OWN := "canalside-otters"
## Where these tests keep a season. The season of the game is elsewhere.
const FOLDER := "user://test_season_screens"
const STORE_PATH := FOLDER + "/season.json"


func _teams() -> Array[TeamData]:
	return SeasonStartScreen.teams_for_a_season(TeamDatabase.new())


func _season(seed_value := 5, own := OWN) -> Season:
	return Season.create(_teams(), own, seed_value)


## Plays a season on with quick results until matchday `day` is next, or to
## its end.
func _play_to(session: SeasonSession, day: int) -> void:
	while not session.season.is_over() and session.season.day < day:
		if session.quick_result() == null:
			session.go_on()


func _session(day := 0, seed_value := 5) -> SeasonSession:
	var session := SeasonSession.new(_season(seed_value))
	_play_to(session, day)
	return session


## The season written to JSON and read again.
func _copy(season: Season) -> Season:
	var parsed: Variant = JSON.parse_string(JSON.stringify(season.to_dict()))
	return Season.from_dict(parsed, TeamDatabase.new()) if parsed is Dictionary else null


## A season at each of the points a screen has to cope with.
func _sessions() -> Dictionary:
	var read_back := _session(9)
	read_back.season = _copy(read_back.season)
	return {"a new season": _session(), "a season in the middle": _session(7),
			"a season that is over": _session(1000), "a season read back": read_back}


## A store that keeps its season in the folder of these tests, empty.
func _store() -> SeasonStore:
	var store := SeasonStore.new(STORE_PATH)
	store.delete()
	return store


func _clean_up() -> void:
	if not DirAccess.dir_exists_absolute(FOLDER):
		return
	for folder in DirAccess.get_directories_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(folder))
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	DirAccess.remove_absolute(FOLDER)


## A folder where the draft of the season should go keeps a season from being
## saved.
func _block_saving(blocked: bool) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	if blocked:
		DirAccess.make_dir_absolute(STORE_PATH + SavedFile.DRAFT)
	else:
		DirAccess.remove_absolute(STORE_PATH + SavedFile.DRAFT)


func _write(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open(STORE_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _write_bytes(bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open(STORE_PATH, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _text(season: Season) -> String:
	return JSON.stringify(season.to_dict())


## The names of the controls that can take the focus but cannot be got to
## from where the focus starts.
func _stranded(screen: UiScreen) -> Array[String]:
	var reached := Ui.reachable(screen.first_focus())
	var stranded: Array[String] = []
	for control in Ui.focusable(screen):
		if not reached.has(control):
			var text: String = control.get("text") if control is Button else ""
			stranded.append("%s %s" % [control.get_class(), text])
	return stranded


## Checks that a screen has been built, that the focus has somewhere to
## start and that everything on it can be got to from there.
func _check_walkable(screen: UiScreen, what: String) -> void:
	screen.ensure_built()
	var first := screen.first_focus()
	check(first != null and first.focus_mode == Control.FOCUS_ALL
			and Ui.focusable(screen).has(first),
			"%s: the focus has somewhere to start" % what)
	var stranded := _stranded(screen)
	check(stranded.is_empty(), "%s: everything can be reached with the keyboard (%s)" % [
			what, stranded])


func _hub(session: SeasonSession) -> SeasonHubScreen:
	var hub := SeasonHubScreen.new()
	hub.session = session
	hub.ensure_built()
	return hub


func _cup_hub(session: CupSession) -> CupHubScreen:
	var hub := CupHubScreen.new()
	hub.session = session
	hub.ensure_built()
	return hub


## A cup of `count` teams, with a team of the person's own if `own` names one.
func _cup(count: int, own := "", seed_value := 11) -> CupSession:
	var entrants: Array[TeamData] = []
	entrants.assign(_teams().slice(0, count))
	return CupSession.create(entrants, own, seed_value)


func _names(players: Array[PlayerData]) -> PackedStringArray:
	var names := PackedStringArray()
	for player in players:
		names.append(player.name)
	return names


## A result for the two teams of a match in which the home team scores
## `home_goals` and the away team `away_goals`.
func _result(setup: MatchSetup, home_goals: int, away_goals: int) -> MatchResult:
	var result := MatchResult.new()
	for team in 2:
		result.team_ids[team] = setup.teams[team].id
		result.team_names[team] = setup.teams[team].name
	result.score = [home_goals, away_goals]
	return result


func test_the_store_gives_back_the_season_it_was_given() -> void:
	var store := _store()
	check(not store.has_file(), "a new store has no file")
	var session := _session(7)
	store.half_seconds = 90.0
	store.level = 4
	check(store.save(session.season) == OK and store.has_file(), "saving writes the file")
	var again := SeasonStore.new(STORE_PATH)
	var read := again.load_season(TeamDatabase.new())
	check(read != null and _text(read) == _text(session.season),
			"the season comes back as it was saved")
	check(read != null and read.day == 7 and read.own_id == OWN,
			"with its matchday and the team of the person")
	check_near(again.half_seconds, 90.0, 0.001, "and with the length of a half")
	check(again.level == 4, "and the level of the computer")
	_play_to(session, 12)
	store.save(session.season)
	read = SeasonStore.new(STORE_PATH).load_season(TeamDatabase.new())
	check(read != null and read.day == 12, "saving again replaces what was saved")
	check(not FileAccess.file_exists(STORE_PATH + ".new"), "and leaves no draft behind")
	_clean_up()


func test_a_missing_file_is_no_season() -> void:
	var store := _store()
	check(store.load_season(TeamDatabase.new()) == null, "nothing saved, no season")
	check(not store.has_file(), "and reading does not make a file")
	check(not DirAccess.dir_exists_absolute(FOLDER), "nor a folder")
	_clean_up()


func test_a_damaged_file_is_no_season() -> void:
	var store := _store()
	var whole := JSON.stringify({"version": SeasonStore.SAVE_VERSION, "half_seconds": 150.0,
			"season": _session(7).season.to_dict()})
	var texts: Array[String] = ["", "not a season at all", "{", whole.left(whole.length() / 2),
			whole.replace("\"number\":1", "\"number\":null"),
			whole.replace("\"rng_seed\":\"", "\"rng_seed\":1e300,\"seed\":\""),
			"[1, 2, 3]", "{\"version\": 1}", "{\"season\": 5}", "{\"season\": {}}",
			"{\"season\": {\"divisions\": 7, \"cup\": {}}}",
			"{\"season\": {\"divisions\": [{}, {}], \"cup\": {}}}",
			whole.replace("\"score\":[", "\"score\":[\"x\","),
			whole.replace("\"rounds\":[[", "\"rounds\":[[3,")]
	for text in texts:
		_write(text)
		check(store.load_season(TeamDatabase.new()) == null,
				"a file that says \"%s\" is no season" % text.left(40))
	_write_bytes(PackedByteArray([0xff, 0xfe, 0x00, 0x7b, 0xc3, 0x28, 0x7d]))
	check(store.load_season(TeamDatabase.new()) == null, "nor is one that is not text")
	check(store.has_file(), "the damaged file is left where it is")
	store.save(_session(3).season)
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.day == 3, "and a season can be saved over it")
	_write(whole.replace("\"half_seconds\":150.0", "\"half_seconds\":\"long\""))
	check(store.load_season(TeamDatabase.new()) != null and store.half_seconds == 150.0,
			"a half of no length is one of the usual length")
	_write(whole.replace("\"half_seconds\":150.0", "\"half_seconds\":0.5"))
	check(store.load_season(TeamDatabase.new()) != null
			and store.half_seconds == SeasonStore.SHORTEST_HALF,
			"and one that is too short is longer")
	_write(whole.replace("\"season\":", "\"level\":\"hard\",\"season\":"))
	check(store.load_season(TeamDatabase.new()) != null and store.level == SeasonStore.LEVEL,
			"a level that is no number is the usual one")
	_write(whole.replace("\"season\":", "\"level\":99,\"season\":"))
	check(store.load_season(TeamDatabase.new()) != null
			and store.level == SeasonStore.HIGHEST_LEVEL, "and one that is too high is the highest")
	_clean_up()


func test_a_season_whose_saving_was_cut_short_is_still_there() -> void:
	var store := _store()
	store.save(_session(4).season)
	DirAccess.rename_absolute(STORE_PATH, STORE_PATH + ".new")
	check(store.has_file(), "a season of which only the draft is there is there")
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.day == 4 and store.kept_as == "", "and is read from it")
	check(store.save(_session(5).season) == OK
			and store.load_season(TeamDatabase.new()).day == 5
			and DirAccess.get_files_at(FOLDER) == PackedStringArray(["season.json"]),
			"the next one is saved as usual")
	_write("{ cut off")
	var draft := FileAccess.open(STORE_PATH + ".new", FileAccess.WRITE)
	draft.store_string(JSON.stringify({"season": _session(6).season.to_dict()}))
	draft.close()
	read = store.load_season(TeamDatabase.new())
	check(read != null and read.day == 6, "a draft is read if the file itself is damaged")
	store.delete()
	check(not store.has_file(), "and deleting deletes the draft too")
	_clean_up()


## A virus scanner or a backup may have the draft open just when it should
## take the place of the old file.
func test_a_season_is_not_lost_while_another_program_holds_the_draft() -> void:
	var store := _store()
	store.save(_session(2).season)
	var draft := FileAccess.open(STORE_PATH + ".new", FileAccess.WRITE)
	draft.close()
	var other := FileAccess.open(STORE_PATH + ".new", FileAccess.READ)
	var error := store.save(_session(3).season)
	var read := SeasonStore.new(STORE_PATH).load_season(TeamDatabase.new())
	check(error == OK and read != null and read.day == 3,
			"the season is saved all the same (%s)" % error_string(error))
	other.close()
	check(store.save(_session(4).season) == OK
			and store.load_season(TeamDatabase.new()).day == 4, "and so is the next one")
	_clean_up()


func test_a_season_that_cannot_be_read_is_kept() -> void:
	var store := _store()
	store.save(_session(7).season)
	var whole := FileAccess.get_file_as_string(STORE_PATH)
	var newer: Dictionary = JSON.parse_string(whole)
	newer["version"] = SeasonStore.SAVE_VERSION + 1
	_write(JSON.stringify(newer))
	check(store.load_season(TeamDatabase.new()) == null
			and store.kept_as == "season.damaged.json",
			"a season of a later version of the game cannot be read")
	var cut := whole.left(whole.length() - 1)
	_write(cut)
	SeasonStartScreen.remembered = {}
	SeasonSession.current = null
	var screen := SeasonStartScreen.new()
	screen.store = SeasonStore.new(STORE_PATH)
	screen.database = TeamDatabase.new()
	_check_walkable(screen, "a damaged season")
	check(screen.is_setting_up()
			and screen.hint.text == SeasonStartScreen.UNREADABLE % "season.damaged.json",
			"the screen says so, and where the file goes (%s)" % screen.hint.text)
	check(FileAccess.get_file_as_string(STORE_PATH) == cut, "looking changes nothing")
	screen.go_on()
	screen.free()
	check(SeasonSession.current != null and SeasonSession.current.season.day == 0
			and store.load_season(TeamDatabase.new()).day == 0, "a new season begins")
	check(FileAccess.get_file_as_string(FOLDER + "/season.damaged.json") == cut,
			"and the damaged one is kept as it was")
	_write("{")
	check(store.load_season(TeamDatabase.new()) == null
			and store.kept_as == "season.damaged-2.json", "the next one gets another name")
	check(store.save(_season()) == OK
			and FileAccess.get_file_as_string(FOLDER + "/season.damaged.json") == cut
			and FileAccess.get_file_as_string(FOLDER + "/season.damaged-2.json") == "{",
			"so that both are kept")
	SeasonSession.current = null
	_clean_up()


func test_a_season_of_two_divisions_is_refused_and_kept() -> void:
	var store := _store()
	store.save(_session(7).season)
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STORE_PATH))
	old["version"] = 1
	old["season"]["version"] = 1
	old["season"]["divisions"] = old["season"]["divisions"].slice(0, 2)
	var text := JSON.stringify(old)
	_write(text)
	SeasonStartScreen.remembered = {}
	SeasonSession.current = null
	var screen := SeasonStartScreen.new()
	screen.store = SeasonStore.new(STORE_PATH)
	screen.database = TeamDatabase.new()
	_check_walkable(screen, "a season of two divisions")
	check(screen.is_setting_up() and screen.store.outdated
			and screen.hint.text == SeasonStartScreen.OUTDATED % "season.damaged.json"
			and screen.hint.text.contains("two divisions"),
			"the screen says why it cannot go on (%s)" % screen.hint.text)
	check(FileAccess.get_file_as_string(STORE_PATH) == text, "and leaves the file alone")
	screen.go_on()
	screen.free()
	check(store.load_season(TeamDatabase.new()).day == 0 and not store.outdated
			and FileAccess.get_file_as_string(FOLDER + "/season.damaged.json") == text,
			"a new season keeps the old one beside it")
	SeasonSession.current = null
	_clean_up()


func test_a_season_that_cannot_be_saved_says_so() -> void:
	var store := _store()
	_block_saving(true)
	SeasonStartScreen.remembered = {}
	SeasonSession.current = null
	var screen := SeasonStartScreen.new()
	screen.store = store
	screen.database = TeamDatabase.new()
	screen.ensure_built()
	check(screen.warning() == "" and screen.hint.text != SeasonStore.NOT_SAVED,
			"at first nothing is wrong")
	Ui.wanted_scene = ""
	screen.go_on()
	check(SeasonSession.current == null and Ui.wanted_scene == ""
			and screen.hint.text == SeasonStore.NOT_SAVED,
			"a season that cannot be saved does not begin (%s)" % screen.hint.text)
	_block_saving(false)
	screen.go_on()
	screen.free()
	var session := SeasonSession.current
	check(session != null and Ui.wanted_scene == Ui.SEASON_HUB and session.problem == "",
			"it begins once it can")
	var hub := _hub(session)
	var usual := hub.hint.text
	check(usual != "" and usual != SeasonStore.NOT_SAVED, "the hub names the keys")
	_block_saving(true)
	hub.play_quick()
	check(session.problem == SeasonStore.NOT_SAVED and hub.hint.text == session.problem,
			"after a matchday that could not be saved it says so (%s)" % hub.hint.text)
	for sheet in hub.bar.get_child_count():
		hub.show_sheet(sheet)
		check(hub.hint.text == session.problem, "on sheet %d too" % sheet)
	check(store.load_season(TeamDatabase.new()).day == 0, "what was saved before is still there")
	_block_saving(false)
	hub.above().close()
	hub.play_quick()
	check(session.problem == "" and not hub.hint.text.contains(SeasonStore.NOT_SAVED)
			and store.load_season(TeamDatabase.new()).day == 2,
			"with the next matchday everything is saved")
	hub.free()
	SeasonSession.current = null
	_clean_up()


## The teams of a season are kept in its file, where anything can be wrong
## with them.
func test_wrong_values_in_the_teams_of_a_season_do_no_harm() -> void:
	var store := _store()
	store.save(_session(2).season)
	var whole := FileAccess.get_file_as_string(STORE_PATH)
	for key: String in ["role", "number", "look", "name", "attributes"]:
		for value: Variant in [null, [], {}, "x", true]:
			var values: Dictionary = JSON.parse_string(whole)
			values["teams"][3]["team"]["players"][2][key] = value
			_write(JSON.stringify(values))
			var season := store.load_season(TeamDatabase.new())
			if season == null:
				continue
			for league in season.divisions:
				for team in league.teams:
					check(team.problem() == "", "%s is %s: %s can play (%s)" % [
							key, value, team.name, team.problem()])
	_clean_up()


func test_deleting_the_store_forgets_the_season() -> void:
	var store := _store()
	store.save(_session(2).season)
	check(store.has_file(), "there is a season to forget")
	store.delete()
	check(not store.has_file() and store.load_season(TeamDatabase.new()) == null,
			"after deleting there is none")
	store.delete()
	check(not store.has_file(), "deleting twice does no harm")
	_clean_up()


func test_the_store_of_the_game_is_another_file() -> void:
	check(SeasonStore.new().path == SeasonStore.default_path,
			"a store without a path is the one of the game")
	check(SeasonStore.new(STORE_PATH).path == STORE_PATH and STORE_PATH != SeasonStore.default_path,
			"and these tests keep their season elsewhere")
	var usual := SeasonStore.default_path
	SeasonStore.default_path = STORE_PATH
	check(SeasonStore.new().path == STORE_PATH, "the file of the game can be moved")
	SeasonStore.default_path = usual


func test_the_main_menu_leads_to_the_season_and_the_cup() -> void:
	var menu := MainMenu.new()
	menu.ensure_built()
	Ui.wanted_scene = ""
	menu.entry_button("Season").pressed.emit()
	check(Ui.wanted_scene == Ui.SEASON, "Season leads to the screen of the season")
	menu.entry_button("Cup").pressed.emit()
	check(Ui.wanted_scene == Ui.CUP, "Cup leads to the screen of the cup")
	menu.free()
	var scenes := {Ui.SEASON: SeasonStartScreen, Ui.SEASON_HUB: SeasonHubScreen,
			Ui.CUP: CupStartScreen, Ui.CUP_HUB: CupHubScreen}
	for path: String in scenes:
		var packed: PackedScene = load(path)
		var screen: Node = packed.instantiate() if packed != null else null
		check(screen != null and is_instance_of(screen, scenes[path]),
				"%s is the scene of its screen" % path)
		if screen != null:
			screen.free()


func test_the_teams_of_a_season_make_room_for_new_ones() -> void:
	var database := TeamDatabase.new()
	var usual := SeasonStartScreen.teams_for_a_season(database)
	check(usual.size() == 32, "a season has thirty-two teams")
	for i in range(1, usual.size()):
		check(usual[i - 1].rating() >= usual[i].rating(), "the best come first (%d)" % i)
	var weakest := usual[-1]
	var made := TeamData.from_dict(weakest.to_dict())
	made.id = "made-by-hand"
	made.name = "Made By Hand"
	made.built_in = false
	database.teams.append(made)
	var with_new := SeasonStartScreen.teams_for_a_season(database)
	check(with_new.size() == 32 and with_new.has(made), "a team somebody made takes part")
	check(not with_new.has(weakest), "and the weakest of the others makes room")
	made.unlimited = true
	check(SeasonStartScreen.teams_for_a_season(database) == usual,
			"a team without a limit stays out of it")
	made.id = usual[0].id
	database.teams.erase(usual[0])
	var without := SeasonStartScreen.teams_for_a_season(database)
	check(without.size() == 32 and not without.has(made) and without[0].id == usual[0].id
			and without[0].built_in, "and the team of the game plays where it stands in for one")


func test_teams_without_a_place_in_the_season_are_named() -> void:
	var database := TeamDatabase.new()
	check(SeasonStartScreen.crowded_out(database).is_empty(), "the teams of the game have room")
	var made: Array[TeamData] = []
	for i in 37:
		var team := TeamData.from_dict(database.teams[i % 8].to_dict())
		team.id = "made-%d" % i
		team.name = "Made %d" % i
		team.built_in = false
		made.append(team)
	database.teams.append_array(made.slice(0, 32))
	check(SeasonStartScreen.crowded_out(database).is_empty(), "thirty-two of one's own have room")
	database.teams.append_array(made.slice(32))
	var chosen := SeasonStartScreen.teams_for_a_season(database)
	var names := SeasonStartScreen.crowded_out(database)
	check(names.size() == 5, "of thirty-seven, five have not")
	for team in made:
		check(chosen.has(team) != names.has(team.name), "%s is one or the other" % team.name)
	var screen := SeasonStartScreen.new()
	screen.store = _store()
	screen.database = database
	screen.ensure_built()
	check(screen._absent_note.visible and screen._absent_note.text.contains(names[0])
			and screen._absent_note.text.ends_with(" and 2 more."),
			"and the screen says which (%s)" % screen._absent_note.text)
	check(screen.absent_teams(true) == "No room for %s and 4 more." % names[0],
			"in a line where there is no more room (%s)" % screen.absent_teams(true))
	screen.free()
	check(SeasonStartScreen.name_some(["A"]) == "A" and SeasonStartScreen.name_some(["A", "B"])
			== "A and B" and SeasonStartScreen.name_some(["A", "B", "C"]) == "A, B and C"
			and SeasonStartScreen.name_some(["A", "B", "C", "D"]) == "A, B, C and 1 more",
			"names are listed as people list them")
	_clean_up()


func test_a_saved_season_keeps_its_teams() -> void:
	var database := TeamDatabase.new()
	var made := TeamData.from_dict(database.teams[3].to_dict())
	made.id = "made-by-hand"
	made.name = "Made By Hand"
	made.built_in = false
	database.teams.append(made)
	var season := Season.create(SeasonStartScreen.teams_for_a_season(database), made.id, 5)
	var store := _store()
	check(store.save(season) == OK, "a season with a team somebody made is saved")
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.own_id == made.id, "it is there after the team was deleted")
	if read == null:
		return
	var team := read.own_league().team(made.id)
	check(team != null and team.name == "Made By Hand" and not team.built_in
			and team.to_dict() == made.to_dict(), "with the team as it was")
	check(JSON.stringify(read.to_dict()) == JSON.stringify(season.to_dict()),
			"and nothing else is different")
	var values: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STORE_PATH))
	values.erase("teams")
	_write(JSON.stringify(values))
	var older := store.load_season(database)
	check(older != null and older.own_league().team(made.id) == made,
			"a file without teams asks the database for them")
	store.delete()


func test_a_new_season_is_set_up_and_saved() -> void:
	SeasonStartScreen.remembered = {}
	SeasonSession.current = null
	var screen := SeasonStartScreen.new()
	screen.store = _store()
	screen.database = TeamDatabase.new()
	_check_walkable(screen, "a new season")
	check(screen.is_setting_up() and screen.saved == null, "without a saved season, a new one")
	check(screen.board.tiles.size() == 32 and screen.board.captions.size() == 4,
			"all thirty-two teams, in their four divisions")
	for i in screen.board.captions.size():
		check(screen.board.captions[i].text == Season.DIVISION_NAMES[i],
				"which are named (%s)" % screen.board.captions[i].text)
	check(screen.first_focus() == screen.board.tiles[0] and screen.chosen_team() != null,
			"the focus starts on the team that is picked")
	check(not screen.fresh.visible, "there is nothing to replace")
	var tile := screen.board.tiles[9]
	tile.button_pressed = true
	check(screen.chosen_team() == tile.team and screen.board.picked().size() == 1,
			"pressing a team picks it and lets go of the other")
	check(screen.card.title.text == tile.team.name
			and screen.card.tag.text == "Your team  ·  First Division",
			"the card shows it and where it starts (%s)" % screen.card.tag.text)
	screen.half.step(-1)
	check(screen.level.index == QuickMatchScreen.NORMAL_LEVEL, "the computer starts out normal")
	screen.level.step(1)
	Ui.wanted_scene = ""
	screen.go_on()
	var session := SeasonSession.current
	check(Ui.wanted_scene == Ui.SEASON_HUB and session != null, "Begin leads to the hub")
	if session != null:
		check(session.season.own_id == tile.team.id and session.season.day == 0
				and session.season.division_of(tile.team.id) == 1,
				"with a new season of the team that was picked")
		check_near(session.half_seconds, QuickMatchScreen.HALF_SECONDS[0], 0.001,
				"and halves as long as chosen")
		check(session.level == QuickMatchScreen.NORMAL_LEVEL + 1,
				"against a computer as good as chosen")
	var store := SeasonStore.new(STORE_PATH)
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.own_id == tile.team.id, "the new season is saved at once")
	check_near(store.half_seconds, QuickMatchScreen.HALF_SECONDS[0], 0.001,
			"with the length of a half")
	check(store.level == QuickMatchScreen.NORMAL_LEVEL + 1, "and the level of the computer")
	screen.free()
	SeasonSession.current = null
	_clean_up()


func test_a_saved_season_is_continued_or_replaced() -> void:
	SeasonStartScreen.remembered = {}
	SeasonSession.current = null
	var store := _store()
	store.half_seconds = 300.0
	store.level = 1
	store.save(_session(7).season)
	var screen := SeasonStartScreen.new()
	screen.store = SeasonStore.new(STORE_PATH)
	screen.database = TeamDatabase.new()
	_check_walkable(screen, "a saved season")
	check(not screen.is_setting_up() and screen.saved != null, "a saved season is shown")
	check(screen.first_focus() == screen.go and screen.go.text == SeasonStartScreen.CONTINUE,
			"with the button to continue under the focus")
	check(screen.saved_lines[0] == "Season 1  ·  matchday 8 of 19",
			"and where it stands (%s)" % [screen.saved_lines])
	Ui.wanted_scene = ""
	screen.go_on()
	var session := SeasonSession.current
	check(Ui.wanted_scene == Ui.SEASON_HUB and session != null and session.season.day == 7
			and session.season.own_id == OWN, "Continue leads to the hub with that season")
	check(session != null and session.half_seconds == 300.0 and session.level == 1,
			"its length of a half and its level of the computer")
	check(screen.saved_lines[-1] == "A half lasts 5:00  ·  computer: easy",
			"which the screen names (%s)" % screen.saved_lines[-1])
	SeasonSession.current = null

	screen.show_new_season()
	_check_walkable(screen, "a new season in place of a saved one")
	check(screen.is_setting_up() and screen.go.text == SeasonStartScreen.BEGIN,
			"New season leads to setting one up")
	screen.board.tiles[2].button_pressed = true
	screen.go_on()
	check(SeasonSession.current == null and screen.go.text == SeasonStartScreen.BEGIN_SURE,
			"beginning asks once more before it replaces the saved season")
	var kept := SeasonStore.new(STORE_PATH).load_season(TeamDatabase.new())
	check(kept != null and kept.day == 7, "which is still there")
	screen.back()
	check(not screen.is_setting_up(), "Escape leads back to the saved season")
	screen.show_new_season()
	check(screen.go.text == SeasonStartScreen.BEGIN, "and the question is forgotten")
	screen.go_on()
	screen.go_on()
	session = SeasonSession.current
	var replaced := SeasonStore.new(STORE_PATH).load_season(TeamDatabase.new())
	check(session != null and session.season.day == 0
			and session.season.own_id == screen.board.tiles[2].team.id,
			"asked twice, the new season begins")
	check(replaced != null and replaced.day == 0 and replaced.own_id == session.season.own_id,
			"and takes the place of the saved one")
	Ui.wanted_scene = ""
	screen.show_new_season()
	screen.back()
	screen.back()
	check(Ui.wanted_scene == Ui.START, "from the saved season, Escape leads to the main menu")
	screen.free()
	SeasonSession.current = null
	_clean_up()


func test_every_screen_of_a_season_can_be_built_and_walked() -> void:
	var sessions := _sessions()
	for what: String in sessions:
		var session: SeasonSession = sessions[what]
		check(session.season != null, "%s is there" % what)
		var hub := _hub(session)
		for sheet in SeasonHubScreen.SHEET_NAMES.size():
			hub.show_sheet(sheet)
			check(hub.sheet() == sheet and hub.sheets[sheet].visible, "%s: sheet %d opens" % [
					what, sheet])
			_check_walkable(hub, "the hub of %s, sheet %d" % [what, sheet])
		check(hub.first_focus() == hub.play, "%s: the focus starts on the button that leads on"
				% what)
		hub.free()

		var end := SeasonEndScreen.new()
		end.session = session
		_check_walkable(end, "the end of %s" % what)
		check((end.first_focus() == end.next) == session.season.is_over(),
				"%s: the next season is offered only once this one is over" % what)
		end.free()

		var store := _store()
		store.save(session.season)
		var start := SeasonStartScreen.new()
		start.store = store
		start.database = TeamDatabase.new()
		_check_walkable(start, "the way into %s" % what)
		check(start.saved != null and start.saved.day == session.season.day,
				"%s: it is found where it was saved" % what)
		start.show_new_season()
		_check_walkable(start, "a new season in place of %s" % what)
		start.free()

		var result := MatchdayResultScreen.new()
		result.result = session.last_result
		result.setup = session.last_setup
		result.note = SeasonHubScreen.QUICK_NOTE
		_check_walkable(result, "the result in %s" % what)
		result.free()
	var nothing := SeasonHubScreen.new()
	SeasonSession.current = null
	_check_walkable(nothing, "the hub without a season")
	check(nothing.session == null and nothing.bar == null, "a hub without a season shows none")
	nothing.free()
	_clean_up()


func test_the_hub_shows_the_next_match() -> void:
	for day: int in [0, 2, 4, 8, 14]:
		var session := _session(day)
		var season := session.season
		var hub := _hub(session)
		var fixture := season.next_fixture()
		check(fixture != null and fixture.involves(OWN), "on matchday %d there is a match" % day)
		check(hub.step() == SeasonHubScreen.Step.PLAY and hub.play.text == "Play match"
				and hub.quick.visible, "matchday %d: it can be played, or given a quick result"
				% day)
		check(hub.next_caption.text == "Season 1  ·  %s" % season.next_title(),
				"matchday %d: it says what it is and in which season (%s)" % [day,
				hub.next_caption.text])
		check(season.is_cup_day(day) == season.next_title().begins_with(season.cup.name),
				"matchday %d: league or cup" % day)
		var at_home := fixture.home == OWN
		check(hub.next_name.text == season.team_name(fixture.opponent_of(OWN)),
				"matchday %d: the opponent is %s" % [day, hub.next_name.text])
		var setup := session.make_setup()
		check(hub.next_about.text.begins_with("At home" if at_home else "Away at ")
				and hub.next_about.text.contains(Weather.in_words(setup.weather,
				setup.time_of_day)), "matchday %d: and it says where and when (%s)" % [day,
				hub.next_about.text])
		check(hub.calendar.days.size() == 19 and hub.calendar.days[day]["next"]
				and hub.calendar.days[day]["opponent"] == season.team_name(
				fixture.opponent_of(OWN)), "matchday %d: the calendar points at it" % day)
		var own_lines := 0
		for line in hub.coming.matches():
			if line["own"]:
				own_lines += 1
				check(line["home"] == season.team_name(fixture.home)
						and line["away"] == season.team_name(fixture.away) and line["score"] == "",
						"matchday %d: the list of the matchday marks it" % day)
		check(own_lines == 1, "matchday %d: once" % day)
		hub.free()


func test_the_hub_goes_on_without_a_match_of_ones_own() -> void:
	var found: SeasonSession = null
	for seed_value in range(1, 60):
		var session := _session(5, seed_value)
		if session.season.next_kind() == Season.Next.NO_MATCH:
			found = session
			break
	check(found != null, "there is a season in which the team is out of the cup early")
	if found == null:
		return
	var store := _store()
	found.on_changed = func(changed: Season) -> void: store.save(changed)
	var hub := _hub(found)
	check(hub.step() == SeasonHubScreen.Step.GO_ON and hub.play.text == "Go on"
			and not hub.quick.visible, "on a matchday without a match, the button goes on")
	check(hub.next_name.text == "No match today"
			and hub.next_about.text.contains("out of the Town Cup"),
			"and the hub says why (%s)" % hub.next_about.text)
	_check_walkable(hub, "the hub on a matchday without a match")
	hub.go_on()
	check(found.season.day == 6 and found.last_result == null, "going on plays the matchday")
	check(hub.sheet() == SeasonHubScreen.Sheet.MATCHDAY and hub.above() == null,
			"and shows its results, without a result of one's own")
	for line in hub.played.matches():
		check(line["score"] != "", "every tie has a result (%s v %s)" % [line["home"],
				line["away"]])
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.day == 6, "and the season is saved")
	hub.free()
	_clean_up()


func test_the_formation_is_chosen_on_the_overview() -> void:
	# A matchday of the league and one of the cup, which have teams of their own.
	for day: int in [3, 2]:
		var store := _store()
		var session := _session(day)
		session.on_changed = func(changed: Season) -> void: store.save(changed)
		var hub := _hub(session)
		var what := session.season.next_title()
		check(Ui.reachable(hub.first_focus()).has(hub.formation)
				and hub.formation.index == session.season.team(OWN).formation,
				"%s: the overview shows how the team plays" % what)
		for i in Formation.NAMES.size():
			hub.formation.step(1)
			var kind := hub.formation.index
			var own := session.season.team(OWN)
			what = "%s, %s" % [session.season.next_title(), Formation.NAMES[kind]]
			var setup := session.make_setup()
			var side := 0 if setup.teams[0].id == OWN else 1
			check(own.formation == kind and setup.teams[side].formation == kind
					and setup.create_sim().formations[side] == kind
					and _names(setup.teams[side].line_up()) == _names(own.line_up()),
					"%s: the next match is played in it" % what)
			check(Formation.are_alike(own.players[Formation.FIFTH].role,
					own.role_at(Formation.FIFTH)), "%s: by somebody who can" % what)
			check(hub.scene_behind().people.all(func(one: Array) -> bool:
					return own.line_up().has(one[1])), "%s: who plays is to be seen" % what)
			check(hub.next_about.text.contains("you %d" % roundi(own.rating() * 100.0)),
					"%s: the overall is theirs (%s)" % [what, hub.next_about.text])
			var saved := store.load_season(TeamDatabase.new())
			check(saved != null and saved.team(OWN).formation == kind
					and _names(saved.team(OWN).line_up()) == _names(own.line_up())
					and saved.cup.team(OWN).formation == kind, "%s: it is saved" % what)
		for sheet in range(1, hub.sheets.size()):
			hub.show_sheet(sheet)
			check(not Ui.reachable(hub.first_focus()).has(hub.formation),
					"on sheet %d there is nothing of it" % sheet)
		hub.free()
	_clean_up()
	var usual := TeamDatabase.new().find(OWN).formation
	check(_teams().all(func(team: TeamData) -> bool:
			return team.id != OWN or team.formation == usual), "other seasons start as ever")


func test_without_a_match_there_is_no_formation_to_choose() -> void:
	var idle: SeasonSession = null
	for seed_value in range(1, 60):
		idle = _session(5, seed_value)
		if idle.season.next_kind() == Season.Next.NO_MATCH:
			break
	for session: SeasonSession in [idle, _session(1000)]:
		var hub := _hub(session)
		check(session.make_setup() == null and not Ui.focusable(hub).has(hub.formation)
				and not Ui.reachable(hub.first_focus()).has(hub.formation),
				"%s: nothing to choose" % hub.next_name.text)
		_check_walkable(hub, hub.next_name.text)
		hub.free()


func test_the_table_is_in_the_order_of_the_league() -> void:
	var sessions := _sessions()
	for what: String in sessions:
		var session: SeasonSession = sessions[what]
		var season := session.season
		var hub := _hub(session)
		var own_division := season.division_of(OWN)
		check(hub.division.index == own_division, "%s: the table of one's own division" % what)
		for shown in season.divisions.size():
			hub.division.index = shown
			hub.division.changed.emit(shown)
			var league := season.divisions[shown]
			var standings := league.standings()
			var table := league.table()
			check(hub.table.lines.size() == standings.size(), "%s: a line for every team" % what)
			for i in hub.table.lines.size():
				var line := hub.table.lines[i]
				check(line["team_id"] == standings[i] and line["place"] == i + 1
						and line["name"] == league.team_name(standings[i]),
						"%s, division %d: place %d is %s" % [what, shown, i + 1, line["name"]])
				check(line["own"] == (standings[i] == OWN), "%s: only one's own team is marked"
						% what)
				check(line["figures"][6] == str(table[i].points())
						and line["figures"][0] == str(table[i].played),
						"%s: with its points and matches" % what)
				var moves := 0
				if shown < 3 and i >= 6:
					moves = -1
				elif shown > 0 and i < 2:
					moves = 1
				check(line["moves"] == moves, "%s, division %d: place %d moves %d" % [what,
						shown, i + 1, moves])
		hub.free()


func test_the_tree_has_the_right_names() -> void:
	var sessions := _sessions()
	for what: String in sessions:
		var session: SeasonSession = sessions[what]
		var cup := session.season.cup
		var hub := _hub(session)
		check(hub.tree.rounds.size() == cup.round_count() and hub.tree.rounds.size() == 5,
				"%s: the tree has the rounds of the cup" % what)
		for round_index in cup.round_count():
			var ties := cup.fixtures(round_index)
			check(hub.tree.rounds[round_index].size() == ties.size()
					and hub.tree.round_names[round_index] == cup.round_name(round_index),
					"%s: round %d has its ties and its name" % [what, round_index])
			for tie in ties.size():
				var names := hub.tree.names_of(round_index, tie)
				check(names[0] == cup.team_name(ties[tie].home)
						and names[1] == cup.team_name(ties[tie].away),
						"%s: round %d, tie %d is %s v %s" % [what, round_index, tie, names[0],
						names[1]])
				var shown: Dictionary = hub.tree.rounds[round_index][tie]
				check(shown["own"] == ties[tie].involves(OWN), "%s: one's own way is marked"
						% what)
				if ties[tie].is_played():
					check(shown["scores"][0] == str(ties[tie].result.score[0])
							and shown["winner"] == ties[tie].result.winner(),
							"%s: with the result" % what)
				else:
					check(shown["scores"][0] == "" and shown["winner"] == -1,
							"%s: a tie that is not played has no result" % what)
		check(hub.tree.winner_name == cup.team_name(cup.winner_id()),
				"%s: the winner is named once there is one" % what)
		hub.free()


func test_a_quick_result_moves_the_season_on_and_saves_it() -> void:
	var store := _store()
	var session := SeasonStartScreen.session_for(_season(), store)
	var hub := _hub(session)
	var fixture := session.season.next_fixture()
	hub.play_quick()
	check(session.season.day == 1 and fixture.is_played(), "the matchday has been played")
	check(session.last_quick and not session.last_given_up and session.last_result != null,
			"with a quick result for one's own match")
	var over := hub.above() as MatchdayResultScreen
	check(over != null and over.result == session.last_result
			and over.note == SeasonHubScreen.QUICK_NOTE,
			"the result is shown, and that it was not played on the pitch")
	if over != null:
		over.ensure_built()
		check(not over.leave.visible and over.play_again.text == "Go on",
				"it cannot be played again")
		over.close()
	check(hub.above() == null and hub.sheet() == SeasonHubScreen.Sheet.MATCHDAY,
			"then the hub shows the matchday")
	check(hub.played.matches().size() == 16, "with all its matches")
	for line in hub.played.matches():
		check(line["score"] != "", "%s v %s has a result" % [line["home"], line["away"]])
	check(hub.news.plain.strip_edges() == "\n".join(session.season.news)
			and not session.season.news.is_empty(), "and the news of the matchday")
	check(hub.next_caption.text == "Season 1  ·  %s" % session.season.next_title(),
			"the next match is up")
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.day == 1 and _text(read) == _text(session.season),
			"and the season is saved")
	hub.free()
	_clean_up()


## Checks that a press of accept right now does not count on a screen, and that
## one a moment later does.
func _check_no_double(screen: UiScreen, what: String) -> void:
	var press := InputEventAction.new()
	press.action = &"ui_accept"
	press.pressed = true
	check(screen.shield != null and screen.shield.refuses(press),
			"%s: the second half of a double press does not count" % what)
	if screen.shield != null:
		for frame in roundi((PressGuard.MENU_SECONDS + 0.05) * 60.0):
			screen.shield.guard.step(1.0 / 60.0, false)
		check(not screen.shield.refuses(press), "%s: one after a moment does" % what)


func test_a_double_press_plays_no_second_matchday() -> void:
	var session := _session()
	var hub := _hub(session)
	_check_no_double(hub, "the hub when it comes up")
	var without_match := false
	while not session.season.is_over():
		var day := session.season.day
		if hub.step() == SeasonHubScreen.Step.PLAY:
			hub.play_quick()
			if day == 0:
				_check_no_double(hub.above(), "a quick result")
			hub.above().close()
		else:
			hub.go_on()
			without_match = true
		if day < 2 or session.season.day == 18 or without_match:
			_check_no_double(hub, "the hub after matchday %d" % (day + 1))
	check(without_match, "one of the matchdays was without a match of one's own")
	hub.go_on()
	_check_no_double(hub.above(), "the end of the season")
	(hub.above() as SeasonEndScreen).go_on()
	check(session.season.number == 2, "the next season begins")
	_check_no_double(hub, "its hub")
	hub.free()


func test_a_recorded_result_moves_the_season_on_and_saves_it() -> void:
	var store := _store()
	var session := SeasonStartScreen.session_for(_season(), store)
	var setup := session.make_setup()
	var own_side := 0 if setup.teams[0].id == OWN else 1
	check(setup.is_human(own_side) and not setup.is_human(1 - own_side),
			"the person plays the own team, the computer the other")
	session.half_seconds = 90.0
	session.level = 4
	var chosen := session.make_setup()
	check_near(chosen.half_seconds, 90.0, 0.001, "with halves as long as chosen")
	check(chosen.levels[1 - own_side] == 4 and chosen.levels[own_side] == 2,
			"and the computer as good as chosen (%s)" % [chosen.levels])
	var result := _result(setup, 4, 1)
	check(session.record(result, setup), "the result of the match is taken")
	check(session.season.day == 1 and session.last_result == result
			and not session.last_quick and not session.last_given_up,
			"and the matchday is played to its end")
	var fixture := session.season.fixtures_of_matchday(0)[0]
	for played in session.season.fixtures_of_matchday(0):
		check(played.is_played(), "%s v %s has a result" % [played.home, played.away])
		if played.involves(OWN):
			fixture = played
	check(fixture.result.score == [4, 1], "the own match has the result that was played")
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.day == 1, "and the season is saved")
	check(not session.record(_result(setup, 0, 0), setup) and session.season.day == 1,
			"the same match cannot be recorded twice")
	_clean_up()


func test_a_match_that_is_started_waits_for_its_result() -> void:
	var store := _store()
	var session := SeasonStartScreen.session_for(_season(), store)
	store.save(session.season)
	var hub := _hub(session)
	Ui.wanted_scene = ""
	hub.go_on()
	var setup := session.pending
	check(setup != null and Ui.wanted_scene == Ui.MATCH and Ui.last_setup == setup,
			"Play starts the match on the pitch")
	check(not Ui.is_casual(setup) and Ui.counts(setup),
			"it is a match that counts: it cannot be started again")
	check(SeasonSession.current == session, "and the hub will find the season again")
	hub.free()
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.day == 0 and not read.next_fixture().is_played(),
			"while it is played the saved season stands where it stood")
	var again := _hub(session)
	check(session.pending == null and session.season.day == 0 and session.last_result == null,
			"coming back without a result changes nothing")
	check(again.step() == SeasonHubScreen.Step.PLAY
			and again.sheet() == SeasonHubScreen.Sheet.OVERVIEW,
			"the match is still to play")
	again.free()
	_clean_up()


func test_giving_up_counts_as_a_defeat() -> void:
	var store := _store()
	var session := SeasonStartScreen.session_for(_session(1).season, store)
	var before := session.season.own_league().table()[session.season.own_league().position_of(
			OWN) - 1].lost
	session.play()
	var setup := session.pending
	var menu := PauseMenu.new()
	menu.restart_allowed = false
	menu.forfeits = Ui.counts(setup) and Ui.forfeit(setup) != null
	menu.ensure_built()
	check(menu.leave.text == "Give up: lose 0:3", "the pause menu says what giving up costs")
	var texts: Array[String] = []
	for button in menu.buttons:
		texts.append((button as Button).text)
	check(not texts.has("Start again"), "and offers no new start (%s)" % [texts])
	var chosen := [0]
	menu.leave_chosen.connect(func() -> void: chosen[0] += 1)
	menu.leave.pressed.emit()
	check(chosen[0] == 0 and menu.leave.text == "Sure? Press again to lose 0:3",
			"it asks before it gives up")
	menu.leave.pressed.emit()
	check(chosen[0] == 1, "and gives up when asked twice")
	menu.free()

	Ui.wanted_scene = ""
	Ui.leave_match(setup)
	check(Ui.given_up == setup and Ui.wanted_scene == Ui.SEASON_HUB,
			"giving up leads back to the hub")
	var hub := _hub(session)
	var result := session.last_result
	var own_side := 0 if setup.teams[0].id == OWN else 1
	check(Ui.given_up == null and session.pending == null and session.last_given_up,
			"where the match is counted")
	check(result != null and result.score[own_side] == 0 and result.score[1 - own_side] == 3,
			"as lost by three goals to none")
	check(session.season.day == 2, "the matchday is over")
	var row := session.season.own_league().table()[session.season.own_league().position_of(
			OWN) - 1]
	check(row.lost == before + 1 and row.played == 2, "and the defeat is in the table")
	check(hub.sheet() == SeasonHubScreen.Sheet.MATCHDAY, "the hub shows the matchday")
	hub.show_result()
	var over := hub.above() as MatchdayResultScreen
	check(over != null and over.note == "The match was given up. It counts as a 0:3 defeat.",
			"and the result says that the match was given up")
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.day == 2, "the season is saved")
	hub.free()

	var friendly := MatchSetup.new(setup.teams[0], setup.teams[1])
	friendly.controls[0] = "p1"
	Ui.play_match(friendly)
	Ui.wanted_scene = ""
	Ui.leave_match(friendly)
	check(Ui.given_up == null and Ui.wanted_scene == Ui.START and not Ui.counts(friendly),
			"giving up a match that counts for nothing leads to the main menu")
	check(Ui.forfeit(MatchSetup.new(setup.teams[0], setup.teams[1])) == null,
			"and a match nobody plays cannot be given up by anybody")
	_clean_up()


func test_the_end_of_a_season_leads_to_the_next() -> void:
	var store := _store()
	var changes := [0]
	var session := _session(1000)
	session.on_changed = func(changed: Season) -> void:
		changes[0] += 1
		store.save(changed)
	var season := session.season
	var summary := season.summary()
	var hub := _hub(session)
	check(hub.step() == SeasonHubScreen.Step.REVIEW and hub.play.text == "End of season"
			and not hub.quick.visible, "a season that is over leads to its end")
	check(hub.next_name.text == "The season is over" and hub.next_about.text != "",
			"and the hub says so")
	hub.go_on()
	var end := hub.above() as SeasonEndScreen
	check(end != null, "the button shows how the season ended")
	if end == null:
		hub.free()
		return
	end.ensure_built()
	check(end.champion_text == season.team_name(summary["champions"][0])
			and end.champion_text == season.team_name(season.divisions[0].standings()[0]),
			"the champions are the first of the best division (%s)" % end.champion_text)
	check(end.cup_text == season.team_name(season.cup.winner_id()),
			"the cup winners are the winners of the final (%s)" % end.cup_text)
	var second := season.divisions[1].standings()
	var first := season.divisions[0].standings()
	for i in season.divisions.size():
		var names := PackedStringArray()
		for id in season.divisions[i].standings():
			names.append(season.team_name(id))
		var up := names.slice(0, 2) if i > 0 else PackedStringArray()
		var down := names.slice(6) if i < 3 else PackedStringArray()
		check(end.up_names[i] == up, "the first two of the %s go up (%s)" % [
				season.divisions[i].name, end.up_names[i]])
		check(end.down_names[i] == down, "and its last two go down (%s)" % end.down_names[i])
		for mover in up + down:
			check(not end.find_children("*", "FitLabel", true, false).filter(
					func(label: FitLabel) -> bool: return label.text == mover).is_empty(),
					"%s can be read there" % mover)
	var place := "%s in the %s" % [Season.ordinal(season.own_league().position_of(OWN)),
			season.own_league().name]
	check(end.own_text.begins_with(place) or end.own_text.begins_with("Champions"),
			"and it says where one's own team finished (%s)" % end.own_text)
	check(end.history_lines.size() == 1 and end.history_lines[0][0] == "1"
			and end.history_lines[0][1] == end.champion_text,
			"the history has the season that is over")
	end.go_on()
	check(hub.above() == null and session.season != season and session.season.number == 2
			and session.season.day == 0, "Next season begins the next one")
	check(session.season.history.size() == 1 and changes[0] == 1,
			"which takes the past along and is reported")
	var moved_up: String = second[0]
	check(session.season.division_of(moved_up) == 0 and session.season.division_of(first[7]) == 1,
			"with the divisions as they are after going up and down")
	check(hub.step() != SeasonHubScreen.Step.REVIEW
			and hub.sheet() == SeasonHubScreen.Sheet.OVERVIEW
			and hub.next_caption.text == "Season 2  ·  %s" % session.season.next_title(),
			"and the hub shows the new season (%s)" % hub.next_caption.text)
	check(hub.news.plain.contains("Season 2 begins")
			and hub.news.plain.contains(end.champion_text),
			"with a word about what was (%s)" % hub.news.plain)
	var read := store.load_season(TeamDatabase.new())
	check(read != null and read.number == 2 and read.day == 0 and read.history.size() == 1,
			"the new season is saved")
	hub.free()

	_play_to(session, 1000)
	var third := _session(3)
	session.on_over = func(_over: Season) -> Season: return third.season
	check(session.advance() and session.season == third.season,
			"whoever owns the season can say which one follows")
	session.on_over = func(_over: Season) -> Season: return null
	_play_to(session, 1000)
	var last := SeasonEndScreen.new()
	last.session = session
	last.ensure_built()
	Ui.wanted_scene = ""
	last.go_on()
	check(Ui.wanted_scene == session.exit_scene, "and if none follows, the season is left")
	last.free()
	_clean_up()


func test_the_history_of_earlier_seasons_is_shown() -> void:
	var session := _session(1000)
	for i in 2:
		session.advance()
		_play_to(session, 1000)
	var end := SeasonEndScreen.new()
	end.session = session
	end.ensure_built()
	check(end.history_lines.size() == 3, "three seasons, three lines")
	for i in end.history_lines.size():
		var entry: Dictionary = session.season.history[i]
		check(end.history_lines[i][0] == str(i + 1)
				and end.history_lines[i][1] == session.season.team_name(entry["champions"][0])
				and end.history_lines[i][2] == session.season.team_name(entry["cup_winner"]),
				"season %d: its champions and cup winners (%s)" % [i + 1, end.history_lines[i]])
		check(end.history_lines[i][3].contains("Division"), "season %d: and one's own place" % (
				i + 1))
	var lines := end.history_lines.duplicate()
	end.free()
	var again := SeasonEndScreen.new()
	again.session = SeasonSession.new(_copy(session.season))
	again.ensure_built()
	check(again.history_lines == lines, "a season read back shows the same past (%s)" % [
			again.history_lines])
	again.free()


func test_a_cup_is_set_up_as_its_controls_say() -> void:
	CupStartScreen.remembered = {}
	CupSession.current = null
	var screen := CupStartScreen.new()
	screen.database = TeamDatabase.new()
	screen.rng.seed = 3
	_check_walkable(screen, "a new cup")
	check(screen.board.tiles.size() == 32, "all thirty-two teams can be picked")
	check(screen.wanted() == 8 and screen.picked().size() == 8 and screen.own_id() == "",
			"it starts with eight teams at random and none of one's own")
	check(screen.begin.focus_mode == Control.FOCUS_ALL and screen.first_focus() == screen.begin,
			"and can begin at once")
	check(not screen.resume.visible, "there is no cup to go back to")
	check(screen.count_label.text.begins_with("8 of 8"), "it counts the teams (%s)"
			% screen.count_label.text)
	for size_index in Cup.SIZES.size():
		screen.teams.index = size_index
		screen.teams.changed.emit(size_index)
		check(screen.picked().size() == Cup.SIZES[size_index],
				"asked for %d teams, it picks as many" % Cup.SIZES[size_index])
		_check_walkable(screen, "a cup of %d" % Cup.SIZES[size_index])
	check(screen.board.tiles[0].focus_mode == Control.FOCUS_NONE,
			"with all of them in, there is nothing to pick")
	screen.teams.index = 0
	screen.teams.changed.emit(0)
	var inside := screen.picked()
	var out: TeamTile = null
	for tile in screen.board.tiles:
		if not tile.button_pressed:
			out = tile
			break
	out.button_pressed = true
	check(not out.button_pressed and screen.picked() == inside,
			"a team cannot come in while the cup is full")
	var leaving := screen.board.tile_of(inside[0].id)
	leaving.button_pressed = false
	check(screen.picked().size() == 3 and screen.begin.focus_mode == Control.FOCUS_NONE
			and screen.make_session() == null, "one team short, the cup cannot begin")
	_check_walkable(screen, "a cup that is one team short")
	out.button_pressed = true
	check(screen.picked().size() == 4 and screen.picked().has(out.team)
			and screen.begin.focus_mode == Control.FOCUS_ALL, "until another team has come in")
	check(screen.own.labels.size() == 5 and screen.own.labels[0] == "Nobody",
			"one's own team is one of those that are in, or nobody")
	screen.own.step(2)
	var own := screen.picked()[1]
	check(screen.own_id() == own.id and screen.board.tile_of(own.id).tag == "Yours",
			"picking it marks it")
	screen.draw_teams()
	check(screen.picked().size() == 4 and screen.picked().has(own) and screen.own_id() == own.id,
			"drawing the teams again keeps one's own team in")
	screen.half.step(1)
	screen.level.step(-2)
	var session := screen.make_session()
	check(session != null and session.cup.teams.size() == 4 and session.own_id == own.id,
			"the cup is made of the teams that are in")
	check_near(session.half_seconds, QuickMatchScreen.HALF_SECONDS[2], 0.001,
			"with halves as long as chosen")
	check(session.level == 0, "against a computer as good as chosen")
	Ui.wanted_scene = ""
	screen.start()
	check(Ui.wanted_scene == Ui.CUP_HUB and CupSession.current != null
			and CupSession.current.own_id == own.id, "Begin leads to the cup")
	screen.board.tile_of(own.id).button_pressed = false
	check(screen.own_id() == "" and screen.own.index == 0,
			"taking one's own team out leaves nobody")
	screen.free()
	var later := CupStartScreen.new()
	later.database = TeamDatabase.new()
	_check_walkable(later, "a new cup while one is being played")
	check(later.resume.visible and later.first_focus() == later.resume,
			"a cup that is being played can be gone back to")
	Ui.wanted_scene = ""
	later.resume_cup()
	check(Ui.wanted_scene == Ui.CUP_HUB, "which leads to it")
	later.free()
	CupSession.current = null


func test_a_cup_on_its_own_runs_to_a_winner() -> void:
	for count: int in Cup.SIZES:
		for with_own: bool in [false, true]:
			var what := "a cup of %d %s" % [count, "with a team of one's own" if with_own
					else "without one"]
			var own := _teams()[2].id if with_own else ""
			var session := _cup(count, own)
			check(session != null and session.cup.teams.size() == count, "%s is there" % what)
			var hub := _cup_hub(session)
			_check_walkable(hub, what)
			var rounds := session.cup.round_count()
			check(1 << rounds == count and hub.tree.rounds.size() == rounds
					and hub.tree.rounds[0].size() * 2 == count, "%s: the tree has %d rounds" % [
					what, rounds])
			for tie in hub.tree.rounds[0].size():
				var first := session.cup.fixtures(0)[tie]
				var names := hub.tree.names_of(0, tie)
				check(names[0] == session.cup.team_name(first.home)
						and names[1] == session.cup.team_name(first.away),
						"%s: tie %d of the first round is %s v %s" % [what, tie, names[0],
						names[1]])
			var steps := 0
			while not session.is_over() and steps < 40:
				steps += 1
				var round_index := session.round_index()
				var tie := hub.chosen_tie()
				check(tie != null and not tie.is_played() and hub.play.text
						== CupHubScreen.STEP_NAMES[hub.step()], "%s: step %d has a tie to play"
						% [what, steps])
				if session.own_tie() != null:
					check(hub.step() == CupHubScreen.Step.OWN_TIE and tie.involves(own)
							and not hub.whole_round.visible and not hub.ties.visible,
							"%s: one's own tie is the one to play" % what)
					hub.play_quick()
					check(tie.is_played() and session.cup.is_round_played(round_index),
							"%s: after it the rest of the round is played" % what)
					var over := hub.above() as MatchdayResultScreen
					check(over != null and over.result == tie.result,
							"%s: and its result is shown" % what)
					if over != null:
						over.close()
				elif steps % 2 == 1:
					check(hub.step() == CupHubScreen.Step.PICKED_TIE and hub.ties.visible
							and hub.ties.labels.size() == session.open_ties().size(),
							"%s: any open tie can be picked" % what)
					hub.ties.step(1)
					var picked := hub.chosen_tie()
					hub.play_quick()
					check(picked.is_played(), "%s: the tie that was picked gets its result" % what)
				else:
					hub.play_round()
					check(session.cup.is_round_played(round_index),
							"%s: the whole round is played at once" % what)
				_check_walkable(hub if hub.above() == null else hub.above(), "%s after step %d" % [
						what, steps])
			var winner := session.cup.winner_id()
			check(session.is_over() and winner != "", "%s has a winner" % what)
			check(hub.tree.winner_name == session.cup.team_name(winner),
					"%s: the tree names the winner" % what)
			var shown := hub.above() as CupWinnerScreen
			check(shown != null, "%s: the winner's screen comes up by itself" % what)
			if shown != null:
				shown.close()
			check(hub.step() == CupHubScreen.Step.WINNER and hub.play.text == "The winner"
					and not hub.quick.visible and not hub.whole_round.visible,
					"%s: nothing is left to play" % what)
			_check_walkable(hub, "%s that is over" % what)
			hub.go_on()
			var screen := hub.above() as CupWinnerScreen
			if screen != null:
				screen.ensure_built()
			check(screen != null and screen.winner_text == session.cup.team_name(winner),
					"%s: the winner's screen names the winner" % what)
			if screen != null:
				_check_walkable(screen, "the winner of %s" % what)
				check(screen.path_lines.size() == rounds
						and screen.path_lines[-1][0] == "Final",
						"%s: with every tie on the way (%s)" % [what, screen.path_lines])
				check((screen.own_text != "") == with_own,
						"%s: and a word about one's own team (%s)" % [what, screen.own_text])
				CupSession.current = session
				Ui.wanted_scene = ""
				screen.start_again()
				check(Ui.wanted_scene == Ui.CUP and CupSession.current == null,
						"%s: a new cup leads to setting one up" % what)
			hub.free()


func test_a_tie_of_a_cup_is_played_on_the_pitch() -> void:
	var session := _cup(8)
	var hub := _cup_hub(session)
	hub.ties.step(1)
	var tie := hub.chosen_tie()
	check(tie == session.open_ties()[1] and hub.tree.rounds[0][1]["chosen"],
			"the tie that is picked is marked in the tree")
	hub.go_on()
	var screen := hub.above() as TieScreen
	check(screen != null and screen.tie == tie, "playing it asks who plays")
	if screen == null:
		hub.free()
		return
	_check_walkable(screen, "a tie of a cup")
	check(screen.cards[0].title.text == session.cup.team_name(tie.home)
			and screen.cards[1].title.text == session.cup.team_name(tie.away),
			"it shows the two teams")
	check(screen.side() == 0 and screen.cards[0].tag.text == "Home  ·  you"
			and screen.cards[1].tag.text == "Away  ·  computer", "the home team is offered first")
	screen.who.step(1)
	check(screen.side() == 1 and screen.cards[1].tag.text == "Away  ·  you",
			"or the away team")
	screen.who.step(1)
	check(screen.side() == -1 and screen.cards[0].tag.text == "Home  ·  computer"
			and screen.cards[1].tag.text == "Away  ·  computer", "or nobody: just watching")
	Ui.wanted_scene = ""
	screen.start()
	var watched := session.pending
	check(watched != null and Ui.wanted_scene == Ui.MATCH and session.pending_tie == tie
			and not watched.is_human(0) and not watched.is_human(1) and watched.needs_winner,
			"Kick off starts the tie, which has to have a winner")
	check(Ui.counts(watched) and Ui.forfeit(watched) == null,
			"a tie that is only watched cannot be lost by giving up")
	Ui.leave_match(watched)
	hub.free()
	hub = _cup_hub(session)
	check(session.pending == null and not tie.is_played() and Ui.given_up == null,
			"leaving it leaves the tie open")

	session.level = 3
	check(session.play(tie, 1), "the same tie can be started again")
	var played := session.pending
	check(played.is_human(1) and not played.is_human(0), "this time as the away team")
	check(played.levels[0] == 3 and played.levels[1] == 2,
			"against a computer as good as chosen (%s)" % [played.levels])
	Ui.leave_match(played)
	hub.free()
	hub = _cup_hub(session)
	check(tie.is_played() and tie.result.score == [3, 0] and session.last_given_up,
			"giving it up counts as a 0:3 defeat")
	check(tie.winner_id() == tie.home and session.open_ties().size() == 3,
			"and the other team goes through")
	hub.show_result()
	var over := hub.above() as MatchdayResultScreen
	check(over != null and over.note.contains("given up"), "the result says so")
	if over != null:
		over.close()

	var next := hub.chosen_tie()
	var setup := session.make_setup(next, 0)
	check(session.record(next, _result(setup, 2, 2), setup) and next.is_played()
			and next.result.winner() >= 0, "a tie that comes in level is decided all the same")
	check(not session.record(next, _result(setup, 1, 0), setup), "and cannot be decided twice")
	hub.free()
	CupSession.current = null


func test_the_formation_of_the_team_one_plays_lasts_for_the_cup() -> void:
	var session := _cup(8)
	var entrants := session.cup.teams.duplicate()
	var before := entrants.map(func(team: TeamData) -> Dictionary: return team.to_dict())
	var hub := _cup_hub(session)
	var tie := hub.chosen_tie()
	hub.go_on()
	var screen := hub.above() as TieScreen
	check(screen != null, "a tie asks who plays")
	if screen == null:
		hub.free()
		return
	screen.ensure_built()
	for who: String in ["the home team", "the away team", "nobody"]:
		for team in 2:
			var chooser := screen.cards[team].formation
			var own := team == screen.side()
			check(chooser.disabled != own and Ui.focusable(screen).has(chooser) == own
					and Ui.reachable(screen.who).has(chooser) == own,
					"playing %s, the formation of team %d can be chosen: %s" % [who, team, own])
			check(chooser.index == session.cup.team([tie.home, tie.away][team]).formation,
					"and is the one it plays in")
		_check_walkable(screen, "a tie with %s" % who)
		screen.who.step(1)
	var id := tie.home
	check(screen.side() == 0, "back to the home team")
	screen.cards[0].formation.step(1)
	var picked := screen.cards[0].formation.index
	var setup := session.make_setup(tie, 0)
	var six := _names(setup.teams[0].line_up())
	check(picked == (int(entrants[session.cup.team_ids().find(id)].formation) + 1)
			% Formation.NAMES.size() and setup.teams[0].formation == picked
			and setup.create_sim().formations[0] == picked, "the tie is played in the new one")
	check(screen.cards[0].rating.text
			== "Overall %d" % roundi(setup.teams[0].rating() * 100.0),
			"and the card says how good the team is in it")
	screen.close()
	hub.free()

	var rounds := 0
	while not session.is_over():
		for open in session.open_ties():
			if not open.involves(id):
				session.quick_result(open)
				continue
			var side := 0 if open.home == id else 1
			setup = session.make_setup(open, side)
			check(setup.teams[side].formation == picked
					and _names(setup.teams[side].line_up()) == six,
					"round %d: it still plays like that" % rounds)
			session.record(open, _result(setup, 3 if side == 0 else 0, 3 if side == 1 else 0),
					setup)
		rounds += 1
	check(rounds == 3 and session.cup.winner_id() == id, "up to the cup it wins")
	for i in entrants.size():
		check(entrants[i].to_dict() == before[i] and (entrants[i].id == id
				or session.cup.teams[i] == entrants[i]),
				"%s: outside this cup everything is as it was" % entrants[i].name)
	CupSession.current = null


func test_the_cup_says_that_it_is_not_saved() -> void:
	var start := CupStartScreen.new()
	start.database = TeamDatabase.new()
	start.ensure_built()
	var hub := _cup_hub(_cup(4))
	for screen: UiScreen in [start, hub]:
		var found := false
		for label in screen.find_children("*", "Label", true, false):
			if (label as Label).text == CupStartScreen.NOT_SAVED:
				found = true
		check(found, "%s says that a cup is not saved" % (screen.get_script() as GDScript)
				.get_global_name())
		screen.free()
	check(CupStartScreen.NOT_SAVED.contains("not saved"), "in so many words")
	CupSession.current = null
