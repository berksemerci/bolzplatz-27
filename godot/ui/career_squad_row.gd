# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerSquadRow
extends SquadRow
## One player of the squad of a career in a list: the line of a squad, and
## with it his age, how he changed last summer, and what he has played and
## scored this season and in all.

## How wide the columns after the name are.
const AGE := 34.0
const OVERALL := 28.0
const BAR := 60.0
const CHANGE := 60.0
const SEASON := 62.0
const CAREER := 72.0
## How wide the column of the rating is where the bar is left out.
const OVERALL_ALONE := 58.0
const GAP := 10
## The same where room is short.
const TIGHT_GAP := 6

var member: CareerPlayer
var age: Label
var change: Label
## Matches and goals, this season and in the whole career.
var season: Label
var career: Label
## A word after his name: that he stops this summer, as what he plays if that
## is not his own position, that this season is his last one, or that he is new.
var tag: Label


func _init(at := 0) -> void:
	super(at)
	_texts.add_theme_constant_override(&"separation", GAP)
	spot.custom_minimum_size.x = 26.0
	number.custom_minimum_size.x = 24.0
	tag = Ui.label("", UiTheme.CAPTION)
	_texts.add_child(tag)
	age = _column(AGE, UiTheme.SMALL)
	change = _column(CHANGE, UiTheme.CAPTION)
	season = _column(SEASON, UiTheme.SMALL)
	career = _column(CAREER, UiTheme.SMALL)
	bar.custom_minimum_size.x = BAR
	var order: Array[Control] = [spot, number, title, tag, age, bar, figure, change,
			season, career]
	for i in order.size():
		_texts.move_child(order[i], i)


## Shows a player. `as_role` is the position of the place he has among the
## five who start, or -1 for the bench. Whoever joined the team for the
## season with this number is called new, unless it is the first one.
func show_member(shown: CareerPlayer, as_role := -1, season_number := 0) -> void:
	member = shown
	show_player(shown.data)
	age.text = str(shown.age)
	change.text = CareerText.change(shown.rating_change())
	change.add_theme_color_override(&"font_color", CareerText.change_colour(shown.rating_change()))
	season.text = tally(shown.season_matches, shown.season_goals)
	career.text = tally(shown.matches, shown.goals)
	var elsewhere := as_role >= 0 \
			and CareerPlayer.group_of(as_role as PlayerSim.Role) != shown.group()
	tag.text = ""
	if shown.retiring:
		tag.text = "stops"
	elif elsewhere:
		tag.text = "as %s" % TeamDraft.KIND_SHORT[TeamDraft.kind_of(as_role as PlayerSim.Role)]
	elif Development.is_last_season(shown):
		tag.text = "last season"
	elif season_number > 1 and shown.joined == season_number:
		tag.text = "new"
	tag.visible = tag.text != ""
	tag.add_theme_color_override(&"font_color", CareerText.UP if tag.text == "new"
			else CareerText.DOWN)


## Where room is short, the bar is left out: the figure beside it says it. The
## columns stand closer together then, so that a name has room beside a tag.
func show_bar(shown: bool) -> void:
	bar.visible = shown
	figure.custom_minimum_size.x = OVERALL if shown else OVERALL_ALONE
	_texts.add_theme_constant_override(&"separation", GAP if shown else TIGHT_GAP)


## Matches and goals as they are written in a column: "12 · 3".
static func tally(matches: int, goals: int) -> String:
	return "%d · %d" % [matches, goals] if matches > 0 else CareerText.NO_CHANGE


## The line above a list of these rows: `caption` on the left and a word
## above every column. `room_after` is what stands to the right of the rows.
static func headings(caption: String, room_after := 0.0) -> HBoxContainer:
	var line := Ui.row(GAP)
	var text := Ui.label(Ui.caps(caption), UiTheme.CAPTION)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.clip_text = true
	line.add_child(text)
	for column: Array in [["Age", AGE], ["Overall", BAR + GAP + OVERALL], ["Summer", CHANGE],
			["Season", SEASON], ["Career", CAREER]]:
		var word := Ui.label(column[0], UiTheme.SMALL)
		word.custom_minimum_size.x = column[1]
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		word.add_theme_font_size_override(&"font_size", UiTheme.SIZE_SMALL - 1)
		line.add_child(word)
	var right := Control.new()
	right.custom_minimum_size.x = 14.0 - GAP + room_after
	right.set_meta(&"room_after", room_after)
	line.add_child(right)
	return line


## Makes the headings fit rows with or without the bar.
static func show_bar_heading(line: Control, shown: bool) -> void:
	(line.get_child(2) as Control).custom_minimum_size.x = BAR + GAP + OVERALL if shown \
			else OVERALL_ALONE
	var gap := GAP if shown else TIGHT_GAP
	line.add_theme_constant_override(&"separation", gap)
	var right := line.get_child(-1) as Control
	right.custom_minimum_size.x = 14.0 - gap + float(right.get_meta(&"room_after"))


func _column(width: float, kind: StringName) -> Label:
	var label := Ui.label("", kind)
	label.custom_minimum_size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_texts.add_child(label)
	return label
