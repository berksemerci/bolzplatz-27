# SPDX-License-Identifier: GPL-2.0-or-later
class_name NewcomersPage
extends SummerPage
## The youngsters who would like to join the person's team. Each can take
## the place of a player who stops, or of one who is let go for him; the two
## stand side by side to be compared. What is not decided here the career
## settles when the summer goes on, and a line says beforehand what it will
## do.

const REST_NAMES: PackedStringArray = ["Leave it to the career", "Only fill open places"]
const NOBODY := "There are no more newcomers this summer."
const NOTHING_LEFT := "When you go on, nobody else joins the team."

var rows: Array[PersonRow] = []
## The newcomer who is chosen, or null.
var current: CareerPlayer
## Whose place he would take.
var instead: UiChooser
var duel: PlayerDuel
var take: Button
## What happens with the rest when the summer goes on.
var rest: UiChooser
var plan_text: Label
## Why he cannot take that place, in red.
var warning: Label
## What the worth of the newcomer who is chosen is made of.
var worth_note: Label

## Those the chooser can stand on, in its order.
var _places: Array[CareerPlayer] = []
var _list: VBoxContainer
var _form: Control
var _slab: Control
var _headings: Control
var _nobody: Label
var _mouse := MouseWatch.new()
var _said: Label


func _init(of: SummerScreen = null) -> void:
	super(of)
	add_child(_mouse)
	var halves := Ui.row(20)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(halves)
	var left := Ui.column(6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(left)
	_headings = PersonRow.headings("Would like to join")
	left.add_child(_headings)
	_nobody = Ui.paragraph(NOBODY, UiTheme.HEADING)
	left.add_child(_nobody)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(scroll)
	_list = Ui.column(4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	left.add_child(Ui.paragraph(CareerText.ages_note(), UiTheme.SMALL))
	worth_note = Ui.paragraph(CareerText.worth_note(), UiTheme.SMALL)
	left.add_child(worth_note)
	_said = Ui.paragraph("", UiTheme.SMALL)
	_said.add_theme_color_override(&"font_color", CareerText.UP)
	_said.visible = false
	left.add_child(_said)
	rest = UiChooser.new(REST_NAMES, 0, 250.0)
	rest.changed.connect(_say_plan.unbind(1))
	var remaining := Ui.column(6)
	# Whoever only watches has nothing to leave to the career.
	remaining.visible = session != null and session.career.own_team() != null
	left.add_child(remaining)
	remaining.add_child(EditorParts.row("When you go on", rest))
	plan_text = Ui.paragraph("", UiTheme.SMALL)
	remaining.add_child(plan_text)

	var slab := PanelContainer.new()
	_slab = slab
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(slab)
	_form = Ui.column(6)
	slab.add_child(_form)
	instead = UiChooser.new(PackedStringArray(), 0, 260.0)
	instead.changed.connect(_show_duel.unbind(1))
	_form.add_child(EditorParts.row("In place of", instead))
	duel = PlayerDuel.new()
	_form.add_child(duel)
	warning = EditorParts.note()
	_form.add_child(warning)
	take = Ui.button("Take him", take_current)
	_form.add_child(take)


func refresh() -> void:
	var newcomers := session.career.newcomers()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	rows.clear()
	for newcomer in newcomers:
		var row := PersonRow.new(newcomer)
		row.pressed.connect(_on_row_pressed.bind(row))
		row.focus_entered.connect(_on_row_focused.bind(row))
		_list.add_child(row)
		rows.append(row)
	# The empty panel keeps its place, so that nothing moves.
	_form.visible = not newcomers.is_empty()
	_slab.self_modulate.a = 1.0 if _form.visible else 0.0
	_headings.visible = _form.visible
	_nobody.visible = not _form.visible
	if not newcomers.has(current):
		current = newcomers[0] if not newcomers.is_empty() else null
	fit(screen.is_roomy())
	_say_plan()
	choose(current)


func fit(roomy: bool) -> void:
	for row in rows:
		row.custom_minimum_size.y = 42.0 if roomy else 34.0


func first_focus() -> Control:
	return _row_of(current)


func chain() -> Array[Control]:
	var result: Array[Control] = []
	result.append_array(rows)
	if session.career.own_team() != null:
		result.append(rest)
	return result


func link(below: Control) -> void:
	var above := chain()
	for row in rows:
		Ui.link(row, SIDE_LEFT, row)
		Ui.link(row, SIDE_RIGHT, instead)
	Ui.link(rest, SIDE_LEFT, rest)
	Ui.link(rest, SIDE_RIGHT, rest)
	if current == null:
		return
	var back := _row_of(current)
	Ui.link(instead, SIDE_TOP, back)
	Ui.link(instead, SIDE_BOTTOM, take)
	Ui.link(instead, SIDE_LEFT, instead)
	Ui.link(instead, SIDE_RIGHT, instead)
	Ui.link(take, SIDE_TOP, instead)
	Ui.link(take, SIDE_BOTTOM, below)
	Ui.link(take, SIDE_LEFT, back)
	Ui.link(take, SIDE_RIGHT, take)
	instead.focus_previous = instead.get_path_to(back)
	instead.focus_next = instead.get_path_to(take)
	take.focus_previous = take.get_path_to(instead)
	take.focus_next = take.get_path_to(above[-1])


func leaves_to_career() -> bool:
	return rest.index == 0


func hint() -> String:
	return "Right, or Enter or A: whose place he takes"


## Shows a newcomer beside the player whose place he would take if the
## career had its way.
func choose(newcomer: CareerPlayer) -> void:
	current = newcomer
	for row in rows:
		row.current = row.member == newcomer
	if newcomer == null:
		return
	worth_note.text = CareerText.worth_note(newcomer)
	_name_places(_suggestion_for(newcomer))
	_show_duel()
	screen.link_focus()


## The player whose place the newcomer who is chosen would take.
func place_taken() -> CareerPlayer:
	return _places[instead.index] if instead.index < _places.size() else null


## Takes the newcomer who is chosen. If somebody who could have stayed has
## to go for him, that is asked about first.
func take_current() -> void:
	var leaving := place_taken()
	if current == null or session.career.signing_problem(current, leaving) != "":
		return
	if leaving.retiring:
		_sign(current, leaving)
		return
	var question := QuestionScreen.new("Let %s go?" % leaving.data.name,
			"%s takes his place, and %s leaves the career for good." % [current.data.name,
			leaving.data.name], ["Take %s" % current.data.name, "Keep %s" % leaving.data.name])
	screen.open(question)
	question.answered.connect(_on_answered.bind(current, leaving))


func _on_answered(index: int, newcomer: CareerPlayer, leaving: CareerPlayer) -> void:
	if index == 0:
		_sign(newcomer, leaving)


func _sign(newcomer: CareerPlayer, leaving: CareerPlayer) -> void:
	if not session.career.sign(newcomer, leaving):
		return
	Ui.play(&"accept")
	_said.text = "%s has joined the team in place of %s." % [newcomer.data.name,
			leaving.data.name]
	_said.visible = true
	screen.decided()
	Ui.focus(first_focus() if first_focus() != null else screen.next)


## The player the career would replace with this newcomer. Without one it is
## somebody who stops, or else the one of his kind who is worth least.
func _suggestion_for(newcomer: CareerPlayer) -> CareerPlayer:
	for signing in session.career.suggested_signings():
		if signing[0] == newcomer:
			return signing[1]
	var found: CareerPlayer = null
	for member in session.career.squad():
		if member.group() != newcomer.group():
			continue
		if found == null or (member.retiring and not found.retiring) \
				or (member.retiring == found.retiring and member.value() < found.value()):
			found = member
	return found


## Fills the chooser: those who stop first, then those who play the same
## kind of position, then the others.
func _name_places(wanted: CareerPlayer) -> void:
	_places = session.career.squad()
	_places.sort_custom(func(a: CareerPlayer, b: CareerPlayer) -> bool:
		if a.retiring != b.retiring:
			return a.retiring
		if a.group() != b.group():
			return absi(a.group() - current.group()) < absi(b.group() - current.group()) \
					or (absi(a.group() - current.group()) == absi(b.group() - current.group())
					and a.group() < b.group())
		return a.value() < b.value() or (a.value() == b.value() and a.id < b.id))
	var names := PackedStringArray()
	for member in _places:
		names.append("%s, %s" % [member.data.name, "stops" if member.retiring
				else TeamDraft.KIND_SHORT[int(member.group())]])
	instead.labels = names
	instead.index = maxi(_places.find(wanted), 0)


func _show_duel() -> void:
	var leaving := place_taken()
	if current == null or leaving == null:
		return
	duel.show_pair(leaving, current, "Stops" if leaving.retiring else "Leaves", "Newcomer")
	var problem := session.career.signing_problem(current, leaving)
	EditorParts.say(warning, problem)
	take.text = "Take %s" % current.data.name
	Ui.set_enabled(take, problem == "")


## Says what will happen with the newcomers nobody has decided about.
func _say_plan() -> void:
	var parts := PackedStringArray()
	for signing in session.career.suggested_signings():
		var newcomer: CareerPlayer = signing[0]
		var leaving: CareerPlayer = signing[1]
		if leaving.retiring:
			parts.append("%s follows %s, who stops." % [newcomer.data.name, leaving.data.name])
		elif leaves_to_career():
			parts.append("%s takes the place of %s, who leaves." % [newcomer.data.name,
					leaving.data.name])
	plan_text.text = " ".join(parts) if not parts.is_empty() else NOTHING_LEFT


## The row of a newcomer, or null.
func _row_of(newcomer: CareerPlayer) -> PersonRow:
	for row in rows:
		if row.member == newcomer:
			return row
	return null


## Enter on the newcomer who is chosen leads on to whose place he takes.
func _on_row_pressed(row: PersonRow) -> void:
	if current != row.member:
		choose(row.member)
	elif not _mouse.leads():
		Ui.focus(instead)


func _on_row_focused(row: PersonRow) -> void:
	if not _mouse.leads():
		choose(row.member)
