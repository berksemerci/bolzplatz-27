# SPDX-License-Identifier: GPL-2.0-or-later
class_name ScoreboardView
extends Node3D
## The scoreboard of an empty lot that is built up: a chalkboard, plates to
## flip over, or lamps. Where it is and how large says Seating. The boards and
## what holds them were modelled in Blender (blender/scoreboard/, whose
## boards.py has the same measures); what they show is drawn here.

const MODELS := preload("res://art/models/scoreboard/scoreboard.glb")
const FIGURES := preload("res://art/models/scoreboard/figures.webp")
const CHALK := preload("res://art/models/scoreboard/chalk.webp")
const SHADER := preload("res://match/shaders/scoreboard.gdshader")

const CHALKBOARD := 1
const PLATES := 2
const LAMPS := 3

## The middle of a team on the plates, from the middle of the board; for its
## letters and its figures: how large a plate is, how far apart their middles
## are, how high, and how far in front of the board.
const TEAM := 0.755
const LETTER := Vector2(0.25, 0.35)
const LETTER_STEP := 0.285
const LETTER_AT := Vector2(1.055, 0.066)
const FIGURE := Vector2(0.46, 0.72)
const FIGURE_STEP := 0.5
const FIGURE_AT := Vector2(0.445, 0.055)
## The slate and the field of lamps on their boards: where, and how far in front.
const SLATE := Rect2(-0.775, 0.09, 1.55, 0.94)
const SLATE_FRONT := 0.004
const FIELD := Rect2(-2.09, 0.08, 4.18, 1.33)
const FIELD_FRONT := 0.04

## The lamps: how many there are, and what is where among them, from the upper
## left. The middle of a team is so far from the left and from the right.
const FIELD_LAMPS := Vector2i(88, 28)
const FIELD_TEAM := 19
const FIELD_NAMES := 1
const FIELD_SCORE := 12
const FIELD_MINUTE := 2
const NAME_LIGHT := Color(1.0, 0.68, 0.3)
const SCORE_LIGHT := Color(1.0, 0.36, 0.02)
const MINUTE_LIGHT := Color(0.28, 1.0, 0.16)

## Seconds until a figure has flipped over or is written, and how long the
## lamps blink after a goal, how often in a second.
const FLIP_SECONDS := 0.45
const CHALK_SECONDS := 1.6
const BLINK_SECONDS := 2.0
const BLINKS := 3.0
## No board has room for more.
const MOST := 99

static var _parts := {}

## What it shows: the goals of both teams, the minute, and what the teams are
## called for short.
var score: Array[int] = [0, 0]
var minute := 0
var names: Array[String] = ["", ""]

var _step := 0
var _solid: MeshInstance3D
var _paint: ShaderMaterial
var _face: ShaderMaterial
var _veil := ShaderMaterial.new()
var _field: Image
var _field_texture: ImageTexture
## How far each figure has changed, and how long the lamps still blink.
var _turned := Vector4.ONE
var _blinking := 0.0


func _init() -> void:
	_veil.shader = StandsView.VEIL_SHADER
	set_process(false)


## Puts up the scoreboard of this ground, in place of the one that was there.
func build(ground: GroundData, short_names: Array[String] = ["HOM", "AWY"]) -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	names = short_names
	_step = ground.scoreboard if Seating.is_open(ground) else 0
	_solid = null
	_face = null
	_paint = null
	set_process(false)
	if _step == 0:
		return
	var place := Seating.scoreboard_place(ground)
	_build_board(ground, place)
	var face := MeshInstance3D.new()
	face.name = "Face"
	face.mesh = _face_mesh()
	face.transform = place
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_face = ShaderMaterial.new()
	_face.shader = SHADER
	_face.set_shader_parameter("kind", _step)
	_face.set_shader_parameter("figures", FIGURES)
	_face.set_shader_parameter("chalk", CHALK)
	_face.set_shader_parameter("axle", FIGURE_AT)
	face.material_override = _face
	add_child(face)
	if _step == LAMPS:
		_field = Image.create_empty(FIELD_LAMPS.x, FIELD_LAMPS.y, false, Image.FORMAT_RGBA8)
		_light_lamps()
		_field_texture = ImageTexture.create_from_image(_field)
		_face.set_shader_parameter("field", _field_texture)
		_face.set_shader_parameter("field_far", _field_texture)
	_face.set_shader_parameter("shown", figures(score))
	_settle()
	set_lights(0.0, 0.0)


## Tells it how the match stands. Costs nothing as long as nothing changes.
func show_score(home: int, away: int, now: int) -> void:
	if score[0] == home and score[1] == away and minute == now:
		return
	var old := score
	score = [home, away]
	minute = now
	if _step == 0:
		return
	if score != old:
		_change(figures(old), figures(score), home > old[0] or away > old[1])
	if _step == LAMPS:
		_light_lamps()
		_field_texture.update(_field)


## As StadiumView.set_lights.
func set_lights(lamps: float, flood: float) -> void:
	if _step == 0:
		return
	_paint.set_shader_parameter("lamps", lamps)
	_paint.set_shader_parameter("flood", flood)
	_face.set_shader_parameter("lamps", lamps)
	# As the stands: at night the light comes from the masts.
	_solid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lamps < 0.8 \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Tens and ones of both teams, -1 where there is nothing to write.
static func figures(of: Array[int]) -> Vector4i:
	var home := clampi(of[0], 0, MOST)
	var away := clampi(of[1], 0, MOST)
	return Vector4i(home / 10 if home > 9 else -1, home % 10, away / 10 if away > 9 else -1,
			away % 10)


## True while a figure flips over or the lamps blink.
func is_moving() -> bool:
	return is_processing()


func _process(delta: float) -> void:
	if _face == null:
		set_process(false)
		return
	_blinking = maxf(_blinking - delta, 0.0)
	var seconds := CHALK_SECONDS if _step == CHALKBOARD else FLIP_SECONDS
	for i in 4:
		_turned[i] = minf(_turned[i] + delta / seconds, 1.0)
	if _turned == Vector4.ONE and _blinking == 0.0:
		_settle()
		return
	# A plate falls, so it gets faster.
	var way := _turned
	if _step == PLATES:
		way = Vector4(_turned.x ** 1.7, _turned.y ** 1.7, _turned.z ** 1.7, _turned.w ** 1.7)
	_face.set_shader_parameter("turned", way)
	var dark := _blinking > 0.0 and fmod(_blinking * BLINKS, 1.0) > 0.5
	_face.set_shader_parameter("blink", 0.12 if dark else 1.0)


## Nothing moves any more.
func _settle() -> void:
	_turned = Vector4.ONE
	_blinking = 0.0
	_face.set_shader_parameter("turned", _turned)
	_face.set_shader_parameter("blink", 1.0)
	set_process(false)


func _change(old: Vector4i, new: Vector4i, scored: bool) -> void:
	_face.set_shader_parameter("before", old)
	_face.set_shader_parameter("shown", new)
	for i in 4:
		_turned[i] = 1.0 if old[i] == new[i] else 0.0
	if _step == CHALKBOARD:
		# One hand writes both figures of a team.
		for team in 2:
			_turned[team * 2 + 1] = minf(_turned[team * 2], _turned[team * 2 + 1])
	elif _step == LAMPS:
		_turned = Vector4.ONE
		_blinking = BLINK_SECONDS if scored else 0.0
	_face.set_shader_parameter("turned", _turned)
	set_process(true)


## Works out which lamps are on. Alpha 1 is for those that blink after a goal.
func _light_lamps() -> void:
	_field.fill(Color(0.0, 0.0, 0.0, 0.0))
	var wide := LampLetters.LETTER_SIZE.x + 2
	for team in 2:
		var middle := FIELD_TEAM if team == 0 else FIELD_LAMPS.x - FIELD_TEAM
		var text := names[team].to_upper().left(3)
		var x := middle - (text.length() * wide - 2) / 2
		for i in text.length():
			LampLetters.write(_field, LampLetters.LETTERS, text[i],
					Vector2i(x + i * wide, FIELD_NAMES), Color(NAME_LIGHT, 0.0))
		var goals := str(clampi(score[team], 0, MOST))
		var step := LampLetters.FIGURE_SIZE.x + 3
		x = middle - (goals.length() * step - 3) / 2
		for i in goals.length():
			LampLetters.write_figure(_field, int(goals[i]), Vector2i(x + i * step, FIELD_SCORE),
					Color(SCORE_LIGHT, 1.0))
	var now := str(maxi(minute, 0))
	var small := LampLetters.SMALL_SIZE.x + 1
	var left := (FIELD_LAMPS.x - now.length() * small - 3) / 2
	for i in now.length():
		LampLetters.write(_field, LampLetters.SMALL, now[i],
				Vector2i(left + i * small, FIELD_MINUTE), Color(MINUTE_LIGHT, 0.0))
	LampLetters.write(_field, LampLetters.SMALL, "'",
			Vector2i(left + now.length() * small, FIELD_MINUTE), Color(MINUTE_LIGHT, 0.0))
	for y in 2:
		_field.fill_rect(Rect2i(FIELD_LAMPS.x / 2 - 1, FIELD_SCORE + 3 + y * 6, 3, 3),
				Color(SCORE_LIGHT, 0.0))


## The board and what holds it as one mesh, in the paints of the ground.
func _build_board(ground: GroundData, place: Transform3D) -> void:
	var tiers := Seating.tiers(ground, Seating.Stand.NORTH)
	var foot := place
	if Seating.has_scoreboard_legs(ground):
		foot.origin.y = 0.0
	_solid = MeshInstance3D.new()
	_solid.name = "Board"
	_solid.mesh = _compose([["Board%d" % _step, Transform3D.IDENTITY],
			["Hold%d_%d" % [_step, tiers], place.affine_inverse() * foot]])
	_solid.transform = place
	_paint = ShaderMaterial.new()
	_paint.shader = StandsView.SHADER
	_paint.set_shader_parameter("look_tiles", StandsView.LOOK_TILES)
	_paint.set_shader_parameter("surface_tiles", StandsView.SURFACE_TILES)
	_paint.set_shader_parameter("signs", StandsView.SIGNS)
	_paint.set_shader_parameter("board_paint", ground.board_colour)
	_paint.set_shader_parameter("accent_paint", ground.accent)
	_solid.set_surface_override_material(0, _paint)
	if _solid.mesh.get_surface_count() > 1:
		_solid.set_surface_override_material(1, _veil)
	add_child(_solid)


## Puts parts (their name and where they go) together: a surface for what is
## solid and, if they stand on the ground, one for the shade there.
static func _compose(parts: Array[Array]) -> ArrayMesh:
	if _parts.is_empty():
		var scene := MODELS.instantiate()
		for node in scene.find_children("*", "MeshInstance3D", true, false):
			_parts[str(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	var made := ArrayMesh.new()
	for stuff: String in [StandsView.SOLID, StandsView.VEIL]:
		var tool_ := SurfaceTool.new()
		var found := false
		for part in parts:
			var mesh: Mesh = _parts[part[0]]
			for surface in mesh.get_surface_count():
				if mesh.surface_get_material(surface).resource_name == stuff:
					tool_.append_from(mesh, surface, part[1])
					found = true
		if found:
			tool_.commit(made)
	return made


## What shows the score, for scoreboard.gdshader, in the frame of the board.
func _face_mesh() -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	match _step:
		CHALKBOARD:
			_add_quad(made, SLATE, SLATE_FRONT, Vector2(0.0, 1.0), Vector2.ZERO)
		LAMPS:
			_add_quad(made, FIELD, FIELD_FRONT, Vector2(0.0, 1.0), Vector2.ZERO)
		PLATES:
			for team in 2:
				var middle := TEAM * (team * 2 - 1)
				var text := names[team].to_upper().left(3)
				for i in text.length():
					var x := middle + (i - (text.length() - 1) * 0.5) * LETTER_STEP
					_add_quad(made, Rect2(Vector2(x, LETTER_AT.x) - LETTER * 0.5, LETTER),
							LETTER_AT.y, Vector2(0.0, 1.0), Vector2(4 + _cell(text[i]), 0.0))
				for i in 2:
					var low := Vector2(middle + (i - 0.5) * FIGURE_STEP, FIGURE_AT.x) - FIGURE * 0.5
					var half := Vector2(FIGURE.x, FIGURE.y * 0.5)
					var upper := Rect2(low + Vector2(0.0, half.y), half)
					var number := team * 2 + i
					_add_quad(made, upper, FIGURE_AT.y, Vector2(0.0, 0.5), Vector2(number, 0))
					_add_quad(made, Rect2(low, half), FIGURE_AT.y, Vector2(0.5, 1.0),
							Vector2(number, 1))
					_add_quad(made, upper, FIGURE_AT.y, Vector2(0.0, 0.5), Vector2(number, 2))
	return made.commit()


## The cell of a letter or figure in the picture of them; an empty one for
## anything else.
static func _cell(sign_: String) -> int:
	var code := sign_.unicode_at(0)
	if code >= 65 and code <= 90:
		return code - 65
	if code >= 48 and code <= 57:
		return code - 48 + 26
	return 36


## `rows` is where its upper and lower edge are on the picture, `what` goes
## into UV2.
static func _add_quad(made: SurfaceTool, box: Rect2, front: float, rows: Vector2,
		what: Vector2) -> void:
	var corners: Array[Vector2] = [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0),
			Vector2(1, 1), Vector2(1, 0)]
	for corner in corners:
		made.set_normal(Vector3.BACK)
		made.set_uv(Vector2(corner.x, lerpf(rows.y, rows.x, corner.y)))
		made.set_uv2(what)
		var at := box.position + box.size * corner
		made.add_vertex(Vector3(at.x, at.y, front))
