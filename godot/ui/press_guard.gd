# SPDX-License-Identifier: GPL-2.0-or-later
class_name PressGuard
extends RefCounted
## Keeps presses from counting that were meant for what was there a moment
## ago. Whoever hammers the button for a pass as the final whistle goes means
## the ball, and not the way out of the match.
##
## Once started it refuses every press for a time, a second unless it is made
## with another one, and then until the button has been up for a moment: one
## that is still held down has to be let go first, and hammering does not get
## through either. After that the first press counts at once.

const SECONDS := 1.0
## Presses that follow each other faster than this are hammering.
const PAUSE_SECONDS := 0.3
## The same two for the menus, where the second half of a double press is all
## that has to be caught: whoever means to go on quickly does not wait.
const MENU_SECONDS := 0.4
const MENU_PAUSE_SECONDS := 0.2
## A frame does not count for more than this, so that a scene that takes long
## to come up does not use up the time before anybody has seen it.
const LONGEST_FRAME := 0.1

var _seconds := SECONDS
var _pause := PAUSE_SECONDS
var _seconds_left := 0.0


func _init(seconds := SECONDS, pause := PAUSE_SECONDS) -> void:
	_seconds = seconds
	_pause = pause


func start() -> void:
	_seconds_left = _seconds


## Call this in every frame with the seconds that have passed and whether the
## button is down.
func step(delta: float, held: bool) -> void:
	if _seconds_left <= 0.0:
		return
	_seconds_left -= minf(delta, LONGEST_FRAME)
	if held:
		_seconds_left = maxf(_seconds_left, _pause)


## True while presses do not count.
func is_closed() -> bool:
	return _seconds_left > 0.0


## To be asked for every press. True if this one does not count.
func refuses() -> bool:
	if not is_closed():
		return false
	_seconds_left = maxf(_seconds_left, _pause)
	return true
