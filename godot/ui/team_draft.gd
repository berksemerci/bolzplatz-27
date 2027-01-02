# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamDraft
extends RefCounted
## A team while somebody makes or changes it: a copy for the editor to work
## on, every change the editor can make to it, and the checks it has to pass
## before it is saved. Nothing reaches the teams of the game before `save`.
##
## The draft keeps the squad at nine. The first six places are the goalkeeper,
## two defenders, the fifth man and two forwards who start, in the order the
## match wants them (see TeamData.line_up); the other three are the bench.
## A position belongs to its place: two players who swap places swap
## positions, so the six who start are always in that order. What the fifth man
## plays depends on the formation.
##
## Ratings are counted in whole points from 0 to 100. Unless the team is
## `unlimited`, no change leads out of the budget (see TeamBudget).

## Sent after every change.
signal changed

## The four kinds of position, as they are named and chosen.
const KIND_NAMES: PackedStringArray = [
	"Goalkeeper", "Defender", "Midfielder", "Forward"]
const KIND_SHORT: PackedStringArray = ["GK", "DF", "MF", "FW"]
## The six colours of a team, in the order of `colour` and `set_colour`.
const COLOURS: Array[StringName] = [
	&"shirt", &"shorts", &"socks", &"second_shirt", &"second_shorts", &"second_socks"]
const COLOUR_NAMES: PackedStringArray = ["Shirt", "Shorts", "Socks", "Shirt", "Shorts", "Socks"]
## Where a problem lies, for `problem_at`.
const AT_NAME := "name"
const AT_SHORT_NAME := "short_name"
const AT_SIX := "six"
const AT_BENCH := "bench"
## Ratings of a team without a limit go from here to there.
const FREE_LOWEST := 1
const FREE_HIGHEST := 99
## What a player of a new team costs, so that there are points left to give.
const NEW_STARTER := 64.0
const NEW_SUBSTITUTE := 62.0
const LONGEST_NAME := 24
const LONGEST_PLAYER_NAME := 22

var database: TeamDatabase
## The copy that is worked on.
var team: TeamData
## Where every random choice comes from.
var rng := RandomNumberGenerator.new()

## The team as it was when it was opened or saved last.
var _as_saved := ""
## True while the three letters are the ones suggested for the name.
var _short_name_follows := false


## A new team: a name, a kit and a squad drawn at random, good enough for the
## middle of a league, with points left to make it better.
static func fresh(from: TeamDatabase, seed_value := -1) -> TeamDraft:
	var draft := TeamDraft.new()
	draft.database = from
	draft._seed(seed_value)
	draft.team = TeamData.new()
	draft.team.built_in = false
	draft.team.name = draft._free_team_name()
	var ground := Ui.grounds().default_ground()
	draft.team.ground = ground.id
	draft.team.home = ground.name
	draft.team.short_name = from.short_name_for(draft.team.name)
	draft._short_name_follows = true
	var kit: Array = KitPalette.STARTERS[draft.rng.randi_range(0, KitPalette.STARTERS.size() - 1)]
	for slot in COLOURS.size():
		draft.team.set(COLOURS[slot], Color.html(kit[slot]))
	for place in TeamDatabase.SQUAD_SIZE:
		var added := PlayerData.new()
		added.role = TeamDatabase.ROLES[place] as PlayerSim.Role
		draft.team.players.append(added)
	draft._draw_squad(NEW_STARTER, NEW_SUBSTITUTE)
	draft._as_saved = draft._written()
	return draft


## A new team that starts as a copy of another one.
static func copy_of(from: TeamDatabase, source: TeamData, seed_value := -1) -> TeamDraft:
	var draft := of(from, source, seed_value)
	draft.team.id = ""
	draft.team.name = from.free_name(source.name.left(LONGEST_NAME - 3).strip_edges() + " 2")
	draft.team.short_name = from.short_name_for(draft.team.name)
	draft._short_name_follows = true
	draft._as_saved = draft._written()
	return draft


## A team that is there already, to change it or to look at it.
static func of(from: TeamDatabase, source: TeamData, seed_value := -1) -> TeamDraft:
	var draft := TeamDraft.new()
	draft.database = from
	draft._seed(seed_value)
	draft.team = TeamData.from_dict(source.to_dict())
	draft.team.built_in = false
	draft._tidy()
	draft._as_saved = draft._written()
	return draft


## True for a team that has not been saved yet.
func is_new() -> bool:
	return team.id == ""


## True if something was changed since the team was opened or saved.
func is_changed() -> bool:
	return _written() != _as_saved


# --- the team -------------------------------------------------------------------

func set_name(text: String) -> void:
	team.name = text.left(LONGEST_NAME)
	if _short_name_follows:
		team.short_name = database.short_name_for(team.name, team.id)
	changed.emit()


## Sets the three letters. Left empty, they follow the name again.
func set_short_name(text: String) -> void:
	team.short_name = text.strip_edges().to_upper().left(3)
	_short_name_follows = team.short_name == ""
	changed.emit()


## Puts the three letters back to the ones suggested for the name.
func suggest_short_name() -> void:
	_short_name_follows = true
	team.short_name = database.short_name_for(team.name, team.id)
	changed.emit()


## Makes the team at home at a ground.
func set_ground(ground: GroundData) -> void:
	team.ground = ground.id
	team.home = ground.name
	changed.emit()


## Makes the team play in another formation. The fifth man changes places with
## somebody on the bench who is at home in the position that is wanted now; if
## there is nobody, he plays there himself from now on.
func set_formation(kind: Formation.Kind) -> void:
	team.take_formation(kind)
	_give_positions()
	changed.emit()


## Draws another name for the team.
func roll_name() -> void:
	set_name(_free_team_name())


## One of the six colours of the team, by its place in `COLOURS`.
func colour(slot: int) -> Color:
	return team.get(COLOURS[slot])


func set_colour(slot: int, new_colour: Color) -> void:
	team.set(COLOURS[slot], Color(new_colour, 1.0))
	changed.emit()


## True if the two shirts look so much alike that the team has no kit to
## change into against a team in the same colours.
func kits_clash() -> bool:
	return TeamData.colour_distance(team.shirt, team.second_shirt) < TeamData.KIT_CLASH


## Lifts the limit on ratings or puts it back. A team that gets its limit
## back has every rating brought into the range the limit allows; whether it
## can pay for them is for `problems` to say.
func set_unlimited(on: bool) -> void:
	team.unlimited = on
	if not on:
		for one in team.players:
			for rating in PlayerAttributes.NAMES:
				one.attributes.set(rating, clampf(one.attributes.get(rating),
						TeamBudget.LOWEST, TeamBudget.HIGHEST))
	changed.emit()


## The points left for the six who start, or for the bench.
func left(bench := false) -> float:
	return TeamBudget.left(team, bench)


# --- the squad ------------------------------------------------------------------

## True for a place among the six who start.
static func starts(place: int) -> bool:
	return place < MatchSim.TEAM_SIZE


## Which of the four kinds of position a role is.
static func kind_of(role: int) -> int:
	return int(CareerPlayer.group_of(role as PlayerSim.Role))


func player(place: int) -> PlayerData:
	return team.players[place]


func set_player_name(place: int, text: String) -> void:
	team.players[place].name = text.left(LONGEST_PLAYER_NAME)
	changed.emit()


## Draws another name for a player.
func roll_player_name(place: int) -> void:
	team.players[place].name = ""
	team.players[place].name = _free_player_name()
	changed.emit()


## The numbers a player can wear: his own and all that nobody else has.
func free_numbers(place: int) -> Array[int]:
	var taken := {}
	for other in team.players.size():
		if other != place:
			taken[team.players[other].number] = true
	var free: Array[int] = []
	for number in range(1, 100):
		if not taken.has(number):
			free.append(number)
	return free


## Gives a player a number. A number somebody else wears is refused.
func set_number(place: int, number: int) -> bool:
	if not free_numbers(place).has(number):
		return false
	team.players[place].number = number
	changed.emit()
	return true


## Makes a player on the bench a goalkeeper, a defender, a midfielder or a
## forward. Those who start have the position of their place.
func set_kind(place: int, kind: int) -> bool:
	if starts(place) or kind < 0 or kind >= TeamBudget.KINDS.size():
		return false
	if kind_of(team.players[place].role) != kind:
		team.players[place].role = TeamBudget.KINDS[kind] as PlayerSim.Role
	changed.emit()
	return true


func set_look(place: int, look: int) -> void:
	team.players[place].look = look
	changed.emit()


## One rating of a player in whole points.
func points(place: int, rating: StringName) -> int:
	return roundi(team.players[place].attributes.get(rating) * 100.0)


## The lowest and the highest a rating can be set to at all.
func lowest_points() -> int:
	return FREE_LOWEST if team.unlimited else roundi(TeamBudget.LOWEST * 100.0)


func highest_points() -> int:
	return FREE_HIGHEST if team.unlimited else roundi(TeamBudget.HIGHEST * 100.0)


## Sets one rating of a player and returns what it is now: the value asked
## for, or as near to it as the range and the budget allow.
func set_points(place: int, rating: StringName, wanted: int) -> int:
	var attributes := team.players[place].attributes
	var before := points(place, rating)
	var now := clampi(wanted, lowest_points(), highest_points())
	attributes.set(rating, now / 100.0)
	if not team.unlimited:
		while now > before and left(not starts(place)) < -0.0005:
			now -= 1
			attributes.set(rating, now / 100.0)
	changed.emit()
	return now


## Lets two players change places: who starts and who sits on the bench, or
## who plays where. Each takes the position of the place he comes to.
func swap(first: int, second: int) -> void:
	if first == second:
		return
	var one := team.players[first]
	var other := team.players[second]
	var role := one.role
	one.role = other.role
	other.role = role
	team.players[first] = other
	team.players[second] = one
	changed.emit()


## Draws a player anew: name, number, look and ratings that can be paid for
## with what he costs now and what is left.
func roll_player(place: int) -> void:
	var bench := not starts(place)
	var allowance := TeamBudget.price(team.players[place]) + left(bench)
	var share := TeamBudget.allowed(team, bench) \
			/ (team.bench().size() if bench else MatchSim.TEAM_SIZE)
	_draw_player(place, minf(allowance, share + rng.randf_range(-5.0, 5.0)))
	changed.emit()


## Draws the whole squad anew and spends the budget on it.
func roll_squad() -> void:
	_draw_squad(TeamBudget.allowed(team) / MatchSim.TEAM_SIZE,
			TeamBudget.allowed(team, true) / team.bench().size())
	changed.emit()


# --- what is wrong ----------------------------------------------------------------

## Where a player's name is, for `problem_at`.
static func at_player(place: int) -> String:
	return "player/%d" % place


## Where a player's number is.
static func at_number(place: int) -> String:
	return "number/%d" % place


## Everything that keeps the team from being saved: for each the place where
## it lies and a sentence that says what it is.
func problems() -> Array[Array]:
	var found: Array[Array] = []
	var name := team.name.strip_edges()
	if name == "":
		found.append([AT_NAME, "The team needs a name."])
	elif database.has_name(name, team.id):
		found.append([AT_NAME, "Another team is called %s already." % name])
	if team.short_name.length() != 3:
		found.append([AT_SHORT_NAME, "The short name needs three letters."])
	for place in team.players.size():
		if team.players[place].name.strip_edges() == "":
			found.append([at_player(place), "Every player needs a name."])
		for other in place:
			if team.players[other].number == team.players[place].number:
				found.append([at_number(place),
						"Two players wear the number %d." % team.players[place].number])
				break
	if not team.unlimited:
		for bench: bool in [false, true]:
			var over := -left(bench)
			if over > 0.0005:
				found.append([AT_BENCH if bench else AT_SIX,
						"%s %s more than the budget allows." % [
						"The bench costs" if bench else "The six who start cost",
						TeamBudget.points(over)]])
	return found


## The first thing that is wrong, or "" if the team can be saved.
func problem() -> String:
	var found := problems()
	return found[0][1] if not found.is_empty() else ""


## What is wrong at one place, or "".
func problem_at(where: String) -> String:
	for entry in problems():
		if entry[0] == where:
			return entry[1]
	return ""


## Saves the team to the teams of the game and their folder. Returns what
## keeps it from being saved, or "" if it was.
func save() -> String:
	var wrong := problem()
	if wrong != "":
		return wrong
	var saved := TeamData.from_dict(team.to_dict())
	saved.name = saved.name.strip_edges()
	if saved.id == "":
		saved.id = database.free_id(saved.name)
	wrong = database.save_user_team(saved)
	if wrong != "":
		return wrong
	team.id = saved.id
	team.name = saved.name
	_as_saved = _written()
	return ""


# --- inside -----------------------------------------------------------------------

func _seed(seed_value: int) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func _written() -> String:
	return JSON.stringify(team.to_dict())


## Brings a team into the shape the editor works with: nine players, the
## six who start in the positions of their places, ratings in whole points.
func _tidy() -> void:
	team.players.resize(mini(team.players.size(), TeamDatabase.SQUAD_SIZE))
	while team.players.size() < TeamDatabase.SQUAD_SIZE:
		var place := team.players.size()
		var added := PlayerData.new()
		added.role = TeamDatabase.ROLES[place] as PlayerSim.Role
		added.number = 0
		team.players.append(added)
		_draw_player(place, NEW_SUBSTITUTE)
	for place in team.players.size():
		var one := team.players[place]
		for rating in PlayerAttributes.NAMES:
			one.attributes.set(rating, roundi(one.attributes.get(rating) * 100.0) / 100.0)
	_give_positions()


## Gives those who start the positions of their places.
func _give_positions() -> void:
	for place in MatchSim.TEAM_SIZE:
		var one := team.players[place]
		var wanted := team.role_at(place)
		if place != Formation.FIFTH or not Formation.are_alike(one.role, wanted):
			one.role = Formation.home_role(wanted)


## A name for the team that no other team has.
func _free_team_name() -> String:
	var own_id := team.id if team != null else ""
	for attempt in 40:
		var name := TeamDatabase.make_team_name(rng)
		if not database.has_name(name, own_id):
			return name
	return database.free_name(TeamDatabase.make_team_name(rng))


## A name for a player that no other player of the squad has.
func _free_player_name() -> String:
	var name := TeamDatabase.make_name(rng)
	for attempt in 40:
		var taken := false
		for other in team.players:
			if other.name == name:
				taken = true
		if not taken:
			break
		name = TeamDatabase.make_name(rng)
	return name


## Draws every player anew: the starters cost `starter` points each on
## average and the bench `substitute`, some more and some less.
func _draw_squad(starter: float, substitute: float) -> void:
	for one in team.players:
		one.name = ""
		one.number = 0
	for bench: bool in [false, true]:
		var places: Array[int] = []
		var shares: Array[float] = []
		var mean := 0.0
		for place in team.players.size():
			if starts(place) != bench:
				places.append(place)
				shares.append(rng.randf_range(-5.0, 5.0))
				mean += shares[-1] / (team.bench().size() if bench else MatchSim.TEAM_SIZE)
		for i in places.size():
			_draw_player(places[i], (substitute if bench else starter) + shares[i] - mean)


## Draws one player anew: a name, a number nobody wears, a look, and ratings
## that cost `worth` points or a little less. In a team without a limit the
## ratings are of any height.
func _draw_player(place: int, worth: float) -> void:
	var one := team.players[place]
	var drawn := TeamDatabase.make_player(rng, one.role, clampf(worth / 100.0 - 0.03, 0.25, 0.9))
	one.attributes = drawn.attributes
	one.look = PlayerLook.drawn(rng.randi_range(0, 99), hash(rng.state))
	one.name = ""
	one.name = _free_player_name()
	one.number = _draw_number(place)
	for rating in PlayerAttributes.NAMES:
		var value := roundi(one.attributes.get(rating) * 100.0)
		if team.unlimited:
			value = rng.randi_range(30, FREE_HIGHEST)
		one.attributes.set(rating, value / 100.0)
	if not team.unlimited:
		_fit(one, maxf(worth, 30.0))


## A number for a player: most often the 1 for the goalkeeper who starts and
## a low number for everybody else.
func _draw_number(place: int) -> int:
	var free := free_numbers(place)
	if place == 0 and free.has(1) and rng.randf() < 0.8:
		return 1
	var usual: Array[int] = []
	for number in free:
		if number >= 2 and number <= 30:
			usual.append(number)
	if usual.is_empty() or rng.randf() < 0.1:
		return free[rng.randi_range(0, free.size() - 1)]
	return usual[rng.randi_range(0, usual.size() - 1)]


## Moves single ratings of a player up or down by a point until he costs
## `worth` points, or so little less that no rating can make up for it.
func _fit(one: PlayerData, worth: float) -> void:
	var low := roundi(TeamBudget.LOWEST * 100.0)
	var high := roundi(TeamBudget.HIGHEST * 100.0)
	var count := PlayerAttributes.NAMES.size()
	for step in 4000:
		var price := TeamBudget.price(one)
		var by := 0
		if price > worth + 0.0005:
			by = -1
		elif price < worth - 0.0005:
			by = 1
		else:
			return
		var moved := false
		var first := rng.randi_range(0, count - 1)
		for turn in count:
			var rating := PlayerAttributes.NAMES[(first + turn) % count]
			var value := roundi(one.attributes.get(rating) * 100.0)
			if value + by < low or value + by > high:
				continue
			one.attributes.set(rating, (value + by) / 100.0)
			var after := TeamBudget.price(one)
			if (by < 0 and after < price - 0.0005) \
					or (by > 0 and after > price + 0.0005 and after <= worth + 0.0005):
				moved = true
				break
			one.attributes.set(rating, value / 100.0)
		if not moved:
			return
