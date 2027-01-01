# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamDatabase
extends RefCounted
## All teams there are to play with: the thirty-two that come with the game
## and the ones people have made themselves.
##
## The teams that come with the game are invented, and so are their players.
## They are made here from a short table and a random generator with a fixed
## seed, so they are the same on every machine and in every saved game.

const SQUAD_SIZE := 9
## Shirt numbers of a squad: the six who play, then the bench.
const NUMBERS: Array[int] = [1, 4, 5, 8, 9, 10, 12, 6, 7]
## Roles of a squad that plays 2-1-2: the six who play, then a goalkeeper, a
## defender and a forward on the bench. In another formation one of these two
## plays, and the midfielder sits there.
const ROLES: Array[int] = [
	PlayerSim.Role.KEEPER, PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.DEFENDER_RIGHT,
	PlayerSim.Role.MIDFIELDER, PlayerSim.Role.FORWARD_LEFT, PlayerSim.Role.FORWARD_RIGHT,
	PlayerSim.Role.KEEPER, PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.FORWARD_RIGHT]
## The ratings of a new player in the order in which they are drawn, and those
## that came later. In another order the teams of the game would get other
## players.
const DRAWN: Array[StringName] = [
	&"pace", &"acceleration", &"control", &"passing", &"shooting", &"stamina", &"handling"]
const DRAWN_LATER: Array[StringName] = [&"strength", &"jumping", &"heading"]
## Players on the bench are this much weaker than those who play.
const BENCH_GAP := 0.04

## Name, three letters, home, shirt, shorts, socks, second shirt, second
## shorts, the average rating of the players and the formation. The home is
## also the name of the team's ground in GroundDatabase.BUILT_IN. Eight make a division. The
## players are made one team after the other: a new team goes to the end, or
## all behind it get other players.
const BUILT_IN: Array[Array] = [
	["Harbour Herons", "HAR", "Old Harbour",
			"1f6fb2", "f2f2f2", "1f6fb2", "f2f2f2", "1f3a5c", 0.70, "2-1-2"],
	["Gasworks Comets", "GAS", "Gasworks",
			"f2b705", "2b2b33", "f2b705", "2b2b33", "f2b705", 0.68, "2-3"],
	["Rooftop Pigeons", "ROO", "Highrise Quarter",
			"6d5aa8", "f2f2f2", "6d5aa8", "f2f2f2", "3d2f6b", 0.66, "2-1-2"],
	["Brickyard Badgers", "BRI", "Brickyard",
			"b5402d", "24242b", "b5402d", "f0ece4", "24242b", 0.65, "3-2"],
	["Canalside Otters", "CAN", "Canalside",
			"12a39a", "0f3d3a", "12a39a", "f2f2f2", "12a39a", 0.63, "2-3"],
	["Tramline Sparks", "TRA", "Tram Depot",
			"e8632b", "f2f2f2", "e8632b", "1e1e24", "e8632b", 0.62, "2-1-2"],
	["Parkside Hedgehogs", "PAR", "Parkside",
			"2f9e4d", "f2f2f2", "2f9e4d", "f2f2f2", "1d5c2e", 0.61, "3-2"],
	["Station Road Rockets", "STA", "Station Road",
			"d42a3c", "f2f2f2", "24242b", "f2f2f2", "d42a3c", 0.60, "2-1-2"],
	["Old Market Jugglers", "MAR", "Old Market",
			"8c1f3f", "e9c46a", "8c1f3f", "e9c46a", "8c1f3f", 0.58, "3-2"],
	["Northside Lynxes", "NOR", "Northside",
			"2b2b33", "2b2b33", "c9c9d1", "c9c9d1", "2b2b33", 0.57, "2-3"],
	["Mill Lane Windmills", "MIL", "Mill Lane",
			"7fb7e6", "1f3a5c", "f2f2f2", "1f3a5c", "7fb7e6", 0.56, "2-1-2"],
	["Corner Kiosk Crew", "KIO", "Kiosk Corner",
			"e84a8a", "24242b", "e84a8a", "f2f2f2", "e84a8a", 0.55, "3-2"],
	["Bakery Lane Pretzels", "BAK", "Bakery Lane",
			"b07a3c", "f5e9d0", "b07a3c", "f5e9d0", "6b4420", 0.53, "2-1-2"],
	["Allotment Moles", "ALL", "The Allotments",
			"5c7a2a", "3a2a1a", "5c7a2a", "e8e2c8", "3a2a1a", 0.52, "2-1-2"],
	["Schoolyard Scribblers", "SCH", "Schoolyard",
			"f2f2f2", "1f6fb2", "f2f2f2", "f2d21f", "1f6fb2", 0.50, "2-3"],
	["Underpass Echoes", "UND", "The Underpass",
			"5a5a66", "c7f000", "5a5a66", "c7f000", "5a5a66", 0.48, "2-1-2"],
	["Toll Gate Tortoises", "TOL", "Toll Gate",
			"9caf6a", "4a3a24", "9caf6a", "f2f2f2", "4a3a24", 0.47, "3-2"],
	["Lantern Lane Fireflies", "LAN", "Lantern Lane",
			"1c2b6b", "f7e35a", "1c2b6b", "f7e35a", "1c2b6b", 0.46, "2-1-2"],
	["Button Factory Bobbins", "BOB", "Button Factory",
			"c79be0", "4b2a5e", "c79be0", "4b2a5e", "c79be0", 0.455, "2-1-2"],
	["Weighbridge Walruses", "WEI", "The Weighbridge",
			"6f8ea3", "22303a", "e9e2d0", "e9e2d0", "22303a", 0.445, "2-3"],
	["Umbrella Works Ducks", "UMB", "Umbrella Works",
			"f6e86b", "2a5fa5", "f28c1b", "2a5fa5", "f6e86b", 0.435, "2-1-2"],
	["Pump House Splashers", "PUM", "Pump House",
			"35c3e6", "f2f2f2", "0d4f6b", "0d4f6b", "35c3e6", 0.43, "3-2"],
	["Ropewalk Knots", "KNO", "The Ropewalk",
			"d9c08a", "7a1f2b", "d9c08a", "7a1f2b", "d9c08a", 0.435, "2-3"],
	["Orchard Row Dormice", "DOR", "Orchard Row",
			"f0a35e", "5a3b1f", "f0a35e", "3f6b35", "f2e6c8", 0.415, "2-1-2"],
	["Ice House Mittens", "ICE", "Ice House",
			"bfeee6", "c2334d", "c2334d", "c2334d", "bfeee6", 0.39, "2-3"],
	["Tannery Row Slippers", "TAN", "Tannery Row",
			"6b3e26", "e6b17a", "6b3e26", "e6b17a", "6b3e26", 0.39, "2-1-2"],
	["Cycle Shed Sparrows", "CYC", "Cycle Sheds",
			"a6d63a", "24242b", "a6d63a", "24242b", "a6d63a", 0.385, "3-2"],
	["Pickle Works Crickets", "PIC", "Pickle Works",
			"1f5f3f", "c6e26b", "1f5f3f", "c6e26b", "1f5f3f", 0.375, "2-3"],
	["Tin Shed Rattles", "TIN", "Tin Sheds",
			"b9bec6", "d9482b", "b9bec6", "d9482b", "2b2b33", 0.365, "2-1-2"],
	["Laundry Lane Pegs", "PEG", "Laundry Lane",
			"f5b8c4", "3c7fc1", "f2f2f2", "3c7fc1", "f5b8c4", 0.36, "3-2"],
	["Nettle Bank Beetles", "NET", "Nettle Bank",
			"3d2a8c", "8fd14f", "3d2a8c", "8fd14f", "3d2a8c", 0.35, "2-1-2"],
	["Sandpit Lane Shovels", "SAN", "The Sandpit",
			"a3339a", "f3d9a0", "a3339a", "f3d9a0", "a3339a", 0.34, "2-1-2"],
]

const FIRST_NAMES: Array[String] = [
	"Adam", "Anton", "Ben", "Bruno", "Cem", "Dario", "Deniz", "Elias", "Emil", "Farid",
	"Finn", "Goran", "Henrik", "Hugo", "Ivo", "Jamal", "Jonas", "Kai", "Kofi", "Leo",
	"Luca", "Malik", "Milan", "Nico", "Noah", "Omar", "Oskar", "Pablo", "Paul", "Quentin",
	"Rafael", "Rico", "Sami", "Stefan", "Tariq", "Timo", "Uwe", "Viktor", "Yusuf", "Zoran"]
## Surnames are put together from a beginning and an end, so that no player
## shares his name with a real one on purpose.
const SURNAME_STARTS: Array[String] = [
	"Bar", "Del", "Kor", "Mar", "Ost", "Vel", "Tam", "Rin", "Hal", "Dor",
	"Fen", "Gal", "Jor", "Kel", "Lom", "Nor", "Pel", "Sar", "Tor", "Vik"]
const SURNAME_ENDS: Array[String] = [
	"ek", "an", "ov", "er", "ic", "sen", "mann", "li", "ano", "ez",
	"ak", "ini", "berg", "sson", "dal", "ura", "oglu", "ou", "esco", "wski"]
## Names for teams people make are put together too: a corner of the same
## invented town, and what the people who play there call themselves.
const TEAM_NAME_STARTS: Array[String] = [
	"Scrapyard", "Viaduct", "Ferry Lane", "Car Park", "Waterworks", "Back Alley",
	"Bus Shelter", "Chimney Row", "Quarry Road", "Lighthouse", "Signal Box", "Coal Wharf",
	"Garage Row", "Clock Tower", "Bridge End", "Sawmill", "Riverbank", "Cinder Path",
	"Dockside", "Windy Corner", "Southside", "Hilltop", "Lower Meadow", "Fire Station"]
const TEAM_NAME_ENDS: Array[String] = [
	"Kettles", "Lampposts", "Dandelions", "Wheelbarrows", "Marbles", "Snails", "Puddles",
	"Woodlice", "Shoelaces", "Tadpoles", "Moths", "Doorbells", "Gherkins", "Conkers",
	"Bollards", "Turnips", "Jackdaws", "Newts", "Hubcaps", "Kites", "Pebbles", "Hiccups",
	"Buckets", "Toads"]

## Where the teams people make themselves are kept, one file per team.
var user_folder: String:
	get:
		return _folder.path
	set(value):
		_folder.path = value
var teams: Array[TeamData] = []
## The files of that folder that were passed over the last time it was read:
## for each its name ("file") and a sentence that says why ("reason").
var refused: Array[Dictionary]:
	get:
		return _folder.refused

var _folder := SavedFolder.new("team", "user://teams")


func _init() -> void:
	teams = built_in_teams()


## The team with this id, or null.
func find(id: String) -> TeamData:
	for team in teams:
		if team.id == id:
			return team
	return null


## Reads the teams people made themselves and adds them to the list. A team
## with the id of one that comes with the game takes its place. A file with a
## team that cannot play is passed over, see `refused`.
func load_user_teams() -> void:
	teams = built_in_teams()
	for team: TeamData in _folder.read_all(_read_team,
			func(id: String) -> bool: return built_in_name(id) != ""):
		_put(team)


## Saves a team somebody made or changed. Returns what is wrong with it, or
## "" if it was saved.
func save_user_team(team: TeamData) -> String:
	var problem := team.problem()
	if problem != "":
		return problem
	if _folder.save(team.id, team.to_dict()) != OK:
		return "The team could not be saved."
	team.built_in = false
	_put(team)
	return ""


## Removes a team somebody made. One that replaced a team of the game gives
## way to the original again. Returns what went wrong, or "".
func delete_user_team(id: String) -> String:
	var error := _folder.delete(id)
	load_user_teams()
	return "" if error == OK else "The team could not be deleted."


## An id for a new team with this name that no team has yet.
func free_id(name: String) -> String:
	var base := make_id(name)
	if base == "":
		base = "team"
	var id := base
	var count := 2
	while find(id) != null:
		id = "%s-%d" % [base, count]
		count += 1
	return id


## This name, or this name with a number after it, whichever no team is
## called yet.
func free_name(name: String) -> String:
	var base := name.strip_edges()
	var last := base.get_slice(" ", base.get_slice_count(" ") - 1)
	if base.contains(" ") and last.is_valid_int():
		base = base.left(base.length() - last.length()).strip_edges()
	var wanted := name.strip_edges()
	var count := 2
	while has_name(wanted):
		wanted = "%s %d" % [base, count]
		count += 1
	return wanted


## True if a team other than the one with `own_id` is called this, whatever
## the case of its letters.
func has_name(name: String, own_id := "") -> bool:
	var wanted := name.strip_edges().to_lower()
	for team in teams:
		if team.id != own_id and team.name.strip_edges().to_lower() == wanted:
			return true
	return false


## Three letters for the scoreboard that go with this name and that no other
## team uses, if there are any left. `own_id` is the team that asks.
func short_name_for(name: String, own_id := "") -> String:
	var taken := {}
	for team in teams:
		if team.id != own_id:
			taken[team.short_name] = true
	var candidates := short_names(name)
	for candidate in candidates:
		if not taken.has(candidate):
			return candidate
	return candidates[0] if not candidates.is_empty() else ""


## Ways to shorten a name to three capital letters, the most obvious first:
## how it begins, the first letters of its words, how its later words begin,
## and at last two letters and a number.
static func short_names(name: String) -> Array[String]:
	var words: Array[String] = []
	var word := ""
	for character in name.to_upper() + " ":
		if character.to_lower() != character or (character >= "0" and character <= "9"):
			word += character
		elif word != "":
			words.append(word)
			word = ""
	var found: Array[String] = []
	if words.is_empty():
		return found
	var whole := "".join(words)
	var tries: Array[String] = [whole.left(3)]
	if words.size() >= 3:
		tries.append(words[0][0] + words[1][0] + words[2][0])
	if words.size() >= 2:
		tries.append(words[0][0] + words[1].left(2))
		tries.append(words[0].left(2) + words[1][0])
	for later in words.slice(1):
		tries.append(later.left(3))
	for number in range(2, 10):
		tries.append(whole.left(2) + str(number))
	for attempt in tries:
		if attempt.length() == 3 and not found.has(attempt):
			found.append(attempt)
	if found.is_empty():
		found.append(whole.left(3))
	return found


## The name of the team of the game that has this id, or "" if none has. It
## is still its name when somebody's own team has taken its place.
static func built_in_name(id: String) -> String:
	for row in BUILT_IN:
		if make_id(row[0]) == id:
			return row[0]
	return ""


## Lower-case letters, digits and hyphens: safe as a file name.
static func make_id(name: String) -> String:
	var id := ""
	for character in name.to_lower():
		if (character >= "a" and character <= "z") or (character >= "0" and character <= "9"):
			id += character
		elif not id.ends_with("-") and id != "":
			id += "-"
	return id.trim_suffix("-")


## The teams that come with the game, the same every time.
static func built_in_teams() -> Array[TeamData]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	var later := RandomNumberGenerator.new()
	later.seed = 2028
	var used_names := {}
	var result: Array[TeamData] = []
	for row in BUILT_IN:
		var team := TeamData.new()
		team.name = row[0]
		team.id = make_id(team.name)
		team.short_name = row[1]
		team.home = row[2]
		team.ground = make_id(team.home)
		team.shirt = Color.html(row[3])
		team.shorts = Color.html(row[4])
		team.socks = Color.html(row[5])
		team.second_shirt = Color.html(row[6])
		team.second_shorts = Color.html(row[7])
		team.second_socks = Color.html(row[6])
		var formation := Formation.named(row[9])
		for i in SQUAD_SIZE:
			if i == Formation.FIFTH:
				continue
			var starts := i < MatchSim.TEAM_SIZE or Formation.are_alike(
					ROLES[i] as PlayerSim.Role, Formation.role_at(formation, Formation.FIFTH))
			var strength: float = row[8] - (0.0 if starts else BENCH_GAP)
			var player := make_player(rng, ROLES[i] as PlayerSim.Role, strength, later)
			player.number = NUMBERS[i]
			while used_names.has(player.name):
				player.name = make_name(rng)
			used_names[player.name] = true
			team.players.append(player)
		result.append(team)
	# The midfielders joined when teams grew from five to six. They are made
	# after everybody else, so that nobody who was there has changed.
	rng.seed = 2029
	for i in result.size():
		var team := result[i]
		var formation := Formation.named(BUILT_IN[i][9])
		var starts := formation == Formation.Kind.TWO_ONE_TWO
		var player := make_player(rng, PlayerSim.Role.MIDFIELDER,
				BUILT_IN[i][8] - (0.0 if starts else BENCH_GAP))
		player.number = NUMBERS[Formation.FIFTH]
		while used_names.has(player.name):
			player.name = make_name(rng)
		used_names[player.name] = true
		team.players.insert(Formation.FIFTH, player)
		team.take_formation(formation)
	return result


## The formation the team of the game with this id plays in, or the usual one.
static func usual_formation(id: String) -> Formation.Kind:
	for row in BUILT_IN:
		if make_id(row[0]) == id:
			return Formation.named(row[9])
	return Formation.Kind.TWO_ONE_TWO


## A new player for this position whose ratings lie around `strength`. The
## ratings of DRAWN_LATER come from `later` if it is given.
static func make_player(rng: RandomNumberGenerator, role: PlayerSim.Role,
		strength: float, later: RandomNumberGenerator = null) -> PlayerData:
	var player := PlayerData.new()
	player.name = make_name(rng)
	player.role = role
	player.look = PlayerLook.drawn(rng.randi_range(0, 99), hash(rng.state))
	var a := player.attributes
	for rating in DRAWN:
		a.set(rating, strength + rng.randf_range(-0.09, 0.09))
	for rating in DRAWN_LATER:
		a.set(rating, strength + (later if later != null else rng).randf_range(-0.09, 0.09))
	match role:
		PlayerSim.Role.KEEPER:
			a.handling += 0.08
			a.jumping += 0.05
			a.shooting -= 0.1
			a.heading -= 0.1
		PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.DEFENDER_RIGHT:
			a.passing += 0.04
			a.control += 0.03
			a.strength += 0.03
			a.handling = 0.3
		PlayerSim.Role.MIDFIELDER:
			a.passing += 0.04
			a.control += 0.03
			a.stamina += 0.04
			a.handling = 0.3
		_:
			a.shooting += 0.08
			a.pace += 0.04
			a.heading += 0.06
			a.strength += 0.02
			a.handling = 0.3
	for rating in PlayerAttributes.NAMES:
		a.set(rating, clampf(a.get(rating), 0.2, 0.95))
	return player


static func make_name(rng: RandomNumberGenerator) -> String:
	return "%s %s%s" % [
			FIRST_NAMES[rng.randi_range(0, FIRST_NAMES.size() - 1)],
			SURNAME_STARTS[rng.randi_range(0, SURNAME_STARTS.size() - 1)],
			SURNAME_ENDS[rng.randi_range(0, SURNAME_ENDS.size() - 1)]]


## A name for a team somebody makes, put together from two parts.
static func make_team_name(rng: RandomNumberGenerator) -> String:
	return "%s %s" % [
			TEAM_NAME_STARTS[rng.randi_range(0, TEAM_NAME_STARTS.size() - 1)],
			TEAM_NAME_ENDS[rng.randi_range(0, TEAM_NAME_ENDS.size() - 1)]]


## The team a file holds, or what is wrong with it.
static func _read_team(values: Dictionary) -> Variant:
	var team := TeamData.from_dict(values)
	team.built_in = false
	var problem := team.problem()
	if problem != "":
		return problem
	# A team that spends more than the budget is one without a limit,
	# whatever its file says.
	if TeamBudget.problem(team) != "":
		team.unlimited = true
	return team


func _put(team: TeamData) -> void:
	for i in teams.size():
		if teams[i].id == team.id:
			teams[i] = team
			return
	teams.append(team)
