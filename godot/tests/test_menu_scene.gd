# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## What is to be seen behind the menus, the colour they take from a team, and
## the line that says what the keys do.


func test_a_team_stands_in_line_with_its_keeper_at_the_end() -> void:
	for team in TeamDatabase.built_in_teams():
		var shot := StageShot.line_up(team, GroundData.new())
		check(shot.act == StageShot.Act.LINE_UP and shot.people.size() == MatchSim.TEAM_SIZE,
				"%s are six" % team.name)
		var seen := {}
		for one in shot.people:
			seen[(one[1] as PlayerData).name] = true
			check(team.line_up().has(one[1]), "%s: %s plays" % [team.name,
					(one[1] as PlayerData).name])
		check(seen.size() == MatchSim.TEAM_SIZE, "%s: nobody is there twice" % team.name)
		check(shot.people[-1][2] and not shot.people[0][2]
				and shot.people[-1][1] == team.line_up()[0], "%s: the keeper is last" % team.name)
		check(MenuStage.LINE.size() == shot.people.size(), "and there is a place for each")


func test_the_line_is_that_of_the_formation() -> void:
	for team in TeamDatabase.built_in_teams():
		for kind: Formation.Kind in Formation.Kind.values():
			var playing := team.in_formation(kind)
			var shot := StageShot.line_up(playing, GroundData.new())
			check(shot.people.all(func(one: Array) -> bool: return playing.line_up().has(one[1])),
					"%s: who plays in %s stands there" % [team.name, Formation.NAMES[kind]])
			check(kind == team.formation or playing.line_up() == team.line_up()
					or not shot.has_cast_of(StageShot.line_up(team, GroundData.new())),
					"%s: and another fifth man is another cast" % team.name)


func test_two_teams_do_not_look_alike() -> void:
	var teams := TeamDatabase.built_in_teams()
	for i in teams.size():
		var other := teams[(i + 1) % teams.size()]
		var setup := MatchSetup.new(teams[i], other)
		for shot: StageShot in [StageShot.duel(setup, GroundData.new()),
				StageShot.run(teams[i], other, GroundData.new())]:
			check(shot.people.size() == 2 and shot.people[0][0] != shot.people[1][0],
					"%s and %s wear different kits" % [teams[i].name, other.name])
			check(not shot.people[0][2] and not shot.people[1][2], "and neither is a keeper")


func test_a_shot_knows_what_it_has_in_common_with_another() -> void:
	var teams := TeamDatabase.built_in_teams()
	var here := GroundData.new()
	var there := GroundData.new()
	there.surface = GroundData.PitchSurface.ASH
	var shot := StageShot.line_up(teams[0], here)
	check(shot.is_at(StageShot.line_up(teams[1], here)), "two teams at one ground")
	check(not shot.is_at(StageShot.line_up(teams[0], there)), "another ground is another place")
	check(not shot.is_at(StageShot.line_up(teams[0], here, GroundData.Daytime.NIGHT)),
			"and so is the same one at night")
	check(shot.has_cast_of(StageShot.line_up(teams[0], there)), "the same team is the same cast")
	check(not shot.has_cast_of(StageShot.line_up(teams[1], there)), "another one is not")
	check(not shot.has_cast_of(StageShot.new(StageShot.Act.EMPTY, here))
			and not shot.has_cast_of(null), "and neither is nobody")


func test_the_screens_say_what_is_behind_them() -> void:
	QuickMatchScreen.remembered = {}
	var quick := QuickMatchScreen.new()
	quick.database = TeamDatabase.new()
	quick.grounds = GroundDatabase.new()
	quick.ensure_built()
	var shot := quick.scene_behind()
	var setup := quick.make_setup()
	check(shot.act == StageShot.Act.DUEL and shot.ground == setup.place(quick.grounds),
			"the quick match shows the two captains where they will meet")
	check(setup.teams[0].line_up().has(shot.people[0][1])
			and setup.teams[1].line_up().has(shot.people[1][1]), "the home team's on the left")
	quick.free()
	var career := Career.create(TeamDatabase.built_in_teams(), "canalside-otters", 3)
	var session := CareerSession.new(career)
	var hub := SeasonHubScreen.new()
	hub.session = session
	hub.ensure_built()
	shot = hub.scene_behind()
	check(shot.act == StageShot.Act.LINE_UP
			and shot.ground.surface == GroundData.PitchSurface.EARTH,
			"a career shows its six on the lot it begins on")
	check(shot.people.any(func(one: Array) -> bool:
			return (one[1] as PlayerData).name == career.squad()[0].data.name),
			"and they are those of the career")
	hub.free()


func test_a_team_gives_the_menus_a_colour_that_can_be_read() -> void:
	for team in TeamDatabase.built_in_teams():
		var accent := UiTheme.accent_of(team.shirt, team.shorts)
		check(_contrast(accent, UiTheme.ASPHALT) >= 4.5, "%s: the accent against the ground (%.1f)"
				% [team.name, _contrast(accent, UiTheme.ASPHALT)])
		check(_contrast(UiTheme.TAR, accent) >= 4.5, "%s: what is written on it (%.1f)"
				% [team.name, _contrast(UiTheme.TAR, accent)])
	check(UiTheme.accent_of(Color.WHITE, Color.BLACK) == UiTheme.EMBER,
			"a team in black and white leaves the menus their own")


func test_the_line_of_keys_shows_what_is_in_use() -> void:
	var keys := HintLine.parts_of(UiScreen.HINT, false)
	check(keys.size() == 2 and keys[0] == PackedStringArray(["Enter", "choose"])
			and keys[1] == PackedStringArray(["Esc", "back"]), "the keyboard: %s" % [keys])
	var pad := HintLine.parts_of(UiScreen.HINT, true)
	check(pad[0][0] == "A" and pad[1][0] == "B", "a gamepad: %s" % [pad])
	var mixed := "A: write   ·   Escape or B: back"
	check(HintLine.parts_of(mixed, false).size() == 1
			and HintLine.parts_of(mixed, true).size() == 2,
			"what only a gamepad can do is not said at the keyboard")
	check(HintLine.parts_of("A: letter   ·   X: delete", false).size() == 2,
			"unless there is nothing else to say")
	check(HintLine.parts_of("Who changes places with Ben?", false).is_empty(),
			"a sentence without keys stays one")


func test_every_hint_is_understood() -> void:
	var hints := PackedStringArray([UiScreen.HINT, SeasonHubScreen.HINT_WIDE,
			SeasonHubScreen.HINT_NARROW, CupHubScreen.HINT_WIDE, CareerSquadSheet.SHEET_HINT,
			CareerSquadSheet.SHORT_HINT, CareerGroundSheet.SHEET_HINT, TeamsScreen.OPEN_HINT,
			TeamEditorScreen.LOOK_HINT, ControlsScreen.SCROLL_HINT])
	for script: String in ["credits_screen", "career_end_screen", "career_player_screen",
			"cup_start_screen", "ground_editor", "keyboard_screen", "matchday_result_screen",
			"pause_menu", "player_screen", "quick_match_screen", "settings_screen",
			"sides_screen", "swap_screen", "tie_screen"]:
		var source := FileAccess.get_file_as_string("res://ui/%s.gd" % script)
		var at := source.find("	hint.text = \"")
		check(at >= 0, "%s says what the keys do" % script)
		hints.append(source.substr(at + 14).get_slice("\"", 0))
	for hint in hints:
		for on_pad: bool in [false, true]:
			check(not HintLine.parts_of(hint, on_pad).is_empty(),
					"\"%s\" is made of keys the line knows" % hint)


static func _contrast(one: Color, other: Color) -> float:
	var light := maxf(UiTheme.luminance(one), UiTheme.luminance(other))
	var dark := minf(UiTheme.luminance(one), UiTheme.luminance(other))
	return (light + 0.05) / (dark + 0.05)
