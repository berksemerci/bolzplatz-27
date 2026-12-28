# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The floors a ground can have and the ways its lines can be made: every
## floor has its pictures, and the shaders count floors and lines as the data
## of a ground does.

const TURF := "res://match/shaders/artificial_turf.gdshader"
const FIELD := "res://match/shaders/turf.gdshader"
const EARTH := "res://match/shaders/earth.gdshader"
const ASPHALT := "res://match/shaders/asphalt.gdshader"
const LINES := "res://match/shaders/pitch_lines.gdshaderinc"
const SHADERS := {
	GroundData.PitchSurface.TURF: TURF,
	GroundData.PitchSurface.MEADOW: FIELD,
	GroundData.PitchSurface.COURT: FIELD,
	GroundData.PitchSurface.ASH: FIELD,
	GroundData.PitchSurface.EARTH: EARTH,
	GroundData.PitchSurface.LEVELLED: EARTH,
	GroundData.PitchSurface.PACKED: EARTH,
	GroundData.PitchSurface.ASPHALT: ASPHALT,
	GroundData.PitchSurface.PATCHED: ASPHALT,
}
## What a floor shows even without a picture of its own.
const OPTIONAL: PackedStringArray = ["floor_light", "earth_relief", "made_surface",
	"made_normal", "relief", "line_looks", "rope_surface", "rope_normal"]


func test_every_floor_is_one_mesh_with_all_its_pictures() -> void:
	for surface: int in GroundData.PitchSurface.values():
		for lines: int in GroundData.Lines.values():
			var material := _floor(surface, lines, GroundData.Enclosure.CAGE)
			var what := "%s with lines of %s" % [GroundData.SURFACE_KEYS[surface],
					GroundData.LINES_KEYS[lines]]
			check(material.shader.resource_path == SHADERS[surface], "%s: its shader" % what)
			check(material.get_shader_parameter("line_kind") == lines, "%s: its lines" % what)
			var missing: Array[String] = []
			for uniform in material.shader.get_shader_uniform_list():
				if uniform["type"] == TYPE_OBJECT and not OPTIONAL.has(uniform["name"]) \
						and material.get_shader_parameter(uniform["name"]) == null:
					missing.append(uniform["name"])
			check(missing.is_empty(), "%s: no picture is missing (%s)" % [what, missing])
			var rope := lines == GroundData.Lines.ROPE
			check((material.get_shader_parameter("rope_surface") != null) == rope
					and (material.get_shader_parameter("rope_normal") != null) == rope
					and (material.get_shader_parameter("line_looks") != null) != rope,
					"%s: and only the pictures of its own lines are read" % what)


func test_the_steps_of_earth_and_asphalt_differ() -> void:
	var seen: Array[Texture2D] = []
	for surface: GroundData.PitchSurface in [GroundData.PitchSurface.EARTH,
			GroundData.PitchSurface.LEVELLED, GroundData.PitchSurface.PACKED]:
		var material := _floor(surface, GroundData.Lines.CHALK, GroundData.Enclosure.OPEN)
		var marks: Texture2D = material.get_shader_parameter("earth_marks")
		check(material.get_shader_parameter("surface") == surface and not seen.has(marks),
				"%s has marks of its own" % GroundData.SURFACE_KEYS[surface])
		seen.append(marks)
		check((material.get_shader_parameter("made_surface") != null)
				== (surface != GroundData.PitchSurface.EARTH), "raked and rolled earth was made")
	var fresh := _floor(GroundData.PitchSurface.ASPHALT, 0, GroundData.Enclosure.CAGE)
	var old := _floor(GroundData.PitchSurface.PATCHED, 0, GroundData.Enclosure.CAGE)
	check(not fresh.get_shader_parameter("patched") and old.get_shader_parameter("patched")
			and old.get_shader_parameter("relief") != null
			and old.get_shader_parameter("marks_picture")
			!= fresh.get_shader_parameter("marks_picture"), "only old asphalt has patches")


func test_a_floor_without_a_fence_has_an_edge() -> void:
	for enclosure: int in GroundData.Enclosure.values():
		var open := enclosure == GroundData.Enclosure.OPEN
		var earth := _floor(GroundData.PitchSurface.PACKED, 0, enclosure)
		var asphalt := _floor(GroundData.PitchSurface.PATCHED, 0, enclosure)
		check(earth.get_shader_parameter("frayed") == open
				and asphalt.get_shader_parameter("open_edge") == open,
				"%s: it frays or breaks off only in the open" % GroundData.ENCLOSURE_KEYS[enclosure])


## A shader cannot read the enums of a script: its numbers are written again.
func test_the_shaders_count_as_the_ground_does() -> void:
	var earth := FileAccess.get_file_as_string(EARTH)
	for key: String in ["EARTH", "LEVELLED", "PACKED"]:
		check(earth.contains("const int %s = %d;" % [key, GroundData.PitchSurface[key]]), key)
	var field := FileAccess.get_file_as_string(FIELD)
	for key: String in ["MEADOW", "COURT", "ASH"]:
		check(field.contains("const int %s = %d;" % [key, GroundData.PitchSurface[key]]), key)
	var turf := FileAccess.get_file_as_string(TURF)
	for key: String in ["ACROSS", "ALONG", "CHECKS", "AREAS"]:
		var line := "const int %s = %d;" % [key, GroundData.Pattern[key]]
		check(turf.contains(line) and field.contains(line), key)
	var lines := FileAccess.get_file_as_string(LINES)
	var names := {"PAINTED": "PAINT", "SCRAPED": "SCRAPED", "ROPED": "ROPE", "CHALKED": "CHALK"}
	for key: String in names:
		check(lines.contains("const int %s = %d;" % [key, GroundData.Lines[names[key]]]), key)


func _floor(surface: int, lines: int, enclosure: int) -> ShaderMaterial:
	var ground := GroundData.new()
	ground.surface = surface as GroundData.PitchSurface
	ground.lines = lines as GroundData.Lines
	ground.enclosure = enclosure as GroundData.Enclosure
	var pitch := Pitch.new()
	ground.lay_out(pitch)
	var view := PitchView.new()
	view.build(pitch, ground)
	var material := view.turf.material_override as ShaderMaterial
	check(view.turf.mesh.get_surface_count() == 1, "one surface to draw")
	view.free()
	return material
