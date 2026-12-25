# SPDX-License-Identifier: GPL-2.0-or-later
class_name CreditsScreen
extends UiScreen
## Who made what, and under which licences: the game and where it comes from,
## the licences of its code and its artwork, and the notices the Godot Engine
## and the libraries inside it ask to be shown.

const SOURCE := "https://github.com/berksemerci/bolzplatz-27"

var tabs: TabContainer
var texts: Array[ScrollText] = []
var leave: Button


func _init() -> void:
	super()
	heading = "Credits"


func build() -> void:
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(tabs)
	for title: String in ["The game", "Licences", "Godot Engine"]:
		var text := ScrollText.new()
		text.name = title
		tabs.add_child(text)
		texts.append(text)
	_write_about(texts[0])
	_write_licences(texts[1])
	_write_engine(texts[2])
	leave = add_footer_button("Back", back)
	hint.text = "Up and down: read on   ·   Left and right on the tabs: other page   ·   " \
			+ "Escape or B: back"
	tabs.get_tab_bar().focus_mode = Control.FOCUS_ALL
	tabs.tab_changed.connect(_link_focus.unbind(1))
	_link_focus()


func first_focus() -> Control:
	return tabs.get_tab_bar()


func _write_about(text: ScrollText) -> void:
	text.add_heading("Bolzplatz 27")
	text.add_paragraph("Community Edition  ·  a modern revival of the 2006 classic  ·  "
			+ "version %s" % Ui.version(), true)
	text.add_paragraph("Bolzplatz 27 is an unofficial, open-source continuation of "
			+ "Bolzplatz 2006 (also released as Slam Soccer 2006 and Coup de Foot 2006), the "
			+ "comic-style 3D football game by Xenoage Software.")
	text.add_paragraph("This project is an independent community fork. It is not affiliated "
			+ "with or endorsed by Xenoage Software.")
	text.add_paragraph("The game is written from scratch for Bolzplatz 27. It contains no "
			+ "code and no data from the 2006 game. Its teams and its players are made up; "
			+ "none stands for a real club or a real person.")
	text.add_heading("Thanks")
	text.add_paragraph("Bolzplatz 2006 is Copyright © 2006 by Xenoage Software "
			+ "(www.xenoage.com). The people who made it are listed in CREDITS.md, next to "
			+ "the source code.")
	text.add_paragraph("Bolzplatz 27 exists thanks to their decision to release the game as "
			+ "free software.")
	text.add_heading("Source code")
	text.add_paragraph(SOURCE)


func _write_licences(text: ScrollText) -> void:
	text.add_heading("The program")
	text.add_paragraph("GNU General Public License, version 2 or (at your option) any later "
			+ "version.")
	text.add_paragraph("This program is free software; you can redistribute it and/or modify "
			+ "it under the terms of the GNU General Public License as published by the Free "
			+ "Software Foundation; either version 2 of the License, or (at your option) any "
			+ "later version.")
	text.add_paragraph("This program is distributed in the hope that it will be useful, but "
			+ "WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or "
			+ "FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more "
			+ "details.")
	text.add_paragraph("The full text is in the file LICENSE that comes with the source code "
			+ "(%s) and at https://www.gnu.org/licenses/old-licenses/gpl-2.0.html" % SOURCE, true)
	text.add_heading("The artwork")
	text.add_paragraph("The logo, the icon and everything else that is drawn or recorded for "
			+ "Bolzplatz 27 is licensed under Creative Commons Attribution-ShareAlike 4.0 "
			+ "International (CC BY-SA 4.0).")
	text.add_paragraph("https://creativecommons.org/licenses/by-sa/4.0/", true)
	text.add_heading("The engine")
	text.add_paragraph("Bolzplatz 27 is made with Godot Engine, which is free software under "
			+ "the MIT licence. Its notice and those of the libraries inside it are on the "
			+ "next page.")


## What the Godot Engine and the libraries built into it ask to be shown:
## the engine's licence, then for each library who holds the rights and
## under which licence, then the text of every licence named.
func _write_engine(text: ScrollText) -> void:
	text.add_heading("Godot Engine")
	text.add_paragraph("This game uses Godot Engine, available under the following license:")
	text.add_paragraph(Engine.get_license_text().strip_edges())
	text.add_heading("Third-party software in the engine")
	for component: Dictionary in Engine.get_copyright_info():
		var lines: Array[String] = []
		for part: Dictionary in component.get("parts", []):
			for holder: String in part.get("copyright", []):
				lines.append("© " + holder)
			lines.append("Licence: " + str(part.get("license", "")))
		text.push_font(UiTheme.heading_font(), UiTheme.SIZE_BODY)
		text.add_text(str(component.get("name", "")))
		text.pop()
		text.newline()
		text.add_paragraph("\n".join(lines), true)
		text.plain += str(component.get("name", "")) + "\n"
	var licences := Engine.get_license_info()
	var names := licences.keys()
	names.sort()
	for licence: String in names:
		text.add_heading(licence)
		text.add_paragraph(str(licences[licence]).strip_edges(), true)


## Left and right on the tabs change the page, down goes into the text, and
## from its end on to the button.
func _link_focus() -> void:
	var chain: Array[Control] = [tabs.get_tab_bar(), texts[tabs.current_tab], leave]
	Ui.link_column(chain)
	var ends: Array[Control] = [texts[tabs.current_tab], leave]
	Ui.close_sides(ends)
