# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamCard
extends PanelContainer
## A team before a match: its name, what it will wear, how good it is and the
## five who start.

const ROLE_NAMES: Array[String] = ["GK", "DF", "DF", "FW", "FW"]

var tag: Label
var title: FitLabel
var home: Label
var kit := KitView.new(50.0)
var keeper_kit := KitView.new(33.0)
var rating: Label
var bar := RatingBar.new(96.0, 14.0)
## For each of the five: his number, his name, his position and his rating.
var lines: Array[Array] = []


func _init() -> void:
	theme_type_variation = UiTheme.CARD
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := Ui.column(4)
	add_child(column)
	tag = Ui.label("", UiTheme.CAPTION)
	column.add_child(tag)
	title = FitLabel.new("", 24)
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
	figures.add_child(Ui.label(Ui.caps("Overall"), UiTheme.CAPTION))
	rating = Ui.label("", UiTheme.TITLE)
	figures.add_child(rating)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	figures.add_child(bar)
	column.add_child(HSeparator.new())
	for i in MatchSim.TEAM_SIZE:
		var line := Ui.row(8)
		column.add_child(line)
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
	tag.text = Ui.caps(label)
	title.text = team.name
	home.text = Ui.grounds().home_of(team).name
	kit.show_kit(colours)
	keeper_kit.show_kit(colours, true)
	rating.text = str(roundi(team.rating() * 100.0))
	bar.rating = team.rating()
	var five := team.line_up()
	for i in lines.size():
		var player: PlayerData = five[i] if i < five.size() else null
		lines[i][0].text = str(player.number) if player != null else ""
		lines[i][1].text = player.name if player != null else ""
		lines[i][2].text = ROLE_NAMES[clampi(player.role, 0, 4)] if player != null else ""
		lines[i][3].text = str(roundi(player.rating() * 100.0)) if player != null else ""
