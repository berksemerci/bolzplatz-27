# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerStore
extends RefCounted
## The careers somebody has saved: one file per career in the user data of
## the game, found by the name of the career. A file that cannot be read as
## a career, because it was cut off or is something else, is passed over as
## if it were not there.

## A file larger than this is not a career.
const MAX_FILE_BYTES := 32 * 1024 * 1024
## The most characters of the name of a career that go into the name of its
## file.
const FILE_NAME_LENGTH := 48

## Where a store keeps the careers unless it is told otherwise.
static var default_folder := "user://careers"

## Where the careers are kept.
var folder := default_folder
## How many files list() passed over the last time because no career could be
## read from them.
var passed_over := 0


## The careers that are saved, the one saved last first: for each "name",
## "team" (the name of the person's team, "" if it has none), "season" (its
## number), "stage" (a Career.Stage), "file" and "saved" (when the file was
## written, in seconds as Time counts them).
func list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	passed_over = 0
	for file in _files():
		var career := _read(file)
		if career == null:
			passed_over += 1
			continue
		var own := career.own_team()
		result.append({"name": career.name, "team": own.name if own != null else "",
				"season": career.season.number, "stage": int(career.stage), "file": file,
				"saved": FileAccess.get_modified_time(folder.path_join(file))})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["saved"] > b["saved"] or (a["saved"] == b["saved"] and a["name"] < b["name"]))
	return result


## True if a career of this name is saved and can be read.
func has(career_name: String) -> bool:
	return _file_of(career_name) != ""


## The saved career of this name, or null if there is none that can be read.
func load_career(career_name: String) -> Career:
	var file := _file_of(career_name)
	return _read(file) if file != "" else null


## Saves a career under its name, in place of the one saved under that name
## before. A file that cannot be read is never written over. Returns what
## went wrong, or "" if it was saved.
func save_career(career: Career) -> String:
	if career == null or career.name.strip_edges() == "":
		return "The career needs a name."
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return "The folder for careers could not be made."
	var file := _file_of(career.name)
	if file == "":
		file = _free_file(career.name)
	# Written next to the old file first, so that a save that is cut short
	# does not cost the career that was there.
	var path := folder.path_join(file)
	var written := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if written == null:
		return "The career could not be saved."
	written.store_string(_plain(JSON.stringify(career.to_dict(), "\t")))
	written.close()
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		DirAccess.remove_absolute(path + ".tmp")
		return "The career could not be saved."
	return ""


## Removes the saved career of this name. Returns false if there was none
## that can be read.
func delete_career(career_name: String) -> bool:
	var file := _file_of(career_name)
	return file != "" and DirAccess.remove_absolute(folder.path_join(file)) == OK


## A name for a new career that no file of the folder has, readable as a
## career or not: the one wished for, or that with a number after it.
func free_name(wish: String) -> String:
	var base := wish.strip_edges() if wish.strip_edges() != "" else "Career"
	var taken := {}
	for file in _files():
		var values := _values(file)
		taken[SavedValues.text(values, "name")] = true
	var result := base
	var count := 2
	while taken.has(result):
		result = "%s %d" % [base, count]
		count += 1
	return result


## The files of the folder that may hold careers, in the order of their
## names.
func _files() -> PackedStringArray:
	var result := PackedStringArray()
	if not DirAccess.dir_exists_absolute(folder):
		return result
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			result.append(file)
	result.sort()
	return result


## The file that holds the career of this name, or "" if no file holds one
## that can be read.
func _file_of(career_name: String) -> String:
	for file in _files():
		var values := _values(file)
		if not values.is_empty() and SavedValues.text(values, "name") == career_name \
				and Career.from_dict(values) != null:
			return file
	return ""


## A file name made from the name of a career that no file of the folder
## has. It begins with a word of its own, because some names, "con" for one,
## cannot be the names of files everywhere.
func _free_file(career_name: String) -> String:
	var base := "career-" + TeamDatabase.make_id(career_name).left(FILE_NAME_LENGTH)
	base = base.trim_suffix("-")
	var file := base + ".json"
	var count := 2
	while FileAccess.file_exists(folder.path_join(file)):
		file = "%s-%d.json" % [base, count]
		count += 1
	return file


## What a file holds, or an empty dictionary if that is not the values of a
## saved game.
func _values(file: String) -> Dictionary:
	var path := folder.path_join(file)
	if not FileAccess.file_exists(path):
		return {}
	var opened := FileAccess.open(path, FileAccess.READ)
	if opened == null or opened.get_length() > MAX_FILE_BYTES:
		return {}
	var bytes := opened.get_buffer(opened.get_length())
	opened.close()
	# The file is written in plain ASCII. Anything else in it is damage, and
	# turning it into text would only log errors.
	for byte in bytes:
		if byte == 0 or byte > 127:
			return {}
	var json := JSON.new()
	if json.parse(bytes.get_string_from_ascii()) != OK or not json.data is Dictionary:
		return {}
	return json.data


## The career a file holds, or null.
func _read(file: String) -> Career:
	var values := _values(file)
	return Career.from_dict(values) if not values.is_empty() else null


## The text with every character that is not plain ASCII written the way
## JSON spells it out, so that the file holds nothing else.
static func _plain(text: String) -> String:
	var result := ""
	var start := 0
	for i in text.length():
		var code := text.unicode_at(i)
		if code < 127:
			continue
		result += text.substr(start, i - start)
		if code > 0xffff:
			code -= 0x10000
			result += "\\u%04x\\u%04x" % [0xd800 + (code >> 10), 0xdc00 + (code & 0x3ff)]
		else:
			result += "\\u%04x" % code
		start = i + 1
	return result + text.substr(start)
