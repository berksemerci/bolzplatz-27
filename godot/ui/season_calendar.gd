# SPDX-License-Identifier: GPL-2.0-or-later
class_name SeasonCalendar
extends Control
## Draws the matchdays of a season in their order and where in them the
## season is. As a strip it is a row of marks, one per matchday: squares for
## the league, diamonds for the cup, filled in once they are played. As a
## list it also says for each matchday whom the person's team plays, where,
## and how it went, or that it will rain or snow.

const STRIP_HEIGHT := 24.0
const TALLEST_LINE := 44.0
## How the match of the person's team went, by the letter that stands for it.
const OUTCOME_COLOURS := {"W": UiTheme.COURT, "D": UiTheme.DUST, "L": UiTheme.BRICK}

## True to draw the row of marks, false for the list.
var strip := false
## One entry per matchday, in order: "cup" (true for a day of the cup),
## "title" (what the day is called), "played" and "next" (true or false),
## "opponent" (a name, or ""), "shirt" (the opponent's colour), "where"
## ("home", "away" or ""), "score" (the person's team first, or ""),
## "outcome" ("W", "D", "L" or "") and "note" (what to say where there is no
## opponent to name), and "weather" ("Rain" or "Snow", or "" in fine weather).
var days: Array[Dictionary] = []


func _init(as_strip := false) -> void:
	strip = as_strip
	custom_minimum_size = Vector2(200.0, STRIP_HEIGHT) if strip else Vector2(420.0, 240.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not strip:
		size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the matchdays of a season as it stands.
func show_season(season: Season) -> void:
	days.clear()
	if season != null:
		for matchday in season.matchday_count():
			days.append(_day(season, matchday))
	queue_redraw()


func _day(season: Season, matchday: int) -> Dictionary:
	var cup_day := season.is_cup_day(matchday)
	var round_index := season.round_of_matchday(matchday)
	var day := {"cup": cup_day, "played": matchday < season.day, "next": matchday == season.day,
			"opponent": "", "shirt": UiTheme.FENCE, "where": "", "score": "", "outcome": "",
			"note": "", "weather": ""}
	if season.weather_on(matchday) != Weather.Kind.CLEAR:
		day["weather"] = Weather.NAMES[season.weather_on(matchday)]
	day["title"] = season.cup.round_name(round_index) if cup_day \
			else "Round %d" % (round_index + 1)
	var own := season.own_id
	var match_of_own: Fixture = null
	for fixture in season.fixtures_of_matchday(matchday):
		if fixture.involves(own):
			match_of_own = fixture
	if match_of_own == null or not match_of_own.is_drawn():
		if own == "":
			day["note"] = season.cup.name if cup_day else "League"
		elif cup_day and not season.cup.is_in(own):
			day["note"] = "Out of the cup"
		elif cup_day:
			day["note"] = "Opponent not known yet"
		return day
	var opponent := season.team(match_of_own.opponent_of(own))
	day["opponent"] = opponent.name if opponent != null else ""
	day["shirt"] = opponent.shirt if opponent != null else UiTheme.FENCE
	day["where"] = "home" if match_of_own.home == own else "away"
	if match_of_own.is_played():
		var result := match_of_own.result
		var side := 0 if match_of_own.home == own else 1
		day["score"] = "%d:%d" % [result.score[side], result.score[1 - side]]
		if result.has_shootout():
			day["score"] += " (%d:%d)" % [result.shootout[side], result.shootout[1 - side]]
		day["outcome"] = "D" if result.winner() < 0 else ("W" if result.winner() == side else "L")
	return day


func _draw() -> void:
	if days.is_empty():
		return
	if strip:
		_draw_strip()
	else:
		_draw_list()


func _draw_strip() -> void:
	var gap := 3.0
	var width := minf((size.x - gap * (days.size() - 1)) / days.size(), 22.0)
	var height := minf(size.y - 8.0, 14.0)
	for i in days.size():
		var day := days[i]
		var box := Rect2(i * (width + gap), 0.0, width, height)
		var colour := Color(UiTheme.FENCE, 0.5)
		if day["played"]:
			colour = OUTCOME_COLOURS.get(day["outcome"], UiTheme.FENCE.lightened(0.25))
		_mark(box, day["cup"], colour, false)
		if day["next"]:
			_mark(box, day["cup"], UiTheme.CHALK, true)
			var tip := Vector2(box.position.x + width * 0.5, height + 2.0)
			draw_colored_polygon([tip, tip + Vector2(-4.0, 6.0), tip + Vector2(4.0, 6.0)],
					UiTheme.CHALK)


## A square for a day of the league, a diamond for one of the cup.
func _mark(box: Rect2, cup_day: bool, colour: Color, outline: bool) -> void:
	var points := PackedVector2Array()
	if cup_day:
		var centre := box.get_center()
		var reach := minf(box.size.x, box.size.y) * 0.5
		points = [centre + Vector2(0.0, -reach), centre + Vector2(reach, 0.0),
				centre + Vector2(0.0, reach), centre + Vector2(-reach, 0.0)]
	else:
		points = [box.position, box.position + Vector2(box.size.x, 0.0), box.end,
				box.position + Vector2(0.0, box.size.y)]
	if outline:
		points.append(points[0])
		draw_polyline(points, colour, 2.0, true)
	else:
		draw_colored_polygon(points, colour)


func _draw_list() -> void:
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	var rows := ceili(days.size() / 2.0)
	var line_height := minf(size.y / rows, TALLEST_LINE)
	var letters := clampi(roundi(line_height * 0.44), UiDraw.SMALLEST, 16)
	var gutter := 28.0
	var column := (size.x - gutter) * 0.5
	var where_letters := maxi(letters - 4, UiDraw.SMALLEST)
	var where_width := UiDraw.width_of(plain, "away", where_letters) + 8.0
	var title_width := 0.0
	var score_width := 30.0
	var names := PackedStringArray()
	for day in days:
		title_width = maxf(title_width, UiDraw.width_of(strong, day["title"], letters - 1))
		score_width = maxf(score_width, UiDraw.width_of(strong, day["score"], letters) + 32.0)
		names.append(day["opponent"])
	title_width = minf(title_width + 4.0, column * 0.3)
	var text_left := 54.0
	var chip := minf(line_height - 16.0, 14.0)
	var name_width := column - text_left - title_width - 8.0 - where_width - chip - 6.0 \
			- score_width - 8.0
	var name_letters := UiDraw.common_size(strong, names, name_width, letters, 12)
	for i in days.size():
		var day := days[i]
		@warning_ignore("integer_division")
		var left := (i / rows) * (column + gutter)
		var top := (i % rows) * line_height
		var band := Rect2(left, top + 1.0, column, line_height - 2.0)
		if day["next"]:
			UiDraw.plate(self, band, Color(UiTheme.CHALK, 0.16))
			UiDraw.plate(self, band, UiTheme.CHALK, 6.0, 2.0)
		elif i % 2 == 0:
			UiDraw.plate(self, band, Color(UiTheme.KERB, 0.55))
		var ink := UiTheme.CHALK if day["played"] or day["next"] else UiTheme.DUST
		UiDraw.text(self, strong, Rect2(left + 4.0, top, 24.0, line_height), str(i + 1), letters,
				UiTheme.DUST, HORIZONTAL_ALIGNMENT_RIGHT)
		var mark := minf(line_height - 16.0, 12.0)
		_mark(Rect2(left + 35.0, top + (line_height - mark) * 0.5, mark, mark), day["cup"],
				UiTheme.DUST, false)
		UiDraw.text(self, strong if day["cup"] else plain,
				Rect2(left + text_left, top, title_width, line_height), day["title"], letters - 1,
				ink)
		var where_left := left + text_left + title_width + 8.0
		if day["opponent"] == "":
			UiDraw.text(self, plain,
					Rect2(where_left, top, column - text_left - title_width - 16.0, line_height),
					day["note"], letters - 1, UiTheme.FENCE.lightened(0.3))
			continue
		UiDraw.text(self, plain, Rect2(where_left, top + 1.0, where_width, line_height),
				day["where"], where_letters, UiTheme.DUST)
		var chip_left := where_left + where_width
		UiDraw.chip(self, Rect2(chip_left, top + (line_height - chip) * 0.5, chip, chip),
				day["shirt"])
		UiDraw.text(self, strong if day["next"] else plain,
				Rect2(chip_left + chip + 6.0, top, name_width, line_height), day["opponent"],
				name_letters, ink, HORIZONTAL_ALIGNMENT_LEFT, name_letters)
		var score_left := left + column - score_width - 6.0
		if day["outcome"] != "":
			var badge := Rect2(left + column - 26.0, top + (line_height - 20.0) * 0.5, 20.0, 20.0)
			UiDraw.plate(self, badge, OUTCOME_COLOURS[day["outcome"]], 4.0)
			UiDraw.text(self, strong, badge, day["outcome"], 12, UiTheme.TAR,
					HORIZONTAL_ALIGNMENT_CENTER)
			UiDraw.text(self, strong, Rect2(score_left, top, score_width - 26.0, line_height),
					day["score"], letters, UiTheme.CHALK, HORIZONTAL_ALIGNMENT_RIGHT)
		elif day["weather"] != "":
			UiDraw.text(self, plain, Rect2(score_left, top + 1.0, score_width, line_height),
					day["weather"], where_letters, ink, HORIZONTAL_ALIGNMENT_RIGHT)
