# SPDX-License-Identifier: GPL-2.0-or-later
class_name TieScreen
extends UiScreen
## Before a tie of a cup that the person has picked to play: the two teams
## as the quick match shows them, and the choice of which of them to play,
## or to watch the computer play both.

## The cup the tie belongs to, and the tie. Set them before the screen is
## built.
var session: CupSession
var tie: Fixture
var who: UiChooser
var cards: Array[TeamCard] = []
var leave: Button
var kick_off: Button


func _init() -> void:
	super()
	heading = "Cup tie"


func build() -> void:
	var cup := session.cup
	var names: PackedStringArray = [cup.team_name(tie.home), cup.team_name(tie.away),
			"Nobody: just watch"]
	who = UiChooser.new(names, 0, 260.0)
	var above := Ui.spring()
	above.size_flags_stretch_ratio = 0.35
	body.add_child(above)
	var pair := Ui.row(14)
	body.add_child(pair)
	for team in 2:
		cards.append(TeamCard.new())
		pair.add_child(cards[team])
	var line := UiRow.new("You play", who)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.custom_minimum_size.x = 560.0
	body.add_child(line)
	var below := Ui.spring()
	below.size_flags_stretch_ratio = 0.65
	body.add_child(below)
	leave = add_footer_button("Back", back)
	kick_off = add_footer_button("Kick off", start, UiTheme.PRIMARY, true)
	hint.text = "Left and right: change   ·   Escape or B: back"
	who.changed.connect(_refresh.unbind(1))
	var chain: Array[Control] = [who, kick_off]
	Ui.link_column(chain)
	var buttons: Array[Control] = [leave, kick_off]
	Ui.link_row(buttons, true)
	Ui.link(leave, SIDE_TOP, who)
	Ui.link(leave, SIDE_BOTTOM, who)
	who.focus_next = who.get_path_to(leave)
	leave.focus_previous = leave.get_path_to(who)
	leave.focus_next = leave.get_path_to(kick_off)
	kick_off.focus_previous = kick_off.get_path_to(leave)
	var only: Array[Control] = [who]
	Ui.close_sides(only)
	_refresh()


func first_focus() -> Control:
	return kick_off


## Where room is short, the cards leave out the five who start.
func fit() -> void:
	for card in cards:
		SeasonStartScreen.show_squad(card, is_roomy())


## The side the person plays: 0 or 1, or -1 to watch.
func side() -> int:
	return who.index if who.index < 2 else -1


## Starts the tie on the pitch.
func start() -> void:
	session.play(tie, side())


## Shows the two teams in the kits they will wear.
func _refresh() -> void:
	var setup := session.make_setup(tie, side())
	if setup == null:
		return
	var kits := setup.kits()
	for team in 2:
		cards[team].show_team(setup.teams[team], kits[team], "%s  ·  %s" % [
				"Home" if team == 0 else "Away", "you" if setup.is_human(team) else "computer"])
