# SPDX-License-Identifier: GPL-2.0-or-later
class_name GameSettings
extends RefCounted
## What the player has chosen in the settings, kept in a file between two
## runs of the game.
##
## A setting has a section, a key and a value it has until somebody changes
## it. Whoever needs a new one declares it once, for example
## `Ui.settings.declare("sound", "music", 0.8, 0.0, 1.0)`, reads it with
## `value` and listens to `changed`. A file that is missing or damaged, and
## any value in it that makes no sense, leaves the setting as it was
## declared.
##
## The file is written by ConfigFile and can be read by it. It is read here
## line by line instead, because ConfigFile gives up on the whole file at the
## first thing it does not understand and logs an error; this way a damaged
## line costs only its own setting, and nothing is logged.

## Sent when a setting gets another value.
signal changed(section: String, key: String)

const FPS_CAPS: Array[int] = [0, 30, 60, 120, 144, 240]
const UI_SCALES: Array[float] = [0.8, 0.9, 1.0, 1.1, 1.25]
## The keys of the section "sound": each is the volume of the audio bus of
## that name, from 0 to 1.
const VOLUMES: Array[String] = ["master", "effects", "crowd", "ambience", "interface"]

## Where the settings are kept.
var path := "user://settings.cfg"

## For each "section/key": "default", and "allowed" (a list, or empty) or
## "low" and "high".
var _declared := {}
var _values := {}


func _init() -> void:
	declare_choice("display", "fullscreen", false, [false, true])
	declare_choice("display", "vsync", true, [false, true])
	declare_choice("display", "max_fps", 0, FPS_CAPS)
	declare_choice("display", "ui_scale", 1.0, UI_SCALES)
	# Whether the scene behind the menus moves, or is a picture of it.
	declare_choice("display", "live_menus", true, [false, true])
	for volume in VOLUMES:
		declare("sound", volume, 1.0, 0.0, 1.0)
	# Where the last network match was joined, to offer it again.
	declare("network", "address", "")
	declare("network", "port", EnetTransport.DEFAULT_PORT, 1024, 65535)


## Makes a setting known. A number may be given the range it has to stay in.
func declare(section: String, key: String, default: Variant, low: Variant = null,
		high: Variant = null) -> void:
	_declared[_name(section, key)] = {"default": default, "allowed": [], "low": low, "high": high}


## Makes a setting known that is one of a few values.
func declare_choice(section: String, key: String, default: Variant, allowed: Array) -> void:
	_declared[_name(section, key)] = {
			"default": default, "allowed": allowed.duplicate(), "low": null, "high": null}


func is_declared(section: String, key: String) -> bool:
	return _declared.has(_name(section, key))


## The value of a setting, or null for one nobody declared.
func value(section: String, key: String) -> Variant:
	var name := _name(section, key)
	if _values.has(name):
		return _values[name]
	if _declared.has(name):
		return _declared[name]["default"]
	return null


## What a setting is until somebody changes it.
func default_value(section: String, key: String) -> Variant:
	var name := _name(section, key)
	return _declared[name]["default"] if _declared.has(name) else null


## Changes a setting. A value that makes no sense for it is not taken.
func set_value(section: String, key: String, new_value: Variant) -> void:
	var name := _name(section, key)
	if not _declared.has(name):
		return
	var fitted: Variant = _fit(_declared[name], new_value)
	if fitted == null or fitted == value(section, key):
		return
	_values[name] = fitted
	changed.emit(section, key)


## Puts every setting, or those of one section, back to what it was declared
## with.
func reset(section := "") -> void:
	for name: String in _values.keys():
		var parts := name.split("/")
		if section == "" or parts[0] == section:
			_values.erase(name)
			changed.emit(parts[0], parts[1])


## Reads the file. Whatever it does not say, or says wrongly, keeps its
## default.
func load_file() -> void:
	_values.clear()
	var found := _read()
	for name: String in _declared:
		if found.has(name):
			var fitted: Variant = _fit(_declared[name], found[name])
			if fitted != null:
				_values[name] = fitted


## Writes the file (see SavedFile). Returns OK or what went wrong.
func save_file() -> Error:
	var file := ConfigFile.new()
	for name: String in _declared:
		var parts := name.split("/")
		file.set_value(parts[0], parts[1], value(parts[0], parts[1]))
	return SavedFile.write(path, file.encode_to_text(), _lines_in)


func _name(section: String, key: String) -> String:
	return "%s/%s" % [section, key]


## The text in the bytes of a file, line by line, or null if they are none.
static func _lines_in(bytes: PackedByteArray) -> Variant:
	return null if bytes.is_empty() or bytes.has(0) \
			else bytes.get_string_from_utf8().split("\n")


## What the file says: for each "section/key" the value that stands after its
## "=", which may run on over the lines up to the next key or section. Empty
## for a file that is missing or is no text at all.
func _read() -> Dictionary:
	var found := {}
	var lines: Variant = SavedFile.read(path, _lines_in)
	if lines == null:
		return found
	var entry := RegEx.create_from_string("^([A-Za-z0-9_.-]+)\\s*=(.*)$")
	var texts := {}
	var section := ""
	var open := ""
	for line: String in lines:
		var trimmed := line.strip_edges()
		var found_entry := entry.search(trimmed)
		if trimmed.begins_with("[") and trimmed.ends_with("]"):
			section = trimmed.substr(1, trimmed.length() - 2).strip_edges()
			open = ""
		elif found_entry != null:
			open = _name(section, found_entry.get_string(1))
			texts[open] = found_entry.get_string(2)
		elif open != "":
			texts[open] += "\n" + line
	for name: String in texts:
		var read: Variant = str_to_var(texts[name])
		if read is Object:
			# No setting is an object, and a node made here belongs to nobody.
			if not read is RefCounted:
				(read as Object).free()
		elif read != null:
			found[name] = read
	return found


## The value as the setting can hold it, or null if it cannot.
func _fit(rules: Dictionary, new_value: Variant) -> Variant:
	var default: Variant = rules["default"]
	var fitted: Variant = new_value
	if default is bool:
		if not new_value is bool:
			return null
	elif default is int:
		if not (new_value is int or new_value is float):
			return null
		fitted = int(new_value)
	elif default is float:
		if not (new_value is int or new_value is float) or is_nan(float(new_value)):
			return null
		fitted = float(new_value)
	elif typeof(default) != typeof(new_value):
		return null
	var allowed: Array = rules["allowed"]
	if not allowed.is_empty():
		for candidate: Variant in allowed:
			if typeof(candidate) == typeof(fitted) and candidate == fitted:
				return fitted
			if candidate is float and fitted is float and is_equal_approx(candidate, fitted):
				return candidate
		return null
	if rules["low"] != null and rules["high"] != null:
		fitted = clamp(fitted, rules["low"], rules["high"])
	return fitted
