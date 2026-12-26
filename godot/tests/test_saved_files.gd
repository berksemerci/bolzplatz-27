# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Writing and reading the files of a person: whatever happens in between, a
## good copy is there afterwards.

const FOLDER := "user://test_saved_files"
const PATH := FOLDER + "/thing.json"
const OLD := "{\"value\": \"old\"}"
const NEW := "{\"value\": \"new\"}"
const DAMAGED := "{\"value\": \"ol"


## An empty folder with these files in it.
func _files(contents: Dictionary) -> void:
	_clean_up()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in contents:
		var opened := FileAccess.open(FOLDER.path_join(file), FileAccess.WRITE)
		opened.store_string(contents[file])
		opened.close()


func _clean_up() -> void:
	if not DirAccess.dir_exists_absolute(FOLDER):
		return
	for folder in DirAccess.get_directories_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(folder))
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	DirAccess.remove_absolute(FOLDER)


func _names() -> Array:
	return Array(DirAccess.get_files_at(FOLDER))


func _content(file: String) -> String:
	return FileAccess.get_file_as_string(FOLDER.path_join(file))


## What is read from the file, or "" for nothing.
func _value() -> String:
	var read: Variant = SavedFile.read(PATH, SavedFile.json)
	return read["value"] if read != null else ""


func test_a_file_is_written_and_read() -> void:
	_clean_up()
	check(SavedFile.read(PATH, SavedFile.json) == null and not SavedFile.exists(PATH)
			and SavedFile.modified(PATH) == 0, "without a file there is nothing")
	check(SavedFile.write(PATH, OLD, SavedFile.json) == OK and _value() == "old",
			"a file is written, and its folder made")
	check(SavedFile.write(PATH, NEW, SavedFile.json) == OK and _value() == "new",
			"a file is written in place of another")
	check(_names() == ["thing.json"], "nothing else is left in the folder (%s)" % [_names()])
	check(SavedFile.exists(PATH) and SavedFile.modified(PATH) > 0, "the file is there")
	check(SavedFile.delete(PATH) == OK and not SavedFile.exists(PATH) and _names().is_empty(),
			"and can be deleted")
	check(SavedFile.delete(PATH) == OK, "deleting what is not there is no mistake")
	_clean_up()


## Every state in which a write that was cut short can leave the folder.
func test_a_write_that_was_cut_short_costs_nothing() -> void:
	var draft := "thing.json" + SavedFile.DRAFT
	var backup := "thing.json" + SavedFile.BACKUP
	for state: Array in [
			["the draft was being written", {"thing.json": OLD, draft: DAMAGED}, "old"],
			["the draft was whole", {"thing.json": OLD, draft: NEW}, "old"],
			["the old file had stepped aside", {backup: OLD, draft: NEW}, "new"],
			["the draft was in place", {"thing.json": NEW, backup: OLD}, "new"],
			["the draft was gone", {backup: OLD}, "old"],
			["the draft was all there was", {draft: NEW}, "new"],
			["the draft was damaged", {backup: OLD, draft: DAMAGED}, "old"],
			["the file was written in place", {"thing.json": DAMAGED, draft: NEW}, "new"]]:
		var what: String = state[0]
		_files(state[1])
		check(_value() == state[2], "%s: %s is read (%s)" % [what, state[2], _value()])
		check(SavedFile.exists(PATH) and SavedFile.modified(PATH) > 0,
				"%s: the file counts as there" % what)
		check(SavedFile.names_in(FOLDER) == PackedStringArray(["thing.json"]),
				"%s: it is found under its own name" % what)
		# A write that fails now must leave the copy that was read.
		DirAccess.make_dir_absolute(FOLDER.path_join("folder"))
		check(SavedFile.write(PATH, "{\"value\": \"next\"}", SavedFile.json) == OK
				and _value() == "next", "%s: the next write works" % what)
		check(not _names().has(draft) and not _names().has(backup),
				"%s: and tidies up (%s)" % [what, _names()])
		_files(state[1])
		check(SavedFile.delete(PATH) == OK and _names().is_empty() and _value() == "",
				"%s: deleting leaves nothing to come back" % what)
	_clean_up()


func test_a_file_that_cannot_be_read_is_kept() -> void:
	_files({"thing.json": DAMAGED})
	check(SavedFile.aside(PATH) == FOLDER + "/thing.damaged.json", "it is known where it goes")
	check(SavedFile.write(PATH, NEW, SavedFile.json) == OK and _value() == "new"
			and _content("thing.damaged.json") == DAMAGED,
			"a damaged file is kept beside the new one (%s)" % [_names()])
	_files({"thing.json": "second", "thing.damaged.json": "first"})
	SavedFile.write(PATH, NEW, SavedFile.json)
	check(_content("thing.damaged.json") == "first" and _content("thing.damaged-2.json")
			== "second", "and never over an earlier one (%s)" % [_names()])
	_files({"thing.json": DAMAGED, "thing.json" + SavedFile.DRAFT: DAMAGED})
	check(_value() == "" and SavedFile.exists(PATH), "two damaged copies are nothing")
	_clean_up()


func test_a_write_that_fails_leaves_what_was_there() -> void:
	# A folder where the draft should go keeps it from being written.
	_files({"thing.json": OLD})
	DirAccess.make_dir_absolute(PATH + SavedFile.DRAFT)
	check(SavedFile.write(PATH, NEW, SavedFile.json) != OK, "the failure is reported")
	check(_value() == "old" and _names() == ["thing.json"], "the old file stays (%s)" % [_names()])
	# A file where the folder should be.
	_files({"file": OLD})
	check(SavedFile.write(FOLDER + "/file/thing.json", NEW, SavedFile.json) != OK
			and _content("file") == OLD, "a folder that cannot be made is a failure")
	_clean_up()


## Another program that has a file open keeps it from being moved or deleted
## on Windows. On other systems this is no hindrance, and nothing to see.
func test_a_file_another_program_holds_is_not_lost() -> void:
	for held: String in ["thing.json", "thing.json" + SavedFile.DRAFT,
			"thing.json" + SavedFile.BACKUP]:
		_files({"thing.json": OLD, held: OLD})
		var other := FileAccess.open(FOLDER.path_join(held), FileAccess.READ)
		var error := SavedFile.write(PATH, NEW, SavedFile.json)
		check(_value() == ("new" if error == OK else "old"),
				"%s is held: what is read is what was said (%s)" % [held, error])
		check(error == OK, "%s is held: the file is written all the same (%s)" % [held, error])
		other.close()
		check(SavedFile.write(PATH, OLD, SavedFile.json) == OK and _names() == ["thing.json"],
				"%s is free again: nothing is left behind (%s)" % [held, _names()])
	_files({"thing.json": OLD})
	var reader := FileAccess.open(PATH, FileAccess.READ)
	check((SavedFile.delete(PATH) == OK) == not SavedFile.exists(PATH),
			"deleting says whether it worked")
	reader.close()
	_clean_up()


func test_only_text_is_read_as_json() -> void:
	for text: String in ["", " ", "[]", "7", "null", "{", "{\"a\": }", "nonsense"]:
		check(SavedFile.json(text.to_utf8_buffer()) == null, "'%s' is no object" % text)
	check(SavedFile.json("{\"a\": \"Gökçe 名\"}".to_utf8_buffer()) == {"a": "Gökçe 名"},
			"letters of all kinds are read")
	for bytes: Array in [[0], [0x80], [0xc3], [0xc3, 0x28], [0xe2, 0x82], [0xed, 0xa0, 0x80],
			[0xf0, 0x80, 0x80, 0x80], [0xf5, 0x80, 0x80, 0x80], [0xff, 0xfe]]:
		check(not SavedFile.is_text(PackedByteArray(bytes)), "%s is no text" % [bytes])


## Copies that people make themselves are no business of the game.
func test_copies_a_person_made_are_left_alone() -> void:
	var copies := ["thing copy.json", "thing.json.bak", "thing.json.old", "thing.json.tmp"]
	var contents := {"thing.json": OLD}
	for copy: String in copies:
		contents[copy] = OLD
	_files(contents)
	SavedFile.write(PATH, NEW, SavedFile.json)
	check(copies.all(func(copy: String) -> bool: return _content(copy) == OLD),
			"writing leaves them as they are (%s)" % [_names()])
	SavedFile.delete(PATH)
	check(copies.all(func(copy: String) -> bool: return _content(copy) == OLD),
			"and so does deleting (%s)" % [_names()])
	_clean_up()
