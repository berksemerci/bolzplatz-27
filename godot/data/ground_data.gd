# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundData
extends RefCounted
## A ground: what the place a match is played at looks like. The pitch and
## its goals have the same size everywhere (see Pitch); a ground says what they
## are made of, what stands around them and in what light it is usually seen.
##
## Three things change how a match is played, for both teams alike: what is
## under the ball, what the goals are, and what keeps the ball in. `lay_out`
## tells the pitch of a match about them.
##
## A new GroundData is the ground the game has always had: striped turf in a
## grey cage between blocks of flats.

enum PitchSurface { TURF, MEADOW, COURT, ASPHALT, ASH, EARTH, LEVELLED, PACKED, PATCHED }
enum Pattern { PLAIN, ACROSS, ALONG, CHECKS, AREAS }
## What the goals are: painted steel, two rubbish bins each, or one of the
## frames somebody without much money puts up.
enum Goals { STEEL, BINS, OLD_PLANKS, BRACED_TIMBER, PLANED_TIMBER, RUSTY, GALVANISED }
## What hangs in a goal of steel. Bins and timber never have a net.
enum Nets { FULL, NONE, PATCHED, STRONG }
## How the lines were made: painted, scraped with a heel, laid out with rope,
## or strewn with chalk.
enum Lines { PAINT, SCRAPED, ROPE, CHALK }
## What keeps the ball in: the cage, nothing at all, boards alone, or boards
## with a fence on them that is not as high as that of the cage.
enum Enclosure { CAGE, OPEN, LOOSE_BOARDS, BRACED_BOARDS, SOLID_BOARDS, LOW_FENCE, HIGH_FENCE }
enum Setting { FLATS, TERRACES, PARK, HARBOUR, CANAL, YARD, DEPOT, SCHOOL, GARDENS, UNDERPASS,
		ROOFTOP, MARKET, LOT }
enum Houses { PASTEL, BRICK, CONCRETE, WARM, BRIGHT, WHITE }
enum Landmark { NONE, CHIMNEYS, GAS_HOLDER, WINDMILL, CRANE, WATER_TOWER, CLOCK_TOWER }
enum Trees { GREEN, AUTUMN, BLOSSOM, FIRS }
## In the order of MatchLighting.TimeOfDay.
enum Daytime { DAY, EVENING, NIGHT }

## The kinds of value a ground is made of: one of a few named values, a
## colour, an amount from little to much, a switch, or a whole number.
enum Kind { CHOICE, COLOUR, AMOUNT, SWITCH, NUMBER }

## How high each enclosure is, in metres, and how much of its speed a ball
## keeps that strikes it.
const ENCLOSURE_HEIGHTS: Array[float] = [4.0, 0.0, 0.4, 0.5, 0.5, 1.5, 2.6]
const ENCLOSURE_BOUNCE: Array[float] = [0.45, 0.0, 0.25, 0.35, 0.45, 0.45, 0.45]
## The fences of the back gardens behind an empty lot (blender/lot/layout.py).
const LOT_GARDENS := AABB(Vector3(-29.6, 0.0, -26.0), Vector3(50.2, 1.7, 0.4))
## So many floodlights it takes on an empty lot to play in the evening, and at
## night.
const EVENING_NEEDS := 2
const NIGHT_NEEDS := 4

const SURFACE_KEYS: PackedStringArray = ["turf", "meadow", "court", "asphalt", "ash", "earth",
	"levelled", "packed", "patched"]
const SURFACE_NAMES: PackedStringArray = [
	"Artificial turf", "Meadow", "Hard court", "Asphalt", "Red ash", "Bare earth",
	"Levelled earth", "Packed earth", "Patched asphalt"]
const GOALS_KEYS: PackedStringArray = [
	"steel", "bins", "old-planks", "braced-timber", "planed-timber", "rusty", "galvanised"]
const GOALS_NAMES: PackedStringArray = [
	"Painted steel", "Rubbish bins", "Old planks", "Braced timber", "Planed timber",
	"Rusty steel", "Galvanised steel"]
const NETS_KEYS: PackedStringArray = ["full", "none", "patched", "strong"]
const NETS_NAMES: PackedStringArray = ["Full", "None", "Patched", "Strong"]
const LINES_KEYS: PackedStringArray = ["paint", "scraped", "rope", "chalk"]
const LINES_NAMES: PackedStringArray = ["Painted", "Scraped", "Rope", "Chalk"]
const ENCLOSURE_KEYS: PackedStringArray = [
	"cage", "open", "loose-boards", "braced-boards", "solid-boards", "low-fence", "high-fence"]
const ENCLOSURE_NAMES: PackedStringArray = [
	"Cage", "None", "Loose boards", "Braced boards", "Solid boards", "Low fence", "High fence"]
const PATTERN_KEYS: PackedStringArray = ["plain", "across", "along", "checks", "areas"]
const PATTERN_NAMES: PackedStringArray = [
	"Plain", "Stripes across", "Stripes along", "Checks", "Painted areas"]
const SETTING_KEYS: PackedStringArray = [
	"flats", "terraces", "park", "harbour", "canal", "yard", "depot", "school", "gardens",
	"underpass", "rooftop", "market", "lot"]
const SETTING_NAMES: PackedStringArray = [
	"Blocks of flats", "Terraced houses", "Park", "Harbour", "Canal", "Works yard",
	"Tram depot", "Schoolyard", "Allotments", "Underpass", "Rooftop", "Market square", "Empty lot"]
const HOUSES_KEYS: PackedStringArray = ["pastel", "brick", "concrete", "warm", "bright", "white"]
const HOUSES_NAMES: PackedStringArray = [
	"Pastel", "Brick", "Concrete", "Warm", "Bright", "Whitewashed"]
const LANDMARK_KEYS: PackedStringArray = [
	"none", "chimneys", "gas-holder", "windmill", "crane", "water-tower", "clock-tower"]
const LANDMARK_NAMES: PackedStringArray = [
	"None", "Chimneys", "Gas holder", "Windmill", "Crane", "Water tower", "Clock tower"]
const TREES_KEYS: PackedStringArray = ["green", "autumn", "blossom", "firs"]
const TREES_NAMES: PackedStringArray = ["In leaf", "Autumn", "In blossom", "Firs"]
const CORNER_SHAPE_KEYS: PackedStringArray = ["angular", "round"]
const CORNER_SHAPE_NAMES: PackedStringArray = ["Angular", "Round"]
const TIME_KEYS: PackedStringArray = ["day", "evening", "night"]
const TIME_NAMES: PackedStringArray = ["Day", "Evening", "Night"]

const MAX_NAME_LENGTH := 32
const SEEDS := 999

## Everything that makes a ground, in the order an editor shows it: the name
## of the property, what a person reads, the part of the place it belongs to
## ("Pitch", "Cage", "Around", "Light" or the stands), its kind, and for a
## choice the values as they are written in a file ("keys") and as they are
## read ("names"), for an amount or a number its range.
const FIELDS: Array[Dictionary] = [
	{"key": "surface", "label": "Surface", "group": "Pitch", "kind": Kind.CHOICE,
			"keys": SURFACE_KEYS, "names": SURFACE_NAMES},
	{"key": "colour", "label": "Colour", "group": "Pitch", "kind": Kind.COLOUR},
	{"key": "second_colour", "label": "Second colour", "group": "Pitch", "kind": Kind.COLOUR},
	{"key": "pattern", "label": "Pattern", "group": "Pitch", "kind": Kind.CHOICE,
			"keys": PATTERN_KEYS, "names": PATTERN_NAMES},
	{"key": "stripe_width", "label": "Width of a stripe", "group": "Pitch", "kind": Kind.AMOUNT,
			"low": 1.0, "high": 8.0, "step": 0.5},
	{"key": "wear", "label": "Wear", "group": "Pitch", "kind": Kind.AMOUNT,
			"low": 0.0, "high": 1.0, "step": 0.05},
	{"key": "lines", "label": "Lines", "group": "Pitch", "kind": Kind.CHOICE,
			"keys": LINES_KEYS, "names": LINES_NAMES},
	{"key": "line_colour", "label": "Colour of the lines", "group": "Pitch",
			"kind": Kind.COLOUR},
	{"key": "goals", "label": "Goals", "group": "Cage", "kind": Kind.CHOICE,
			"keys": GOALS_KEYS, "names": GOALS_NAMES},
	{"key": "nets", "label": "Nets", "group": "Cage", "kind": Kind.CHOICE,
			"keys": NETS_KEYS, "names": NETS_NAMES},
	{"key": "enclosure", "label": "Fence", "group": "Cage", "kind": Kind.CHOICE,
			"keys": ENCLOSURE_KEYS, "names": ENCLOSURE_NAMES},
	{"key": "goal_colour", "label": "Paint of the goals", "group": "Cage", "kind": Kind.COLOUR},
	{"key": "fence_colour", "label": "Fence posts", "group": "Cage", "kind": Kind.COLOUR},
	{"key": "wire_colour", "label": "Fence wire", "group": "Cage", "kind": Kind.COLOUR},
	{"key": "board_colour", "label": "Boards", "group": "Cage", "kind": Kind.COLOUR},
	{"key": "setting", "label": "Surroundings", "group": "Around", "kind": Kind.CHOICE,
			"keys": SETTING_KEYS, "names": SETTING_NAMES},
	{"key": "houses", "label": "Houses", "group": "Around", "kind": Kind.CHOICE,
			"keys": HOUSES_KEYS, "names": HOUSES_NAMES},
	{"key": "accent", "label": "Paint", "group": "Around", "kind": Kind.COLOUR},
	{"key": "landmark", "label": "Landmark", "group": "Around", "kind": Kind.CHOICE,
			"keys": LANDMARK_KEYS, "names": LANDMARK_NAMES},
	{"key": "tree_kind", "label": "Trees", "group": "Around", "kind": Kind.CHOICE,
			"keys": TREES_KEYS, "names": TREES_NAMES},
	{"key": "trees", "label": "How many trees", "group": "Around", "kind": Kind.AMOUNT,
			"low": 0.0, "high": 1.0, "step": 0.05},
	{"key": "cars", "label": "How many cars", "group": "Around", "kind": Kind.AMOUNT,
			"low": 0.0, "high": 1.0, "step": 0.05},
	{"key": "benches", "label": "Benches and bicycles", "group": "Around", "kind": Kind.AMOUNT,
			"low": 0.0, "high": 1.0, "step": 0.05},
	{"key": "masts", "label": "Floodlight masts", "group": "Around", "kind": Kind.SWITCH},
	{"key": "side_benches", "label": "Benches at the pitch", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "stand_north", "label": "North stand", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "stand_east", "label": "East stand", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "stand_south", "label": "South stand", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "stand_west", "label": "West stand", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "corner_north_east", "label": "North-east corner", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "corner_south_east", "label": "South-east corner", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "corner_south_west", "label": "South-west corner", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "corner_north_west", "label": "North-west corner", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "corner_shape", "label": "Shape of the corners", "group": "Stands on an empty lot",
			"kind": Kind.CHOICE, "keys": CORNER_SHAPE_KEYS, "names": CORNER_SHAPE_NAMES},
	{"key": "kiosk", "label": "Kiosk", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "adverts", "label": "Advertising boards", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 4},
	{"key": "lights", "label": "Floodlights", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 6},
	{"key": "scoreboard", "label": "Scoreboard", "group": "Stands on an empty lot",
			"kind": Kind.NUMBER, "low": 0, "high": 3},
	{"key": "time_of_day", "label": "Usually played by", "group": "Light", "kind": Kind.CHOICE,
			"keys": TIME_KEYS, "names": TIME_NAMES},
	{"key": "details", "label": "Details", "group": "Light", "kind": Kind.NUMBER,
			"low": 1, "high": SEEDS},
]

## Colours to pick from, for an editor that offers swatches: chalk and
## steel, greens, blues, purples, reds and browns, yellows and sands.
const PALETTE: Array[Color] = [
	Color("f5f5f2"), Color("f4f1e8"), Color("d4ccbd"), Color("b8c4cc"), Color("bdb9ac"),
	Color("8b8f94"), Color("5a5e66"), Color("3b3e45"), Color("33404a"), Color("1e2024"),
	Color("5c9947"), Color("4f8a40"), Color("3f8f3a"), Color("2f7a34"), Color("7fb85a"),
	Color("9bbf62"), Color("4c8c5a"), Color("2e6b4f"), Color("5c7a2a"), Color("3a9a6a"),
	Color("1f8a8c"), Color("4d8080"), Color("3fa7c4"), Color("7fb7e6"), Color("2e6da4"),
	Color("1f4f82"), Color("1f3a5c"), Color("6a4c93"), Color("8f6fc0"), Color("e84a8a"),
	Color("d42a3c"), Color("b5402d"), Color("a8553a"), Color("8f4a36"), Color("c96f3f"),
	Color("e8632b"), Color("9a7a52"), Color("6b4420"), Color("c9a35a"), Color("d8c49a"),
	Color("f2b705"), Color("ffd84a"), Color("c7f000"),
]

## Looks a pitch is drawn from at random: for each surface a few pairs of a
## colour and a second colour that go together.
const SURFACE_LOOKS := {
	PitchSurface.TURF: [["5c9947", "4f8a40"], ["3f8f3a", "2f7a34"], ["4c8c5a", "3f7a4c"],
			["7fb85a", "6aa34c"]],
	PitchSurface.MEADOW: [["7fb85a", "9bbf62"], ["5c9947", "7fb85a"], ["6aa34c", "9bbf62"]],
	PitchSurface.COURT: [["2e6da4", "1f4f82"], ["3a9a6a", "2e6b4f"], ["1f8a8c", "2e6da4"],
			["b5402d", "3a9a6a"], ["6a4c93", "2e6da4"], ["c96f3f", "2e6b4f"],
			["bdb9ac", "2e6da4"]],
	PitchSurface.ASPHALT: [["3b3e45", "5a5e66"], ["5a5e66", "3b3e45"], ["33404a", "5a5e66"]],
	PitchSurface.ASH: [["a8553a", "8f4a36"], ["c9a35a", "9a7a52"], ["9a7a52", "8f4a36"]],
	PitchSurface.EARTH: [["8f7657", "7a6248"], ["9a7a52", "7a6248"], ["7f6a55", "6b5847"]],
	PitchSurface.LEVELLED: [["957b5a", "7f664a"], ["9a7a52", "7a6248"]],
	PitchSurface.PACKED: [["a08663", "876d50"], ["a5825c", "8a6c4c"]],
	PitchSurface.PATCHED: [["4a4c50", "33353a"], ["5a5e66", "3b3e45"]],
}

## A key that never changes, used in saved games and file names.
var id := ""
var name := ""
## False for a ground somebody made or changed in the editor.
var built_in := true

## What the pitch is made of.
var surface := PitchSurface.TURF
## The colour of the pitch, and the one its stripes, checks or painted areas
## are in.
var colour := Color(0.36, 0.6, 0.28)
var second_colour := Color(0.31, 0.54, 0.25)
var pattern := Pattern.ACROSS
## Metres from one stripe or check to the next.
var stripe_width := 4.0
## How trodden the pitch is, from 0 (new) to 1 (worn out).
var wear := 0.5
var lines := Lines.PAINT
var line_colour := Color(0.95, 0.95, 0.92)

var goals := Goals.STEEL
var nets := Nets.FULL
var enclosure := Enclosure.CAGE
var goal_colour := Color(0.96, 0.96, 0.95)
## Posts and rails of the fence.
var fence_colour := Color(0.2, 0.25, 0.27)
var wire_colour := Color(0.72, 0.77, 0.8)
## The boards along the foot of the fence.
var board_colour := Color(0.83, 0.8, 0.74)

## What stands around the cage.
var setting := Setting.FLATS
## The colours the houses are drawn from.
var houses := Houses.PASTEL
## The colour of what somebody painted: the kiosk, doors, sheds, huts.
var accent := Color(0.3, 0.5, 0.5)
## One tall thing behind the houses on the far side.
var landmark := Landmark.NONE
var tree_kind := Trees.GREEN
## How many trees, parked cars and benches there are, from 0 (none) over 0.5
## (as many as usual) to 1.
var trees := 0.5
var cars := 0.5
var benches := 0.5
## True if a floodlight mast stands at every corner of the cage. An empty lot
## has `lights` instead.
var masts := true

## What has been built for those who watch, see Seating: how many steps of
## benches, how many tiers the stand on each side and in each corner has and
## what shape the corners have, which kiosk there is and how many advertising
## boards. Only an empty lot has room for them.
var side_benches := 0
var stand_north := 0
var stand_east := 0
var stand_south := 0
var stand_west := 0
var corner_north_east := 0
var corner_south_east := 0
var corner_south_west := 0
var corner_north_west := 0
var corner_shape := Seating.Shape.ANGULAR
var kiosk := 0
var adverts := 0
## The floodlights of an empty lot: up to 4 so many masts with a small lamp, then
## four with strong lamps and four with those of a stadium. And its scoreboard:
## a chalkboard, numbers to flip, or lamps.
var lights := 0
var scoreboard := 0

## The time of day the ground is usually played at.
var time_of_day := Daytime.DAY
## Decides the details: which house is how tall, where the cars stand.
var details := 27


## Makes the pitch of a match what this ground has: its goals, its fence and
## what the ball bounces on, in this weather.
func lay_out(pitch: Pitch, weather := Weather.Kind.CLEAR) -> void:
	pitch.bins = goals == Goals.BINS
	pitch.wooden = is_wooden()
	pitch.netted = has_nets()
	pitch.fenced = enclosure != Enclosure.OPEN
	pitch.fence_height = ENCLOSURE_HEIGHTS[enclosure] if pitch.fenced else Pitch.CAGE_HEIGHT
	pitch.fence_bounce = ENCLOSURE_BOUNCE[enclosure] if pitch.fenced else Pitch.CAGE_BOUNCE
	pitch.walls.clear()
	if setting == Setting.LOT and enclosure != Enclosure.CAGE:
		pitch.walls.append(LOT_GARDENS)
	pitch.walls.append_array(Seating.walls(self))
	match surface:
		PitchSurface.EARTH:
			pitch.surface = Surface.earth()
		PitchSurface.LEVELLED:
			pitch.surface = Surface.levelled_earth()
		PitchSurface.PACKED:
			pitch.surface = Surface.packed_earth()
		PitchSurface.PATCHED:
			pitch.surface = Surface.patched_asphalt()
		PitchSurface.ASPHALT:
			pitch.surface = Surface.asphalt()
		_:
			pitch.surface = Surface.grass()
	pitch.surface = pitch.surface.in_weather(weather)
	pitch.rebuild_colliders()


## The times of day a match of a season can be played at here. By day always;
## later only where there is light, or where matches are usually played late.
func times() -> Array[Daytime]:
	var found: Array[Daytime] = [Daytime.DAY]
	if masts or lights >= EVENING_NEEDS or time_of_day == Daytime.EVENING:
		found.append(Daytime.EVENING)
	if masts or lights >= NIGHT_NEEDS or time_of_day == Daytime.NIGHT:
		found.append(Daytime.NIGHT)
	return found


## True if the pitch is earth with nothing laid on it.
func is_earth() -> bool:
	return surface in [PitchSurface.EARTH, PitchSurface.LEVELLED, PitchSurface.PACKED]


## True if the goals are made of timber.
func is_wooden() -> bool:
	return goals in [Goals.OLD_PLANKS, Goals.BRACED_TIMBER, Goals.PLANED_TIMBER]


## True if a net hangs in the goals.
func has_nets() -> bool:
	return nets != Nets.NONE and goals != Goals.BINS and not is_wooden()


## What is wrong with this ground, or "" if a match can be played at it.
func problem() -> String:
	if id == "" or name.strip_edges() == "":
		return "The ground needs a name."
	if name.length() > MAX_NAME_LENGTH:
		return "The name is longer than %d letters." % MAX_NAME_LENGTH
	for field in FIELDS:
		var value: Variant = get(field["key"])
		match field["kind"]:
			Kind.CHOICE:
				if int(value) < 0 or int(value) >= (field["keys"] as PackedStringArray).size():
					return "%s: there is no such choice." % field["label"]
			Kind.AMOUNT, Kind.NUMBER:
				if float(value) < float(field["low"]) or float(value) > float(field["high"]):
					return "%s is out of range." % field["label"]
	return ""


## A ground with the same looks. The copy has no id and no name of its own
## yet unless they are given.
func copy(new_id := "", new_name := "") -> GroundData:
	var result := GroundData.new()
	for field in FIELDS:
		result.set(field["key"], get(field["key"]))
	result.id = new_id if new_id != "" else id
	result.name = new_name if new_name != "" else name
	result.built_in = false
	return result


## True if the two grounds look the same, whatever they are called.
func looks_like(other: GroundData) -> bool:
	return other != null and differences(other).is_empty()


## The properties in which the two grounds differ.
func differences(other: GroundData) -> Array[String]:
	var found: Array[String] = []
	for field in FIELDS:
		var mine: Variant = get(field["key"])
		var theirs: Variant = other.get(field["key"])
		var same := false
		match field["kind"]:
			Kind.COLOUR:
				same = TeamData.colour_distance(mine, theirs) < 0.01
			Kind.AMOUNT:
				same = absf(float(mine) - float(theirs)) < 0.001
			_:
				same = mine == theirs
		if not same:
			found.append(field["key"])
	return found


## What the ground is in a few words, for a list: "Red ash  ·  Canal".
func summary() -> String:
	return "%s  ·  %s" % [SURFACE_NAMES[clampi(surface, 0, SURFACE_NAMES.size() - 1)],
			SETTING_NAMES[clampi(setting, 0, SETTING_NAMES.size() - 1)]]


## Gives the ground a look drawn from `rng`: another place altogether. Its id
## and its name stay.
func randomise(rng: RandomNumberGenerator) -> void:
	surface = rng.randi_range(0, SURFACE_KEYS.size() - 1) as PitchSurface
	var looks: Array = SURFACE_LOOKS[surface]
	var look: Array = looks[rng.randi_range(0, looks.size() - 1)]
	colour = Color.html(look[0])
	second_colour = Color.html(look[1])
	var patterns: Array[int] = [Pattern.ACROSS, Pattern.ACROSS, Pattern.ALONG, Pattern.CHECKS,
			Pattern.PLAIN]
	if surface == PitchSurface.COURT:
		patterns = [Pattern.AREAS, Pattern.AREAS, Pattern.PLAIN]
	elif surface != PitchSurface.TURF:
		patterns = [Pattern.PLAIN]
	pattern = patterns[rng.randi_range(0, patterns.size() - 1)] as Pattern
	stripe_width = snappedf(rng.randf_range(2.0, 6.0), 0.5)
	wear = snappedf(rng.randf_range(0.1, 0.9), 0.05)
	var chalks: Array[Color] = [Color("f5f5f2"), Color("f5f5f2"), Color("ffd84a"),
			Color("f4f1e8"), Color("1f3a5c"), Color("c7f000")]
	line_colour = _pick(rng, chalks)
	# Lines that cannot be told from the pitch are no use to anybody.
	if absf(line_colour.get_luminance() - colour.get_luminance()) < 0.3:
		line_colour = Color("f5f5f2") if colour.get_luminance() < 0.6 else Color("1f3a5c")
	var metals: Array[Color] = [fence_colour_default(), Color("1e2024"), Color("2e6b4f"),
			Color("1f4f82"), Color("5a5e66"), Color("b5402d"), Color("f5f5f2")]
	fence_colour = _pick(rng, metals)
	var wires: Array[Color] = [wire_colour_default(), Color("8b8f94"), Color("b8c4cc"),
			Color("4c8c5a")]
	wire_colour = _pick(rng, wires)
	var paints: Array[Color] = [Color("f5f5f2"), Color("f5f5f2"), Color("ffd84a"),
			Color("d42a3c"), Color("b8c4cc")]
	goal_colour = _pick(rng, paints)
	var boards: Array[Color] = [Color("d4ccbd"), Color("8b8f94"), Color("2e6b4f"),
			Color("1f4f82"), Color("b5402d"), Color("f2b705"), Color("9a7a52")]
	board_colour = _pick(rng, boards)
	setting = rng.randi_range(0, SETTING_KEYS.size() - 1) as Setting
	var simple := is_earth() or setting == Setting.LOT
	goals = Goals.STEEL
	nets = Nets.FULL
	enclosure = Enclosure.CAGE
	lines = Lines.PAINT
	if simple:
		goals = rng.randi_range(0, GOALS_KEYS.size() - 1) as Goals
		nets = rng.randi_range(0, NETS_KEYS.size() - 1) as Nets
		enclosure = rng.randi_range(0, ENCLOSURE_KEYS.size() - 1) as Enclosure
		lines = rng.randi_range(0, LINES_KEYS.size() - 1) as Lines
	houses = rng.randi_range(0, HOUSES_KEYS.size() - 1) as Houses
	accent = PALETTE[rng.randi_range(10, PALETTE.size() - 1)]
	landmark = Landmark.NONE
	if rng.randf() < 0.45:
		landmark = rng.randi_range(1, LANDMARK_KEYS.size() - 1) as Landmark
	var kinds: Array[int] = [Trees.GREEN, Trees.GREEN, Trees.GREEN, Trees.AUTUMN, Trees.BLOSSOM,
			Trees.FIRS]
	tree_kind = kinds[rng.randi_range(0, kinds.size() - 1)] as Trees
	trees = snappedf(rng.randf_range(0.1, 1.0), 0.05)
	cars = snappedf(rng.randf_range(0.0, 1.0), 0.05)
	benches = snappedf(rng.randf_range(0.1, 1.0), 0.05)
	var times: Array[int] = [Daytime.DAY, Daytime.DAY, Daytime.DAY, Daytime.EVENING,
			Daytime.EVENING, Daytime.NIGHT]
	time_of_day = times[rng.randi_range(0, times.size() - 1)] as Daytime
	masts = time_of_day == Daytime.NIGHT or rng.randf() < 0.7
	details = rng.randi_range(1, SEEDS)
	for entry in FIELDS:
		if entry["group"] == "Stands on an empty lot":
			var most: int = entry["keys"].size() - 1 if entry.has("keys") else entry["high"]
			set(entry["key"], rng.randi_range(0, most) if setting == Setting.LOT else 0)


func to_dict() -> Dictionary:
	var values := {"id": id, "name": name}
	for field in FIELDS:
		var key: String = field["key"]
		var value: Variant = get(key)
		match field["kind"]:
			Kind.CHOICE:
				var keys: PackedStringArray = field["keys"]
				values[key] = keys[clampi(int(value), 0, keys.size() - 1)]
			Kind.COLOUR:
				values[key] = (value as Color).to_html(false)
			Kind.AMOUNT:
				values[key] = snappedf(float(value), 0.001)
			Kind.SWITCH:
				values[key] = bool(value)
			Kind.NUMBER:
				values[key] = int(value)
	return values


## Reads a ground. Whatever is missing or makes no sense is left as it is in
## a new ground.
static func from_dict(values: Dictionary) -> GroundData:
	var ground := GroundData.new()
	ground.id = _text(values.get("id", ""))
	ground.name = _text(values.get("name", "")).strip_edges().left(MAX_NAME_LENGTH)
	for field in FIELDS:
		var key: String = field["key"]
		if not values.has(key):
			continue
		var value: Variant = values[key]
		match field["kind"]:
			Kind.CHOICE:
				var keys: PackedStringArray = field["keys"]
				var index := -1
				if value is String:
					index = keys.find((value as String).strip_edges().to_lower())
				elif _is_number(value) and float(value) == floorf(float(value)):
					index = int(value)
				if index >= 0 and index < keys.size():
					ground.set(key, index)
			Kind.COLOUR:
				if value is String and Color.html_is_valid(value):
					var read := Color.html(value)
					ground.set(key, Color(read.r, read.g, read.b))
			Kind.AMOUNT:
				if _is_number(value):
					ground.set(key, clampf(float(value), field["low"], field["high"]))
			Kind.SWITCH:
				if value is bool:
					ground.set(key, value)
			Kind.NUMBER:
				if _is_number(value):
					ground.set(key, clampi(int(value), field["low"], field["high"]))
	return ground


## The entry of FIELDS for this property, or an empty dictionary.
static func field(key: String) -> Dictionary:
	for entry in FIELDS:
		if entry["key"] == key:
			return entry
	return {}


static func fence_colour_default() -> Color:
	return Color(0.2, 0.25, 0.27)


static func wire_colour_default() -> Color:
	return Color(0.72, 0.77, 0.8)


static func _pick(rng: RandomNumberGenerator, colours: Array[Color]) -> Color:
	return colours[rng.randi_range(0, colours.size() - 1)]


static func _text(value: Variant) -> String:
	return value if value is String else ""


## True for a number a file may hold: not a text, not a list, and finite.
static func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))
