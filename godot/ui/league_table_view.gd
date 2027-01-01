# SPDX-License-Identifier: GPL-2.0-or-later
class_name LeagueTableView
extends Control
## Draws the table of a league: the teams from the top down with what they
## have played, won, drawn and lost, their goals and their points. One team
## can be marked as the person's own, and so can the places at the top that
## go up and those at the bottom that go down.

const HEADINGS: PackedStringArray = ["P", "W", "D", "L", "Goals", "+/-", "Pts"]
## How wide the columns after the name are, in the order of HEADINGS.
const WIDTHS: Array[float] = [34.0, 34.0, 34.0, 34.0, 66.0, 46.0, 50.0]
const PLACE_WIDTH := 40.0
## The room the names get before the columns after them are made narrower,
## and how narrow those may become.
const NAME_WIDTH := 200.0
const NARROWEST := 0.7
const TALLEST_LINE := 44.0
const LEGEND_HEIGHT := 24.0

## The lines of the table from the top down. Each has "place", "team_id",
## "name", "shirt" (a colour), "figures" (seven texts, in the order of
## HEADINGS), "own" (true for the person's team) and "moves" (1 for a place
## that goes up, -1 for one that goes down, 0 otherwise).
var lines: Array[Dictionary] = []
## What the marks at the edge mean, for the line below the table.
var goes_up := 0
var goes_down := 0


func _init() -> void:
	custom_minimum_size = Vector2(430.0, 220.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the table of a league as it stands. The first `up` places are marked
## as going up, the last `down` as going down.
func show_league(league: League, own_id := "", up := 0, down := 0) -> void:
	lines = lines_of(league, own_id, up, down)
	goes_up = up
	goes_down = down
	queue_redraw()


## What the lines say about a league, see `lines`.
static func lines_of(league: League, own_id := "", up := 0, down := 0) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var table: Array[League.Row] = []
	if league != null:
		table = league.table()
	for row in table:
		var team := league.team(row.team_id)
		var moves := 0
		if row.position <= up:
			moves = 1
		elif row.position > table.size() - down:
			moves = -1
		var difference := row.goal_difference()
		found.append({"place": row.position, "team_id": row.team_id,
				"name": team.name if team != null else row.team_id,
				"shirt": team.shirt if team != null else UiTheme.FENCE,
				"figures": PackedStringArray([str(row.played), str(row.won), str(row.drawn),
						str(row.lost), "%d:%d" % [row.goals_for, row.goals_against],
						"%+d" % difference if difference != 0 else "0", str(row.points())]),
				"own": own_id != "" and row.team_id == own_id, "moves": moves})
	return found


func _draw() -> void:
	var legend := LEGEND_HEIGHT if goes_up + goes_down > 0 else 0.0
	var line_height := minf((size.y - legend) / (lines.size() + 1), TALLEST_LINE)
	var letters := clampi(roundi(line_height * 0.48), UiDraw.SMALLEST, 18)
	var strong := UiTheme.heading_font()
	var plain := UiTheme.body_font()
	var name_left := PLACE_WIDTH + 26.0
	var full_width := 0.0
	for width in WIDTHS:
		full_width += width
	var squeeze := clampf((size.x - name_left - NAME_WIDTH - 8.0) / full_width, NARROWEST, 1.0)
	var widths: Array[float] = []
	for width in WIDTHS:
		widths.append(width * squeeze)
	var figures_width := full_width * squeeze
	var name_width := maxf(size.x - name_left - figures_width - 8.0, 40.0)
	var names := PackedStringArray()
	for line in lines:
		names.append(line["name"])
	var name_letters := UiDraw.common_size(strong, names, name_width, letters)
	var x := size.x - figures_width - 4.0
	for i in HEADINGS.size():
		UiDraw.text(self, strong, Rect2(x, 0.0, widths[i], line_height), HEADINGS[i],
				UiTheme.SIZE_SMALL - 1, UiTheme.DUST, HORIZONTAL_ALIGNMENT_CENTER)
		x += widths[i]
	UiDraw.text(self, strong, Rect2(name_left, 0.0, name_width, line_height), "Team",
			UiTheme.SIZE_SMALL - 1, UiTheme.DUST)
	for i in lines.size():
		var line := lines[i]
		var top := line_height * (i + 1)
		var band := Rect2(0.0, top + 1.0, size.x, line_height - 2.0)
		if line["own"]:
			UiDraw.plate(self, band, Color(UiTheme.CHALK, 0.16))
		elif i % 2 == 0:
			UiDraw.plate(self, band, Color(UiTheme.KERB, 0.55))
		if line["moves"] != 0:
			draw_rect(Rect2(0.0, top + 3.0, 5.0, line_height - 6.0),
					UiTheme.COURT if line["moves"] > 0 else UiTheme.BRICK)
		var font := strong if line["own"] else plain
		UiDraw.text(self, strong, Rect2(8.0, top, PLACE_WIDTH - 12.0, line_height),
				str(line["place"]), letters, UiTheme.CHALK if line["own"] else UiTheme.DUST,
				HORIZONTAL_ALIGNMENT_RIGHT)
		var chip := minf(line_height - 14.0, 16.0)
		UiDraw.chip(self, Rect2(PLACE_WIDTH + 2.0, top + (line_height - chip) * 0.5, chip, chip),
				line["shirt"])
		UiDraw.text(self, font, Rect2(name_left, top, name_width, line_height), line["name"],
				name_letters, UiTheme.CHALK, HORIZONTAL_ALIGNMENT_LEFT, name_letters)
		x = size.x - figures_width - 4.0
		var figures: PackedStringArray = line["figures"]
		for column in figures.size():
			var last := column == figures.size() - 1
			UiDraw.text(self, strong if last or line["own"] else plain,
					Rect2(x, top, widths[column], line_height), figures[column], letters,
					UiTheme.CHALK if last or line["own"] else UiTheme.DUST,
					HORIZONTAL_ALIGNMENT_CENTER)
			x += widths[column]
	if legend > 0.0:
		_draw_legend(line_height * (lines.size() + 1) + 4.0)


## Says below the table what the marks at its edge mean.
func _draw_legend(top: float) -> void:
	var font := UiTheme.body_font()
	var x := 8.0
	var notes: Array[Array] = []
	if goes_up > 0:
		notes.append([UiTheme.COURT, "goes up" if goes_up == 1 else "go up"])
	if goes_down > 0:
		notes.append([UiTheme.BRICK, "goes down" if goes_down == 1 else "go down"])
	for note in notes:
		draw_rect(Rect2(x, top + 5.0, 5.0, 12.0), note[0])
		var text: String = note[1]
		draw_string(font, Vector2(x + 11.0, top + 16.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				UiTheme.SIZE_SMALL - 1, UiTheme.DUST)
		x += 11.0 + UiDraw.width_of(font, text, UiTheme.SIZE_SMALL - 1) + 22.0
