# SPDX-License-Identifier: GPL-2.0-or-later
class_name FloodlightsView
extends Node3D
## The floodlight masts of an empty lot that is built up: where they stand and
## how high their lamps hang says Seating. The light itself is made by
## MatchLighting; here are the masts and the glow of their lamps.

var _material := StandardMaterial3D.new()


## Puts up the masts of this ground, in place of those that were there.
func build(ground: GroundData) -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	var height := Seating.LAMP_HEIGHTS[ground.lights]
	for mast in Seating.masts(ground):
		var pole := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.2, height, 0.2)
		pole.mesh = box
		pole.material_override = _material
		pole.transform = mast * Transform3D(Basis.IDENTITY, Vector3(0.0, height * 0.5, 0.0))
		add_child(pole)


## As StadiumView.set_lights, but `on` is how brightly the floodlights
## shine, from 0 to 1.
func set_lights(_lamps: float, _on: float) -> void:
	pass
