# SPDX-License-Identifier: GPL-2.0-or-later
class_name HubSheet
extends VBoxContainer
## A sheet a session adds to the four of the hub of a season, see
## SeasonSession.extra_sheets(). The hub shows its name in the bar, tells it
## when the season has changed, and leads the focus through it.

## What the sheet is called in the bar.
var title := ""
## The hub the sheet is part of, set by it. Screens are opened over it, and
## its refresh() is called when something was changed here.
var hub: SeasonHubScreen


func _init(called := "") -> void:
	title = called
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 8)


## Shows everything as it is now.
func refresh() -> void:
	pass


## Called when the hub gets another size. `roomy` is false where room is
## short from top to bottom.
func fit(_roomy: bool) -> void:
	pass


## What up and down walk through between the names of the sheets and the
## buttons, from the top.
func chain() -> Array[Control]:
	return []


## Called after the chain has been linked, for the ways that lead sideways.
func link(_above: Control, _below: Control) -> void:
	pass


## Escape was pressed: lets go of what has been begun on this sheet. Returns
## false if there was nothing, and the hub is left.
func cancel() -> bool:
	return false


## What the keys do on this sheet, or "" for what they do on every sheet.
func hint() -> String:
	return ""
