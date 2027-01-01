# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchHud
extends CanvasLayer
## What is written over a match: the score and the time in the upper left
## corner, messages, the stamina and power bars of each person who plays at
## this machine, and the list of controls. It looks as the menus do.

## What the list of controls says below the keys and buttons of the people
## who play.
const HELP_HINT := "Hold pass or shoot longer for more power  ·  " \
		+ "without the ball, shoot is a slide tackle"
## The keys of the match itself; the two gaps are for their names.
const HELP_MATCH_KEYS := "%s lets a second player join or leave  ·  " \
		+ "Escape or Start pauses  ·  %s shows or hides this"
## The same for a match nobody can join on the way.
const HELP_CLOSED_MATCH_KEYS := "Escape or Start pauses  ·  %s shows or hides this"
## The list of controls is this much narrower than the screen, so that it
## fits between the two player panels.
const HELP_MARGIN := 560.0

## Away from the edges of the screen by as much as this.
const EDGE := 20.0
## How much of the match shows through the plates.
const PLATE_DARKNESS := 0.78

var _team_labels: Array[Label] = []
## Per team: a block in the colour of its shirts.
var _team_marks: Array[ColorRect] = []
## Per team: a row with one small red card for each player sent off.
var _red_cards: Array[HBoxContainer] = []
var _score: Label
var _clock: Label
var _title: Label
var _detail: Label
var _hint: Label
var _help: Control
var _help_text: Label
## Per team: the column its people's panels stand in, home on the left.
var _columns: Array[VBoxContainer] = []
## Per person, in the order of `add_person`: his panel and its two bars.
var _panels: Array[Control] = []
var _stamina: Array[ProgressBar] = []
var _power: Array[ProgressBar] = []
var _message_seconds := 0.0
var _message_stays := false
## Seconds until the list of controls hides itself.
var _help_seconds := 20.0
## Per person: the slot of his controls ("p1" to "p4"), his team and the
## colour he is shown in.
var _slots: Array[String] = []
var _teams: Array[int] = []
var _colours: Array[Color] = []
## Per person what his panel is called, or "" for the name of his slot.
var _titles: Array[String] = []
## The slots and the width the list of controls was written for, or "?" if
## it has to be written again.
var _help_written_for := "?"
## The controls the game plays with, which the list of controls describes.
var _controls: ControlScheme
## False for a match in which no second player can join or leave on the way.
var joining := true

var _root: Control


func _ready() -> void:
	var root := Control.new()
	_root = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_scoreboard(root)
	_build_messages(root)
	_build_help(root)
	_build_people(root)


## While the match is paused its menu has the screen to itself.
func _notification(what: int) -> void:
	if _root != null and (what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED):
		_root.visible = what == NOTIFICATION_UNPAUSED


func _process(delta: float) -> void:
	_update_help()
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
		_team_marks[team].color = colours[team]


## `half` counts the periods as the simulation does: 3 and 4 are extra time,
## 5 is the shoot-out, of which `penalties` holds the score.
func show_match(score: Array[int], minutes: float, half: int,
		penalties: Array[int] = []) -> void:
	_score.text = "%d : %d" % [score[0], score[1]]
	if half >= 5 and penalties.size() == 2:
		_clock.text = "Penalties  %d : %d" % [penalties[0], penalties[1]]
	elif half >= 3:
		_clock.text = "%d'  Extra time" % floori(minutes)
	else:
		_clock.text = "%d'  %s half" % [floori(minutes), "1st" if half == 1 else "2nd"]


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
		card.custom_minimum_size = Vector2(10.0, 15.0)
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


## Shows or hides the panel of a person, by the number `add_person` gave
## him. `charge` is the power of the kick being charged, or negative if none
## is.
func show_player(person: int, shown: bool, stamina := 1.0, charge := -1.0) -> void:
	_panels[person].visible = shown
	_stamina[person].value = stamina
	_power[person].value = maxf(charge, 0.0)
	_power[person].modulate.a = 1.0 if charge >= 0.0 else 0.35


func toggle_help() -> void:
	_help.visible = not _help.visible
	_help_seconds = 0.0


## Makes room for a person who plays, or may join in: a panel on the side of
## his team, named after the slot of his controls ("p1" to "p4") and in his
## colour. Returns his number for `show_player`. The list of controls shows
## the keys and buttons of the people whose panel is shown.
func add_person(slot: String, team: int, colour: Color) -> int:
	_slots.append(slot)
	_teams.append(team)
	_colours.append(colour)
	_titles.append("")
	if not _columns.is_empty():
		_build_player_panel(_slots.size() - 1)
	_help_written_for = "?"
	return _slots.size() - 1


## Gives a person another colour and a name of his own, before the panels
## are built. One with a name of his own does not sit at this machine: the
## list of controls leaves him out.
func set_person(person: int, colour: Color, title: String) -> void:
	_colours[person] = colour
	_titles[person] = title
	if title != "":
		_slots[person] = ""


func _build_scoreboard(root: Control) -> void:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 3)
	line.position = Vector2(EDGE, EDGE)
	root.add_child(line)
	var plate := _box(0.0, 0.0)
	line.add_child(plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	plate.add_child(row)
	for team in 2:
		var mark := ColorRect.new()
		mark.custom_minimum_size = Vector2(9.0, 46.0)
		_team_marks.append(mark)
		_team_labels.append(_label("", 26))
		var cards := HBoxContainer.new()
		cards.add_theme_constant_override("separation", 3)
		_red_cards.append(cards)
	_score = _label("0 : 0", 34)
	for part: Control in [_team_marks[0], _team_labels[0], _red_cards[0], _score,
			_red_cards[1], _team_labels[1], _team_marks[1]]:
		row.add_child(part)
	var beside := _box(14.0, 0.0)
	line.add_child(beside)
	_clock = _label("", 20, UiTheme.DUST)
	beside.add_child(_clock)


func _build_messages(root: Control) -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)
	column.anchor_left = 0.5
	column.anchor_right = 0.5
	column.anchor_top = 0.24
	column.anchor_bottom = 0.24
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title = _label("", 84, UiTheme.CHALK, true)
	_detail = _label("", 28, UiTheme.CHALK, true)
	_hint = _label("", 22, UiTheme.DUST, true)
	for label: Label in [_title, _detail, _hint]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)


func _build_help(root: Control) -> void:
	var panel := _panel(root, Vector2(0.5, 1.0))
	panel.offset_bottom = -EDGE
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_help_text = _label("", 15, UiTheme.DUST)
	_help_text.add_theme_font_override("font", UiTheme.body_font())
	_help_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(_help_text)
	_help = panel
	# The singleton is looked up, not named, so that this file can be loaded
	# before the singletons are there, as the tests do. A scene that runs
	# without it describes the controls the game starts with.
	var input_actions := get_node_or_null(^"/root/InputActions")
	_controls = input_actions.scheme if input_actions != null else ControlScheme.new()
	_controls.bindings_changed.connect(_on_controls_changed)
	_controls.devices_changed.connect(_on_controls_changed)


func _on_controls_changed() -> void:
	_help_written_for = "?"


## Writes the list of controls again if other people play than before, if
## their keys, buttons or devices changed, or if the window got another width.
func _update_help() -> void:
	var slots := PackedStringArray()
	for person in _panels.size():
		if _panels[person].visible and _slots[person] != "":
			slots.append(_slots[person])
	var room := maxf(get_viewport().get_visible_rect().size.x - HELP_MARGIN, 400.0)
	var written_for := "%s %d" % [",".join(slots), roundi(room)]
	if written_for == _help_written_for:
		return
	_help_written_for = written_for
	var lines := PackedStringArray()
	for slot in slots:
		lines.append_array(_controls.help_lines(slot))
	if not slots.is_empty():
		lines.append(HELP_HINT)
	if joining:
		lines.append(HELP_MATCH_KEYS % [
				ControlScheme.match_key_text("match_second_player"),
				ControlScheme.match_key_text("match_help")])
	else:
		lines.append(HELP_CLOSED_MATCH_KEYS % ControlScheme.match_key_text("match_help"))
	var fitted := PackedStringArray()
	for line in lines:
		fitted.append_array(_fit(line, room))
	_help_text.text = "\n".join(fitted)
	# Back to nothing, so that the box becomes as small as the new text.
	_help.offset_left = 0.0
	_help.offset_right = 0.0
	_help.offset_top = _help.offset_bottom


## Breaks a line of the list of controls at its dots, so that no part of it
## is wider than `room`.
func _fit(line: String, room: float) -> PackedStringArray:
	var font := _help_text.get_theme_font(&"font")
	var font_size := _help_text.get_theme_font_size(&"font_size")
	var lines := PackedStringArray()
	var fitted := ""
	for part in line.split(ControlScheme.HELP_DOT):
		var longer := part if fitted == "" else fitted + ControlScheme.HELP_DOT + part
		var width := font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		if fitted != "" and width > room:
			lines.append(fitted)
			fitted = part
		else:
			fitted = longer
	lines.append(fitted)
	return lines


## The panels of the people who play, in a column for each team.
func _build_people(root: Control) -> void:
	for team in 2:
		_build_column(root, team)
	for person in _slots.size():
		_build_player_panel(person)


## The column in a lower corner of the screen that holds the panels of the
## people of a team, one above the other: home on the left, away on the right.
func _build_column(root: Control, team: int) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)
	column.anchor_left = float(team)
	column.anchor_right = float(team)
	column.anchor_top = 1.0
	column.anchor_bottom = 1.0
	column.offset_bottom = -EDGE
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if team == 0:
		column.offset_left = EDGE
	else:
		column.offset_right = -EDGE
		column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_columns.append(column)


func _build_player_panel(person: int) -> void:
	var panel := _box()
	_columns[_teams[person]].add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	var title := _label(_titles[person] if _titles[person] != ""
			else ControlScheme.slot_name(_slots[person]), 19, _colours[person])
	_stamina.append(_bar(UiTheme.COURT))
	_power.append(_bar(UiTheme.EMBER))
	if _teams.count(_teams[person]) > 2:
		# Three or four people in a team get a line each, the stamina above
		# the power, so that their panels do not cover the pitch.
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		panel.add_child(line)
		line.add_child(title)
		line.add_child(column)
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(_stamina[person])
		column.add_child(_power[person])
	else:
		panel.add_child(column)
		column.add_child(title)
		column.add_child(_captioned("Stamina", _stamina[person]))
		column.add_child(_captioned("Power", _power[person]))
	panel.visible = false
	_panels.append(panel)


## A dark box anchored to one point of the screen that grows with its content.
func _panel(root: Control, anchor: Vector2) -> PanelContainer:
	var panel := _box()
	root.add_child(panel)
	panel.anchor_left = anchor.x
	panel.anchor_right = anchor.x
	panel.anchor_top = anchor.y
	panel.anchor_bottom = anchor.y
	return panel


## A dark box that grows with its content, with so much room around it.
func _box(across := 14.0, down := 7.0) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",
			UiTheme.padded(UiTheme.plate(Color(UiTheme.TAR, PLATE_DARKNESS)), across, down))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


## Words; those that stand on the match without a plate get a soft shadow.
func _label(text: String, size: int, colour := UiTheme.CHALK, bare := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", UiTheme.heading_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	if bare:
		label.add_theme_color_override("font_shadow_color", Color(UiTheme.TAR, 0.7))
		label.add_theme_constant_override("shadow_outline_size", ceili(size * 0.2))
		label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _bar(colour: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(150.0, 7.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", UiTheme.plate(Color(UiTheme.CHALK, 0.16), 2))
	bar.add_theme_stylebox_override("fill", UiTheme.plate(colour, 2))
	return bar


func _captioned(caption: String, bar: ProgressBar) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := _label(caption, 15, UiTheme.DUST)
	label.custom_minimum_size = Vector2(58.0, 0.0)
	row.add_child(label)
	row.add_child(bar)
	return row
