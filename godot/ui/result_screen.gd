# SPDX-License-Identifier: GPL-2.0-or-later
class_name ResultScreen
extends UiScreen
## What is left of a match: the score, who scored and when, the figures of
## both teams, and how it was decided if ninety minutes were not enough.
##
## It reads the result field by field and takes nothing for granted, so a
## result with less in it does no harm.

## The result to show. Set it before the screen is built, or leave it to the
## screen to ask the game for the last one.
var result: MatchResult
## The match it came from, to know the kits and to play it again; or null.
var setup: MatchSetup

## No more scorers than this are listed for a team; the rest are counted.
const SCORER_LINES := 3

var play_again: Button
var leave: Button
var _figure: Label
var _rows: Array[StatRow] = []
## Whoever still hammers a button from the match does not leave the result.
var _guard := PressGuard.new()
## The lines of text the screen shows about the result, for those who want to
## know what it says without reading the controls.
var score_text := ""
var decided_text := ""


func _init() -> void:
	super()
	heading = "Full time"


func _process(delta: float) -> void:
	_guard.step(delta, Input.is_action_pressed(&"ui_accept")
			or Input.is_action_pressed(&"ui_cancel"))


## Takes the presses that do not count yet before a button gets them.
func _input(event: InputEvent) -> void:
	if comes_too_soon(event):
		get_viewport().set_input_as_handled()


## True for a press that may still be meant for the match, to be asked once
## for each. A click of the mouse never is.
func comes_too_soon(event: InputEvent) -> bool:
	return (event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel")) \
			and _guard.refuses()


func build() -> void:
	var game := Ui.game()
	if result == null:
		result = game.result if game != null and game.result != null else MatchResult.new()
	if game == null or game.result == result:
		# It comes from the pitch. A quick result comes from the menus, where
		# nobody hammers.
		_guard.start()
	if setup == null:
		setup = Ui.last_setup
	var names := _pair(&"team_names", "")
	var ids := _pair(&"team_ids", "")
	if setup != null and (setup.teams.size() < 2 or setup.teams[0].id != ids[0]
			or setup.teams[1].id != ids[1]):
		setup = null
	var shirts: Array[Color] = [UiTheme.CHALK, UiTheme.DUST]
	if setup != null:
		var kits := setup.kits()
		for team in 2:
			shirts[team] = _readable(kits[team]["shirt"])
	var score := _pair(&"score", 0)
	score_text = "%d : %d" % [int(score[0]), int(score[1])]
	decided_text = _decided(names, score)

	var above := Ui.spring()
	above.size_flags_stretch_ratio = 0.4
	body.add_child(above)
	# The names on the height of the score, the scorers in a line below.
	var board := GridContainer.new()
	board.columns = 3
	board.add_theme_constant_override(&"h_separation", 24)
	board.add_theme_constant_override(&"v_separation", -22)
	body.add_child(board)
	var sides: Array[Control] = []
	var scorers: Array[Control] = []
	for team in 2:
		var side := Ui.column(4)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var align := HORIZONTAL_ALIGNMENT_RIGHT if team == 0 else HORIZONTAL_ALIGNMENT_LEFT
		var stripe := ColorRect.new()
		stripe.color = shirts[team]
		stripe.custom_minimum_size = Vector2(72.0, 8.0)
		stripe.size_flags_horizontal = Control.SIZE_SHRINK_END if team == 0 \
				else Control.SIZE_SHRINK_BEGIN
		side.add_child(stripe)
		side.add_child(FitLabel.new(str(names[team]) if str(names[team]) != ""
				else ("Home" if team == 0 else "Away"), UiTheme.SIZE_HEADING + 4, align))
		sides.append(side)
		var list := Ui.label(_scorers(team), UiTheme.SMALL)
		list.horizontal_alignment = align
		list.clip_text = true
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		scorers.append(list)
	_figure = Ui.label(score_text, UiTheme.SCORE)
	_figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_figure.custom_minimum_size.x = 260.0
	for cell: Control in [sides[0], _figure, sides[1], scorers[0], Control.new(), scorers[1]]:
		board.add_child(cell)
	if decided_text != "":
		var decided := Ui.label(decided_text, UiTheme.STRONG)
		decided.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(decided)

	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slab.custom_minimum_size.x = 820.0
	body.add_child(slab)
	var table := Ui.column(2)
	slab.add_child(table)
	for line: Array in [["Shots", &"shots"], ["Passes", &"passes"], ["Fouls", &"fouls"],
			["Yellow cards", &"yellow_cards"], ["Red cards", &"red_cards"]]:
		var values := _pair(line[1], 0)
		_rows.append(StatRow.new(line[0], float(values[0]), float(values[1]),
				shirts[0], shirts[1]))
	var possession := _pair(&"possession", 0.5)
	_rows.append(StatRow.new("Possession", float(possession[0]), float(possession[1]),
			shirts[0], shirts[1], true))
	for row in _rows:
		table.add_child(row)
	var below := Ui.spring()
	below.size_flags_stretch_ratio = 0.6
	body.add_child(below)

	leave = add_footer_button("Back to menu", back)
	play_again = add_footer_button("Play again", again, UiTheme.PRIMARY, true)
	Ui.set_enabled(play_again, setup != null)
	var buttons: Array[Control] = [leave, play_again]
	Ui.link_row(buttons, true)
	leave.focus_next = leave.get_path_to(play_again)
	play_again.focus_next = play_again.get_path_to(leave)
	leave.focus_previous = leave.get_path_to(play_again)
	play_again.focus_previous = play_again.get_path_to(leave)
	Ui.close_sides(buttons)


## Where room is short, the score is set smaller and the figures closer.
func fit() -> void:
	_figure.add_theme_font_size_override(&"font_size",
			UiTheme.SIZE_SCORE if is_roomy() else UiTheme.SIZE_SCORE - 24)
	for row in _rows:
		row.custom_minimum_size.y = 34.0 if is_roomy() else 26.0
	body.add_theme_constant_override(&"separation", 10 if is_roomy() else 4)


func first_focus() -> Control:
	return play_again if play_again.focus_mode == Control.FOCUS_ALL else leave


func back() -> void:
	Ui.play(&"back")
	Ui.go(Ui.START)


## Plays the same match once more.
func again() -> void:
	if setup != null:
		Ui.play_match(setup)


## A field of the result that holds one value per team, as two values. What
## is missing, or not a number where one is asked for, is `fallback`.
func _pair(field: StringName, fallback: Variant) -> Array:
	var two := [fallback, fallback]
	var values: Variant = result.get(field) if result != null else null
	if values is Array:
		for team in mini(2, (values as Array).size()):
			var value: Variant = values[team]
			if typeof(value) == typeof(fallback) or (value is int and fallback is float) \
					or (value is float and fallback is int):
				two[team] = value
	return two


## Who scored for a team: each scorer once, with the minutes of his goals.
func _scorers(team: int) -> String:
	var goals: Variant = result.get(&"goals") if result != null else null
	if not goals is Array:
		return ""
	var order: Array[String] = []
	var minutes := {}
	for goal: Variant in goals:
		if not goal is Dictionary or int(goal.get("team", -1)) != team:
			continue
		var scorer := str(goal.get("scorer", ""))
		if scorer == "":
			scorer = "Goal"
		if bool(goal.get("own_goal", false)):
			scorer += " (own goal)"
		if not minutes.has(scorer):
			minutes[scorer] = []
			order.append(scorer)
		minutes[scorer].append("%d'" % int(goal.get("minute", 0)))
	var lines: Array[String] = []
	for scorer in order:
		lines.append("%s  %s" % [scorer, ", ".join(PackedStringArray(minutes[scorer]))])
	if lines.size() > SCORER_LINES:
		var others := lines.size() - SCORER_LINES + 1
		lines.resize(SCORER_LINES - 1)
		lines.append("and %d more" % others)
	return "\n".join(lines)


## How the match was decided, in a line, or "" if the score says it all.
func _decided(names: Array, score: Array) -> String:
	var named: bool = str(names[0]) != "" and str(names[1]) != ""
	if result != null and result.forfeited_by >= 0:
		return "%s forfeit the match: too many red cards" % names[result.forfeited_by] if named \
				else "Forfeited: too many red cards"
	if result != null and result.has_shootout() and result.shootout[0] != result.shootout[1]:
		var better := 0 if result.shootout[0] > result.shootout[1] else 1
		var penalties := "%d : %d on penalties" % [result.shootout[better],
				result.shootout[1 - better]]
		return "%s win %s" % [names[better], penalties] if named else "Decided %s" % penalties
	var extra := (result != null and result.extra_time) or _latest_goal() > 90.0
	if int(score[0]) == int(score[1]):
		return "A draw after extra time" if extra else "A draw"
	if not named:
		return "After extra time" if extra else ""
	var winner: String = str(names[0 if int(score[0]) > int(score[1]) else 1])
	return "%s win after extra time" % winner if extra else "%s win" % winner


func _latest_goal() -> float:
	var latest := 0.0
	var goals: Variant = result.get(&"goals") if result != null else null
	if goals is Array:
		for goal: Variant in goals:
			if goal is Dictionary:
				latest = maxf(latest, float(goal.get("minute", 0)))
	return latest


## A shirt colour light enough to be seen on the dark ground.
func _readable(colour: Color) -> Color:
	return colour.lightened(0.4) if colour.get_luminance() < 0.3 else colour
