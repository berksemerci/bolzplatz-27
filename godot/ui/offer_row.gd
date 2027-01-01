# SPDX-License-Identifier: GPL-2.0-or-later
class_name OfferRow
extends Button
## An offer of another team in a list: its kit and its name, whom it gives
## and whom it wants for him.

var offer: SwapOffer
## True for the offer that is shown.
var current := false:
	set(value):
		current = value
		queue_redraw()

var _texts: VBoxContainer


func _init(shown: SwapOffer = null, team: TeamData = null) -> void:
	offer = shown
	custom_minimum_size.y = 76.0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if shown == null or team == null:
		return
	var line := Ui.row(12)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 16.0
	line.offset_right = -14.0
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	var kit := KitView.new(26.0)
	kit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kit.show_kit(KitPalette.kit_of(team))
	line.add_child(kit)
	_texts = Ui.column(1)
	_texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texts.alignment = BoxContainer.ALIGNMENT_CENTER
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_texts)
	_texts.add_child(FitLabel.new(team.name, UiTheme.SIZE_BODY))
	for part: Array in [["give", shown.theirs], ["want", shown.yours]]:
		var member: CareerPlayer = part[1]
		var text := FitLabel.new("%s %s  ·  %s  ·  %d years  ·  %s" % [part[0], member.data.name,
				TeamDraft.KIND_SHORT[int(member.group())], member.age,
				CareerText.points(member.rating())], UiTheme.SIZE_SMALL)
		_texts.add_child(text)


func _draw() -> void:
	var lit := has_focus() or get_draw_mode() != DRAW_NORMAL
	if _texts != null:
		_texts.modulate = TeamRow.ON_LIGHT if lit else Color.WHITE
	if current and not lit:
		draw_rect(Rect2(0.0, 0.0, 6.0, size.y), UiTheme.accent)
