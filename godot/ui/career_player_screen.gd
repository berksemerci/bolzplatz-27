# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerPlayerScreen
extends UiScreen
## The page about one player of a career: who he is, what he can do with his
## body and what with his skill, how that changed last summer, and what he has
## played and scored this season, in his career and for the person's team.
## Nothing can be changed here.
##
## Page up and page down, or LB and RB on a gamepad, leaf through the others
## he was opened with.


var career: Career
## The players to leaf through, and which of them is shown.
var people: Array[CareerPlayer] = []
var at := 0
var figure: FigureView
## Steps through the players.
var which: UiChooser
var title: FitLabel
var about: Label
## A line about his place in his team.
var status: Label
var overall: Label
var overall_change: Label
var worth: Label
var worth_note: Label
## For each rating: the bar, the points, the change.
var ratings: Array[Array] = []
## By how much his body and his skill changed last summer, on average.
var body_change: Label
var skill_change: Label
## How the last season went for him, if it was a good or a poor one.
var form_note: Label
var record: FactsTable
var leave: Button

var _rating_lines: Array[Control] = []


func _init(of: Career = null, shown: Array[CareerPlayer] = [], place := 0) -> void:
	super()
	heading = "Player"
	career = of
	people = shown
	at = place


func build() -> void:
	hint.text = "Page up and down, or LB and RB: other player   ·   Escape or B: back"
	var parts := Ui.row(20)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(parts)
	var stand := Ui.column(4)
	parts.add_child(stand)
	figure = FigureView.new(170.0, 236.0)
	# His face shows how old he is: the lines, and the hair that turns grey.
	figure.close_up = true
	stand.add_child(figure)
	var names := PackedStringArray()
	for i in people.size():
		names.append("Player %d of %d" % [i + 1, people.size()])
	which = UiChooser.new(names, at, 170.0)
	which.changed.connect(show_player)
	stand.add_child(which)
	status = Ui.paragraph("", UiTheme.SMALL)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stand.add_child(status)

	var who := Ui.column(8)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parts.add_child(who)
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	who.add_child(card)
	var lines := Ui.column(4)
	card.add_child(lines)
	title = FitLabel.new("", 28)
	lines.add_child(title)
	about = Ui.label("", UiTheme.DIM)
	about.clip_text = true
	lines.add_child(about)
	var figures := Ui.row(28)
	lines.add_child(figures)
	var left := Ui.column(0)
	figures.add_child(left)
	left.add_child(Ui.label(Ui.caps("Overall"), UiTheme.CAPTION))
	var points := Ui.row(10)
	left.add_child(points)
	overall = Ui.label("", UiTheme.TITLE)
	points.add_child(overall)
	overall_change = Ui.label("", UiTheme.STRONG)
	points.add_child(overall_change)
	var right := Ui.column(0)
	figures.add_child(right)
	right.add_child(Ui.label(Ui.caps("Worth"), UiTheme.CAPTION))
	worth = Ui.label("", UiTheme.TITLE)
	right.add_child(worth)
	worth_note = Ui.paragraph("", UiTheme.SMALL)
	lines.add_child(worth_note)
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	who.add_child(slab)
	record = FactsTable.new()
	record.custom_minimum_size.y = 110.0
	slab.add_child(record)

	var marks := PanelContainer.new()
	marks.theme_type_variation = UiTheme.SLAB
	marks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parts.add_child(marks)
	var list := Ui.column(1)
	marks.add_child(list)
	for i in PlayerScreen.RATING_NAMES.size():
		if i == 0:
			body_change = _add_heading(list, "Body", "last summer")
		elif i == PlayerAttributes.BODY_COUNT:
			skill_change = _add_heading(list, "Skill", "")
		_add_rating(list, PlayerScreen.RATING_NAMES[i])
	form_note = Ui.paragraph("", UiTheme.SMALL)
	list.add_child(form_note)

	leave = add_footer_button("Back", back)
	var chain: Array[Control] = [which, leave]
	Ui.link_column(chain)
	Ui.close_sides(chain)
	show_player(at)


func first_focus() -> Control:
	return which


## Where room is short, the lines and the figure are lower.
func fit() -> void:
	for line in _rating_lines:
		line.custom_minimum_size.y = 38.0 if is_roomy() else 26.0
	figure.custom_minimum_size = Vector2(224.0, 320.0) if is_roomy() else Vector2(170.0, 236.0)


## The player that is shown, or null.
func player() -> CareerPlayer:
	return people[at] if at < people.size() else null


## Shows another one of the players, round and round.
func show_player(place: int) -> void:
	if people.is_empty():
		return
	at = posmod(place, people.size())
	which.index = at
	var one := player()
	var team := career.team_of(one)
	title.text = one.data.name
	about.text = "%s  ·  number %d" % [CareerText.about(one), one.data.number]
	overall.text = CareerText.points(one.rating())
	overall_change.text = CareerText.change(one.rating_change())
	overall_change.add_theme_color_override(&"font_color",
			CareerText.change_colour(one.rating_change()))
	worth.text = CareerText.points(one.value())
	worth_note.text = CareerText.worth_note()
	status.text = _status(one, team)
	for i in ratings.size():
		var rating := PlayerAttributes.NAMES[i]
		var value: float = one.data.attributes.get(rating)
		var change: float = one.changes.get(String(rating), 0.0)
		(ratings[i][0] as RatingBar).rating = value
		(ratings[i][1] as Label).text = CareerText.points(value)
		(ratings[i][2] as Label).text = CareerText.change(change)
		(ratings[i][2] as Label).add_theme_color_override(&"font_color",
				CareerText.change_colour(change))
	for body: bool in [true, false]:
		var label := body_change if body else skill_change
		label.text = CareerText.change(one.change_of(body))
		label.add_theme_color_override(&"font_color", CareerText.change_colour(one.change_of(body)))
	form_note.text = CareerText.form_note(one)
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	record.show_table([["", 1.8, HORIZONTAL_ALIGNMENT_LEFT], ["Matches", 1.0, right],
			["Goals", 0.8, right]], _record_lines(one))
	if team != null:
		figure.show_figure(KitPalette.kit_of(team), one.data, one.data.is_keeper())


func _unhandled_input(event: InputEvent) -> void:
	var by := 0
	if event.is_action_pressed(&"ui_page_down"):
		by = 1
	elif event.is_action_pressed(&"ui_page_up"):
		by = -1
	elif event is InputEventJoypadButton and event.pressed:
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_RIGHT_SHOULDER:
			by = 1
		elif button == JOY_BUTTON_LEFT_SHOULDER:
			by = -1
	if by != 0 and above() == null:
		show_player(at + by)
		Ui.play(&"change")
		get_viewport().set_input_as_handled()
		return
	super(event)


func _status(one: CareerPlayer, team: TeamData) -> String:
	if team == null:
		return "He plays for no team."
	if one.retiring:
		return "He stops this summer."
	var place := team.players.find(one.data)
	var text := "On the bench"
	if place < MatchSim.TEAM_SIZE:
		text = "Starts"
		if CareerPlayer.group_of(place as PlayerSim.Role) != one.group():
			text = "Starts as a %s" % TeamDraft.KIND_NAMES[TeamDraft.kind_of(
					place as PlayerSim.Role)].to_lower()
	if team.id != career.own_id:
		text = "%s for %s" % [text, team.name]
	elif one.joined > 1:
		text = "%s, with the team since season %d" % [text, one.joined]
	return text + ". His last season" if Development.is_last_season(one) else text


## What he has played and scored: this season, in his career, and for the
## person's team if he has played for others too.
func _record_lines(one: CareerPlayer) -> Array[Dictionary]:
	var lines: Array[Dictionary] = [
		{"cells": PackedStringArray(["This season", str(one.season_matches),
				str(one.season_goals)])},
		{"cells": PackedStringArray(["In his career", str(one.matches), str(one.goals)])}]
	for entry in career.all_time_appearances(1 << 20):
		if entry["id"] == one.id and career.own_team() != null:
			lines.append({"cells": PackedStringArray(["For %s" % career.own_team().name,
					str(entry["matches"]), str(entry["goals"])])})
	return lines


## The line above the ratings of the body or of the skill. Returns the label for
## how much they changed.
func _add_heading(list: Control, called: String, about_change: String) -> Label:
	var line := Ui.row(12)
	list.add_child(line)
	var caption := Ui.label(Ui.caps(called), UiTheme.CAPTION)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(caption)
	line.add_child(Ui.label(about_change, UiTheme.SMALL))
	var change := Ui.label("", UiTheme.CAPTION)
	change.custom_minimum_size.x = 48.0
	change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(change)
	return change


func _add_rating(list: Control, called: String) -> void:
	var line := Ui.row(12)
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_child(line)
	_rating_lines.append(line)
	var caption := Ui.label(called, UiTheme.SMALL)
	caption.custom_minimum_size.x = 92.0
	line.add_child(caption)
	var bar := RatingBar.new(80.0, 12.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(bar)
	var value := Ui.label("", UiTheme.STRONG)
	value.custom_minimum_size.x = 28.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(value)
	var change := Ui.label("", UiTheme.CAPTION)
	change.custom_minimum_size.x = 48.0
	change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(change)
	ratings.append([bar, value, change])
