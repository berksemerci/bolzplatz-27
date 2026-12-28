# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerEndScreen
extends SeasonEndScreen
## How a season of a career ended: what the end of any season shows, and on
## top of it whether the team did what was asked of it, and who scored its
## goals. From here the summer begins, or is left to the career as a whole.

## Where the line about the target begins, beside the sign.
const BESIDE_SIGN := 306.0
const NO_GOALS := "Nobody of your team scored this season."

## Settles the whole summer at once.
var finish: Button
var verdict: Label
## The best scorers of the person's team this season.
var scorers: FactsTable


func build() -> void:
	super()
	var career := (session as CareerSession).career
	hint.text = "Escape or B: back"
	next.text = "On to the summer"
	finish = add_footer_button("Finish the summer", finish_summer)
	var buttons: Array[Control] = [leave, finish, next]
	Ui.link_column(buttons)
	Ui.link_row(buttons, true)
	for button in buttons:
		button.set_focus_neighbor(SIDE_TOP, ^".")
		button.set_focus_neighbor(SIDE_BOTTOM, ^".")
	Ui.set_enabled(finish, next.focus_mode == Control.FOCUS_ALL)
	var report := career.season_report()
	if report.is_empty():
		return
	var line := Ui.row(16)
	EditorParts.put_beside_sign(_sign_holder, line)
	line.anchor_left = 0.0
	line.offset_left = BESIDE_SIGN
	var met: bool = report["met"]
	var mark := Ui.label(Ui.caps("Target met" if met else "Target missed"), UiTheme.HEADING)
	mark.add_theme_color_override(&"font_color", CareerText.UP if met else CareerText.DOWN)
	line.add_child(mark)
	verdict = Ui.paragraph(report["verdict"], UiTheme.SMALL)
	verdict.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(verdict)


## On to the first step of the summer. This screen is left together with the
## summer, for the hub.
func go_on() -> void:
	(session as CareerSession).next_step()
	var summer := SummerScreen.new(session as CareerSession)
	open(summer)
	summer.closed.connect(close, CONNECT_ONE_SHOT)


## Leaves the whole summer to the career, once somebody has said yes to it.
func finish_summer() -> void:
	SummerScreen.ask_to_finish(self, (session as CareerSession).left_to_career(), _finish)


func _finish() -> void:
	session.advance()
	close()


## In the place of the seasons so far, which the club sheet of the hub
## lists, stands who scored for the team.
func _fill_past(past_lines: Control) -> void:
	var career := (session as CareerSession).career
	var report := career.season_report()
	if report.is_empty():
		super(past_lines)
		return
	past_lines.add_child(Ui.label(Ui.caps("Your top scorers this season"), UiTheme.CAPTION))
	scorers = FactsTable.new()
	past_lines.add_child(scorers)
	var lines: Array[Dictionary] = []
	for entry: Dictionary in report["scorers"]:
		lines.append({"cells": PackedStringArray([str(lines.size() + 1), entry["name"],
				str(entry["goals"]), str(entry["matches"])])})
	scorers.show_table([["", 0.3, HORIZONTAL_ALIGNMENT_RIGHT],
			["Player", 3.0, HORIZONTAL_ALIGNMENT_LEFT], ["Goals", 0.8, HORIZONTAL_ALIGNMENT_RIGHT],
			["Matches", 0.8, HORIZONTAL_ALIGNMENT_RIGHT]], lines, NO_GOALS)
