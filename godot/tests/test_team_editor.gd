# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The team editor: the budget, the draft a team is worked on in, the screens
## around it and what they leave in the folder for teams. Everything is saved
## to a folder of its own, never to the teams of the person who runs this.

const FOLDER := "user://test_team_editor"
## The positions of the six who start in the usual formation, by their places.
const ORDER: Array[int] = [
	PlayerSim.Role.KEEPER, PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.DEFENDER_RIGHT,
	PlayerSim.Role.MIDFIELDER, PlayerSim.Role.FORWARD_LEFT, PlayerSim.Role.FORWARD_RIGHT]
## The place of a forward who starts, and of the defender on the bench.
const FORWARD := 4
const SUBSTITUTE := 7


## A database that keeps its teams in the folder of these tests, which is
## empty to begin with.
func _database() -> TeamDatabase:
	_remove_folder()
	var database := TeamDatabase.new()
	database.user_folder = FOLDER
	return database


func _remove_folder() -> void:
	var folder := DirAccess.open(FOLDER)
	if folder == null:
		return
	for file in folder.get_files():
		folder.remove(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FOLDER))


func _files() -> PackedStringArray:
	var folder := DirAccess.open(FOLDER)
	return folder.get_files() if folder != null else PackedStringArray()


func _editor(draft: TeamDraft, look_only := false) -> TeamEditorScreen:
	var editor := TeamEditorScreen.new(draft, look_only)
	editor.ensure_built()
	return editor


func _teams_screen(database: TeamDatabase) -> TeamsScreen:
	TeamsScreen.remembered = ""
	var screen := TeamsScreen.new()
	screen.database = database
	screen.ensure_built()
	return screen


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


## Checks that a screen has a first focus that is shown and that every
## control of it can be got to, on each of its tabs.
func _check_keyboard(screen: UiScreen, what: String) -> void:
	var tabs: TabContainer = screen.get("tabs")
	for tab in (tabs.get_tab_count() if tabs != null else 1):
		if tabs != null:
			Ui.show_tab(tabs, tab)
		var first := screen.first_focus()
		check(first != null and Ui.focusable(screen).has(first),
				"%s, tab %d: the focus starts on something that is shown" % [what, tab])
		var stranded := _stranded(screen)
		check(stranded.is_empty(), "%s, tab %d: no way to %s" % [what, tab, stranded])


## Moves a slider as a hand would. A slider that is not in the tree keeps
## quiet about its value, so the signal is sent for it.
func _slide(slider: Slider, to: float) -> void:
	slider.value = to
	slider.value_changed.emit(slider.value)


func _numbers(team: TeamData) -> Array[int]:
	var numbers: Array[int] = []
	for player in team.players:
		numbers.append(player.number)
	return numbers


func _roles(team: TeamData) -> Array[int]:
	var roles: Array[int] = []
	for player in team.line_up():
		roles.append(player.role)
	return roles


func _names(players: Array[PlayerData]) -> PackedStringArray:
	var names := PackedStringArray()
	for player in players:
		names.append(player.name)
	return names


func _has_repeat(values: Array[int]) -> bool:
	for i in values.size():
		if values.find(values[i]) != i:
			return true
	return false


# --- the budget -----------------------------------------------------------------

func test_a_player_costs_what_he_is_worth_where_he_is_best() -> void:
	var player := PlayerData.new()
	player.role = PlayerSim.Role.FORWARD_LEFT
	check_near(player.rating_as(player.role), player.rating(), 0.0001,
			"his rating is his rating in his own position")
	check_near(TeamBudget.price(player), player.rating() * 100.0, 0.0001,
			"a player with even ratings costs his rating in points")
	player.attributes.handling = 0.95
	player.attributes.pace = 0.9
	player.attributes.shooting = 0.3
	check(player.rating_as(PlayerSim.Role.KEEPER) > player.rating(),
			"a forward with a goalkeeper's hands is a better goalkeeper")
	check_near(TeamBudget.price(player), player.rating_as(PlayerSim.Role.KEEPER) * 100.0, 0.0001,
			"and costs what the goalkeeper costs")
	var before := TeamBudget.price(player)
	player.role = PlayerSim.Role.DEFENDER_RIGHT
	check_near(TeamBudget.price(player), before, 0.0001,
			"calling him something else does not make him cheaper")


func test_the_teams_of_the_game_keep_to_the_budget() -> void:
	var dearest := 0.0
	for team in TeamDatabase.built_in_teams():
		check(TeamBudget.keeps_to(team), "%s is within the budget (%s)"
				% [team.name, TeamBudget.problem(team)])
		dearest = maxf(dearest, TeamBudget.spent(team))
	check_between(dearest, TeamBudget.SIX - 10.0, TeamBudget.SIX,
			"the budget is what the best of them costs, rounded up")
	check(TeamBudget.points(0.2) == "1 point" and TeamBudget.points(11.5) == "12 points",
			"points are rounded up when they are said")


func test_a_team_over_the_budget_is_told_where() -> void:
	var team := TeamDatabase.built_in_teams()[0]
	for player in team.line_up():
		for rating in PlayerAttributes.NAMES:
			player.attributes.set(rating, 0.9)
	check(TeamBudget.problem(team).contains("six who start"),
			"too many points among the six are said to be there")
	check(not TeamBudget.keeps_to(team), "such a team does not keep to the budget")
	team = TeamDatabase.built_in_teams()[0]
	for player in team.bench():
		for rating in PlayerAttributes.NAMES:
			player.attributes.set(rating, 0.9)
	check(TeamBudget.problem(team).contains("bench"), "and on the bench likewise")
	team = TeamDatabase.built_in_teams()[0]
	team.players[2].attributes.pace = 0.99
	check(TeamBudget.problem(team).contains(team.players[2].name),
			"a rating outside the range is said with the name of the player")
	team = TeamDatabase.built_in_teams()[0]
	team.unlimited = true
	check(TeamBudget.problem(team) == "" and not TeamBudget.keeps_to(team),
			"a team that says it has no limit does not count as keeping to it")


# --- names ----------------------------------------------------------------------

func test_three_letters_are_suggested_for_a_name() -> void:
	check(TeamDatabase.short_names("Scrapyard Kettles")[0] == "SCR",
			"the first suggestion is how the name begins")
	check(TeamDatabase.short_names("Old Market Jugglers").has("OMJ"),
			"the first letters of three words are one")
	check(TeamDatabase.short_names("FC")[0] == "FC2", "a name of two letters gets a number")
	check(TeamDatabase.short_names("  ").is_empty(), "no name, no suggestion")
	for suggestion in TeamDatabase.short_names("Lower Meadow Wheelbarrows"):
		check(suggestion.length() == 3 and suggestion == suggestion.to_upper(),
				"%s is three capital letters" % suggestion)
	var database := _database()
	check(database.short_name_for("Harbour Lights") != "HAR",
			"three letters another team has are passed over")
	check(database.short_name_for("Harbour Herons", "harbour-herons") == "HAR",
			"but a team may keep its own")
	check(database.short_name_for("Zebra Crossing") == "ZEB", "free ones are taken")


func test_names_of_teams_are_told_apart() -> void:
	var database := _database()
	check(database.has_name("harbour herons "), "a name is taken whatever its case")
	check(not database.has_name("Harbour Herons", "harbour-herons"),
			"a team does not take its own name away from itself")
	check(database.free_name("Viaduct Moths") == "Viaduct Moths", "a free name stays as it is")
	check(database.free_name("Harbour Herons") == "Harbour Herons 2",
			"a name that is taken gets a number")
	check(TeamDatabase.built_in_name("harbour-herons") == "Harbour Herons"
			and TeamDatabase.built_in_name("nobody") == "",
			"the teams of the game are known by their ids")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var made := {}
	for i in 40:
		var name := TeamDatabase.make_team_name(rng)
		made[name] = true
		check(name.contains(" ") and TeamDatabase.make_id(name) != "",
				"%s is a name made of two parts" % name)
	check(made.size() > 20, "the names for new teams differ")


# --- the draft --------------------------------------------------------------------

func test_a_new_team_is_valid_and_within_the_budget() -> void:
	var database := _database()
	for seed_value in 30:
		var draft := TeamDraft.fresh(database, seed_value)
		var team := draft.team
		check(draft.problem() == "", "new team %d has no problem (%s)"
				% [seed_value, draft.problem()])
		check(TeamBudget.keeps_to(team), "new team %d keeps to the budget" % seed_value)
		check(draft.left() >= 20.0 and draft.left(true) >= 10.0,
				"new team %d has points left to give" % seed_value)
		check(team.players.size() == TeamDatabase.SQUAD_SIZE, "it has a squad of nine")
		check(_roles(team) == ORDER, "its six are in the order of the positions")
		check(not _has_repeat(_numbers(team)), "no number is worn twice")
		check(team.short_name.length() == 3 and not database.has_name(team.name),
				"it has three letters and a name nobody else has")
		check(draft.is_new() and not draft.is_changed(), "it is new and nothing was changed")
		team.id = "probe"
		check(team.problem() == "", "the match can play it (%s)" % team.problem())
	var twin := TeamDraft.fresh(database, 7)
	check(TeamDraft.fresh(database, 7).team.to_dict() == twin.team.to_dict(),
			"the same seed draws the same team")


func test_the_name_and_the_three_letters_go_together() -> void:
	var draft := TeamDraft.fresh(_database(), 1)
	draft.set_name("Zebra Crossing")
	check(draft.team.short_name == "ZEB", "the three letters follow the name")
	draft.set_short_name("zc1")
	check(draft.team.short_name == "ZC1", "they can be set by hand, in capitals")
	draft.set_name("Quarry Road Newts")
	check(draft.team.short_name == "ZC1", "and then stay as they were set")
	draft.set_short_name("")
	check(draft.problem_at(TeamDraft.AT_SHORT_NAME) != "", "none at all is a problem")
	draft.suggest_short_name()
	check(draft.team.short_name == "QUA", "they can be suggested anew")
	draft.set_name("Quarry Lane")
	check(draft.team.short_name == "QUA", "and follow the name again")
	check(draft.team.ground == GroundDatabase.DEFAULT_ID, "a new team plays at the ground of nobody")
	var quay := GroundDatabase.new().find("old-harbour")
	draft.set_ground(quay)
	check(draft.team.ground == quay.id and draft.team.home == quay.name,
			"until it is at home at another one")
	var before := draft.team.name
	draft.roll_name()
	check(draft.team.name != before and draft.problem() == "", "a name can be drawn")
	draft.set_name("x".repeat(60))
	check(draft.team.name.length() == TeamDraft.LONGEST_NAME, "a name has a longest length")


func test_the_budget_is_kept() -> void:
	var draft := TeamDraft.fresh(_database(), 2)
	draft.roll_squad()
	check_between(draft.left(), 0.0, 1.0, "a random squad spends the budget of the six")
	check_between(draft.left(true), 0.0, 1.0, "and that of the bench")
	check(draft.problem() == "", "and is valid (%s)" % draft.problem())
	var before := draft.points(FORWARD, &"shooting")
	var after := draft.set_points(FORWARD, &"shooting", before + 8)
	check(after <= before + 1 and draft.left() >= -0.0005,
			"with nothing left a rating does not go up (%d to %d)" % [before, after])
	var passing := draft.points(FORWARD, &"passing")
	draft.set_points(FORWARD, &"passing", passing - 10)
	check(draft.points(FORWARD, &"passing") == passing - 10, "a rating can always go down")
	after = draft.set_points(FORWARD, &"shooting", before + 8)
	check(after > before and draft.left() >= -0.0005,
			"what was saved on one rating can be spent on another")
	check(draft.set_points(SUBSTITUTE, &"pace", 99) <= roundi(TeamBudget.HIGHEST * 100.0),
			"no rating goes above the range")
	check(draft.set_points(SUBSTITUTE, &"pace", 0) == roundi(TeamBudget.LOWEST * 100.0),
			"and none below it")
	check(draft.left(true) >= -0.0005, "the bench has a budget of its own")
	check(TeamBudget.keeps_to(draft.team), "the team still keeps to the budget")


func test_the_limit_can_be_lifted() -> void:
	var database := _database()
	var draft := TeamDraft.fresh(database, 3)
	draft.set_unlimited(true)
	for rating in PlayerAttributes.NAMES:
		check(draft.set_points(0, rating, 99) == 99, "without the limit %s goes to 99" % rating)
		draft.set_points(FORWARD, rating, 99)
	check(draft.problem() == "", "a team without a limit is not over any budget")
	check(draft.save() == "", "and can be saved")
	var saved := database.find(draft.team.id)
	check(saved != null and saved.unlimited, "it is marked as a team without a limit")
	check(not TeamBudget.keeps_to(saved), "so that a competition can leave it out")
	draft.set_unlimited(false)
	check(draft.points(0, &"pace") == roundi(TeamBudget.HIGHEST * 100.0),
			"with the limit back, every rating is back in its range")
	check(draft.problem_at(TeamDraft.AT_SIX) != "", "and the team is over the budget")
	check(draft.save() != "", "and cannot be saved like that")
	check(database.find(draft.team.id).unlimited, "what was saved before is still there")
	draft.roll_squad()
	check(draft.problem() == "" and draft.save() == "" and TeamBudget.keeps_to(draft.team),
			"a squad that fits the budget makes it a team like any other again")


func test_numbers_cannot_repeat() -> void:
	var draft := TeamDraft.fresh(_database(), 4)
	var taken := draft.player(2).number
	var place := SUBSTITUTE
	var own := draft.player(place).number
	check(not draft.set_number(place, taken), "a number somebody wears is refused")
	check(draft.player(place).number == own, "and the player keeps his own")
	check(not draft.free_numbers(place).has(taken) and draft.free_numbers(place).has(own),
			"the numbers on offer are his own and the free ones")
	check(draft.free_numbers(place).size() == 99 - (TeamDatabase.SQUAD_SIZE - 1),
			"which is all but those of the eight others")
	check(draft.set_number(place, 99) and draft.player(place).number == 99,
			"a free number is taken")
	check(not draft.set_number(place, 0) and not draft.set_number(place, 100),
			"numbers go from 1 to 99")
	for seed_value in 40:
		var other := TeamDraft.fresh(_database(), seed_value)
		other.roll_squad()
		other.roll_player(seed_value % TeamDatabase.SQUAD_SIZE)
		check(not _has_repeat(_numbers(other.team)), "squad %d has no number twice" % seed_value)
	draft.team.players[1].number = draft.team.players[0].number
	check(draft.problem_at(TeamDraft.at_number(1)).contains(str(draft.player(0).number)),
			"a number that is there twice all the same is a problem, and says which")
	check(draft.save() != "" and _files().is_empty(), "and such a team is not saved")


func test_swapping_keeps_the_order_of_positions() -> void:
	var draft := TeamDraft.fresh(_database(), 5)
	var keeper := draft.player(0)
	var forward := draft.player(FORWARD)
	var substitute := draft.player(SUBSTITUTE)
	var substitute_role := substitute.role
	draft.swap(0, FORWARD)
	check(draft.player(0) == forward and draft.player(FORWARD) == keeper,
			"two starters change places")
	check(_roles(draft.team) == ORDER, "and the six are still in order")
	check(forward.is_keeper() and not keeper.is_keeper(), "each has the position of his place")
	draft.swap(FORWARD, SUBSTITUTE)
	check(draft.player(FORWARD) == substitute and draft.player(SUBSTITUTE) == keeper,
			"a starter and a substitute change places")
	check(_roles(draft.team) == ORDER, "the six are in order again")
	check(keeper.role == substitute_role, "the one who went to the bench took its position")
	check(draft.team.bench().has(keeper) and draft.team.line_up().has(substitute),
			"and who starts is who is among the first six")
	draft.swap(SUBSTITUTE, FORWARD)
	draft.swap(FORWARD, 0)
	check(draft.player(0) == keeper and keeper.is_keeper() and substitute.role == substitute_role,
			"swapping back puts everything where it was")
	draft.swap(2, 2)
	check(_roles(draft.team) == ORDER, "a player swapped with himself stays")
	for seed_value in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in 12:
			draft.swap(rng.randi_range(0, TeamDatabase.SQUAD_SIZE - 1),
					rng.randi_range(0, TeamDatabase.SQUAD_SIZE - 1))
		draft.team.id = "probe"
		check(_roles(draft.team) == ORDER and draft.team.problem() == "",
				"after any swaps the match can still play the team (%s)" % draft.team.problem())
		draft.team.id = ""


func test_a_substitute_can_be_given_a_position() -> void:
	var draft := TeamDraft.fresh(_database(), 6)
	var kinds := TeamDraft.KIND_NAMES
	check(draft.set_kind(SUBSTITUTE, 0) and draft.player(SUBSTITUTE).is_keeper(),
			"a substitute can be made a goalkeeper")
	for kind in range(1, kinds.size()):
		check(draft.set_kind(SUBSTITUTE, kind)
				and TeamDraft.kind_of(draft.player(SUBSTITUTE).role) == kind,
				"or a %s" % kinds[kind].to_lower())
	check(not draft.set_kind(1, kinds.find("Forward"))
			and draft.player(1).role == PlayerSim.Role.DEFENDER_LEFT,
			"a starter has the position of his place")
	check(not draft.set_kind(SUBSTITUTE, kinds.size()) and kinds.size() == 4,
			"and there are four kinds of position")


func test_the_formation_decides_who_starts() -> void:
	var draft := TeamDraft.fresh(_database(), 18)
	check(draft.team.formation == Formation.Kind.TWO_ONE_TWO, "a new team plays 2-1-2")
	var midfielder := draft.player(Formation.FIFTH)
	for kind: Formation.Kind in [Formation.Kind.THREE_TWO, Formation.Kind.TWO_THREE]:
		var others := draft.team.line_up()
		others.erase(midfielder)
		var wanted := draft.team.bench().filter(func(one: PlayerData) -> bool:
				return Formation.are_alike(one.role, Formation.role_at(kind, Formation.FIFTH)))
		draft.set_formation(kind)
		check(draft.team.formation == kind and wanted.has(draft.player(Formation.FIFTH)),
				"%s: the fifth man comes from the bench" % Formation.NAMES[kind])
		check(draft.team.bench().has(midfielder) and midfielder.role == PlayerSim.Role.MIDFIELDER,
				"the midfielder sits there and stays one")
		check(others.all(func(one: PlayerData) -> bool: return draft.team.line_up().has(one)),
				"and the other five start as before")
		for place in MatchSim.TEAM_SIZE:
			check(Formation.are_alike(draft.player(place).role, draft.team.role_at(place)),
					"%d is at home where he plays" % place)
		draft.set_formation(Formation.Kind.TWO_ONE_TWO)
		check(draft.player(Formation.FIFTH) == midfielder and not draft.is_changed(),
				"going back brings him back, and nothing has changed")
	# Nobody on the bench is a defender: the midfielder has to become one.
	draft.set_kind(SUBSTITUTE, TeamDraft.KIND_NAMES.find("Forward"))
	draft.set_formation(Formation.Kind.THREE_TWO)
	check(draft.player(Formation.FIFTH) == midfielder
			and Formation.is_defender(midfielder.role),
			"without somebody for it on the bench the fifth man plays there himself")


func test_a_look_is_a_complexion_and_a_hair_style() -> void:
	check(PlayerLook.COMPLEXIONS == PlayerView.SKIN_TONES.size()
			and PlayerLook.HAIR_NAMES.size() == PlayerMesh.Hair.COUNT,
			"the looks are counted as the figure has them")
	var seen := {}
	for look in PlayerLook.COUNT:
		seen[[PlayerLook.complexion(look), PlayerLook.hair_style(look)]] = true
	check(seen.size() == PlayerLook.COUNT, "every complexion goes with every hair style once")
	for look in [0, 7, 29, 30, 99, 123456789]:
		check(PlayerLook.of(PlayerLook.complexion(look), PlayerLook.hair_style(look),
				PlayerLook.face(look)) == look, "look %d is found again from its parts" % look)
		var other := PlayerLook.with_hair_style(look, PlayerLook.hair_style(look) + 1)
		check(PlayerLook.complexion(other) == PlayerLook.complexion(look)
				and PlayerLook.hair_style(other) != PlayerLook.hair_style(look)
				and PlayerLook.face(other) == PlayerLook.face(look),
				"other hair leaves the complexion and the face of look %d alone" % look)
		other = PlayerLook.with_complexion(look, PlayerLook.complexion(look) + 1)
		check(PlayerLook.hair_style(other) == PlayerLook.hair_style(look)
				and PlayerLook.complexion(other) != PlayerLook.complexion(look)
				and PlayerLook.face(other) == PlayerLook.face(look),
				"another complexion leaves hair and face of look %d alone" % look)
		other = PlayerLook.with_face(look, 41)
		check(PlayerLook.face(other) == 41 and PlayerLook.complexion(other)
				== PlayerLook.complexion(look) and PlayerLook.hair_style(other)
				== PlayerLook.hair_style(look), "another face leaves the rest of look %d alone" % look)


func test_every_hair_style_is_seen_as_often_as_it_should() -> void:
	var seen := {}
	for pair in 100:
		var look := PlayerLook.drawn(pair, 5)
		check(PlayerLook.complexion(look) == pair % 5 and PlayerLook.face(look) == 5,
				"number %d has the complexion and the face that were drawn" % pair)
		var key := [pair % 5, PlayerLook.hair_style(look)]
		seen[key] = seen.get(key, 0) + 1
	for shade in PlayerLook.COMPLEXIONS:
		var together := 0
		for style in PlayerLook.HAIR_STYLES:
			var share := int(PlayerLook.HAIR_SHARES[shade][style])
			together += share
			check(seen.get([shade, style], 0) == share, "complexion %d has %s %d times of twenty"
					% [shade, PlayerLook.HAIR_NAMES[style], share])
		check(together == 20, "the shares of complexion %d make twenty" % shade)
	var styles := {}
	for team in TeamDatabase.built_in_teams():
		for player in team.players:
			styles[PlayerLook.hair_style(player.look)] = true
	check(styles.size() == PlayerLook.HAIR_STYLES, "every hair style is worn in some team")


func test_random_players_fit_the_budget() -> void:
	var database := _database()
	for seed_value in 25:
		var draft := TeamDraft.fresh(database, seed_value)
		var place := seed_value % TeamDatabase.SQUAD_SIZE
		var before := draft.player(place).to_dict()
		draft.roll_player(place)
		check(draft.problem() == "", "a random player leaves the team valid (%s)" % draft.problem())
		check(draft.player(place).name != "" and draft.player(place).to_dict() != before,
				"he has a name and is another player than before")
		check(TeamBudget.in_range(draft.player(place)), "his ratings are in the range")
		draft.roll_squad()
		for turn in 6:
			draft.roll_player((place + turn) % TeamDatabase.SQUAD_SIZE)
		check(TeamBudget.keeps_to(draft.team),
				"random players in a full team stay within the budget (%s)"
				% TeamBudget.problem(draft.team))
	var free := TeamDraft.fresh(database, 1)
	free.set_unlimited(true)
	free.roll_squad()
	check(free.problem() == "" and not _has_repeat(_numbers(free.team)),
			"a team without a limit can be drawn as well")


func test_what_is_wrong_is_said_in_plain_words() -> void:
	var database := _database()
	var draft := TeamDraft.fresh(database, 8)
	draft.set_name("   ")
	check(draft.problem_at(TeamDraft.AT_NAME) == "The team needs a name.", "no name")
	draft.set_name("harbour herons")
	check(draft.problem_at(TeamDraft.AT_NAME).contains("already"), "a name that is taken")
	draft.set_name("Viaduct Moths")
	check(draft.problem() == "", "a good name is no problem")
	draft.set_short_name("VM")
	check(draft.problem_at(TeamDraft.AT_SHORT_NAME).contains("three letters"), "two letters")
	draft.set_short_name("VMO")
	draft.set_player_name(4, " ")
	check(draft.problem_at(TeamDraft.at_player(4)) == "Every player needs a name.", "no name")
	check(draft.problem_at(TeamDraft.at_player(3)) == "", "only where it is wrong")
	check(draft.problems().size() == 1 and draft.problems()[0][0] == TeamDraft.at_player(4),
			"each problem comes with its place")
	check(draft.save() == draft.problem() and _files().is_empty(),
			"a team with a problem is not saved")
	draft.roll_player_name(4)
	check(draft.problem() == "" and draft.player(4).name != "", "a drawn name mends it")


# --- the folder for teams ---------------------------------------------------------

func test_teams_are_saved_changed_copied_and_deleted() -> void:
	var database := _database()
	var draft := TeamDraft.fresh(database, 9)
	draft.set_name("Viaduct Moths")
	check(_files().is_empty(), "nothing is saved until it is asked for")
	check(draft.is_changed(), "a change is noticed")
	check(draft.save() == "", "a new team can be saved")
	check(draft.team.id == "viaduct-moths" and not draft.is_new() and not draft.is_changed(),
			"it has an id from its name and nothing is unsaved")
	check(_files() == PackedStringArray(["viaduct-moths.json"]), "it is one file in the folder")
	check(database.find("viaduct-moths") != null and not database.find("viaduct-moths").built_in,
			"the database has it, as a team somebody made")
	check(database.find("viaduct-moths") != draft.team,
			"what is saved is a copy: the draft can go on changing")

	var change := TeamDraft.of(database, database.find("viaduct-moths"))
	check(not change.is_new() and not change.is_changed(), "a saved team opens unchanged")
	change.set_name("Viaduct Midges")
	change.set_colour(0, Color.html("123456"))
	check(database.find("viaduct-moths").name == "Viaduct Moths", "a change waits to be saved")
	check(change.save() == "", "a changed team can be saved")
	check(_files().size() == 1 and database.find("viaduct-moths").name == "Viaduct Midges",
			"it keeps its id and its file, with the new name")
	check(database.find("viaduct-moths").shirt.is_equal_approx(Color.html("123456")),
			"and the new shirt")

	var copy := TeamDraft.copy_of(database, database.find("viaduct-moths"))
	check(copy.is_new() and copy.team.name == "Viaduct Midges 2", "a copy is a new team")
	check(copy.problem() == "" and copy.save() == "", "that can be saved as it is")
	check(_files().size() == 2 and copy.team.id == "viaduct-midges-2", "as a second file")
	var third := TeamDraft.copy_of(database, database.find("viaduct-moths"))
	check(third.team.name == "Viaduct Midges 3", "the next copy has the next number")

	database.delete_user_team("viaduct-moths")
	check(database.find("viaduct-moths") == null and _files().size() == 1,
			"a deleted team is gone, and its file with it")
	check(database.find("viaduct-midges-2") != null, "the other one is still there")
	_remove_folder()


func test_a_saved_team_reads_back_the_same() -> void:
	var database := _database()
	var draft := TeamDraft.fresh(database, 10)
	draft.set_name("Çağrı's Ferry Lane Snails")
	draft.set_ground(GroundDatabase.new().find("the-allotments"))
	draft.set_colour(4, Color.from_hsv(0.31, 0.62, 0.8))
	draft.set_player_name(2, "Łukasz Ostberg-Öz")
	draft.set_look(2, 17)
	draft.set_kind(8, 1)
	draft.swap(1, SUBSTITUTE)
	draft.set_points(0, &"handling", 77)
	check(draft.save() == "", "the team is saved (%s)" % draft.problem())
	var again := TeamDatabase.new()
	again.user_folder = FOLDER
	again.load_user_teams()
	var read := again.find(draft.team.id)
	check(read != null, "another run of the game finds it")
	if read != null:
		check(read.to_dict() == database.find(draft.team.id).to_dict(), "and it is the same team")
		check(read.players[2].name == "Łukasz Ostberg-Öz" and read.players[2].look == 17,
				"with the letters and the looks it was given")
		check(not read.built_in and not read.unlimited, "as a team somebody made, with a limit")
		var reopened := TeamDraft.of(again, read)
		check(reopened.problem() == "" and not reopened.is_changed(),
				"it opens in the editor without a problem and unchanged")
	_remove_folder()


func test_older_files_without_the_new_fields_are_read() -> void:
	var database := _database()
	var old := TeamDatabase.built_in_teams()[5].to_dict()
	old.erase("unlimited")
	old["id"] = "from-before"
	old["name"] = "From Before"
	check(not TeamData.from_dict(old).unlimited, "a team without the mark has a limit")
	old["unlimited"] = "yes"
	check(not TeamData.from_dict(old).unlimited, "and so has one whose mark makes no sense")
	old.erase("unlimited")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open(FOLDER.path_join("from-before.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var strong := TeamDatabase.built_in_teams()[5].to_dict()
	strong.erase("unlimited")
	strong["id"] = "too-good"
	strong["name"] = "Too Good"
	for player: Dictionary in strong["players"]:
		for rating in PlayerAttributes.NAMES:
			player["attributes"][rating] = 0.99
	file = FileAccess.open(FOLDER.path_join("too-good.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(strong))
	file.close()
	database.load_user_teams()
	var read := database.find("from-before")
	check(read != null and not read.unlimited and TeamBudget.keeps_to(read),
			"an older file is read as a team with a limit")
	var draft := TeamDraft.of(database, read) if read != null else TeamDraft.fresh(database, 1)
	check(draft.problem() == "" and draft.save() == "", "and can be opened and saved again")
	var of_five := TeamDatabase.built_in_teams()[5].to_dict()
	of_five.erase("formation")
	of_five["players"].remove_at(Formation.FIFTH)
	draft = TeamDraft.of(database, TeamData.from_dict(of_five))
	check(draft.team.players.size() == TeamDatabase.SQUAD_SIZE and _roles(draft.team) == ORDER
			and not draft.is_changed(),
			"a file from when five played is opened with a midfielder, in order")
	check(TeamBudget.keeps_to(draft.team) and not _has_repeat(_numbers(draft.team)),
			"who keeps to the budget and has a number of his own")
	check(database.find("too-good") != null and database.find("too-good").unlimited,
			"a file that breaks the budget is a team without a limit, whatever it says")
	_remove_folder()


func test_a_team_with_the_id_of_a_team_of_the_game_stands_in_for_it() -> void:
	var database := _database()
	var original := database.find("gasworks-comets")
	var draft := TeamDraft.of(database, original)
	draft.set_colour(0, Color.html("00ff88"))
	check(draft.save() == "", "a team of the game can be saved under its own id")
	var stand_in := database.find("gasworks-comets")
	check(not stand_in.built_in and stand_in.shirt.is_equal_approx(Color.html("00ff88")),
			"the team somebody made has taken its place")
	check(database.teams.size() == TeamDatabase.BUILT_IN.size(), "and no team is there twice")
	check(TeamsScreen.is_own(stand_in) and TeamsScreen.describe(stand_in).contains("in place of"),
			"it is listed as one's own, and says whose place it has")
	check(TeamDraft.copy_of(database, stand_in).team.id == "",
			"a copy of it is a new team with an id of its own")
	database.delete_user_team("gasworks-comets")
	var back := database.find("gasworks-comets")
	check(back != null and back.built_in and back.shirt.is_equal_approx(original.shirt),
			"deleting it brings the team of the game back")
	_remove_folder()


# --- the screens --------------------------------------------------------------------

func test_the_screens_can_be_built_and_walked_through() -> void:
	var database := _database()
	var teams := _teams_screen(database)
	_check_keyboard(teams, "the list of teams")
	var editor := teams.edit(TeamDraft.fresh(database, 11))
	editor.ensure_built()
	_check_keyboard(editor, "the editor")
	var player := editor.open_player(2)
	player.ensure_built()
	_check_keyboard(player, "the player, a starter")
	player.show_place(SUBSTITUTE)
	_check_keyboard(player, "the player, a substitute")
	var keyboard := player.name_field.open_keyboard()
	keyboard.ensure_built()
	_check_keyboard(keyboard, "the keyboard")
	check(Ui.focusable(keyboard).size() == KeyboardScreen.PAGES[0].length() + 6,
			"every key and every button of the keyboard can take the focus")
	keyboard.accept()
	player.close()
	editor.close()
	teams.select("harbour-herons")
	teams.open_current()
	var look := teams.above() as TeamEditorScreen
	look.ensure_built()
	_check_keyboard(look, "a team of the game")
	var shown := look.open_player(0)
	shown.ensure_built()
	_check_keyboard(shown, "a player of the game")
	check(not Ui.focusable(shown).has(shown.sliders[0])
			and not Ui.focusable(shown).has(shown.name_field),
			"nothing of a team of the game can be changed")
	var question := QuestionScreen.new("Sure?", "It cannot be undone.", ["Do it", "Leave it"], 0)
	question.ensure_built()
	_check_keyboard(question, "a question")
	check(question.first_focus() == question.buttons[1],
			"a question starts on the answer that changes nothing")
	question.free()
	teams.free()
	_remove_folder()


func test_the_main_menu_leads_to_the_teams() -> void:
	var menu := MainMenu.new()
	menu.ensure_built()
	check(menu.entry_button("Teams") != null, "the main menu has an entry for the teams")
	Ui.wanted_scene = ""
	menu.entry_button("Teams").pressed.emit()
	check(Ui.wanted_scene == "res://ui/teams.tscn", "it leads to their screen")
	menu.free()
	var scene := (load("res://ui/teams.tscn") as PackedScene).instantiate()
	check(scene is TeamsScreen, "which is the list of teams")
	scene.free()
	var unbuilt := TeamEditorScreen.new(TeamDraft.fresh(_database(), 1))
	unbuilt.free()
	var unseen := PlayerScreen.new(TeamDraft.fresh(_database(), 1), 0)
	unseen.free()


func test_the_list_tells_the_teams_apart() -> void:
	var database := _database()
	var own := TeamDraft.fresh(database, 12)
	own.set_name("Viaduct Moths")
	own.save()
	var teams := _teams_screen(database)
	check(teams.rows.size() == TeamDatabase.BUILT_IN.size() + 1, "every team has a row")
	check(teams.rows[0].team.id == "viaduct-moths", "one's own come first")
	check(teams.current == teams.rows[0].team and teams.rows[0].current
			and teams.first_focus() == teams.rows[0], "and the first is chosen")
	check(teams.card.tag.text == TeamsScreen.OWN and teams.open_button.text == "Change"
			and Ui.focusable(teams).has(teams.delete_button),
			"one's own team can be changed and deleted")
	check(teams.rows[0].figure.text == str(roundi(own.team.rating() * 100.0))
			and teams.rows[0].kit.shirt.is_equal_approx(own.team.shirt),
			"a row shows the kit and the rating of its team")
	teams.rows[3].focus_entered.emit()
	check(teams.current == teams.rows[3].team and teams.rows[3].current
			and not teams.rows[0].current, "going to a row chooses its team")
	check(teams.card.tag.text == TeamsScreen.OF_THE_GAME
			and teams.card.title.text == teams.rows[3].team.name,
			"the card shows it as a team of the game")
	check(teams.open_button.text == "Look at" and not Ui.focusable(teams).has(teams.delete_button),
			"which can be looked at but not deleted")
	teams.delete_current()
	check(teams.above() == null, "asking to delete it all the same does nothing")
	teams.rows[3].pressed.emit()
	var look := teams.above() as TeamEditorScreen
	check(look != null and look.read_only, "pressing the chosen row opens the team to look at")
	look.ensure_built()
	check(not Ui.focusable(look).has(look.save_button) and Ui.focusable(look).has(look.copy_button),
			"there is nothing to save there, but a copy to make")
	check(not look.save() and _files().size() == 1, "and saving it all the same does nothing")
	var source := look.draft.team.name
	look.copy_button.pressed.emit()
	var copy := teams.above() as TeamEditorScreen
	check(copy != null and copy != look and not copy.read_only and copy.draft.is_new()
			and copy.draft.team.name == source + " 2", "the copy opens as a new team to change")
	copy.ensure_built()
	copy.close()
	check(teams.rows.size() == TeamDatabase.BUILT_IN.size() + 1,
			"a copy that was not saved is not a team")
	teams.free()
	_remove_folder()


func test_the_list_names_the_files_it_leaves_out() -> void:
	var database := _database()
	var teams := _teams_screen(database)
	check(not teams.refused.visible, "usually there are none")
	teams.free()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for index in 6:
		var file := FileAccess.open(FOLDER.path_join("broken-%d.json" % index), FileAccess.WRITE)
		file.store_string("{")
		file.close()
	database.load_user_teams()
	teams = _teams_screen(database)
	var lines := teams.refused.text.split("\n")
	check(teams.refused.visible and lines[0] == "broken-0.json is left out. The file cannot be read.",
			"a file that is no team is named, with the reason (%s)" % lines[0])
	check(lines.size() == EditorParts.MOST_REFUSED + 1 and lines[-1] == "2 more files are left out.",
			"many of them are counted (%s)" % lines[-1])
	_check_keyboard(teams, "the list with files left out")
	teams.free()
	_remove_folder()


func test_a_team_that_cannot_be_deleted_is_said() -> void:
	var database := _database()
	var own := TeamDraft.fresh(database, 12)
	own.set_name("Viaduct Moths")
	own.save()
	var teams := _teams_screen(database)
	# On Windows another program that has the file open keeps it there.
	var other := FileAccess.open(FOLDER.path_join("viaduct-moths.json"), FileAccess.READ)
	teams._on_delete_answered(0, "viaduct-moths")
	other.close()
	var is_there := database.find("viaduct-moths") != null
	check(is_there == (teams.hint.text == "The team could not be deleted.")
			and is_there == (teams.rows[0].team.id == "viaduct-moths"),
			"the screen says so if the team is still there (%s)" % teams.hint.text)
	teams.select(teams.rows[2].team.id)
	check(teams.hint.text == TeamsScreen.OPEN_HINT, "until another team is chosen")
	teams.free()
	_remove_folder()


func test_the_list_shows_a_new_team_at_once() -> void:
	var database := _database()
	var teams := _teams_screen(database)
	check(teams.rows.size() == TeamDatabase.BUILT_IN.size() and teams.rows[0].team.built_in,
			"at first there are the teams of the game")
	teams.new_button.pressed.emit()
	var editor := teams.above() as TeamEditorScreen
	check(editor != null and editor.draft.is_new() and not editor.read_only,
			"a new team opens in the editor")
	editor.ensure_built()
	editor.name_field.take("Viaduct Moths")
	editor.save_button.pressed.emit()
	check(_files() == PackedStringArray(["viaduct-moths.json"]), "it is saved to the folder")
	editor.back()
	check(teams.above() == null and teams.page.visible, "leaving the editor leads back to the list")
	check(teams.row_of("viaduct-moths") != null and teams.current.id == "viaduct-moths",
			"the list shows the new team at once, and it is the one chosen")
	check(_stranded(teams).is_empty(), "and it can be reached with the keyboard")

	QuickMatchScreen.remembered = {}
	var quick := QuickMatchScreen.new()
	quick.database = database
	quick.ensure_built()
	check(quick.home.labels.has("Viaduct Moths"), "the quick match offers it straight away")
	quick.home.index = quick.home.labels.find("Viaduct Moths")
	check(quick.make_setup().teams[0].id == "viaduct-moths", "and plays it")
	quick.free()

	teams.open_button.pressed.emit()
	editor = teams.above() as TeamEditorScreen
	check(editor != null and not editor.read_only and editor.draft.team.id == "viaduct-moths",
			"one's own team opens to be changed")
	editor.ensure_built()
	editor.name_field.take("Viaduct Midges")
	editor.save()
	editor.back()
	check(teams.row_of("viaduct-moths").team.name == "Viaduct Midges",
			"a changed team shows as it is now")
	quick = QuickMatchScreen.new()
	quick.database = database
	quick.ensure_built()
	check(quick.home.labels.has("Viaduct Midges") and not quick.home.labels.has("Viaduct Moths"),
			"in the quick match as well")
	quick.free()

	teams.copy_button.pressed.emit()
	editor = teams.above() as TeamEditorScreen
	editor.ensure_built()
	check(editor.draft.team.name == "Viaduct Midges 2", "a copy is opened with a name of its own")
	editor.save()
	editor.back()
	check(teams.rows.size() == TeamDatabase.BUILT_IN.size() + 2 and _files().size() == 2,
			"and is a team once it is saved")

	teams.select("viaduct-moths")
	teams.delete_button.pressed.emit()
	var question := teams.above() as QuestionScreen
	check(question != null, "deleting a team asks first")
	question.ensure_built()
	check(question.question.contains("Viaduct Midges"), "and says which team")
	question.back()
	check(teams.above() == null and teams.row_of("viaduct-moths") != null and _files().size() == 2,
			"Escape keeps the team")
	teams.delete_button.pressed.emit()
	question = teams.above() as QuestionScreen
	question.ensure_built()
	question.buttons[0].pressed.emit()
	check(teams.row_of("viaduct-moths") == null and _files().size() == 1
			and database.find("viaduct-moths") == null, "the other answer deletes it")
	check(teams.current != null and teams.first_focus() is TeamRow,
			"and another team is chosen")
	quick = QuickMatchScreen.new()
	quick.database = database
	quick.ensure_built()
	check(not quick.home.labels.has("Viaduct Midges") and quick.home.labels.has("Viaduct Midges 2"),
			"the quick match no longer offers the deleted team")
	quick.free()
	teams.free()
	_remove_folder()


func test_the_first_tab_changes_the_names() -> void:
	var database := _database()
	var editor := _editor(TeamDraft.fresh(database, 13))
	var draft := editor.draft
	check(editor.name_field.text == draft.team.name and editor.short_field.text
			== draft.team.short_name and editor.ground_chooser.text() == draft.team.home,
			"the fields show the team")
	editor.name_field.take("Zebra Crossing")
	check(draft.team.name == "Zebra Crossing", "the name field sets the name")
	check(editor.short_field.text == "ZEB" and draft.team.short_name == "ZEB",
			"and the three letters are suggested from it")
	check(editor.card.title.text == "Zebra Crossing", "the card shows the new name")
	editor.short_field.text = "zx"
	editor.short_field.text_changed.emit("zx")
	check(editor.short_field.text == "ZX" and draft.team.short_name == "ZX",
			"what is typed for the three letters is put in capitals")
	check(editor.short_note.visible and editor.short_note.text.contains("three letters"),
			"and two letters are said to be too few, next to the field")
	editor.short_field.take("zxc")
	check(draft.team.short_name == "ZXC" and not editor.short_note.visible,
			"three letters are taken and the note goes")
	editor.name_field.take("Zebra Lane")
	check(draft.team.short_name == "ZXC", "letters set by hand do not follow the name")
	editor.short_field.take("")
	editor.short_field.focus_exited.emit()
	check(draft.team.short_name == "ZEB" and editor.short_field.text == "ZEB",
			"letters that were taken away are suggested anew")
	editor.ground_chooser.step(1)
	var chosen := Ui.grounds().home_of(draft.team)
	check(chosen.id != GroundDatabase.DEFAULT_ID and editor.ground_chooser.text() == chosen.name
			and draft.team.home == chosen.name and editor.card.home.text == chosen.name,
			"the ground can be chosen from those there are")
	draft.team.ground = "gone"
	draft.changed.emit()
	check(editor.ground_chooser.text() == "The Cage" and editor.card.home.text == "The Cage",
			"a team whose ground is gone is shown where it will play")
	editor.ground_chooser.step(1)
	var before := draft.team.name
	editor.name_dice.pressed.emit()
	check(draft.team.name != before and editor.name_field.text == draft.team.name
			and not database.has_name(draft.team.name), "the die draws another name")
	before = draft.team.name
	editor.name_field.roll_text()
	check(draft.team.name != before and editor.name_field.text == draft.team.name,
			"and so does X on a gamepad")
	editor.unlimited.button_pressed = true
	check(draft.team.unlimited and editor.meter.note.visible,
			"the switch lifts the limit, and the budget says so")
	editor.unlimited.button_pressed = false
	check(not draft.team.unlimited and not editor.meter.note.visible, "and puts it back")
	editor.free()


func test_the_first_tab_changes_the_formation() -> void:
	var database := _database()
	var editor := _editor(TeamDraft.fresh(database, 19))
	var draft := editor.draft
	editor.name_field.take("Viaduct Moths")
	check(editor.formation.text() == "2-1-2" and editor.card.lines[3][2].text == "MF",
			"the line shows how the team plays, and the card who plays where")
	check(Ui.reachable(editor.name_field).has(editor.formation),
			"the keyboard gets to the line")
	for kind: Formation.Kind in [Formation.Kind.THREE_TWO, Formation.Kind.TWO_THREE]:
		var before := draft.player(Formation.FIFTH)
		editor.formation.step(1)
		var fifth := draft.player(Formation.FIFTH)
		var short := "DF" if kind == Formation.Kind.THREE_TWO else "FW"
		check(draft.team.formation == kind and editor.formation.index == kind and fifth != before,
				"%s is taken, and somebody else starts" % Formation.NAMES[kind])
		check(editor.card.lines[3][1].text == fifth.name and editor.card.lines[3][2].text == short
				and editor.card.rating.text == str(roundi(draft.team.rating() * 100.0)),
				"the card shows him, where he plays and how good the team is now")
		check(editor.rows[3].title.text == fifth.name and editor.rows[3].spot.text == short,
				"and so does the squad on its tab")
	check(draft.is_changed() and editor.save(), "the team can be saved (%s)" % draft.problem())
	var six := _names(draft.team.line_up())
	editor.free()
	var again := TeamDatabase.new()
	again.user_folder = FOLDER
	again.load_user_teams()
	var read := again.find("viaduct-moths")
	check(read != null and read.formation == Formation.Kind.TWO_THREE
			and _names(read.line_up()) == six, "and plays like that from then on")
	var reopened := TeamDraft.of(again, read)
	check(not reopened.is_changed(), "opening it changes nothing")

	for id: String in ["parkside-hedgehogs", "gasworks-comets"]:
		var team := again.find(id)
		var look := _editor(TeamDraft.of(again, team), true)
		check(look.formation.text() == Formation.NAMES[team.formation]
				and look.card.lines[3][1].text == team.players[3].name,
				"%s: a team of the game shows how it plays" % team.name)
		check(not Ui.focusable(look).has(look.formation)
				and look.formation.mouse_filter == Control.MOUSE_FILTER_IGNORE,
				"%s: and that cannot be changed" % team.name)
		look.free()
	_remove_folder()


func test_the_second_tab_changes_the_kits() -> void:
	var editor := _editor(TeamDraft.fresh(_database(), 14))
	var draft := editor.draft
	Ui.show_tab(editor.tabs, TeamEditorScreen.KITS)
	check(editor.slots.size() == 6 and editor.swatches.size() == KitPalette.size(),
			"there are six parts and a palette")
	for index in editor.slots.size():
		var before: Array[Color] = []
		for other in 6:
			before.append(draft.colour(other))
		editor.slots[index].pressed.emit()
		check(editor.slot == index and editor.slots[index].button_pressed,
				"pressing part %d chooses it" % index)
		var wanted := (index * 5 + 3) % KitPalette.size()
		editor.swatches[wanted].pressed.emit()
		check(draft.colour(index).is_equal_approx(KitPalette.colour(wanted)),
				"a colour of the palette goes to part %d" % index)
		check(editor.swatches[wanted].current, "and is marked as the one in use")
		check(editor.slots[index].text.contains(KitPalette.COLOURS[wanted][0]),
				"the part says what its colour is called")
		for other in 6:
			if other != index:
				check(draft.colour(other).is_equal_approx(before[other]),
						"part %d is left alone" % other)
	check(editor.kit_views[0].shirt.is_equal_approx(draft.team.shirt)
			and editor.kit_views[0].shorts.is_equal_approx(draft.team.shorts)
			and editor.kit_views[0].socks.is_equal_approx(draft.team.socks),
			"the first kit is drawn in its colours")
	check(editor.kit_views[1].shirt.is_equal_approx(draft.team.second_shirt)
			and editor.kit_views[1].socks.is_equal_approx(draft.team.second_socks),
			"and the second in its own")
	editor.slots[1].pressed.emit()
	_slide(editor.mixers[0], 200.0)
	_slide(editor.mixers[1], 50.0)
	_slide(editor.mixers[2], 80.0)
	check(draft.team.shorts.is_equal_approx(Color.from_hsv(200.0 / 360.0, 0.5, 0.8)),
			"the three sliders mix any colour")
	check(editor.slots[1].text.contains(KitPalette.MIXED)
			and KitPalette.find(draft.team.shorts) < 0,
			"which is called a mix of one's own")
	_slide(editor.mixers[1], 0.0)
	check_near(editor.mixers[0].value, 200.0, 0.01, "a grey keeps its place on the hue slider")
	editor.slots[0].pressed.emit()
	editor.swatches[8].pressed.emit()
	check_near(editor.mixers[1].value, KitPalette.colour(8).s * 100.0, 2.0,
			"the sliders follow the colour of the part that is chosen")
	editor.slots[3].pressed.emit()
	editor.swatches[8].pressed.emit()
	check(draft.kits_clash() and editor.clash_note.visible,
			"two shirts of one colour are warned about")
	check(draft.problem() == "", "but they do not keep the team from being saved")
	editor.swatches[0].pressed.emit()
	check(not draft.kits_clash() and not editor.clash_note.visible,
			"shirts that differ are not")
	check(KitPalette.name_of(Color.html("d42a3c")) == "Red"
			and KitPalette.nearest(Color.html("0000ff")) >= 0, "the colours have names")
	for starter in KitPalette.STARTERS:
		check(TeamData.colour_distance(Color.html(starter[0]), Color.html(starter[3]))
				>= TeamData.KIT_CLASH, "a new team starts with two kits that differ")
	editor.free()


func test_the_third_tab_changes_the_squad() -> void:
	var editor := _editor(TeamDraft.fresh(_database(), 15))
	var draft := editor.draft
	Ui.show_tab(editor.tabs, TeamEditorScreen.SQUAD)
	check(editor.rows.size() == TeamDatabase.SQUAD_SIZE, "every player has a row")
	for place in editor.rows.size():
		check(editor.rows[place].title.text == draft.player(place).name
				and editor.rows[place].number.text == str(draft.player(place).number),
				"row %d shows its player" % place)
	check(Ui.focusable(editor).has(editor.random_squad), "the squad can be drawn here")
	Ui.show_tab(editor.tabs, TeamEditorScreen.TEAM)
	check(not Ui.focusable(editor).has(editor.random_squad), "and only here")
	Ui.show_tab(editor.tabs, TeamEditorScreen.SQUAD)

	var first := draft.player(1)
	var substitute := draft.player(SUBSTITUTE)
	editor.swaps[1].pressed.emit()
	check(editor.picked() == 1 and editor.rows[1].picked, "the arrows pick a player")
	check(editor.hint.text.contains(first.name), "and the small print says who waits")
	editor.rows[SUBSTITUTE].pressed.emit()
	check(draft.player(1) == substitute and draft.player(SUBSTITUTE) == first
			and editor.picked() == -1, "pressing another player lets the two change places")
	check(editor.rows[1].title.text == substitute.name and editor.rows[1].spot.text == "DF"
			and _roles(draft.team) == ORDER, "and the rows show it, in order")
	check(editor.above() == null, "without opening the player")
	editor.pick(2)
	editor.pick(2)
	check(editor.picked() == -1 and draft.player(2).role == 2, "picked twice, a player is let go")
	editor.pick(4)
	editor.back()
	check(editor.picked() == -1 and editor.above() == null,
			"Escape lets him go as well, and does not leave the editor for it")

	editor.rows[3].focus_entered.emit()
	check(editor.side_name.text == draft.player(3).name and editor.figure.figure != null,
			"going to a row shows the player beside the list")
	var names: Array[String] = []
	for player in draft.team.players:
		names.append(player.name)
	editor.random_squad.pressed.emit()
	var changed := 0
	for place in names.size():
		if draft.player(place).name != names[place]:
			changed += 1
		check(editor.rows[place].title.text == draft.player(place).name,
				"row %d shows the new player" % place)
	check(changed >= names.size() - 1 and draft.problem() == "" and draft.left() < 1.0,
			"the squad is drawn anew in one press, within the budget")

	editor.rows[SUBSTITUTE].pressed.emit()
	var player := editor.above() as PlayerScreen
	check(player != null and player.place == SUBSTITUTE, "pressing a row opens its player")
	player.ensure_built()
	player.name_field.take("Somebody Else")
	player.close()
	check(editor.above() == null and editor.rows[SUBSTITUTE].title.text == "Somebody Else",
			"and what was changed there shows in the row afterwards")
	editor.free()


func test_a_player_is_changed_on_his_own_screen() -> void:
	var draft := TeamDraft.fresh(_database(), 16)
	var screen := PlayerScreen.new(draft, SUBSTITUTE)
	screen.ensure_built()
	var player := draft.player(SUBSTITUTE)
	check(screen.name_field.text == player.name and screen.number.text() == str(player.number)
			and screen.kind.text() == TeamDraft.KIND_NAMES[TeamDraft.kind_of(player.role)],
			"the screen shows the player")
	for i in screen.sliders.size():
		check(roundi(screen.sliders[i].value)
				== draft.points(SUBSTITUTE, PlayerAttributes.NAMES[i]),
				"and his %s as it is" % PlayerAttributes.NAMES[i])
	screen.name_field.take("Ferdinand Example")
	check(player.name == "Ferdinand Example", "the name field sets his name")
	screen.name_dice.pressed.emit()
	check(player.name != "Ferdinand Example" and screen.name_field.text == player.name,
			"the die draws another one")
	var number := player.number
	screen.number.step(1)
	check(player.number != number and not _has_repeat(_numbers(draft.team)),
			"the number goes on to the next one nobody wears")
	for label in screen.number.labels:
		for other in TeamDatabase.SQUAD_SIZE:
			check(other == SUBSTITUTE or int(label) != draft.player(other).number,
					"a number somebody else wears is not on offer")
	var kind := TeamDraft.kind_of(player.role)
	screen.kind.step(1)
	check(TeamDraft.kind_of(player.role) == (kind + 1) % TeamDraft.KIND_NAMES.size(),
			"a substitute gets another position")
	var look := player.look
	screen.complexion.step(1)
	check(PlayerLook.complexion(player.look) != PlayerLook.complexion(look)
			and PlayerLook.hair_style(player.look) == PlayerLook.hair_style(look),
			"skin, hair colour and boots change together, and the hair style stays")
	look = player.look
	screen.hair.step(1)
	check(PlayerLook.hair_style(player.look) != PlayerLook.hair_style(look)
			and PlayerLook.complexion(player.look) == PlayerLook.complexion(look),
			"the hair style changes and the rest stays")
	look = player.look
	screen.face.step(1)
	check(PlayerLook.face(player.look) == 1 and PlayerLook.with_face(player.look,
			PlayerLook.face(look)) == look, "he gets another face, and nothing else changes")
	screen.face.step(-1)
	check(player.look == look, "and can have his own back")
	screen.face.focus_entered.emit()
	check(screen.figure.close_up, "the camera goes up to a face that is being chosen")
	screen.face.focus_exited.emit()
	check(not screen.figure.close_up, "and back again")
	check(screen.figure.figure != null, "the figure of the match stands beside him")
	var figure := screen.figure.figure
	screen.name_field.take("Same Look")
	check(screen.figure.figure == figure, "and is only made anew for a new look")

	for i in screen.sliders.size():
		var before: Array[int] = []
		for rating in PlayerAttributes.NAMES:
			before.append(draft.points(SUBSTITUTE, rating))
		_slide(screen.sliders[i], before[i] - 3.0)
		for other in before.size():
			check(draft.points(SUBSTITUTE, PlayerAttributes.NAMES[other])
					== before[other] - (3 if other == i else 0),
					"slider %d changes %s and nothing else" % [i, PlayerAttributes.NAMES[i]])
		check(screen.values[i].text == str(before[i] - 3), "and its figure follows")
	check(screen.overall.text.contains(str(roundi(player.rating() * 100.0))),
			"his overall rating is shown")

	draft.roll_squad()
	var pace := draft.points(SUBSTITUTE, &"pace")
	_slide(screen.sliders[0], pace + 12.0)
	check(draft.points(SUBSTITUTE, &"pace") <= pace + 1
			and roundi(screen.sliders[0].value) <= pace + 1,
			"with no points left the slider goes back")
	check(screen.budget_note.visible and screen.budget_note.text == PlayerScreen.NO_POINTS,
			"and the screen says why")
	_slide(screen.sliders[0], pace - 5.0)
	check(not screen.budget_note.visible, "going down is fine again")

	var name := player.name
	screen.random.pressed.emit()
	check(draft.player(SUBSTITUTE).name != name and draft.problem() == "",
			"a random player is drawn in one press (%s)" % draft.problem())
	screen.which.step(1)
	check(screen.place == SUBSTITUTE + 1
			and screen.name_field.text == draft.player(SUBSTITUTE + 1).name,
			"the chooser below the figure goes to the next player")
	screen.step(1)
	check(screen.place == 0 and screen.which.index == 0, "and after the last comes the first")
	check(not Ui.focusable(screen).has(screen.kind) and screen.kind_note.visible,
			"a starter's position cannot be chosen, and the screen says why")
	check(_stranded(screen).is_empty(), "the rest can still be reached")
	screen.free()


func test_a_team_with_a_problem_cannot_be_saved_and_says_why() -> void:
	var database := _database()
	var editor := _editor(TeamDraft.fresh(database, 17))
	var draft := editor.draft
	Ui.show_tab(editor.tabs, TeamEditorScreen.SQUAD)
	editor.name_field.take("")
	check(editor.name_note.visible and editor.name_note.text == "The team needs a name.",
			"a missing name is said next to the name, as soon as it is missing")
	check(not editor.save() and _files().is_empty() and draft.is_new(),
			"and the team is not saved")
	check(editor.tabs.current_tab == TeamEditorScreen.TEAM
			and editor.first_focus() == editor.name_field,
			"saving goes to where the problem is")
	check(editor.hint.text == "The team needs a name.", "and says it once more")
	editor.name_field.take("Harbour Herons")
	check(editor.name_note.text.contains("already") and not editor.save(),
			"a name another team has is a problem too")
	editor.name_field.take("Viaduct Moths")
	check(not editor.name_note.visible, "a good name takes the note away")

	draft.set_player_name(6, "")
	check(editor.rows[6].title.text == "No name yet",
			"a player without a name is marked in the list")
	check(not editor.save() and editor.tabs.current_tab == TeamEditorScreen.SQUAD
			and editor.first_focus() == editor.rows[6], "and saving goes to him")
	var player := editor.open_player(6)
	player.ensure_built()
	check(player.name_note.visible and player.name_note.text == "Every player needs a name.",
			"his own screen says it next to his name")
	player.name_dice.pressed.emit()
	check(not player.name_note.visible, "until he has one")
	player.close()

	draft.roll_squad()
	check(editor.six_note.text == TeamEditorScreen.SIX,
			"a squad that fits is not marked")
	draft.set_unlimited(true)
	for rating in PlayerAttributes.NAMES:
		draft.set_points(2, rating, 99)
	draft.set_unlimited(false)
	check(editor.six_note.text.contains("more than the budget allows"),
			"too many points are said above the six who cost them")
	check(editor.meter.figures[0].text.ends_with("over"), "and the budget shows how many")
	check(not editor.save() and _files().is_empty() and editor.hint.text == editor.six_note.text,
			"such a team is not saved either")
	player = editor.open_player(2)
	player.ensure_built()
	check(player.budget_note.visible and player.budget_note.text == editor.six_note.text,
			"the player's screen says it below his ratings")
	for i in player.sliders.size():
		_slide(player.sliders[i], 60.0)
	check(not player.budget_note.visible, "until the ratings are low enough")
	player.close()
	check(editor.six_note.text == TeamEditorScreen.SIX, "then the mark goes")
	check(editor.save() and _files().size() == 1, "and the team can be saved")
	check(editor.hint.text.begins_with("Saved"), "which the editor says")
	editor.free()
	_remove_folder()


func test_leaving_with_changes_asks_first() -> void:
	var database := _database()
	var teams := _teams_screen(database)
	var editor := teams.edit(TeamDraft.fresh(database, 18))
	editor.ensure_built()
	editor.back()
	check(teams.above() == null and _files().is_empty(),
			"a new team that was not touched is left without a question, and is no team")

	editor = teams.edit(TeamDraft.fresh(database, 18))
	editor.ensure_built()
	editor.name_field.take("Viaduct Moths")
	editor.back()
	var question := editor.above() as QuestionScreen
	check(question != null, "leaving with changes asks")
	question.ensure_built()
	check(question.answers.size() == 3 and question.first_focus() == question.buttons[2],
			"with three answers, starting on the one that stays")
	question.back()
	check(editor.above() == null and teams.above() == editor, "Escape stays in the editor")
	editor.back()
	question = editor.above() as QuestionScreen
	question.ensure_built()
	question.buttons[1].pressed.emit()
	check(teams.above() == null and _files().is_empty() and teams.row_of("viaduct-moths") == null,
			"leaving without saving leaves nothing behind")

	editor = teams.edit(TeamDraft.fresh(database, 18))
	editor.ensure_built()
	editor.name_field.take("")
	editor.back()
	question = editor.above() as QuestionScreen
	question.ensure_built()
	question.buttons[0].pressed.emit()
	check(teams.above() == editor and _files().is_empty() and editor.name_note.visible,
			"saving and leaving with a problem stays and shows the problem")
	editor.name_field.take("Viaduct Moths")
	editor.back()
	question = editor.above() as QuestionScreen
	question.ensure_built()
	question.buttons[0].pressed.emit()
	check(teams.above() == null and _files().size() == 1 and teams.row_of("viaduct-moths") != null,
			"without one it saves, leaves, and the list shows the team")

	teams.select("viaduct-moths")
	teams.open_current()
	editor = teams.above() as TeamEditorScreen
	editor.ensure_built()
	editor.back()
	check(teams.above() == null,
			"a team that was opened and not changed is left without a question")
	teams.free()
	_remove_folder()


# --- writing --------------------------------------------------------------------------

func test_the_keyboard_on_the_screen_writes_a_name() -> void:
	var heard: Array[String] = []
	var keyboard := KeyboardScreen.new("Name", "", 12)
	keyboard.done.connect(func(text: String) -> void: heard.append(text))
	keyboard.ensure_built()
	check(keyboard.letter_of(10) == "Q", "a name starts with a capital")
	keyboard.keys[10].pressed.emit()
	check(keyboard.text == "Q" and keyboard.letter_of(11) == "w", "and goes on in small letters")
	keyboard.keys[11].pressed.emit()
	keyboard.space.pressed.emit()
	check(keyboard.text == "Qw " and keyboard.letter_of(20) == "A",
			"after a space comes a capital again")
	keyboard.shift.pressed.emit()
	check(keyboard.letter_of(20) == "a", "unless it is switched off")
	keyboard.keys[20].pressed.emit()
	keyboard.other_page.pressed.emit()
	check(keyboard.letter_of(0) == "ä" and keyboard.keys[0].text == "ä",
			"the second set of keys has the letters with marks")
	keyboard.keys[0].pressed.emit()
	keyboard.delete.pressed.emit()
	check(keyboard.text == "Qw a", "Delete takes the last letter away")
	for i in 20:
		keyboard.type("x")
	check(keyboard.text.length() == 12, "the text is no longer than the field allows")
	keyboard.finish.pressed.emit()
	check(heard == ["Qw axxxxxxxx"], "Done hands the text back")
	keyboard.free()

	var capitals := KeyboardScreen.new("Three letters", "AB", 3, true)
	capitals.ensure_built()
	check(capitals.letter_of(12) == "E" and not Ui.focusable(capitals).has(capitals.shift),
			"a field of capitals has capitals only")
	capitals.keys[12].pressed.emit()
	capitals.back()
	check(capitals.text == "ABE", "the keys write after what was there")
	capitals.free()


func test_a_text_field_takes_what_the_keyboard_on_the_screen_wrote() -> void:
	var draft := TeamDraft.fresh(_database(), 19)
	var editor := _editor(draft)
	var keyboard := editor.name_field.open_keyboard()
	check(keyboard != null and editor.above() == keyboard, "A on a gamepad opens the keyboard")
	keyboard.ensure_built()
	check(keyboard.text == draft.team.name and keyboard.longest == TeamDraft.LONGEST_NAME,
			"it starts with the text of the field and knows how long it may get")
	for i in 40:
		keyboard.erase()
	for letter in "Moths":
		keyboard.type(letter)
	keyboard.accept()
	check(editor.above() == null and draft.team.name == "Moths"
			and editor.name_field.text == "Moths",
			"Done puts the text into the field and the team")
	keyboard = editor.short_field.open_keyboard()
	keyboard.ensure_built()
	check(keyboard.capitals_only and keyboard.longest == 3,
			"the three letters are written in capitals")
	keyboard.back()
	check(editor.above() == null and draft.team.short_name == "MOT",
			"leaving the keyboard changes nothing")
	editor.free()
	var locked := _editor(TeamDraft.of(_database(), TeamDatabase.built_in_teams()[0]), true)
	check(locked.name_field.open_keyboard() == null and locked.above() == null,
			"a field that cannot be changed opens no keyboard")
	locked.free()


func test_a_held_direction_counts_again_and_again() -> void:
	var repeat := PadRepeat.new()
	check(repeat.advance(1.0) == 0, "nothing held, nothing repeated")
	repeat.hold(&"ui_down")
	check(repeat.advance(PadRepeat.DELAY * 0.5) == 0, "a short press counts once")
	check(repeat.advance(PadRepeat.DELAY * 0.5 + 0.001) == 1, "after a while it counts again")
	var slow := repeat.advance(0.5)
	check_between(slow, 3, 6, "slowly at first")
	repeat.advance(1.0)
	var fast := repeat.advance(0.5)
	check(fast > slow * 2, "then quickly (%d against %d)" % [fast, slow])
	repeat.hold(&"")
	check(repeat.advance(1.0) == 0, "and stops when the direction is let go")
	var key := PadRepeat.repeat_of(&"ui_left")
	check(key.is_action_pressed(&"ui_left", true) and key.echo,
			"what it sends is the arrow key, held down")
	repeat.free()
