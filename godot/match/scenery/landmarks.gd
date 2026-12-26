# SPDX-License-Identifier: GPL-2.0-or-later
class_name Landmarks
extends RefCounted
## The one tall thing a ground can have behind its houses: chimneys, a gas
## holder, a windmill, a crane, a water tower or a clock tower.


## Builds the landmark of `view.place`, if it has one, with its foot at `at`.
## It may be as wide as `room` metres along x and z.
static func build(_view: StadiumView, _at: Vector3, _room := 18.0) -> void:
	pass
