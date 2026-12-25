# SPDX-License-Identifier: GPL-2.0-or-later
class_name ScrollText
extends RichTextLabel
## A long text to read through: headings and paragraphs in a box that scrolls
## with the mouse wheel, and with up and down while it has the focus. At its
## top and its bottom, up and down lead on to the controls around it.

const SPEED := 620.0

## Everything that was added, as plain text.
var plain := ""


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	bbcode_enabled = false
	scroll_active = true
	selection_enabled = false
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	set_process(false)
	focus_entered.connect(set_process.bind(true))
	focus_exited.connect(set_process.bind(false))


func add_heading(text: String) -> void:
	push_font(UiTheme.heading_font(), UiTheme.SIZE_HEADING - 4)
	add_text(text)
	pop()
	newline()
	plain += text + "\n"


func add_paragraph(text: String, dim := false) -> void:
	if dim:
		push_color(UiTheme.DUST)
		push_font_size(UiTheme.SIZE_SMALL)
	add_text(text)
	if dim:
		pop()
		pop()
	newline()
	newline()
	plain += text + "\n"


## While up or down is held, the text runs.
func _process(delta: float) -> void:
	var direction := Input.get_axis(&"ui_up", &"ui_down")
	if direction != 0.0:
		get_v_scroll_bar().value += direction * SPEED * delta


func _gui_input(event: InputEvent) -> void:
	for step: Array in [[&"ui_up", SIDE_TOP], [&"ui_down", SIDE_BOTTOM]]:
		if not event.is_action(step[0]):
			continue
		accept_event()
		if event.is_action_pressed(step[0]) and _at_end(step[1]):
			var next := find_valid_focus_neighbor(step[1])
			if next != null:
				next.grab_focus()


## True if the text cannot scroll any further towards this side.
func _at_end(side: Side) -> bool:
	var bar := get_v_scroll_bar()
	if side == SIDE_TOP:
		return bar.value <= bar.min_value
	return bar.value >= bar.max_value - bar.page - 1.0
