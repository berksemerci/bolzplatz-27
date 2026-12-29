# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerStore
extends RefCounted
## The careers somebody has saved: one file per career in the user data of
## the game, found by the name of the career. A file that cannot be read as
## a career, because it was cut off or is something else, is passed over as
## if it were not there. How a file is written, and what is read if that was
## cut short, is in SavedFile.
##
## If two files hold a career of the same name, a copy somebody made for
## example, the one with the shorter file name goes by that name and the other
## one by the name with a number after it.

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
## How many of those were saved by an earlier version of the game, in which a
## season had two divisions.
var outdated := 0

## The file of each career by the name it goes by, as they were when the
## folder was read last.
var _files := {}
## The names of the files there were then, and every name one of them has for
## a career, readable or not.
var _seen := PackedStringArray()
var _taken := {}


## The careers that are saved, the one saved last first: for each "name",
## "team" (the name of the person's team, "" if it has none), "season" (its
## number), "stage" (a Career.Stage), "file" and "saved" (when the file was
## written, in seconds as Time counts them).
func list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var careers := _read_all()
	for career_name: String in careers:
		var career: Career = careers[career_name]
		var own := career.own_team()
		var file: String = _files[career_name]
		result.append({"name": career_name, "team": own.name if own != null else "",
				"season": career.season.number, "stage": int(career.stage), "file": file,
				"saved": SavedFile.modified(folder.path_join(file))})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["saved"] > b["saved"] or (a["saved"] == b["saved"] and a["name"] < b["name"]))
	return result


## True if a career of this name is saved and can be read.
func has(career_name: String) -> bool:
	return load_career(career_name) != null


## The saved career of this name, or null if there is none that can be read.
func load_career(career_name: String) -> Career:
	var file := _file_of(career_name)
	var career := _read(file) if file != "" else null
	if career != null:
		career.name = career_name
	return career


## Saves a career under its name, in place of the one saved under that name
## before. A file that cannot be read is never written over. Returns what
## went wrong, or "" if it was saved.
func save_career(career: Career) -> String:
	if career == null or career.name.strip_edges() == "":
		return "The career needs a name."
	var file := _file_of(career.name)
	if file == "":
		file = _free_file(career.name)
	if SavedFile.write(folder.path_join(file), _plain(JSON.stringify(career.to_dict(), "\t")),
			_career_in) != OK:
		return "The career could not be saved."
	_files[career.name] = file
	return ""


## Deletes the saved career of this name. Returns false if there was none
## that can be read, or its file cannot be deleted.
func delete_career(career_name: String) -> bool:
	var file := _file_of(career_name)
	if file == "" or SavedFile.delete(folder.path_join(file)) != OK:
		return false
	_files.erase(career_name)
	return true


## A name for a new career that no file of the folder has, readable as a
## career or not: the one wished for, or that with a number after it.
func free_name(wish: String) -> String:
	var base := wish.strip_edges() if wish.strip_edges() != "" else "Career"
	if SavedFile.names_in(folder) != _seen:
		_read_all()
	var result := base
	var count := 2
	while _taken.has(result) or _files.has(result):
		result = "%s %d" % [base, count]
		count += 1
	return result


## Reads all careers of the folder. Returns them by the names they go by, and
## notes in which file each of them is and how many files hold none.
func _read_all() -> Dictionary:
	passed_over = 0
	outdated = 0
	_files.clear()
	_taken.clear()
	_seen = SavedFile.names_in(folder)
	var files := Array(_seen)
	files.sort_custom(func(a: String, b: String) -> bool:
		return a.length() < b.length() or (a.length() == b.length() and a < b))
	var careers := {}
	var again := {}
	for file: String in files:
		var career := _read(file)
		if career == null:
			passed_over += 1
			var values: Variant = SavedFile.read(folder.path_join(file), SavedFile.json)
			if values != null:
				_taken[SavedValues.text(values, "name")] = true
				if SeasonStore.is_outdated(values):
					outdated += 1
		elif careers.has(career.name):
			again[file] = career
		else:
			careers[career.name] = career
			_files[career.name] = file
	for file: String in again:
		var base: String = again[file].name
		var count := 2
		while careers.has("%s %d" % [base, count]):
			count += 1
		careers["%s %d" % [base, count]] = again[file]
		_files["%s %d" % [base, count]] = file
	return careers


## The file that holds the career of this name, or "" if no file holds one
## that can be read. The folder is only read for it if the file is not where
## it was the last time.
func _file_of(career_name: String) -> String:
	if not _files.has(career_name) \
			or not SavedFile.exists(folder.path_join(_files[career_name])):
		_read_all()
	return _files.get(career_name, "")


## A file name made from the name of a career that no file of the folder
## has. It begins with a word of its own, because some names, "con" for one,
## cannot be the names of files everywhere.
func _free_file(career_name: String) -> String:
	var base := "career-" + TeamDatabase.make_id(career_name).left(FILE_NAME_LENGTH)
	base = base.trim_suffix("-")
	var file := base + ".json"
	var count := 2
	while SavedFile.exists(folder.path_join(file)):
		file = "%s-%d.json" % [base, count]
		count += 1
	return file


## The career a file holds, or null.
func _read(file: String) -> Career:
	return SavedFile.read(folder.path_join(file), _career_in)


## The career that the bytes of a file hold, or null.
static func _career_in(bytes: PackedByteArray) -> Variant:
	var values: Variant = SavedFile.json(bytes)
	return Career.from_dict(values) if values != null else null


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
