# SPDX-License-Identifier: GPL-2.0-or-later
class_name SeasonStore
extends RefCounted
## Keeps a season in a file between two runs of the game: the season itself,
## the teams that play it, and what the person chose for it at the start.
##
## The teams are kept as they were when the season began. Changing or
## deleting a team of one's own does nothing to a season that is under way.
##
## One store is one file, so keeping more than one season is a matter of
## having more than one store, each with a path of its own. A file that is
## missing, damaged or from something else is no season: reading it gives
## null, and nothing is logged.

const SAVE_VERSION := 1
const HALF_SECONDS := 150.0
## How well the computer plays unless it is told otherwise, and the best it
## can play: the levels of MatchSetup.
const LEVEL := 2
const HIGHEST_LEVEL := 4
## A half is never shorter or longer than this, whatever the file says.
const SHORTEST_HALF := 10.0
const LONGEST_HALF := 1800.0

## Where a store keeps its season unless it is told otherwise.
static var default_path := "user://season.json"

## Where the season is kept.
var path := ""
## Real seconds of play per half in the matches of the season. Read with the
## season and written with it.
var half_seconds := HALF_SECONDS
## How well the computer plays against the person, from 0 to HIGHEST_LEVEL.
## Read with the season and written with it.
var level := LEVEL


func _init(file_path := "") -> void:
	path = file_path if file_path != "" else default_path


## True if there is a file. It may still turn out to hold no season.
func has_file() -> bool:
	return FileAccess.file_exists(path)


## The season that was saved, or null if there is none that can be read. The
## database is asked for the teams of a file that does not hold them itself.
func load_season(database: TeamDatabase) -> Season:
	var values := _read()
	var saved: Variant = values.get("season")
	if not saved is Dictionary or not _is_sound(saved):
		return null
	var kept := _teams_in(values)
	var season := Season.from_dict(saved, kept if kept != null else database)
	if season == null:
		return null
	var seconds: Variant = values.get("half_seconds")
	half_seconds = HALF_SECONDS
	if (seconds is float or seconds is int) and not is_nan(float(seconds)):
		half_seconds = clampf(float(seconds), SHORTEST_HALF, LONGEST_HALF)
	var saved_level: Variant = values.get("level")
	level = LEVEL
	if (saved_level is float or saved_level is int) and not is_nan(float(saved_level)):
		level = clampi(roundi(float(saved_level)), 0, HIGHEST_LEVEL)
	return season


## Writes the season. The old file stays as it is until the new one has been
## written whole, so a run that ends in the middle of it loses nothing.
## Returns OK or what went wrong.
func save(season: Season) -> Error:
	if season == null:
		return ERR_INVALID_PARAMETER
	var folder := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(folder) \
			and DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ERR_CANT_CREATE
	var draft := path + ".new"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": SAVE_VERSION, "half_seconds": half_seconds,
			"level": level, "teams": _teams_of(season), "season": season.to_dict()}))
	file.close()
	return DirAccess.rename_absolute(draft, path)


## Forgets the saved season.
func delete() -> void:
	for file: String in [path, path + ".new"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## The teams of both divisions, as they are written to the file.
static func _teams_of(season: Season) -> Array[Dictionary]:
	var saved: Array[Dictionary] = []
	for league in season.divisions:
		for team in league.teams:
			saved.append({"team": team.to_dict(), "built_in": team.built_in})
	return saved


## A database of the teams the file holds, or null if it holds none or one of
## them cannot play.
static func _teams_in(values: Dictionary) -> TeamDatabase:
	var saved := SavedValues.objects(values, "teams")
	if saved.is_empty():
		return null
	var database := TeamDatabase.new()
	database.teams = []
	for entry in saved:
		var team := TeamData.from_dict(SavedValues.object(entry, "team"))
		team.built_in = SavedValues.flag(entry, "built_in", true)
		if team.problem() != "":
			return null
		database.teams.append(team)
	return database


## What the file holds, or an empty dictionary if it is not there or is not
## what a store writes.
func _read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty() or not _is_text(bytes):
		return {}
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {}
	return json.data


## True if what was read is put together the way a saved season is, as far
## down as reading it takes for granted: lists where lists are expected and
## numbers where numbers are. Whether it makes sense as a season is for the
## season to say.
static func _is_sound(saved: Dictionary) -> bool:
	var leagues: Variant = saved.get("divisions")
	if not leagues is Array or not saved.get("cup") is Dictionary \
			or not _is_number_or_missing(saved, "number"):
		return false
	var competitions: Array = (leagues as Array).duplicate()
	competitions.append(saved["cup"])
	for competition: Variant in competitions:
		if not competition is Dictionary:
			return false
		var rounds: Variant = competition.get("rounds", [])
		if not rounds is Array:
			return false
		for round_fixtures: Variant in rounds:
			if not round_fixtures is Array:
				return false
			for fixture: Variant in round_fixtures:
				if not fixture is Dictionary:
					return false
				var result: Variant = fixture.get("result")
				if result is Dictionary and not _is_result(result):
					return false
	var history: Variant = saved.get("history", [])
	if history is Array:
		for entry: Variant in history:
			if entry is Dictionary:
				for key: String in ["season", "own_division", "own_position"]:
					if not _is_number_or_missing(entry, key):
						return false
	return true


## True if a saved result has two of everything it counts per team.
static func _is_result(result: Dictionary) -> bool:
	for key: String in ["team_ids", "team_names"]:
		if result.has(key) and not _is_pair(result[key], false):
			return false
	for key: String in ["score", "shots", "passes", "fouls", "yellow_cards", "red_cards",
			"possession"]:
		if result.has(key) and not _is_pair(result[key], true):
			return false
	var penalties: Variant = result.get("shootout", [])
	if not penalties is Array:
		return false
	for scored: Variant in penalties:
		if not (scored is int or scored is float):
			return false
	if not _is_number_or_missing(result, "extra_time"):
		return false
	var goals: Variant = result.get("goals", [])
	if not goals is Array:
		return false
	for goal: Variant in goals:
		if not goal is Dictionary or not _is_number_or_missing(goal, "minute") \
				or not _is_number_or_missing(goal, "team") \
				or not _is_number_or_missing(goal, "own_goal"):
			return false
	return true


## True for a list of two numbers, or of two texts.
static func _is_pair(value: Variant, of_numbers: bool) -> bool:
	if not value is Array or (value as Array).size() != 2:
		return false
	for part: Variant in value:
		if of_numbers and not (part is int or part is float):
			return false
		if not of_numbers and not part is String:
			return false
	return true


## True if a value is a number or true or false, or is not there at all.
static func _is_number_or_missing(values: Dictionary, key: String) -> bool:
	var value: Variant = values.get(key)
	return value == null or value is int or value is float or value is bool


## True if the bytes are text in UTF-8. The engine reports every byte that
## is not as an error, so a damaged file is turned away before it gets to
## see it.
static func _is_text(bytes: PackedByteArray) -> bool:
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
			pass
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
