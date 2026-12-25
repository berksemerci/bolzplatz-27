# SPDX-License-Identifier: GPL-2.0-or-later
class_name ControlsScreen
extends UiScreen
## The controls of a match on one page: what each player presses for what.

## What to do, then the keys of player 1, of player 2 and the gamepad.
const TABLE: Array[Array] = [
	["Move", "W A S D", "Arrow keys", "Left stick or D-pad"],
	["Pass", "J", "Number pad 1", "A"],
	["Shoot", "K", "Number pad 2", "B or X"],
	["Sprint", "L or Shift", "Number pad 3", "RB or RT"],
	["Switch player", "Space", "Number pad 0", "LB or Y"],
	["Pause", "Escape", "Escape", "Start"],
]
const NOTES: Array[String] = [
	"Hold pass or shoot longer for more power; the kick happens on release.",
	"A pass goes to the team-mate in the direction you hold.",
	"Without the ball, pass switches to the player nearest to it and shoot is a slide tackle.",
	"At a penalty, hold a direction to pick a corner. No direction shoots down the middle.",
	"Player 1 uses the first gamepad, player 2 the second. F2 lets a second player join or "
			+ "leave.",
]

var leave: Button
var _grid: GridContainer
var _notes: VBoxContainer


func _init() -> void:
	super()
	heading = "Controls"


func build() -> void:
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	body.add_child(slab)
	var grid := GridContainer.new()
	_grid = grid
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 28)
	grid.add_theme_constant_override(&"v_separation", 8)
	slab.add_child(grid)
	for title: String in ["", "Player 1", "Player 2", "Gamepad"]:
		grid.add_child(Ui.label(Ui.caps(title), UiTheme.CAPTION))
	for line in TABLE:
		for column in line.size():
			var cell := Ui.label(line[column], UiTheme.DIM if column == 0 else UiTheme.STRONG)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(cell)
	var notes := Ui.column(4)
	_notes = notes
	var inset := MarginContainer.new()
	inset.add_theme_constant_override(&"margin_left", 18)
	inset.add_theme_constant_override(&"margin_top", 6)
	inset.add_child(notes)
	body.add_child(inset)
	for note in NOTES:
		notes.add_child(Ui.paragraph(note, UiTheme.DIM))
	leave = add_footer_button("Back", back)
	var only: Array[Control] = [leave]
	Ui.close_sides(only)


func first_focus() -> Control:
	return leave


## Where room is short, the lines move closer together.
func fit() -> void:
	_grid.add_theme_constant_override(&"v_separation", 8 if is_roomy() else 1)
	_notes.add_theme_constant_override(&"separation", 4 if is_roomy() else 0)
