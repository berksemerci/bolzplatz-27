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
## null, and nothing is logged. A file that cannot be read is not lost when a
## season is saved in its place: it is kept under another name, see
## `kept_as`. How a file is written, and what is read if that was cut short,
## is in SavedFile.

## A file of version 1 holds a season of two divisions.
const SAVE_VERSION := 2
const NOT_SAVED := "The season could not be saved."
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
## The name under which the file that is there will be kept when a season is
## saved in its place, because it cannot be read; "" if there is no such file.
## Set by load_season().
var kept_as := ""
## True if that is because an earlier version of the game wrote it.
var outdated := false

## The teams for a file that does not hold them itself.
var _database: TeamDatabase


func _init(file_path := "") -> void:
	path = file_path if file_path != "" else default_path


## True if there is a file. It may still turn out to hold no season.
func has_file() -> bool:
	return SavedFile.exists(path)


## The season that was saved, or null if there is none that can be read. The
## database is asked for the teams of a file that does not hold them itself.
func load_season(database: TeamDatabase) -> Season:
	_database = database
	kept_as = ""
	outdated = false
	var found: Variant = SavedFile.read(path, _season_in)
	if found == null:
		if FileAccess.file_exists(path):
			kept_as = SavedFile.aside(path).get_file()
			outdated = is_outdated(SavedFile.read(path, SavedFile.json))
		return null
	var values: Dictionary = found["values"]
	half_seconds = clampf(SavedValues.number(values, "half_seconds", HALF_SECONDS),
			SHORTEST_HALF, LONGEST_HALF)
	level = clampi(roundi(SavedValues.number(values, "level", LEVEL)), 0, HIGHEST_LEVEL)
	return found["season"]


## Writes the season in place of the one that is there. Returns OK or what
## went wrong; then the old one is still there.
func save(season: Season) -> Error:
	if season == null:
		return ERR_INVALID_PARAMETER
	var text := JSON.stringify({"version": SAVE_VERSION, "half_seconds": half_seconds,
			"level": level, "teams": _teams_of(season), "season": season.to_dict()})
	var error := SavedFile.write(path, text, _season_in)
	if error == OK:
		kept_as = ""
		outdated = false
	return error


## Forgets the saved season.
func delete() -> void:
	SavedFile.delete(path)


## True if what a file holds was saved by a version of the game in which a
## season had only two divisions.
static func is_outdated(values: Variant) -> bool:
	if not values is Dictionary or not (values as Dictionary).has("season"):
		return false
	var leagues: Variant = SavedValues.object(values, "season").get("divisions")
	return leagues is Array and SavedValues.whole(values, "version", 1) < SAVE_VERSION \
			and (leagues as Array).size() < Season.DIVISION_NAMES.size()


## The teams of all divisions, as they are written to the file.
static func _teams_of(season: Season) -> Array[Dictionary]:
	var saved: Array[Dictionary] = []
	for league in season.divisions:
		for team in league.teams:
			saved.append({"team": team.to_dict(), "built_in": team.built_in})
	return saved


## The season that the bytes of a file hold, under "season", and everything
## else the file says under "values"; or null if they hold none.
func _season_in(bytes: PackedByteArray) -> Variant:
	var read: Variant = SavedFile.json(bytes)
	if read == null or SavedValues.whole(read, "version", SAVE_VERSION) != SAVE_VERSION:
		return null
	var saved := SavedValues.object(read, "season")
	if not is_sound(saved):
		return null
	var kept := _teams_in(read)
	if kept == null:
		kept = _database if _database != null else TeamDatabase.new()
	var season := Season.from_dict(saved, kept)
	return {"season": season, "values": read} if season != null else null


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


## True if what was read is put together the way a saved season is, as far
## down as reading it takes for granted: lists where lists are expected and
## numbers where numbers are. Whether it makes sense as a season is for the
## season to say.
static func is_sound(saved: Dictionary) -> bool:
	var leagues: Variant = saved.get("divisions")
	if not leagues is Array or not saved.get("cup") is Dictionary \
			or not _is_number_or_missing(saved, "number"):
		return false
	for key: String in ["rng_seed", "rng_state"]:
		if saved.has(key) and not saved[key] is String:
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
	var value: Variant = values.get(key, 0)
	return value is int or value is float or value is bool
