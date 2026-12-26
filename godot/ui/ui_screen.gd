# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiScreen
extends Control
## A screen of the interface: the court behind it, a sign with its name, room
## for what it shows, and a line of buttons along the bottom.
##
## A screen makes its controls in `build`, says in `first_focus` where the
## focus starts and in `back` what Escape does. It can be the root of a scene
## or lie over another screen (see `open`); it does not need the scene tree to
## be built, so tests can make one and look at it.

## Sent when a screen that lies over another one is left.
signal closed

const MARGIN := Vector2(56.0, 28.0)
const WIDEST := 1500.0
## A screen lower than this is short of room: with the interface at its
## largest, there are 576 units from top to bottom instead of 720.
const ROOMY_HEIGHT := 660.0
const HINT := "Enter or A: choose   ·   Escape or B: back"

## The name on the sign, or "" for no sign.
var heading := ""
## True for a screen that lies over a running match and lets it show through.
var over_a_match := false
## Everything but the backdrop.
var page: MarginContainer
## Where the screen puts what it shows.
var body: VBoxContainer
## The line of buttons along the bottom.
var footer: HBoxContainer
## The small print next to those buttons.
var hint: Label
## Refuses the presses that come right after something else has come up, on
## the screens where such a press would decide something; null on the others.
## A screen that lies over another one has the shield of that one.
var shield: PressShield

var _built := false
var _sign_holder: Control
## The screen that lies over this one, or null.
var _above: UiScreen
var _focus_below: Control


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	ensure_built()
	_fit_margins()
	fit()
	page.modulate.a = 0.0
	var arrive := create_tween().set_parallel()
	arrive.tween_property(page, ^"modulate:a", 1.0, 0.18)
	arrive.tween_method(_slide, -22.0, 0.0, 0.22) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Ui.focus(first_focus())


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _built:
		_fit_margins()
		fit()


func _unhandled_input(event: InputEvent) -> void:
	if _above == null and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


## Builds the screen if that has not been done yet.
func ensure_built() -> void:
	if _built:
		return
	_built = true
	_build_frame()
	build()


## Makes what the screen shows. For the screens to fill in.
func build() -> void:
	pass


## Called when the screen gets another size, for the screens that have to
## make themselves smaller where room is short.
func fit() -> void:
	pass


## True if there is room to spread out from top to bottom.
func is_roomy() -> bool:
	return size.y >= ROOMY_HEIGHT or not is_inside_tree()


## The control that has the focus when the screen comes up.
func first_focus() -> Control:
	return null


## What Escape, or B on a gamepad, does: leaves the screen.
func back() -> void:
	close()


## Leaves a screen that lies over another one.
func close() -> void:
	Ui.play(&"back")
	closed.emit()


## Lays another screen over this one. When it is left, this one is there
## again, with the focus where it was.
func open(screen: UiScreen) -> void:
	if _above != null:
		return
	if is_inside_tree():
		_focus_below = get_viewport().gui_get_focus_owner()
	_above = screen
	screen.shield = shield
	hold_presses()
	page.visible = false
	screen.closed.connect(_on_above_closed, CONNECT_ONE_SHOT)
	add_child(screen)


## The screen that lies over this one, or null.
func above() -> UiScreen:
	return _above


## Lets no press count for a moment, because something else is shown now.
func hold_presses() -> void:
	if shield != null:
		shield.close()


## Adds a button to the line along the bottom: on the left, or with `at_end`
## on the right, where the one stands that leads on.
func add_footer_button(text: String, action: Callable, kind := &"", at_end := false) -> Button:
	var result := Ui.button(text, action, kind)
	footer.add_child(result)
	if not at_end:
		footer.move_child(result, hint.get_index())
	return result


## Writes another name on the sign.
func set_heading(text: String) -> void:
	heading = text
	for plate in _sign_holder.get_children():
		for child in plate.get_children():
			if child is Label:
				(child as Label).text = Ui.caps(text)
				return


func _on_above_closed() -> void:
	var screen := _above
	_above = null
	remove_child(screen)
	screen.queue_free()
	page.visible = true
	hold_presses()
	Ui.focus(_focus_below if is_instance_valid(_focus_below) else first_focus())
	_focus_below = null


func _build_frame() -> void:
	add_child(UiBackdrop.new(over_a_match))
	page = MarginContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	var whole := Ui.column(14)
	page.add_child(whole)
	if heading != "":
		var plate := PanelContainer.new()
		plate.theme_type_variation = UiTheme.SIGN
		plate.rotation_degrees = -1.5
		plate.add_child(Ui.label(Ui.caps(heading), UiTheme.ON_SIGN))
		_sign_holder = Control.new()
		_sign_holder.add_child(plate)
		_sign_holder.custom_minimum_size = Vector2(0.0, 54.0)
		plate.minimum_size_changed.connect(_fit_sign.bind(plate))
		whole.add_child(_sign_holder)
	body = Ui.column(10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	whole.add_child(body)
	footer = Ui.row(14)
	whole.add_child(footer)
	# The small print takes the room the buttons leave, and is cut short
	# where that is not enough.
	hint = Ui.label(HINT, UiTheme.SMALL)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	footer.add_child(hint)


## Moves the page sideways without touching its height. (Setting its
## position would pin down the size it happens to have.)
func _slide(by: float) -> void:
	page.offset_left = by
	page.offset_right = by


func _fit_sign(plate: Control) -> void:
	_sign_holder.custom_minimum_size = plate.get_combined_minimum_size() + Vector2(0.0, 6.0)


## Keeps what is shown away from the edges, and from growing without end on
## a very wide screen.
func _fit_margins() -> void:
	var side := maxf(MARGIN.x, (size.x - WIDEST) * 0.5)
	var edge := MARGIN.y if is_roomy() else MARGIN.y - 8.0
	page.add_theme_constant_override(&"margin_left", roundi(side))
	page.add_theme_constant_override(&"margin_right", roundi(side))
	page.add_theme_constant_override(&"margin_top", roundi(edge))
	page.add_theme_constant_override(&"margin_bottom", roundi(edge))
