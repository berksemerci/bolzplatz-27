# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Saved careers: saving under a name, the list, loading, deleting, and
## files that are not careers.

const FOLDER := "user://test_careers"
const OWN := "canalside-otters"


func _empty_folder() -> void:
	var folder := DirAccess.open(FOLDER)
	if folder == null:
		return
	for file in folder.get_files():
		folder.remove(file)
	DirAccess.remove_absolute(FOLDER)


## A store with an empty folder of its own.
func _store() -> CareerStore:
	_empty_folder()
	var store := CareerStore.new()
	store.folder = FOLDER
	return store


func _career(seed_value: int, career_name: String, own := OWN) -> Career:
	return Career.create(TeamDatabase.built_in_teams(), own, seed_value, career_name)


## Plays so many matchdays, with quick results for the person's team.
func _play(career: Career, days: int) -> void:
	for i in days:
		if career.due() != Career.Stage.SEASON:
			return
		if career.season.awaits_result():
			career.record_result(career.quick_result())
		career.finish_matchday()


func _text(career: Career) -> String:
	return JSON.stringify(career.to_dict())


func _write(file: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var written := FileAccess.open(FOLDER.path_join(file), FileAccess.WRITE)
	written.store_buffer(bytes)
	written.close()


func _files() -> Array:
	return Array(DirAccess.get_files_at(FOLDER)) if DirAccess.dir_exists_absolute(FOLDER) else []


func test_a_store_without_careers_has_nothing() -> void:
	var store := _store()
	check(CareerStore.new().folder == "user://careers" and FOLDER != "user://careers",
			"the careers of the game are kept in a folder these tests do not touch")
	check(store.list().is_empty() and not store.has("Anything")
			and store.load_career("Anything") == null and not store.delete_career("Anything"),
			"a folder that is not there holds no careers")
	check(store.free_name("My town") == "My town" and store.free_name("  ") == "Career"
			and store.free_name(" Two words ") == "Two words", "and every name is free")
	check(not DirAccess.dir_exists_absolute(FOLDER), "looking does not make the folder")
	check(store.save_career(null) == "The career needs a name."
			and store.save_career(_career(1, "  ")) == "The career needs a name."
			and _files().is_empty(), "a career without a name is not saved")
	_empty_folder()


func test_a_career_is_saved_and_loaded_by_its_name() -> void:
	var store := _store()
	var career := _career(3, "First town")
	_play(career, 6)
	check(store.save_career(career) == "", "a career is saved")
	check(_files() == ["career-first-town.json"], "in one file named after it: %s" % [_files()])
	check(store.has("First town") and not store.has("first town") and not store.has("First"),
			"it is found by its name")
	var loaded := store.load_career("First town")
	check(loaded != null and loaded != career, "and loaded")
	if loaded == null:
		return
	check(_text(loaded) == _text(career) and loaded.name == "First town"
			and loaded.season.day == 6, "as it was saved")
	_play(career, 40)
	_play(loaded, 40)
	career.advance()
	loaded.advance()
	check(career.due() == Career.Stage.DEVELOPMENT and _text(loaded) == _text(career),
			"played on, both go the same way")
	check(store.save_career(career) == "" and _files() == ["career-first-town.json"],
			"saved again, it takes the place of what was saved before")
	var in_summer := store.load_career("First town")
	check(in_summer != null and in_summer.due() == Career.Stage.DEVELOPMENT
			and _text(in_summer) == _text(career), "and the summer is loaded as it was saved")
	var plain := true
	for byte in FileAccess.get_file_as_bytes(FOLDER.path_join("career-first-town.json")):
		if byte == 0 or byte > 127:
			plain = false
	check(plain, "the file is plain text")
	_empty_folder()


func test_how_the_matches_are_played_is_kept_with_the_career() -> void:
	var store := _store()
	var career := _career(3, "Slow")
	check(career.half_seconds == SeasonStore.HALF_SECONDS and career.level == SeasonStore.LEVEL,
			"a new career has halves of the usual length and the usual computer")
	career.half_seconds = 300.0
	career.level = 4
	check(store.save_career(career) == "", "a career with others is saved")
	var loaded := store.load_career("Slow")
	check(loaded != null and loaded.half_seconds == 300.0 and loaded.level == 4,
			"and comes back with them")
	var values := career.to_dict()
	values.erase("half_seconds")
	values.erase("level")
	var older := Career.from_dict(values)
	check(older != null and older.half_seconds == SeasonStore.HALF_SECONDS
			and older.level == SeasonStore.LEVEL, "a career saved without them has the usual ones")
	for wrong: Array in [[0.5, -3, SeasonStore.SHORTEST_HALF, 0],
			[1.0e9, 99, SeasonStore.LONGEST_HALF, SeasonStore.HIGHEST_LEVEL],
			["long", "hard", SeasonStore.HALF_SECONDS, SeasonStore.LEVEL]]:
		values["half_seconds"] = wrong[0]
		values["level"] = wrong[1]
		var read := Career.from_dict(values)
		check(read != null and read.half_seconds == wrong[2] and read.level == wrong[3],
				"%s and %s are brought to %s and %s" % wrong)
	_empty_folder()


func test_the_list_names_what_is_saved() -> void:
	var store := _store()
	var first := _career(1, "Alpha")
	var second := _career(2, "Beta", "")
	var third := _career(3, "Gamma", "harbour-herons")
	_play(third, 40)
	third.advance()
	third.advance()
	_play(second, 3)
	for career: Career in [first, second, third]:
		check(store.save_career(career) == "", "%s is saved" % career.name)
	var list := store.list()
	check(list.size() == 3, "three careers are listed")
	var found := {}
	for i in list.size():
		var entry := list[i]
		found[entry["name"]] = entry
		check(entry["saved"] > 0 and entry["file"] == "career-%s.json" % entry["name"].to_lower(),
				"%s: the list says when it was saved and in which file" % entry["name"])
		check(i == 0 or list[i - 1]["saved"] > entry["saved"]
				or (list[i - 1]["saved"] == entry["saved"] and list[i - 1]["name"] < entry["name"]),
				"the one saved last comes first, and of two saved together the first by name")
	check(found.size() == 3 and found["Alpha"]["team"] == "Canalside Otters"
			and found["Alpha"]["season"] == 1 and found["Alpha"]["stage"] == Career.Stage.SEASON
			and found["Beta"]["team"] == "" and found["Gamma"]["team"] == "Harbour Herons"
			and found["Gamma"]["stage"] == Career.Stage.RETIREMENTS
			and found["Gamma"]["season"] == 1,
			"with its name, its team, its season and what is due: %s" % [list])
	OS.delay_msec(1100)
	_play(first, 2)
	check(store.save_career(first) == "" and store.list()[0]["name"] == "Alpha"
			and store.list().size() == 3, "a career that is saved again moves to the top")
	_empty_folder()


func test_names_are_told_apart() -> void:
	var store := _store()
	var plain := _career(1, "My Town")
	var same_file := _career(2, "my-town")
	var signs := _career(3, "???")
	var far := _career(4, "K\u00f6ln \u2013 Stra\u00dfe \U01d11e \"1\"")
	for career: Career in [plain, same_file, signs, far]:
		check(store.save_career(career) == "", "a career called %s is saved" % career.name)
	var files := _files()
	files.sort()
	check(files.size() == 4 and files.has("career-my-town.json")
			and files.has("career-my-town-2.json") and files.has("career.json"),
			"each in a file of its own: %s" % [files])
	for career: Career in [plain, same_file, signs, far]:
		var loaded := store.load_career(career.name)
		check(loaded != null and loaded.name == career.name and _text(loaded) == _text(career),
				"%s is loaded by its name" % career.name)
	var ascii := true
	for file: String in files:
		for byte in FileAccess.get_file_as_bytes(FOLDER.path_join(file)):
			if byte == 0 or byte > 127:
				ascii = false
	check(ascii, "whatever the name, the files are plain text")
	check(store.free_name("My Town") == "My Town 2" and store.free_name("my-town") == "my-town 2"
			and store.free_name("My town") == "My town" and store.free_name("") == "Career",
			"a name that is taken gets a number")
	var second := _career(5, store.free_name("My Town"))
	check(store.save_career(second) == "" and store.free_name("My Town") == "My Town 3"
			and store.list().size() == 5 and store.load_career("My Town").rng.seed == 1
			and store.load_career("My Town 2").rng.seed == 5, "and is a career of its own")
	var device := _career(6, "Con")
	var long := _career(7, "A very long name ".repeat(20))
	check(store.save_career(device) == "" and _files().has("career-con.json")
			and store.load_career("Con") != null,
			"a name that no file can have on some computers is the name of a career all the same")
	check(store.save_career(long) == "" and store.load_career(long.name) != null
			and store.load_career(long.name).name.length() == 340,
			"and so is a very long one")
	var longest := 0
	for file: String in _files():
		longest = maxi(longest, file.length())
	check(longest > 40 and longest <= 64, "which does not make a very long file name (%d)"
			% longest)
	_empty_folder()


func test_a_career_is_deleted_by_its_name() -> void:
	var store := _store()
	var first := _career(1, "Stays")
	var second := _career(2, "Goes")
	check(store.save_career(first) == "" and store.save_career(second) == ""
			and store.list().size() == 2, "two careers are saved")
	check(store.delete_career("Goes"), "one is deleted")
	check(not store.has("Goes") and store.load_career("Goes") == null
			and _files() == ["career-stays.json"] and store.list().size() == 1
			and store.list()[0]["name"] == "Stays", "and gone")
	check(not store.delete_career("Goes") and not store.delete_career("Never there")
			and store.has("Stays"), "what is not there cannot be deleted")
	check(_text(store.load_career("Stays")) == _text(first), "the other one is as it was")
	_empty_folder()


func test_a_career_whose_saving_was_cut_short_is_still_there() -> void:
	var store := _store()
	var career := _career(3, "Cut short")
	check(store.save_career(career) == "", "a career is saved")
	var path := FOLDER.path_join("career-cut-short.json")
	DirAccess.rename_absolute(path, path + ".new")
	store = CareerStore.new()
	store.folder = FOLDER
	check(store.list().size() == 1 and store.list()[0]["file"] == "career-cut-short.json"
			and store.list()[0]["saved"] > 0 and store.has("Cut short"),
			"a career of which only the draft is there is listed")
	check(_text(store.load_career("Cut short")) == _text(career), "and loaded")
	check(store.free_name("Cut short") == "Cut short 2", "its name is taken")
	_play(career, 1)
	check(store.save_career(career) == "" and _files() == ["career-cut-short.json"]
			and _text(store.load_career("Cut short")) == _text(career),
			"it is saved under its own name again (%s)" % [_files()])
	_write("career-cut-short.json.new", "{".to_ascii_buffer())
	var other := FileAccess.open(path + ".new", FileAccess.READ)
	_play(career, 1)
	check(store.save_career(career) == "" and _text(store.load_career("Cut short"))
			== _text(career), "and while another program holds the draft")
	other.close()
	check(store.delete_career("Cut short") and _files().is_empty() and store.list().is_empty(),
			"deleting leaves nothing that could come back (%s)" % [_files()])
	_empty_folder()


func test_a_copy_of_a_career_is_a_career_of_its_own() -> void:
	var store := _store()
	var career := _career(3, "Twins")
	store.save_career(career)
	_write("career-twins - Copy.json", FileAccess.get_file_as_bytes(
			FOLDER.path_join("career-twins.json")))
	_play(career, 2)
	check(store.save_career(career) == "", "the career goes on after it was copied")
	var names: Array = store.list().map(func(entry: Dictionary) -> String: return entry["name"])
	names.sort()
	check(names == ["Twins", "Twins 2"], "both are listed, with names of their own (%s)" % [names])
	var copy := store.load_career("Twins 2")
	check(store.load_career("Twins").season.day == 2 and copy != null and copy.season.day == 0,
			"each is loaded from its own file")
	_play(copy, 1)
	check(store.save_career(copy) == "" and _files().size() == 2
			and store.load_career("Twins").season.day == 2
			and store.load_career("Twins 2").season.day == 1, "and saved to it")
	check(store.delete_career("Twins 2") and _files() == ["career-twins.json"],
			"and deleted with it")
	_empty_folder()


func test_a_career_that_cannot_be_saved_keeps_what_was_there() -> void:
	var store := _store()
	var career := _career(3, "Blocked")
	store.save_career(career)
	var before := _text(career)
	var draft := FOLDER.path_join("career-blocked.json" + SavedFile.DRAFT)
	DirAccess.make_dir_absolute(draft)
	_play(career, 1)
	check(store.save_career(career) == "The career could not be saved.", "it says so")
	check(_text(store.load_career("Blocked")) == before, "the one saved before is still there")
	DirAccess.remove_absolute(draft)
	check(store.save_career(career) == "" and _text(store.load_career("Blocked")) == _text(career),
			"and gives way as soon as it can")
	_empty_folder()


## Values of the wrong kind in the season of a career: it is read or it is
## passed over, without a word in the log.
func test_a_career_with_wrong_values_does_no_harm() -> void:
	var store := _store()
	var career := _career(9, "Odd")
	_play(career, 3)
	store.save_career(career)
	var whole := _text(career)
	var read := 0
	for key: String in ["divisions", "cup", "number", "day", "own_id", "history", "news"]:
		for value: Variant in [null, 7, "x", [], [null], [{}, {}], {}, {"rounds": 5}, true]:
			var values: Dictionary = JSON.parse_string(whole)
			values["season"][key] = value
			_write("career-odd.json", JSON.stringify(values).to_ascii_buffer())
			read += store.list().size()
	for value: Variant in [null, 7, "x", [], [null], {}, true]:
		var values: Dictionary = JSON.parse_string(whole)
		values["season"]["divisions"][0]["rounds"][0] = value
		_write("career-odd.json", JSON.stringify(values).to_ascii_buffer())
		read += store.list().size()
		values = JSON.parse_string(whole)
		values["teams"][0]["team"]["players"][1] = value
		_write("career-odd.json", JSON.stringify(values).to_ascii_buffer())
		read += store.list().size()
	check(read > 0 and read < 63 + 14, "some of them can be read, others cannot (%d)" % read)
	_empty_folder()


func test_a_file_that_is_not_a_career_is_passed_over() -> void:
	var store := _store()
	var career := _career(7, "Sound")
	_play(career, 4)
	check(store.save_career(career) == "", "a career is saved")
	var text := FileAccess.get_file_as_string(FOLDER.path_join("career-sound.json"))
	var newer: Dictionary = JSON.parse_string(text)
	newer["version"] = Career.SAVE_VERSION + 1
	newer["name"] = "Newer"
	var damaged := {
		"cut.json": text.left(text.length() / 2).replace("Sound", "Cut").to_ascii_buffer(),
		"empty.json": PackedByteArray(),
		"list.json": "[1, 2, 3]".to_ascii_buffer(),
		"words.json": "This is not a career.".to_ascii_buffer(),
		"other.json": "{\"name\": \"Other\", \"version\": 1, \"teams\": 16}".to_ascii_buffer(),
		"newer.json": JSON.stringify(newer).to_ascii_buffer(),
		"bytes.json": PackedByteArray([123, 34, 110, 0, 200, 255, 34, 58, 49, 125]),
		"latin.json": "{\"name\": \"Stra\u00dfe\"}".to_utf8_buffer(),
		"notes.txt": text.to_ascii_buffer()}
	for file: String in damaged:
		_write(file, damaged[file])
	var list := store.list()
	check(list.size() == 1 and list[0]["name"] == "Sound"
			and list[0]["file"] == "career-sound.json", "only the career is listed: %s" % [list])
	check(store.passed_over == damaged.size() - 1,
			"and the store knows how many files it passed over: %d" % store.passed_over)
	for wanted: String in ["Cut", "Other", "Newer", "Stra\u00dfe", ""]:
		check(not store.has(wanted) and store.load_career(wanted) == null,
				"there is no career called '%s'" % wanted)
	check(store.has("Sound") and _text(store.load_career("Sound")) == _text(career),
			"the career is still loaded")
	check(store.free_name("Other") == "Other 2" and store.free_name("Newer") == "Newer 2"
			and store.free_name("Sound") == "Sound 2", "a new career gets a name no file has")
	var untouched := true
	for file: String in damaged:
		if FileAccess.get_file_as_bytes(FOLDER.path_join(file)) != damaged[file]:
			untouched = false
	check(untouched and _files().size() == damaged.size() + 1,
			"and the other files are left as they were")
	check(not store.delete_career("Newer") and not store.delete_career("Other")
			and _files().has("newer.json") and _files().has("other.json"),
			"what cannot be read is not deleted by name")
	var other := _career(8, "Newer")
	check(store.save_career(other) == "" and store.has("Newer")
			and _text(store.load_career("Newer")) == _text(other)
			and _files().size() == damaged.size() + 2 and store.list().size() == 2
			and FileAccess.get_file_as_bytes(FOLDER.path_join("newer.json"))
			== damaged["newer.json"],
			"nor written over by a career of the same name, which gets a file of its own")
	check(store.delete_career("Newer") and not store.has("Newer")
			and _files().has("newer.json") and _files().size() == damaged.size() + 1,
			"and which can be deleted without it")
	_empty_folder()
