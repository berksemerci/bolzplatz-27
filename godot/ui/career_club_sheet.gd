# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerClubSheet
extends HubSheet
## The club of a career in the hub: the target of the season and how it
## stands, what the team has won since the career began, how its matches are
## played, which can be changed here, and three lists to choose from: the
## best scorers of all its seasons, the players with the most matches, and the
## seasons themselves.

const SEASONS_ON_A_PAGE := 10
const NAMES_IN_A_LIST := 10
const SCORERS := "Top scorers"
const APPEARANCES := "Most matches"
const NOTHING_YET := "Nobody yet. The lists fill as matches are played."
const NO_SEASON_YET := "No season is over yet."
const FROM_NEXT := "Counts from the next match on"

var session: CareerSession
var target_title: FitLabel
var target_note: Label
var standing: Label
## For each line of the honours what it counts and the number.
var honours: Array[Array] = []
## How long a half lasts in the matches on the pitch, and how well the
## computer plays in them.
var half: UiChooser
var level: UiChooser
## Which list is shown.
var which: UiChooser
var table: FactsTable

var _left: Container
var _target: Container
var _won: Container
var _form: Control
var _form_caption: Label


func _init(shown: CareerSession = null) -> void:
	super("Club")
	session = shown
	var halves := Ui.row(20)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(halves)
	_left = Ui.column(10)
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left.size_flags_stretch_ratio = 0.62
	halves.add_child(_left)
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	_left.add_child(card)
	_target = Ui.column(2)
	card.add_child(_target)
	_target.add_child(Ui.label("Target of the season", UiTheme.CAPTION))
	target_title = FitLabel.new("", 24)
	_target.add_child(target_title)
	standing = Ui.label("", UiTheme.STRONG)
	standing.clip_text = true
	_target.add_child(standing)
	target_note = Ui.paragraph("", UiTheme.SMALL)
	_target.add_child(target_note)
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.add_child(slab)
	_won = Ui.column(3)
	slab.add_child(_won)
	_won.add_child(Ui.label("Honours", UiTheme.CAPTION))
	for i in Season.DIVISION_NAMES.size() + 4:
		_add_honour(_won)
	_form = Ui.column(4)
	_form_caption = Ui.label("Your matches on the pitch", UiTheme.CAPTION)
	_form.add_child(_form_caption)
	half = UiChooser.new(QuickMatchScreen.HALF_NAMES, 0, 176.0)
	level = UiChooser.new(QuickMatchScreen.LEVEL_NAMES, 0, 176.0)
	for chooser: UiChooser in [half, level]:
		chooser.around = false
		chooser.changed.connect(_on_matches_changed.unbind(1))
		chooser.focus_entered.connect(_show_hint)
		chooser.focus_exited.connect(_show_hint)
		_form.add_child(UiRow.new("Half length" if chooser == half else "Computer", chooser))
	var lists := PanelContainer.new()
	lists.theme_type_variation = UiTheme.SLAB
	lists.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var right := Ui.column(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(right)
	right.add_child(lists)
	right.add_child(_form)
	var list := Ui.column(6)
	lists.add_child(list)
	which = UiChooser.new(PackedStringArray([SCORERS, APPEARANCES]), 0, 300.0)
	which.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	which.changed.connect(_show_list.unbind(1))
	list.add_child(which)
	table = FactsTable.new()
	list.add_child(table)


func refresh() -> void:
	var career := session.career
	var target := career.target
	target_title.text = target.get("text", "None")
	standing.text = session.standing()
	var course := session.course()
	standing.add_theme_color_override(&"font_color",
			CareerText.change_colour(course) if course != 0 else UiTheme.CHALK)
	target_note.visible = not target.is_empty()
	if not target.is_empty():
		target_note.text = "Rated %s of %d in the %s." % [
				Season.ordinal(target["rank"]), Season.DIVISION_SIZE,
				CareerText.division(target["division"])]
	var won := career.honours()
	var shown: Array[Array] = []
	for division in Season.DIVISION_NAMES.size():
		shown.append(["Titles, %s" % Season.DIVISION_NAMES[division], won["titles"][division]])
	shown.append_array([["Titles, %s" % session.season.cup.name, won["cups"]],
			["Promotions", won["promotions"]], ["Relegations", won["relegations"]],
			["Targets met", "%d of %d" % [won["targets_met"], won["seasons"]]]])
	for i in honours.size():
		(honours[i][0] as Label).text = shown[i][0]
		(honours[i][1] as Label).text = str(shown[i][1])
		var some: bool = shown[i][1] is int and shown[i][1] > 0
		(honours[i][1] as Label).add_theme_color_override(&"font_color",
				UiTheme.CHALK if some or shown[i][1] is String else UiTheme.FENCE.lightened(0.2))
	# Whoever only watches plays no match.
	_form.visible = career.own_team() != null
	half.index = _nearest_half(session.half_seconds)
	level.index = session.level
	_name_lists()
	_show_list()


## Where room is short, everything on the left stands closer together.
func fit(roomy: bool) -> void:
	_left.add_theme_constant_override(&"separation", 10 if roomy else 6)
	_target.add_theme_constant_override(&"separation", 2 if roomy else 0)
	_won.add_theme_constant_override(&"separation", 1 if roomy else 0)
	for line in honours:
		(line[1] as Label).add_theme_font_size_override(&"font_size",
				UiTheme.SIZE_SMALL + 1 if roomy else UiTheme.SIZE_SMALL)
	_form_caption.visible = roomy
	for chooser: UiChooser in [half, level]:
		chooser.custom_minimum_size.y = UiChooser.HEIGHT if roomy else 26.0
		var line := chooser.get_parent().get_parent() as UiRow
		line.custom_minimum_size.y = 46.0 if roomy else 34.0


func chain() -> Array[Control]:
	return [which, half, level] if _form.visible else [which]


func link(_above: Control, _below: Control) -> void:
	for chooser: Control in chain():
		Ui.link(chooser, SIDE_LEFT, chooser)
		Ui.link(chooser, SIDE_RIGHT, chooser)


func hint() -> String:
	return FROM_NEXT if half.has_focus() or level.has_focus() else ""


func _show_hint() -> void:
	if hub != null:
		hub.show_hint()


func _on_matches_changed() -> void:
	session.set_matches(QuickMatchScreen.HALF_SECONDS[half.index], level.index)
	_show_hint()


## The length to choose from that comes closest to this one.
static func _nearest_half(seconds: float) -> int:
	var nearest := 0
	for i in QuickMatchScreen.HALF_SECONDS.size():
		if absf(QuickMatchScreen.HALF_SECONDS[i] - seconds) \
				< absf(QuickMatchScreen.HALF_SECONDS[nearest] - seconds):
			nearest = i
	return nearest


## The seasons that are over stand on pages of ten, the latest ones first.
func _name_lists() -> void:
	var names := PackedStringArray([SCORERS, APPEARANCES])
	var last := session.career.seasons.size()
	if last <= SEASONS_ON_A_PAGE:
		names.append("Seasons so far")
	else:
		while last > 0:
			var first := maxi(last - SEASONS_ON_A_PAGE + 1, 1)
			names.append("Seasons %d to %d" % [first, last] if first < last
					else "Season %d" % last)
			last = first - 1
	which.labels = names


func _show_list() -> void:
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	if which.index < 2:
		var scorers := which.index == 0
		var entries := session.career.all_time_scorers(NAMES_IN_A_LIST) if scorers \
				else session.career.all_time_appearances(NAMES_IN_A_LIST)
		var goals: Array = ["Goals", 0.7, right]
		var matches: Array = ["Matches", 0.8, right]
		table.show_table([["", 0.35, right], ["Player", 2.4, left], ["Seasons", 0.9, left],
				goals if scorers else matches, matches if scorers else goals],
				_people_lines(entries, scorers), NOTHING_YET)
		return
	table.show_table([["", 0.3, right], ["Finished", 1.75, left], ["Cup", 1.1, left],
			["Target", 1.6, left], ["", 0.62, left], ["Top scorer", 1.7, left]],
			_season_lines(which.index - 2), NO_SEASON_YET)


## One line for each of the best of all time. Those who still play for the
## team are marked.
func _people_lines(entries: Array[Dictionary], goals_first: bool) -> Array[Dictionary]:
	var there := {}
	for member in session.career.squad():
		there[member.id] = true
	var lines: Array[Dictionary] = []
	for i in entries.size():
		var entry := entries[i]
		var played := "%d to %d" % [entry["first"], entry["last"]]
		if entry["first"] == entry["last"]:
			played = str(entry["first"])
		var counts := [str(entry["goals"]), str(entry["matches"])]
		if not goals_first:
			counts.reverse()
		lines.append({"cells": PackedStringArray([str(i + 1), entry["name"], played, counts[0],
				counts[1]]), "own": there.has(entry["id"])})
	return lines


func _season_lines(page: int) -> Array[Dictionary]:
	var seasons := session.career.seasons
	var last := seasons.size() - page * SEASONS_ON_A_PAGE
	var lines: Array[Dictionary] = []
	for i in range(last - 1, maxi(last - SEASONS_ON_A_PAGE, 0) - 1, -1):
		var entry := seasons[i]
		var scorers: Array = entry["scorers"]
		var best := "%s (%d)" % [scorers[0]["name"], scorers[0]["goals"]] \
				if not scorers.is_empty() else ""
		lines.append({"cells": PackedStringArray([str(entry["season"]), CareerText.finish(entry),
				entry["cup"], entry["target"], "met" if entry["met"] else "missed", best]),
				"colours": {4: CareerText.UP if entry["met"] else CareerText.DOWN}})
	return lines


func _add_honour(list: Control) -> void:
	var line := Ui.row(12)
	list.add_child(line)
	var what := Ui.label("", UiTheme.SMALL)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.clip_text = true
	line.add_child(what)
	var count := Ui.label("", UiTheme.STRONG)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(count)
	honours.append([what, count])
