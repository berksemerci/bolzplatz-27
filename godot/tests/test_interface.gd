# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The interface, as far as it can be tested without a window: the settings
## file, that every screen can be built and walked through with the keyboard,
## what the screens make of what they are given, and the theme.

const SETTINGS_PATH := "user://test_interface_settings.cfg"
const GROUNDS_FOLDER := "user://test_interface_grounds"


func _settings() -> GameSettings:
	var settings := GameSettings.new()
	settings.path = SETTINGS_PATH
	_remove_settings_file()
	return settings


func _remove_settings_file() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))


func _empty_grounds_folder() -> void:
	var folder := DirAccess.open(GROUNDS_FOLDER)
	if folder == null:
		return
	for file in folder.get_files():
		folder.remove(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GROUNDS_FOLDER))


## The grounds of the game, in a database that keeps what is saved in a
## folder of the tests. The folder is empty to begin with.
func _grounds() -> GroundDatabase:
	_empty_grounds_folder()
	var grounds := GroundDatabase.new()
	grounds.user_folder = GROUNDS_FOLDER
	return grounds


## An editor that works on `ground`, or on a new one, and saves to `grounds`.
func _editor(grounds: GroundDatabase, ground: GroundData = null, saved := true) -> GroundEditor:
	var editor := GroundEditor.new()
	editor.grounds = grounds
	editor.rng.seed = 3
	if ground != null:
		editor.edit(ground, saved)
	editor.ensure_built()
	return editor


func _name_ground(editor: GroundEditor, text: String) -> void:
	editor.name_edit.text = text
	editor.name_edit.text_changed.emit(text)


## Picks a value the way somebody does it by hand.
func _choose(chooser: UiChooser, index: int) -> void:
	chooser.index = index
	chooser.changed.emit(index)


func _names(team: TeamData) -> PackedStringArray:
	var names := PackedStringArray()
	for player in team.line_up():
		names.append(player.name)
	return names


## Every screen there is, built but not shown.
func _screens() -> Array[UiScreen]:
	QuickMatchScreen.remembered = {}
	var settings := SettingsScreen.new()
	settings.settings = GameSettings.new()
	var pause := PauseMenu.new()
	var watched := PauseMenu.new()
	watched.restart_allowed = false
	var quick := QuickMatchScreen.new()
	quick.grounds = _grounds()
	var list := GroundsScreen.new()
	list.grounds = quick.grounds
	list.teams = TeamDatabase.new()
	var editor := GroundEditor.new()
	editor.grounds = quick.grounds
	var screens: Array[UiScreen] = [MainMenu.new(), quick, ResultScreen.new(),
			settings, CreditsScreen.new(), ControlsScreen.new(), pause, watched, list, editor]
	for screen in screens:
		screen.ensure_built()
	return screens


func _free(screens: Array[UiScreen]) -> void:
	for screen in screens:
		screen.free()


func _name(screen: UiScreen) -> String:
	return (screen.get_script() as GDScript).get_global_name()


## The names of the controls that can take the focus but cannot be got to
## from where the focus starts.
func _stranded(screen: UiScreen) -> Array[String]:
	var reached := Ui.reachable(screen.first_focus())
	var stranded: Array[String] = []
	for control in Ui.focusable(screen):
		if not reached.has(control):
			var text: String = control.get("text") if control is Button else ""
			stranded.append("%s %s" % [control.get_class(), text])
	return stranded


func _every_node(root: Node, found: Array[Node]) -> void:
	found.append(root)
	for child in root.get_children(true):
		_every_node(child, found)


## How well two colours can be told apart, from 1 to 21, as the guidelines
## for readable text count it.
func _contrast(a: Color, b: Color) -> float:
	var light := maxf(_luminance(a), _luminance(b))
	var dark := minf(_luminance(a), _luminance(b))
	return (light + 0.05) / (dark + 0.05)


func _luminance(colour: Color) -> float:
	var linear := colour.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func test_settings_start_at_their_defaults() -> void:
	var settings := _settings()
	settings.load_file()
	check(settings.value("display", "fullscreen") == false, "the game starts in a window")
	check(settings.value("display", "vsync") == true, "v-sync is on")
	check(settings.value("display", "max_fps") == 0, "the frame rate is not limited")
	check(is_equal_approx(settings.value("display", "ui_scale"), 1.0),
			"the interface has its normal size")
	check(settings.value("display", "no such thing") == null, "an unknown setting has no value")
	check(not FileAccess.file_exists(SETTINGS_PATH), "reading the settings writes no file")


func test_settings_come_back_from_their_file() -> void:
	var settings := _settings()
	settings.declare("sound", "music", 0.8, 0.0, 1.0)
	settings.set_value("display", "fullscreen", true)
	settings.set_value("display", "max_fps", 120)
	settings.set_value("display", "ui_scale", 1.25)
	settings.set_value("sound", "music", 0.35)
	check(settings.save_file() == OK, "the settings can be saved")
	var again := GameSettings.new()
	again.path = SETTINGS_PATH
	again.declare("sound", "music", 0.8, 0.0, 1.0)
	again.load_file()
	check(again.value("display", "fullscreen") == true, "full screen is remembered")
	check(again.value("display", "max_fps") == 120, "the frame rate limit is remembered")
	check(is_equal_approx(again.value("display", "ui_scale"), 1.25), "the size is remembered")
	check(again.value("display", "vsync") == true, "what was not changed keeps its default")
	check_near(again.value("sound", "music"), 0.35, 0.0001,
			"a setting somebody else declared is remembered as well")
	_remove_settings_file()


func test_a_damaged_settings_file_falls_back_to_the_defaults() -> void:
	var settings := _settings()
	var contents: Array[PackedByteArray] = [
		PackedByteArray([0, 1, 2, 3, 91, 91, 0, 61, 61, 10, 0]),
		"not a settings file [[[ = ]".to_utf8_buffer(),
		"[display]\nfullscreen=\nmax_fps=tru\nui_scale={\n\"a\": 1".to_utf8_buffer(),
		"fullscreen=true\n[display\nmax_fps=120".to_utf8_buffer(),
		"[display]\nfullscreen=Object(Node,\"name\":\"x\")\n".to_utf8_buffer(),
		PackedByteArray()]
	for content in contents:
		settings.set_value("display", "fullscreen", true)
		settings.set_value("display", "max_fps", 60)
		var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		file.store_buffer(content)
		file.close()
		settings.load_file()
		check(settings.value("display", "fullscreen") == false
				and settings.value("display", "max_fps") == 0
				and is_equal_approx(settings.value("display", "ui_scale"), 1.0),
				"a file of %d bytes that makes no sense leaves the defaults" % content.size())
	_remove_settings_file()


func test_a_damaged_line_costs_only_its_own_setting() -> void:
	var settings := _settings()
	settings.declare("controls", "keys", {})
	settings.declare("sound", "name", "")
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	file.store_string("[display]\n\nfullscreen=true\nvsync=%%%\nmax_fps = 144\n\n[controls]\n\n"
			+ "keys={\n\"pass\": [74, 1],\n\"shoot\": \"K\"\n}\n[sound]\nname=\"a = b\"\n")
	file.close()
	settings.load_file()
	check(settings.value("display", "fullscreen") == true, "the line before the damage is read")
	check(settings.value("display", "vsync") == true, "the damaged one keeps its default")
	check(settings.value("display", "max_fps") == 144, "and the line after it is read again")
	check(settings.value("controls", "keys") == {"pass": [74, 1], "shoot": "K"},
			"a value that runs over several lines is read whole")
	check(settings.value("sound", "name") == "a = b", "and so is a text with a \"=\" in it")
	check(settings.save_file() == OK, "what was read can be written")
	var by_the_engine := ConfigFile.new()
	check(by_the_engine.load(SETTINGS_PATH) == OK
			and by_the_engine.get_value("controls", "keys") == {"pass": [74, 1], "shoot": "K"}
			and by_the_engine.get_value("display", "max_fps") == 144,
			"and the file is one the engine's own reader understands")
	var again := GameSettings.new()
	again.path = SETTINGS_PATH
	again.declare("controls", "keys", {})
	again.load_file()
	check(again.value("controls", "keys") == {"pass": [74, 1], "shoot": "K"}
			and again.value("display", "max_fps") == 144, "and that comes back the same")
	_remove_settings_file()


func test_settings_outlive_a_write_that_was_cut_short() -> void:
	var settings := _settings()
	settings.set_value("display", "ui_scale", 1.25)
	check(settings.save_file() == OK, "the settings are saved")
	DirAccess.rename_absolute(SETTINGS_PATH, SETTINGS_PATH + ".new")
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	file.close()
	var again := GameSettings.new()
	again.path = SETTINGS_PATH
	again.load_file()
	check(is_equal_approx(again.value("display", "ui_scale"), 1.25),
			"they are read from the draft if the file itself is empty")
	DirAccess.remove_absolute(SETTINGS_PATH)
	check(again.save_file() == OK and not FileAccess.file_exists(SETTINGS_PATH + ".new"),
			"and the next write tidies up")
	_remove_settings_file()


func test_values_that_make_no_sense_are_not_taken() -> void:
	var settings := _settings()
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	file.store_string("[display]\nfullscreen=\"yes\"\nvsync=false\nmax_fps=77\nui_scale=40.0\n"
			+ "[other]\nkey=1\n")
	file.close()
	settings.load_file()
	check(settings.value("display", "fullscreen") == false, "a word is not a switch")
	check(settings.value("display", "vsync") == false, "a value that is fine is taken")
	check(settings.value("display", "max_fps") == 0, "a frame rate nobody offers is not taken")
	check(is_equal_approx(settings.value("display", "ui_scale"), 1.0), "nor is a size")
	check(settings.value("other", "key") == null, "what nobody declared is not read")
	settings.set_value("display", "max_fps", "fast")
	check(settings.value("display", "max_fps") == 0, "nor can it be set by hand")
	settings.declare("sound", "music", 0.8, 0.0, 1.0)
	settings.set_value("sound", "music", 7.0)
	check_near(settings.value("sound", "music"), 1.0, 0.0001, "a number stays in its range")
	_remove_settings_file()


func test_a_change_is_announced_once() -> void:
	var settings := _settings()
	var heard: Array[String] = []
	settings.changed.connect(func(section: String, key: String) -> void:
			heard.append("%s/%s" % [section, key]))
	settings.set_value("display", "max_fps", 60)
	settings.set_value("display", "max_fps", 60)
	check(heard == ["display/max_fps"], "one change, one signal (heard %s)" % [heard])
	settings.reset("display")
	check(settings.value("display", "max_fps") == 0, "a reset puts the default back")
	check(heard.size() == 2, "and says so")


func test_every_screen_can_be_built_and_has_a_first_focus() -> void:
	var screens := _screens()
	for screen in screens:
		var first := screen.first_focus()
		check(first != null, "%s says where the focus starts" % _name(screen))
		if first != null:
			check(first.focus_mode == Control.FOCUS_ALL and Ui.focusable(screen).has(first),
					"%s starts on a control that can take the focus" % _name(screen))
	_free(screens)


func test_every_control_can_be_reached_with_the_keyboard() -> void:
	var screens := _screens()
	for screen in screens:
		var tabs: TabContainer = screen.get("tabs")
		for tab in (tabs.get_tab_count() if tabs != null else 1):
			if tabs != null:
				Ui.show_tab(tabs, tab)
				check(tabs.get_current_tab_control() == tabs.get_tab_control(tab),
						"%s shows its tab %d" % [_name(screen), tab])
			var stranded := _stranded(screen)
			check(stranded.is_empty(), "%s, tab %d: no way to %s" % [_name(screen), tab, stranded])
			check(Ui.focusable(screen).size() >= 1, "%s has something to press" % _name(screen))
			check(Ui.focusable(screen).has(screen.first_focus()),
					"%s, tab %d: the focus starts on something that is shown" % [_name(screen), tab])
	_free(screens)


func test_the_keyboard_passes_over_what_is_switched_off() -> void:
	QuickMatchScreen.remembered = {}
	var screen := QuickMatchScreen.new()
	screen.ensure_built()
	screen.who.index = QuickMatchScreen.Who.TWO
	screen.who.changed.emit(screen.who.index)
	check(not Ui.focusable(screen).has(screen.level),
			"with two players there is no computer to set")
	check(Ui.reachable(screen.who).has(screen.half), "and the way down leads past it")
	check(_stranded(screen).is_empty(), "nothing is cut off by it: %s" % [_stranded(screen)])
	screen.free()


func test_the_main_menu_is_built_from_its_list() -> void:
	var menu := MainMenu.new()
	var expected: Array[String] = []
	for entry in menu.entries + menu.small_entries:
		expected.append(entry[0])
	menu.entries.insert(1, ["Somewhere", "res://ui/somewhere.tscn", "Nobody has been there"])
	expected.insert(1, "Somewhere")
	menu.ensure_built()
	var names: Array[String] = []
	for control in Ui.focusable(menu):
		names.append((control as Button).text)
	check(names == expected and names[0] == "Career" and names[-1] == "Quit",
			"one line more in the list is one entry more (%s)" % [names])
	check(menu.first_focus() == menu.entry_button("Career"), "the focus starts at the top")
	check(_stranded(menu).is_empty(), "the new entry can be reached")
	var last := menu.entry_button("Network match")
	var teams := menu.entry_button("Teams")
	check(last.get_node(last.focus_neighbor_bottom) == teams
			and teams.get_node(teams.focus_neighbor_top) == last,
			"down from the last large word are the small ones, and up leads back")
	check(teams.get_node(teams.focus_neighbor_right) == menu.entry_button("Grounds"),
			"which stand side by side")
	Ui.wanted_scene = ""
	menu.entry_button("Somewhere").pressed.emit()
	check(Ui.wanted_scene == "res://ui/somewhere.tscn", "an entry with a scene leads there")
	menu.entry_button("Grounds").pressed.emit()
	check(Ui.wanted_scene == Ui.GROUNDS and ResourceLoader.exists(Ui.GROUNDS),
			"the grounds have a screen of their own")
	menu.entry_button("Quick match").pressed.emit()
	check(Ui.wanted_scene == Ui.QUICK_MATCH, "and the quick match to its screen")
	menu.entry_button("Settings").pressed.emit()
	check(menu.above() is SettingsScreen, "an entry with a method calls it")
	menu.above().close()
	check(menu.above() == null and menu.page.visible, "and leaving that screen leads back")
	menu.free()


func test_the_quick_match_is_what_its_controls_say() -> void:
	QuickMatchScreen.remembered = {}
	var database := TeamDatabase.new()
	var screen := QuickMatchScreen.new()
	screen.database = database
	screen.ensure_built()
	var first := screen.make_setup()
	check(first.teams[0] == database.teams[0] and first.teams[1] == database.teams[1],
			"it starts with the first two teams")
	check(first.controls == ["p1", ""] and first.levels == [2, 2] and not first.needs_winner
			and is_equal_approx(first.half_seconds, 150.0),
			"one player against a normal computer, two and a half minutes a half, a draw counts")
	_choose(screen.home, 5)
	_choose(screen.away, 11)
	screen.who.index = QuickMatchScreen.Who.WATCH
	screen.level.index = 4
	screen.half.index = 2
	screen.decider.index = 1
	var setup := screen.make_setup()
	check(setup.teams[0] == database.teams[5] and setup.teams[1] == database.teams[11],
			"the teams are the ones chosen")
	check(setup.controls == ["", ""], "nobody holds the controls when the computer is watched")
	check(setup.levels == [4, 4], "both computers play as well as asked")
	check(is_equal_approx(setup.half_seconds, 300.0), "a long half is five minutes")
	check(setup.needs_winner, "somebody has to win")
	screen.who.index = QuickMatchScreen.Who.TWO
	setup = screen.make_setup()
	check(setup.controls == ["p1", "p2"], "two players hold one team each")
	check(setup.levels == [2, 2], "and their team-mates play normally")
	screen.who.index = QuickMatchScreen.Who.ONE
	screen.level.index = 0
	screen.half.index = 0
	setup = screen.make_setup()
	check(setup.controls == ["p1", ""] and setup.levels == [2, 0],
			"one player has the home team, the computer the other at its own level")
	check(is_equal_approx(setup.half_seconds, 90.0), "a short half is a minute and a half")
	check(setup.create_sim() != null and setup.kits().size() == 2, "and the match can be made")
	screen.free()


func test_a_team_cannot_play_itself() -> void:
	QuickMatchScreen.remembered = {}
	var screen := QuickMatchScreen.new()
	screen.ensure_built()
	for i in 40:
		screen.home.step(1)
		check(screen.home.index != screen.away.index, "step %d leaves two different teams" % i)
	for i in 40:
		screen.away.step(-1)
		check(screen.home.index != screen.away.index, "also when the away team changes")
	for i in 30:
		screen.pick_random_teams()
		check(screen.home.index != screen.away.index, "and when they are drawn")
	var setup := screen.make_setup()
	check(screen.cards[0].title.text == setup.teams[0].name
			and screen.cards[1].title.text == setup.teams[1].name, "the cards show the two teams")
	check(screen.cards[0].kit.shirt == setup.kits()[0]["shirt"]
			and screen.cards[1].kit.shirt == setup.kits()[1]["shirt"],
			"in the shirts they will wear")
	check(screen.cards[0].lines[0][1].text == setup.teams[0].line_up()[0].name,
			"and the six who start")
	screen.free()


func test_the_quick_match_remembers_what_was_chosen() -> void:
	QuickMatchScreen.remembered = {}
	var screen := QuickMatchScreen.new()
	screen.ensure_built()
	screen.home.index = 9
	screen.home.changed.emit(9)
	screen.half.index = 2
	screen.half.changed.emit(2)
	screen.free()
	var again := QuickMatchScreen.new()
	again.ensure_built()
	check(again.home.index == 9 and again.half.index == 2, "the next visit starts from it")
	again.free()
	QuickMatchScreen.remembered = {"home": "no-such-team", "away": "nor-this-one"}
	var lost := QuickMatchScreen.new()
	lost.ensure_built()
	check(lost.home.index != lost.away.index, "teams that are gone give way to two that exist")
	lost.free()
	QuickMatchScreen.remembered = {}


func test_each_side_of_a_quick_match_has_a_formation() -> void:
	QuickMatchScreen.remembered = {}
	var database := TeamDatabase.new()
	var before := database.teams.map(func(team: TeamData) -> Dictionary: return team.to_dict())
	var screen := QuickMatchScreen.new()
	screen.database = database
	screen.ensure_built()
	for i in database.teams.size():
		_choose(screen.home, i)
		check(screen.cards[0].formation.index == database.teams[i].formation
				and screen.cards[1].formation.index
				== database.teams[screen.away.index].formation,
				"%s start in the formation they are known for" % database.teams[i].name)
	_choose(screen.home, 0)
	_choose(screen.away, 1)
	for side in 2:
		var team := database.teams[side]
		var other := database.teams[1 - side]
		for kind: Formation.Kind in Formation.Kind.values():
			_choose(screen.cards[side].formation, kind)
			var setup := screen.make_setup()
			var wanted := TeamData.from_dict(team.to_dict())
			wanted.take_formation(kind)
			var what := "%s in %s" % [team.name, Formation.NAMES[kind]]
			check(setup.teams[side].formation == kind and setup.teams[side].id == team.id
					and _names(setup.teams[side]) == _names(wanted),
					"%s: the match has the six in their order" % what)
			check(setup.teams[1 - side] == other, "%s: the other side stays as it is" % what)
			check(screen.cards[side].rating.text
					== "Overall %d" % roundi(wanted.rating() * 100.0),
					"%s: the card says how good those six are" % what)
			var sim := setup.create_sim()
			check(sim.formations[side] == kind and sim.formations[1 - side] == other.formation,
					"%s: and so they are played" % what)
			for slot in MatchSim.TEAM_SIZE:
				check(sim.players[side * MatchSim.TEAM_SIZE + slot].role
						== Formation.role_at(kind, slot),
						"%s: man %d is in his place" % [what, slot])
		_choose(screen.cards[side].formation, team.formation)

	for side in 2:
		screen.cards[side].formation.step(1)
	_choose(screen.home, 3)
	check(screen.cards[0].formation.index == database.teams[3].formation
			and screen.cards[1].formation.index != database.teams[1].formation,
			"another team plays as it always does, and the other side as it was told")
	_choose(screen.home, 1)
	check(screen.away.index == 2 and screen.cards[1].formation.index == database.teams[2].formation,
			"so does the team that makes way because nobody plays himself")
	for i in 10:
		for side in 2:
			screen.cards[side].formation.step(1)
		screen.pick_random_teams()
		var setup := screen.make_setup()
		check(setup.teams[0] == database.teams[screen.home.index]
				and setup.teams[1] == database.teams[screen.away.index],
				"and so do two that are drawn")
	for i in database.teams.size():
		check(database.teams[i].to_dict() == before[i],
				"%s themselves are as they were" % database.teams[i].name)
	screen.free()
	QuickMatchScreen.remembered = {}


func test_a_formation_is_chosen_with_the_keys_and_with_a_gamepad() -> void:
	QuickMatchScreen.remembered = {}
	var screen := QuickMatchScreen.new()
	screen.ensure_built()
	var way: Array[Control] = [screen.decider, screen.cards[0].formation,
			screen.cards[1].formation, screen.kick_off]
	for i in way.size() - 1:
		check(way[i].get_node(way[i].focus_neighbor_bottom) == way[i + 1]
				and way[i + 1].get_node(way[i + 1].focus_neighbor_top) == way[i]
				and way[i].get_node(way[i].focus_next) == way[i + 1],
				"down and Tab lead from line to line, over both formations (%d)" % i)
	for side in 2:
		var chooser := screen.cards[side].formation
		check(Ui.focusable(screen).has(chooser), "side %d: the line takes the focus" % side)
		for steps: Array in [[KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, 1],
				[KEY_LEFT, JOY_BUTTON_DPAD_LEFT, -1]]:
			var key := InputEventKey.new()
			key.keycode = steps[0]
			key.pressed = true
			var button := InputEventJoypadButton.new()
			button.button_index = steps[1]
			button.pressed = true
			for event: InputEvent in [key, button]:
				var wanted := posmod(chooser.index + int(steps[2]), Formation.NAMES.size())
				chooser._gui_input(event)
				check(chooser.index == wanted
						and screen.make_setup().teams[side].formation == wanted
						and chooser.text().ends_with(Formation.NAMES[wanted]),
						"side %d: %s takes %s" % [side, event.as_text(), Formation.NAMES[wanted]])
	screen.free()
	QuickMatchScreen.remembered = {}


func test_the_quick_match_remembers_the_formations() -> void:
	QuickMatchScreen.remembered = {}
	var database := TeamDatabase.new()
	var open := func() -> QuickMatchScreen:
		var screen := QuickMatchScreen.new()
		screen.database = database
		screen.ensure_built()
		return screen
	var screen: QuickMatchScreen = open.call()
	_choose(screen.home, 9)
	var usual := int(database.teams[9].formation)
	var picked := (usual + 1) % Formation.NAMES.size()
	_choose(screen.cards[0].formation, picked)
	var other := screen.cards[1].formation.index
	screen.free()
	screen = open.call()
	check(screen.home.index == 9 and screen.cards[0].formation.index == picked
			and screen.cards[1].formation.index == other,
			"the next visit starts from the formation that was picked")
	_choose(screen.cards[0].formation, usual)
	screen.free()
	database.teams[9].take_formation(picked as Formation.Kind)
	screen = open.call()
	check(screen.cards[0].formation.index == picked,
			"one that was left as it is follows the team when that changes its own")
	screen.free()
	QuickMatchScreen.remembered = {"home": "no-such-team", "away": database.teams[1].id,
			"home_formation": Formation.Kind.TWO_THREE, "away_formation": Formation.Kind.THREE_TWO}
	screen = open.call()
	check(screen.cards[0].formation.index == database.teams[screen.home.index].formation
			and screen.cards[1].formation.index == Formation.Kind.THREE_TWO,
			"what was picked for a team that is gone is not for the one in its place")
	screen.free()
	QuickMatchScreen.remembered = {}


func test_the_quick_match_is_played_where_and_when_its_lines_say() -> void:
	QuickMatchScreen.remembered = {}
	var database := TeamDatabase.new()
	var grounds := _grounds()
	var screen := QuickMatchScreen.new()
	screen.database = database
	screen.grounds = grounds
	screen.ensure_built()
	check(screen.ground.labels.size() == grounds.grounds.size() + 2,
			"the home team's ground, every ground there is, and one that is drawn")
	check(screen.daytime.labels.size() == 4, "the usual time of day and the three there are")
	var home := grounds.home_of(database.teams[0])
	var setup := screen.make_setup()
	check(setup.ground == null and setup.time_of_day == -1 and setup.place(grounds) == home,
			"it starts at the home team's ground at the time that is usual there")
	check(screen.ground.text().contains(home.name), "the line names that ground")
	check(screen.daytime.text().contains(GroundData.TIME_NAMES[home.time_of_day]),
			"and the other one the time that is usual there")
	screen.home.index = 5
	screen.home.changed.emit(5)
	home = grounds.home_of(database.teams[5])
	check(screen.make_setup().place(grounds) == home and screen.ground.text().contains(home.name),
			"another home team is at home at another ground")

	var chosen := grounds.find("the-underpass")
	screen.ground.index = grounds.grounds.find(chosen) + 1
	screen.ground.changed.emit(screen.ground.index)
	setup = screen.make_setup()
	check(setup.ground == chosen and setup.place(grounds) == chosen,
			"a ground that is chosen is the one that is played at")
	check(setup.time_at(chosen) == GroundData.Daytime.NIGHT and screen.daytime.text().contains(
			"Night"), "at the time that is usual there")
	for time in GroundData.TIME_KEYS.size():
		screen.daytime.index = time + 1
		setup = screen.make_setup()
		check(setup.time_of_day == time and setup.time_at(chosen) == time,
				"or at the time that is chosen (%s)" % GroundData.TIME_KEYS[time])
		check(screen.daytime.text() == GroundData.TIME_NAMES[time], "as the line says")
	check(setup.create_sim() != null, "and the match can be made")

	screen.ground.index = grounds.grounds.size() + 1
	screen.ground.changed.emit(screen.ground.index)
	var drawn := {}
	for i in 80:
		var place := screen.make_setup().ground
		check(place != null and grounds.grounds.has(place), "a ground that is drawn is one there is")
		drawn[place.id] = true
	check(drawn.size() >= 6, "and not the same one every time (%d)" % drawn.size())
	check(_stranded(screen).is_empty() and Ui.reachable(screen.home).has(screen.ground)
			and Ui.reachable(screen.home).has(screen.daytime), "the two lines can be reached")
	screen.free()


func test_the_quick_match_remembers_where_it_was_played() -> void:
	QuickMatchScreen.remembered = {}
	var grounds := _grounds()
	var own := GroundEditor.copy_of(grounds.find("canalside"), grounds)
	check(grounds.save_user_ground(own) == "", "a ground of one's own is saved")
	var screen := QuickMatchScreen.new()
	screen.grounds = grounds
	screen.ensure_built()
	screen.ground.index = grounds.grounds.find(own) + 1
	screen.ground.changed.emit(screen.ground.index)
	screen.daytime.index = 2
	screen.daytime.changed.emit(2)
	screen.free()
	var again := QuickMatchScreen.new()
	again.grounds = grounds
	again.ensure_built()
	check(again.make_setup().ground == own and again.daytime.index == 2,
			"the next visit starts at the same ground and time")
	again.free()
	grounds.delete_user_ground(own.id)
	var later := QuickMatchScreen.new()
	later.grounds = grounds
	later.ensure_built()
	check(later.ground.index == 0 and later.make_setup().ground == null,
			"a ground that is gone gives way to the home team's")
	later.free()
	QuickMatchScreen.remembered = {"ground": QuickMatchScreen.RANDOM_GROUND}
	var by_chance := QuickMatchScreen.new()
	by_chance.grounds = grounds
	by_chance.ensure_built()
	check(by_chance.ground.index == grounds.grounds.size() + 1 and by_chance.ground.text()
			== "Random", "a ground that is drawn is drawn again the next time")
	by_chance.free()
	QuickMatchScreen.remembered = {}
	_empty_grounds_folder()


func test_the_list_of_grounds_tells_the_games_from_ones_own() -> void:
	var grounds := _grounds()
	var own := GroundEditor.copy_of(grounds.find("canalside"), grounds)
	check(own.id == "canalside-2" and own.name == "Canalside 2" and not own.built_in,
			"a copy has a name and an id of its own")
	check(grounds.save_user_ground(own) == "", "and can be saved")
	var screen := GroundsScreen.new()
	screen.grounds = grounds
	screen.teams = TeamDatabase.new()
	screen.ensure_built()
	check(screen.entries.size() == 35 and screen.entries[0].ground == own,
			"every ground has a line, the player's own first")
	check(screen.picked == own and screen.first_focus() == screen.entries[0],
			"the first one is picked, and the focus starts there")
	check(screen.entries[0].is_own() and screen.entries[0].tag.text.to_lower() == "your own",
			"its line says whose it is")
	check(not screen.edit.disabled and not screen.delete.disabled and not screen.copy.disabled,
			"a ground of one's own can be edited, copied and deleted")

	screen.entries[1].focus_entered.emit()
	check(screen.picked.id == "old-harbour" and screen.entries[1].picked
			and not screen.entries[0].picked, "the line that has the focus is the ground picked")
	check(screen.title.text == "Old Harbour" and screen.preview.ground().looks_like(screen.picked),
			"and the view shows that ground")
	check(screen.entries[1].home.text.contains("Harbour Herons")
			and screen.entries[1].tag.text.to_lower() == "of the game",
			"its line says who is at home there and that it came with the game")
	check(screen.edit.disabled and screen.delete.disabled and not screen.copy.disabled,
			"a ground of the game can only be copied")
	check(_stranded(screen).is_empty(), "the keyboard gets everywhere: %s" % [_stranded(screen)])
	screen.edit_picked()
	check(screen.above() == null, "there is no editing it")
	screen.delete_picked()
	check(grounds.find("old-harbour") != null and screen.entries.size() == 35, "nor deleting it")

	screen.copy_picked()
	var editor := screen.above() as GroundEditor
	check(editor != null and editor.grounds == grounds, "copying opens the editor")
	editor.ensure_built()
	check(editor.ground.id == "old-harbour-2" and editor.ground.name == "Old Harbour 2"
			and editor.ground.looks_like(grounds.find("old-harbour")),
			"on a copy that looks like the ground it was made from")
	check(not editor.is_kept() and grounds.find("old-harbour-2") == null,
			"the copy is not kept before it is saved")
	check(editor.save_ground() and grounds.find("old-harbour-2") != null, "saving keeps it")
	editor.close()
	check(screen.above() == null and screen.entries.size() == 36
			and screen.picked.id == "old-harbour-2",
			"back in the list the copy has its line and is picked")

	screen.delete.pressed.emit()
	check(grounds.find("old-harbour-2") != null and screen.delete.text == GroundsScreen.DELETE_SURE,
			"deleting asks once more")
	screen.delete.pressed.emit()
	check(grounds.find("old-harbour-2") == null and screen.entries.size() == 35
			and not FileAccess.file_exists(GROUNDS_FOLDER.path_join("old-harbour-2.json")),
			"and the second press deletes the ground with its file")
	check(screen.picked != null and screen.entry_of(screen.picked.id) != null
			and screen.delete.text == GroundsScreen.DELETE, "another ground is picked after that")

	screen.new_ground()
	editor = screen.above() as GroundEditor
	check(editor != null, "a new ground opens the editor as well")
	editor.ensure_built()
	check(not editor.is_kept() and editor.ground.looks_like(GroundData.new())
			and editor.ground.problem() == "" and grounds.find(editor.ground.id) == null,
			"on the place the game always had, under a name and an id nobody has")
	editor.close()
	check(screen.above() == null and screen.entries.size() == 35,
			"leaving the editor without saving keeps nothing")
	screen.free()
	_empty_grounds_folder()


func test_the_list_of_grounds_names_what_it_leaves_out() -> void:
	var grounds := _grounds()
	var own := GroundEditor.copy_of(grounds.find("canalside"), grounds)
	grounds.save_user_ground(own)
	var file := FileAccess.open(GROUNDS_FOLDER.path_join("broken.json"), FileAccess.WRITE)
	file.store_string("{")
	file.close()
	grounds.load_user_grounds()
	var screen := GroundsScreen.new()
	screen.grounds = grounds
	screen.teams = TeamDatabase.new()
	screen.ensure_built()
	check(screen.refused.visible
			and screen.refused.text == "broken.json is left out. The file cannot be read."
			and screen.refused.get_index() == 1, "below one's own (%s)" % screen.refused.text)
	# On Windows another program that has the file open keeps it there.
	var other := FileAccess.open(GROUNDS_FOLDER.path_join("canalside-2.json"), FileAccess.READ)
	screen.delete.pressed.emit()
	screen.delete.pressed.emit()
	var is_there := grounds.find("canalside-2") != null
	check(is_there == (screen.hint.text == "The ground could not be deleted.")
			and is_there == (screen.entries.size() == 35),
			"a ground that cannot be deleted is still there, and that is said (%s)"
			% screen.hint.text)
	if is_there:
		var editor := _editor(grounds, grounds.find("canalside-2"))
		editor.delete_ground()
		check(editor.message.text == "The ground could not be deleted.", "in the editor too")
		editor.free()
	other.close()
	screen.free()
	_empty_grounds_folder()


func test_the_ground_editor_has_a_control_for_every_property() -> void:
	var grounds := _grounds()
	var editor := _editor(grounds)
	check(editor.ground != null and editor.ground.problem() == "" and not editor.is_kept(),
			"without a ground to work on, the editor starts a new one")
	check(editor.name_edit.text == editor.ground.name and editor.ground.name != "",
			"under a name that is made up")
	var first := editor.first_focus()
	check(first != null and first == editor.fields[GroundData.FIELDS[0]["key"]],
			"the focus starts on the first property")
	var reached := Ui.reachable(first)
	check(editor.fields.size() == GroundData.FIELDS.size(), "every property has its line")
	for field in GroundData.FIELDS:
		var key: String = field["key"]
		var control: Control = editor.fields.get(key)
		check(control != null and reached.has(control),
				"%s has a control the keyboard gets to" % key)
	for control: Control in [editor.name_edit, editor.suggest, editor.view_time, editor.leave,
			editor.random, editor.save, editor.shuffles["details"]]:
		check(reached.has(control), "so does it to %s" % control.get_class())
	check(not Ui.focusable(editor).has(editor.delete),
			"a ground that was never saved cannot be deleted")
	check(editor.preview.ground().looks_like(editor.ground), "the view shows the ground")
	editor.free()
	_empty_grounds_folder()


func test_a_control_of_the_ground_editor_changes_the_ground() -> void:
	var grounds := _grounds()
	var editor := _editor(grounds)
	var before := editor.ground.copy()
	for field in GroundData.FIELDS:
		var key: String = field["key"]
		var control: Control = editor.fields[key]
		var was: Variant = editor.ground.get(key)
		match field["kind"]:
			GroundData.Kind.CHOICE, GroundData.Kind.NUMBER, GroundData.Kind.COLOUR:
				(control as UiChooser).step(1)
			GroundData.Kind.AMOUNT:
				var slider := control as HSlider
				slider.value = slider.min_value if slider.value > slider.min_value \
						else slider.max_value
				# A slider that is not on the screen keeps its changes to itself.
				slider.value_changed.emit(slider.value)
			GroundData.Kind.SWITCH:
				(control as CheckButton).button_pressed = not (control as CheckButton).button_pressed
		check(editor.ground.get(key) != was, "%s: its control changes the ground" % key)
		check(editor.ground.problem() == "", "%s: and leaves a ground one can play at" % key)
		check(editor.preview.ground().looks_like(editor.ground), "%s: the view is told" % key)
	check(editor.ground.differences(before).size() == GroundData.FIELDS.size(),
			"every property was changed (%s)" % [editor.ground.differences(before)])
	check(editor.ground.name == before.name and editor.ground.id == before.id, "the name stays")
	editor.preview.refresh_now()
	check(editor.preview.stadium.place.looks_like(editor.ground)
			and editor.preview.stadium.models != null and editor.preview.pitch_view.turf != null,
			"and the view is built from the ground as it stands")

	var usual := editor.ground.time_of_day
	editor.view_time.index = 0
	for time in GroundData.TIME_KEYS.size():
		editor.view_time.step(1)
		editor.preview.refresh_now()
		check(editor.preview.time_of_day() == time
				and int(editor.preview.lighting.time_of_day) == time,
				"the ground can be looked at by %s" % GroundData.TIME_KEYS[time])
	check(editor.ground.time_of_day == usual, "without changing when it is usually played at")
	editor.view_time.step(1)
	editor.preview.refresh_now()
	check(editor.view_time.index == 0 and int(editor.preview.lighting.time_of_day) == int(usual),
			"or at its usual time")

	var details := editor.ground.details
	(editor.shuffles["details"] as Button).pressed.emit()
	check(editor.ground.details != details and editor.ground.problem() == ""
			and (editor.fields["details"] as UiChooser).text() == str(editor.ground.details),
			"other details are one press away, and the line shows which")
	_name_ground(editor, "  Tin Yard  ")
	check(editor.ground.name == "Tin Yard", "the name is the one that is typed")
	editor.suggest.pressed.emit()
	check(editor.ground.name != "Tin Yard" and editor.ground.name != ""
			and editor.name_edit.text == editor.ground.name
			and not GroundEditor.is_name_taken(grounds, editor.ground.name),
			"or one the game makes up, for those without a keyboard")
	editor.free()
	_empty_grounds_folder()


func test_random_makes_another_place_of_the_ground() -> void:
	var grounds := _grounds()
	var editor := _editor(grounds)
	_name_ground(editor, "By Chance")
	var before := editor.ground.copy()
	editor.random.pressed.emit()
	check(editor.ground.differences(before).size() >= 8,
			"one press changes a lot (%s)" % [editor.ground.differences(before)])
	check(editor.ground.name == "By Chance" and editor.ground.id == before.id
			and editor.ground.problem() == "", "the name stays, and one can play there")
	check(editor.preview.ground().looks_like(editor.ground), "the view is told")
	for field in GroundData.FIELDS:
		var key: String = field["key"]
		var control: Control = editor.fields[key]
		var value: Variant = editor.ground.get(key)
		var shown := false
		match field["kind"]:
			GroundData.Kind.CHOICE:
				shown = (control as UiChooser).index == int(value)
			GroundData.Kind.NUMBER:
				shown = (control as UiChooser).text() == str(value)
			GroundData.Kind.COLOUR:
				shown = TeamData.colour_distance((control as UiSwatches).colour(), value) < 0.01
			GroundData.Kind.AMOUNT:
				shown = is_equal_approx((control as HSlider).value, float(value))
			GroundData.Kind.SWITCH:
				shown = (control as CheckButton).button_pressed == value
		check(shown, "%s: the control shows what was drawn" % key)
	var places := {}
	for i in 12:
		editor.randomise()
		places[JSON.stringify(editor.ground.to_dict())] = true
	check(places.size() == 12, "and every press makes another place")
	editor.free()
	_empty_grounds_folder()


func test_the_ground_editor_saves_and_deletes() -> void:
	var grounds := _grounds()
	var editor := _editor(grounds)
	var left := [0]
	editor.closed.connect(func() -> void: left[0] += 1)
	_name_ground(editor, "   ")
	check(not editor.save_ground() and editor.message.text != "" and grounds.grounds.size() == 34,
			"a ground without a name is not saved, and the editor says why")
	_name_ground(editor, "Tin Yard")
	(editor.fields["setting"] as UiChooser).step(1)
	editor.save.pressed.emit()
	var kept := grounds.find("tin-yard")
	check(kept != null and kept.name == "Tin Yard" and kept.looks_like(editor.ground)
			and FileAccess.file_exists(GROUNDS_FOLDER.path_join("tin-yard.json")),
			"saving keeps the ground in a file of its own")
	check(editor.is_kept() and not editor.is_changed() and Ui.focusable(editor).has(editor.delete),
			"from then on it is saved, and can be deleted")
	check(kept != editor.ground, "the editor goes on working on a copy")

	(editor.fields["surface"] as UiChooser).step(1)
	check(editor.is_changed() and grounds.find("tin-yard").surface != editor.ground.surface,
			"a change is not kept before it is saved")
	editor.back()
	check(left[0] == 0 and editor.leave.text == GroundEditor.LEAVE_SURE,
			"leaving with changes that are not saved asks once more")
	editor.back()
	check(left[0] == 1, "and the second press leaves")
	_name_ground(editor, "Tin Yard Two")
	check(editor.save_ground() and grounds.find("tin-yard").name == "Tin Yard Two"
			and grounds.find("tin-yard").surface == editor.ground.surface
			and grounds.grounds.size() == 35, "a ground keeps its id whatever it is called later")
	editor.back()
	check(left[0] == 2, "what is saved can be left at once")

	var second := _editor(grounds)
	_name_ground(second, "Tin Yard")
	check(second.save_ground() and second.ground.id == "tin-yard-2" and grounds.grounds.size() == 36,
			"saving a new ground never writes over another one")
	var saved := _editor(grounds, grounds.find("tin-yard-2"))
	check(saved.is_kept() and not saved.is_changed() and saved.ground != grounds.find("tin-yard-2")
			and Ui.focusable(saved).has(saved.delete),
			"a ground that was saved before is edited as a copy and can be deleted")
	var of_the_game := _editor(grounds, grounds.find("old-harbour"))
	(of_the_game.fields["surface"] as UiChooser).step(1)
	check(not of_the_game.save_ground() and of_the_game.message.text.contains("Copy")
			and grounds.find("old-harbour").looks_like(GroundDatabase.built_in_grounds()[0]),
			"a ground of the game is not saved over, whoever asks")

	editor.delete.pressed.emit()
	check(grounds.find("tin-yard") != null and editor.delete.text == GroundEditor.DELETE_SURE
			and left[0] == 2, "deleting asks once more")
	editor.delete.pressed.emit()
	check(grounds.find("tin-yard") == null and left[0] == 3
			and not FileAccess.file_exists(GROUNDS_FOLDER.path_join("tin-yard.json")),
			"and the second press deletes the ground and leaves")
	check(grounds.find("tin-yard-2") != null, "the other ground is still there")
	for screen: GroundEditor in [editor, second, saved, of_the_game]:
		screen.free()
	_empty_grounds_folder()


func test_the_view_of_a_ground_builds_only_what_changed() -> void:
	var preview := GroundPreview.new()
	var ground := GroundDatabase.new().find("canalside").copy()
	preview.show_ground(ground)
	check(preview.builds == 0, "nothing is built before it is needed")
	preview.refresh_now()
	check(preview.builds == 2 and preview.stadium.place.looks_like(ground)
			and preview.stadium.models != null and preview.pitch_view.turf != null,
			"then the cage and what stands around it are built")
	check(preview.camera.get_parent() == preview.viewport and preview.camera.current,
			"and a camera looks at them")
	ground.time_of_day = GroundData.Daytime.NIGHT
	preview.show_ground(ground)
	preview.refresh_now()
	check(preview.builds == 2 and preview.lighting.time_of_day == MatchLighting.TimeOfDay.NIGHT
			and preview.stadium.halos.visible, "another time of day is only another light")
	ground.colour = Color("3366cc")
	preview.show_ground(ground)
	preview.refresh_now()
	check(preview.builds == 3, "another pitch builds the cage and leaves the houses standing")
	ground.trees = 0.0
	preview.show_ground(ground)
	preview.refresh_now()
	check(preview.builds == 4 and preview.stadium.place.trees == 0.0,
			"other surroundings leave the cage standing")
	preview.show_ground(ground)
	preview.refresh_now()
	check(preview.builds == 4, "and the same ground again builds nothing")
	var angle := preview.angle
	preview._process(1.0)
	check(preview.angle > angle and preview.angle < angle + 0.2, "the camera goes round slowly")
	preview.free()


func test_a_chooser_steps_through_its_values() -> void:
	var chooser := UiChooser.new(["a", "b", "c"], 0)
	var heard: Array[int] = []
	chooser.changed.connect(func(index: int) -> void: heard.append(index))
	chooser.step(-1)
	check(chooser.index == 2 and chooser.text() == "c", "before the first comes the last")
	chooser.step(1)
	check(chooser.index == 0, "and after the last the first")
	chooser.around = false
	chooser.step(-1)
	check(chooser.index == 0 and heard == [2, 0], "unless it is told to stop at the ends")
	chooser.disabled = true
	chooser.step(1)
	check(chooser.index == 0, "one that is switched off does not move")
	chooser.index = 99
	check(chooser.index == 2, "and a value out of range is brought back in")
	chooser.free()


func test_the_result_screen_survives_an_empty_result() -> void:
	var nothing := MatchResult.new()
	var emptied := MatchResult.new()
	emptied.team_ids = []
	emptied.team_names = []
	emptied.score = []
	emptied.shots = []
	emptied.passes = []
	emptied.fouls = []
	emptied.yellow_cards = []
	emptied.red_cards = []
	emptied.possession = []
	emptied.goals = [{}, {"team": 1}]
	var results: Array[MatchResult] = [nothing, emptied]
	for result in results:
		var screen := ResultScreen.new()
		screen.result = result
		screen.ensure_built()
		check(screen.score_text == "0 : 0", "nothing in it reads 0 : 0")
		check(screen.first_focus() == screen.leave, "without a match to repeat, the way is back")
		check(not Ui.focusable(screen).has(screen.play_again), "and playing again is off")
		check(_stranded(screen).is_empty(), "the screen can still be left")
		screen.free()
	var bare := ResultScreen.new()
	bare.ensure_built()
	check(bare.score_text == "0 : 0", "no result at all is shown as an empty one")
	bare.free()


func test_the_result_screen_shows_a_played_match() -> void:
	var database := TeamDatabase.new()
	var setup := MatchSetup.new(database.teams[3], database.teams[8])
	setup.half_seconds = 30.0
	setup.seed_value = 7
	var sim := setup.create_sim()
	var ticks := 0
	while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 40000:
		sim.tick()
		ticks += 1
	var screen := ResultScreen.new()
	screen.result = MatchResult.from_sim(sim, setup)
	screen.setup = setup
	screen.ensure_built()
	check(screen.score_text == "%d : %d" % [sim.score[0], sim.score[1]], "the score is the match's")
	check(screen.first_focus() == screen.play_again, "the focus starts on playing again")
	Ui.wanted_scene = ""
	screen.play_again.pressed.emit()
	check(Ui.wanted_scene == Ui.MATCH and Ui.last_setup == setup, "which starts the same match")
	check(Ui.is_casual(setup), "as one that may be started again from the pause menu")
	screen.leave.pressed.emit()
	check(Ui.wanted_scene == Ui.START, "and the other button leads to the menu")
	screen.free()
	var other := ResultScreen.new()
	other.result = MatchResult.from_sim(sim, setup)
	other.setup = MatchSetup.new(database.teams[0], database.teams[1])
	other.ensure_built()
	check(other.setup == null and other.first_focus() == other.leave,
			"a setup of two other teams is not played \"again\"")
	other.free()


func test_the_result_screen_says_how_it_was_decided() -> void:
	var database := TeamDatabase.new()
	var setup := MatchSetup.new(database.teams[0], database.teams[1])
	var names: Array[String] = [database.teams[0].name, database.teams[1].name]
	var ids: Array[String] = [database.teams[0].id, database.teams[1].id]
	var texts: Array[String] = []
	var cases: Array[Array] = [
		[MatchResult.new(), [2, 1], false, 80], [MatchResult.new(), [1, 1], false, 80],
		[MatchResult.new(), [1, 2], false, 104], [MatchResult.new(), [2, 1], true, 80],
		[MatchResult.new(), [1, 1], true, 80]]
	for case in cases:
		var result: MatchResult = case[0]
		result.team_names = names
		result.team_ids = ids
		result.score.assign(case[1])
		result.goals = [{"minute": case[3], "team": 1, "scorer": "Somebody", "own_goal": false}]
		result.extra_time = case[2]
		if result.score[0] == result.score[1] and result.extra_time:
			result.shootout = [3, 4]
		setup.needs_winner = case[2]
		var screen := ResultScreen.new()
		screen.result = result
		screen.setup = setup
		screen.ensure_built()
		texts.append(screen.decided_text)
		screen.free()
	check(texts[0] == "%s win" % names[0], "a win in ninety minutes: \"%s\"" % texts[0])
	check(texts[1] == "A draw", "a draw that may stand: \"%s\"" % texts[1])
	check(texts[2] == "%s win after extra time" % names[1],
			"a goal after ninety minutes: \"%s\"" % texts[2])
	check(texts[3] == "%s win after extra time" % names[0],
			"a result that says it went to extra time: \"%s\"" % texts[3])
	check(texts[4] == "%s win 4 : 3 on penalties" % names[1],
			"and a shoot-out with its score: \"%s\"" % texts[4])


func test_the_settings_screen_changes_the_settings() -> void:
	var settings := _settings()
	var screen := SettingsScreen.new()
	screen.settings = settings
	screen.ensure_built()
	var names := SettingsScreen.tab_names()
	check(names.slice(0, 3) == ["Display", "Sound", "Controls"],
			"there is a tab for the display, one for sound and one for the controls")
	check(screen.tabs.get_tab_count() == names.size(), "each of them is shown")
	var display := screen.pages[0]
	check(display.controls.size() == 5, "the display tab has five settings")
	(display.controls[0] as CheckButton).button_pressed = true
	check(settings.value("display", "fullscreen") == true, "the first switch is full screen")
	(display.controls[1] as CheckButton).button_pressed = false
	check(settings.value("display", "vsync") == false, "the second is v-sync")
	(display.controls[2] as UiChooser).step(2)
	check(settings.value("display", "max_fps") == 60, "the frame rate goes up in steps")
	(display.controls[3] as UiChooser).step(1)
	check(is_equal_approx(settings.value("display", "ui_scale"), 1.1), "and so does the size")
	(display.controls[4] as CheckButton).button_pressed = false
	check(settings.value("display", "live_menus") == false,
			"the last is the live scene behind the menus")
	settings.set_value("display", "max_fps", 240)
	check((display.controls[2] as UiChooser).text() == "240",
			"a setting changed elsewhere shows in its control")
	screen.reset_page()
	check(settings.value("display", "fullscreen") == false and settings.value("display",
			"max_fps") == 0, "\"Defaults\" puts the page back")
	check(not (display.controls[0] as CheckButton).button_pressed, "and the controls follow")
	var sound := screen.pages[1]
	check(sound.controls.size() == GameSettings.VOLUMES.size(),
			"the sound tab has a volume for everything and one for each kind of sound")
	(sound.controls[0] as HSlider).value_changed.emit(0.4)
	check_near(settings.value("sound", "master"), 0.4, 0.0001, "the first is for everything")
	(sound.controls[4] as HSlider).value_changed.emit(0.0)
	check_near(settings.value("sound", "interface"), 0.0, 0.0001, "the last for the menus")
	check(screen.pages[2].controls.is_empty(), "the tab nobody has filled yet holds no controls")
	check(not FileAccess.file_exists(SETTINGS_PATH), "nothing is written while it is tested")
	screen.free()


func test_a_tab_of_the_settings_can_be_filled_from_outside() -> void:
	var settings := _settings()
	settings.declare("sound", "music", 0.8, 0.0, 1.0)
	settings.declare("sound", "mute", false)
	SettingsScreen.set_tab(SettingsScreen.SOUND, func(page: SettingsPage) -> void:
			page.add_slider("Music", "sound", "music", 0.0, 1.0)
			page.add_toggle("Mute", "sound", "mute"))
	var screen := SettingsScreen.new()
	screen.settings = settings
	screen.ensure_built()
	var sound := screen.pages[SettingsScreen.tab_names().find(SettingsScreen.SOUND)]
	check(sound.controls.size() == 2, "the page holds what the function put there")
	# A slider that is not on the screen keeps quiet about its value, so the
	# signal a drag would send is sent by hand.
	(sound.controls[0] as HSlider).value_changed.emit(0.25)
	check_near(settings.value("sound", "music"), 0.25, 0.0001, "the slider sets its setting")
	(sound.controls[1] as CheckButton).button_pressed = true
	check(settings.value("sound", "mute") == true, "and the switch its own")
	settings.set_value("sound", "music", 0.6)
	check_near((sound.controls[0] as HSlider).value, 0.6, 0.0001,
			"a setting changed elsewhere moves the slider")
	Ui.show_tab(screen.tabs, 1)
	check(Ui.focusable(screen).has(sound.controls[0]) and Ui.focusable(screen).has(
			sound.controls[1]), "its controls can take the focus")
	check(_stranded(screen).is_empty(), "and its controls can be reached: %s" % [_stranded(screen)])
	check(screen.first_focus() == sound.controls[0], "the focus starts on the first of them")
	screen.free()
	SettingsScreen.set_tab(SettingsScreen.SOUND, Callable())
	var emptied := SettingsScreen.new()
	emptied.settings = settings
	emptied.ensure_built()
	check(emptied.pages[1].controls.size() == GameSettings.VOLUMES.size(),
			"taking the function away gives the tab back")
	emptied.free()


func test_the_pause_menu_offers_a_restart_only_where_it_is_allowed() -> void:
	var free_match := PauseMenu.new()
	free_match.ensure_built()
	var watched := PauseMenu.new()
	watched.restart_allowed = false
	watched.ensure_built()
	var names: Array[Array] = [[], []]
	var menus: Array[PauseMenu] = [free_match, watched]
	for i in 2:
		for control in menus[i].buttons:
			names[i].append((control as Button).text)
	check(names[0] == ["Back to the match", "Start again", "Controls", "Settings",
			PauseMenu.LEAVE], "a match for fun: %s" % [names[0]])
	check(names[1] == ["Back to the match", "Controls", "Settings", PauseMenu.LEAVE],
			"a match somebody waits for: %s" % [names[1]])
	var heard: Array[String] = []
	free_match.leave_chosen.connect(func() -> void: heard.append("leave"))
	free_match.restart_chosen.connect(func() -> void: heard.append("restart"))
	free_match.closed.connect(func() -> void: heard.append("resume"))
	free_match.leave.pressed.emit()
	check(heard.is_empty() and free_match.leave.text == PauseMenu.LEAVE_SURE,
			"giving up asks once more")
	free_match.leave.pressed.emit()
	(free_match.buttons[1] as Button).pressed.emit()
	(free_match.buttons[0] as Button).pressed.emit()
	check(heard == ["leave", "restart", "resume"], "and then each button says its piece")
	free_match.free()
	watched.free()


func test_a_match_from_the_interface_may_be_started_again() -> void:
	var database := TeamDatabase.new()
	var friendly := MatchSetup.new(database.teams[0], database.teams[1])
	var cup_tie := MatchSetup.new(database.teams[2], database.teams[3])
	var called: Array[int] = []
	var layer := PauseLayer.new(friendly, func() -> void: called.append(1))
	Ui.play_match(friendly)
	check(Ui.is_casual(friendly) and layer.can_restart(), "a quick match may")
	Ui.play_match(cup_tie, "res://ui/start.tscn", false)
	check(not Ui.is_casual(cup_tie) and not Ui.is_casual(friendly),
			"one that somebody else waits for is not marked as such")
	var bare := PauseLayer.new()
	check(not bare.can_restart(), "and without a way to restart there is none")
	check(not layer.is_paused(), "a match starts unpaused")
	layer.free()
	bare.free()


func test_a_sound_is_asked_for_where_one_belongs() -> void:
	var heard: Array[StringName] = []
	Ui.sound_player = func(sound: StringName) -> void: heard.append(sound)
	var chooser := UiChooser.new(["a", "b"], 0)
	chooser.step(1)
	var screen := ControlsScreen.new()
	screen.ensure_built()
	screen.back()
	Ui.play_match(MatchSetup.friendly(TeamDatabase.new()))
	Ui.sound_player = Callable()
	chooser.step(1)
	Ui.play(&"move")
	check(heard == [&"change", &"back", &"kick_off"],
			"changing a value, leaving a screen and kicking off each ask for theirs (%s)" % [heard])
	chooser.free()
	screen.free()


func test_the_theme_has_what_the_screens_ask_for() -> void:
	var theme := UiTheme.build()
	var screens := _screens()
	var kinds := {}
	for screen in screens:
		var nodes: Array[Node] = []
		_every_node(screen, nodes)
		for node in nodes:
			if node is Control and (node as Control).theme_type_variation != &"":
				kinds[(node as Control).theme_type_variation] = node.get_class()
	check(kinds.size() >= 8, "the screens use the theme's kinds of control (%d)" % kinds.size())
	for kind: StringName in kinds:
		var base := theme.get_type_variation_base(kind)
		check(base != &"" and ClassDB.is_parent_class(kinds[kind], base),
				"\"%s\" on a %s is a kind the theme knows" % [kind, kinds[kind]])
	_free(screens)
	var styles := {
		&"Button": [&"normal", &"hover", &"pressed", &"disabled", &"focus"],
		&"OptionButton": [&"normal", &"hover", &"pressed", &"disabled", &"focus"],
		&"CheckButton": [&"normal", &"hover", &"pressed", &"disabled", &"focus"],
		&"LineEdit": [&"normal", &"focus", &"read_only"],
		&"HSlider": [&"slider", &"grabber_area", &"grabber_area_highlight"],
		&"VScrollBar": [&"scroll", &"scroll_focus", &"grabber", &"grabber_highlight",
				&"grabber_pressed"],
		&"HScrollBar": [&"scroll", &"grabber"],
		&"TabContainer": [&"tab_selected", &"tab_unselected", &"tab_hovered", &"tab_focus",
				&"panel"],
		&"TabBar": [&"tab_selected", &"tab_unselected", &"tab_focus"],
		&"PanelContainer": [&"panel"], &"Panel": [&"panel"], &"TooltipPanel": [&"panel"],
		&"PopupMenu": [&"panel", &"hover"], &"ProgressBar": [&"background", &"fill"],
		UiTheme.ROW: [&"panel"], UiTheme.ROW_FOCUS: [&"panel"], UiTheme.CARD: [&"panel"],
		UiTheme.SIGN: [&"panel"], UiTheme.MENU_ENTRY: [&"normal", &"focus"],
		UiTheme.PRIMARY: [&"normal", &"focus"], UiTheme.DANGER: [&"normal", &"focus"]}
	for type: StringName in styles:
		for style: StringName in styles[type]:
			check(theme.has_stylebox(style, type), "the theme draws \"%s\" of %s" % [style, type])
	var icons := {&"CheckButton": [&"checked", &"unchecked", &"checked_disabled"],
		&"CheckBox": [&"checked", &"unchecked", &"radio_checked", &"radio_unchecked"],
		&"HSlider": [&"grabber", &"grabber_highlight"], &"OptionButton": [&"arrow"]}
	for type: StringName in icons:
		for icon: StringName in icons[type]:
			check(theme.has_icon(icon, type) and theme.get_icon(icon, type).get_width() > 0,
					"the theme has the picture \"%s\" of %s" % [icon, type])
	for kind: StringName in [UiTheme.DIM, UiTheme.SMALL, UiTheme.CAPTION, UiTheme.STRONG,
			UiTheme.HEADING, UiTheme.TITLE, UiTheme.SCORE, UiTheme.ON_SIGN, &"TooltipLabel"]:
		check(theme.has_font_size(&"font_size", kind) and theme.has_color(&"font_color", kind),
				"labels of the kind \"%s\" have a size and a colour" % kind)
	check(theme.default_font != null and theme.default_font_size >= 18,
			"running text is large enough to read from the sofa")


func test_the_colours_can_be_read() -> void:
	check(_contrast(UiTheme.CHALK, UiTheme.ASPHALT) >= 7.0, "chalk on asphalt")
	check(_contrast(UiTheme.CHALK, UiTheme.KERB) >= 7.0, "chalk on a button")
	check(_contrast(UiTheme.DUST, UiTheme.ASPHALT) >= 4.5, "small print on asphalt")
	check(_contrast(UiTheme.DUST, UiTheme.KERB) >= 4.5, "small print on a card")
	check(_contrast(UiTheme.TAR, UiTheme.accent) >= 7.0, "the text of whatever has the focus")
	check(_contrast(UiTheme.accent, UiTheme.ASPHALT) >= 7.0, "the focus against the ground")
	check(_contrast(UiTheme.accent, UiTheme.KERB) >= 4.5, "the focus against what has none")
	check(_contrast(UiTheme.TAR, UiTheme.CHALK) >= 7.0, "the main button")
	var theme := UiTheme.build()
	var lit := theme.get_stylebox(&"focus", &"Button") as StyleBoxFlat
	var plain := theme.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	check(lit != null and lit.draw_center and lit.bg_color == UiTheme.accent,
			"a button with the focus is filled with the loud colour")
	check(lit.bg_color != plain.bg_color and theme.get_color(&"font_focus_color", &"Button")
			!= theme.get_color(&"font_color", &"Button"), "and its text changes with it")
	var row := theme.get_stylebox(&"panel", UiTheme.ROW_FOCUS) as StyleBoxFlat
	check(row.border_color == UiTheme.accent and row.border_width_left >= 6,
			"a line of a form with the focus is framed in it")


func test_the_credits_say_what_has_to_be_said() -> void:
	var screen := CreditsScreen.new()
	screen.ensure_built()
	var about := screen.texts[0].plain
	var licences := screen.texts[1].plain
	var engine := screen.texts[2].plain
	check(about.contains("unofficial") and about.contains("Xenoage Software")
			and about.contains("not affiliated"), "where the game comes from, and that it is "
			+ "not the original makers'")
	check(about.contains("Copyright © 2006 by Xenoage Software"), "the original's copyright")
	check(licences.contains("GNU General Public License, version 2 or (at your option) any "
			+ "later version"), "the licence of the code")
	check(licences.contains("CC BY-SA 4.0"), "the licence of the artwork")
	check(engine.contains(Engine.get_license_text().strip_edges()), "the engine's licence")
	var components := Engine.get_copyright_info()
	check(components.size() > 5 and engine.contains(str(components[1]["name"]))
			and engine.contains(str(components[components.size() - 1]["name"])),
			"and the notices of what is built into the engine")
	for licence: String in Engine.get_license_info():
		check(engine.contains(licence), "the text of the licence %s" % licence)
	screen.free()


func test_the_logo_is_made_of_shapes() -> void:
	for file: String in ["logo.svg", "logo_mono.svg", "icon.svg"]:
		var source := FileAccess.get_file_as_string("res://art/" + file)
		check(source.contains("<path") and not source.contains("<text"),
				"%s is drawn with paths and has no text in it" % file)
		check(ResourceLoader.exists("res://art/" + file), "%s is known to the engine" % file)
	check(ProjectSettings.get_setting("application/config/icon") == "res://art/icon.svg",
			"the icon is the project's")
	check(FileAccess.file_exists("res://art/README.md"), "the artwork says what licence it has")


func test_the_game_starts_in_the_menu() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == Ui.START,
			"the first scene is the main menu")
	for scene: String in [Ui.START, Ui.QUICK_MATCH, Ui.RESULT, Ui.MATCH]:
		check(ResourceLoader.exists(scene), "%s is there" % scene)
	check(Ui.version() == str(ProjectSettings.get_setting("application/config/version"))
			and Ui.version() != "", "the menu shows the version of the project settings")
