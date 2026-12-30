# SPDX-License-Identifier: GPL-2.0-or-later
class_name CupTreeView
extends Control
## Draws a cup as a tree: the rounds from left to right, every tie a plate
## with its two teams and the score, and lines from each tie to the one its
## winner goes on to. The way of one team through the cup can be marked, and
## so can one tie that something is about to be done with.
##
## A cup of 32 is drawn from both sides towards the final in the middle: the
## upper half of the draw on the left, the lower half on the right.

const HEADING_HEIGHT := 24.0
const TALLEST_TIE := 58.0
const WIDEST_ROUND := 300.0
## The room between two rounds, where the lines run.
const GAP := 22.0
## With more ties than this in its first round a cup is drawn from both sides.
const MOST_IN_A_COLUMN := 8
## The same room then, and how wide the plates of all rounds but the first are.
const NARROW_GAP := 10.0
const NARROW_ROUND := 0.082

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


## True if the tree is drawn from both sides.
func is_folded() -> bool:
	return not rounds.is_empty() and rounds[0].size() > MOST_IN_A_COLUMN


## Where the plate of a tie is.
func box_of(round_index: int, tie: int) -> Rect2:
	var folded := is_folded()
	var ties := rounds[round_index].size()
	var last := round_index == rounds.size() - 1
	var column := ties if last or not folded else ties >> 1
	var step := (size.y - HEADING_HEIGHT) / column
	var most := rounds[0].size() >> 1 if folded else rounds[0].size()
	var height := minf((size.y - HEADING_HEIGHT) / most - 4.0, TALLEST_TIE)
	var width := _width_of(round_index)
	var left := 0.0
	if folded:
		if last:
			left = (size.x - width) * 0.5
		else:
			for earlier in round_index:
				left += _width_of(earlier) + NARROW_GAP
			if tie >= column:
				left = size.x - left - width
	else:
		left = (size.x + GAP - (width + GAP) * rounds.size()) * 0.5 \
				+ (width + GAP) * round_index
	return Rect2(left, HEADING_HEIGHT + step * (tie % column + 0.5) - height * 0.5, width, height)


## How wide the plates of a round are. In a tree drawn from both sides those of
## the first round get what the others leave: there the names are written out.
func _width_of(round_index: int) -> float:
	if not is_folded():
		return minf((size.x + GAP) / rounds.size(), WIDEST_ROUND + GAP) - GAP
	var narrow := size.x * NARROW_ROUND
	var columns := rounds.size() * 2 - 1
	if round_index > 0:
		return narrow
	return (size.x - narrow * (columns - 2) - NARROW_GAP * (columns - 1)) * 0.5


func _draw() -> void:
	if rounds.is_empty():
		return
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	var folded := is_folded()
	var heading_size := UiTheme.SIZE_SMALL - 2
	for r in rounds.size():
		heading_size = UiDraw.fitted_size(strong, round_names[r].to_upper(), box_of(r, 0).size.x,
				heading_size, 8)
	for r in rounds.size():
		var ties: Array = rounds[r]
		var first := box_of(r, 0)
		var letters := clampi(roundi(first.size.y * 0.5 * 0.62), UiDraw.SMALLEST,
				12 if folded else 15)
		var score_width := UiDraw.width_of(strong, "8", letters) + (4.0 if folded else 8.0)
		var penalty_width := UiDraw.width_of(plain, "(8)", letters - 1) + (1.0 if folded else 4.0) \
				if _has_penalties(r if folded else -1) else 0.0
		var name_width := first.size.x - 14.0 - score_width - penalty_width \
				- (3.0 if folded else 6.0)
		var short := r > 0 if folded else not _names_fit(plain, name_width, letters)
		var headings := [first]
		if folded and ties.size() > 1:
			headings.append(box_of(r, ties.size() - 1))
		for box: Rect2 in headings:
			UiDraw.text(self, strong, Rect2(box.position.x, 0.0, box.size.x, HEADING_HEIGHT - 4.0),
					round_names[r].to_upper(), heading_size, UiTheme.DUST,
					HORIZONTAL_ALIGNMENT_CENTER, 8)
		for i in ties.size():
			var tie: Dictionary = ties[i]
			var box := box_of(r, i)
			if r + 1 < rounds.size():
				_draw_way(tie, box, box_of(r + 1, i >> 1))
			_draw_tie(tie, box, letters, name_width, score_width, penalty_width, short)
	if winner_name != "":
		var final := box_of(rounds.size() - 1, 0)
		var below := final.end.y + 8.0
		# Left and right of the final there is nothing but the semi-finals.
		var room := final.grow_individual(final.size.x, 0.0, final.size.x, 0.0) if folded else final
		UiDraw.text(self, strong, Rect2(room.position.x, below, room.size.x, 18.0), "WINNERS",
				UiTheme.SIZE_SMALL - 2, UiTheme.DUST, HORIZONTAL_ALIGNMENT_CENTER)
		UiDraw.text(self, strong, Rect2(room.position.x, below + 18.0, room.size.x, 26.0),
				winner_name, UiTheme.SIZE_BODY, UiTheme.CHALK, HORIZONTAL_ALIGNMENT_CENTER)


## The line from a tie to the one its winner goes on to. It is marked if the
## marked team went along it.
func _draw_way(tie: Dictionary, from: Rect2, to: Rect2) -> void:
	var through: bool = tie["own"] and tie["winner"] == tie["own_side"]
	var rightwards := to.position.x > from.position.x
	var start := Vector2(from.end.x if rightwards else from.position.x, from.get_center().y)
	var end := Vector2(to.position.x if rightwards else to.end.x, to.get_center().y)
	var elbow := (start.x + end.x) * 0.5
	draw_polyline([start, Vector2(elbow, start.y), Vector2(elbow, end.y), end],
			UiTheme.CHALK if through else Color(UiTheme.FENCE, 0.8), 2.5 if through else 1.5, true)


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
		var right := box.end.x - (3.0 if is_folded() else 6.0)
		UiDraw.text(self, plain, Rect2(right - penalty_width, top, penalty_width, half),
				tie["penalties"][side], letters - 1, UiTheme.DUST, HORIZONTAL_ALIGNMENT_RIGHT, 8)
		UiDraw.text(self, strong, Rect2(right - penalty_width - score_width, top, score_width,
				half), tie["scores"][side], letters, colour, HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(box.position.x + 5.0, box.position.y + half),
			Vector2(box.position.x + box.size.x - 5.0, box.position.y + half),
			Color(UiTheme.FENCE, 0.35), 1.0)


## True if a tie of this round, or of any without one, went to penalties.
func _has_penalties(round_index := -1) -> bool:
	for i in rounds.size():
		for tie: Dictionary in rounds[i]:
			if (round_index < 0 or i == round_index) and tie["penalties"][0] != "":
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
