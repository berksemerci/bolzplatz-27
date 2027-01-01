# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchSetup
extends RefCounted
## Everything that is decided before a match starts: who plays whom, who
## holds the controls, how long it lasts.

## Shirt colours a goalkeeper may wear. Each of the two gets the first one
## that neither team's outfield players nor the other goalkeeper wears.
const KEEPER_SHIRTS: Array[Color] = [
	Color("e6e629"), Color("ff8a1f"), Color("39b8ff"), Color("d63fd6"), Color("2ad16b"),
	Color("8a8a94")]
const KEEPER_SHORTS := Color("1a1a1f")

## The home team and the away team. The home team attacks to the right first.
var teams: Array[TeamData] = []
## For each team the prefix of the input actions of the person who plays it
## ("p1" or "p2"), or "" if the computer does.
var controls: Array[String] = ["", ""]
## For each team the prefixes of the people who play it together with the
## one in `controls`: its second, third and fourth person. `people` and
## `set_people` read and write both.
var more_controls: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray()]
## How well the computer plays each team: a TeamBrain.Level, from 0
## (beginner) to 4 (expert); 2 is normal. It also plays the team-mates of a
## person at this level.
var levels: Array[int] = [2, 2]
## Real seconds of play per half.
var half_seconds := 150.0
## The random seed of the match, or -1 for a different match every time.
var seed_value := -1
## What kind of match it is, for the screen before kick-off.
var title := "Friendly"
## True for a match that may not end level, as in a cup: extra time and
## penalties follow if it is level after two halves.
var needs_winner := false
## Where the match is played, or null for the home team's ground.
var ground: GroundData
## How many people watch, or -1 for as many as the ground has room for (see
## Seating.capacity).
var crowd := -1
## What is new at the ground since the last match there, for the camera to
## show before the kick-off: stops of a GroundTour.
var news: Array[Dictionary] = []
## What is new behind its stands, for the camera to pass as the teams come in.
var news_outside := ""
## True if the teams are seen coming in before the kick-off, at a ground that
## has room around it for that (see MatchEntrance).
var entrance := false
## The time of day as GroundData.Daytime counts it, or -1 for the time the
## ground is usually played at.
var time_of_day := -1
## The weather it is played in. Only a season has any other than fine weather.
var weather := Weather.Kind.CLEAR


func _init(home: TeamData = null, away: TeamData = null) -> void:
	if home != null and away != null:
		teams = [home, away]


## A match between the first two teams of the database, for when nothing
## else was chosen.
static func friendly(database: TeamDatabase) -> MatchSetup:
	return MatchSetup.new(database.teams[0], database.teams[1])


func is_human(team: int) -> bool:
	return controls[team] != ""


## The ground the match is played at: the one that was chosen, or else the
## home team's. Never null.
func place(database: GroundDatabase) -> GroundData:
	if ground != null:
		return ground
	return database.home_of(teams[0] if not teams.is_empty() else null)


## The time of day the match is played at, as GroundData.Daytime counts it.
func time_at(where: GroundData) -> int:
	if time_of_day >= 0 and time_of_day < GroundData.TIME_KEYS.size():
		return time_of_day
	return where.time_of_day


## The prefixes of everybody who plays `team`, by seat: the person in
## `controls` sits on seat 0 of the simulation, the others on the seats after
## it (see MatchSim.set_person). Empty if the computer plays the team.
func people(team: int) -> PackedStringArray:
	var prefixes := PackedStringArray()
	if is_human(team):
		prefixes.append(controls[team])
		for prefix in more_controls[team]:
			if prefix != "" and not prefixes.has(prefix) \
					and prefixes.size() < MatchSim.MAX_PEOPLE:
				prefixes.append(prefix)
	return prefixes


## Says who plays `team`: up to four prefixes, the first person first, or
## none to leave the team to the computer.
func set_people(team: int, prefixes: PackedStringArray) -> void:
	controls[team] = prefixes[0] if not prefixes.is_empty() else ""
	more_controls[team] = prefixes.slice(1)


## The prefix for a person who joins `team` while the match is played: "p1"
## first for the home team and "p2" first for the away team, then whichever
## of the four nobody plays with, or "" if all are taken.
func free_slot(team: int) -> String:
	var taken := people(0) + people(1)
	for prefix: String in [["p1", "p2"], ["p2", "p1"]][team] + ["p3", "p4"]:
		if not taken.has(prefix):
			return prefix
	return ""


## The match, ready for its first tick: the players have the ratings of the
## six who play for each team.
func create_sim() -> MatchSim:
	var sim := MatchSim.new(seed_value if seed_value >= 0 else randi())
	if ground != null:
		ground.lay_out(sim.pitch, weather)
	else:
		sim.pitch.surface = sim.pitch.surface.in_weather(weather)
	sim.half_seconds = half_seconds
	sim.needs_winner = needs_winner
	sim.extra_half_seconds = half_seconds / 3.0
	for team in 2:
		sim.set_formation(team, teams[team].formation)
		var six := teams[team].line_up()
		for slot in mini(six.size(), MatchSim.TEAM_SIZE):
			sim.players[team * MatchSim.TEAM_SIZE + slot].attributes = six[slot].attributes.copy()
		sim.set_human(team, is_human(team))
		sim.brains[team].set_level(
				clampi(levels[team], 0, TeamBrain.Level.size() - 1) as TeamBrain.Level)
		for seat in range(1, people(team).size()):
			sim.set_person(team, seat, true)
	return sim


## What the teams wear: for each team a dictionary with "shirt", "shorts",
## "socks", "keeper_shirt" and "keeper_shorts". If the shirts look too much
## alike, the away team changes into its second kit; if that does not help,
## the home team does.
func kits() -> Array[Dictionary]:
	var home := teams[0].kit()
	var away := teams[1].kit()
	var widest := -1.0
	for choice: Array in [[false, false], [false, true], [true, false], [true, true]]:
		var first := teams[0].kit(choice[0])
		var second := teams[1].kit(choice[1])
		var distance := TeamData.colour_distance(first[0], second[0])
		if distance > widest:
			widest = distance
			home = first
			away = second
		if distance >= TeamData.KIT_CLASH:
			break
	var result: Array[Dictionary] = []
	var taken: Array[Color] = [home[0], away[0]]
	for colours: Array[Color] in [home, away]:
		var keeper := KEEPER_SHIRTS[0]
		for candidate in KEEPER_SHIRTS:
			var free := true
			for other in taken:
				if TeamData.colour_distance(candidate, other) < TeamData.KIT_CLASH:
					free = false
			if free:
				keeper = candidate
				break
		taken.append(keeper)
		result.append({"shirt": colours[0], "shorts": colours[1], "socks": colours[2],
				"keeper_shirt": keeper, "keeper_shorts": KEEPER_SHORTS})
	return result
