# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerPlayer
extends RefCounted
## One player as a career knows him: the player a match is played with, and
## with him what only the years bring: his age, what he has played and
## scored, and how he changed last summer.
##
## His age is kept here, with all the rest that a career needs to know about a
## player. Outside a career no time passes. PlayerData.age only says how old he
## is drawn, and always follows this one.

const UNKNOWN := -1

## The kinds of position a squad needs.
enum Group { KEEPER, DEFENDER, MIDFIELDER, FORWARD }

## A key no other player of the career has, whatever he is called. Goals and
## matches are counted by it, so two players of the same name stay apart.
var id := 0
## Name, number, position, ratings and look: what the rest of the game knows.
var data := PlayerData.new():
	set(value):
		data = value
		data.age = age
## His age in the season that is being played.
var age := 24:
	set(value):
		age = value
		data.age = age
## The rating he can grow to at best. It is not meant to be shown: what a
## person sees of a youngster is what he can do today.
var potential := 0.6
## The first season he plays for the team he is in; 1 for those who were
## there when the career started.
var joined := 1
## Matches he started and goals he scored in this career, for whichever team.
var matches := 0
var goals := 0
## The same for the season that is being played, or in the summer for the
## one that has just ended.
var season_matches := 0
var season_goals := 0
## How long those matches were together, counted in matches of the usual
## length, how many goals his team let in in them, and how often he won the
## ball. The last two are UNKNOWN if a season was saved before they were
## counted.
var season_length := 0.0
var season_conceded := 0
var season_balls_won := 0
## How fast the last season let him learn, 1 for an ordinary one: see
## SeasonForm.
var form := 1.0
## True in the summer after his last season, until somebody has his place.
var retiring := false
## How his ratings moved last summer: for every rating that changed, by its
## name, by how much. Empty for somebody who has not been through a summer
## with this career.
var changes := {}


func _init() -> void:
	data.age = age


func rating() -> float:
	return data.rating()


func group() -> Group:
	return group_of(data.role)


static func group_of(role: PlayerSim.Role) -> Group:
	if role == PlayerSim.Role.KEEPER:
		return Group.KEEPER
	if role == PlayerSim.Role.MIDFIELDER:
		return Group.MIDFIELDER
	return Group.DEFENDER if Formation.is_defender(role) else Group.FORWARD


## What he is worth to a team: his rating, and more for the years he has
## ahead of him or less for the ones behind him. See Development.value().
func value() -> float:
	return Development.value(self)


## His rating before last summer.
func rating_before() -> float:
	var earlier := PlayerData.new()
	earlier.role = data.role
	for rating in PlayerAttributes.NAMES:
		var change: float = changes.get(String(rating), 0.0)
		earlier.attributes.set(rating, data.attributes.get(rating) - change)
	return earlier.rating()


## By how much his rating went up or down last summer.
func rating_change() -> float:
	return rating() - rating_before()


## By how much the ratings of his body, or of his skill, changed last summer, on
## average. The hands of an outfield player count for neither.
func change_of(body: bool) -> float:
	var sum := 0.0
	var count := 0
	for rating in PlayerAttributes.NAMES:
		if PlayerAttributes.is_body(rating) != body \
				or (rating == &"handling" and not data.is_keeper()):
			continue
		sum += float(changes.get(String(rating), 0.0))
		count += 1
	return sum / count


## Everything but the player himself, who is saved with his team. With
## `with_player` he is included: for somebody who has no team yet.
func to_dict(with_player := false) -> Dictionary:
	var values := {"id": id, "age": age, "potential": potential, "joined": joined,
			"matches": matches, "goals": goals, "season_matches": season_matches,
			"season_goals": season_goals, "season_length": season_length,
			"season_conceded": season_conceded, "season_balls_won": season_balls_won,
			"form": form, "retiring": retiring, "changes": changes}
	if with_player:
		values["player"] = data.to_dict()
	return values


## What was saved about `player`. Without a player, the one saved along is
## read.
static func from_dict(values: Dictionary, player: PlayerData = null) -> CareerPlayer:
	var person := CareerPlayer.new()
	person.data = player if player != null \
			else PlayerData.from_dict(SavedValues.object(values, "player"))
	tidy(person.data)
	person.id = SavedValues.whole(values, "id")
	person.age = clampi(SavedValues.whole(values, "age", 24), 1, 99)
	person.potential = SavedValues.thousandth(
			clampf(SavedValues.number(values, "potential", person.rating()), 0.0, 1.0))
	person.joined = maxi(SavedValues.whole(values, "joined", 1), 1)
	person.matches = maxi(SavedValues.whole(values, "matches"), 0)
	person.goals = maxi(SavedValues.whole(values, "goals"), 0)
	person.season_matches = maxi(SavedValues.whole(values, "season_matches"), 0)
	person.season_goals = maxi(SavedValues.whole(values, "season_goals"), 0)
	var unknown := UNKNOWN if person.season_matches > 0 else 0
	person.season_length = maxf(
			SavedValues.number(values, "season_length", person.season_matches), 0.0)
	person.season_conceded = maxi(
			SavedValues.whole(values, "season_conceded", unknown), UNKNOWN)
	person.season_balls_won = maxi(
			SavedValues.whole(values, "season_balls_won", unknown), UNKNOWN)
	person.form = clampf(SavedValues.number(values, "form", 1.0), SeasonForm.LOWEST,
			SeasonForm.HIGHEST)
	person.retiring = SavedValues.flag(values, "retiring")
	var saved := SavedValues.object(values, "changes")
	for rating in PlayerAttributes.NAMES:
		var change := SavedValues.thousandth(SavedValues.number(saved, String(rating)))
		if change != 0.0:
			person.changes[String(rating)] = change
	return person


## Forgets what he did in a season, as the next one starts.
func start_season() -> void:
	season_matches = 0
	season_goals = 0
	season_length = 0.0
	season_conceded = 0
	season_balls_won = 0
	retiring = false


## Brings the ratings of a player to three decimals, as a saved career keeps
## them.
static func tidy(player: PlayerData) -> void:
	for rating in PlayerAttributes.NAMES:
		player.attributes.set(rating, SavedValues.thousandth(player.attributes.get(rating)))
