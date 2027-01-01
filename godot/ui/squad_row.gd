# SPDX-License-Identifier: GPL-2.0-or-later
class_name SquadRow
extends Button
## One player in the list of a squad, as a button: where he plays, his
## number, his name and how good he is there. A player who was picked to
## change places with another one has a yellow frame.

var place := 0
## True for the player who waits for another one to change places with.
var picked := false:
	set(value):
		picked = value
		queue_redraw()
var spot: Label
var number: Label
var title: FitLabel
var figure: Label
var bar := RatingBar.new(60.0, 10.0)

var _texts: HBoxContainer


func _init(at := 0) -> void:
	place = at
	custom_minimum_size.y = 40.0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texts = Ui.row(10)
	_texts.set_anchors_preset(Control.PRESET_FULL_RECT)
	_texts.offset_left = 14.0
	_texts.offset_right = -14.0
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texts)
	spot = Ui.label("", UiTheme.CAPTION)
	spot.custom_minimum_size.x = 28.0
	_texts.add_child(spot)
	number = Ui.label("", UiTheme.STRONG)
	number.custom_minimum_size.x = 28.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_texts.add_child(number)
	title = FitLabel.new("", UiTheme.SIZE_BODY)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_texts.add_child(title)
	figure = Ui.label("", UiTheme.STRONG)
	figure.custom_minimum_size.x = 26.0
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_texts.add_child(figure)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_texts.add_child(bar)


## Shows a player. `nameless` and `number_twice` mark what is wrong with him.
func show_player(player: PlayerData, nameless := false, number_twice := false) -> void:
	var wrong := UiTheme.BRICK.lightened(0.3)
	spot.text = TeamDraft.KIND_SHORT[TeamDraft.kind_of(player.role)]
	number.text = str(player.number)
	number.add_theme_color_override(&"font_color", wrong if number_twice else UiTheme.CHALK)
	title.text = "No name yet" if nameless else player.name
	title.colour = wrong if nameless else UiTheme.CHALK
	figure.text = str(roundi(player.rating() * 100.0))
	bar.rating = player.rating()


func _draw() -> void:
	var lit := has_focus() or get_draw_mode() != DRAW_NORMAL
	_texts.modulate = TeamRow.ON_LIGHT if lit else Color.WHITE
	if picked and not lit:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1.5), UiTheme.accent, false, 3.0)
