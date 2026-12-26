# SPDX-License-Identifier: GPL-2.0-or-later
class_name RetirementsPage
extends SummerPage
## Who stops this summer: a card for everybody of the person's team with
## what he has played and scored, and a list of those of the other teams.

const NOBODY := "Nobody of your team stops this summer."
const NOBODY_ELSE := "Nobody of another team stops this summer."
const WHAT_NOW := "He plays no more after this summer. Newcomers for his place are already waiting."
const WHAT_NOW_ALL := "They play no more after this summer. Newcomers for their places are " \
		+ "already waiting."

## What is said about those of the person's team, one line for each.
var own_lines: Array[String] = []
var others: FactsTable


func _init(of: SummerScreen = null) -> void:
	super(of)
	var career := session.career
	var own: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for entry in career.retirements():
		(own if entry["team"] == career.own_id else rest).append(entry)
	var halves := Ui.row(20)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(halves)
	var left := Ui.column(8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.8
	halves.add_child(left)
	left.add_child(Ui.label(Ui.caps("From your team"), UiTheme.CAPTION))
	if own.is_empty():
		left.add_child(Ui.paragraph(NOBODY, UiTheme.HEADING))
	for entry in own:
		left.add_child(_card(entry, own.size() > 2))
	if not own.is_empty():
		left.add_child(Ui.paragraph(WHAT_NOW if own.size() == 1 else WHAT_NOW_ALL, UiTheme.SMALL))
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(slab)
	var list := Ui.column(4)
	slab.add_child(list)
	list.add_child(Ui.label(Ui.caps("Elsewhere in town"), UiTheme.CAPTION))
	others = FactsTable.new()
	list.add_child(others)
	var lines: Array[Dictionary] = []
	for entry in rest:
		lines.append({"cells": PackedStringArray([entry["name"], entry["team_name"],
				str(entry["age"]), str(entry["matches"]), str(entry["goals"])])})
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	others.show_table([["Player", 1.7, HORIZONTAL_ALIGNMENT_LEFT],
			["Team", 1.9, HORIZONTAL_ALIGNMENT_LEFT], ["Age", 0.5, right], ["Matches", 1.0, right],
			["Goals", 0.8, right]], lines, NOBODY_ELSE)


## A card for one who stops. With many of them the cards are flat.
func _card(entry: Dictionary, flat: bool) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	var lines := Ui.column(0)
	card.add_child(lines)
	lines.add_child(FitLabel.new(entry["name"], 20 if flat else 26))
	var about := "%s  ·  %d years  ·  %s, %s" % [TeamDraft.KIND_NAMES[TeamDraft.kind_of(
			entry["role"])], entry["age"], CareerText.matches(entry["matches"]),
			CareerText.goals(entry["goals"])]
	own_lines.append("%s: %s" % [entry["name"], about])
	lines.add_child(Ui.paragraph(about, UiTheme.SMALL))
	return card
