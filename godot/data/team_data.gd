# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamData
extends RefCounted
## A team: its name, its colours and its squad.

## Shirts closer to each other than this cannot be told apart on the pitch.
const KIT_CLASH := 0.42

## A key that never changes, used in saved games and file names.
var id := ""
var name := ""
## Three letters for the scoreboard.
var short_name := ""
## The part of town the team comes from.
var home := ""
## The id of the ground the team is at home at, or "" if it has none of its
## own (see GroundDatabase.home_of).
var ground := ""
var shirt := Color(0.8, 0.12, 0.12)
var shorts := Color(0.94, 0.94, 0.94)
var socks := Color(0.8, 0.12, 0.12)
## The kit worn when the first one looks too much like the opponent's.
var second_shirt := Color(0.94, 0.94, 0.94)
var second_shorts := Color(0.1, 0.1, 0.12)
var second_socks := Color(0.94, 0.94, 0.94)
## The squad. The first five play, in the order of PlayerSim.Role; the others
## sit on the bench.
var players: Array[PlayerData] = []
## False for a team somebody made or changed in the editor.
var built_in := true
## True for a team that was made without the limit on ratings (see
## TeamBudget). It can be as good as its maker likes and is left out of
## competitions.
var unlimited := false


## The five who play, by role.
func line_up() -> Array[PlayerData]:
	return players.slice(0, MatchSim.TEAM_SIZE)


func bench() -> Array[PlayerData]:
	return players.slice(MatchSim.TEAM_SIZE)


## How good the five who play are, from 0 to 1.
func rating() -> float:
	var five := line_up()
	if five.is_empty():
		return 0.0
	var sum := 0.0
	for player in five:
		sum += player.rating()
	return sum / five.size()


## Shirt, shorts and socks of the first or the second kit.
func kit(second := false) -> Array[Color]:
	if second:
		return [second_shirt, second_shorts, second_socks]
	return [shirt, shorts, socks]


## What is wrong with this team, or "" if it can play.
func problem() -> String:
	if id == "" or name.strip_edges() == "":
		return "The team needs a name."
	if players.size() < MatchSim.TEAM_SIZE:
		return "The team needs at least %d players." % MatchSim.TEAM_SIZE
	if not players[0].is_keeper():
		return "The first player has to be a goalkeeper."
	var numbers := {}
	for player in players:
		if numbers.has(player.number):
			return "Two players wear the number %d." % player.number
		numbers[player.number] = true
	return ""


## How different two colours look, from 0 (the same) to about 1.7.
static func colour_distance(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func to_dict() -> Dictionary:
	var squad: Array[Dictionary] = []
	for player in players:
		squad.append(player.to_dict())
	return {
		"id": id, "name": name, "short_name": short_name, "home": home, "ground": ground,
		"shirt": shirt.to_html(false), "shorts": shorts.to_html(false),
		"socks": socks.to_html(false), "second_shirt": second_shirt.to_html(false),
		"second_shorts": second_shorts.to_html(false),
		"second_socks": second_socks.to_html(false), "unlimited": unlimited,
		"players": squad}


static func from_dict(values: Dictionary) -> TeamData:
	var team := TeamData.new()
	team.id = str(values.get("id", ""))
	team.name = str(values.get("name", ""))
	team.short_name = str(values.get("short_name", "")).to_upper().left(3)
	team.home = str(values.get("home", ""))
	team.ground = str(values.get("ground", ""))
	team.shirt = _colour(values, "shirt", team.shirt)
	team.shorts = _colour(values, "shorts", team.shorts)
	team.socks = _colour(values, "socks", team.socks)
	team.second_shirt = _colour(values, "second_shirt", team.second_shirt)
	team.second_shorts = _colour(values, "second_shorts", team.second_shorts)
	team.second_socks = _colour(values, "second_socks", team.second_socks)
	team.unlimited = values.get("unlimited", false) is bool and values.get("unlimited", false)
	var squad: Variant = values.get("players", [])
	if squad is Array:
		for entry: Variant in squad:
			if entry is Dictionary:
				team.players.append(PlayerData.from_dict(entry))
	return team


static func _colour(values: Dictionary, key: String, fallback: Color) -> Color:
	var text := str(values.get(key, ""))
	return Color.html(text) if Color.html_is_valid(text) else fallback
