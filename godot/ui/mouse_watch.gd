# SPDX-License-Identifier: GPL-2.0-or-later
class_name MouseWatch
extends Node
## Tells a list whether the focus came to one of its lines with the mouse or
## with the keys. The keys choose a line by going to it. The mouse takes the
## focus with it too, but it only passes over the lines on its way to what
## stands beside them, so with the mouse a line has to be pressed.

## How long after its last move the mouse still counts as what moves the
## focus, in milliseconds.
const PAUSE := 300

var _moved_at := -10000


func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and not motion.relative.is_zero_approx():
		_moved_at = Time.get_ticks_msec()


## True if it was the mouse that moved last.
func leads() -> bool:
	return Time.get_ticks_msec() - _moved_at <= PAUSE
