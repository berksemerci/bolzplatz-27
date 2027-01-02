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
	shade = UiBackdrop.Shade.SIDE


func build() -> void:
	var cup := session.cup
	var names: PackedStringArray = [cup.team_name(tie.home), cup.team_name(tie.away),
			"Nobody: just watch"]
	who = UiChooser.new(names, 0, 228.0)
	var halves := Ui.row(28)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(halves)
	var form := Ui.column(8)
	form.custom_minimum_size.x = 372.0
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	form.size_flags_stretch_ratio = 0.72
	halves.add_child(form)
	var line := UiRow.new("You play", who)
	form.add_child(line)
	var pair := Ui.row(14)
	pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair.size_flags_vertical = Control.SIZE_SHRINK_END
	halves.add_child(pair)
	for team in 2:
		cards.append(TeamCard.new(true))
		pair.add_child(cards[team])
		cards[team].formation.changed.connect(_on_formation_changed.bind(team))
	leave = add_footer_button("Back", back)
	kick_off = add_footer_button("Kick off", start, UiTheme.PRIMARY, true)
	hint.text = "Left and right: change   ·   Escape or B: back"
	who.changed.connect(_refresh.unbind(1))
	_refresh()


func first_focus() -> Control:
	return kick_off


## The two captains where the tie is played.
func scene_behind() -> StageShot:
	var setup := session.make_setup(tie, side())
	return StageShot.duel(setup, setup.place(Ui.grounds()), setup.time_of_day) if setup != null \
			else null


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
		Ui.set_enabled(cards[team].formation, team == side())
	_link_focus()


## The team the person plays takes another formation for the rest of the cup.
func _on_formation_changed(kind: int, team: int) -> void:
	session.cup.take_formation(tie.home if team == 0 else tie.away, kind as Formation.Kind)
	_refresh()


## Up and down go through the choice of the team and its formation.
func _link_focus() -> void:
	var choosers: Array[Control] = [who]
	if side() >= 0:
		choosers.append(cards[side()].formation)
	var chain := choosers.duplicate()
	chain.append(kick_off)
	Ui.link_column(chain)
	link_footer(choosers[-1], who)
	Ui.link(leave, SIDE_TOP, choosers[-1])
	Ui.link(leave, SIDE_BOTTOM, who)
	Ui.close_sides(choosers)
