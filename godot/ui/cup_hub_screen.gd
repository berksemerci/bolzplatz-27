# SPDX-License-Identifier: GPL-2.0-or-later
class_name CupHubScreen
extends UiScreen
## Where a cup on its own is played from: the tree, the tie that is up next,
## and the buttons to play it. With a team of one's own in the cup, its tie
## is the one to play and the rest of the round follows by itself. Without
## one, any tie of the round can be picked and played, or given a quick
## result, one at a time or the whole round at once.

## What the button that leads on does.
enum Step { OWN_TIE, PICKED_TIE, WINNER }

const STEP_NAMES: PackedStringArray = ["Play your tie", "Play this tie", "The winner"]
const HINT_WIDE := "Left and right: other tie   ·   Escape or B: back"
## How wide the tie that is up next is written beside the sign.
const NEXT_WIDTH := 440.0

## The cup that is shown. Set it before the screen is built, or leave it to
## the screen to take the one that is being played.
var session: CupSession
var tree: CupTreeView
## The ties of the round that are still open, to pick one from.
var ties: UiChooser
var caption: Label
## What is up next, in words, where there is nothing to pick.
var line: FitLabel
var leave: Button
var whole_round: Button
var quick: Button
var play: Button

## The result that came in while the screen was being built, to be shown as
## soon as it is there.
var _arrived: MatchResult


func _init() -> void:
	super()
	heading = "Cup"


func build() -> void:
	if session == null:
		session = CupSession.current
	if session == null or session.cup == null:
		session = null
		body.add_child(Ui.paragraph("No cup is being played.", UiTheme.DIM))
		leave = add_footer_button("Back", back)
		var only: Array[Control] = [leave]
		Ui.close_sides(only)
		return
	_arrived = session.collect()
	# What is up next stands beside the sign, so that the tree has the whole
	# room below it.
	var next := Ui.column(0)
	next.alignment = BoxContainer.ALIGNMENT_END
	next.anchor_left = 1.0
	next.anchor_right = 1.0
	next.anchor_bottom = 1.0
	next.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_sign_holder.add_child(next)
	caption = Ui.label("", UiTheme.CAPTION)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next.add_child(caption)
	line = FitLabel.new("", 22, HORIZONTAL_ALIGNMENT_CENTER)
	line.custom_minimum_size = Vector2(NEXT_WIDTH, 30.0)
	next.add_child(line)
	ties = UiChooser.new([], 0, NEXT_WIDTH)
	ties.custom_minimum_size.y = 30.0
	ties.changed.connect(_show_tree.unbind(1))
	next.add_child(ties)
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(slab)
	var inside := Ui.column(2)
	slab.add_child(inside)
	tree = CupTreeView.new()
	inside.add_child(tree)
	var note := Ui.label(CupStartScreen.NOT_SAVED, UiTheme.SMALL)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inside.add_child(note)
	leave = add_footer_button("Back to menu", back)
	whole_round = add_footer_button("Whole round", play_round)
	quick = add_footer_button("Quick result", play_quick)
	play = add_footer_button(STEP_NAMES[Step.PICKED_TIE], go_on, UiTheme.PRIMARY, true)
	hint.text = HINT_WIDE
	refresh()


func _ready() -> void:
	super()
	if session == null:
		(func() -> void: Ui.go(Ui.CUP)).call_deferred()
	elif _arrived != null:
		_arrived = null
		show_result()


func first_focus() -> Control:
	return play if play != null else leave


func back() -> void:
	Ui.play(&"back")
	Ui.go(Ui.START if session != null else Ui.CUP)


## Where room is short, the small print makes way for the buttons.
func fit() -> void:
	if session != null:
		hint.text = HINT_WIDE if size.x >= 1200.0 else ""


## What the button that leads on does as the cup stands.
func step() -> Step:
	if session.is_over():
		return Step.WINNER
	return Step.OWN_TIE if session.own_tie() != null else Step.PICKED_TIE


## The tie that is up next: the one of the person's team, or the one picked
## from the open ties of the round. Null once the cup is over.
func chosen_tie() -> Fixture:
	var own := session.own_tie()
	if own != null:
		return own
	var open := session.open_ties()
	return open[clampi(ties.index, 0, open.size() - 1)] if not open.is_empty() else null


## Does what comes next: starts the tie of the person's team on the pitch,
## asks who plays the tie that was picked, or shows who has won.
func go_on() -> void:
	var tie := chosen_tie()
	match step():
		Step.OWN_TIE:
			session.play(tie, session.own_side(tie))
		Step.PICKED_TIE:
			var screen := TieScreen.new()
			screen.session = session
			screen.tie = tie
			open(screen)
		Step.WINNER:
			show_winner()


## Gives the tie that is up next a quick result instead of playing it.
func play_quick() -> void:
	var tie := chosen_tie()
	if tie == null:
		return
	var own := tie.involves(session.own_id)
	if session.quick_result(tie) == null:
		return
	refresh()
	if own:
		show_result()
	elif session.is_over():
		show_winner()


## Gives every tie of the round that is still open a quick result.
func play_round() -> void:
	if session.play_round() == 0:
		return
	refresh()
	if session.is_over():
		show_winner()


## Lays the result of the tie that was decided last over the screen. Once
## the cup is over, the winner follows.
func show_result() -> void:
	if session.last_result == null:
		return
	var screen := MatchdayResultScreen.new()
	screen.result = session.last_result
	screen.setup = session.last_setup
	if session.last_given_up:
		screen.note = SeasonHubScreen.GIVEN_UP_NOTE % Ui.defeat_text(session.last_result)
	elif session.last_quick:
		screen.note = SeasonHubScreen.QUICK_NOTE
	open(screen)
	if session.is_over():
		screen.closed.connect(show_winner, CONNECT_ONE_SHOT)


## Lays the screen of the winner over this one.
func show_winner() -> void:
	if not session.is_over():
		return
	var screen := CupWinnerScreen.new()
	screen.session = session
	open(screen)


## Shows the cup as it stands.
func refresh() -> void:
	var cup := session.cup
	var what := step()
	var open := session.open_ties()
	var names := PackedStringArray()
	for tie in open:
		names.append("%s  v  %s" % [cup.team_name(tie.home), cup.team_name(tie.away)])
	ties.labels = names
	var picking := what == Step.PICKED_TIE
	ties.visible = picking
	Ui.set_enabled(ties, picking)
	line.visible = not picking
	match what:
		Step.WINNER:
			caption.text = Ui.caps("The cup is over")
			line.text = "%s have won the %s" % [cup.team_name(cup.winner_id()), cup.name]
		Step.OWN_TIE:
			var tie := session.own_tie()
			caption.text = Ui.caps("%s  ·  your tie" % cup.round_name(session.round_index()))
			line.text = "%s  v  %s" % [cup.team_name(tie.home), cup.team_name(tie.away)]
		Step.PICKED_TIE:
			caption.text = Ui.caps("%s  ·  %s" % [cup.round_name(session.round_index()),
					"1 tie to play" if open.size() == 1 else "%d ties to play" % open.size()])
	play.text = STEP_NAMES[what]
	for button: Button in [whole_round, quick]:
		button.visible = what != Step.WINNER and (button == quick or picking)
		Ui.set_enabled(button, button.visible)
	_show_tree()
	_link_focus()
	if is_inside_tree() and above() == null:
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not focused.is_visible_in_tree():
			Ui.focus(first_focus())


func _show_tree() -> void:
	tree.show_cup(session.cup, session.own_id, chosen_tie())


## Up and down go from the tie that is picked to the buttons and back.
func _link_focus() -> void:
	var buttons: Array[Control] = [leave]
	for button: Button in [whole_round, quick]:
		if button.visible:
			buttons.append(button)
	buttons.append(play)
	Ui.link_row(buttons, true)
	var picking := ties.focus_mode == Control.FOCUS_ALL
	for i in buttons.size():
		var button := buttons[i]
		button.focus_next = button.get_path_to(buttons[(i + 1) % buttons.size()])
		button.focus_previous = button.get_path_to(buttons[(i + buttons.size() - 1)
				% buttons.size()])
		Ui.link(button, SIDE_TOP, ties if picking else button)
		Ui.link(button, SIDE_BOTTOM, ties if picking else button)
	if picking:
		Ui.link(ties, SIDE_TOP, play)
		Ui.link(ties, SIDE_BOTTOM, play)
		Ui.link(ties, SIDE_LEFT, ties)
		Ui.link(ties, SIDE_RIGHT, ties)
		ties.focus_next = ties.get_path_to(leave)
		ties.focus_previous = ties.get_path_to(play)
		play.focus_next = play.get_path_to(ties)
		leave.focus_previous = leave.get_path_to(ties)
