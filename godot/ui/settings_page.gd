# SPDX-License-Identifier: GPL-2.0-or-later
class_name SettingsPage
extends VBoxContainer
## One tab of the settings: a list of lines, each tied to one setting. A line
## shows what the setting is, changes it at once when its control is used,
## and follows it when it is changed from elsewhere.

var settings: GameSettings
## The controls of the page from top to bottom, for the focus.
var controls: Array[Control] = []
## The sections of the settings this page changes, for "Defaults".
var sections: Array[String] = []

## For each "section/key" the function that shows its value in its control.
var _showers := {}


func _init(from: GameSettings) -> void:
	settings = from
	add_theme_constant_override(&"separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.changed.connect(_on_setting_changed)


## A switch for a setting that is true or false.
func add_toggle(caption: String, section: String, key: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.button_pressed = settings.value(section, key) == true
	toggle.toggled.connect(func(on: bool) -> void: settings.set_value(section, key, on))
	_add(caption, toggle, section, key,
			func() -> void: toggle.set_pressed_no_signal(settings.value(section, key) == true))
	return toggle


## A choice between a few values, each with the name it is shown by.
func add_choice(caption: String, section: String, key: String, values: Array,
		names: PackedStringArray) -> UiChooser:
	var chooser := UiChooser.new(names, maxi(values.find(settings.value(section, key)), 0))
	chooser.around = false
	chooser.changed.connect(
			func(index: int) -> void: settings.set_value(section, key, values[index]))
	_add(caption, chooser, section, key, func() -> void:
			chooser.index = maxi(values.find(settings.value(section, key)), 0))
	return chooser


## A slider for a number between `low` and `high`.
func add_slider(caption: String, section: String, key: String, low: float, high: float,
		step := 0.05) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = float(settings.value(section, key))
	slider.custom_minimum_size = Vector2(250.0, 30.0)
	slider.value_changed.connect(
			func(new_value: float) -> void: settings.set_value(section, key, new_value))
	_add(caption, slider, section, key, func() -> void:
			slider.set_value_no_signal(float(settings.value(section, key))))
	return slider


## A line of plain text.
func add_note(text: String) -> Label:
	var note := Ui.paragraph(text, UiTheme.DIM)
	add_child(note)
	return note


## Puts the settings of this page back to what they are at the start.
func reset() -> void:
	for section in sections:
		settings.reset(section)


func _add(caption: String, control: Control, section: String, key: String,
		shower: Callable) -> void:
	add_child(UiRow.new(caption, control))
	controls.append(control)
	_showers["%s/%s" % [section, key]] = shower
	if not sections.has(section):
		sections.append(section)


func _on_setting_changed(section: String, key: String) -> void:
	var shower: Variant = _showers.get("%s/%s" % [section, key])
	if shower is Callable:
		(shower as Callable).call()
