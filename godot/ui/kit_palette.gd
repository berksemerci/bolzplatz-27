# SPDX-License-Identifier: GPL-2.0-or-later
class_name KitPalette
extends RefCounted
## The colours a kit is usually made of, each with a name: the neutrals, then
## once around the colour wheel. Any other colour can be mixed.

## Name and colour, eight to a row.
const COLOURS: Array[Array] = [
	["White", "f2f2f2"], ["Cream", "f5e9d0"], ["Silver", "c9c9d1"], ["Grey", "8a8a94"],
	["Slate", "5a5a66"], ["Charcoal", "2b2b33"], ["Black", "16161a"], ["Brown", "6b4420"],
	["Red", "d42a3c"], ["Brick", "b5402d"], ["Claret", "8c1f3f"], ["Orange", "e8632b"],
	["Amber", "f29a1f"], ["Yellow", "f2d21f"], ["Gold", "e9c46a"], ["Tan", "b07a3c"],
	["Lime", "c7f000"], ["Green", "2f9e4d"], ["Forest", "1d5c2e"], ["Olive", "5c7a2a"],
	["Mint", "7ad6a8"], ["Teal", "12a39a"], ["Turquoise", "29c4d6"], ["Sky blue", "7fb7e6"],
	["Blue", "1f6fb2"], ["Royal blue", "2446c9"], ["Navy", "1f3a5c"], ["Violet", "4a2a8c"],
	["Purple", "6d5aa8"], ["Lilac", "b79ae0"], ["Pink", "e84a8a"], ["Rose", "f4a6c0"],
]
const COLUMNS := 8
## Two colours closer than this go by the same name.
const SAME := 0.07
## What a colour is called that is none of these.
const MIXED := "Own mix"
## Kits to start a new team with: shirt, shorts, socks, then the same three
## of the second kit.
const STARTERS: Array[Array] = [
	["d42a3c", "f2f2f2", "d42a3c", "f2f2f2", "2b2b33", "f2f2f2"],
	["1f6fb2", "1f3a5c", "1f6fb2", "f2d21f", "1f3a5c", "f2d21f"],
	["2f9e4d", "f2f2f2", "2f9e4d", "f2f2f2", "1d5c2e", "f2f2f2"],
	["f29a1f", "16161a", "f29a1f", "16161a", "f29a1f", "16161a"],
	["6d5aa8", "f2f2f2", "6d5aa8", "f2d21f", "4a2a8c", "f2d21f"],
	["12a39a", "2b2b33", "12a39a", "f5e9d0", "2b2b33", "f5e9d0"],
	["f2f2f2", "16161a", "f2f2f2", "8c1f3f", "8c1f3f", "8c1f3f"],
	["e84a8a", "1f3a5c", "e84a8a", "1f3a5c", "e84a8a", "1f3a5c"],
	["7fb7e6", "f2f2f2", "7fb7e6", "2b2b33", "2b2b33", "7fb7e6"],
	["2b2b33", "2b2b33", "c7f000", "c7f000", "2b2b33", "2b2b33"],
]


static func size() -> int:
	return COLOURS.size()


static func colour(index: int) -> Color:
	return Color.html(COLOURS[index][1])


## Which colour of the palette this is, give or take a shade, or -1 for one
## that was mixed.
static func find(wanted: Color) -> int:
	var index := nearest(wanted)
	return index if TeamData.colour_distance(colour(index), wanted) < SAME else -1


## The colour of the palette that looks most like this one.
static func nearest(wanted: Color) -> int:
	var best := 0
	var closest := INF
	for i in COLOURS.size():
		var distance := TeamData.colour_distance(colour(i), wanted)
		if distance < closest:
			closest = distance
			best = i
	return best


## What a colour is called.
static func name_of(wanted: Color) -> String:
	var index := find(wanted)
	return COLOURS[index][0] if index >= 0 else MIXED


## What a team wears, the way MatchSetup.kits() hands it out: its first kit
## or its second, with a shirt for the goalkeeper that stands out from it.
static func kit_of(team: TeamData, second := false) -> Dictionary:
	var colours := team.kit(second)
	var keeper := MatchSetup.KEEPER_SHIRTS[0]
	for candidate in MatchSetup.KEEPER_SHIRTS:
		if TeamData.colour_distance(candidate, colours[0]) >= TeamData.KIT_CLASH:
			keeper = candidate
			break
	return {"shirt": colours[0], "shorts": colours[1], "socks": colours[2],
			"keeper_shirt": keeper, "keeper_shorts": MatchSetup.KEEPER_SHORTS}
