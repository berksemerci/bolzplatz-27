# SPDX-License-Identifier: GPL-2.0-or-later
class_name SavedFile
extends RefCounted
## Writes and reads the files in which the game keeps what people have saved,
## in such a way that there is a good copy of it at every moment.
##
## A file is first written as a draft beside the old one ("season.json.new").
## Only when the draft is there whole does the old file step aside
## ("season.json.replaced"), the draft takes its place, and the old one goes.
## Moving the draft over the old file in one step would not do: on Windows
## the engine deletes the old file first, and if another program (a virus
## scanner, a backup) has the draft open just then, both are lost. A program
## like that mostly lets go again after a moment, so what fails is tried a
## few times more.
##
## If the game ends in the middle of all this, the draft or the old file is
## still there, and reading finds it. A file that is there but cannot be read
## is never written over: it is kept under another name (see `aside`).
##
## Whether a file is whole is for its reader to say, a function that takes the
## bytes of a file and returns what they hold, or null if it can make nothing
## of them. `json` is one.

const DRAFT := ".new"
## Not ".bak" or ".old": people make copies with such names themselves, and
## this one is deleted.
const BACKUP := ".replaced"
const DAMAGED := ".damaged"
## A file larger than this is none of the game's.
const MAX_BYTES := 32 * 1024 * 1024
## How long to wait before each further try, in milliseconds.
const WAITS: Array[int] = [10, 20, 40, 80, 150]


## What the file holds as its reader sees it, or null if nothing that can be
## read is there: the file itself, or else the draft or the old copy that a
## write left behind when it was cut short.
static func read(path: String, reader: Callable) -> Variant:
	for copy in _copies(path):
		var found: Variant = _read_copy(copy, reader)
		if found != null:
			return found
	return null


## Writes a file in place of the one that is there. Returns OK, or what went
## wrong; then what was there before can still be read.
static func write(path: String, text: String, reader: Callable) -> Error:
	var folder := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(folder) \
			and DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ERR_CANT_CREATE
	var error := _tidy(path, reader)
	if error != OK:
		return error
	var bytes := text.to_utf8_buffer()
	var draft := path + DRAFT
	var backup := path + BACKUP
	error = _put(draft, bytes)
	if error != OK:
		_delete(draft)
		return error
	var is_new := not FileAccess.file_exists(path)
	var stepped_aside := not is_new and _move(path, backup)
	# Another program may hold the draft, which can then not be moved, or the
	# old file, which can be written all the same. With a whole draft beside
	# it, the file may be written in place.
	if _move(draft, path) or _put(path, bytes) == OK:
		_delete(draft)
		_delete(backup)
		return OK
	if is_new or stepped_aside:
		_delete(path)
	if stepped_aside:
		_move(backup, path)
	# If the old file could neither step aside nor be written whole, the draft
	# is the only good copy.
	if is_new or stepped_aside or _read_copy(path, reader) != null:
		_delete(draft)
	return ERR_FILE_CANT_WRITE


## True if the file is there, or what a write that was cut short left of it.
static func exists(path: String) -> bool:
	return _copies(path).any(func(copy: String) -> bool: return FileAccess.file_exists(copy))


## Deletes the file and whatever a write left beside it. Returns OK if
## nothing of it is there any more.
static func delete(path: String) -> Error:
	# The file goes last: a copy that stayed behind would be read in its place.
	for copy: String in [path + DRAFT, path + BACKUP, path]:
		if not _delete(copy):
			return ERR_FILE_NO_PERMISSION
	return OK


## When the file was written, in seconds as Time counts them, or 0.
static func modified(path: String) -> int:
	for copy in _copies(path):
		if FileAccess.file_exists(copy):
			return FileAccess.get_modified_time(copy)
	return 0


## The names of the files with this ending in a folder, in the order of the
## alphabet. One of which there is only a draft or an old copy is among them
## under its own name.
static func names_in(folder: String, ending := "json") -> PackedStringArray:
	var names := PackedStringArray()
	if not DirAccess.dir_exists_absolute(folder):
		return names
	for file in DirAccess.get_files_at(folder):
		var name := file.trim_suffix(DRAFT).trim_suffix(BACKUP)
		if name.get_extension().to_lower() == ending and not names.has(name):
			names.append(name)
	names.sort()
	return names


## Where a file that cannot be read is kept before another one is written in
## its place: "season.damaged.json", or with a number if that is taken.
static func aside(path: String) -> String:
	var base := path.get_basename() + DAMAGED
	var wanted := "%s.%s" % [base, path.get_extension()]
	var count := 2
	while FileAccess.file_exists(wanted) or DirAccess.dir_exists_absolute(wanted):
		wanted = "%s-%d.%s" % [base, count, path.get_extension()]
		count += 1
	return wanted


## A reader for files that hold one JSON object: returns it as a dictionary.
static func json(bytes: PackedByteArray) -> Variant:
	if bytes.is_empty() or not is_text(bytes):
		return null
	var parser := JSON.new()
	if parser.parse(bytes.get_string_from_utf8()) != OK or not parser.data is Dictionary:
		return null
	return parser.data


## True if the bytes are text in UTF-8. The engine reports every byte that
## is not as an error, so a damaged file is turned away before it gets to
## see it.
static func is_text(bytes: PackedByteArray) -> bool:
	var count := bytes.size()
	var i := 0
	while i < count:
		var lead := bytes[i]
		var following := 0
		var lowest := 0x80
		var highest := 0xbf
		if lead == 0:
			return false
		elif lead < 0x80:
			i += 1
			continue
		elif lead >= 0xc2 and lead < 0xe0:
			following = 1
		elif lead >= 0xe0 and lead < 0xf0:
			following = 2
			if lead == 0xe0:
				lowest = 0xa0
			elif lead == 0xed:
				highest = 0x9f
		elif lead >= 0xf0 and lead < 0xf5:
			following = 3
			if lead == 0xf0:
				lowest = 0x90
			elif lead == 0xf4:
				highest = 0x8f
		else:
			return false
		for k in following:
			i += 1
			if i >= count or bytes[i] < lowest or bytes[i] > highest:
				return false
			lowest = 0x80
			highest = 0xbf
		i += 1
	return true


## The file and what a write can leave beside it, the one to trust first at
## the front: a draft that is whole is newer than the copy of the old file.
static func _copies(path: String) -> Array[String]:
	return [path, path + DRAFT, path + BACKUP]


## Makes the file the one good copy before a draft is written over what is
## left of an earlier write: a file that cannot be read steps aside for good,
## and a draft or an old copy that can be read takes its place.
static func _tidy(path: String, reader: Callable) -> Error:
	if FileAccess.file_exists(path):
		var bytes: Variant = _bytes_of(path)
		if bytes == null:
			return ERR_FILE_CANT_OPEN
		if reader.call(bytes) != null:
			return OK
		if not _move(path, aside(path)):
			return ERR_FILE_CANT_WRITE
	for copy: String in [path + DRAFT, path + BACKUP]:
		if _read_copy(copy, reader) != null:
			if not _move(copy, path):
				return _put(path, _bytes_of(copy))
			return OK
	return OK


static func _read_copy(path: String, reader: Callable) -> Variant:
	var bytes: Variant = _bytes_of(path)
	return reader.call(bytes) if bytes != null else null


## The bytes of a file, or null if it is not there or cannot be opened. One
## that is too large counts as empty.
static func _bytes_of(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var opened: Array[FileAccess] = [null]
	if not _insist(func() -> bool:
			opened[0] = FileAccess.open(path, FileAccess.READ)
			return opened[0] != null):
		return null
	var length := opened[0].get_length()
	return opened[0].get_buffer(length) if length <= MAX_BYTES else PackedByteArray()


## Writes the bytes and looks whether they have arrived.
static func _put(path: String, bytes: PackedByteArray) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := file.store_buffer(bytes)
	file.close()
	return OK if stored and _bytes_of(path) == bytes else ERR_FILE_CANT_WRITE


## Moves a file to a place where none is, or none that is still needed.
static func _move(from: String, to: String) -> bool:
	return _insist(func() -> bool: return DirAccess.rename_absolute(from, to) == OK)


## Deletes a file. Returns true if it is not there afterwards.
static func _delete(path: String) -> bool:
	return _insist(func() -> bool:
			return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) == OK)


## Tries something until it works, for as long as is worth waiting.
static func _insist(action: Callable) -> bool:
	if action.call():
		return true
	for wait in WAITS:
		OS.delay_msec(wait)
		if action.call():
			return true
	return false
