# SPDX-License-Identifier: GPL-2.0-or-later
class_name DevelopmentPage
extends SummerPage
## How the players of the person's team have developed over the season: those
## who gained most first, those who lost most last, each with a bar that
## grows to the right for a gain and to the left for a loss. Enter opens the
## page about a player.

const INTRO := "Who played a lot has learned more, and so has who had a good season: a high " \
		+ "place, goals, balls won, few goals let in. The points are out of a hundred."

var rows: Array[DevelopmentRow] = []
var _people: Array[CareerPlayer] = []


func _init(of: SummerScreen = null) -> void:
	super(of)
	add_child(DevelopmentRow.headings())
	_people = session.career.development_report()
	var most := 0.0
	for member in _people:
		most = maxf(most, absf(member.rating_change()))
	for place in _people.size():
		var row := DevelopmentRow.new(_people[place], most)
		row.pressed.connect(open_player.bind(place))
		add_child(row)
		rows.append(row)
	add_child(Ui.paragraph(INTRO, UiTheme.SMALL))


func fit(roomy: bool) -> void:
	add_theme_constant_override(&"separation", 5 if roomy else 3)
	for row in rows:
		row.custom_minimum_size.y = 48.0 if roomy else 36.0


func chain() -> Array[Control]:
	var result: Array[Control] = []
	result.append_array(rows)
	return result


func link(_below: Control) -> void:
	Ui.close_sides(chain())


func hint() -> String:
	return "Enter or A on a player: more about him"


func open_player(place: int) -> CareerPlayerScreen:
	var about := CareerPlayerScreen.new(session.career, _people, place)
	screen.open(about)
	about.closed.connect(func() -> void: Ui.focus(rows[about.at]))
	return about
