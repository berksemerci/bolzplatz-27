# SPDX-License-Identifier: GPL-2.0-or-later
class_name QuestionScreen
extends UiScreen
## Asks once more before something is lost: a question, a line that says what
## is at stake, and a button for each answer. It lies over the screen that
## asks. Escape, or B on a gamepad, is the last answer, the one that changes
## nothing.

## Sent with the place of the answer that was chosen.
signal answered(index: int)

var question := ""
var detail := ""
## The answers from top to bottom. The last one leaves everything as it is.
var answers: PackedStringArray = []
## The answer that cannot be undone, or -1 if there is none.
var danger := -1
var buttons: Array[Control] = []


func _init(what := "Sure?", more := "", choices: PackedStringArray = ["Yes", "No"],
		dangerous := -1) -> void:
	super()
	question = what
	detail = more
	answers = choices
	danger = dangerous


func build() -> void:
	hint.text = "Escape or B: %s" % (answers[-1].left(1).to_lower() + answers[-1].substr(1))
	var centre := CenterContainer.new()
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(centre)
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	centre.add_child(card)
	var column := Ui.column(6)
	column.custom_minimum_size.x = 460.0
	card.add_child(column)
	var title := Ui.paragraph(question, UiTheme.HEADING)
	column.add_child(title)
	if detail != "":
		column.add_child(Ui.paragraph(detail, UiTheme.DIM))
	column.add_child(HSeparator.new())
	for i in answers.size():
		var button := Ui.button(answers[i], answer.bind(i),
				UiTheme.DANGER if i == danger else &"")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		column.add_child(button)
		buttons.append(button)
	Ui.link_column(buttons)
	Ui.close_sides(buttons)


## The focus starts on the answer that changes nothing.
func first_focus() -> Control:
	return buttons[-1]


func back() -> void:
	answer(answers.size() - 1)


## Gives an answer and leaves.
func answer(index: int) -> void:
	closed.emit()
	answered.emit(index)
