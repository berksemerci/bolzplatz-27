# SPDX-License-Identifier: GPL-2.0-or-later
class_name ScoreboardView
extends Node3D
## The scoreboard of an empty lot that is built up: a chalkboard, numbers to
## flip or lamps. Where it is and how large says Seating.

## What it shows: the goals of both teams, the minute, and what the teams are
## called for short.
var score: Array[int] = [0, 0]
var minute := 0
var names: Array[String] = ["", ""]

var _material := StandardMaterial3D.new()


## Puts up the scoreboard of this ground, in place of the one that was there.
func build(ground: GroundData, short_names: Array[String] = ["HOM", "AWY"]) -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	names = short_names
	if not Seating.is_open(ground) or ground.scoreboard == 0:
		return
	var size := Seating.SCOREBOARD_SIZES[ground.scoreboard]
	var board := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size.x, size.y, 0.12)
	board.mesh = box
	board.material_override = _material
	board.transform = Seating.scoreboard_place(ground) \
			* Transform3D(Basis.IDENTITY, Vector3(0.0, size.y * 0.5, 0.0))
	add_child(board)


## Tells it how the match stands. Costs nothing as long as nothing changes.
func show_score(home: int, away: int, now: int) -> void:
	score = [home, away]
	minute = now


## As StadiumView.set_lights.
func set_lights(_lamps: float, _flood: float) -> void:
	pass
