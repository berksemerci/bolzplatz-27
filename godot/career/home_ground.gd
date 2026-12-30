# SPDX-License-Identifier: GPL-2.0-or-later
class_name HomeGround
extends RefCounted
## The ground of the person's team in a career. It starts as an empty lot:
## two rubbish bins for a goal, rutted earth, lines scraped with a heel and
## nothing around it. Every part of it can be built up in small steps, and
## what has been built stays.
##
## A part has reached a step, counted from 0. Whoever wants to build says
## for every part which step it is to reach: `cost` is what that takes,
## `problem` what stands in the way, `build` does it. Any number of steps and
## parts can be built in one go, and what one of them needs may be another.
## A list of steps may be shorter than there are parts: the rest stays as it is.
##
## The ground knows nothing of money: that is Career.build().

enum Part { GOALS, SURFACE, LINES, BOARDS, FENCE, BENCHES, STAND_NORTH, STAND_EAST,
		STAND_SOUTH, STAND_WEST, CORNER_NORTH_EAST, CORNER_SOUTH_EAST, CORNER_SOUTH_WEST,
		CORNER_NORTH_WEST, FLOODLIGHTS, SCOREBOARD }
## What the pitch is laid with once asphalt is not good enough any more. It
## is chosen when the first of the two steps is built, and stays.
enum Floor { COURT, TURF }

## For every part what it is called, what it is before anything was built,
## and its steps: what each is called and what it costs. The stands along the
## touchlines have twice the room of those behind the goals. The corners cost a
## little less than any of them.
const PARTS: Array[Dictionary] = [
	{"key": "goals", "name": "Goals", "start": "Rubbish bins", "steps": [
			["Old planks", 60], ["Braced timber", 90], ["Planed timber", 130],
			["Rusty steel", 300], ["Painted steel", 450], ["Galvanised steel", 650],
			["Patched nets", 200], ["Full nets", 300], ["Strong nets", 450]]},
	{"key": "surface", "name": "Surface", "start": "Rutted earth", "steps": [
			["Levelled earth", 80], ["Packed earth", 140], ["Patched asphalt", 500],
			["Smooth asphalt", 800], ["", 1000], ["", 1500]]},
	{"key": "lines", "name": "Lines", "start": "Scraped", "steps": [
			["Rope", 20], ["Chalk", 60], ["Paint", 150]]},
	{"key": "boards", "name": "Boards", "start": "None", "steps": [
			["Loose boards", 80], ["Braced boards", 120], ["Solid boards", 180]]},
	{"key": "fence", "name": "Fence", "start": "None", "steps": [
			["Low fence", 300], ["High fence", 450], ["Full cage", 600]]},
	{"key": "benches", "name": "Benches", "start": "None", "steps": [
			["On one side", 50], ["On both sides", 90], ["In every corner", 180]]},
	{"key": "stand_north", "name": "North stand", "start": "None", "steps": [
			["One tier", 480], ["Two tiers", 1400], ["Three tiers", 2800]]},
	{"key": "stand_east", "name": "East stand", "start": "None", "steps": [
			["One tier", 280], ["Two tiers", 850], ["Three tiers", 1600]]},
	{"key": "stand_south", "name": "South stand", "start": "None", "steps": [
			["One tier", 480], ["Two tiers", 1400], ["Three tiers", 2800]]},
	{"key": "stand_west", "name": "West stand", "start": "None", "steps": [
			["One tier", 280], ["Two tiers", 850], ["Three tiers", 1600]]},
	{"key": "corner_north_east", "name": "North-east corner", "start": "None", "steps": [
			["One tier", 240], ["Two tiers", 800], ["Three tiers", 1500]]},
	{"key": "corner_south_east", "name": "South-east corner", "start": "None", "steps": [
			["One tier", 240], ["Two tiers", 800], ["Three tiers", 1500]]},
	{"key": "corner_south_west", "name": "South-west corner", "start": "None", "steps": [
			["One tier", 240], ["Two tiers", 800], ["Three tiers", 1500]]},
	{"key": "corner_north_west", "name": "North-west corner", "start": "None", "steps": [
			["One tier", 240], ["Two tiers", 800], ["Three tiers", 1500]]},
	{"key": "floodlights", "name": "Floodlights", "start": "None", "steps": [
			["One light", 250], ["Two lights", 350], ["Three lights", 450], ["Four lights", 550],
			["Strong lamps", 600], ["Stadium lamps", 900]]},
	{"key": "scoreboard", "name": "Scoreboard", "start": "None", "steps": [
			["Chalkboard", 40], ["Flip numbers", 300], ["Lit scoreboard", 1200]]},
]
const FLOOR_KEYS: PackedStringArray = ["court", "turf"]
const FLOOR_NAMES: PackedStringArray = ["Hard court", "Artificial turf"]
## The names of the last two steps of the surface, for each floor.
const FLOOR_STEPS: Array[Array] = [
	["Second-hand court", "New court"], ["Second-hand turf", "New turf"]]
## The step from which on the surface is one of the floors above.
const FLOOR_FROM := 5
## A fence stands on boards that hold it.
const FENCE_NEEDS := 3
const NEEDS_BOARDS := "A fence needs solid boards to stand on."
## The stands, by Seating.Stand.
const STANDS: Array[Part] = [
	Part.STAND_NORTH, Part.STAND_EAST, Part.STAND_SOUTH, Part.STAND_WEST]
## Nobody builds a stand before there are benches everywhere.
const STAND_NEEDS := 3
const NEEDS_BENCHES := "A stand needs benches in every corner first."
## The corner stands, by Seating.Quarter.
const CORNERS: Array[Part] = [Part.CORNER_NORTH_EAST, Part.CORNER_SOUTH_EAST,
	Part.CORNER_SOUTH_WEST, Part.CORNER_NORTH_WEST]
const NEEDS_NEIGHBOURS := "A corner needs the stands on both its sides first."
const TOO_HIGH := "A corner can be no higher than the stands on both its sides."
## So many floodlights it takes to play in the evening, and at night.
const EVENING_NEEDS := 2
const NIGHT_NEEDS := 4
const NOTHING := "Nothing is picked."
## How much of the room there is fills up at an empty lot, and what every
## step of a part adds to that. Seats are no reason to come.
const APPEAL := 0.35
const APPEAL_OF: Array[float] = [0.022, 0.035, 0.01, 0.01, 0.01, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.015, 0.015]
const ID := "home-ground"

const GOALS: Array[GroundData.Goals] = [
	GroundData.Goals.BINS, GroundData.Goals.OLD_PLANKS, GroundData.Goals.BRACED_TIMBER,
	GroundData.Goals.PLANED_TIMBER, GroundData.Goals.RUSTY, GroundData.Goals.STEEL,
	GroundData.Goals.GALVANISED]
## The nets of the three steps after the last of these goals.
const NETS: Array[GroundData.Nets] = [
	GroundData.Nets.PATCHED, GroundData.Nets.FULL, GroundData.Nets.STRONG]
const SURFACES: Array[GroundData.PitchSurface] = [
	GroundData.PitchSurface.EARTH, GroundData.PitchSurface.LEVELLED,
	GroundData.PitchSurface.PACKED, GroundData.PitchSurface.PATCHED,
	GroundData.PitchSurface.ASPHALT]
const LINES: Array[GroundData.Lines] = [
	GroundData.Lines.SCRAPED, GroundData.Lines.ROPE, GroundData.Lines.CHALK,
	GroundData.Lines.PAINT]
const LINE_COLOURS: Array[Color] = [
	Color("d8c49a"), Color("dccba0"), Color("f4f1e8"), Color("f5f5f2")]
const BOARDS: Array[GroundData.Enclosure] = [
	GroundData.Enclosure.OPEN, GroundData.Enclosure.LOOSE_BOARDS,
	GroundData.Enclosure.BRACED_BOARDS, GroundData.Enclosure.SOLID_BOARDS]
const FENCES: Array[GroundData.Enclosure] = [
	GroundData.Enclosure.LOW_FENCE, GroundData.Enclosure.HIGH_FENCE,
	GroundData.Enclosure.CAGE]

## The step every part has reached, by Part.
var steps: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var floor := Floor.COURT
## The shape of all the corner stands. It is chosen when the first of them is
## built, and stays.
var corners := Seating.Shape.ANGULAR
## The steps as they were when a match was last played here.
var seen: Array[int] = steps.duplicate()


static func step_count(part: Part) -> int:
	return (PARTS[part]["steps"] as Array).size()


## What a part is at a step, 0 for before anything was built.
static func step_name(part: Part, step: int, on_floor := Floor.COURT) -> String:
	if step <= 0:
		return PARTS[part]["start"]
	if part == Part.SURFACE and step >= FLOOR_FROM:
		return FLOOR_STEPS[on_floor][mini(step - FLOOR_FROM, 1)]
	return PARTS[part]["steps"][mini(step, step_count(part)) - 1][0]


## What it costs to get from the step before to this one.
static func price(part: Part, step: int) -> int:
	return PARTS[part]["steps"][step - 1][1]


## How many steps have been built, and how many there are.
func built() -> int:
	var count := 0
	for step in steps:
		count += step
	return count


static func all_steps() -> int:
	var count := 0
	for part in PARTS.size():
		count += step_count(part as Part)
	return count


func is_complete() -> bool:
	return built() == all_steps()


## What it costs to bring every part to the step `wanted` gives for it. Parts
## that are there already cost nothing.
func cost(wanted: Array[int]) -> int:
	var sum := 0
	for part in mini(steps.size(), wanted.size()):
		for step in range(steps[part] + 1, wanted[part] + 1):
			sum += price(part as Part, step)
	return sum


## The cheapest step that could be built next, or 0 if the ground is
## complete.
func cheapest() -> int:
	var least := 0
	for part in steps.size():
		if steps[part] >= step_count(part as Part) \
				or (part == Part.FENCE and steps[Part.BOARDS] < FENCE_NEEDS) \
				or (STANDS.has(part) and steps[Part.BENCHES] < STAND_NEEDS) \
				or (CORNERS.has(part) and steps[part] >= _held(steps, CORNERS.find(part))):
			continue
		var next := price(part as Part, steps[part] + 1)
		if least == 0 or next < least:
			least = next
	return least


## Why the parts cannot be brought to these steps, in a sentence, or "".
func problem(wanted: Array[int]) -> String:
	if wanted.size() > steps.size():
		return NOTHING
	var some := false
	for part in wanted.size():
		if wanted[part] < steps[part] or wanted[part] > step_count(part as Part):
			return NOTHING
		some = some or wanted[part] > steps[part]
	if not some:
		return NOTHING
	var all := _all_of(wanted)
	if all[Part.FENCE] > 0 and all[Part.BOARDS] < FENCE_NEEDS:
		return NEEDS_BOARDS
	for stand in STANDS:
		if all[stand] > 0 and all[Part.BENCHES] < STAND_NEEDS:
			return NEEDS_BENCHES
	for corner in CORNERS.size():
		var held := _held(all, corner)
		if all[CORNERS[corner]] > held:
			return NEEDS_NEIGHBOURS if held == 0 else TOO_HIGH
	return ""


## True as long as it can be chosen what the pitch is laid with last.
func is_floor_open() -> bool:
	return steps[Part.SURFACE] < FLOOR_FROM


## True as long as the shape of the corner stands can be chosen.
func is_shape_open() -> bool:
	return CORNERS.all(func(part: Part) -> bool: return steps[part] == 0)


## Brings every part to the step `wanted` gives for it. Returns false, and
## changes nothing, if something stands in the way.
func build(wanted: Array[int], on_floor := Floor.COURT,
		shape := Seating.Shape.ANGULAR) -> bool:
	if problem(wanted) != "":
		return false
	if is_floor_open():
		floor = on_floor
	if is_shape_open():
		corners = shape
	steps = _all_of(wanted)
	return true


## The same ground with every part at the step `wanted` gives for it, to
## look at before it is paid for. Nothing stands in the way here.
func preview(wanted: Array[int], on_floor := Floor.COURT,
		shape := Seating.Shape.ANGULAR) -> HomeGround:
	var other := HomeGround.new()
	other.steps = _all_of(wanted)
	other.floor = on_floor if is_floor_open() else floor
	other.corners = shape if is_shape_open() else corners
	return other


## The parts that have been built up since a match was last played here, the
## dearest first.
func fresh() -> Array[Part]:
	var parts: Array[Part] = []
	var worth := {}
	for part in steps.size():
		if steps[part] > seen[part]:
			parts.append(part)
			worth[part] = price(part as Part, steps[part])
	parts.sort_custom(func(a: Part, b: Part) -> bool:
		return worth[a] > worth[b] or (worth[a] == worth[b] and a < b))
	return parts


## How much of the room there is fills up, from 0 to 1.
func appeal() -> float:
	var share := APPEAL
	for part in steps.size():
		share += APPEAL_OF[part] * steps[part]
	return minf(share, 1.0)


## How many people can watch.
func capacity() -> int:
	return Seating.capacity(ground())


## The times of day a match can be played at here, as GroundData.Daytime counts
## them. Without light it is over before dusk.
func times() -> Array[GroundData.Daytime]:
	var found: Array[GroundData.Daytime] = [GroundData.Daytime.DAY]
	if steps[Part.FLOODLIGHTS] >= EVENING_NEEDS:
		found.append(GroundData.Daytime.EVENING)
	if steps[Part.FLOODLIGHTS] >= NIGHT_NEEDS:
		found.append(GroundData.Daytime.NIGHT)
	return found


## When the match of a matchday is played: at one after the other of the times
## there are. There is a match at home about every other matchday.
func time_on(day: int) -> GroundData.Daytime:
	var possible := times()
	return possible[possible.size() - 1 - (day / 2) % possible.size()]


## The ground a match is played at, in the colours of a team.
func ground(team: TeamData = null) -> GroundData:
	var made := GroundDatabase.new().find(GroundDatabase.LOT_ID).copy(ID)
	var goal := steps[Part.GOALS]
	made.goals = GOALS[mini(goal, GOALS.size() - 1)]
	made.nets = NETS[goal - GOALS.size()] if goal >= GOALS.size() else GroundData.Nets.NONE
	made.goal_colour = Color("f5f5f2")
	_lay_floor(made)
	made.lines = LINES[steps[Part.LINES]]
	made.line_colour = LINE_COLOURS[steps[Part.LINES]]
	made.enclosure = BOARDS[steps[Part.BOARDS]]
	if steps[Part.FENCE] > 0:
		made.enclosure = FENCES[steps[Part.FENCE] - 1]
	made.side_benches = steps[Part.BENCHES]
	for stand in STANDS.size():
		made.set(Seating.SIDE_KEYS[stand], steps[STANDS[stand]])
	for corner in CORNERS.size():
		made.set(Seating.CORNER_KEYS[corner], steps[CORNERS[corner]])
	made.corner_shape = corners
	made.lights = steps[Part.FLOODLIGHTS]
	made.scoreboard = steps[Part.SCOREBOARD]
	made.fence_colour = Color("2e6b4f")
	made.wire_colour = Color("8b8f94")
	made.board_colour = Color("d4ccbd")
	if team != null:
		made.board_colour = team.shirt
	return made


func to_dict() -> Dictionary:
	var values := {"floor": FLOOR_KEYS[floor],
			"corners": GroundData.CORNER_SHAPE_KEYS[corners], "seen": seen}
	for part in steps.size():
		values[PARTS[part]["key"]] = steps[part]
	return values


## A ground as it was saved. A career from before there were grounds gets an
## empty lot, and steps that do not exist are brought back to ones that do.
static func from_dict(values: Dictionary) -> HomeGround:
	var made := HomeGround.new()
	made.floor = maxi(FLOOR_KEYS.find(SavedValues.text(values, "floor")), 0) as Floor
	made.corners = maxi(GroundData.CORNER_SHAPE_KEYS.find(
			SavedValues.text(values, "corners")), 0) as Seating.Shape
	for part in made.steps.size():
		made.steps[part] = clampi(SavedValues.whole(values, PARTS[part]["key"]), 0,
				step_count(part as Part))
	if made.steps[Part.BOARDS] < FENCE_NEEDS:
		made.steps[Part.FENCE] = 0
	if made.steps[Part.BENCHES] < STAND_NEEDS:
		for stand in STANDS:
			made.steps[stand] = 0
	for corner in CORNERS.size():
		made.steps[CORNERS[corner]] = mini(made.steps[CORNERS[corner]], _held(made.steps, corner))
	made.seen = made.steps.duplicate()
	var was: Variant = values.get("seen")
	if was is Array:
		# There are more parts now than when an older career was saved.
		for part in mini(was.size(), made.seen.size()):
			if was[part] is float or was[part] is int:
				made.seen[part] = clampi(int(was[part]), 0, made.steps[part])
	return made


## The steps of all parts, with those `wanted` says nothing of as they are.
func _all_of(wanted: Array[int]) -> Array[int]:
	var all := steps.duplicate()
	for part in wanted.size():
		all[part] = wanted[part]
	return all


## How many tiers the stands beside a corner can hold.
static func _held(all: Array[int], corner: int) -> int:
	var sides := Seating.sides_of(corner as Seating.Quarter)
	return mini(all[STANDS[sides[0]]], all[STANDS[sides[1]]])


func _lay_floor(made: GroundData) -> void:
	var step := steps[Part.SURFACE]
	made.pattern = GroundData.Pattern.PLAIN
	if step < FLOOR_FROM:
		made.surface = SURFACES[step]
		var look: Array = GroundData.SURFACE_LOOKS[made.surface][0]
		made.colour = Color.html(look[0])
		made.second_colour = Color.html(look[1])
		made.wear = 0.15 if made.surface == GroundData.PitchSurface.ASPHALT else 0.7
		return
	var is_new := step > FLOOR_FROM
	made.wear = 0.1 if is_new else 0.8
	if floor == Floor.COURT:
		made.surface = GroundData.PitchSurface.COURT
		made.colour = Color("2c506d") if is_new else Color("4b7862")
		made.second_colour = Color("3b6650")
		made.pattern = GroundData.Pattern.AREAS if is_new else GroundData.Pattern.PLAIN
	else:
		made.surface = GroundData.PitchSurface.TURF
		made.colour = Color("3f7d38") if is_new else Color("527d3f")
		made.second_colour = Color("366f31") if is_new else Color("4a7339")
		made.pattern = GroundData.Pattern.ACROSS if is_new else GroundData.Pattern.PLAIN
