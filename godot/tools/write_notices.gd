# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Writes the licence of the Godot Engine and the notices of the libraries
## inside it to a text file, for the packages of the game:
##
##   godot --headless --path godot --script res://tools/write_notices.gd -- FILE
##
## The text comes from the engine that runs the script, so it fits the
## version the game is exported with.


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 1:
		printerr("Usage: --script res://tools/write_notices.gd -- FILE")
		quit(2)
		return
	var file := FileAccess.open(arguments[0], FileAccess.WRITE)
	if file == null:
		printerr("Cannot write %s: %s" % [arguments[0], error_string(FileAccess.get_open_error())])
		quit(1)
		return
	var text := EngineNotices.text()
	file.store_string(text)
	file.close()
	print("Wrote the notices of Godot %s to %s (%d lines)" % [
			Engine.get_version_info()["string"], arguments[0], text.count("\n")])
	quit()
