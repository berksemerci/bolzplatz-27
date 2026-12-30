# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetOffer
extends RefCounted
## The match two machines agree on before they play it: the two teams as
## data, the ground, the seed, how long a half is, whether somebody has to win, how well
## the computer plays, and who steers what.
##
## The host makes it and sends it as text. What arrives from the other
## machine is not trusted: `from_bytes` takes it apart piece by piece and
## gives nothing back unless every piece is of the kind and size it has to
## be and the teams can play. Both sides play what came out of the text, the
## host too, so that both start from the very same numbers.

## The longest text of an offer that is read at all.
const MAX_BYTES := 12000
const MIN_HALF_SECONDS := 4.0
const MAX_HALF_SECONDS := 900.0
## The longest name of a team, a place or a player, and the most players.
const MAX_NAME := 60
const MAX_SQUAD := 30
const TOP_LEVEL := 4
## The highest whole number that is taken for a figure of a player, such as
## the number on his back or the one that picks his looks.
const MAX_FIGURE := 100000.0
## What the controls of a person at the other machine are called in the
## MatchSetup of this one, before his number.
const REMOTE := "net"

var teams: Array[TeamData] = []
## Where the match is played, or null to leave it to each machine. It is
## sent as data like the teams, so that both see the same place even if one
## of them has built it himself.
var ground: GroundData
var seed_value := 0
var half_seconds := 150.0
var needs_winner := false
## How well the computer plays a team nobody plays for, as in MatchSetup.
var levels: Array[int] = [2, 2]
## Who plays, in the order in which they sit down in the simulation: for
## each person the machine he sits at, 0 for the host's and 1 for the other
## one, and the team he plays for.
var machines := PackedInt32Array()
var sides := PackedInt32Array()


## What is wrong with this offer, or "" if it can be played.
func problem() -> String:
	if teams.size() != 2:
		return "A match needs two teams."
	for team in teams:
		if team.problem() != "":
			return team.problem()
		if team.players.size() > MAX_SQUAD:
			return "A team has too many players."
		for text: String in [team.id, team.name, team.short_name, team.home, team.ground]:
			if _name_problem(text) != "":
				return _name_problem(text)
		for player in team.players:
			if _name_problem(player.name) != "":
				return _name_problem(player.name)
	if ground != null:
		if ground.problem() != "":
			return ground.problem()
		for text: String in [ground.id, ground.name]:
			if _name_problem(text) != "":
				return _name_problem(text)
	if seed_value < 0 or seed_value > 0x7FFFFFFF:
		return "The seed is out of range."
	if not (half_seconds >= MIN_HALF_SECONDS and half_seconds <= MAX_HALF_SECONDS):
		return "A half cannot be that long."
	if levels.size() != 2 or mini(levels[0], levels[1]) < 0 or maxi(levels[0], levels[1]) > TOP_LEVEL:
		return "The computer does not play at that level."
	if machines.size() != sides.size():
		return "It is not clear who plays."
	for end in 2:
		if people_at(end) < 1 or people_at(end) > MatchSim.MAX_PEOPLE:
			return "Each machine needs one to four people."
		if sides.count(end) > MatchSim.MAX_PEOPLE:
			return "A team has too many people."
	for person in machines.size():
		if machines[person] < 0 or machines[person] > 1 or sides[person] < 0 or sides[person] > 1:
			return "It is not clear who plays."
	return ""


## What is wrong with a name that is shown on the screens of both, or "". A
## line break or a sign that turns the direction of writing would spoil them.
static func _name_problem(text: String) -> String:
	if text.length() > MAX_NAME:
		return "A name is too long."
	for i in text.length():
		var sign_code := text.unicode_at(i)
		if sign_code < 0x20 or (sign_code >= 0x7F and sign_code < 0xA0) \
				or (sign_code >= 0x2028 and sign_code <= 0x202E) \
				or (sign_code >= 0x2066 and sign_code <= 0x2069):
			return "A name has signs in it that cannot be shown."
	return ""


## How many people play at a machine.
func people_at(machine: int) -> int:
	return machines.count(machine)


## The offer as the text that is sent. Of each team it names the five who
## play: nobody else has a part in a match.
func to_bytes() -> PackedByteArray:
	var squads: Array[Dictionary] = []
	for team in teams:
		var squad := team.to_dict()
		squad["players"] = (squad["players"] as Array).slice(0, MatchSim.TEAM_SIZE)
		squads.append(squad)
	var data := {
		"teams": squads, "seed": seed_value,
		"half": half_seconds, "winner": needs_winner, "levels": [levels[0], levels[1]],
		"machines": Array(machines), "sides": Array(sides)}
	if ground != null:
		data["ground"] = ground.to_dict()
	return JSON.stringify(data, "", true, true).to_utf8_buffer()


## The offer that this text describes, or null if it does not describe one
## that can be played.
static func from_bytes(bytes: PackedByteArray) -> NetOffer:
	if bytes.size() > MAX_BYTES or not is_text(bytes):
		return null
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return null
	var data: Dictionary = json.data
	var offer := NetOffer.new()
	var squads: Variant = data.get("teams")
	if not squads is Array or squads.size() != 2:
		return null
	for entry: Variant in squads:
		if not _is_team(entry):
			return null
		offer.teams.append(TeamData.from_dict(entry))
	if data.has("ground"):
		if not data["ground"] is Dictionary:
			return null
		offer.ground = GroundData.from_dict(data["ground"])
	if not _is_whole(data.get("seed")) or not _is_number(data.get("half")) \
			or not data.get("winner") is bool:
		return null
	offer.seed_value = int(data["seed"])
	offer.half_seconds = float(data["half"])
	offer.needs_winner = data["winner"]
	var numbers: Array[PackedInt32Array] = []
	for key: String in ["levels", "machines", "sides"]:
		var list: Variant = data.get(key)
		if not list is Array or list.size() > 2 * MatchSim.MAX_PEOPLE:
			return null
		var read := PackedInt32Array()
		for entry: Variant in list:
			if not _is_whole(entry):
				return null
			read.append(int(entry))
		numbers.append(read)
	offer.levels.assign(numbers[0])
	offer.machines = numbers[1]
	offer.sides = numbers[2]
	return offer if offer.problem() == "" else null


## True for bytes that are text and nothing else: well-formed UTF-8 without
## a zero. Asked before the engine reads them as text, because
## it logs an error for what is not.
static func is_text(bytes: PackedByteArray) -> bool:
	var more := 0
	var low := 0x80
	var high := 0xBF
	for byte in bytes:
		if more > 0:
			if byte < low or byte > high:
				return false
			more -= 1
			low = 0x80
			high = 0xBF
		elif byte == 0 or (byte >= 0x80 and byte < 0xC2) or byte > 0xF4:
			return false
		elif byte >= 0xF0:
			more = 3
			low = 0x90 if byte == 0xF0 else 0x80
			high = 0x8F if byte == 0xF4 else 0xBF
		elif byte >= 0xE0:
			more = 2
			low = 0xA0 if byte == 0xE0 else 0x80
			high = 0x9F if byte == 0xED else 0xBF
		elif byte >= 0xC2:
			more = 1
	return more == 0


## The match as this machine plays it. `slots` are the controls of the
## people who sit here, in their order; everybody at the other machine gets
## controls nobody at this one can press.
func make_setup(machine: int, slots: PackedStringArray) -> MatchSetup:
	var setup := MatchSetup.new(teams[0], teams[1])
	setup.ground = ground
	setup.seed_value = seed_value
	setup.half_seconds = half_seconds
	setup.needs_winner = needs_winner
	setup.levels.assign(levels)
	setup.title = "Network match"
	var people: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray()]
	var here := 0
	for person in machines.size():
		var prefix := "%s%d" % [REMOTE, person + 1]
		if machines[person] == machine:
			if here < slots.size():
				prefix = slots[here]
			here += 1
		people[sides[person]].append(prefix)
	for team in 2:
		setup.set_people(team, people[team])
	return setup


## Who plays, in words, as the machine with this number sees it.
func people_text(machine: int) -> String:
	var parts := PackedStringArray()
	for team in 2:
		var who := PackedStringArray()
		for person in machines.size():
			if sides[person] == team:
				who.append("you" if machines[person] == machine else "the other side")
		parts.append("%s: %s" % [teams[team].name,
				" and ".join(who) if not who.is_empty() else "the computer"])
	return "   ·   ".join(parts)


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


static func _is_whole(value: Variant) -> bool:
	return _is_number(value) and float(value) == floorf(float(value)) \
			and absf(float(value)) <= 0x7FFFFFFF


## True if a team can be made of this without a field of the wrong kind
## getting in the way.
static func _is_team(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: Variant in value:
		if key == "unlimited":
			if not value[key] is bool:
				return false
		elif key != "players" and not value[key] is String:
			return false
	var squad: Variant = value.get("players")
	if not squad is Array or squad.size() > MAX_SQUAD:
		return false
	for entry: Variant in squad:
		if not entry is Dictionary:
			return false
		for key: Variant in entry:
			if key == "name":
				if not entry[key] is String:
					return false
			elif key == "attributes":
				if not entry[key] is Dictionary:
					return false
				for rating: Variant in entry[key].values():
					if not _is_number(rating):
						return false
			elif not _is_whole(entry[key]) or float(entry[key]) < 0.0 or float(entry[key]) \
					> (PlayerLook.LAST if key == "look" else MAX_FIGURE):
				return false
	return true
