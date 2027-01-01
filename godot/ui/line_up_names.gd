# SPDX-License-Identifier: GPL-2.0-or-later
class_name LineUpNames
extends Control
## Writes under everybody who stands in the live scene what he is called, what
## he plays and how good he is. The names follow the camera.

const LETTERS := 22
const SMALL_LETTERS := 17
## Smaller than this no name is written beside anything.
const LEAST_BESIDE := 19
const GAP := 8.0
## The room between two names side by side.
const APART := 14.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var stage := Ui.stage()
	if stage == null or stage.shot == null or stage.shot.act != StageShot.Act.LINE_UP:
		return
	var feet := stage.feet()
	var screen := get_viewport_rect().size
	var spots: Array[Vector2] = []
	var apart := INF
	for spot in feet:
		spots.append(get_global_transform().affine_inverse() * (spot * screen))
		if spots.size() > 1:
			apart = minf(apart, spots[-1].x - spots[-2].x)
	var font := UiTheme.heading_font()
	var surnames := PackedStringArray()
	var abouts := PackedStringArray()
	var widest := 0.0
	for i in spots.size():
		var player: PlayerData = stage.shot.people[i][1]
		surnames.append(player.name.get_slice(" ", player.name.get_slice_count(" ") - 1))
		abouts.append("%s %d" % [TeamDraft.KIND_SHORT[TeamDraft.kind_of(player.role)],
				roundi(player.rating() * 100.0)])
		widest = maxf(widest, UiDraw.width_of(font, abouts[-1], SMALL_LETTERS))
	var letters := UiDraw.common_size(font, surnames, apart - APART - GAP - widest, LETTERS)
	# Where that makes the names too small, the rest stands below them.
	var below := letters < LEAST_BESIDE
	if below:
		letters = UiDraw.common_size(font, surnames, apart - APART, LETTERS)
	for i in spots.size():
		var name_width := UiDraw.width_of(font, surnames[i], letters)
		var about_width := UiDraw.width_of(font, abouts[i], SMALL_LETTERS)
		var base := spots[i] + Vector2(0.0, LETTERS)
		if below:
			_write(font, base - Vector2(name_width * 0.5, 0.0), surnames[i], letters,
					UiTheme.CHALK, stage.light)
			_write(font, base + Vector2(-about_width * 0.5, SMALL_LETTERS + 2.0), abouts[i],
					SMALL_LETTERS, UiTheme.accent.lightened(0.45), stage.light)
		else:
			var left := base - Vector2((name_width + GAP + about_width) * 0.5, 0.0)
			_write(font, left, surnames[i], letters, UiTheme.CHALK, stage.light)
			_write(font, left + Vector2(name_width + GAP, 0.0), abouts[i], SMALL_LETTERS,
					UiTheme.accent.lightened(0.45), stage.light)


## Words with a shadow, so that they can be read on any ground.
func _write(font: Font, at: Vector2, text: String, letters: int, colour: Color,
		light: float) -> void:
	draw_string(font, at + Vector2(0.0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters,
			Color(UiTheme.TAR, light))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(colour, light))
