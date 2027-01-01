# SPDX-License-Identifier: GPL-2.0-or-later
class_name MenuEntry
extends Button
## A word of the main menu, set straight on the scene. The one with the focus
## grows, a block of the accent comes in from the edge of the screen beside it,
## and a line under it says what it leads to.

const SIZE := 42
const LIT_SIZE := 62
const SECONDS := 0.14
## The block of the accent: where it ends left of the word, and how wide it is.
const BLOCK_GAP := 17.0
const BLOCK_WIDTH := 50.0

## The line that is shown below the word while it has the focus, or null.
var detail: Label

var _share := 0.0


func _init(called: String, about := "") -> void:
	text = called
	theme_type_variation = UiTheme.MENU_ENTRY
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if about != "":
		detail = Ui.label(about)
		detail.visible = false
	focus_entered.connect(_light_up.bind(true))
	focus_exited.connect(_light_up.bind(false))
	_grow(0.0)


func _draw() -> void:
	if _share > 0.0:
		var height := size.y * 0.74
		draw_rect(Rect2(-BLOCK_GAP - BLOCK_WIDTH - (1.0 - _share) * BLOCK_WIDTH,
				(size.y - height) * 0.5, BLOCK_WIDTH, height), UiTheme.accent)


func _light_up(lit: bool) -> void:
	if detail != null:
		detail.visible = lit
	if not is_inside_tree():
		_grow(float(lit))
		return
	create_tween().tween_method(_grow, _share, float(lit), SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _grow(share: float) -> void:
	_share = share
	add_theme_font_size_override(&"font_size", roundi(lerpf(SIZE, LIT_SIZE, share)))
	queue_redraw()
