# SPDX-License-Identifier: GPL-2.0-or-later
class_name SavedFolder
extends RefCounted
## The folder in which one kind of thing people make is kept, teams or
## grounds, with a file for each.
##
## A file may have any name: somebody may have been given it by a friend. What
## was read from a file is saved to that file and deleted with it, and one
## that cannot be used is left alone and listed in `refused`.
##
## Each thing has an id of its own, and its file says which. If two files say
## the same, both are read: the one that is named after the id keeps it, and
## the other one is given that id with a number after it.

## Names that Windows keeps for devices. No file can have one of them there,
## whatever comes after a dot.
const RESERVED: Array[String] = ["con", "prn", "aux", "nul",
	"com1", "com2", "com3", "com4", "com5", "com6", "com7", "com8", "com9",
	"lpt1", "lpt2", "lpt3", "lpt4", "lpt5", "lpt6", "lpt7", "lpt8", "lpt9"]
## The most characters of an id that go into the name of its file.
const FILE_NAME_LENGTH := 48
const UNREADABLE := "The file cannot be read."

## Where the files are. Whoever changes it reads the new folder next.
var path := "":
	set(value):
		path = value
		_files.clear()
## What is kept here, in one word: "team". The name of a file begins with it
## where the id alone would not do.
var kind := ""
## The files that were passed over the last time the folder was read: for
## each its name ("file") and a sentence that says why ("reason").
var refused: Array[Dictionary] = []

## The name of the file of everything that is kept here, by id.
var _files := {}


func _init(of_kind: String, where: String) -> void:
	kind = of_kind
	path = where


## Reads all files of the folder. `reader` is given what a file says, as a
## dictionary, and returns what it makes of it, something with an `id`, or
## the reason why it cannot be used. `is_taken` says whether an id belongs to
## something that does not come from the folder; it is not given to a second
## file with the same id.
func read_all(reader: Callable, is_taken: Callable) -> Array[RefCounted]:
	refused.clear()
	_files.clear()
	var found := {}
	for file in SavedFile.names_in(path):
		var values: Variant = SavedFile.read(path.path_join(file), SavedFile.json)
		var made: Variant = reader.call(values) if values != null else UNREADABLE
		if made is String:
			refused.append({"file": file, "reason": made})
			continue
		found[file] = made
		if not _files.has(made.id) or file == _usual_name(made.id):
			_files[made.id] = file
	var result: Array[RefCounted] = []
	var again := PackedStringArray()
	for file: String in found:
		if _files[found[file].id] == file:
			result.append(found[file])
		else:
			again.append(file)
	for file in again:
		var made: Variant = found[file]
		var id: String = made.id
		var count := 2
		while _files.has("%s-%d" % [id, count]) or is_taken.call("%s-%d" % [id, count]):
			count += 1
		made.id = "%s-%d" % [id, count]
		_files[made.id] = file
		result.append(made)
	return result


## Saves what has this id: to the file it was read from, or to a new one.
func save(id: String, values: Dictionary) -> Error:
	var file: String = _files.get(id, "")
	if file == "":
		file = _free_name(id)
	var error := SavedFile.write(path.path_join(file), JSON.stringify(values, "\t"),
			SavedFile.json)
	if error == OK:
		_files[id] = file
	return error


## Deletes the file of what has this id, if there is one, and no other.
func delete(id: String) -> Error:
	if not _files.has(id):
		return OK
	var error := SavedFile.delete(path.path_join(_files[id]))
	if error == OK:
		_files.erase(id)
	return error


## What the file for an id is called unless there is something against it.
func _usual_name(id: String) -> String:
	return _base_name(id) + ".json"


## The same, or with a number after it if a file of that name is there.
func _free_name(id: String) -> String:
	var file := _usual_name(id)
	var count := 2
	while SavedFile.exists(path.path_join(file)):
		file = "%s-%d.json" % [_base_name(id), count]
		count += 1
	return file


func _base_name(id: String) -> String:
	var base := TeamDatabase.make_id(id).left(FILE_NAME_LENGTH).trim_suffix("-")
	if base == "" or RESERVED.has(base):
		base = ("%s-%s" % [kind, base]).trim_suffix("-")
	return base
