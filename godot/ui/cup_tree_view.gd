# SPDX-License-Identifier: GPL-2.0-or-later
class_name CupTreeView
extends Control
## Draws a cup as a tree: the rounds from left to right, every tie a plate
## with its two teams and the score, and lines from each tie to the one its
## winner goes on to. The way of one team through the cup can be marked, and
## so can one tie that something is about to be done with.

const HEADING_HEIGHT := 24.0
const TALLEST_TIE := 58.0
const WIDEST_ROUND := 300.0
## The room between two rounds, where the lines run.
const GAP := 22.0

## The rounds from left to right, each a list of ties from the top down. A
## tie has "names" and "short_names" (two texts, "" for a team nobody knows
## yet), "shirts" (two colours), "scores" (two texts, "" before the match),
## "penalties" (two texts, "" without a shoot-out), "winner" (0, 1, or -1),
## "own" (true if the marked team plays in it) and "chosen".
var rounds: Array[Array] = []
## What the rounds are called.
var round_names: PackedStringArray = []
## The name of the team that has won the cup, or "".
var winner_name := ""


func _init() -> void:
	custom_minimum_size = Vector2(420.0, 220.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows a cup as it stands. The ties of the team `own_id` are marked as its
## way through the cup; `chosen` is marked as the tie that is up next.
func show_cup(cup: Cup, own_id := "", chosen: Fixture = null) -> void:
	rounds.clear()
	round_names.clear()
	winner_name = ""
	if cup != null:
		winner_name = cup.team_name(cup.winner_id())
		for round_index in cup.round_count():
			round_names.append(cup.round_name(round_index))
			var ties: Array[Dictionary] = []
			for fixture in cup.fixtures(round_index):
				ties.append(_tie(cup, fixture, own_id, fixture == chosen))
			rounds.append(ties)
	queue_redraw()


## The names of the two teams of a tie, "" where a team is not known yet.
func names_of(round_index: int, tie: int) -> PackedStringArray:
	return rounds[round_index][tie]["names"]


func _tie(cup: Cup, fixture: Fixture, own_id: String, chosen: bool) -> Dictionary:
	var names := PackedStringArray()
	var short_names := PackedStringArray()
	var shirts: Array[Color] = []
	for id: String in [fixture.home, fixture.away]:
		var team := cup.team(id)
		names.append(team.name if team != null else "")
		short_names.append(team.short_name if team != null else "")
		shirts.append(team.shirt if team != null else Color(UiTheme.FENCE, 0.4))
	var scores := PackedStringArray(["", ""])
	var penalties := PackedStringArray(["", ""])
	var winner := -1
	if fixture.is_played():
		var result := fixture.result
		winner = result.winner()
		for side in 2:
			scores[side] = str(result.score[side])
			if result.has_shootout():
				penalties[side] = "(%d)" % result.shootout[side]
	return {"names": names, "short_names": short_names, "shirts": shirts, "scores": scores,
			"penalties": penalties, "winner": winner, "own": fixture.involves(own_id),
			"own_side": 0 if fixture.home == own_id else 1, "chosen": chosen}


func _draw() -> void:
	if rounds.is_empty():
		return
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	var column := minf((size.x + GAP) / rounds.size(), WIDEST_ROUND + GAP)
	var left := (size.x + GAP - column * rounds.size()) * 0.5
	var width := column - GAP
	var slot := (size.y - HEADING_HEIGHT) / rounds[0].size()
	var height := minf(slot - 4.0, TALLEST_TIE)
	var letters := clampi(roundi(height * 0.5 * 0.62), UiDraw.SMALLEST, 15)
	var score_width := UiDraw.width_of(strong, "8", letters) + 8.0
	var penalty_width := UiDraw.width_of(plain, "(8)", letters - 1) + 4.0 if _has_penalties() \
			else 0.0
	var name_width := width - 14.0 - score_width - penalty_width - 6.0
	var short := not _names_fit(plain, name_width, letters)
	for r in rounds.size():
		var x := left + column * r
		UiDraw.text(self, strong, Rect2(x, 0.0, width, HEADING_HEIGHT - 4.0),
				round_names[r].to_upper(), UiTheme.SIZE_SMALL - 2, UiTheme.DUST,
				HORIZONTAL_ALIGNMENT_CENTER)
		var ties: Array = rounds[r]
		var step := slot * (rounds[0].size() / float(ties.size()))
		for i in ties.size():
			var tie: Dictionary = ties[i]
			var middle := HEADING_HEIGHT + step * (i + 0.5)
			var box := Rect2(x, middle - height * 0.5, width, height)
			if r + 1 < rounds.size():
				# The line to the next round is marked if the marked team went
				# along it.
				var through: bool = tie["own"] and tie["winner"] == tie["own_side"]
				var target := HEADING_HEIGHT + step * 2.0 * (floorf(i / 2.0) + 0.5)
				var elbow := x + width + GAP * 0.5
				draw_polyline([Vector2(x + width, middle), Vector2(elbow, middle),
						Vector2(elbow, target), Vector2(x + column, target)],
						UiTheme.CHALK if through else Color(UiTheme.FENCE, 0.8),
						2.5 if through else 1.5, true)
			_draw_tie(tie, box, letters, name_width, score_width, penalty_width, short)
	if winner_name != "":
		var last := rounds.size() - 1
		var x := left + column * last
		var below := HEADING_HEIGHT + (size.y - HEADING_HEIGHT) * 0.5 + height * 0.5 + 8.0
		UiDraw.text(self, strong, Rect2(x, below, width, 18.0), "WINNERS",
				UiTheme.SIZE_SMALL - 2, UiTheme.DUST, HORIZONTAL_ALIGNMENT_CENTER)
		UiDraw.text(self, strong, Rect2(x, below + 18.0, width, 26.0), winner_name,
				UiTheme.SIZE_BODY, UiTheme.CHALK, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_tie(tie: Dictionary, box: Rect2, letters: int, name_width: float,
		score_width: float, penalty_width: float, short: bool) -> void:
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	UiDraw.plate(self, box, Color(UiTheme.KERB, 0.95))
	if tie["chosen"]:
		UiDraw.plate(self, box.grow(1.0), UiTheme.SIGNAL, 6.0, 3.0)
	elif tie["own"]:
		UiDraw.plate(self, box, UiTheme.CHALK, 6.0, 2.0)
	else:
		UiDraw.plate(self, box, Color(UiTheme.FENCE, 0.6), 6.0, 1.0)
	var winner: int = tie["winner"]
	var half := box.size.y * 0.5
	var names: PackedStringArray = tie["short_names"] if short else tie["names"]
	for side in 2:
		var top := box.position.y + half * side
		var known: bool = tie["names"][side] != ""
		var lost := winner >= 0 and winner != side
		var colour := UiTheme.DUST if lost else UiTheme.CHALK
		var font := strong if winner == side or (tie["own"] and tie["own_side"] == side) else plain
		if known:
			draw_rect(Rect2(box.position.x + 5.0, top + 4.0, 4.0, half - 7.0),
					tie["shirts"][side])
		UiDraw.text(self, font, Rect2(box.position.x + 14.0, top, name_width, half),
				names[side] if known else "·  ·  ·", letters,
				colour if known else Color(UiTheme.FENCE, 0.9))
		var right := box.position.x + box.size.x - 6.0
		UiDraw.text(self, plain, Rect2(right - penalty_width, top, penalty_width, half),
				tie["penalties"][side], letters - 1, UiTheme.DUST, HORIZONTAL_ALIGNMENT_RIGHT, 8)
		UiDraw.text(self, strong, Rect2(right - penalty_width - score_width, top, score_width,
				half), tie["scores"][side], letters, colour, HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(box.position.x + 5.0, box.position.y + half),
			Vector2(box.position.x + box.size.x - 5.0, box.position.y + half),
			Color(UiTheme.FENCE, 0.35), 1.0)


func _has_penalties() -> bool:
	for ties in rounds:
		for tie: Dictionary in ties:
			if tie["penalties"][0] != "":
				return true
	return false


## True if every name can be written out in the room a tie has. Where one
## cannot, the whole tree shows the three letters of each team instead.
func _names_fit(font: Font, width: float, letters: int) -> bool:
	var smallest := maxi(letters - 2, UiDraw.SMALLEST)
	for tie: Dictionary in rounds[0]:
		for name: String in tie["names"]:
			if UiDraw.width_of(font, name, smallest) > width:
				return false
	return true
