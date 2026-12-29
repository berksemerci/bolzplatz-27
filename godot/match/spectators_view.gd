# SPDX-License-Identifier: GPL-2.0-or-later
class_name SpectatorsView
extends Node3D
## The people who watch a match: on the places Seating gives them, in the
## order it fills them. They follow the match and are moved by it.


## Seats `crowd` people at this ground, or as many as it has room for if that
## is less than 0. `shirts` are the colours of the home and the away team.
## During a match nobody is drawn on the upper tier of the south stand, which
## the camera looks over.
func build(ground: GroundData, crowd: int, _shirts: Array[Color], _in_match: bool) -> void:
	for part in get_children():
		remove_child(part)
		part.free()
	if not Seating.is_open(ground) or crowd == 0:
		return
	# What goes here is modelled in blender/spectators/.


## Lets them take in something that happened on the pitch, as MatchAudio does.
func handle_event(_event: Dictionary, _sim: MatchSim) -> void:
	pass


## Lets them follow the ball. Call it once a frame.
func update(_ball: Vector3, _delta: float) -> void:
	pass


## Leaves out what the camera of a match looks over, or shows all of it.
func set_in_match(_in_match: bool) -> void:
	pass


## As StadiumView.set_lights.
func set_lights(_lamps: float, _flood: float) -> void:
	pass
