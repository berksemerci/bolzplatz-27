# SPDX-License-Identifier: GPL-2.0-or-later
class_name SettingsScreen
extends UiScreen
## The settings, one tab for each kind. A change counts at once and is kept
## for the next run.
##
## "Display" is filled in here. "Sound" and "Controls" are places kept free
## for those who build them: `SettingsScreen.set_tab("Sound", my_function)`
## fills one, and the function is given the empty page to put its lines on.

const DISPLAY := "Display"
const SOUND := "Sound"
const CONTROLS := "Controls"
const FPS_NAMES: PackedStringArray = ["No limit", "30", "60", "120", "144", "240"]
const SCALE_NAMES: PackedStringArray = ["80 %", "90 %", "100 %", "110 %", "125 %"]

## The tabs from left to right.
static var _order: Array[String] = [DISPLAY, SOUND, CONTROLS]
## Who fills which tab: for each name a function that takes a SettingsPage.
static var _builders := {}

## The settings that are shown and changed. Set it before the screen is
## built, or leave it at the game's own.
var settings: GameSettings
var tabs: TabContainer
var pages: Array[SettingsPage] = []
var leave: Button
var defaults: Button


## Fills a tab of the settings, a new one or one that is there already.
## `fill` is called with the SettingsPage of the tab whenever the settings
## are opened. An empty Callable gives the tab back.
static func set_tab(title: String, fill: Callable) -> void:
	if not fill.is_valid():
		_builders.erase(title)
		return
	_builders[title] = fill
	if not _order.has(title):
		_order.append(title)


## The names of the tabs from left to right.
static func tab_names() -> Array[String]:
	return _order.duplicate()


func _init() -> void:
	super()
	heading = "Settings"


func build() -> void:
	if settings == null:
		settings = Ui.settings
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(tabs)
	for title in _order:
		var scroll := ScrollContainer.new()
		scroll.name = title
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		tabs.add_child(scroll)
		var page := SettingsPage.new(settings)
		scroll.add_child(page)
		pages.append(page)
		if _builders.has(title):
			(_builders[title] as Callable).call(page)
		elif title == DISPLAY:
			fill_display(page)
		elif title == SOUND:
			fill_sound(page)
		else:
			page.add_note("There is nothing to set here yet.")
	leave = add_footer_button("Back", back)
	defaults = add_footer_button("Defaults", reset_page)
	hint.text = "Page up and down, or LB and RB: other tab   ·   Escape or B: back"
	tabs.get_tab_bar().focus_mode = Control.FOCUS_ALL
	tabs.tab_changed.connect(_on_tab_changed)
	_link_focus()


func first_focus() -> Control:
	var page := pages[tabs.current_tab]
	return page.controls[0] if not page.controls.is_empty() else tabs.get_tab_bar()


func back() -> void:
	if is_inside_tree():
		settings.save_file()
	close()


## Puts the settings of the tab that is open back to what they are at the
## start.
func reset_page() -> void:
	pages[tabs.current_tab].reset()


## The lines of the "Sound" tab: one volume for everything and one for each
## kind of sound.
static func fill_sound(page: SettingsPage) -> void:
	var captions: PackedStringArray = ["Everything", "Ball, players and referee",
			"People around the pitch", "Town and weather", "Menus"]
	for i in GameSettings.VOLUMES.size():
		page.add_slider(captions[i], "sound", GameSettings.VOLUMES[i], 0.0, 1.0)


## The lines of the "Display" tab.
static func fill_display(page: SettingsPage) -> void:
	page.add_toggle("Full screen", "display", "fullscreen")
	page.add_toggle("V-sync", "display", "vsync")
	page.add_choice("Frame rate limit", "display", "max_fps",
			GameSettings.FPS_CAPS, FPS_NAMES)
	page.add_choice("Size of the interface", "display", "ui_scale",
			GameSettings.UI_SCALES, SCALE_NAMES)


func _unhandled_input(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed(&"ui_page_down"):
		step = 1
	elif event.is_action_pressed(&"ui_page_up"):
		step = -1
	elif event is InputEventJoypadButton and event.pressed:
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_RIGHT_SHOULDER:
			step = 1
		elif button == JOY_BUTTON_LEFT_SHOULDER:
			step = -1
	if step != 0 and above() == null:
		Ui.show_tab(tabs, tabs.current_tab + step)
		get_viewport().set_input_as_handled()
		return
	super(event)


func _on_tab_changed(_tab: int) -> void:
	Ui.play(&"change")
	_link_focus()
	Ui.set_enabled(defaults, not pages[tabs.current_tab].sections.is_empty())
	if is_inside_tree() and not tabs.get_tab_bar().has_focus():
		Ui.focus(first_focus())


## Up and down go from the tabs through the lines of the open one to the
## buttons and round again.
func _link_focus() -> void:
	var bar: Control = tabs.get_tab_bar()
	var chain: Array[Control] = [bar]
	chain.append_array(pages[tabs.current_tab].controls)
	chain.append(leave)
	Ui.link_column(chain)
	var buttons: Array[Control] = [leave, defaults]
	Ui.link_row(buttons, true)
	Ui.link(defaults, SIDE_TOP, chain[chain.size() - 2])
	Ui.link(defaults, SIDE_BOTTOM, bar)
	leave.focus_next = leave.get_path_to(defaults)
	defaults.focus_previous = defaults.get_path_to(leave)
	defaults.focus_next = defaults.get_path_to(bar)
	bar.focus_previous = bar.get_path_to(defaults)
	Ui.close_sides(pages[tabs.current_tab].controls)
