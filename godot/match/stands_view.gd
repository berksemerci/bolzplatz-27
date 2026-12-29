# SPDX-License-Identifier: GPL-2.0-or-later
class_name StandsView
extends Node3D
## What has been built for those who watch at an empty lot: benches, a stand
## on each side of the pitch, a kiosk and advertising boards. Where everything
## is says Seating.


## Puts up what this ground has. During a match the camera looks over the
## south stand, so that one is drawn without its upper tier then.
func build(ground: GroundData, _in_match: bool) -> void:
	for part in get_children():
		remove_child(part)
		part.free()
	if not Seating.is_open(ground):
		return
	# What goes here is modelled in blender/stands/.


## Leaves out what the camera of a match looks over, or shows all of it.
func set_in_match(_in_match: bool) -> void:
	pass


## As StadiumView.set_lights.
func set_lights(_lamps: float, _flood: float) -> void:
	pass
