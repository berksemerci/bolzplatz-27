# SPDX-License-Identifier: GPL-2.0-or-later
class_name CupWinnerScreen
extends UiScreen
## Who has won a cup, and how: the winners in their kit, the ties they won on
## the way, and a word about the person's own team.

## The cup that is over. Set it before the screen is built.
var session: CupSession
var leave: Button
var new_cup: Button
## What the screen says, for those who want to know without reading the
## controls: the name of the winners, their ties round by round, each with
## the name of the round and what happened, and the line about the person's
## team.
var winner_text := ""
var path_lines: Array[PackedStringArray] = []
var own_text := ""

var _kit: KitView


func _init() -> void:
	super()
	heading = "Cup winners"


func build() -> void:
	leave = add_footer_button("Back to the tree", back)
	new_cup = add_footer_button("New cup", start_again, UiTheme.PRIMARY, true)
	var buttons: Array[Control] = [leave, new_cup]
	Ui.link_row(buttons, true)
	leave.focus_next = leave.get_path_to(new_cup)
	leave.focus_previous = leave.get_path_to(new_cup)
	new_cup.focus_next = new_cup.get_path_to(leave)
	new_cup.focus_previous = new_cup.get_path_to(leave)
	Ui.close_sides(buttons)
	var cup := session.cup if session != null else null
	var winner := cup.team(cup.winner_id()) if cup != null else null
	if winner == null:
		body.add_child(Ui.paragraph("The cup is not over yet.", UiTheme.DIM))
		return
	_write_texts(cup, winner)

	var above := Ui.spring()
	above.size_flags_stretch_ratio = 0.4
	body.add_child(above)
	var across := Ui.row(28)
	across.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(across)
	_kit = KitView.new(80.0)
	_kit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kit.show_kit({"shirt": winner.shirt, "shorts": winner.shorts, "socks": winner.socks})
	across.add_child(_kit)
	var texts := Ui.column(6)
	texts.custom_minimum_size.x = 620.0
	across.add_child(texts)
	texts.add_child(Ui.label(Ui.caps("Winners of the %s" % cup.name), UiTheme.CAPTION))
	texts.add_child(FitLabel.new(winner_text, UiTheme.SIZE_TITLE))
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	texts.add_child(slab)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 20)
	grid.add_theme_constant_override(&"v_separation", 4)
	slab.add_child(grid)
	for path_line in path_lines:
		grid.add_child(Ui.label(Ui.caps(path_line[0]), UiTheme.CAPTION))
		var what := Ui.label(path_line[1])
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.clip_text = true
		grid.add_child(what)
	if own_text != "":
		texts.add_child(Ui.paragraph(own_text, UiTheme.DIM))
	var below := Ui.spring()
	below.size_flags_stretch_ratio = 0.6
	body.add_child(below)


func first_focus() -> Control:
	return new_cup


## Where room is short, the kit is smaller.
func fit() -> void:
	if _kit != null:
		_kit.custom_minimum_size = Vector2(80.0, 160.0) if is_roomy() else Vector2(60.0, 120.0)


## Leaves the cup for the screen that sets up a new one.
func start_again() -> void:
	if CupSession.current == session:
		CupSession.current = null
	Ui.go(Ui.CUP)


func _write_texts(cup: Cup, winner: TeamData) -> void:
	winner_text = winner.name
	for fixture in cup.fixtures_of(winner.id):
		if not fixture.is_played():
			continue
		var result := fixture.result
		var side := 0 if fixture.home == winner.id else 1
		var what := "beat %s %d:%d" % [cup.team_name(fixture.opponent_of(winner.id)),
				result.score[side], result.score[1 - side]]
		if result.has_shootout():
			what += ", %d:%d on penalties" % [result.shootout[side], result.shootout[1 - side]]
		elif result.extra_time:
			what += " after extra time"
		path_lines.append(PackedStringArray([cup.round_name(cup.round_of(fixture)), what]))
	var own := session.own_id
	if own == "":
		return
	if own == winner.id:
		own_text = "That is your team. Well played."
	else:
		own_text = "Your team, %s, went out in the %s." % [cup.team_name(own),
				cup.reached(own).to_lower()]
