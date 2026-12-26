# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The interface, as far as it can be tested without a window: the settings
## file, that every screen can be built and walked through with the keyboard,
## what the screens make of what they are given, and the theme.

const SETTINGS_PATH := "user://test_interface_settings.cfg"


func _settings() -> GameSettings:
	var settings := GameSettings.new()
	settings.path = SETTINGS_PATH
	_remove_settings_file()
	return settings


func _remove_settings_file() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))


## Every screen there is, built but not shown.
func _screens() -> Array[UiScreen]:
	QuickMatchScreen.remembered = {}
	var settings := SettingsScreen.new()
	settings.settings = GameSettings.new()
	var pause := PauseMenu.new()
	var watched := PauseMenu.new()
	watched.restart_allowed = false
	var screens: Array[UiScreen] = [MainMenu.new(), QuickMatchScreen.new(), ResultScreen.new(),
			settings, CreditsScreen.new(), ControlsScreen.new(), pause, watched]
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
	for entry in menu.entries:
		expected.append(entry[0])
	menu.entries.insert(1, ["Somewhere", "res://ui/somewhere.tscn"])
	expected.insert(1, "Somewhere")
	menu.ensure_built()
	var names: Array[String] = []
	for control in Ui.focusable(menu):
		names.append((control as Button).text)
	check(names == expected and names[0] == "Quick match" and names[-1] == "Quit",
			"one line more in the list is one entry more (%s)" % [names])
	check(menu.first_focus() == menu.entry_button("Quick match"), "the focus starts at the top")
	check(_stranded(menu).is_empty(), "the new entry can be reached")
	var rows := ceili(names.size() / 2.0)
	var top := menu.entry_button(names[0])
	var beside := menu.entry_button(names[rows])
	check(top.get_node(top.focus_neighbor_right) == beside
			and beside.get_node(beside.focus_neighbor_left) == top,
			"a long menu has two columns, and right and left lead across")
	Ui.wanted_scene = ""
	menu.entry_button("Somewhere").pressed.emit()
	check(Ui.wanted_scene == "res://ui/somewhere.tscn", "an entry with a scene leads there")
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
	screen.home.index = 5
	screen.away.index = 11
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
			"and the five who start")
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
	check(display.controls.size() == 4, "the display tab has four settings")
	(display.controls[0] as CheckButton).button_pressed = true
	check(settings.value("display", "fullscreen") == true, "the first switch is full screen")
	(display.controls[1] as CheckButton).button_pressed = false
	check(settings.value("display", "vsync") == false, "the second is v-sync")
	(display.controls[2] as UiChooser).step(2)
	check(settings.value("display", "max_fps") == 60, "the frame rate goes up in steps")
	(display.controls[3] as UiChooser).step(1)
	check(is_equal_approx(settings.value("display", "ui_scale"), 1.1), "and so does the size")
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
	check(_contrast(UiTheme.TAR, UiTheme.SIGNAL) >= 7.0, "the text of whatever has the focus")
	check(_contrast(UiTheme.SIGNAL, UiTheme.ASPHALT) >= 7.0, "the focus against the ground")
	check(_contrast(UiTheme.SIGNAL, UiTheme.KERB) >= 4.5, "the focus against what has none")
	check(_contrast(UiTheme.TAR, UiTheme.CHALK) >= 7.0, "the main button")
	var theme := UiTheme.build()
	var lit := theme.get_stylebox(&"focus", &"Button") as StyleBoxFlat
	var plain := theme.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	check(lit != null and lit.draw_center and lit.bg_color == UiTheme.SIGNAL,
			"a button with the focus is filled with the loud colour")
	check(lit.bg_color != plain.bg_color and theme.get_color(&"font_focus_color", &"Button")
			!= theme.get_color(&"font_color", &"Button"), "and its text changes with it")
	var row := theme.get_stylebox(&"panel", UiTheme.ROW_FOCUS) as StyleBoxFlat
	check(row.border_color == UiTheme.SIGNAL and row.border_width_left >= 6,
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
