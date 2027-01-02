# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerSquadSheet
extends HubSheet
## The squad of the person's team in a career: the six who start and the
## bench, each with his age, his rating, what he has played and scored, and
## how he changed last summer. Two players change places here, or the best
## six are lined up in one go; the small pitch shows who plays where. Enter
## on a player opens the page about him.

const SIX := "The six who start"
const BENCH := "The bench"
const SHEET_HINT := "Enter or A: about him   ·   X: change places"
const SHORT_HINT := "Enter or A: about him   ·   X: change"
const PICK_HINT := "Who changes places with %s?"
const LEGEND := "Season and career: matches · goals. Summer: how he changed last summer."
## What there is to say about "Best six": by how many points it would raise
## the overall, that it would only move people to where they belong, what that
## costs, or that there is nothing to do.
const BEST_BETTER := "%.1f points better than these six."
const BEST_IN_PLACE := "Everybody in his own position."
const BEST_LOWER := "Everybody in his own position, %.1f points less."
const BEST_ALREADY := "The best already play."
const NEEDS_KEEPER := "Only a goalkeeper can start in goal."
const SWAP_WIDTH := 40.0

var session: CareerSession
var rows: Array[CareerSquadRow] = []
## The button beside each row that picks the player to change places.
var swaps: Array[Button] = []
## The formation the team plays in, from now on.
var formation: UiChooser
var formation_note: Label
var view: LineUpView
var strength: Label
var best: Button
## Says what "Best six" would change.
var best_note: Label
## Says what cannot be done, in red.
var warning: Label

var _picked := -1
var _headings: Array[Control] = []


func _init(shown: CareerSession = null) -> void:
	super("Squad")
	session = shown
	var halves := Ui.row(20)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(halves)
	var list := Ui.column(3)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_stretch_ratio = 2.3
	halves.add_child(list)
	for place in TeamDatabase.SQUAD_SIZE:
		if place == 0 or place == MatchSim.TEAM_SIZE:
			var line := CareerSquadRow.headings(SIX if place == 0 else BENCH, SWAP_WIDTH + 6.0)
			list.add_child(line)
			_headings.append(line)
		_add_row(list, place)
	warning = EditorParts.note()
	list.add_child(warning)
	list.add_child(Ui.paragraph(LEGEND, UiTheme.SMALL))
	var side := Ui.column(8)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(side)
	strength = Ui.label("", UiTheme.CAPTION)
	side.add_child(strength)
	formation = UiChooser.new(Formation.NAMES, 0, 200.0)
	formation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formation.changed.connect(take_formation)
	side.add_child(formation)
	formation_note = Ui.paragraph("", UiTheme.SMALL)
	formation_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(formation_note)
	view = LineUpView.new()
	side.add_child(view)
	best = Ui.button("Best six", pick_best)
	side.add_child(best)
	best_note = Ui.paragraph("", UiTheme.SMALL)
	best_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(best_note)


func refresh() -> void:
	var members := session.career.squad()
	var team := session.career.own_team()
	for place in rows.size():
		var there := place < members.size()
		(rows[place].get_parent() as Control).visible = there
		if there:
			rows[place].show_member(members[place],
					team.role_at(place) if place < MatchSim.TEAM_SIZE else -1,
					session.season.number)
			rows[place].picked = place == _picked
	Ui.set_enabled(best, team != null)
	Ui.set_enabled(formation, team != null)
	if team == null:
		return
	formation.index = team.formation
	formation_note.text = Formation.ABOUT[team.formation]
	strength.text = "Who plays where  ·  overall %s" % CareerText.points(team.rating())
	view.show_six(members, KitPalette.kit_of(team), team.formation)
	_say_best(members, session.career.best_six_rating() - team.rating())


## Where room is short, the small pitch needs what there is, and the few words
## on the formation make way for it.
func fit(roomy: bool) -> void:
	formation_note.visible = roomy
	formation.custom_minimum_size.y = UiChooser.HEIGHT if roomy else 32.0
	for row in rows:
		row.custom_minimum_size.y = 42.0 if roomy else 31.0
		row.show_bar(roomy)
	for line in _headings:
		CareerSquadRow.show_bar_heading(line, roomy)


func chain() -> Array[Control]:
	var result: Array[Control] = []
	for row in rows:
		if (row.get_parent() as Control).visible:
			result.append(row)
	return result


func link(above: Control, below: Control) -> void:
	var shown := chain()
	for i in shown.size():
		var row := shown[i] as CareerSquadRow
		var swap := swaps[row.place]
		Ui.link(row, SIDE_RIGHT, swap)
		Ui.link(row, SIDE_LEFT, row)
		Ui.link(swap, SIDE_LEFT, row)
		Ui.link(swap, SIDE_RIGHT, best)
		Ui.link(swap, SIDE_TOP, swaps[row.place - 1] if i > 0 else above)
		Ui.link(swap, SIDE_BOTTOM, swaps[row.place + 1] if i + 1 < shown.size() else below)
		swap.focus_next = swap.get_path_to(shown[(i + 1) % shown.size()])
		swap.focus_previous = swap.get_path_to(row)
	Ui.link(best, SIDE_LEFT, swaps[MatchSim.TEAM_SIZE - 1] if not shown.is_empty() else best)
	Ui.link(best, SIDE_RIGHT, best)
	Ui.link(best, SIDE_TOP, formation)
	Ui.link(formation, SIDE_TOP, above)
	Ui.link(formation, SIDE_BOTTOM, best)
	formation.focus_next = formation.get_path_to(best)
	formation.focus_previous = formation.get_path_to(above)
	Ui.link(best, SIDE_BOTTOM, below)
	best.focus_next = best.get_path_to(below)
	best.focus_previous = best.get_path_to(shown[-1] if not shown.is_empty() else above)


func hint() -> String:
	if _picked < 0:
		return SHEET_HINT if hub.size.x >= 1200.0 else SHORT_HINT
	return PICK_HINT % session.career.squad()[_picked].data.name


func cancel() -> bool:
	if _picked < 0:
		return false
	_let_go()
	hub.refresh()
	hub.show_hint()
	return true


## Picks a player to change places with another one, or lets the one picked
## before change places with this one. Picked twice, he is let go.
func pick(place: int) -> void:
	var first := _picked
	EditorParts.say(warning, "")
	_picked = place if first < 0 else -1
	if first >= 0 and first != place:
		if session.career.change_places(first, place):
			Ui.play(&"change")
			session.save()
		else:
			EditorParts.say(warning, NEEDS_KEEPER)
	hub.refresh()
	hub.show_hint()
	Ui.focus(rows[place])


## The player who waits to change places with another one, or -1.
func picked() -> int:
	return _picked


## Lines up the best six and puts the others on the bench.
func pick_best() -> void:
	_let_go()
	session.career.pick_best_six()
	Ui.play(&"change")
	session.save()
	hub.refresh()


## Makes the team play in another formation. Somebody on the bench who is at
## home in the position that is wanted now comes in.
func take_formation(kind: int) -> void:
	_let_go()
	session.take_formation(kind as Formation.Kind)
	hub.refresh()


## Opens the page about a player. Whoever leafs on to another one there
## comes back to the row of that one.
func open_player(place: int) -> CareerPlayerScreen:
	var screen := CareerPlayerScreen.new(session.career, session.career.squad(), place)
	hub.open(screen)
	screen.closed.connect(func() -> void: Ui.focus(rows[screen.at]))
	return screen


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventJoypadButton
	if button == null or not button.pressed or button.button_index != JOY_BUTTON_X \
			or not is_visible_in_tree() or hub.above() != null:
		return
	var row := get_viewport().gui_get_focus_owner() as CareerSquadRow
	if row != null and rows.has(row):
		pick(row.place)
		get_viewport().set_input_as_handled()


func _add_row(list: Control, place: int) -> void:
	var line := Ui.row(6)
	list.add_child(line)
	var row := CareerSquadRow.new(place)
	row.pressed.connect(_on_row_pressed.bind(place))
	row.focus_entered.connect(_mark.bind(place))
	row.focus_exited.connect(_mark.bind(-1))
	line.add_child(row)
	rows.append(row)
	var swap := Ui.button("", pick.bind(place))
	swap.icon = UiTheme.icon(24, 24, EditorParts.SWAP)
	swap.tooltip_text = "Change places with another player"
	swap.expand_icon = true
	swap.custom_minimum_size = Vector2(SWAP_WIDTH, 28.0)
	EditorParts.compact(swap, 8.0, 3.0)
	swap.focus_entered.connect(_mark.bind(place))
	swap.focus_exited.connect(_mark.bind(-1))
	line.add_child(swap)
	swaps.append(swap)


## Lights up on the pitch who has the focus in the list.
func _mark(place: int) -> void:
	view.marked = place if place < MatchSim.TEAM_SIZE else -1


## Says what "Best six" would do for the overall, which would change by
## `gain`. The six are never changed without being asked to.
func _say_best(members: Array[CareerPlayer], gain: float) -> void:
	var in_place := true
	var order := Development.best_order(members, session.career.own_team().formation)
	for place in mini(MatchSim.TEAM_SIZE, members.size()):
		in_place = in_place and members[place].group() == order[place].group()
	var better := gain >= 0.0005
	if better:
		best_note.text = BEST_BETTER % (gain * 100.0)
	elif in_place:
		best_note.text = BEST_ALREADY
	else:
		best_note.text = BEST_LOWER % (-gain * 100.0) if gain <= -0.0005 else BEST_IN_PLACE
	best_note.add_theme_color_override(&"font_color", CareerText.UP if better else UiTheme.DUST)


func _let_go() -> void:
	_picked = -1
	EditorParts.say(warning, "")


func _on_row_pressed(place: int) -> void:
	if _picked >= 0:
		pick(place)
	else:
		open_player(place)
