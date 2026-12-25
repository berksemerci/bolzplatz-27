# SPDX-License-Identifier: GPL-2.0-or-later
class_name AudioSettings
extends RefCounted
## The audio buses of the game and their volume, for the settings menu.
##
## The buses are laid out in default_bus_layout.tres:
##
##   Master       everything; a limiter keeps loud moments from clipping
##     Effects    ball, players, referee
##     Crowd      the people around the cage
##     Ambience   traffic, wind, birds
##     Interface  menus
##     Music      nothing yet
##
## A volume here is a number from 0 (silent) to 1 (as loud as it is mixed):
## the factor the signal is multiplied by.

const MASTER := &"Master"
const EFFECTS := &"Effects"
const CROWD := &"Crowd"
const AMBIENCE := &"Ambience"
const INTERFACE := &"Interface"
const MUSIC := &"Music"
const BUSES: Array[StringName] = [MASTER, EFFECTS, CROWD, AMBIENCE, INTERFACE, MUSIC]

## A bus at or below this level counts as silent.
const SILENT_DB := -80.0


## Sets the volume of `bus` to a value from 0 to 1. A bus that does not exist
## is left alone.
static func set_volume(bus: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var level := maxf(linear_to_db(clampf(volume, 0.0, 1.0)), SILENT_DB)
	AudioServer.set_bus_volume_db(index, level)


## The volume of `bus` from 0 to 1, whether it is muted or not.
static func get_volume(bus: StringName) -> float:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return 0.0
	var level := AudioServer.get_bus_volume_db(index)
	return 0.0 if level <= SILENT_DB else clampf(db_to_linear(level), 0.0, 1.0)


## Mutes `bus` or lets it be heard again. Its volume is kept.
static func set_muted(bus: StringName, muted: bool) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_mute(index, muted)


static func is_muted(bus: StringName) -> bool:
	var index := AudioServer.get_bus_index(bus)
	return index >= 0 and AudioServer.is_bus_mute(index)
