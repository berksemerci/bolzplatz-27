# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiPrompt
extends Control
## A card laid over a screen for as long as something has to be settled
## first: a heading, a sentence, a line of small print and, below them, what
## there is to choose from.
##
## While it is open the mouse reaches nothing behind it, and the focus cannot
## leave what it offers. Keeping the keys away from the screen behind is the
## business of whoever opens it.

## Sent when somebody clicks beside the card to be rid of it.
signal dismissed

const WIDTH := 540.0
## The list of what is offered scrolls once it is higher than this share of
## the screen.
const LIST_SHARE := 0.45

var title: Label
var text: Label
var note: Label
## What the card offers, from top to bottom.
var choices: Array[Control] = []

var _list: VBoxContainer
var _scroll: ScrollContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(UiTheme.TAR, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	card.custom_minimum_size.x = WIDTH
	centre.add_child(card)
	var column := Ui.column(8)
	card.add_child(column)
	title = Ui.label("", UiTheme.HEADING)
	column.add_child(title)
	column.add_child(HSeparator.new())
	text = Ui.paragraph("")
	column.add_child(text)
	note = Ui.paragraph("", UiTheme.SMALL)
	column.add_child(note)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	_list = Ui.column(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _scroll != null:
		_fit_list()


## A click beside the card.
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		dismissed.emit()


## Shows the card. `offered` are the controls to choose from, which the card
## takes over and puts below one another; the focus goes to `focused`, or to
## the first of them. Without any, the card only says something, and the
## focus stays where it is.
func open(heading: String, sentence: String, small_print := "",
		offered: Array[Control] = [], focused: Control = null) -> void:
	title.text = Ui.caps(heading)
	say(sentence, small_print)
	for old in choices:
		_list.remove_child(old)
		old.queue_free()
	choices = offered.duplicate()
	for choice in choices:
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.add_child(choice)
	_scroll.visible = not choices.is_empty()
	if not choices.is_empty():
		Ui.link_column(choices)
		Ui.close_sides(choices)
	_fit_list()
	visible = true
	if not choices.is_empty():
		Ui.focus(focused if choices.has(focused) else choices[0])


## Changes what the card says while it is open.
func say(sentence: String, small_print := "") -> void:
	text.text = sentence
	note.text = small_print
	note.visible = small_print != ""


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


## Gives the list the height of what is in it, up to a share of the screen.
func _fit_list() -> void:
	var wanted := _list.get_combined_minimum_size().y
	var room := size.y * LIST_SHARE if size.y > 0.0 else wanted
	_scroll.custom_minimum_size.y = minf(wanted, maxf(room, 120.0))
