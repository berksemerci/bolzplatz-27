# SPDX-License-Identifier: GPL-2.0-or-later
class_name Development
extends RefCounted
## The rules by which players change from one season to the next: the young
## grow towards what they can become, the legs of the old slow down, the
## oldest stop, and youngsters from the neighbourhood come after them.
##
## Everything here is a plain function of a player and a random generator;
## Career decides when it is called and for whom.

## Nobody younger than this plays.
const YOUNGEST := 16
## The ages a squad of eight is given when a career starts: one player from
## each band, so that every squad has young and old.
const STARTING_AGES: Array[Array] = [
	[17, 19], [20, 21], [22, 23], [24, 25], [26, 27], [28, 29], [30, 31], [32, 33]]
## The ages a newcomer can have.
const NEWCOMER_AGES: Array[int] = [16, 17, 17, 18]

## The share of the way to his potential a player of nineteen or younger
## covers in a summer if he played every match. It shrinks evenly from there
## to nothing at GROWN_UP.
const GROWTH := 0.38
const FULL_GROWTH_UNTIL := 19
const GROWN_UP := 28
## Somebody who never played grows this much as fast as somebody who always
## did.
const BENCH_GROWTH := 0.4
## How much luck there is in a summer: growth and loss are multiplied by a
## number between these two, the whole summer by the first pair and every
## single rating by the second.
const SUMMER_LUCK: Array[float] = [0.6, 1.4]
const RATING_LUCK: Array[float] = [0.5, 1.5]

## The ratings that go first, the age from which they do, and what each of
## them loses per summer for every year above that age.
const LEGS: Array[StringName] = [&"pace", &"acceleration", &"stamina"]
const LEGS_FROM := 28
const LEGS_LOSS := 0.007
## The same for the shot and for a goalkeeper's hands. Passing and control
## are never lost.
const SHOT_FROM := 31
const SHOT_LOSS := 0.004
const HANDS_FROM := 30
const HANDS_LOSS := 0.006
## Goalkeepers age this many years later than everybody else.
const KEEPER_YEARS := 2
## The age from which a player may stop, the chance that he does at that age
## and how much it grows with every year after it.
const RETIRE_FROM := 33
const RETIRE_CHANCE := 0.12
const RETIRE_STEP := 0.16

## What a year is worth to a team that weighs two players against each
## other: a year of youth below PRIME, a year of age between PRIME and
## LEGS_FROM, and a year above that.
const PRIME := 24
const YOUTH_CREDIT := 0.012
const AGE_DEBIT := 0.006
const OLD_DEBIT := 0.015

## The rating of a newcomer of seventeen lies this far below his potential,
## give or take START_NOISE. One who is a year younger is another
## START_GAP_PER_YEAR below it, one who is a year older that much nearer: of
## two newcomers who are equally good today, the younger one will be better.
const START_GAP := 0.16
const START_GAP_PER_YEAR := 0.03
const START_GAP_AGE := 17
const START_NOISE := 0.04
## How far the one thing a newcomer is good at stands out from his other
## ratings.
const GIFT := 0.14
## What a newcomer can be good at, by the kind of his position.
const GIFTS: Array[Array] = [
	[&"handling", &"acceleration", &"passing"],
	[&"pace", &"control", &"passing", &"stamina"],
	[&"pace", &"acceleration", &"control", &"shooting"]]
## The potential of a newcomer lies around the level of the division his team
## plays in, from the best one down, moved by PULL times what the team is
## better or worse than the average of that division, and scattered by
## PROMISE_SPREAD. That keeps the divisions apart, whoever goes up and down
## between them. Within one a good team draws good youngsters, but not quite
## as good as itself, so that the teams can change places. A team further than
## PULL_REACH from the average draws the youngsters of one that is that far
## from it.
const DIVISION_LEVELS: Array[float] = [0.555, 0.445, 0.365, 0.29]
const PULL := 0.3
const PULL_REACH := 0.12
const PROMISE_SPREAD := 0.10
const LOWEST_PROMISE := 0.2
const HIGHEST_PROMISE := 0.93
## The share of START_GAP that a player of the youngest starting age still
## has ahead of him when a career starts, and what is left of it with every
## year he is older.
const HEADROOM := 0.75
const HEADROOM_KEPT := 0.72
## No rating leaves this range, whatever happens to a player.
const LOWEST := 0.05
const HIGHEST := 0.99
## How many of each kind a full squad has: goalkeepers, defenders, forwards.
const SQUAD: Array[int] = [2, 3, 3]
## How many of each kind play.
const PLAYING: Array[int] = [1, 2, 2]


## How old he is for his legs: a goalkeeper is as fresh as somebody two
## years younger.
static func years(person: CareerPlayer) -> int:
	return person.age - (KEEPER_YEARS if person.data.is_keeper() else 0)


## The share of the way to his potential a player of this age covers in a
## summer if he played every match.
static func growth_rate(age: int) -> float:
	return GROWTH * clampf(float(GROWN_UP - age) / (GROWN_UP - FULL_GROWTH_UNTIL), 0.0, 1.0)


## What a rating loses in a summer, on average, for somebody whose legs are
## this old.
static func loss(rating: StringName, leg_years: int) -> float:
	if LEGS.has(rating):
		return LEGS_LOSS * maxi(leg_years - LEGS_FROM, 0)
	if rating == &"shooting":
		return SHOT_LOSS * maxi(leg_years - SHOT_FROM, 0)
	if rating == &"handling":
		return HANDS_LOSS * maxi(leg_years - HANDS_FROM, 0)
	return 0.0


## One summer of a player: he grows towards his potential, the more the
## younger he is and the more he played, he loses what his age takes, and he
## is a year older. `share` is the share of his team's matches he started,
## from 0 to 1. What changed is written to `person.changes`.
static func develop(person: CareerPlayer, share: float, rng: RandomNumberGenerator) -> void:
	var a := person.data.attributes
	var keeper := person.data.is_keeper()
	var leg_years := years(person)
	var rise := maxf(person.potential - person.rating(), 0.0) * growth_rate(person.age) \
			* lerpf(BENCH_GROWTH, 1.0, clampf(share, 0.0, 1.0)) \
			* rng.randf_range(SUMMER_LUCK[0], SUMMER_LUCK[1])
	person.changes = {}
	for rating in PlayerAttributes.NAMES:
		var up := rise * rng.randf_range(RATING_LUCK[0], RATING_LUCK[1])
		var down := loss(rating, leg_years) * rng.randf_range(RATING_LUCK[0], RATING_LUCK[1])
		if rating == &"handling" and not keeper:
			continue
		var before: float = a.get(rating)
		var after := SavedValues.thousandth(clampf(before + up - down, LOWEST, HIGHEST))
		a.set(rating, after)
		if after != before:
			person.changes[String(rating)] = SavedValues.thousandth(after - before)
	person.age += 1


## The chance that he stops before the next season.
static func retire_chance(person: CareerPlayer) -> float:
	var leg_years := years(person)
	if leg_years < RETIRE_FROM:
		return 0.0
	return minf(RETIRE_CHANCE + RETIRE_STEP * (leg_years - RETIRE_FROM), 1.0)


## What a year of his age adds to the worth of a player or takes from it.
static func age_credit(leg_years: int) -> float:
	if leg_years <= PRIME:
		return YOUTH_CREDIT * (PRIME - leg_years)
	if leg_years <= LEGS_FROM:
		return -AGE_DEBIT * (leg_years - PRIME)
	return -AGE_DEBIT * (LEGS_FROM - PRIME) - OLD_DEBIT * (leg_years - LEGS_FROM)


## What a player is worth to a team: his rating, and more for the years he
## has ahead of him or less for the ones behind him. The teams of the
## computer decide by it whom they keep and which swap they make. It does not
## know his potential.
static func value(person: CareerPlayer) -> float:
	return person.rating() + age_credit(years(person))


## The same as it is shown on a screen, in whole points. Two players who are
## shown to be worth the same are worth the same in a swap.
static func worth(person: CareerPlayer) -> int:
	return roundi(value(person) * 100.0)


## What the youngsters who come to a team can become, on average: the level
## of its division, and more or less by how the team is rated against the
## average of the teams there.
static func promise(division: int, team_rating: float, average_rating: float) -> float:
	return DIVISION_LEVELS[division] \
			+ PULL * clampf(team_rating - average_rating, -PULL_REACH, PULL_REACH)


## A youngster from the neighbourhood for this position: an invented name, a
## look, an age around seventeen, low ratings and one thing he is good at.
## `promise` is the rating he can grow to.
static func newcomer(rng: RandomNumberGenerator, role: PlayerSim.Role,
		promise: float) -> CareerPlayer:
	var person := CareerPlayer.new()
	person.data = TeamDatabase.make_player(rng, role, 0.5)
	person.age = NEWCOMER_AGES[rng.randi_range(0, NEWCOMER_AGES.size() - 1)]
	person.potential = SavedValues.thousandth(clampf(promise, LOWEST_PROMISE, HIGHEST_PROMISE))
	var gifts: Array = GIFTS[person.group()]
	var gift: StringName = gifts[rng.randi_range(0, gifts.size() - 1)]
	person.data.attributes.set(gift, person.data.attributes.get(gift) + GIFT)
	set_rating(person.data, person.potential - START_GAP
			- START_GAP_PER_YEAR * (START_GAP_AGE - person.age)
			+ rng.randf_range(-START_NOISE, START_NOISE))
	return person


## The potential of a player who is there when a career starts: what he can
## do today, and the more on top the younger he is.
static func starting_potential(player: PlayerData, age: int,
		rng: RandomNumberGenerator) -> float:
	var ahead := 0.0
	if age < GROWN_UP:
		ahead = START_GAP * HEADROOM * pow(HEADROOM_KEPT, age - int(STARTING_AGES[0][0])) \
				* rng.randf_range(RATING_LUCK[0], RATING_LUCK[1])
	return SavedValues.thousandth(
			maxf(player.rating(), minf(player.rating() + ahead, HIGHEST_PROMISE)))


## Moves all ratings of a player by the same amount, so that his rating is
## the one wanted. The hands of an outfield player stay as they are.
static func set_rating(player: PlayerData, wanted: float) -> void:
	var shift := wanted - player.rating()
	for rating in PlayerAttributes.NAMES:
		if rating == &"handling" and not player.is_keeper():
			continue
		player.attributes.set(rating, SavedValues.thousandth(
				clampf(player.attributes.get(rating) + shift, LOWEST, HIGHEST)))


## Brings a whole team to this level: every rating of every player moves the
## same share of its way down to nothing, or up to perfection. So who is
## better than whom stays as it was, and nobody leaves the range there is.
## The hands of an outfield player stay as they are.
static func set_level(team: TeamData, wanted: float) -> void:
	var level := team.rating()
	var down := wanted / maxf(level, 0.001)
	var up := (1.0 - wanted) / maxf(1.0 - level, 0.001)
	for player in team.players:
		for rating in PlayerAttributes.NAMES:
			if rating == &"handling" and not player.is_keeper():
				continue
			var now: float = player.attributes.get(rating)
			player.attributes.set(rating, SavedValues.thousandth(clampf(
					now * down if wanted < level else 1.0 - (1.0 - now) * up, LOWEST, HIGHEST)))


## True if `a` belongs before `b` in a list of the best: by rating, and by
## their keys if the ratings are the same.
static func is_better(a: CareerPlayer, b: CareerPlayer) -> bool:
	return a.rating() > b.rating() or (a.rating() == b.rating() and a.id < b.id)


## True if `a` is worth more than `b`, with the keys deciding between equals.
static func is_worth_more(a: CareerPlayer, b: CareerPlayer) -> bool:
	return a.value() > b.value() or (a.value() == b.value() and a.id < b.id)


## A squad in the order in which it plays best: the best goalkeeper, the two
## best defenders and the two best forwards, each on his side where the two
## have different ones, and after them the bench, the best first. A squad
## that is short of a kind fills the place with the best who are left.
static func best_order(squad: Array[CareerPlayer]) -> Array[CareerPlayer]:
	var left: Array[CareerPlayer] = squad.duplicate()
	left.sort_custom(is_better)
	var five: Array[CareerPlayer] = []
	for kind: CareerPlayer.Group in [CareerPlayer.Group.KEEPER, CareerPlayer.Group.DEFENDER,
			CareerPlayer.Group.FORWARD]:
		var chosen: Array[CareerPlayer] = []
		for person in left:
			if chosen.size() < PLAYING[kind] and person.group() == kind:
				chosen.append(person)
		# Whoever is best among the others stands in: an outfield player before
		# a goalkeeper, unless it is the goal that is empty.
		for outfield_first: bool in [true, false]:
			for person in left:
				if chosen.size() < PLAYING[kind] and not chosen.has(person) \
						and (person.data.is_keeper() != outfield_first
						or kind == CareerPlayer.Group.KEEPER):
					chosen.append(person)
		if chosen.size() == 2 and int(chosen[0].data.role) > int(chosen[1].data.role):
			chosen.reverse()
		for person in chosen:
			left.erase(person)
		five.append_array(chosen)
	return five + left
