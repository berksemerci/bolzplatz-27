# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerPlayer
extends RefCounted
## One player as a career knows him: the player a match is played with, and
## with him what only the years bring: his age, what he has played and
## scored, and how he changed last summer.
##
## Age lives here and not in PlayerData. Outside a career no time passes, so
## an age would mean nothing to a quick match or to the team editor; and a
## career needs more than an age for every player, all of which belongs in
## one place.

## The kinds of position a squad needs.
enum Group { KEEPER, DEFENDER, FORWARD }

## A key no other player of the career has, whatever he is called. Goals and
## matches are counted by it, so two players of the same name stay apart.
var id := 0
## Name, number, position, ratings and look: what the rest of the game knows.
var data := PlayerData.new()
## His age in the season that is being played.
var age := 24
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
## True from the day he says that he stops until a newcomer has his place.
var retiring := false
## How his ratings moved last summer: for every rating that changed, by its
## name, by how much. Empty for somebody who has not been through a summer
## with this career.
var changes := {}


func rating() -> float:
	return data.rating()


func group() -> Group:
	return group_of(data.role)


static func group_of(role: PlayerSim.Role) -> Group:
	match role:
		PlayerSim.Role.KEEPER:
			return Group.KEEPER
		PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.DEFENDER_RIGHT:
			return Group.DEFENDER
	return Group.FORWARD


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


## Everything but the player himself, who is saved with his team. With
## `with_player` he is included: for somebody who has no team yet.
func to_dict(with_player := false) -> Dictionary:
	var values := {"id": id, "age": age, "potential": potential, "joined": joined,
			"matches": matches, "goals": goals, "season_matches": season_matches,
			"season_goals": season_goals, "retiring": retiring, "changes": changes}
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
	person.age = clampi(SavedValues.whole(values, "age", 24), Development.YOUNGEST, 99)
	person.potential = SavedValues.thousandth(
			clampf(SavedValues.number(values, "potential", person.rating()), 0.0, 1.0))
	person.joined = maxi(SavedValues.whole(values, "joined", 1), 1)
	person.matches = maxi(SavedValues.whole(values, "matches"), 0)
	person.goals = maxi(SavedValues.whole(values, "goals"), 0)
	person.season_matches = maxi(SavedValues.whole(values, "season_matches"), 0)
	person.season_goals = maxi(SavedValues.whole(values, "season_goals"), 0)
	person.retiring = SavedValues.flag(values, "retiring")
	var saved := SavedValues.object(values, "changes")
	for rating in PlayerAttributes.NAMES:
		var change := SavedValues.thousandth(SavedValues.number(saved, String(rating)))
		if change != 0.0:
			person.changes[String(rating)] = change
	return person


## Brings the ratings of a player to three decimals, as a saved career keeps
## them.
static func tidy(player: PlayerData) -> void:
	for rating in PlayerAttributes.NAMES:
		player.attributes.set(rating, SavedValues.thousandth(player.attributes.get(rating)))
