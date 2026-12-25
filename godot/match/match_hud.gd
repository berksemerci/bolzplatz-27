# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchHud
extends CanvasLayer
## Scoreboard, messages, each local player's stamina and power bars, and the
## list of controls.

const HELP_TEXT := """Player 1:  move W A S D  ·  pass J  ·  shoot K  ·  sprint L or Shift  ·  switch player Space
Player 2:  move arrow keys  ·  number pad: pass 1, shoot 2, sprint 3, switch 0  ·  F2 joins or leaves
Gamepad:  left stick  ·  A pass  ·  B or X shoot  ·  RB or RT sprint  ·  LB or Y switch
Hold pass or shoot longer for more power  ·  without the ball, shoot is a slide tackle
R starts a new match  ·  F1 shows or hides this"""

var _team_labels: Array[Label] = []
## Per team: a row with one small red card for each player sent off.
var _red_cards: Array[HBoxContainer] = []
var _score: Label
var _clock: Label
var _title: Label
var _detail: Label
var _hint: Label
var _help: Control
var _panels: Array[Control] = []
var _stamina: Array[ProgressBar] = []
var _power: Array[ProgressBar] = []
var _message_seconds := 0.0
var _message_stays := false
## Seconds until the list of controls hides itself.
var _help_seconds := 20.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_scoreboard(root)
	_build_messages(root)
	_build_help(root)
	_build_player_panel(root, 0)
	_build_player_panel(root, 1)


func _process(delta: float) -> void:
	if _help_seconds > 0.0:
		_help_seconds -= delta
		if _help_seconds <= 0.0:
			_help.visible = false
	if _message_stays or _message_seconds <= 0.0:
		return
	_message_seconds -= delta
	if _message_seconds <= 0.0:
		_title.text = ""
		_detail.text = ""


func set_teams(names: Array[String], colours: Array[Color]) -> void:
	for team in 2:
		_team_labels[team].text = names[team].to_upper()
		_team_labels[team].add_theme_color_override("font_color", colours[team].lightened(0.35))


## `half` counts the periods as the simulation does: 3 and 4 are extra time,
## 5 is the shoot-out, of which `penalties` holds the score.
func show_match(score: Array[int], minutes: float, half: int,
		penalties: Array[int] = []) -> void:
	_score.text = "%d : %d" % [score[0], score[1]]
	if half >= 5 and penalties.size() == 2:
		_clock.text = "penalties  %d : %d" % [penalties[0], penalties[1]]
	elif half >= 3:
		_clock.text = "%d'  ·  extra time" % floori(minutes)
	else:
		_clock.text = "%d'  ·  %s half" % [floori(minutes), "1st" if half == 1 else "2nd"]


## Shows one small red card next to the team's name for each player sent off.
func show_red_cards(team: int, count: int) -> void:
	var row := _red_cards[team]
	while row.get_child_count() > count:
		var last := row.get_child(row.get_child_count() - 1)
		row.remove_child(last)
		last.queue_free()
	while row.get_child_count() < count:
		var card := ColorRect.new()
		card.color = Color(0.9, 0.1, 0.1)
		card.custom_minimum_size = Vector2(9.0, 13.0)
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(card)


## Shows a big message for `seconds`, or until the next one if `seconds` is 0.
func show_message(title: String, detail := "", seconds := 2.0) -> void:
	_title.text = title
	_detail.text = detail
	_message_seconds = seconds
	_message_stays = seconds <= 0.0


func clear_message() -> void:
	show_message("", "", 0.01)


func show_hint(text: String) -> void:
	_hint.text = text


## `charge` is the power of the kick being charged, or negative if none is.
func show_player(slot: int, shown: bool, stamina := 1.0, charge := -1.0) -> void:
	_panels[slot].visible = shown
	_stamina[slot].value = stamina
	_power[slot].value = maxf(charge, 0.0)
	_power[slot].modulate.a = 1.0 if charge >= 0.0 else 0.35


func toggle_help() -> void:
	_help.visible = not _help.visible
	_help_seconds = 0.0


func _build_scoreboard(root: Control) -> void:
	var panel := _panel(root, Vector2(0.5, 0.0))
	panel.offset_top = 12.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -2)
	panel.add_child(column)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	_team_labels.append(_label("", 24))
	_score = _label("0 : 0", 34)
	_team_labels.append(_label("", 24))
	for team in 2:
		var cards := HBoxContainer.new()
		cards.add_theme_constant_override("separation", 3)
		_red_cards.append(cards)
	row.add_child(_red_cards[0])
	row.add_child(_team_labels[0])
	row.add_child(_score)
	row.add_child(_team_labels[1])
	row.add_child(_red_cards[1])
	_clock = _label("", 16, Color(0.82, 0.84, 0.86))
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_clock)


func _build_messages(root: Control) -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)
	column.anchor_left = 0.5
	column.anchor_right = 0.5
	column.anchor_top = 0.24
	column.anchor_bottom = 0.24
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title = _label("", 72, Color.WHITE, 12)
	_detail = _label("", 28, Color(1.0, 0.95, 0.7), 8)
	_hint = _label("", 22, Color(0.85, 1.0, 0.85), 6)
	for label: Label in [_title, _detail, _hint]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)


func _build_help(root: Control) -> void:
	var panel := _panel(root, Vector2(0.5, 1.0))
	panel.offset_bottom = -12.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var text := _label(HELP_TEXT, 14, Color(0.9, 0.92, 0.94))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(text)
	_help = panel


func _build_player_panel(root: Control, slot: int) -> void:
	var panel := _panel(root, Vector2(float(slot), 1.0))
	panel.offset_bottom = -12.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if slot == 0:
		panel.offset_left = 12.0
	else:
		panel.offset_right = -12.0
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	column.add_child(_label("Player %d" % (slot + 1), 15))
	_stamina.append(_bar(Color(0.35, 0.8, 0.4)))
	_power.append(_bar(Color(1.0, 0.65, 0.15)))
	column.add_child(_captioned("Stamina", _stamina[slot]))
	column.add_child(_captioned("Power", _power[slot]))
	panel.visible = false
	_panels.append(panel)


## A dark box anchored to one point of the screen that grows with its content.
func _panel(root: Control, anchor: Vector2) -> PanelContainer:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.07, 0.72)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	panel.anchor_left = anchor.x
	panel.anchor_right = anchor.x
	panel.anchor_top = anchor.y
	panel.anchor_bottom = anchor.y
	return panel


func _label(text: String, size: int, colour := Color.WHITE, outline := 0) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	if outline > 0:
		label.add_theme_constant_override("outline_size", outline)
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	return label


func _bar(colour: Color) -> ProgressBar:
	var background := StyleBoxFlat.new()
	background.bg_color = Color(1.0, 1.0, 1.0, 0.14)
	background.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = colour
	fill.set_corner_radius_all(4)
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(150.0, 10.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _captioned(caption: String, bar: ProgressBar) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := _label(caption, 13, Color(0.82, 0.84, 0.86))
	label.custom_minimum_size = Vector2(58.0, 0.0)
	row.add_child(label)
	row.add_child(bar)
	return row
