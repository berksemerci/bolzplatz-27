# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiRow
extends PanelContainer
## One line of a form: what it is about on the left, the control that changes
## it on the right. The whole line lights up while its control has the focus,
## so the focus is as easy to see on a switch or a slider as on a button.

var caption: Label
## The control of this line.
var control: Control


func _init(text: String, field: Control) -> void:
	theme_type_variation = UiTheme.ROW
	control = field
	var line := Ui.row(16)
	add_child(line)
	caption = Ui.label(text)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(caption)
	field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(field)
	field.focus_entered.connect(_show_state)
	field.focus_exited.connect(_show_state)
	custom_minimum_size.y = 50.0


## Switches the line on or off. One that is off is passed over by the focus.
func set_enabled(enabled: bool) -> void:
	Ui.set_enabled(control, enabled)
	_show_state()


func is_enabled() -> bool:
	return control.focus_mode == Control.FOCUS_ALL


## A click anywhere on the line goes to its control.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and is_enabled():
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			control.grab_focus()


func _show_state() -> void:
	var lit := control.has_focus() if control.is_inside_tree() else false
	if not is_enabled():
		theme_type_variation = UiTheme.ROW_OFF
	else:
		theme_type_variation = UiTheme.ROW_FOCUS if lit else UiTheme.ROW
	caption.theme_type_variation = &"" if is_enabled() else UiTheme.DIM
	caption.modulate = UiTheme.SIGNAL if lit else Color.WHITE
	caption.self_modulate.a = 1.0 if is_enabled() else 0.6
