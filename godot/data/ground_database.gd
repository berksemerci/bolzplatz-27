# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundDatabase
extends RefCounted
## All grounds there are to play at: the ones that come with the game and the
## ones people have built themselves.
##
## The game comes with a home ground for each of its thirty-two teams and with
## two that belong to nobody. They are invented, as the teams and their town
## are, and are made here from a short table, so they are the same on every
## machine and in every saved game.

## The ground a match is played at when nothing else can be found.
const DEFAULT_ID := "the-cage"
## The one a career starts on.
const LOT_ID := "the-empty-lot"

## The grounds of the game: for each its name and whatever is not as in a new
## GroundData, written as in a file. The first thirty-two are the homes of the
## teams in TeamDatabase.BUILT_IN, in that order and under the names given
## there; the id of a ground is made from its name.
##
## The teams of the two lower divisions play on empty lots that have been
## built up about as far as a career of some seasons gets (see HomeGround):
## those of the lowest have timber or bins for goals, bare earth and a bench or
## two, those above them asphalt or packed earth, steel goals and a small
## stand.
const BUILT_IN: Array[Dictionary] = [
	{"name": "Old Harbour", "setting": "harbour", "landmark": "crane", "houses": "brick",
			"surface": "court", "colour": "8b8f94", "second_colour": "2e6da4",
			"pattern": "areas", "wear": 0.6, "line_colour": "f5f5f2", "goal_colour": "f5f5f2",
			"fence_colour": "1f4f82", "wire_colour": "b8c4cc", "board_colour": "f5f5f2",
			"accent": "b5402d", "trees": 0.1, "cars": 0.2, "benches": 0.3, "details": 3},
	{"name": "Gasworks", "setting": "yard", "landmark": "gas-holder", "houses": "brick",
			"surface": "asphalt", "colour": "3b3e45", "second_colour": "5a5e66",
			"pattern": "plain", "wear": 0.6, "line_colour": "f2b705", "goal_colour": "f5f5f2",
			"fence_colour": "1e2024", "wire_colour": "8b8f94", "board_colour": "f2b705",
			"accent": "2e6b4f", "trees": 0.15, "cars": 0.3, "benches": 0.2,
			"time_of_day": "evening", "details": 11},
	{"name": "Highrise Quarter", "setting": "rooftop", "landmark": "water-tower",
			"houses": "concrete", "surface": "court", "colour": "3a9a6a",
			"second_colour": "2e6b4f", "pattern": "areas", "wear": 0.3,
			"line_colour": "f5f5f2", "fence_colour": "5a5e66", "wire_colour": "b8c4cc",
			"board_colour": "8b8f94", "accent": "6a4c93", "trees": 0.0, "benches": 0.4,
			"time_of_day": "evening", "details": 5},
	{"name": "Brickyard", "setting": "yard", "landmark": "chimneys", "houses": "brick",
			"surface": "meadow", "colour": "6f9a48", "second_colour": "8aa856",
			"pattern": "plain", "wear": 0.95, "line_colour": "f4f1e8",
			"fence_colour": "8f4a36", "wire_colour": "8b8f94", "board_colour": "9a7a52",
			"accent": "b5402d", "trees": 0.2, "cars": 0.3, "benches": 0.3, "masts": false,
			"details": 8},
	{"name": "Canalside", "setting": "canal", "houses": "warm", "surface": "ash",
			"colour": "a8553a", "second_colour": "8f4a36", "pattern": "plain", "wear": 0.5,
			"line_colour": "f4f1e8", "fence_colour": "2e6b4f", "wire_colour": "4c8c5a",
			"board_colour": "d4ccbd", "accent": "1f8a8c", "trees": 0.7, "cars": 0.3,
			"benches": 0.6, "details": 14},
	{"name": "Tram Depot", "setting": "depot", "houses": "brick", "surface": "court",
			"colour": "2e6da4", "second_colour": "1f4f82", "pattern": "areas", "wear": 0.45,
			"line_colour": "f5f5f2", "goal_colour": "e8632b", "fence_colour": "1e2024",
			"wire_colour": "8b8f94", "board_colour": "f5f5f2", "accent": "e8632b",
			"trees": 0.2, "cars": 0.3, "benches": 0.4, "time_of_day": "evening",
			"details": 21},
	{"name": "Parkside", "setting": "park", "surface": "ash", "colour": "c9a35a",
			"second_colour": "9a7a52", "pattern": "plain", "wear": 0.4,
			"line_colour": "f5f5f2", "fence_colour": "2e6b4f", "wire_colour": "4c8c5a",
			"board_colour": "9a7a52", "accent": "2f7a34", "trees": 1.0, "cars": 0.0,
			"benches": 0.9, "masts": false, "details": 31},
	{"name": "Station Road", "setting": "flats", "landmark": "water-tower",
			"houses": "concrete", "surface": "turf", "colour": "3f8f3a",
			"second_colour": "2f7a34", "pattern": "across", "stripe_width": 2.5, "wear": 0.6,
			"fence_colour": "1e2024", "wire_colour": "8b8f94", "board_colour": "d42a3c",
			"accent": "d42a3c", "trees": 0.3, "cars": 1.0, "benches": 0.4,
			"time_of_day": "night", "details": 40},
	{"name": "Old Market", "setting": "market", "landmark": "clock-tower", "houses": "warm",
			"surface": "court", "colour": "bdb9ac", "second_colour": "8b8f94",
			"pattern": "checks", "stripe_width": 4.0, "wear": 0.5, "line_colour": "8f4a36",
			"goal_colour": "f4f1e8", "fence_colour": "6b4420", "wire_colour": "b8c4cc",
			"board_colour": "8f4a36", "accent": "c9a35a", "trees": 0.3, "cars": 0.0,
			"benches": 0.7, "masts": false, "details": 52},
	{"name": "Northside", "setting": "park", "tree_kind": "firs", "houses": "white",
			"surface": "turf", "colour": "4c8c5a", "second_colour": "3f7a4c",
			"pattern": "checks", "stripe_width": 5.0, "wear": 0.3, "fence_colour": "1e2024",
			"wire_colour": "8b8f94", "board_colour": "5a5e66", "accent": "33404a",
			"trees": 0.9, "cars": 0.0, "benches": 0.3, "time_of_day": "night",
			"details": 63},
	{"name": "Mill Lane", "setting": "terraces", "landmark": "windmill", "houses": "white",
			"tree_kind": "blossom", "surface": "meadow", "colour": "7fb85a",
			"second_colour": "9bbf62", "pattern": "plain", "wear": 0.3,
			"fence_colour": "f5f5f2", "wire_colour": "b8c4cc", "board_colour": "7fb7e6",
			"accent": "7fb7e6", "trees": 0.6, "cars": 0.3, "benches": 0.5, "masts": false,
			"details": 70},
	{"name": "Kiosk Corner", "setting": "flats", "houses": "bright", "surface": "court",
			"colour": "1f8a8c", "second_colour": "3fa7c4", "pattern": "areas", "wear": 0.35,
			"line_colour": "ffd84a", "goal_colour": "ffd84a", "fence_colour": "1e2024",
			"wire_colour": "8b8f94", "board_colour": "e84a8a", "accent": "e84a8a",
			"trees": 0.5, "cars": 0.7, "benches": 1.0, "time_of_day": "evening",
			"details": 77},
	{"name": "Bakery Lane", "setting": "terraces", "houses": "warm", "tree_kind": "autumn",
			"surface": "turf", "colour": "5c9947", "second_colour": "4f8a40",
			"pattern": "along", "stripe_width": 2.0, "wear": 0.4, "line_colour": "f4f1e8",
			"fence_colour": "6b4420", "wire_colour": "b8c4cc", "board_colour": "d8c49a",
			"accent": "9a7a52", "trees": 0.7, "cars": 0.6, "benches": 0.5, "masts": false,
			"details": 84},
	{"name": "The Allotments", "setting": "gardens", "houses": "bright", "surface": "meadow",
			"colour": "9bbf62", "second_colour": "7fb85a", "pattern": "plain", "wear": 0.75,
			"fence_colour": "2e6b4f", "wire_colour": "4c8c5a", "board_colour": "9a7a52",
			"accent": "c96f3f", "trees": 0.8, "cars": 0.0, "benches": 0.6, "masts": false,
			"details": 91},
	{"name": "Schoolyard", "setting": "school", "houses": "white", "surface": "court",
			"colour": "b5402d", "second_colour": "3a9a6a", "pattern": "areas", "wear": 0.3,
			"fence_colour": "2e6da4", "wire_colour": "b8c4cc", "board_colour": "f2b705",
			"accent": "f2b705", "trees": 0.4, "cars": 0.2, "benches": 0.7, "masts": false,
			"details": 98},
	{"name": "The Underpass", "setting": "underpass", "houses": "concrete",
			"surface": "court", "colour": "6a4c93", "second_colour": "3b3e45",
			"pattern": "areas", "wear": 0.55, "line_colour": "c7f000",
			"goal_colour": "c7f000", "fence_colour": "3b3e45", "wire_colour": "8b8f94",
			"board_colour": "1e2024", "accent": "c7f000", "trees": 0.1, "cars": 0.8,
			"benches": 0.2, "time_of_day": "night", "details": 105},
	{"name": "Toll Gate", "setting": "lot", "houses": "warm", "landmark": "clock-tower",
			"surface": "asphalt", "colour": "3f4247", "second_colour": "5a5e66",
			"pattern": "plain", "wear": 0.3, "lines": "paint", "line_colour": "f5f5f2",
			"goals": "steel", "nets": "patched", "enclosure": "low-fence",
			"goal_colour": "f5f5f2", "fence_colour": "4a3a24", "wire_colour": "8b8f94",
			"board_colour": "9caf6a", "accent": "9caf6a", "tree_kind": "green", "trees": 0.8,
			"cars": 0.5, "benches": 0.6, "masts": false, "side_benches": 2, "stand_north": 1,
			"stand_east": 1, "kiosk": 2, "adverts": 3,
			"lights": 3, "scoreboard": 2, "details": 119},
	{"name": "Lantern Lane", "setting": "lot", "houses": "brick", "surface": "patched",
			"colour": "4a4c50", "second_colour": "33353a", "pattern": "plain", "wear": 0.6,
			"lines": "paint", "line_colour": "ffd84a", "goals": "steel", "nets": "full",
			"enclosure": "low-fence", "goal_colour": "ffd84a", "fence_colour": "1f3a5c",
			"wire_colour": "b8c4cc", "board_colour": "1d2a52", "accent": "ffd84a",
			"tree_kind": "autumn", "trees": 0.5, "cars": 0.8, "benches": 0.5, "masts": false,
			"side_benches": 1, "stand_north": 2, "kiosk": 2, "adverts": 2,
			"time_of_day": "night",
			"lights": 4, "scoreboard": 2, "details": 126},
	{"name": "Button Factory", "setting": "lot", "houses": "concrete", "landmark": "chimneys",
			"surface": "asphalt", "colour": "5f6269", "second_colour": "3b3e45",
			"pattern": "plain", "wear": 0.5, "lines": "paint", "line_colour": "f5f5f2",
			"goals": "rusty", "nets": "none", "enclosure": "high-fence",
			"goal_colour": "f5f5f2", "fence_colour": "4b2a5e", "wire_colour": "8b8f94",
			"board_colour": "c79be0", "accent": "8f6fc0", "tree_kind": "green", "trees": 0.2,
			"cars": 0.6, "benches": 0.2, "masts": false, "side_benches": 1, "stand_east": 1,
			"stand_west": 1, "kiosk": 1, "adverts": 4, "time_of_day": "evening",
			"lights": 2, "scoreboard": 1, "details": 133},
	{"name": "The Weighbridge", "setting": "lot", "houses": "white", "landmark": "crane",
			"surface": "patched", "colour": "6b6e74", "second_colour": "4a4c50",
			"pattern": "plain", "wear": 0.8, "lines": "chalk", "line_colour": "f4f1e8",
			"goals": "galvanised", "nets": "none", "enclosure": "low-fence",
			"goal_colour": "b8c4cc", "fence_colour": "33404a", "wire_colour": "8b8f94",
			"board_colour": "6f8ea3", "accent": "2e6da4", "tree_kind": "firs", "trees": 0.3,
			"cars": 1.0, "benches": 0.3, "masts": false, "side_benches": 2, "stand_north": 1,
			"kiosk": 1, "adverts": 2,
			"lights": 1, "scoreboard": 1, "details": 140},
	{"name": "Umbrella Works", "setting": "lot", "houses": "bright", "landmark": "water-tower",
			"surface": "packed", "colour": "a08663", "second_colour": "876d50",
			"pattern": "plain", "wear": 0.4, "lines": "paint", "line_colour": "f5f5f2",
			"goals": "steel", "nets": "patched", "enclosure": "low-fence",
			"goal_colour": "f5f5f2", "fence_colour": "2e6da4", "wire_colour": "b8c4cc",
			"board_colour": "f6e86b", "accent": "2e6da4", "tree_kind": "blossom", "trees": 0.6,
			"cars": 0.4, "benches": 0.8, "masts": false, "side_benches": 3, "stand_south": 1,
			"kiosk": 2, "adverts": 1,
			"lights": 3, "scoreboard": 1, "details": 147},
	{"name": "Pump House", "setting": "lot", "houses": "pastel", "landmark": "gas-holder",
			"surface": "asphalt", "colour": "28475c", "second_colour": "4a4c50",
			"pattern": "plain", "wear": 0.2, "lines": "paint", "line_colour": "b8c4cc",
			"goals": "galvanised", "nets": "patched", "enclosure": "solid-boards",
			"goal_colour": "b8c4cc", "fence_colour": "5a5e66", "wire_colour": "8b8f94",
			"board_colour": "35c3e6", "accent": "3fa7c4", "tree_kind": "green", "trees": 0.4,
			"cars": 0.3, "benches": 0.4, "masts": false, "side_benches": 3, "stand_north": 1,
			"kiosk": 1, "adverts": 2, "time_of_day": "evening",
			"lights": 4, "scoreboard": 2, "details": 154},
	{"name": "The Ropewalk", "setting": "lot", "houses": "warm", "landmark": "windmill",
			"surface": "packed", "colour": "7a4f38", "second_colour": "64402d",
			"pattern": "plain", "wear": 0.7, "lines": "chalk", "line_colour": "f4f1e8",
			"goals": "rusty", "nets": "patched", "enclosure": "low-fence",
			"goal_colour": "f4f1e8", "fence_colour": "6b4420", "wire_colour": "b8c4cc",
			"board_colour": "8f4a36", "accent": "d42a3c", "tree_kind": "autumn", "trees": 0.9,
			"cars": 0.2, "benches": 0.5, "masts": false, "side_benches": 2, "stand_west": 1,
			"kiosk": 1, "adverts": 1, "time_of_day": "evening",
			"lights": 2, "scoreboard": 1, "details": 161},
	{"name": "Orchard Row", "setting": "lot", "houses": "white", "surface": "packed",
			"colour": "b59a78", "second_colour": "9a7f5e", "pattern": "plain", "wear": 0.3,
			"lines": "chalk", "line_colour": "f5f5f2", "goals": "rusty", "nets": "none",
			"enclosure": "solid-boards", "goal_colour": "f5f5f2", "fence_colour": "2e6b4f",
			"wire_colour": "4c8c5a", "board_colour": "5c7a2a", "accent": "c96f3f",
			"tree_kind": "blossom", "trees": 1.0, "cars": 0.1, "benches": 0.7, "masts": false,
			"side_benches": 3, "kiosk": 1, "adverts": 1,
			"lights": 1, "scoreboard": 1, "details": 168},
	{"name": "Ice House", "setting": "lot", "houses": "white", "landmark": "gas-holder",
			"surface": "packed", "colour": "77757a", "second_colour": "636168",
			"pattern": "plain", "wear": 0.6, "lines": "rope", "line_colour": "dccba0",
			"goals": "braced-timber", "nets": "none", "enclosure": "braced-boards",
			"board_colour": "bfeee6", "accent": "7fb7e6", "tree_kind": "firs", "trees": 1.0,
			"cars": 0.3, "benches": 0.2, "masts": false, "side_benches": 1, "adverts": 1,
			"time_of_day": "evening",
			"lights": 2, "details": 175},
	{"name": "Tannery Row", "setting": "lot", "houses": "brick", "landmark": "chimneys",
			"surface": "levelled", "colour": "7a5338", "second_colour": "64432c",
			"pattern": "plain", "wear": 0.7, "lines": "chalk", "line_colour": "f4f1e8",
			"goals": "braced-timber", "nets": "none", "enclosure": "loose-boards",
			"board_colour": "6b4420", "accent": "8f4a36", "tree_kind": "autumn", "trees": 0.4,
			"cars": 0.5, "benches": 0.3, "masts": false, "side_benches": 2,
			"scoreboard": 1, "details": 182},
	{"name": "Cycle Sheds", "setting": "lot", "houses": "concrete", "landmark": "water-tower",
			"surface": "levelled", "colour": "957b5a", "second_colour": "7f664a",
			"pattern": "plain", "wear": 0.5, "lines": "chalk", "line_colour": "f4f1e8",
			"goals": "old-planks", "nets": "none", "enclosure": "braced-boards",
			"board_colour": "8b8f94", "accent": "7fb85a", "tree_kind": "green", "trees": 0.6,
			"cars": 0.9, "benches": 1.0, "masts": false, "side_benches": 1,
			"time_of_day": "evening",
			"lights": 2, "scoreboard": 1, "details": 189},
	{"name": "Pickle Works", "setting": "lot", "houses": "bright", "landmark": "chimneys",
			"surface": "packed", "colour": "838650", "second_colour": "6c6f42",
			"pattern": "plain", "wear": 0.8, "lines": "rope", "line_colour": "dccba0",
			"goals": "braced-timber", "nets": "none", "enclosure": "open",
			"board_colour": "2e6b4f", "accent": "5c7a2a", "tree_kind": "green", "trees": 0.3,
			"cars": 0.6, "benches": 0.4, "masts": false, "side_benches": 2, "kiosk": 1,
			"scoreboard": 1, "details": 196},
	{"name": "Tin Sheds", "setting": "lot", "houses": "pastel", "landmark": "crane",
			"surface": "earth", "colour": "6c6b70", "second_colour": "58575c",
			"pattern": "plain", "wear": 0.8, "lines": "chalk", "line_colour": "f4f1e8",
			"goals": "old-planks", "nets": "none", "enclosure": "loose-boards",
			"board_colour": "b8c4cc", "accent": "b5402d", "tree_kind": "autumn", "trees": 0.2,
			"cars": 0.7, "benches": 0.1, "masts": false, "side_benches": 1,
			"time_of_day": "evening",
			"lights": 2, "details": 203},
	{"name": "Laundry Lane", "setting": "lot", "houses": "warm", "surface": "levelled",
			"colour": "ad9670", "second_colour": "947e5b", "pattern": "plain", "wear": 0.3,
			"lines": "rope", "line_colour": "dccba0", "goals": "bins", "nets": "none",
			"enclosure": "braced-boards", "board_colour": "f5f5f2", "accent": "e84a8a",
			"tree_kind": "blossom", "trees": 0.7, "cars": 0.2, "benches": 0.6, "masts": false,
			"side_benches": 1, "details": 210},
	{"name": "Nettle Bank", "setting": "lot", "houses": "pastel", "landmark": "windmill",
			"surface": "earth", "colour": "6f6046", "second_colour": "5b4e38",
			"pattern": "plain", "wear": 0.5, "lines": "scraped", "line_colour": "d8c49a",
			"goals": "old-planks", "nets": "none", "enclosure": "open",
			"board_colour": "9a7a52", "accent": "6a4c93", "tree_kind": "green", "trees": 1.0,
			"cars": 0.0, "benches": 0.0, "masts": false, "details": 217},
	{"name": "The Sandpit", "setting": "lot", "houses": "bright", "landmark": "clock-tower",
			"surface": "earth", "colour": "b39a68", "second_colour": "9a8254",
			"pattern": "plain", "wear": 0.4, "lines": "scraped", "line_colour": "f4f1e8",
			"goals": "bins", "nets": "none", "enclosure": "loose-boards",
			"board_colour": "c9a35a", "accent": "f2b705", "tree_kind": "firs", "trees": 0.5,
			"cars": 0.4, "benches": 0.5, "masts": false, "side_benches": 1,
			"details": 224},
	{"name": "The Cage"},
	{"name": "The Empty Lot", "setting": "lot", "houses": "brick", "surface": "earth",
			"colour": "8f7657", "second_colour": "7a6248", "pattern": "plain", "wear": 0.7,
			"line_colour": "d8c49a", "lines": "scraped", "goals": "bins",
			"nets": "none", "enclosure": "open",
			"accent": "4d8080", "trees": 0.5, "cars": 0.4, "benches": 0.0,
			"masts": false, "details": 112},
]

## Where the grounds people build themselves are kept, one file per ground.
var user_folder: String:
	get:
		return _folder.path
	set(value):
		_folder.path = value
var grounds: Array[GroundData] = []
## The files of that folder that were passed over the last time it was read:
## for each its name ("file") and a sentence that says why ("reason").
var refused: Array[Dictionary]:
	get:
		return _folder.refused

var _folder := SavedFolder.new("ground", "user://grounds")


func _init() -> void:
	grounds = built_in_grounds()


## The ground with this id, or null.
func find(id: String) -> GroundData:
	for ground in grounds:
		if ground.id == id:
			return ground
	return null


## The ground that belongs to nobody. It is always there.
func default_ground() -> GroundData:
	var ground := find(DEFAULT_ID)
	if ground == null:
		ground = GroundData.new()
		ground.id = DEFAULT_ID
		ground.name = "The Cage"
	return ground


## Where a team is at home: the ground it names, or the one that belongs to
## nobody if it names none or the one it names is gone. Never null.
func home_of(team: TeamData) -> GroundData:
	var ground: GroundData = null
	if team != null and team.ground != "":
		ground = find(team.ground)
	return ground if ground != null else default_ground()


## Reads the grounds people built themselves and adds them to the list. A
## file that cannot be read as a ground, or that has the id of a ground of the
## game, is passed over (see `refused`): the grounds of the game stay as they
## are.
func load_user_grounds() -> void:
	grounds = built_in_grounds()
	for ground: GroundData in _folder.read_all(_read_ground, is_of_the_game):
		_put(ground)


## True if a ground with this id comes with the game. Such a ground cannot
## be changed or deleted, only copied.
static func is_of_the_game(id: String) -> bool:
	for row in BUILT_IN:
		if make_id(row["name"]) == id:
			return true
	return false


## Saves a ground somebody built. Returns what is wrong with it, or "" if it
## was saved.
func save_user_ground(ground: GroundData) -> String:
	var problem := ground.problem()
	if problem != "":
		return problem
	if is_of_the_game(ground.id):
		return "The grounds of the game cannot be changed. Copy it first."
	if _folder.save(ground.id, ground.to_dict()) != OK:
		return "The ground could not be saved."
	ground.built_in = false
	_put(ground)
	return ""


## Removes a ground somebody built. Teams that were at home there play at
## the ground that belongs to nobody from then on (see `home_of`). Returns
## what went wrong, or "".
func delete_user_ground(id: String) -> String:
	var error := _folder.delete(id)
	load_user_grounds()
	return "" if error == OK else "The ground could not be deleted."


## An id for a new ground with this name that no ground has yet.
func free_id(name: String) -> String:
	var base := make_id(name)
	if base == "":
		base = "ground"
	var id := base
	var count := 2
	while find(id) != null:
		id = "%s-%d" % [base, count]
		count += 1
	return id


## Lower-case letters, digits and hyphens: safe as a file name.
static func make_id(name: String) -> String:
	return TeamDatabase.make_id(name)


## The grounds that come with the game, the same every time.
static func built_in_grounds() -> Array[GroundData]:
	var result: Array[GroundData] = []
	for row in BUILT_IN:
		var ground := GroundData.from_dict(row)
		ground.id = make_id(ground.name)
		ground.built_in = true
		result.append(ground)
	return result


## The ground a file holds, or what is wrong with it.
static func _read_ground(values: Dictionary) -> Variant:
	var ground := GroundData.from_dict(values)
	ground.built_in = false
	if is_of_the_game(ground.id):
		return "A ground of the game has this id."
	var problem := ground.problem()
	return problem if problem != "" else ground


func _put(ground: GroundData) -> void:
	for i in grounds.size():
		if grounds[i].id == ground.id:
			grounds[i] = ground
			return
	grounds.append(ground)
