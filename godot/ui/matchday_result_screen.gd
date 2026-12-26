# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchdayResultScreen
extends ResultScreen
## The result of a match that counts for a season or a cup. It lies over the
## screen of the competition and has one way on: back to it. The match
## cannot be played again.

## A line below the score that says what kind of result it is, such as one
## that was not played on the pitch, or "".
var note := ""
var _note_label: Label


func build() -> void:
	super()
	leave.visible = false
	Ui.set_enabled(leave, false)
	Ui.set_enabled(play_again, true)
	play_again.text = "Go on"
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		play_again.set_focus_neighbor(side, ^".")
	play_again.focus_next = ^"."
	play_again.focus_previous = ^"."
	hint.text = "Enter or A: go on"
	if note != "":
		_note_label = Ui.label(note, UiTheme.SMALL)
		_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(_note_label)
		for child in body.get_children():
			if child is PanelContainer:
				body.move_child(_note_label, child.get_index())
				break


func first_focus() -> Control:
	return play_again


## The one button leads back to the competition.
func again() -> void:
	close()


func back() -> void:
	close()
