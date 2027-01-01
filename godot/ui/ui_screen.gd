# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiScreen
extends Control
## A screen of the interface: the live scene behind it, its name, room for what
## it shows, and a line of buttons along the bottom.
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
## The size of its name there.
const LOW_TITLE := 38
## The smallest a page is drawn that needs more room than there is, and how
## often it may look for its size: lines that are broken anew can make it need
## more and less by turns.
const SMALLEST_PAGE := 0.7
const MOST_TRIES := 12
const HINT := "Enter or A: choose   ·   Escape or B: back"

## The name over the screen, or "" for none.
var heading := ""
## How the shade lies over the scene; set it before the screen is built, or
## change `backdrop.shade` later on.
var shade := UiBackdrop.Shade.CALM
var backdrop: UiBackdrop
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
## How many buttons that lead on there are, and the one that leads back.
var _leading := 0
var _last_button: Button
var _whole: VBoxContainer
var _sign_holder: Control
var _sign: Label
## True for a screen that was laid over another one.
var _lies_over := false
## The screen that lies over this one, or null.
var _above: UiScreen
var _focus_below: Control
## How much smaller the page is drawn than the rest, and how far it is from
## its place while it slides in.
var _shrink := 1.0
var _slid := 0.0
var _tries := 0
var _will_fit_page := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	ensure_built()
	_set_the_scene()
	_fit_margins()
	fit()
	_fit_page_soon()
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
		_tries = 0
		_fit_page_soon()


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


## What is to be seen behind the screen, or null for whatever is there.
func scene_behind() -> StageShot:
	return null


## The colour of whatever has the focus, on the screens of a game of its own
## and on those that are laid over them.
func accent() -> Color:
	return UiTheme.EMBER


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
	screen._lies_over = true
	screen.over_a_match = over_a_match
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


## Adds a button to the line along the bottom. From the left there come the
## ones that lead on, then the others, and at the end the one that was added
## first, which leads back.
func add_footer_button(text: String, action: Callable, kind := &"", leads_on := false) -> Button:
	var result := Ui.button(text, action, kind)
	footer.add_child(result)
	if leads_on:
		footer.move_child(result, _leading)
		_leading += 1
	elif _last_button == null:
		_last_button = result
		footer.move_child(result, hint.get_index())
	else:
		footer.move_child(result, _last_button.get_index())
	return result


## The buttons along the bottom that are shown, from the left.
func footer_buttons() -> Array[Control]:
	var buttons: Array[Control] = []
	for child in footer.get_children():
		if child is Button and (child as Button).visible:
			buttons.append(child)
	return buttons


## Makes left and right walk through the buttons along the bottom, and Tab
## too: it comes to them from `before` and goes on to `after`, or goes round
## among them where there is nothing else. Returns the buttons, from the left.
func link_footer(before: Control = null, after: Control = null) -> Array[Control]:
	var buttons := footer_buttons()
	Ui.link_row(buttons, true)
	for i in buttons.size():
		var button := buttons[i]
		var previous := buttons[i - 1] if i > 0 or before == null else before
		var next := buttons[(i + 1) % buttons.size()]
		if i == buttons.size() - 1 and after != null:
			next = after
		button.focus_previous = button.get_path_to(previous)
		previous.focus_next = previous.get_path_to(button)
		button.focus_next = button.get_path_to(next)
		next.focus_previous = next.get_path_to(button)
	return buttons


## Gives the screen another name.
func set_heading(text: String) -> void:
	heading = text
	if _sign != null:
		_sign.text = text


func _on_above_closed() -> void:
	var screen := _above
	_above = null
	remove_child(screen)
	screen.queue_free()
	page.visible = true
	hold_presses()
	Ui.focus(_focus_below if is_instance_valid(_focus_below) else first_focus())
	_focus_below = null


## Puts on what is to be seen behind the screen. One that lies over another
## leaves the colours alone; the first screen of the run brings a scene along
## whatever it is.
func _set_the_scene() -> void:
	if over_a_match:
		return
	if not _lies_over and Ui.host != null:
		Ui.host.call(&"take_accent", accent())
	var stage := Ui.stage()
	if stage == null:
		return
	var wanted := scene_behind()
	if wanted == null and stage.shot == null:
		wanted = Ui.opening_shot()
	stage.show_shot(wanted)


## Changes what is to be seen behind the screen while it is up.
func update_scene() -> void:
	var stage := Ui.stage()
	if is_inside_tree() and is_node_ready() and stage != null:
		stage.show_shot(scene_behind(), true)


func _build_frame() -> void:
	if over_a_match and shade != UiBackdrop.Shade.ASIDE:
		shade = UiBackdrop.Shade.VEIL
	backdrop = UiBackdrop.new(shade)
	add_child(backdrop)
	page = MarginContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.minimum_size_changed.connect(_fit_page_soon)
	add_child(page)
	var whole := Ui.column(14)
	_whole = whole
	page.add_child(whole)
	if heading != "":
		_sign = Ui.label(heading, UiTheme.ON_SIGN)
		_sign_holder = Control.new()
		_sign_holder.add_child(_sign)
		_sign.minimum_size_changed.connect(_fit_sign)
		whole.add_child(_sign_holder)
		_fit_sign()
	body = Ui.column(10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	whole.add_child(body)
	footer = Ui.row(14)
	whole.add_child(footer)
	# The small print takes the room the buttons leave, and is cut short
	# where that is not enough.
	hint = HintLine.new(HINT)
	footer.add_child(hint)


## Moves the page sideways. (Setting its position would pin down the size it
## happens to have.)
func _slide(by: float) -> void:
	_slid = by
	_place_page()


## A page that needs more room than the screen has is drawn smaller, so that
## nothing of it is ever cut off. How much it needs is known once everything on
## it has found its place.
func _fit_page_soon() -> void:
	if not _will_fit_page and is_inside_tree():
		_will_fit_page = true
		_fit_page.call_deferred()


func _fit_page() -> void:
	_will_fit_page = false
	if not is_inside_tree() or size.x < 1.0 or size.y < 1.0:
		return
	var need := page.get_combined_minimum_size()
	var wanted := clampf(minf(size.x / maxf(need.x, 1.0), size.y / maxf(need.y, 1.0)),
			SMALLEST_PAGE, 1.0)
	if is_equal_approx(wanted, _shrink) or (wanted > _shrink and _tries >= MOST_TRIES):
		return
	_tries += 1
	_shrink = wanted
	_place_page()


func _place_page() -> void:
	var more := size / _shrink - size
	page.scale = Vector2(_shrink, _shrink)
	page.offset_left = _slid
	page.offset_right = _slid + more.x
	page.offset_bottom = more.y


func _fit_sign() -> void:
	_sign_holder.custom_minimum_size = Vector2(0.0, _sign.get_combined_minimum_size().y)


## Keeps what is shown away from the edges, and from growing without end on
## a very wide screen.
func _fit_margins() -> void:
	var side := maxf(MARGIN.x, (size.x - WIDEST) * 0.5)
	var edge := MARGIN.y if is_roomy() else MARGIN.y - 8.0
	_whole.add_theme_constant_override(&"separation", 14 if is_roomy() else 10)
	body.add_theme_constant_override(&"separation", 10 if is_roomy() else 8)
	if _sign != null:
		_sign.add_theme_font_size_override(&"font_size",
				UiTheme.SIZE_TITLE if is_roomy() else LOW_TITLE)
	page.add_theme_constant_override(&"margin_left", roundi(side))
	page.add_theme_constant_override(&"margin_right", roundi(side))
	page.add_theme_constant_override(&"margin_top", roundi(edge))
	page.add_theme_constant_override(&"margin_bottom", roundi(edge))
