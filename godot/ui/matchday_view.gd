# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchdayView
extends Control
## Draws the matches of one matchday of a season, with their results where
## they have been played: the home team on the left, the away team on the
## right, the score between them. The match of the person's team is marked.

const TITLE_HEIGHT := 34.0
const TALLEST_LINE := 34.0
## The least room the score between the two names gets.
const SCORE_WIDTH := 52.0

## What stands above the list.
var title := ""
## What is shown instead of a list when there is nothing to list.
var empty_text := ""
## The list from the top down. An entry with "heading" is a line of its own
## above the matches of one competition. Every other entry is a match:
## "home" and "away" (names), "home_shirt" and "away_shirt" (colours),
## "score" (as it is written, "" before the match), "winner" (0, 1, or -1
## for none) and "own" (true for the match of the person's team).
var lines: Array[Dictionary] = []


func _init() -> void:
	custom_minimum_size = Vector2(380.0, 240.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows a matchday of a season. `caption` says which one it is to the
## person: "Played" or "Next". A matchday that does not exist shows
## `nothing` instead.
func show_matchday(season: Season, matchday: int, caption: String, nothing := "") -> void:
	lines.clear()
	empty_text = nothing
	title = caption
	if season != null and matchday >= 0 and matchday < season.matchday_count():
		title = "%s  ·  matchday %d of %d" % [caption, matchday + 1, season.matchday_count()]
		var round_index := season.round_of_matchday(matchday)
		if season.is_cup_day(matchday):
			lines.append({"heading": "%s, %s" % [season.cup.name,
					season.cup.round_name(round_index).to_lower()]})
			_add_matches(season, season.cup, round_index)
		else:
			var first := maxi(season.division_of(season.own_id), 0)
			for i in season.divisions.size():
				var league := season.divisions[(first + i) % season.divisions.size()]
				lines.append({"heading": "%s, round %d of %d" % [league.name, round_index + 1,
						league.round_count()]})
				_add_matches(season, league, round_index)
	queue_redraw()


## The matches that are listed, without the headings.
func matches() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for line in lines:
		if not line.has("heading"):
			found.append(line)
	return found


func _add_matches(season: Season, competition: Competition, round_index: int) -> void:
	for fixture in competition.fixtures(round_index):
		var sides: Array[String] = [fixture.home, fixture.away]
		var line := {"own": fixture.involves(season.own_id), "winner": -1, "score": ""}
		for side in 2:
			var team := competition.team(sides[side])
			var key := "home" if side == 0 else "away"
			line[key] = team.name if team != null else ""
			line[key + "_shirt"] = team.shirt if team != null else Color(UiTheme.FENCE, 0.5)
		if fixture.is_played():
			var result := fixture.result
			line["score"] = "%d:%d" % [result.score[0], result.score[1]]
			if result.has_shootout():
				line["score"] += " (%d:%d)" % [result.shootout[0], result.shootout[1]]
			line["winner"] = result.winner()
		lines.append(line)


func _draw() -> void:
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	UiDraw.text(self, strong, Rect2(0.0, 0.0, size.x, TITLE_HEIGHT - 6.0), title.to_upper(),
			UiTheme.SIZE_SMALL + 1, UiTheme.CHALK)
	draw_rect(Rect2(0.0, TITLE_HEIGHT - 5.0, size.x, 2.0), Color(UiTheme.CHALK, 0.22))
	if lines.is_empty():
		UiDraw.text(self, plain, Rect2(0.0, TITLE_HEIGHT, size.x, TALLEST_LINE), empty_text,
				UiTheme.SIZE_SMALL + 1, UiTheme.DUST)
		return
	var line_height := minf((size.y - TITLE_HEIGHT) / lines.size(), TALLEST_LINE)
	# Where many matches share little room, the lines stand closer together
	# before the letters get small.
	var letters := clampi(maxi(roundi(line_height * 0.5), mini(roundi(line_height * 0.62), 12)),
			UiDraw.SMALLEST, 16)
	var chip := minf(line_height - 14.0, 14.0)
	var middle := size.x * 0.5
	var score_width := SCORE_WIDTH
	var names := PackedStringArray()
	for line in matches():
		names.append(line["home"])
		names.append(line["away"])
		score_width = maxf(score_width, UiDraw.width_of(strong, line["score"], letters) + 18.0)
	var name_width := middle - score_width * 0.5 - chip - 14.0
	var name_letters := UiDraw.common_size(strong, names, name_width, letters)
	for i in lines.size():
		var line := lines[i]
		var top := TITLE_HEIGHT + line_height * i
		if line.has("heading"):
			UiDraw.text(self, strong, Rect2(0.0, top + 2.0, size.x, line_height - 2.0),
					str(line["heading"]).to_upper(), UiTheme.SIZE_SMALL - 2, UiTheme.DUST,
					HORIZONTAL_ALIGNMENT_CENTER)
			continue
		var own: bool = line["own"]
		if own:
			UiDraw.plate(self, Rect2(0.0, top + 1.0, size.x, line_height - 2.0),
					Color(UiTheme.CHALK, 0.16))
		var winner: int = line["winner"]
		var played: bool = line["score"] != ""
		for side in 2:
			var key := "home" if side == 0 else "away"
			var colour := UiTheme.CHALK if not played or winner < 0 or winner == side \
					else UiTheme.DUST
			var font := strong if own or (played and winner == side) else plain
			var box := Rect2(0.0, top, name_width, line_height)
			var chip_left := name_width + 6.0
			if side == 1:
				box.position.x = size.x - name_width
				chip_left = size.x - name_width - 6.0 - chip
			UiDraw.text(self, font, box, line[key], name_letters, colour,
					HORIZONTAL_ALIGNMENT_RIGHT if side == 0 else HORIZONTAL_ALIGNMENT_LEFT,
					name_letters)
			UiDraw.chip(self, Rect2(chip_left, top + (line_height - chip) * 0.5, chip, chip),
					line[key + "_shirt"])
		UiDraw.text(self, strong, Rect2(middle - score_width * 0.5, top, score_width, line_height),
				line["score"] if played else "v", letters,
				UiTheme.CHALK if played else UiTheme.DUST, HORIZONTAL_ALIGNMENT_CENTER)
