# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundWorld
extends Node3D
## A whole ground without a match on it: its light, its surroundings, its
## pitch and cage, and the stands of an empty lot, put together from the views
## of the match. The menus show such worlds: GroundPreview a ground from above,
## MenuStage one with players on it.
##
## `want` may be called whenever a value changes. What differs is built with
## the next `refresh`, and only that: another colour of the lines does not
## build the houses again.

## The least seconds between two times the surroundings are built.
const REST := 0.25
## What the visitors among the spectators wear.
const GUESTS := Color("d4ccbd")
## The parts of a ground (the groups of GroundData.FIELDS) that the pitch
## and its cage are built from. The stands are built from the group below,
## the surroundings from the others.
const CAGE_GROUPS: PackedStringArray = ["Pitch", "Cage"]
## The part that is built for those who watch.
const STANDS_GROUP := "Stands on an empty lot"
## The properties that change the light and nothing that is built.
const LIGHT_KEYS: PackedStringArray = ["time_of_day"]
## Those the floodlights and the scoreboard are built from, and those only they
## are.
const FIXTURE_KEYS: PackedStringArray = ["lights", "scoreboard", "stand_north", "setting"]
const ONLY_FIXTURES: PackedStringArray = ["lights", "scoreboard"]

enum Part { CAGE, AROUND, STANDS, FIXTURES }

## How often a ground was asked for, and how often something was built.
var requests := 0
var builds := 0
var lighting := MatchLighting.new()
var stadium := StadiumView.new()
var pitch_view := PitchView.new()
var stands := StandsView.new()
var spectators := SpectatorsView.new()
var floodlights := FloodlightsView.new()
var scoreboard := ScoreboardView.new()
## The colours the spectators wear: those of the home and the away team.
var shirts: Array[Color] = [Color("1f6fb2"), GUESTS]
## How many people watch, or -1 for as many as there is room for.
var crowd := -1
## The ground and the time of day asked for last, and whether something is
## still waiting to be built.
var wanted: GroundData
var time := -1
var pending := false

var _pitch := Pitch.new()
## The grounds whose cage, surroundings and stands are built, or null.
var _cage_of: GroundData
var _around_of: GroundData
var _stands_of: GroundData
var _fixtures_of: GroundData
## When the surroundings were built last, in milliseconds since the start.
var _built_at := -100000


func _init() -> void:
	for view: Node3D in [lighting, stadium, pitch_view, stands, spectators, floodlights,
			scoreboard]:
		add_child(view)


## Asks for this ground at a time of day as GroundData.Daytime counts it, or at
## the time it is usually played at. The ground is copied: changing it
## afterwards changes nothing here until it is asked for again.
func want(ground: GroundData, at_time := -1) -> void:
	requests += 1
	wanted = ground.copy() if ground != null else GroundData.new()
	time = at_time
	pending = true


## True once a ground has been built.
func is_built() -> bool:
	return _cage_of != null


## Builds what differs from what is asked for. The surroundings wait until
## they have rested, unless `at_once` is true.
func refresh(at_once: bool) -> void:
	if wanted == null:
		pending = false
		return
	if _cage_of == null or _differs(_cage_of, Part.CAGE):
		wanted.lay_out(_pitch)
		pitch_view.build(_pitch, wanted)
		_cage_of = wanted
		builds += 1
	var waits := false
	if _around_of == null or _differs(_around_of, Part.AROUND):
		var now := Time.get_ticks_msec()
		if at_once or now - _built_at >= int(REST * 1000.0):
			stadium.build(_pitch, wanted)
			_around_of = wanted
			_built_at = now
			builds += 1
		else:
			waits = true
	if _stands_of == null or _differs(_stands_of, Part.STANDS):
		stands.build(wanted, false)
		spectators.build(wanted, crowd, shirts, false)
		_stands_of = wanted
		builds += int(Seating.is_open(wanted))
	if _fixtures_of == null or _differs(_fixtures_of, Part.FIXTURES):
		floodlights.build(wanted)
		scoreboard.build(wanted)
		_fixtures_of = wanted
	stadium.clear_away(wanted)
	lighting.show_ground(wanted, time)
	for place: Node3D in [stadium, stands, spectators, scoreboard]:
		place.call(&"set_lights", lighting.lamps(), lighting.floodlights())
	floodlights.set_lights(lighting.lamps(), lighting.masts_on())
	pending = waits


## True if what is wanted differs from a ground in what this part is built from.
func _differs(shown: GroundData, part: Part) -> bool:
	for key in shown.differences(wanted):
		if part == Part.FIXTURES and FIXTURE_KEYS.has(key):
			return true
		if LIGHT_KEYS.has(key) or part == Part.FIXTURES or ONLY_FIXTURES.has(key):
			continue
		var group: String = GroundData.field(key).get("group", "")
		var of := Part.AROUND
		if CAGE_GROUPS.has(group):
			of = Part.CAGE
		elif group == STANDS_GROUP:
			of = Part.STANDS
		# The boards of the cage are edged in the paint of the place, the
		# stands are painted like the boards, and only an empty lot has any.
		if of == part or (key == "accent" and part != Part.AROUND) \
				or (part == Part.STANDS and key in ["board_colour", "setting", "details"]):
			return true
	return false
