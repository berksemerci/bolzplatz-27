# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundEntry
extends PanelContainer
## One line of the list of grounds: the name of a ground, what it is in a
## few words, whose home it is, and whether it came with the game. The line
## takes the focus itself and looks like a line of a form that has it.
##
## Unlike a button, it does not take the focus from a mouse that only passes
## over it: the ground that is picked stays picked on the way to the buttons
## that act on it. A click picks it.

## Sent when Enter or A is pressed on the line, or it is clicked twice.
signal chosen

const OF_THE_GAME := "Of the game"
const OWN := "Your own"

var ground: GroundData
## True for the line of the ground the buttons beside the list act on. It
## stays marked while the focus is on one of them.
var picked := false:
	set(value):
		picked = value
		_show_state()
var title: Label
var tag: Label
var summary: Label
var home: Label

var _hovered := false


## `at_home` names the teams that are at home at the ground, or is "".
func _init(shown: GroundData, at_home := "") -> void:
	ground = shown
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lines := Ui.column(0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lines)
	title = Ui.label(shown.name, UiTheme.STRONG)
	tag = Ui.label(Ui.caps(OF_THE_GAME if GroundDatabase.is_of_the_game(shown.id) else OWN),
			UiTheme.CAPTION)
	summary = Ui.label(shown.summary(), UiTheme.SMALL)
	home = Ui.label("Home of %s" % at_home if at_home != "" else "", UiTheme.SMALL)
	for pair: Array in [[title, tag], [summary, home]]:
		var line := Ui.row(12)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(line)
		var left: Label = pair[0]
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.add_child(left)
		line.add_child(pair[1])
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_show_state)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	_show_state()


func is_own() -> bool:
	return not GroundDatabase.is_of_the_game(ground.id)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if event.is_action_pressed(&"ui_accept") or (click != null and click.double_click
			and click.button_index == MOUSE_BUTTON_LEFT):
		accept_event()
		Ui.play(&"accept")
		chosen.emit()


## Moving here is heard and seen as it is on a button (see UiHost).
func _on_focus_entered() -> void:
	_show_state()
	if Ui.host == null or Ui.host.quiet:
		return
	Ui.play(&"move")
	var room := size.max(Vector2.ONE)
	pivot_offset = room * 0.5
	var jump := create_tween()
	jump.tween_property(self, ^"scale", Vector2.ONE, 0.14) \
			.from(Vector2.ONE + Vector2(8.0, 4.0) / room) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_hover(inside: bool) -> void:
	_hovered = inside
	_show_state()


func _show_state() -> void:
	var lit := has_focus() if is_inside_tree() else false
	theme_type_variation = UiTheme.ROW_FOCUS if lit else UiTheme.ROW
	title.modulate = UiTheme.SIGNAL if lit or picked else Color.WHITE
	self_modulate = Color(1.25, 1.25, 1.25) if _hovered and not lit else Color.WHITE
