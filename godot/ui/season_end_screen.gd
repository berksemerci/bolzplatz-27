# SPDX-License-Identifier: GPL-2.0-or-later
class_name SeasonEndScreen
extends UiScreen
## How a season ended: the champions, the winners of the cup, who goes up and
## who goes down, where the person's team finished, and the seasons before
## this one. From here the next season begins.

## No more seasons than this are listed, the latest ones.
const HISTORY_LINES := 7

## The session whose season is over. Set it before the screen is built.
var session: SeasonSession
var leave: Button
var next: Button
## What the screen says, for those who want to know without reading the
## controls: the champions, the cup winners, for every division the teams
## that go up and those that go down from it, and the line about the person's
## team.
var champion_text := ""
var cup_text := ""
var up_names: Array[PackedStringArray] = []
var down_names: Array[PackedStringArray] = []
var own_text := ""
## The lines of the list of seasons, each with the season, the champions, the
## cup winners and where the person's team finished.
var history_lines: Array[PackedStringArray] = []

var _cards: Array[Control] = []
var _kits: Array[KitView] = []
var _move_lines: Control


func _init() -> void:
	super()
	heading = "End of season"


func build() -> void:
	var season := session.season if session != null else null
	var summary := season.summary() if season != null else {}
	leave = add_footer_button("Back", back)
	next = add_footer_button("Next season", go_on, UiTheme.PRIMARY, true)
	var buttons: Array[Control] = [leave, next]
	Ui.link_row(buttons, true)
	leave.focus_next = leave.get_path_to(next)
	leave.focus_previous = leave.get_path_to(next)
	next.focus_next = next.get_path_to(leave)
	next.focus_previous = next.get_path_to(leave)
	Ui.close_sides(buttons)
	if summary.is_empty():
		body.add_child(Ui.paragraph("The season is not over yet.", UiTheme.DIM))
		Ui.set_enabled(next, false)
		return
	_write_texts(season, summary)

	var cards := Ui.row(14)
	body.add_child(cards)
	_add_card(cards, "Champions", season.team(summary["champions"][0]), champion_text,
			"%s  ·  %d points" % [season.divisions[0].name,
			season.divisions[0].table()[0].points()])
	var final: Fixture = season.cup.fixtures(season.cup.round_count() - 1)[0]
	_add_card(cards, season.cup.name, season.team(summary["cup_winner"]), cup_text,
			"Final: %s %s %s" % [season.team_name(final.home), final.result.score_text(),
			season.team_name(final.away)] if final.is_played() else "")
	if season.own_id != "":
		_add_card(cards, "Your team", season.team(season.own_id),
				season.team_name(season.own_id), own_text)

	var lower := Ui.row(14)
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(lower)
	var moves := PanelContainer.new()
	moves.theme_type_variation = UiTheme.SLAB
	moves.custom_minimum_size.x = 390.0
	lower.add_child(moves)
	_fill_moves(moves)

	var past := PanelContainer.new()
	past.theme_type_variation = UiTheme.SLAB
	past.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lower.add_child(past)
	var past_lines := Ui.column(6)
	past.add_child(past_lines)
	_fill_past(past_lines)


func first_focus() -> Control:
	return next if next.focus_mode == Control.FOCUS_ALL else leave


## Where room is short, the cards are lower.
func fit() -> void:
	for kit in _kits:
		kit.custom_minimum_size = Vector2(40.0, 80.0) if is_roomy() else Vector2(28.0, 56.0)
	if _move_lines != null:
		_move_lines.add_theme_constant_override(&"separation", 6 if is_roomy() else 1)


## Begins the season after this one. If nothing follows, the season is left.
func go_on() -> void:
	if session.advance():
		close()
	else:
		Ui.go(session.exit_scene)


## The panel of the teams that change division: for each division those that
## leave it, upwards on the left and downwards on the right.
func _fill_moves(moves: Control) -> void:
	_move_lines = Ui.column(2)
	moves.add_child(_move_lines)
	var heading_line := Ui.row(10)
	_move_lines.add_child(heading_line)
	for title: String in ["Going up", "Going down"]:
		var caption := Ui.label(Ui.caps(title), UiTheme.CAPTION)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading_line.add_child(caption)
	for division in up_names.size():
		var from := Ui.label(Season.DIVISION_NAMES[division], UiTheme.SMALL)
		_move_lines.add_child(from)
		var pair := Ui.row(10)
		_move_lines.add_child(pair)
		for side: Array in [[up_names[division], UiTheme.COURT],
				[down_names[division], UiTheme.BRICK]]:
			var column := Ui.column(0)
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pair.add_child(column)
			for team_name: String in side[0]:
				column.add_child(_mover(team_name, side[1]))


## The large panel beside the teams that go up and down: the seasons so far.
func _fill_past(past_lines: Control) -> void:
	past_lines.add_child(Ui.label(Ui.caps("Seasons so far"), UiTheme.CAPTION))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 2)
	past_lines.add_child(grid)
	var titles: PackedStringArray = ["", "Champions", "Cup winners", "Your team"]
	for title in titles:
		grid.add_child(Ui.label(Ui.caps(title), UiTheme.SMALL))
	for line in history_lines:
		for column in line.size():
			var cell := Ui.label(line[column], UiTheme.SMALL)
			cell.add_theme_color_override(&"font_color", UiTheme.CHALK)
			if column > 0:
				cell.clip_text = true
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(cell)


func _write_texts(season: Season, summary: Dictionary) -> void:
	champion_text = season.team_name(summary["champions"][0])
	cup_text = season.team_name(summary["cup_winner"])
	for division in season.divisions.size():
		var up := PackedStringArray()
		for id: String in summary["promoted"][division]:
			up.append(season.team_name(id))
		var down := PackedStringArray()
		for id: String in summary["relegated"][division]:
			down.append(season.team_name(id))
		up_names.append(up)
		down_names.append(down)
	own_text = _own_line(summary)
	var entries := season.history.slice(maxi(season.history.size() - HISTORY_LINES, 0))
	for entry: Dictionary in entries:
		history_lines.append(PackedStringArray([str(entry["season"]),
				_name(season, entry["champions"][0]), _name(season, entry["cup_winner"]),
				_own_place(entry)]))


## What the season was like for the person's team, in a line.
func _own_line(summary: Dictionary) -> String:
	if int(summary["own_division"]) < 0:
		return ""
	var division: int = summary["own_division"]
	var place := "%s in the %s" % [Season.ordinal(summary["own_position"]),
			CareerText.division(division)]
	var own_id: String = summary["own_team"]
	if summary["champions"][0] == own_id:
		place = "Champions"
	elif (summary["promoted"][division] as Array).has(own_id):
		place += ": promoted"
	elif (summary["relegated"][division] as Array).has(own_id):
		place += ": relegated"
	var cup: String = summary["own_cup"]
	if cup == "Winner":
		return "%s  ·  cup winners" % place
	return "%s  ·  cup: out in the %s" % [place, cup.to_lower()] if cup != "" else place


## Where the person's team finished in a season of the past, in a few words.
func _own_place(entry: Dictionary) -> String:
	if int(entry["own_division"]) < 0:
		return "none"
	return "%s, %s" % [Season.ordinal(entry["own_position"]),
			CareerText.division(entry["own_division"])]


## The name of a team of the past, or its id if it plays no more.
func _name(season: Season, id: String) -> String:
	var found := season.team_name(id)
	return found if found != "" else id


## A card for a team that has something to show for the season: what it is,
## the kit, the name, and a line about it.
func _add_card(row: Control, caption: String, team: TeamData, title: String,
		detail: String) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	_cards.append(card)
	var line := Ui.row(12)
	card.add_child(line)
	var kit := KitView.new(40.0)
	kit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if team != null:
		kit.show_kit({"shirt": team.shirt, "shorts": team.shorts, "socks": team.socks})
	line.add_child(kit)
	_kits.append(kit)
	var texts := Ui.column(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(texts)
	var heading_label := Ui.label(Ui.caps(caption), UiTheme.CAPTION)
	heading_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(heading_label)
	texts.add_child(FitLabel.new(title, 24))
	if detail != "":
		var small_print := Ui.paragraph(detail, UiTheme.SMALL)
		small_print.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		small_print.max_lines_visible = 3
		texts.add_child(small_print)


## A line for a team that changes division, with the mark it has in the
## table.
func _mover(team_name: String, colour: Color) -> Control:
	var line := Ui.row(8)
	var mark := ColorRect.new()
	mark.color = colour
	mark.custom_minimum_size = Vector2(5.0, 16.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(mark)
	line.add_child(FitLabel.new(team_name, UiTheme.SIZE_SMALL + 1))
	return line
