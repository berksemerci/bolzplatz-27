# SPDX-License-Identifier: GPL-2.0-or-later
class_name EngineNotices
extends RefCounted
## What the Godot Engine and the libraries built into it ask to be passed on
## with every copy of the game, as plain text: the engine's licence, then for
## each library who holds the rights and under which licence, then the text
## of every licence named.
##
## The credits of the game show the same on screen. tools/write_notices.gd
## writes this text to a file, which goes into every package of the game.

const RULE := "------------------------------------------------------------------------"


static func text() -> String:
	var lines := PackedStringArray()
	lines.append("Bolzplatz 27 uses Godot Engine, available under the following license:")
	lines.append("")
	lines.append(Engine.get_license_text().strip_edges())
	lines.append("")
	lines.append(RULE)
	lines.append("Third-party software in the engine")
	lines.append(RULE)
	for component: Dictionary in Engine.get_copyright_info():
		lines.append("")
		lines.append(str(component.get("name", "")))
		for part: Dictionary in component.get("parts", []):
			for holder: String in part.get("copyright", []):
				lines.append("  (c) " + holder)
			lines.append("  License: " + str(part.get("license", "")))
	var licences := Engine.get_license_info()
	for licence: String in licence_names():
		lines.append("")
		lines.append(RULE)
		lines.append(licence)
		lines.append(RULE)
		lines.append("")
		lines.append(str(licences[licence]).strip_edges())
	return "\n".join(lines) + "\n"


## The names of the licences whose text the engine carries, in order.
static func licence_names() -> Array[String]:
	var names: Array[String] = []
	names.assign(Engine.get_license_info().keys())
	names.sort()
	return names
