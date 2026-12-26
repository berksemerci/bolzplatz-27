# SPDX-License-Identifier: GPL-2.0-or-later
class_name SummerPage
extends VBoxContainer
## One step of the summer of a career, as SummerScreen shows it: what
## happened, and what the person can decide about it. Every step can be
## passed over; then the career decides.

var screen: SummerScreen
var session: CareerSession


func _init(of: SummerScreen = null) -> void:
	screen = of
	session = of.session if of != null else null
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 8)


## Shows the step as it stands. Called when the page is made and after
## everything that was decided on it.
func refresh() -> void:
	pass


## Called when the screen gets another size.
func fit(_roomy: bool) -> void:
	pass


## Where the focus starts, or null for the button that goes on.
func first_focus() -> Control:
	return null


## What up and down walk through before the buttons, from the top.
func chain() -> Array[Control]:
	return []


## Called after the chain has been linked, for the ways that lead sideways.
func link(_below: Control) -> void:
	pass


## True if the career may decide what is still open when the screen goes on.
func leaves_to_career() -> bool:
	return true


## What the keys do on this page.
func hint() -> String:
	return "Escape or B: leave the summer for now"
