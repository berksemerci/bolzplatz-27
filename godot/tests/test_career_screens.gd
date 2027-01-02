# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The screens of a career, as far as they can be tested without a window:
## setting one up, finding it again, the squad, the club and every step of
## the summer, each of them walked through with the keyboard; a whole season
## and its summer played through the screens; a match of the pitch that
## counts for a career; and going on after the game was closed at any step.

## The sheets a career adds to those of a season.
const SQUAD := 5
const CLUB := 6
const OWN := "canalside-otters"
## Where these tests keep careers. Those of the game are elsewhere.
const FOLDER := "user://test_career_screens"
const NAME := "Canalside for ever"
const STEPS: Array[Career.Stage] = [
	Career.Stage.SUMMARY, Career.Stage.DEVELOPMENT, Career.Stage.RETIREMENTS,
	Career.Stage.NEWCOMERS, Career.Stage.OFFERS]
## The place of a forward who starts.
const FORWARD := 4


func _clean_up() -> void:
	var folder := DirAccess.open(FOLDER)
	if folder != null:
		for file in folder.get_files():
			folder.remove(file)
		DirAccess.remove_absolute(FOLDER)
	SeasonSession.current = null
	SeasonStartScreen.remembered = {}
	CareerStartScreen.remembered_name = ""


## A store with an empty folder of its own.
func _store() -> CareerStore:
	_clean_up()
	return _same_store()


func _same_store() -> CareerStore:
	var store := CareerStore.new()
	store.folder = FOLDER
	return store


func _career(seed_value := 5, own := OWN) -> Career:
	return Career.create(SeasonStartScreen.teams_for_a_season(TeamDatabase.new()), own,
			seed_value, NAME)


## Plays a career on with quick results until matchday `day` is next, or to
## the end of its season.
func _play_to(career: Career, day := 1000) -> void:
	while career.due() == Career.Stage.SEASON and career.season.day < day:
		if career.season.awaits_result():
			career.record_result(career.quick_result())
		career.finish_matchday()


## A career at this step of the summer after its first season.
func _summer(stage: Career.Stage, seed_value := 5) -> Career:
	var career := _career(seed_value)
	_play_to(career)
	while career.due() != stage and career.due() != Career.Stage.SEASON:
		career.advance()
	return career


## The first of many careers at this step of the summer for which `wanted`
## returns true.
func _summer_with(stage: Career.Stage, wanted: Callable) -> Career:
	for seed_value in range(1, 80):
		var career := _summer(stage, seed_value)
		if wanted.call(career):
			return career
	return null


## A session of a career that is not saved, or saved in `store`.
func _session(career: Career, store: CareerStore = null) -> CareerSession:
	return CareerSession.new(career, store)


func _text(career: Career) -> String:
	return JSON.stringify(career.to_dict())


func _hub(session: SeasonSession, sheet := 0) -> SeasonHubScreen:
	var hub := SeasonHubScreen.new()
	hub.session = session
	hub.ensure_built()
	hub.show_sheet(sheet)
	return hub


func _summer_screen(session: CareerSession) -> SummerScreen:
	var screen := SummerScreen.new(session)
	screen.ensure_built()
	return screen


func _start(store: CareerStore, database: TeamDatabase = null) -> CareerStartScreen:
	var screen := CareerStartScreen.new()
	screen.careers = store
	screen.database = database if database != null else TeamDatabase.new()
	screen.ensure_built()
	return screen


func _names(people: Array[CareerPlayer]) -> Array[String]:
	var names: Array[String] = []
	for member in people:
		names.append(member.data.name)
	return names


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


## Checks that a screen has been built, that the focus has somewhere to
## start and that everything on it can be got to from there.
func _check_walkable(screen: UiScreen, what: String) -> void:
	screen.ensure_built()
	var first := screen.first_focus()
	check(first != null and first.focus_mode == Control.FOCUS_ALL
			and Ui.focusable(screen).has(first), "%s: the focus has somewhere to start" % what)
	var stranded := _stranded(screen)
	check(stranded.is_empty(), "%s: everything can be reached with the keyboard (%s)" % [
			what, stranded])


## Gives an answer to the question that lies over a screen.
func _answer(screen: UiScreen, index: int) -> bool:
	var question := screen.above() as QuestionScreen
	check(question != null, "a question is asked")
	if question == null:
		return false
	question.ensure_built()
	question.answer(index)
	return true


## A press of accept, and a click, as they come from the hardware.
func _press() -> InputEvent:
	var press := InputEventAction.new()
	press.action = &"ui_accept"
	press.pressed = true
	return press


func _click() -> InputEvent:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	return click


## Checks that neither a press nor a click counts on what has just come up,
## and that both do a moment later.
func _check_no_double(screen: UiScreen, what: String) -> void:
	var shield := screen.shield
	check(shield != null and shield.refuses(_press()) and shield.refuses(_click()),
			"%s: the second half of a double press does not count" % what)
	if shield == null:
		return
	for frame in roundi((PressGuard.MENU_SECONDS + 0.05) * 60.0):
		shield.guard.step(1.0 / 60.0, false)
	check(not shield.refuses(_press()) and not shield.refuses(_click()),
			"%s: a press after a moment does, at once" % what)


func test_the_main_menu_leads_to_the_career() -> void:
	var menu := MainMenu.new()
	menu.ensure_built()
	check(menu.entries[0][0] == "Career" and menu.entries[1][0] == "Quick match",
			"Career comes first, before Quick match")
	Ui.wanted_scene = ""
	menu.entry_button("Career").pressed.emit()
	check(Ui.wanted_scene == Ui.CAREER, "and leads to the screen of the career")
	menu.free()
	var packed: PackedScene = load(Ui.CAREER)
	var screen: Node = packed.instantiate() if packed != null else null
	check(screen is CareerStartScreen, "which is the scene of that screen")
	if screen != null:
		screen.free()


func test_the_careers_of_the_game_are_kept_elsewhere() -> void:
	check(CareerStore.new().folder == CareerStore.default_folder
			and CareerStore.default_folder != FOLDER,
			"these tests keep their careers in a folder of their own")


func test_a_new_career_is_set_up_and_saved() -> void:
	var store := _store()
	var screen := _start(store)
	_check_walkable(screen, "a new career")
	check(screen.is_setting_up() and screen.rows.is_empty(), "without careers, a new one")
	check(screen.board.tiles.size() == 32 and screen.first_focus() == screen.board.tiles[0]
			and screen.chosen_team() != null, "there are thirty-two teams, and one is picked")
	check(not screen.fresh.visible and not screen.delete_button.visible,
			"there is nothing to delete yet")
	check(screen.name_field.text == screen.chosen_team().name,
			"the career is named after the team")
	check(screen.board.captions.is_empty() and screen.board.tiles.all(
			func(shown: TeamTile) -> bool: return not shown.rated),
			"without divisions and ratings, as all of them start equal")
	check("\n".join(_texts(screen)).contains("Every career starts in the Third Division"),
			"which the screen says")
	var tile := screen.board.tiles[9]
	tile.button_pressed = true
	check(screen.card.tag.text == "Your team  ·  Third Division" and screen.card.rating.text
			== str(roundi(Career.beginner(tile.team, screen.entrants).rating() * 100.0)),
			"the card shows the team as it will begin (%s)" % screen.card.tag.text)
	check(screen.chosen_team() == tile.team and screen.card.title.text == tile.team.name
			and screen.name_field.text == tile.team.name,
			"another team is picked, shown, and gives its name")
	screen.name_field.take("  My own name ")
	screen.board.tiles[3].button_pressed = true
	check(screen.name_field.text == "  My own name ", "a name of one's own stays")
	screen.name_field.take(" ")
	Ui.wanted_scene = ""
	screen.go_on()
	check(Ui.wanted_scene == "" and screen.hint.text == CareerStartScreen.NO_NAME
			and store.list().is_empty(),
			"a career without a name does not begin")
	screen.name_field.take("  My own name ")
	check(screen.hint.text == screen.keys(), "with one, nothing is wrong")
	screen.half.step(1)
	screen.level.step(-1)
	var half: float = QuickMatchScreen.HALF_SECONDS[screen.half.index]
	screen.go_on()
	var session := SeasonSession.current as CareerSession
	check(Ui.wanted_scene == Ui.SEASON_HUB and session != null, "Begin leads to the hub")
	if session == null:
		return
	var own := screen.board.tiles[3].team.id
	check(session.career.own_id == own and session.season == session.career.season
			and session.season.day == 0 and session.career.name == "My own name",
			"with a new career of the team that was picked")
	check(session.half_seconds == half
			and session.level == QuickMatchScreen.NORMAL_LEVEL - 1,
			"played as long and against as good a computer as chosen")
	var setup := session.make_setup()
	check(setup == null or (setup.half_seconds == half
			and setup.levels.has(QuickMatchScreen.NORMAL_LEVEL - 1)), "and so is its first match")
	var saved := _same_store().load_career("My own name")
	check(saved != null and _text(saved) == _text(session.career) and saved.half_seconds == half
			and saved.level == QuickMatchScreen.NORMAL_LEVEL - 1, "it is saved at once")
	screen.free()
	_clean_up()


func test_a_name_belongs_to_one_career() -> void:
	var store := _store()
	var career := _career()
	career.name = "Harbour Herons"
	store.save_career(career)
	var screen := _start(store)
	screen.show_new_season()
	var herons := screen.board.tile_of("harbour-herons")
	herons.button_pressed = true
	check(screen.name_field.text == "Harbour Herons 2",
			"a second career of a team gets a number (%s)" % screen.name_field.text)
	screen.name_field.take("Harbour Herons")
	check(screen.hint.text == CareerStartScreen.NAME_TAKEN, "a name that is taken is named")
	Ui.wanted_scene = ""
	screen.go_on()
	check(Ui.wanted_scene == "" and store.list().size() == 1
			and _text(store.load_career("Harbour Herons")) == _text(career),
			"and no career is begun over another one")
	screen.back()
	check(not screen.is_setting_up() and Ui.wanted_scene == "",
			"Escape leads back to the list of careers")
	screen.back()
	check(Ui.wanted_scene == Ui.START, "and from there to the main menu")
	screen.free()
	_clean_up()


func test_saved_careers_are_listed_and_continued() -> void:
	var store := _store()
	var first := _career()
	_play_to(first, 7)
	var second := _summer(Career.Stage.NEWCOMERS)
	second.name = "In the summer"
	second.half_seconds = 300.0
	second.level = 4
	store.save_career(first)
	store.save_career(second)
	var screen := _start(store)
	_check_walkable(screen, "the saved careers")
	check(not screen.is_setting_up() and screen.rows.size() == 2, "both careers are listed")
	check(screen.first_focus() is CareerRow and (screen.first_focus() as CareerRow).current,
			"the focus starts on the one that is chosen")
	screen.select(NAME)
	check(screen.current.name == NAME and screen.current.season.day == 7, "one is chosen")
	check(screen.saved_lines[0] == "Season 1  ·  matchday 8 of 19"
			and screen.saved_lines.has("Target: %s" % CareerText.lower(first.target["text"])),
			"and the card says where it stands (%s)" % [screen.saved_lines])
	screen.select("In the summer")
	check(screen.saved_lines.has("Summer: newcomers")
			and screen.saved_lines[-1] == "A half lasts 5:00  ·  computer: expert",
			"also in the summer, and how it is played (%s)" % [screen.saved_lines])
	for row in screen.rows:
		check(row.current == (row.career_name == "In the summer"), "only that one is marked")
		if row.career_name == "In the summer":
			check(row.where.text == "Canalside Otters  ·  season 1, summer",
					"its row says the same (%s)" % row.where.text)
			Ui.wanted_scene = ""
			row.pressed.emit()
	var session := SeasonSession.current as CareerSession
	check(Ui.wanted_scene == Ui.SEASON_HUB and session != null
			and session.career.name == "In the summer", "pressing it again goes on with it")
	check(session != null and session.half_seconds == 300.0 and session.level == 4
			and session.store == store, "as it was played before")
	screen.free()
	_clean_up()


func test_a_career_is_deleted_only_after_asking() -> void:
	var store := _store()
	var first := _career()
	var second := _career()
	second.name = "Another"
	store.save_career(first)
	store.save_career(second)
	var screen := _start(store)
	screen.select("Another")
	screen.delete_current()
	_check_walkable(screen.above(), "the question about deleting")
	check((screen.above() as QuestionScreen).question == "Delete Another?", "it names the career")
	_answer(screen, 1)
	check(store.has("Another") and screen.rows.size() == 2, "kept, it is still there")
	screen.delete_current()
	_answer(screen, 0)
	check(not store.has("Another") and store.has(NAME) and screen.rows.size() == 1
			and screen.current.name == NAME, "deleted, it is gone and the other one is chosen")
	_check_walkable(screen, "the list after deleting")
	screen.delete_current()
	_answer(screen, 0)
	check(store.list().is_empty() and screen.is_setting_up(),
			"after the last one there is only a new career to begin")
	_check_walkable(screen, "the screen after deleting everything")
	screen.free()
	_clean_up()


func test_a_file_that_cannot_be_read_does_no_harm() -> void:
	var store := _store()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var whole := JSON.stringify(_career().to_dict())
	for part: Array in [["cut.json", whole.left(whole.length() / 2)], ["empty.json", ""]]:
		var file := FileAccess.open(FOLDER.path_join(part[0]), FileAccess.WRITE)
		file.store_string(part[1])
		file.close()
	var screen := _start(store)
	_check_walkable(screen, "a folder with nothing but damage")
	check(screen.is_setting_up(), "damaged files are no careers")
	check(screen.hint.text.begins_with("2 files"),
			"and the screen says that there are such files (%s)" % screen.hint.text)
	screen.free()
	store.save_career(_career())
	screen = _start(store)
	_check_walkable(screen, "a folder with damaged files")
	check(not screen.hint.text.begins_with("2 files"), "which it does in one place")
	check(screen.rows.size() == 1 and screen._unreadable.visible
			and screen._unreadable.text.begins_with("2 files"),
			"next to a career, the screen says that there are such files")
	# The file is lost while the career is on the screen, and lost for good
	# while it is being played.
	DirAccess.remove_absolute(FOLDER.path_join("career-canalside-for-ever.json"))
	screen.go_on()
	var session := SeasonSession.current as CareerSession
	check(session != null and session.quick_result() != null and session.problem == ""
			and store.has(NAME), "a career whose file is gone is written again")
	screen.free()
	screen = _start(_same_store())
	DirAccess.remove_absolute(FOLDER.path_join("career-canalside-for-ever.json"))
	screen._read.clear()
	screen.select(NAME)
	check(screen.current == null and screen.go.disabled, "one that cannot be read is not opened")
	screen.free()
	_clean_up()


func test_careers_with_two_divisions_are_refused_and_kept() -> void:
	var store := _store()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var old := _career().to_dict()
	old["version"] = 1
	old["season"]["divisions"] = old["season"]["divisions"].slice(0, 2)
	var text := JSON.stringify(old)
	var file := FileAccess.open(FOLDER.path_join("old.json"), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var screen := _start(store)
	_check_walkable(screen, "a folder with an old career")
	check(store.outdated == 1 and store.passed_over == 1 and screen.is_setting_up()
			and screen.hint.text == "1 career of an earlier version, with two divisions, "
			+ "cannot go on and is left alone.", "the screen says so (%s)" % screen.hint.text)
	screen.free()
	file = FileAccess.open(FOLDER.path_join("cut.json"), FileAccess.WRITE)
	file.store_string(text.left(300))
	file.close()
	screen = _start(store)
	check(store.outdated == 1 and store.passed_over == 2
			and screen.unread_text().contains("1 career of an earlier version")
			and screen.unread_text().contains("1 file in the folder"),
			"and tells it from one that is damaged (%s)" % screen.unread_text())
	check(FileAccess.get_file_as_string(FOLDER.path_join("old.json")) == text,
			"the file stays as it is")
	screen.free()
	_clean_up()


func test_a_career_that_cannot_be_saved_says_so() -> void:
	var store := _store()
	var career := _career()
	# Without a name there is no file to save it in.
	career.name = ""
	var session := _session(career, store)
	var hub := _hub(session)
	check(session.problem == "" and hub.hint.text != "",
			"before anything is saved, nothing is wrong")
	hub.play_quick()
	check(session.problem != "" and hub.hint.text == session.problem,
			"the hub says that the career was not saved (%s)" % hub.hint.text)
	for sheet in hub.bar.get_child_count():
		hub.show_sheet(sheet)
		check(hub.hint.text == session.problem, "on sheet %d too" % sheet)
	career.name = NAME
	hub.above().close()
	hub.play_quick()
	check(session.problem == "" and hub.hint.text != "" and store.has(NAME),
			"and not any more once it was saved")
	hub.free()
	_clean_up()


func test_a_career_that_cannot_be_deleted_is_still_listed() -> void:
	var store := _store()
	store.save_career(_career())
	var screen := _start(store)
	# On Windows another program that has the file open keeps it there.
	var other := FileAccess.open(FOLDER.path_join(store.list()[0]["file"]), FileAccess.READ)
	screen.delete_current()
	_answer(screen, 0)
	other.close()
	if store.has(NAME):
		check(screen.rows.size() == 1 and screen.hint.text == CareerStartScreen.NOT_DELETED,
				"what could not be deleted is still there, and the screen says so")
		screen.delete_current()
		_answer(screen, 0)
	check(not store.has(NAME) and screen.is_setting_up()
			and screen.hint.text != CareerStartScreen.NOT_DELETED, "then it is gone")
	screen.free()
	_clean_up()


func test_teams_somebody_made_take_part_if_they_keep_to_the_budget() -> void:
	var database := TeamDatabase.new()
	var usual := SeasonStartScreen.teams_for_a_season(database)
	check(usual.size() == 32 and CareerStartScreen.left_out(database).is_empty(),
			"a career has the thirty-two teams of the game")
	var weakest := usual[-1]
	var made := TeamData.from_dict(weakest.to_dict())
	made.id = "made-by-hand"
	made.name = "Made By Hand"
	made.built_in = false
	var dream := TeamData.from_dict(weakest.to_dict())
	dream.id = "dream-team"
	dream.name = "Dream Team"
	dream.built_in = false
	dream.unlimited = true
	var stand_in := TeamData.from_dict(database.find(OWN).to_dict())
	stand_in.name = "Stand In"
	stand_in.built_in = false
	stand_in.unlimited = true
	database.teams.append_array([made, dream])
	database.teams[database.teams.find(database.find(OWN))] = stand_in
	var teams := SeasonStartScreen.teams_for_a_season(database)
	var ids := {}
	for team in teams:
		ids[team.id] = team
	check(teams.size() == 32 and ids.size() == 32, "there are always thirty-two")
	check(ids.get("made-by-hand") == made and not ids.has(weakest.id),
			"a team that keeps to the budget takes the place of the weakest")
	check(not ids.has("dream-team"), "one that does not is left out")
	check(ids.has(OWN) and ids[OWN].built_in, "and does not keep out the team it stands in for")
	check(Career.create(teams, "made-by-hand", 1, "Mine") != null, "a career can begin with it")
	var screen := _start(_store(), database)
	_check_walkable(screen, "a new career with teams somebody made")
	check(screen._absent_note.visible and screen._absent_note.text.contains("Dream Team")
			and screen._absent_note.text.contains("Stand In")
			and not screen._absent_note.text.contains("Made By Hand"),
			"the screen says who is left out (%s)" % screen._absent_note.text)
	screen.free()
	_clean_up()


func test_a_new_career_says_which_teams_find_no_room() -> void:
	var database := TeamDatabase.new()
	for i in 34:
		var made := TeamData.from_dict(database.teams[8 + i % 8].to_dict())
		made.id = "made-%d" % i
		made.name = "Made %d" % i
		made.built_in = false
		made.unlimited = i == 0
		database.teams.append(made)
	var screen := _start(_store(), database)
	var names := SeasonStartScreen.crowded_out(database)
	check(names.size() == 1 and not names.has("Made 0"), "one team too many (%s)" % names)
	for text: String in [screen._absent_note.text, screen.absent_teams(true)]:
		check(text.contains(names[0]) and text.contains("Made 0"),
				"the screen names it, and the one that is over the budget (%s)" % text)
	check(_texts(screen).has("Career name"), "the name asked for is that of the career")
	screen.free()
	_clean_up()


func test_every_screen_of_a_career_can_be_built_and_walked() -> void:
	var careers := {"a new career": _career(), "a career in its season": _career(),
			"a career in its third season": _career(), "a career nobody plays": _career(5, "")}
	_play_to(careers["a career in its season"], 7)
	var third: Career = careers["a career in its third season"]
	for i in 2:
		_play_to(third)
		third.finish_summer()
	_play_to(third, 3)
	for stage in STEPS:
		careers["the summer, %s" % Career.stage_title(stage).to_lower()] = _summer(stage)
	for stage in STEPS:
		var watched := _career(3, "")
		_play_to(watched)
		while watched.due() != stage:
			watched.advance()
		careers["a summer nobody plays, %s" % Career.stage_title(stage).to_lower()] = watched
	for what: String in careers:
		var career: Career = careers[what]
		var session := _session(career)
		var hub := _hub(session)
		# Whoever only watches has no ground to build up.
		var more := 2 if career.own_id == "" else 3
		check(hub.sheets.size() == SeasonHubScreen.SHEET_NAMES.size() + more
				and hub.bar.tab_count == hub.sheets.size(),
				"%s: the hub has %d sheets more" % [what, more])
		for sheet in hub.sheets.size():
			hub.show_sheet(sheet)
			check(hub.sheets[sheet].visible, "%s: sheet %d opens" % [what, sheet])
			_check_walkable(hub, "%s, sheet %d" % [what, sheet])
			if sheet == hub.sheets.size() - 1:
				var club := hub.extras[1] as CareerClubSheet
				for i in club.which.labels.size():
					club.which.step(1)
					_check_walkable(hub, "%s, list %d" % [what, i])
		hub.free()
		if career.due() != Career.Stage.SEASON:
			var review := session.review()
			_check_walkable(review, "%s: the screen of the summer" % what)
			review.free()
			check(session.is_in_review() == (career.due() != Career.Stage.SUMMARY),
					"%s: whoever is past the end of the season goes on in the summer" % what)
		else:
			check(not session.is_in_review(), "%s: there is no summer to go on with" % what)
		if career.own_id == "":
			continue
		var members := career.squad()
		var page := CareerPlayerScreen.new(career, members, 2)
		_check_walkable(page, "%s: the page of a player" % what)
		for i in members.size():
			check(page.player() == members[(2 + i) % members.size()]
					and page.title.text == page.player().data.name, "%s: player %d" % [what, i])
			page.show_player(page.at + 1)
		page.free()
		if career.due() == Career.Stage.OFFERS:
			var swap := SwapScreen.new(session)
			_check_walkable(swap, "%s: asking for a player" % what)
			swap.free()


func test_the_hub_says_how_the_target_stands() -> void:
	var career := _career()
	var session := _session(career)
	var hub := _hub(session)
	var target: String = CareerText.lower(career.target["text"])
	check(hub.note.visible and hub.note.text.begins_with("Target: %s" % target)
			and session.course() == 0, "before the first match there is only the target (%s)"
			% hub.note.text)
	hub.play_quick()
	var place := career.season.own_league().position_of(OWN)
	var wanted: int = career.target["position"]
	check(hub.note.text.contains("now %s" % Season.ordinal(place))
			and hub.note.text.contains("on course" if place <= wanted else "short")
			and session.course() == (1 if place <= wanted else -1),
			"after it also the place (%s)" % hub.note.text)
	hub.free()
	var plain := _hub(SeasonSession.new(career.season))
	check(not plain.note.visible and plain.extras.is_empty()
			and plain.sheets.size() == SeasonHubScreen.SHEET_NAMES.size(),
			"a season that is no career has neither a target nor more sheets")
	plain.free()


func test_the_squad_shows_who_can_do_what() -> void:
	var career := _career()
	for i in 2:
		_play_to(career)
		career.finish_summer()
	_play_to(career, 5)
	var session := _session(career)
	var hub := _hub(session, SQUAD)
	var sheet := hub.extras[0] as CareerSquadSheet
	var members := career.squad()
	check(sheet.rows.size() == TeamDatabase.SQUAD_SIZE and members.size() == sheet.rows.size(),
			"there are nine players")
	for place in members.size():
		var member := members[place]
		var row := sheet.rows[place]
		check(row.member == member and row.title.text == member.data.name
				and row.age.text == str(member.age)
				and row.figure.text == CareerText.points(member.rating()),
				"place %d: his name, his age and how good he is" % place)
		check(row.season.text == CareerSquadRow.tally(member.season_matches, member.season_goals)
				and row.career.text == CareerSquadRow.tally(member.matches, member.goals)
				and row.change.text == CareerText.change(member.rating_change()),
				"place %d: what he has played and how he changed" % place)
		check((row.tag.text == "new") == (member.joined == career.season.number),
				"place %d: whether he is new" % place)
	check(sheet.view.six.size() == MatchSim.TEAM_SIZE and sheet.view.six[0]["keeper"],
			"six stand on the pitch")
	sheet.open_player(3)
	var page := hub.above() as CareerPlayerScreen
	check(page != null, "a player has a page")
	page.ensure_built()
	check(page.title.text == members[3].data.name
			and page.overall.text == CareerText.points(members[3].rating())
			and page.ratings.size() == PlayerAttributes.NAMES.size(), "with everything about him")
	page.back()
	check(hub.above() == null, "which is left again")
	hub.free()


func test_the_squad_says_what_the_best_six_would_change() -> void:
	var career := _career()
	# Two forwards play in this one, so the third is on the bench.
	career.set_formation(Formation.Kind.TWO_ONE_TWO)
	career.pick_best_six()
	var hub := _hub(_session(career), SQUAD)
	var sheet := hub.extras[0] as CareerSquadSheet
	check(sheet.best_note.text == CareerSquadSheet.BEST_ALREADY,
			"with the best six on the pitch there is nothing to do")
	var best := career.squad()
	var defender := best[1].group() == CareerPlayer.Group.DEFENDER
	var spare := MatchSim.TEAM_SIZE
	while spare < best.size() and best[spare].group() != CareerPlayer.Group.DEFENDER:
		spare += 1
	check(defender and spare < best.size(), "a defender is on the bench")
	var before := career.own_team().rating()
	career.change_places(1, spare)
	var lost := before - career.own_team().rating()
	hub.refresh()
	check(lost > 0.0 and sheet.best_note.text == CareerSquadSheet.BEST_BETTER % (lost * 100.0),
			"with another defender it says by how much (%s)" % sheet.best_note.text)
	check(career.squad()[1] == best[spare], "and leaves the six as they are")
	sheet.pick_best()
	check(sheet.best_note.text == CareerSquadSheet.BEST_ALREADY
			and career.squad().slice(0, MatchSim.TEAM_SIZE) == best.slice(0, MatchSim.TEAM_SIZE),
			"until it is asked to")
	career.change_places(1, FORWARD)
	hub.refresh()
	check(sheet.best_note.text == CareerSquadSheet.BEST_IN_PLACE,
			"a defender and a forward in each other's place are a reason too")
	for rating in PlayerAttributes.NAMES:
		best[1].data.attributes.set(rating, 0.3)
	for member in career.squad():
		if member.group() == CareerPlayer.Group.FORWARD:
			for rating in PlayerAttributes.NAMES:
				member.data.attributes.set(rating, 0.9)
	var order := Development.best_order(career.squad(), career.own_team().formation)
	var spare_forward := MatchSim.TEAM_SIZE
	while order[spare_forward].group() != CareerPlayer.Group.FORWARD:
		spare_forward += 1
	career.set_order(order)
	career.change_places(1, spare_forward)
	hub.refresh()
	check(sheet.best_note.text.begins_with("Everybody in his own position, ")
			and sheet.best_note.text.ends_with(" points less."),
			"and what it costs is said if it costs something (%s)" % sheet.best_note.text)
	hub.free()


func test_the_last_season_is_announced() -> void:
	var career := _career()
	for member in career.squad():
		member.age = 24
	career.squad()[1].age = 35
	career.squad()[6].age = 35
	var names := [career.squad()[1].data.name, career.squad()[6].data.name]
	var hub := _hub(_session(career))
	check(hub.news.plain.contains("At 35, this is the last season of %s and %s." % names),
			"the news of a new season name who plays his last one")
	hub.show_sheet(SQUAD)
	var sheet := hub.extras[0] as CareerSquadSheet
	for row in sheet.rows:
		check((row.tag.text == "last season") == names.has(row.member.data.name),
				"%s: %s" % [row.member.data.name, row.tag.text])
	hub.free()
	var page := CareerPlayerScreen.new(career, career.squad(), 1)
	page.ensure_built()
	check(Array(_texts(page)).any(func(text: String) -> bool:
			return text.contains("last season")), "his own page says it as well")
	page.free()
	_play_to(career)
	while career.due() != Career.Stage.DEVELOPMENT:
		career.advance()
	var session := _session(career)
	hub = _hub(session, SQUAD)
	sheet = hub.extras[0] as CareerSquadSheet
	for row in sheet.rows:
		check((row.tag.text == "stops") == names.has(row.member.data.name),
				"%s: %s" % [row.member.data.name, row.tag.text])
	check(hub.next_about.text.ends_with("The next step of the summer: development.")
			and not hub.next_about.text.contains("See how it ended"),
			"and the hub says what is next, not what is over (%s)" % hub.next_about.text)
	hub.free()
	career.finish_summer()
	var stopped := career.retirements().filter(
			func(entry: Dictionary) -> bool: return entry["team"] == OWN)
	var news := session.opening_news()
	check(stopped.size() == 2 and news.size() >= 2, "the next season")
	for i in stopped.size():
		check(news[i] == "%s has stopped. %s, 18, from your own youth has his place." % [
				stopped[i]["name"], stopped[i]["follower"]], news[i])
	hub = _hub(_session(_summer(Career.Stage.SUMMARY)))
	check(hub.next_about.text.contains("See how it ended"), "before that, the end can be seen")
	hub.free()


func test_two_players_change_places() -> void:
	var store := _store()
	var career := _career()
	# Two forwards play in this one, so the third is on the bench.
	career.set_formation(Formation.Kind.TWO_ONE_TWO)
	_play_to(career, 2)
	var session := _session(career, store)
	var hub := _hub(session, SQUAD)
	var sheet := hub.extras[0] as CareerSquadSheet
	var before := career.squad()
	sheet.pick(FORWARD)
	check(sheet.picked() == FORWARD and sheet.rows[FORWARD].picked
			and hub.hint.text.contains(before[FORWARD].data.name), "a player is picked")
	check(sheet.cancel() and sheet.picked() == -1 and not sheet.rows[FORWARD].picked
			and not sheet.cancel(), "Escape lets go of him, and then leaves")
	sheet.pick(FORWARD)
	sheet.pick(FORWARD)
	check(sheet.picked() == -1 and career.squad() == before, "picked twice, he stays")
	var bench := TeamDatabase.SQUAD_SIZE - 1
	sheet.pick(FORWARD)
	sheet.pick(bench)
	var after := career.squad()
	check(after[FORWARD] == before[bench] and after[bench] == before[FORWARD]
			and sheet.picked() == -1
			and sheet.rows[FORWARD].title.text == before[bench].data.name
			and sheet.view.six[FORWARD]["number"] == before[bench].data.number,
			"two players change places, in the list and on the pitch")
	var saved := store.load_career(NAME)
	check(saved != null and _names(saved.squad()) == _names(after), "and it is saved")
	check(after[1].group() == CareerPlayer.Group.DEFENDER
			and after[FORWARD].group() == CareerPlayer.Group.FORWARD, "a defender and a forward")
	sheet.pick(1)
	sheet.pick(FORWARD)
	check(sheet.rows[1].tag.text == "as DF" and sheet.rows[FORWARD].tag.text == "as FW"
			and not sheet.view.six[1]["in_place"], "who is out of his position is marked")
	sheet.pick(0)
	sheet.pick(FORWARD + 1)
	check(career.squad()[0].data.is_keeper() and sheet.warning.visible
			and sheet.warning.text == CareerSquadSheet.NEEDS_KEEPER,
			"nobody but a goalkeeper gets into the goal")
	sheet.pick_best()
	var best := career.squad()
	check(best == Development.best_order(best, career.own_team().formation)
			and not sheet.warning.visible
			and _names(store.load_career(NAME).squad()) == _names(best),
			"the best six are lined up at once, and saved")
	var fixture := career.season.next_fixture()
	hub.play_quick()
	check(fixture != null and career.squad()[0].season_matches > 0,
			"who starts plays, and it counts for him")
	hub.free()
	_clean_up()


func test_the_club_knows_what_was_won() -> void:
	var career := _career()
	for i in 12:
		_play_to(career)
		career.finish_summer()
	_play_to(career, 4)
	var hub := _hub(_session(career), CLUB)
	var sheet := hub.extras[1] as CareerClubSheet
	var won := career.honours()
	check(sheet.target_title.text == career.target["text"], "the target is named")
	for i in 4:
		check(sheet.honours[i][0].text == "Titles, %s" % Season.DIVISION_NAMES[i]
				and sheet.honours[i][1].text == str(won["titles"][i]),
				"and what was won in the %s" % Season.DIVISION_NAMES[i])
	check(sheet.honours[4][1].text == str(won["cups"])
			and sheet.honours[5][1].text == str(won["promotions"])
			and sheet.honours[6][1].text == str(won["relegations"])
			and sheet.honours[7][1].text == "%d of 12" % won["targets_met"],
			"with the cup, the ups and downs and the targets")
	var scorers := career.all_time_scorers(10)
	check(sheet.table.lines.size() == scorers.size()
			and sheet.table.lines[0]["cells"][1] == scorers[0]["name"]
			and sheet.table.lines[0]["cells"][3] == str(scorers[0]["goals"]),
			"the best scorers of all time are listed")
	sheet.which.step(1)
	var matches := career.all_time_appearances(10)
	check(sheet.table.lines.size() == matches.size()
			and sheet.table.lines[0]["cells"][3] == str(matches[0]["matches"]),
			"and those with the most matches")
	sheet.which.step(1)
	check(sheet.which.text() == "Seasons 3 to 12" and sheet.table.lines.size() == 10
			and sheet.table.lines[0]["cells"][0] == "12", "then the seasons, the latest first")
	sheet.which.step(1)
	check(sheet.which.text() == "Seasons 1 to 2" and sheet.table.lines.size() == 2
			and sheet.table.lines[1]["cells"][0] == "1"
			and sheet.table.lines[1]["cells"][1] == CareerText.finish(career.seasons[0]),
			"back to the first one")
	hub.free()


func test_how_the_matches_are_played_can_be_changed() -> void:
	var store := _store()
	var career := _career()
	career.half_seconds = 100.0
	career.level = 4
	var session := _session(career, store)
	session.save()
	var hub := _hub(session, CLUB)
	var sheet := hub.extras[1] as CareerClubSheet
	check(sheet.half.index == 0 and sheet.level.index == 4 and session.half_seconds == 100.0,
			"the club shows how long a half lasts and how well the computer plays")
	_check_walkable(hub, "the club")
	sheet.half.step(2)
	sheet.level.step(-1)
	var side := 0 if session.season.next_fixture().away == OWN else 1
	var setup := session.make_setup()
	check(setup.half_seconds == QuickMatchScreen.HALF_SECONDS[2] and setup.levels[side] == 3,
			"both can be changed, and the next match is played that way")
	var saved := store.load_career(NAME)
	check(saved.half_seconds == QuickMatchScreen.HALF_SECONDS[2] and saved.level == 3
			and _text(saved) == _text(career), "which is saved at once")
	_play_to(career)
	session.advance()
	check(session.make_setup() == null or session.make_setup().half_seconds
			== QuickMatchScreen.HALF_SECONDS[2], "and is so in the next season")
	hub.free()
	var watched := _hub(_session(_career(5, "")), CLUB)
	check(not (watched.extras[1] as CareerClubSheet)._form.visible,
			"whoever only watches has no match to play")
	hub = watched
	_check_walkable(hub, "the club of a career nobody plays")
	hub.free()
	_clean_up()


## At 125 % the page is 912 wide, and the line about the target begins beside
## the sign, behind the word whether it was met.
func test_the_line_about_the_target_has_room_beside_the_sign() -> void:
	var small := UiTheme.body_font()
	var sign := UiTheme.heading_font().get_string_size("End of season",
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.SIZE_TITLE).x + CareerEndScreen.BESIDE_NAME
	for division in Career.TARGETS.size():
		for target: Array in Career.TARGETS[division]:
			for position in range(1, Season.DIVISION_SIZE + 1):
				var met: bool = position <= int(target[1])
				var mark := UiTheme.heading_font().get_string_size("Target met" if met
						else "Target missed", HORIZONTAL_ALIGNMENT_LEFT, -1,
						UiTheme.SIZE_HEADING).x
				var verdict := Career._verdict(target[2], target[1], position)
				var room := 912.0 - sign - mark - 16.0
				var height := small.get_multiline_string_size(verdict,
						HORIZONTAL_ALIGNMENT_LEFT, room, UiTheme.SIZE_SMALL).y
				check(height < 2.5 * small.get_height(UiTheme.SIZE_SMALL),
						"two lines are enough: %s" % verdict)


func test_the_end_of_a_season_has_room_for_wide_names() -> void:
	var career := _summer(Career.Stage.SUMMARY)
	for team in career.teams:
		team.name = "W".repeat(24)
	var screen := CareerEndScreen.new()
	screen.session = _session(career)
	screen.ensure_built()
	check(screen.body.get_combined_minimum_size().x <= 912.0,
			"no name pushes the screen over the edge (%s)" % screen.body.get_combined_minimum_size())
	for card in screen._cards:
		for label: Label in card.find_children("*", "Label", true, false):
			check(label.autowrap_mode == TextServer.AUTOWRAP_OFF or label.max_lines_visible == 3,
					"no more than three lines about a team")
	var movers := screen.body.get_child(-1).get_child(0) as Control
	check(movers.get_combined_minimum_size().x <= 440.0,
			"the names of those who go up and down take the room there is (%s)"
			% movers.get_combined_minimum_size())
	screen.free()


func test_a_season_and_its_summer_are_played_through_the_screens() -> void:
	var store := _store()
	var session := _session(_career(), store)
	session.save()
	var career := session.career
	var hub := _hub(session)
	var guard := 0
	while hub.step() != SeasonHubScreen.Step.REVIEW and guard < 60:
		guard += 1
		if hub.step() == SeasonHubScreen.Step.PLAY:
			hub.play_quick()
			var result := hub.above()
			check(result is MatchdayResultScreen, "matchday %d has a result" % session.season.day)
			result.close()
		else:
			hub.go_on()
	check(session.season.day == 19 and career.due() == Career.Stage.SUMMARY,
			"nineteen matchdays later the season is over")
	check(_text(store.load_career(NAME)) == _text(career), "saved as it ended")
	var report := career.season_report()
	hub.go_on()
	var end := hub.above() as CareerEndScreen
	check(end != null, "the end of the season comes first")
	if end == null:
		return
	end.ensure_built()
	check(end.verdict.text == report["verdict"] and end.champion_text != ""
			and end.scorers.lines.size() == (report["scorers"] as Array).size(),
			"with the verdict on the target and the scorers of the team")
	end.go_on()
	var summer := end.above() as SummerScreen
	check(summer != null and career.due() == Career.Stage.DEVELOPMENT, "then the summer")
	if summer == null:
		return
	summer.ensure_built()
	var pages: Array[Script] = [DevelopmentPage, RetirementsPage, NewcomersPage, OffersPage]
	var order := career.development_report()
	var development := summer.sheet as DevelopmentPage
	for place in order.size():
		check(development.rows[place].member == order[place]
				and development.rows[place].change.text
				== CareerText.change(order[place].rating_change()),
				"player %d: by how much he changed" % place)
	for i in pages.size():
		check(is_instance_of(summer.sheet, pages[i]) and career.due() == STEPS[i + 1]
				and summer.steps.stage == STEPS[i + 1], "step %d is shown" % i)
		_check_walkable(summer, "step %d of the summer" % i)
		check(_text(store.load_career(NAME)) == _text(career), "step %d is saved" % i)
		check(summer.next.text == ("Start season 2" if i == 3 else "Go on"),
				"step %d says where it leads" % i)
		summer.go_on()
	check(hub.above() == null, "after the last step the hub is there again")
	check(career.due() == Career.Stage.SEASON and career.season.number == 2
			and session.season == career.season and session.season.day == 0
			and session.last_result == null, "with the second season")
	check(hub.sheet() == SeasonHubScreen.Sheet.OVERVIEW
			and hub.next_caption.text.begins_with("Season 2") and hub.play.text == "Play match",
			"which can be played")
	check(_text(store.load_career(NAME)) == _text(career), "and it is saved")
	hub.play_quick()
	check(session.season.day == 1 and career.seasons.size() == 1
			and _text(store.load_career(NAME)) == _text(career), "the next match counts for it")
	hub.free()
	_clean_up()


func test_the_squad_stands_in_its_formation() -> void:
	var store := _store()
	var career := _career()
	career.pick_best_six()
	var hub := _hub(_session(career, store), SQUAD)
	var sheet := hub.extras[0] as CareerSquadSheet
	check(Ui.reachable(sheet.rows[0]).has(sheet.formation), "the formation can be got to")
	for i in Formation.NAMES.size():
		sheet.pick(2)
		sheet.formation.step(1)
		var kind := career.own_team().formation
		var what := Formation.NAMES[kind]
		check(sheet.formation.index == kind and sheet.formation.text() == what
				and sheet.formation_note.text == Formation.ABOUT[kind] and sheet.picked() == -1,
				"%s is taken, and a few words say what it is" % what)
		var members := career.squad()
		check(sheet.view.formation == kind and sheet.view.six.size() == MatchSim.TEAM_SIZE,
				"%s: the small pitch shows it" % what)
		for place in MatchSim.TEAM_SIZE:
			var member := members[place]
			check(sheet.view.six[place]["number"] == member.data.number
					and sheet.view.six[place]["in_place"] and sheet.rows[place].member == member
					and sheet.rows[place].tag.text == "",
					"%s: %s is at home in place %d" % [what, member.data.name, place])
		check(sheet.strength.text.ends_with(CareerText.points(career.own_team().rating())),
				"%s: the overall is that of the six" % what)
		var saved := store.load_career(NAME)
		check(saved != null and saved.own_team().formation == kind
				and _names(saved.squad()) == _names(members), "%s: it is saved" % what)

		# Two of the bench are the best of all now, so the best six are others.
		for member in members.slice(MatchSim.TEAM_SIZE + 1):
			for rating in PlayerAttributes.NAMES:
				member.data.attributes.set(rating, 0.9 + 0.01 * i)
		hub.refresh()
		check(career.best_six_rating() <= career.own_team().rating()
				or sheet.best_note.text.contains("points better"),
				"%s: what the best six would change is said for it" % what)
		sheet.pick_best()
		members = career.squad()
		check(members == Development.best_order(members, kind)
				and sheet.best_note.text == CareerSquadSheet.BEST_ALREADY,
				"%s: the best six are the best for it" % what)
		var counts: Array[int] = [0, 0, 0, 0]
		for member in members.slice(0, MatchSim.TEAM_SIZE):
			counts[member.group()] += 1
		check(counts == Development.playing(kind), "%s: with so many of each kind: %s" % [
				what, counts])
	hub.free()
	_clean_up()


func test_nobody_stands_on_another_on_the_small_pitch() -> void:
	check(LineUpView.PLACES.size() == Formation.NAMES.size(), "every formation is drawn")
	for kind in LineUpView.PLACES.size():
		var places: Array = LineUpView.PLACES[kind]
		var what := Formation.NAMES[kind]
		check(places.size() == MatchSim.TEAM_SIZE, "%s has six places" % what)
		for a in places.size():
			var place: Vector2 = places[a]
			check(Rect2(0.15, 0.1, 0.7, 0.75).has_point(place), "%s: %d is on it" % [what, a])
			for b in a:
				var other: Vector2 = places[b]
				var apart := (place - other).abs()
				check(apart.x > 0.2 or apart.y > 0.2, "%s: %d and %d are apart" % [what, b, a])
			check(a == 0 or place.y < places[0].y, "%s: %d is in front of the keeper" % [what, a])
			# They attack upwards: who stands further left there does so here.
			var spot: Vector2 = Formation.DEFEND[kind][a]
			check(signf(roundf((place.x - 0.5) * 100.0)) == signf(spot.y),
					"%s: %d is on his side" % [what, a])
			for b in range(1, a):
				if Formation.is_forward(Formation.role_at(kind, a)) \
						and not Formation.is_forward(Formation.role_at(kind, b)):
					check(place.y < (places[b] as Vector2).y,
							"%s: %d is in front of %d" % [what, a, b])


func test_the_overview_changes_the_formation_of_a_career() -> void:
	var store := _store()
	var career := _career()
	_play_to(career, 2)
	var session := _session(career, store)
	var hub := _hub(session)
	check(Ui.reachable(hub.first_focus()).has(hub.formation)
			and hub.formation.index == career.own_team().formation,
			"when a match is due, the overview has the formation")
	for i in Formation.NAMES.size():
		hub.formation.step(1)
		var team := career.own_team()
		var what := Formation.NAMES[hub.formation.index]
		var setup := session.make_setup()
		var side := 0 if setup.teams[0].id == OWN else 1
		check(team.formation == hub.formation.index
				and setup.teams[side].formation == team.formation
				and setup.teams[side].line_up() == team.line_up(),
				"%s: the next match is played in it" % what)
		check(hub.scene_behind().people.all(func(one: Array) -> bool:
				return team.line_up().has(one[1])), "%s: who plays is to be seen" % what)
		var saved := store.load_career(NAME)
		check(saved != null and saved.own_team().formation == team.formation
				and _names(saved.squad()) == _names(career.squad()), "%s: it is saved" % what)
		hub.show_sheet(SQUAD)
		var sheet := hub.extras[0] as CareerSquadSheet
		check(sheet.formation.index == team.formation
				and sheet.view.formation == team.formation, "%s: the squad has it as well" % what)
		check(not Ui.reachable(hub.first_focus()).has(hub.formation),
				"%s: and its own line for it" % what)
		hub.show_sheet(0)
	(hub.extras[0] as CareerSquadSheet).take_formation(Formation.Kind.THREE_TWO)
	check(hub.formation.index == Formation.Kind.THREE_TWO,
			"what is chosen with the squad is on the overview")
	hub.free()
	_play_to(career)
	hub = _hub(_session(career))
	check(not Ui.focusable(hub).has(hub.formation), "when the season is over there is no such line")
	hub.free()
	_clean_up()


func test_a_match_from_the_pitch_counts_for_the_career() -> void:
	var store := _store()
	var session := _session(_career(), store)
	var career := session.career
	session.half_seconds = 10.0
	var own_goals := 0
	var played := 0
	var starters := career.squad().slice(0, MatchSim.TEAM_SIZE)
	for i in 3:
		var setup := session.make_setup()
		check(setup != null and setup.half_seconds == 10.0, "there is a match to play")
		setup.controls = ["", ""]
		session.pending = setup
		var sim := setup.create_sim()
		var ticks := 0
		while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 200000:
			sim.tick()
			ticks += 1
		check(sim.phase == MatchSim.Phase.FULL_TIME, "it is played to the end")
		var result := MatchResult.from_sim(sim, setup)
		var side := 0 if setup.teams[0].id == OWN else 1
		var day := session.season.day
		var fixture := session.season.next_fixture()
		check(session.record(result, setup), "its result is taken")
		check(session.season.day == day + 1 and fixture.is_played()
				and fixture.result.score == result.score, "and stands in the season")
		played += 1
		var named := 0
		for goal: Dictionary in result.goals:
			if goal["team"] == side and _is_one_of(starters, goal["scorer"]):
				named += 1
		own_goals += named
		var saved := store.load_career(NAME)
		check(saved != null and saved.season.day == day + 1 and _text(saved) == _text(career),
				"the career is saved with it, without being asked anything")
	var counted := 0
	for member in starters:
		check(member.season_matches == played and member.matches == played,
				"%s has played %d matches" % [member.data.name, played])
		counted += member.season_goals
	check(counted == own_goals, "and the goals are counted for who scored them (%d of %d)" % [
			counted, own_goals])
	for member in career.squad().slice(MatchSim.TEAM_SIZE):
		check(member.season_matches == 0, "%s was on the bench" % member.data.name)
	var hub := _hub(session, SQUAD)
	check((hub.extras[0] as CareerSquadSheet).rows[0].season.text
			== CareerSquadRow.tally(played, starters[0].season_goals), "the squad sheet says so")
	hub.free()
	_clean_up()


func test_a_match_that_is_given_up_counts_as_lost() -> void:
	var store := _store()
	var session := _session(_career(), store)
	var career := session.career
	var fixture := career.season.next_fixture()
	var side := 0 if fixture.home == OWN else 1
	var result := session.give_up()
	check(result != null and fixture.is_played() and fixture.result.score[side] == 0
			and fixture.result.score[1 - side] == 3, "it is a defeat by three goals")
	var goals := 0
	for member in career.squad():
		goals += member.season_goals
	check(goals == 0 and career.squad()[0].season_matches == 1,
			"nobody has scored, and those who started have played it")
	check(_text(store.load_career(NAME)) == _text(career), "and it is saved")
	_clean_up()


func _is_one_of(people: Array, called: String) -> bool:
	for member: CareerPlayer in people:
		if member.data.name == called:
			return true
	return false


func test_the_game_can_be_closed_at_every_step_of_the_summer() -> void:
	var store := _store()
	var straight := _career()
	_play_to(straight)
	var session := _session(_career(), store)
	_play_to(session.career)
	session.save()
	for i in STEPS.size():
		# The game is closed, and the career read from its file.
		session = _session(store.load_career(NAME), store)
		check(session.career.due() == STEPS[i] and _text(session.career) == _text(straight),
				"step %d is there again as it was" % i)
		var start := _start(store)
		check(start.rows.size() == 1 and start.rows[0].where.text.ends_with("season 1, summer"),
				"step %d: the list of careers says that it is summer" % i)
		start.free()
		var hub := _hub(session)
		check(hub.step() == SeasonHubScreen.Step.REVIEW and session.is_in_review() == (i > 0),
				"step %d: the hub leads on into it" % i)
		check(hub.play.text == ("End of season" if i == 0 else "On with the summer"),
				"step %d: and says so (%s)" % [i, hub.play.text])
		hub.go_on()
		var screen := hub.above()
		screen.ensure_built()
		if i == 0:
			check(screen is CareerEndScreen, "the end of the season is shown")
			(screen as CareerEndScreen).go_on()
			var summer := screen.above() as SummerScreen
			summer.ensure_built()
			summer.back()
		else:
			check(screen is SummerScreen and (screen as SummerScreen).steps.stage == STEPS[i],
					"step %d is shown" % i)
			(screen as SummerScreen).go_on()
			if i < STEPS.size() - 1:
				screen.back()
		check(hub.above() == null, "step %d: the summer can be left" % i)
		straight.advance()
		check(_text(session.career) == _text(straight),
				"step %d: what follows is what would have followed anyway" % i)
		hub.free()
	var after := store.load_career(NAME)
	check(after.due() == Career.Stage.SEASON and after.season.number == 2
			and _text(after) == _text(straight), "the second season begins")
	_clean_up()


func test_a_double_press_takes_no_step_twice() -> void:
	var career := _summer(Career.Stage.SUMMARY)
	var session := _session(career)
	var hub := _hub(session)
	_check_no_double(hub, "the hub")
	hub.go_on()
	var end := hub.above() as CareerEndScreen
	end.ensure_built()
	_check_no_double(end, "the end of the season")
	end.go_on()
	var summer := end.above() as SummerScreen
	summer.ensure_built()
	for stage: Career.Stage in STEPS.slice(1):
		check(career.due() == stage, "%s is due" % Career.stage_title(stage))
		_check_no_double(summer, Career.stage_title(stage))
		if stage == Career.Stage.NEWCOMERS:
			(summer.sheet as NewcomersPage).take_current()
			if summer.above() != null:
				_check_no_double(summer.above(), "the question whether he may go")
				_answer(summer, 0)
			_check_no_double(summer, "the next newcomer")
		elif stage == Career.Stage.OFFERS:
			(summer.sheet as OffersPage).decline_current()
			_check_no_double(summer, "the next offer")
		summer.go_on()
	check(career.due() == Career.Stage.SEASON and hub.above() == null, "the season starts")
	_check_no_double(hub, "its hub")
	hub.play_quick()
	_check_no_double(hub.above(), "the result of its first match")
	hub.above().close()
	_check_no_double(hub, "the hub after the result")
	var echo := InputEventMouseButton.new()
	echo.button_index = MOUSE_BUTTON_WHEEL_DOWN
	echo.pressed = true
	hub.hold_presses()
	check(not hub.shield.refuses(echo), "nothing but presses and clicks is kept back")
	hub.free()


func test_the_summer_can_be_finished_at_once_from_every_step() -> void:
	for i in STEPS.size():
		var career := _summer_with(STEPS[i], func(one: Career) -> bool:
			return STEPS[i] != Career.Stage.OFFERS or not one.offers().is_empty())
		var straight := Career.from_dict(JSON.parse_string(_text(career)))
		straight.finish_summer()
		var before := _text(career)
		var session := _session(career)
		var hub := _hub(session)
		hub.go_on()
		var screen := hub.above()
		screen.ensure_built()
		var finish: Button = screen.get("finish")
		finish.pressed.emit()
		var question := screen.above() as QuestionScreen
		check(question != null and _text(career) == before,
				"from step %d the career asks before it settles anything" % i)
		if question == null:
			continue
		_check_walkable(question, "the question whether the summer is over")
		_check_no_double(question, "the question whether the summer is over")
		check(question.first_focus() == question.buttons[-1]
				and question.answers[-1] == "Not yet" and question.detail.ends_with("."),
				"and says what it will decide (%s)" % question.detail)
		question.answer(1)
		check(_text(career) == before and hub.above() == screen, "step %d: not yet" % i)
		finish.pressed.emit()
		_answer(screen, 0)
		check(hub.above() == null and career.due() == Career.Stage.SEASON
				and session.season.number == 2 and _text(career) == _text(straight),
				"from step %d the rest is settled as the career would" % i)
		hub.free()


func test_finishing_the_summer_says_what_is_left_to_the_career() -> void:
	var career := _summer_with(Career.Stage.NEWCOMERS, func(one: Career) -> bool:
		return one.suggested_signings().size() == 2)
	check(career != null, "in some summer the career would take both")
	if career == null:
		return
	var plan := career.suggested_signings()
	for takes: bool in [true, false]:
		var copy := Career.from_dict(JSON.parse_string(_text(career)))
		var screen := _summer_screen(_session(copy))
		if not takes:
			(screen.sheet as NewcomersPage).rest.step(1)
		screen.finish_summer()
		var question := screen.above() as QuestionScreen
		for signing in plan:
			check(question.detail.contains(signing[0].data.name) == takes,
					"whom it takes (%s)" % question.detail)
		_answer(screen, 0)
		var there := _names(copy.squad())
		for signing in plan:
			check(there.has(signing[0].data.name) == takes,
					"and it takes nobody if the page was told so")
		screen.free()
	career = _summer_with(Career.Stage.OFFERS, func(one: Career) -> bool:
		return one.offers().size() == 2)
	var session := _session(career)
	for offer in career.offers():
		check(session.left_to_career().contains(career.team(offer.team_id).name),
				"every offer that is open is named (%s)" % session.left_to_career())
		career.decline_offer(offer)
	var last := _summer_screen(session)
	last.finish_summer()
	check(last.above() == null and career.due() == Career.Stage.SEASON,
			"with nothing left to decide nothing is asked")
	last.free()
	var watched := _career(3, "")
	_play_to(watched)
	check(_session(watched).left_to_career() == "", "nor of somebody who only watches")


func test_retirements_are_named() -> void:
	var career := _summer_with(Career.Stage.RETIREMENTS, func(one: Career) -> bool:
		return not one.retirements().is_empty() and one.retirements()[0]["team"] == OWN)
	check(career != null, "in some summer somebody of the team stops")
	if career == null:
		return
	var screen := _summer_screen(_session(career))
	var page := screen.sheet as RetirementsPage
	var own := career.retirements().filter(
			func(entry: Dictionary) -> bool: return entry["team"] == OWN)
	check(page.own_lines.size() == own.size() and page.own_lines[0].begins_with(own[0]["name"])
			and page.own_lines[0].contains(own[0]["follower"]) and _names(career.squad()).has(
			own[0]["follower"]), "he is named, and who has his place (%s)" % [page.own_lines])
	check(page.others.lines.size() == career.retirements().size() - own.size(),
			"and so are those of the other teams")
	for line in page.others.lines:
		check(line["cells"].size() == 5 and line["cells"][4] != "", "with who follows them")
	check(screen.first_focus() == screen.next, "there is nothing to do but to go on")
	screen.free()


func test_a_newcomer_takes_the_place_that_is_chosen() -> void:
	var store := _store()
	var career := _summer_with(Career.Stage.NEWCOMERS, func(one: Career) -> bool:
		var plan := one.suggested_signings()
		return plan.size() == 1 and not plan[0][0].data.is_keeper() \
				and one.squad().any(func(member: CareerPlayer) -> bool:
					return member != plan[0][1] and member.group() == plan[0][0].group()))
	check(career != null, "in some summer the career would take one newcomer")
	if career == null:
		return
	var session := _session(career, store)
	var screen := _summer_screen(session)
	var page := screen.sheet as NewcomersPage
	var newcomer: CareerPlayer = career.suggested_signings()[0][0]
	var leaving: CareerPlayer = career.suggested_signings()[0][1]
	check(page.rows.size() == 2, "two youngsters would like to join")
	page.choose(newcomer)
	check(page.place_taken() == leaving and page.take.text == "Take %s" % newcomer.data.name
			and not page.take.disabled, "the career suggests whose place one takes")
	check(page.duel.players == [leaving, newcomer]
			and page.duel.line("Overall")["values"] == PackedStringArray([
			CareerText.points(leaving.rating()), CareerText.points(newcomer.rating())]),
			"and the two are compared")
	var other: CareerPlayer = null
	for member in career.squad():
		if member.group() == newcomer.group() and member != leaving:
			other = member
	page.instead.step(page._places.find(other) - page.instead.index)
	check(page.place_taken() == other, "another place can be chosen")
	page.take_current()
	_check_walkable(screen.above(), "the question whether he may go")
	_answer(screen, 1)
	check(career.squad().has(other) and career.newcomers().has(newcomer), "asked, he can stay")
	page.take_current()
	_answer(screen, 0)
	check(not career.squad().has(other) and career.squad().has(newcomer)
			and not career.newcomers().has(newcomer) and page.rows.size() == 1,
			"or go, and the newcomer has his place")
	_check_walkable(screen, "the newcomer who is left")
	check(_text(store.load_career(NAME)) == _text(career), "which is saved at once")
	page.choose(career.newcomers()[0])
	screen.go_on()
	check(career.due() == Career.Stage.OFFERS and career.squad().size() == TeamDatabase.SQUAD_SIZE,
			"and the summer goes on")
	screen.free()
	_clean_up()


func test_the_newcomers_page_says_what_the_career_will_do() -> void:
	var career := _summer_with(Career.Stage.NEWCOMERS, func(one: Career) -> bool:
		return one.suggested_signings().size() == 2)
	check(career != null, "in some summer the career would take both newcomers")
	if career == null:
		return
	var plan := career.suggested_signings()
	for left_to_career: bool in [true, false]:
		var copy := Career.from_dict(JSON.parse_string(_text(career)))
		var screen := _summer_screen(_session(copy))
		var page := screen.sheet as NewcomersPage
		if not left_to_career:
			page.rest.step(1)
		check(page.leaves_to_career() == left_to_career, "the choice is taken")
		screen.go_on()
		var there := _names(copy.squad())
		for signing in plan:
			check(page.plan_text.text.contains(signing[0].data.name) == left_to_career
					and there.has(signing[0].data.name) == left_to_career
					and there.has(signing[1].data.name) != left_to_career,
					"%s comes for %s, as announced: %s" % [signing[0].data.name,
					signing[1].data.name, left_to_career])
		screen.free()


func test_a_place_a_newcomer_cannot_take_is_explained() -> void:
	var is_keeper := func(member: CareerPlayer) -> bool: return member.data.is_keeper()
	var career := _summer_with(Career.Stage.NEWCOMERS, func(one: Career) -> bool:
		var others := one.newcomers().size() - one.newcomers().filter(is_keeper).size()
		return others >= 2)
	check(career != null, "in some summer two outfield players come")
	if career == null:
		return
	var field_players := career.newcomers().filter(func(member: CareerPlayer) -> bool:
		return not member.data.is_keeper())
	# There are two goalkeepers in the squad, so one of them has to go first.
	check(career.sign(field_players[0], career.squad().filter(is_keeper)[0]),
			"one of two goalkeepers may go")
	var screen := _summer_screen(_session(career))
	var page := screen.sheet as NewcomersPage
	var field_player: CareerPlayer = field_players[1]
	page.choose(field_player)
	for i in page._places.size():
		if page._places[i].data.is_keeper():
			page.instead.step(i - page.instead.index)
			break
	check(page.place_taken().data.is_keeper() and page.take.disabled and page.warning.visible
			and page.warning.text == "The squad needs a goalkeeper.",
			"the last goalkeeper cannot be let go for a forward (%s)" % page.warning.text)
	page.take_current()
	check(screen.above() == null and career.newcomers().has(field_player), "nor by pressing it")
	screen.free()


func test_offers_are_taken_and_turned_down() -> void:
	var store := _store()
	var career := _summer_with(Career.Stage.OFFERS, func(one: Career) -> bool:
		return one.offers().size() == 2)
	check(career != null, "in some summer two teams offer a swap")
	if career == null:
		return
	var session := _session(career, store)
	var screen := _summer_screen(session)
	var page := screen.sheet as OffersPage
	var offers := career.offers()
	check(page.rows.size() == 2 and page.current == offers[0]
			and page.duel.players == [offers[0].yours, offers[0].theirs],
			"both are listed, and the first is shown")
	page.decline_current()
	check(career.offers() == [offers[1]] and page.rows.size() == 1 and page.current == offers[1]
			and career.squad().has(offers[0].yours), "turned down, it is gone")
	_check_walkable(screen, "the offer that is left")
	var row := page.rows[0]
	check(page.first_answer() == page.accept
			and row.get_node(row.focus_neighbor_right) == page.accept
			and page.accept.get_node(page.accept.focus_neighbor_right) == page.decline
			and page.decline.get_node(page.decline.focus_neighbor_left) == page.accept,
			"the way leads to the answer that asks once more")
	page.accept_current()
	_check_walkable(screen.above(), "the question about a swap")
	_answer(screen, 1)
	check(career.squad().has(offers[1].yours), "asked, one can still say no")
	page.accept_current()
	_answer(screen, 0)
	check(career.squad().has(offers[1].theirs) and not career.squad().has(offers[1].yours)
			and page.rows.is_empty() and not page._form.visible and page._nothing.visible,
			"or yes, and the players change teams")
	_check_walkable(screen, "a summer without offers")
	check(_text(store.load_career(NAME)) == _text(career), "which is saved at once")
	screen.free()
	_clean_up()


func test_a_player_of_another_team_can_be_asked_for_once() -> void:
	var store := _store()
	var career := _summer(Career.Stage.OFFERS)
	var session := _session(career, store)
	var screen := _summer_screen(session)
	var page := screen.sheet as OffersPage
	var swap := page.ask_for_player()
	swap.ensure_built()
	_check_walkable(swap, "asking for a player")
	var mine := swap.offered()
	check(mine != null and not swap.rows.is_empty(), "somebody would come for whom one can spare")
	for row in swap.rows:
		check(career.swap_problem(mine, row.member) == "" and row.member.group() == mine.group(),
				"%s would come" % row.member.data.name)
	var would_come := swap.rows.size()
	swap.shown.step(1)
	check(swap.rows.size() > would_come, "the others are shown to those who want to see them")
	for row in swap.rows:
		if career.swap_problem(mine, row.member) != "":
			swap.choose(row.member)
			break
	check(swap.warning.visible and swap.ask.disabled, "and why they would not come")
	_check_walkable(swap, "a player who would not come")
	swap.team.step(3)
	var from := career.team_of(swap.rows[0].member)
	for row in swap.rows:
		check(career.team_of(row.member) == from, "a single team can be looked at")
	swap.team.step(-3)
	swap.shown.step(1)
	var wanted := swap.rows[0].member
	var other := career.team_of(wanted)
	swap.choose(wanted)
	swap.ask_for_current()
	_answer(swap, 1)
	check(career.squad().has(mine) and screen.above() == swap, "asked again, one can say no")
	swap.ask_for_current()
	_answer(swap, 0)
	check(screen.above() == null and career.squad().has(wanted) and career.team_of(mine) == other,
			"or yes, and the swap is made")
	check(page.ask.disabled and page._ask_note.text == OffersPage.ASKED_NOTE
			and page._said.text.contains(wanted.data.name), "it was the only one this summer")
	_check_walkable(screen, "the offers after a swap")
	var saved := store.load_career(NAME)
	check(_text(saved) == _text(career) and not saved.can_ask(), "which is saved with it")
	screen.go_on()
	check(career.season.number == 2 and session.season == career.season
			and career.squad().has(wanted), "and the season starts with him")
	screen.free()
	_clean_up()


func test_what_the_years_do_is_said_as_it_is() -> void:
	var note := CareerText.ages_note()
	check(note == "Players get better until 28. Their bodies hold until 32 and then give way. "
			+ "The season at 35 is the last.", note)
	check(Development.growth_share(27) > 0.0 and Development.growth_share(28) == 0.0,
			"nobody's body grows from 28 on")
	check(Development.wear(32) == 0.0 and Development.wear(33) > 0.0, "and it goes after 32")
	var member := CareerPlayer.new()
	for role: PlayerSim.Role in [PlayerSim.Role.KEEPER, PlayerSim.Role.FORWARD_LEFT]:
		member.data.role = role
		for age in range(18, 36):
			member.age = age
			check(signf(member.value() - member.rating()) == signf(28 - age),
					"at %d what he is worth is as the note says" % age)
	check(CareerText.worth_note().contains("under 28,"), CareerText.worth_note())
	var screen := _summer_screen(_session(_summer(Career.Stage.NEWCOMERS)))
	check(_texts(screen.sheet).has(note) and _texts(screen.sheet).has(CareerText.worth_note()),
			"the page of the newcomers says both")
	screen.free()


func test_numbers_are_written_as_people_read_them() -> void:
	check(CareerText.change(0.016) == "+1.6" and CareerText.change(-0.008) == "-0.8"
			and CareerText.change(0.0001) == CareerText.NO_CHANGE,
			"a change has a sign and one decimal")
	check(CareerText.change_colour(0.01) == CareerText.UP
			and CareerText.change_colour(-0.01) == CareerText.DOWN
			and CareerText.change_colour(0.0) == UiTheme.DUST, "and a colour")
	check(CareerText.matches(1) == "1 match" and CareerText.matches(2) == "2 matches"
			and CareerText.goals(1) == "1 goal" and CareerText.goals(0) == "0 goals",
			"one is not many")
	check(CareerText.lower("Stay up") == "stay up" and CareerText.lower("") == "",
			"a target fits into a sentence")
	check(CareerText.division(7) == Season.DIVISION_NAMES[-1], "there is nothing below the last")
	check(CareerSquadRow.tally(0, 0) == CareerText.NO_CHANGE
			and CareerSquadRow.tally(12, 3) == "12 · 3", "nothing played is a dash")
	var member := CareerPlayer.new()
	check(DevelopmentRow.body_and_skill(member) == "", "nothing is said without a summer")
	member.data.role = PlayerSim.Role.FORWARD_LEFT
	member.changes = {"pace": -0.05, "strength": -0.05, "passing": 0.02, "heading": 0.02}
	check(DevelopmentRow.body_and_skill(member) == "Body -2.0, skill +1.0",
			"what the body lost and the skill won is told apart (%s)"
			% DevelopmentRow.body_and_skill(member))
	var words := {"Good season": 1.2, "Poor season": 0.8, "": 1.0}
	for word: String in words:
		member.form = words[word]
		check(DevelopmentRow.season_word(member) == word
				and (CareerText.form_note(member) == "") == (word == ""),
				"and how the season went (%s)" % word)
	member.age = 35
	check(DevelopmentRow.season_word(member) == "One more season", "or that one is left")
	member.retiring = true
	check(DevelopmentRow.season_word(member) == "Stops", "or none")
	member.form = 0.8
	check(CareerText.form_note(member) == "", "whoever stops learns nothing from a poor season")


## Every text on a screen, from top to bottom.
func _texts(under: Node) -> PackedStringArray:
	var found := PackedStringArray()
	for node in under.find_children("*", "", true, false):
		if node is Label or node is Button:
			found.append(node.get("text"))
	return found


func test_what_a_player_may_still_become_is_not_told() -> void:
	var saved := _summer(Career.Stage.OFFERS).to_dict()
	var told: Array[Array] = []
	for bright: bool in [true, false]:
		var career := Career.from_dict(JSON.parse_string(JSON.stringify(saved)))
		for team in career.teams:
			for member in career.squad(team.id):
				member.potential = 0.95 if bright else 0.4
		var texts: Array[PackedStringArray] = []
		var session := _session(career)
		var screens: Array[UiScreen] = [_hub(session, SQUAD), _summer_screen(session),
				CareerPlayerScreen.new(career, career.squad(), 3), SwapScreen.new(session)]
		for screen in screens:
			screen.ensure_built()
			texts.append(_texts(screen))
			check(texts[-1].size() > 10, "there are texts to compare")
			screen.free()
		told.append(texts)
	check(told[0] == told[1], "the screens say the same about a talent and about anybody else")


func test_the_ground_is_built_up_on_its_sheet() -> void:
	var store := _store()
	var career := _career()
	career.money = 400
	var session := _session(career, store)
	var hub := _hub(session)
	hub.show_sheet(hub.sheets.size() - 1)
	var sheet := hub.sheets[-1] as CareerGroundSheet
	check(sheet != null and sheet.visible and sheet.money.text == "400 coins",
			"the last sheet is the ground, with the money")
	check(not sheet.cancel(), "nothing is picked yet")
	sheet.choosers[HomeGround.Part.GOALS].step(1)
	sheet.choosers[HomeGround.Part.FENCE].step(1)
	check(sheet.message.text == HomeGround.NEEDS_BOARDS, "a fence alone cannot be built")
	sheet.build.pressed.emit()
	check(career.money == 400 and career.home.built() == 0, "and is not")
	sheet.choosers[HomeGround.Part.FENCE].step(-1)
	sheet.choosers[HomeGround.Part.LINES].step(1)
	check(sheet.picked() == ([1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] as Array[int])
			and sheet.build.text == "Build for 80 coins", "two steps are picked (%s)"
			% sheet.build.text)
	check(sheet.preview.ground().goals == GroundData.Goals.OLD_PLANKS and career.money == 400,
			"the picture shows them before they are paid for")
	check(sheet.cancel() and sheet.picked() == career.home.steps, "Escape puts them back")
	sheet.choosers[HomeGround.Part.GOALS].step(1)
	sheet.choosers[HomeGround.Part.GOALS].step(1)
	sheet.build.pressed.emit()
	check(career.money == 250 and career.home.steps[HomeGround.Part.GOALS] == 2,
			"two steps of one part are built at once")
	check(sheet.message.text == "Built: braced timber." and sheet.money.text == "250 coins",
			"and the sheet says so (%s)" % sheet.message.text)
	check(store.load_career(NAME).money == 250, "it is saved at once")
	sheet.choosers[HomeGround.Part.SURFACE].step(1)
	sheet.choosers[HomeGround.Part.SURFACE].step(1)
	sheet.choosers[HomeGround.Part.SURFACE].step(1)
	check(sheet.message.text == "720 coins. You need 470 coins more.",
			"too much is too much (%s)" % sheet.message.text)
	sheet.cancel()
	check(not sheet.reputation.visible and not sheet.chain().has(
			sheet.choosers[HomeGround.Part.BENCHES]), "the first page is the pitch")
	sheet.page.step(1)
	check(sheet.reputation.visible and sheet.chain().has(
			sheet.choosers[HomeGround.Part.BENCHES]) and not sheet.chain().has(
			sheet.choosers[HomeGround.Part.GOALS]), "the second is for those who watch")
	check(sheet.reputation.text.begins_with("Reputation ")
			and sheet.reputation.text.contains("Room for 12"), "it says what the town thinks (%s)"
			% sheet.reputation.text)
	sheet.choosers[HomeGround.Part.STAND_EAST].step(1)
	check(sheet.message.text == HomeGround.NEEDS_BENCHES, "a stand needs benches")
	sheet.cancel()
	sheet.choosers[HomeGround.Part.BENCHES].step(1)
	sheet.build.pressed.emit()
	check(career.home.capacity() == 24 and career.money == 200, "two benches cost 50")
	sheet.choosers[HomeGround.Part.BENCHES].step(1)
	check(sheet.preview._sent.origin == GroundTour.BENCH_VIEWS[1][0],
			"the picture goes to where the next ones would stand")
	sheet.choosers[HomeGround.Part.BENCHES].step(1)
	check(sheet.preview._sent.origin == GroundTour.BENCH_VIEWS[2][0], "and those after them")
	sheet.cancel()
	sheet.page.step(1)
	check(sheet.chain().slice(0, 3) == ([sheet.page, sheet.shape,
			sheet.choosers[HomeGround.Part.CORNER_NORTH_EAST]] as Array[Control]),
			"the third page is the corners, and asks for their shape first")
	sheet.shape.step(1)
	sheet.choosers[HomeGround.Part.CORNER_NORTH_EAST].step(1)
	check(sheet.message.text == HomeGround.NEEDS_NEIGHBOURS, "a corner needs its stands")
	sheet.cancel()
	career.money = 3000
	check(career.build([2, 0, 0, 0, 0, 3, 1, 1]), "the stands are built")
	hub.refresh()
	sheet.choosers[HomeGround.Part.CORNER_NORTH_EAST].step(1)
	check(sheet.preview.ground().corner_shape == Seating.Shape.ROUND
			and sheet.preview.ground().corner_north_east == 1, "the picture shows a round one")
	sheet.build.pressed.emit()
	check(career.home.corners == Seating.Shape.ROUND and career.home.capacity() > 100
			and not sheet.chain().has(sheet.shape), "then the shape is no question any more")
	sheet.page.step(1)
	var lights := HomeGround.Part.FLOODLIGHTS
	check(sheet.chain().slice(0, 3) == ([sheet.page, sheet.choosers[lights],
			sheet.choosers[HomeGround.Part.SCOREBOARD]] as Array[Control]),
			"the last page is the lights and the scoreboard")
	check(sheet.reputation.text == CareerGroundSheet.LIGHT, "and says what light is good for")
	career.money = 700
	sheet.choosers[lights].step(1)
	sheet.choosers[lights].step(1)
	check(sheet.build.text == "Build for 600 coins" and sheet.preview.ground().lights == 2,
			"two lights are picked (%s)" % sheet.build.text)
	sheet.build.pressed.emit()
	check(career.home.times().has(GroundData.Daytime.EVENING), "and are enough for the evening")
	hub.free()
	_clean_up()
