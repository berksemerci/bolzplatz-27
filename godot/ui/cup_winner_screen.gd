# SPDX-License-Identifier: GPL-2.0-or-later
class_name CupWinnerScreen
extends UiScreen
## Who has won a cup, and how: the winners in the live scene on their own
## ground, the ties they won on the way, and a word about the person's own team.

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

var _name: FitLabel


func _init() -> void:
	super()
	heading = "Cup winners"
	shade = UiBackdrop.Shade.FRONT


func build() -> void:
	leave = add_footer_button("Back to the tree", back)
	new_cup = add_footer_button("New cup", start_again, UiTheme.PRIMARY, true)
	Ui.close_sides(link_footer())
	var cup := session.cup if session != null else null
	var winner := cup.team(cup.winner_id()) if cup != null else null
	if winner == null:
		body.add_child(Ui.paragraph("The cup is not over yet.", UiTheme.DIM))
		return
	_write_texts(cup, winner)

	var live := Control.new()
	live.size_flags_vertical = Control.SIZE_EXPAND_FILL
	live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(live)
	live.add_child(LineUpNames.new())
	var texts := Ui.column(2)
	texts.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	texts.anchor_right = 0.5
	texts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	live.add_child(texts)
	texts.add_child(Ui.label("Winners of the %s" % cup.name, UiTheme.STRONG))
	_name = FitLabel.new(winner_text, 62)
	texts.add_child(_name)
	if own_text != "":
		texts.add_child(Ui.paragraph(own_text))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 20)
	grid.add_theme_constant_override(&"v_separation", 2)
	grid.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	grid.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grid.grow_vertical = Control.GROW_DIRECTION_BEGIN
	live.add_child(grid)
	for path_line in path_lines:
		grid.add_child(Ui.label(path_line[0], UiTheme.SMALL))
		grid.add_child(Ui.label(path_line[1], UiTheme.SMALL))


## The winners at home.
func scene_behind() -> StageShot:
	var winner := session.cup.team(session.cup.winner_id()) if session != null else null
	return StageShot.line_up(winner, Ui.grounds().home_of(winner)) if winner != null else null


func first_focus() -> Control:
	return new_cup


## Where room is short, the name is smaller.
func fit() -> void:
	if _name != null:
		_name.font_size = 62 if is_roomy() else 44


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
