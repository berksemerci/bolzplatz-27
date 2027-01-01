# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiBackdrop
extends TextureRect
## What lies behind every screen: the live scene of MenuStage, and over it as
## much shade as the words of the screen need. Where there is no scene, as in
## the tests, it is the evening sky over dark ground.

## How the shade lies. OPEN leaves the right half of the scene clear, for a
## list of a few words on the left; FRONT clears the middle, for a screen with
## words above and below it; SIDE is darker for a column of controls; CALM puts
## the whole scene out of focus and far into the dark, for tables and long
## lists. The last two lie over a running match, which is their scene: ASIDE is
## dark on the left and VEIL all over.
enum Shade { OPEN, FRONT, SIDE, CALM, ASIDE, VEIL }

const SHADER := preload("res://ui/backdrop.gdshader")
## For each but the last two: how dark and how far in from the left, from below and
## from above, how dark all over, and how far out of focus.
const SHADES: Array[Array] = [
	[Vector2(0.92, 0.6), Vector2(0.72, 0.3), Vector2(0.0, 0.1), 0.0, 0.0],
	[Vector2(0.0, 0.1), Vector2(0.99, 0.56), Vector2(0.9, 0.26), 0.0, 0.0],
	[Vector2(0.94, 0.7), Vector2(0.93, 0.42), Vector2(0.5, 0.2), 0.0, 0.0],
	[Vector2(0.0, 0.1), Vector2(0.4, 0.4), Vector2(0.3, 0.3), 0.8, 0.022]]
const NAMES: Array[StringName] = [&"left", &"below", &"above", &"all_over", &"blur"]
## Seconds the shade takes to become another one.
const CHANGE := 0.3

var shade := Shade.CALM:
	set(value):
		if value != shade:
			shade = value
			_change_shade()

static var _sky: GradientTexture2D

var _material := ShaderMaterial.new()
## How the shade lies now, on its way to what it is to be.
var _now: Array = []
var _stage: MenuStage


func _init(kind := Shade.CALM) -> void:
	shade = kind
	set_anchors_preset(Control.PRESET_FULL_RECT)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture = _sky_texture()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _is_over_a_match():
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture = null
		return
	_material.shader = SHADER
	_material.set_shader_parameter(&"ink", UiTheme.ASPHALT)
	material = _material
	_now = SHADES[kind].duplicate()
	_apply()


func _enter_tree() -> void:
	_stage = Ui.stage()
	if _stage != null and not _is_over_a_match():
		_stage.enter()
		texture = _stage.viewport.get_texture()


func _exit_tree() -> void:
	if _stage != null and not _is_over_a_match():
		_stage.leave()
	_stage = null


func _process(_delta: float) -> void:
	if _stage != null and not _is_over_a_match():
		_material.set_shader_parameter(&"light", _stage.light)


func _draw() -> void:
	if shade == Shade.VEIL:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiTheme.ASPHALT, 0.86))
	elif shade == Shade.ASIDE:
		var dark := Color(UiTheme.ASPHALT, 0.95)
		var bright := Color(UiTheme.ASPHALT, 0.25)
		for part: Array in [[0.0, 0.3, dark, dark], [0.3, 0.75, dark, bright],
				[0.75, 1.0, bright, bright]]:
			var left: float = size.x * part[0]
			var right: float = size.x * part[1]
			draw_polygon([Vector2(left, 0.0), Vector2(right, 0.0), Vector2(right, size.y),
					Vector2(left, size.y)], [part[2], part[3], part[3], part[2]])


func _is_over_a_match() -> bool:
	return shade >= Shade.ASIDE


func _change_shade() -> void:
	if _now.is_empty() or _is_over_a_match():
		return
	var wanted: Array = SHADES[shade]
	if not is_inside_tree():
		_now = wanted.duplicate()
		_apply()
		return
	var from := _now.duplicate()
	var step := func(share: float) -> void:
		for i in wanted.size():
			_now[i] = lerp(from[i], wanted[i], share)
		_apply()
	create_tween().tween_method(step, 0.0, 1.0, CHANGE).set_trans(Tween.TRANS_SINE)


func _apply() -> void:
	for i in NAMES.size():
		_material.set_shader_parameter(NAMES[i], _now[i])


static func _sky_texture() -> GradientTexture2D:
	if _sky == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.52, 0.6, 1.0])
		gradient.colors = PackedColorArray([Color("7d93ad"), Color("dfae8f"), Color("6b4b45"),
				Color("2c2f3a")])
		_sky = GradientTexture2D.new()
		_sky.gradient = gradient
		_sky.fill_to = Vector2(0.0, 1.0)
		_sky.width = 16
		_sky.height = 256
	return _sky
