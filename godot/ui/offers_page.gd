# SPDX-License-Identifier: GPL-2.0-or-later
class_name OffersPage
extends SummerPage
## The swaps other teams offer this summer: which player they would give for
## which of the person's team, side by side, to be taken or turned down. And
## the one swap a summer the person can ask another team for. An offer nobody
## answers is turned down when the season starts.

const NONE := "No team offers a swap this summer."
const NONE_LEFT := "No offer is left."
const ASK_NOTE := "You can ask one team for a player this summer. It agrees if yours is worth " \
		+ "as much: his overall, and more the younger he is."
const ASKED_NOTE := "You have asked for a player this summer."
const UNANSWERED := "Offers you do not answer are turned down when the season starts."

var rows: Array[Button] = []
## The offer that is shown, or null.
var current: SwapOffer
var duel: PlayerDuel
var accept: Button
var decline: Button
var ask: Button

var _list: VBoxContainer
var _form: Control
var _slab: Control
var _nothing: Label
var _said: Label
var _ask_note: Label
var _mouse := MouseWatch.new()
var _answered := false


func _init(of: SummerScreen = null) -> void:
	super(of)
	add_child(_mouse)
	var halves := Ui.row(20)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(halves)
	var left := Ui.column(8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.8
	halves.add_child(left)
	left.add_child(Ui.label(Ui.caps("Offers"), UiTheme.CAPTION))
	_nothing = Ui.paragraph("", UiTheme.HEADING)
	left.add_child(_nothing)
	_list = Ui.column(4)
	left.add_child(_list)
	_said = Ui.paragraph("", UiTheme.SMALL)
	_said.add_theme_color_override(&"font_color", CareerText.UP)
	_said.visible = false
	left.add_child(_said)
	left.add_child(Ui.spring())
	_ask_note = Ui.paragraph("", UiTheme.SMALL)
	left.add_child(_ask_note)
	ask = Ui.button("Ask for a player", ask_for_player)
	left.add_child(ask)

	var slab := PanelContainer.new()
	_slab = slab
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(slab)
	_form = Ui.column(8)
	slab.add_child(_form)
	duel = PlayerDuel.new()
	_form.add_child(duel)
	_form.add_child(Ui.paragraph(UNANSWERED, UiTheme.SMALL))
	var answers := Ui.row(12)
	_form.add_child(answers)
	accept = Ui.button("Make the swap", accept_current)
	accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	answers.add_child(accept)
	decline = Ui.button("Turn it down", decline_current)
	decline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	answers.add_child(decline)


func refresh() -> void:
	var offers := session.career.offers()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	rows.clear()
	for offer in offers:
		var row := OfferRow.new(offer, session.career.team(offer.team_id))
		row.pressed.connect(_on_row_pressed.bind(row))
		row.focus_entered.connect(_on_row_focused.bind(row))
		_list.add_child(row)
		rows.append(row)
	# The empty panel keeps its place, so that nothing moves.
	_form.visible = not offers.is_empty()
	_slab.self_modulate.a = 1.0 if _form.visible else 0.0
	_nothing.visible = offers.is_empty()
	_nothing.text = NONE_LEFT if _answered else NONE
	var can_ask := session.career.can_ask()
	_ask_note.text = ASK_NOTE if can_ask else ASKED_NOTE
	_ask_note.visible = session.career.own_team() != null
	ask.visible = _ask_note.visible
	Ui.set_enabled(ask, can_ask)
	if not offers.has(current):
		current = offers[0] if not offers.is_empty() else null
	choose(current)


func first_focus() -> Control:
	for row in rows:
		if (row as OfferRow).offer == current:
			return row
	return ask if ask.focus_mode == Control.FOCUS_ALL and ask.visible else null


func chain() -> Array[Control]:
	var result: Array[Control] = []
	result.append_array(rows)
	if ask.focus_mode == Control.FOCUS_ALL and ask.visible:
		result.append(ask)
	return result


## The answer the way from the list leads to. It is the one that asks once
## more: whoever presses twice has not turned anything down.
func first_answer() -> Control:
	return accept


## The answers stand to the right of the list, first_answer() before the one
## that turns the offer down at once.
func link(below: Control) -> void:
	var there := chain()
	for control in there:
		Ui.link(control, SIDE_LEFT, control)
		Ui.link(control, SIDE_RIGHT, first_answer() if current != null else control)
	if current == null:
		return
	var back := first_focus()
	for button: Control in [accept, decline]:
		Ui.link(button, SIDE_TOP, back)
		Ui.link(button, SIDE_BOTTOM, below)
	Ui.link(accept, SIDE_LEFT, back)
	Ui.link(accept, SIDE_RIGHT, decline)
	Ui.link(decline, SIDE_LEFT, accept)
	Ui.link(decline, SIDE_RIGHT, decline)
	accept.focus_previous = accept.get_path_to(back)
	accept.focus_next = accept.get_path_to(decline)
	decline.focus_previous = decline.get_path_to(accept)
	decline.focus_next = decline.get_path_to(below)


func hint() -> String:
	return "Right, or Enter or A: your answer" if current != null else super()


## Shows the two players of an offer side by side.
func choose(offer: SwapOffer) -> void:
	current = offer
	for row: OfferRow in rows:
		row.current = row.offer == offer
	if offer == null:
		return
	duel.show_pair(offer.yours, offer.theirs, "Yours",
			session.career.team(offer.team_id).name)
	screen.link_focus()


## Makes the swap that is shown, once somebody has said yes to it.
func accept_current() -> void:
	if current == null:
		return
	var team := session.career.team(current.team_id).name
	var question := QuestionScreen.new("Give %s for %s?" % [current.yours.data.name,
			current.theirs.data.name], "%s goes to %s and %s comes to your team." % [
			current.yours.data.name, team, current.theirs.data.name],
			["Make the swap", "Keep %s" % current.yours.data.name])
	screen.open(question)
	question.answered.connect(_on_answered.bind(current))


func decline_current() -> void:
	if current == null:
		return
	var team := session.career.team(current.team_id).name
	session.career.decline_offer(current)
	_say("The offer of %s is turned down." % team)


## Lays the list of the players of the other teams over the summer.
func ask_for_player() -> SwapScreen:
	var asking := SwapScreen.new(session)
	screen.open(asking)
	asking.closed.connect(_on_asked.bind(asking))
	return asking


func _on_answered(index: int, offer: SwapOffer) -> void:
	if index == 0 and session.career.accept_offer(offer):
		_say(joined_text(offer.theirs, offer.yours, session.career.team(offer.team_id)))


func _on_asked(asking: SwapScreen) -> void:
	if asking.got != null:
		_say(joined_text(asking.got, asking.given, session.career.team_of(asking.given)))


## What a swap came to, in a sentence.
static func joined_text(theirs: CareerPlayer, mine: CareerPlayer, team: TeamData) -> String:
	return "%s plays for your team now, and %s for %s." % [theirs.data.name, mine.data.name,
			team.name]


func _say(text: String) -> void:
	_answered = true
	_said.text = text
	_said.visible = true
	Ui.play(&"accept")
	screen.decided()
	Ui.focus(screen.first_focus())


func _on_row_pressed(row: OfferRow) -> void:
	if current != row.offer:
		choose(row.offer)
	elif not _mouse.leads():
		Ui.focus(first_answer())


func _on_row_focused(row: OfferRow) -> void:
	if not _mouse.leads():
		choose(row.offer)
