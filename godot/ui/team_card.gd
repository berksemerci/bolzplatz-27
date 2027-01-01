# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamCard
extends PanelContainer
## A team before a match: its name, what it will wear, how good it is and the
## six who start. A slim one stands below the captain in the live scene, who
## wears the kit: it leaves out the kit and the six, and has the formation for
## the match to choose instead.

var tag: Label
var title: FitLabel
var home: Label
var kit := KitView.new(50.0)
var keeper_kit := KitView.new(33.0)
var rating: Label
var bar := RatingBar.new(96.0, 14.0)
## The formation, on a slim card.
var formation := UiChooser.new([], 0, 226.0)
## The six who start and the line above them. Where room is short, a screen can
## do without them and hide this.
var squad := Ui.column(-2)
## For each of the six: his number, his name, his position and his rating.
var lines: Array[Array] = []

var _before_rating := ""


func _init(slim := false) -> void:
	theme_type_variation = UiTheme.SIGN if slim else UiTheme.CARD
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := Ui.column(4)
	add_child(column)
	tag = Ui.label("", UiTheme.CAPTION)
	column.add_child(tag)
	title = FitLabel.new("", 34 if slim else 24, HORIZONTAL_ALIGNMENT_CENTER if slim
			else HORIZONTAL_ALIGNMENT_LEFT)
	column.add_child(title)
	home = Ui.label("", UiTheme.SMALL)
	column.add_child(home)
	var looks := Ui.row(8)
	column.add_child(looks)
	looks.add_child(kit)
	keeper_kit.size_flags_vertical = Control.SIZE_SHRINK_END
	looks.add_child(keeper_kit)
	var figures := Ui.column(2)
	figures.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	figures.alignment = BoxContainer.ALIGNMENT_END
	looks.add_child(figures)
	rating = Ui.label("", UiTheme.STRONG if slim else UiTheme.TITLE)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if slim:
		# One line for both: what stands above it is close to the captain's feet.
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_before_rating = "Overall "
		var line := Ui.row(12)
		figures.add_child(line)
		line.add_child(rating)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
	else:
		figures.add_child(Ui.label("Overall", UiTheme.CAPTION))
		figures.add_child(rating)
		figures.add_child(bar)
	home.visible = not slim
	kit.visible = not slim
	keeper_kit.visible = not slim
	formation.labels = Array(Formation.NAMES).map(
			func(called: String) -> String: return "Formation %s" % called)
	formation.visible = slim
	formation.custom_minimum_size.y = 32.0
	formation.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(formation)
	squad.visible = not slim
	column.add_child(squad)
	squad.add_child(HSeparator.new())
	for i in MatchSim.TEAM_SIZE:
		var line := Ui.row(8)
		squad.add_child(line)
		var number := Ui.label("", UiTheme.SMALL)
		number.custom_minimum_size.x = 22.0
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var player := Ui.label("")
		player.add_theme_font_size_override(&"font_size", UiTheme.SIZE_SMALL + 1)
		player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		player.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var role := Ui.label("", UiTheme.SMALL)
		var figure := Ui.label("", UiTheme.CAPTION)
		figure.custom_minimum_size.x = 24.0
		figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for part: Label in [number, player, role, figure]:
			line.add_child(part)
		lines.append([number, player, role, figure])


## Shows a team in the kit it will wear (see MatchSetup.kits). `label` says
## which side it is and who plays it.
func show_team(team: TeamData, colours: Dictionary, label: String) -> void:
	tag.text = label
	title.text = team.name
	home.text = Ui.grounds().home_of(team).name
	kit.show_kit(colours)
	keeper_kit.show_kit(colours, true)
	rating.text = _before_rating + str(roundi(team.rating() * 100.0))
	bar.rating = team.rating()
	formation.index = team.formation
	var six := team.line_up()
	for i in lines.size():
		var player: PlayerData = six[i] if i < six.size() else null
		lines[i][0].text = str(player.number) if player != null else ""
		lines[i][1].text = player.name if player != null else ""
		lines[i][2].text = TeamDraft.KIND_SHORT[TeamDraft.kind_of(team.role_at(i))] \
				if player != null else ""
		lines[i][3].text = str(roundi(player.rating() * 100.0)) if player != null else ""
