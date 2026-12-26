# SPDX-License-Identifier: GPL-2.0-or-later
class_name BudgetMeter
extends HBoxContainer
## Shows what a team has left of its budget (see TeamBudget): for the five who
## start and for the bench a bar that fills as points are spent, and the
## points that are left. What is overdrawn is red. A team without a limit
## says so instead.

## What is said of a team without a limit.
const UNLIMITED := "No limit  ·  left out of competitions"

var captions: Array[Label] = []
var bars: Array[RatingBar] = []
var figures: Array[Label] = []
var note: Label

var _blocks: Array[Control] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for title: String in ["Five who start", "Bench"]:
		var block := Ui.column(1)
		add_child(block)
		_blocks.append(block)
		var caption := Ui.label(Ui.caps(title), UiTheme.CAPTION)
		block.add_child(caption)
		captions.append(caption)
		var line := Ui.row(8)
		block.add_child(line)
		var bar := RatingBar.new(104.0, 11.0)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
		bars.append(bar)
		var figure := Ui.label("", UiTheme.STRONG)
		figure.custom_minimum_size.x = 92.0
		line.add_child(figure)
		figures.append(figure)
	note = Ui.label(Ui.caps(UNLIMITED), UiTheme.CAPTION)
	note.add_theme_color_override(&"font_color", UiTheme.SIGNAL)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	note.visible = false
	add_child(note)


## Shows the budget of this team as it stands.
func show_team(team: TeamData) -> void:
	note.visible = team.unlimited
	for part in 2:
		_blocks[part].visible = not team.unlimited
		var bench := part == 1
		var allowed := TeamBudget.allowed(team, bench)
		var left := TeamBudget.left(team, bench)
		var over := left < -0.0005
		var colour := UiTheme.BRICK.lightened(0.15) if over else UiTheme.CHALK
		bars[part].colour = UiTheme.BRICK if over else UiTheme.COURT
		bars[part].rating = (allowed - left) / allowed if allowed > 0.0 else 0.0
		figures[part].text = text_of(left)
		figures[part].add_theme_color_override(&"font_color", colour)


## "12 left" or "3 over": points are rounded down while there are some left,
## and up once there are too few.
static func text_of(left: float) -> String:
	if left < -0.0005:
		return "%d over" % ceili(-left - 0.0005)
	return "%d left" % floori(left + 0.0005)
