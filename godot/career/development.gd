# SPDX-License-Identifier: GPL-2.0-or-later
class_name Development
extends RefCounted
## The rules by which players change from one season to the next. Up to the
## age of 28 a player gets better in everything, the younger the faster. Then
## his body holds for some years while his skill still grows, and after the age
## of 32 his body gives way, a little more every year. The season at 35 is
## everybody's last, and a youngster of 18 takes the place.
##
## Everything here is a plain function of a player and a random generator;
## Career decides when it is called and for whom.

## Everybody who joins a team is this old.
const YOUNGEST := 18
## Nobody plays another season after the one at this age.
const LAST_AGE := 35
## The last birthday that makes a player better in everything.
const GROWN_UP := 28
## The last birthday on which his body is what it was a year before.
const BODY_HOLDS := 32
## The oldest age that is usual in each division, from the best one down, and
## the most players of a squad who are older than that when a career starts.
const USUAL_UP_TO: Array[int] = [LAST_AGE, 29, 25, 21]
const MOST_VETERANS := 3

## How much better a youngster of 18 will be at GROWN_UP if he plays every
## match and every season goes as an ordinary one does.
const START_GAP := 0.20
## How early he gains it: with 1 it would be as much every summer. With this he
## gains three times as much in the first summer as in the last one.
const EARLINESS := 1.5
## Whoever is young gains at least this much in a summer, whatever he can
## become.
const LEAST_GROWTH := 0.006
## Somebody who never played learns this much as fast as somebody who always
## did.
const BENCH_GROWTH := 0.4
## What the summer after GROWN_UP adds to every rating of the skill, and the
## share of it that is left with each year he is older.
const PRACTICE := 0.016
const PRACTICE_KEPT := 0.85
## Practice adds nothing to a rating this high, and only a part to one that is
## less than PRACTICE_ROOM below it.
const PRACTICE_CEILING := 0.95
const PRACTICE_ROOM := 0.35
## What the first summer after BODY_HOLDS takes from every rating of the body,
## and how much more each one after it.
const WEAR := 0.04
const WEAR_STEP := 0.01
## How much luck there is in a summer: what he learns is multiplied by a number
## between these two, the whole summer by the first pair and every single
## rating by the second. What his body loses is only multiplied by the third.
const SUMMER_LUCK: Array[float] = [0.6, 1.4]
const RATING_LUCK: Array[float] = [0.5, 1.5]
const WEAR_LUCK: Array[float] = [0.8, 1.2]

## What a year is worth to a team that weighs two players against each other:
## a year of youth below GROWN_UP, a year of age between that and BODY_HOLDS,
## and a year above that.
const YOUTH_CREDIT := 0.012
const AGE_DEBIT := 0.006
const OLD_DEBIT := 0.03

## How far the rating of a youngster lies from what his promise and START_GAP
## say, at most.
const START_NOISE := 0.04
## How far the one thing a youngster is good at stands out from his other
## ratings.
const GIFT := 0.14
## What a youngster can be good at, by the kind of his position.
const GIFTS: Array[Array] = [
	[&"handling", &"acceleration", &"passing", &"jumping"],
	[&"pace", &"control", &"passing", &"stamina", &"strength", &"heading"],
	[&"control", &"passing", &"stamina", &"acceleration", &"shooting"],
	[&"pace", &"acceleration", &"control", &"shooting", &"heading"]]
## The promise of a youngster lies around the level of the division his team
## plays in, from the best one down, moved by PULL times what the team is
## better or worse than the average of that division, and scattered by
## PROMISE_SPREAD. That keeps the divisions apart, whoever goes up and down
## between them. Within one a good team draws good youngsters, but not quite
## as good as itself, so that the teams can change places. A team further than
## PULL_REACH from the average draws the youngsters of one that is that far
## from it.
const DIVISION_LEVELS: Array[float] = [0.70, 0.595, 0.50, 0.485]
const PULL := 0.3
const PULL_REACH := 0.12
const PROMISE_SPREAD := 0.08
const LOWEST_PROMISE := 0.25
const HIGHEST_PROMISE := 0.93
## No rating leaves this range, whatever happens to a player.
const LOWEST := 0.05
const HIGHEST := 0.99
## How many of each kind a full squad has, goalkeepers, defenders, midfielders
## and forwards: enough for every formation.
const SQUAD: Array[int] = [2, 3, 1, 3]


## The share of what he still has ahead of him that a player of this age gains
## in the next summer. The last one before GROWN_UP brings all that is left.
static func growth_share(age: int) -> float:
	var summers := GROWN_UP - age
	return EARLINESS / (summers + EARLINESS - 1.0) if summers > 0 else 0.0


## The share of START_GAP that a player of this age still has ahead of him.
static func growth_left(age: int) -> float:
	var left := 1.0
	for year in range(YOUNGEST, age):
		left *= 1.0 - growth_share(year)
	return left


## What the summer in which he turns this old adds to a rating of his skill,
## beyond growing up.
static func practice(turning: int) -> float:
	return PRACTICE * pow(PRACTICE_KEPT, turning - GROWN_UP - 1) if turning > GROWN_UP else 0.0


## What that summer takes from a rating of his body.
static func wear(turning: int) -> float:
	return WEAR + WEAR_STEP * (turning - BODY_HOLDS - 1) if turning > BODY_HOLDS else 0.0


## True for somebody who plays his last season, or has just played it.
static func is_last_season(person: CareerPlayer) -> bool:
	return person.age >= LAST_AGE


## One summer of a player: he is a year older, he learns, and he loses what
## his age takes. `share` is the share of his team's matches he started, from
## 0 to 1, and `form` how fast the season let him learn, 1 for an ordinary one
## (see SeasonForm). What changed is written to `person.changes`. Whoever has
## played his last season stays as he is.
static func develop(person: CareerPlayer, share: float, form: float,
		rng: RandomNumberGenerator) -> void:
	person.changes = {}
	if is_last_season(person):
		return
	var a := person.data.attributes
	var learned := lerpf(BENCH_GROWTH, 1.0, clampf(share, 0.0, 1.0)) * form \
			* rng.randf_range(SUMMER_LUCK[0], SUMMER_LUCK[1])
	var ahead := maxf(person.potential - person.rating(), 0.0) if person.age < GROWN_UP else 0.0
	var planned := maxf(ahead * growth_share(person.age), LEAST_GROWTH) \
			if person.age < GROWN_UP else 0.0
	person.age += 1
	for rating in PlayerAttributes.NAMES:
		var before: float = a.get(rating)
		var by := planned
		if not PlayerAttributes.is_body(rating):
			by += practice(person.age) \
					* clampf((PRACTICE_CEILING - before) / PRACTICE_ROOM, 0.0, 1.0)
		by *= learned * rng.randf_range(RATING_LUCK[0], RATING_LUCK[1])
		if PlayerAttributes.is_body(rating):
			by -= wear(person.age) * rng.randf_range(WEAR_LUCK[0], WEAR_LUCK[1])
		if rating == &"handling" and not person.data.is_keeper():
			continue
		var after := SavedValues.thousandth(clampf(before + by, LOWEST, HIGHEST))
		a.set(rating, after)
		if after != before:
			person.changes[String(rating)] = SavedValues.thousandth(after - before)
	# What a summer brings less than it should have is lost, and what it brings
	# more is won for good: both move what he can become.
	person.potential = SavedValues.thousandth(maxf(person.rating(),
			minf(person.rating() + maxf(ahead - planned, 0.0), HIGHEST_PROMISE)))


## How much better a rating of his body, or of his skill, is at this age than it
## was at 18, by the rules above, for somebody who plays every match.
static func usual_gain(age: int, body: bool) -> float:
	var gain := START_GAP * (1.0 - growth_left(mini(age, GROWN_UP)))
	for turning in range(GROWN_UP + 1, age + 1):
		gain += -wear(turning) if body else practice(turning)
	return gain


## Gives the players of a squad ratings that go with their ages: the young are
## not as good yet, the old have slower legs and more skill. How good all of
## them are together stays about the same.
static func suit_to_ages(squad: Array[CareerPlayer]) -> void:
	var average := 0.0
	for person in squad:
		average += (usual_gain(person.age, true) + usual_gain(person.age, false)) * 0.5
	average /= maxi(squad.size(), 1)
	for person in squad:
		for rating in PlayerAttributes.NAMES:
			if rating == &"handling" and not person.data.is_keeper():
				continue
			person.data.attributes.set(rating, SavedValues.thousandth(clampf(
					person.data.attributes.get(rating) - average
					+ usual_gain(person.age, PlayerAttributes.is_body(rating)),
					LOWEST, HIGHEST)))


## The ages of a squad of `count` as a career starts in this division: spread
## by chance over those that are usual there, and up to MOST_VETERANS players
## who are older.
static func starting_ages(division: int, count: int, rng: RandomNumberGenerator) -> Array[int]:
	var oldest := USUAL_UP_TO[division]
	var veterans := rng.randi_range(0, MOST_VETERANS) if oldest < LAST_AGE else 0
	var ages: Array[int] = []
	for i in count:
		if i < veterans:
			# Of two ages the lower one: most are not much older.
			ages.append(mini(rng.randi_range(oldest + 1, LAST_AGE),
					rng.randi_range(oldest + 1, LAST_AGE)))
		else:
			ages.append(rng.randi_range(YOUNGEST, oldest))
	for i in range(count - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var moved := ages[i]
		ages[i] = ages[other]
		ages[other] = moved
	return ages


## What the years a player has ahead of him or behind him add to his worth.
static func age_credit(age: int) -> float:
	if age <= GROWN_UP:
		return YOUTH_CREDIT * (GROWN_UP - age)
	return -AGE_DEBIT * (mini(age, BODY_HOLDS) - GROWN_UP) \
			- OLD_DEBIT * maxi(age - BODY_HOLDS, 0)


## What a player is worth to a team: his rating, and more for the years he
## has ahead of him or less for the ones behind him. The teams of the
## computer decide by it whom they keep and which swap they make. It does not
## know his potential.
static func value(person: CareerPlayer) -> float:
	return person.rating() + age_credit(person.age)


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


## A youngster of 18 for this position: an invented name, a look, low ratings
## and one thing he is good at. `promise` is the rating he can grow to.
static func newcomer(rng: RandomNumberGenerator, role: PlayerSim.Role,
		promise: float) -> CareerPlayer:
	var person := CareerPlayer.new()
	person.data = TeamDatabase.make_player(rng, role, 0.5)
	person.age = YOUNGEST
	person.potential = SavedValues.thousandth(clampf(promise, LOWEST_PROMISE, HIGHEST_PROMISE))
	var gifts: Array = GIFTS[person.group()]
	var gift: StringName = gifts[rng.randi_range(0, gifts.size() - 1)]
	person.data.attributes.set(gift, person.data.attributes.get(gift) + GIFT)
	set_rating(person.data, maxf(person.potential - START_GAP, LOWEST)
			+ rng.randf_range(-START_NOISE, START_NOISE))
	return person


## The potential of a player who is there when a career starts: what he can
## do today, and the more on top the younger he is.
static func starting_potential(player: PlayerData, age: int,
		rng: RandomNumberGenerator) -> float:
	var ahead := START_GAP * growth_left(mini(age, GROWN_UP)) \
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


## How many of each kind play in a formation.
static func playing(formation: Formation.Kind) -> Array[int]:
	var counts: Array[int] = [0, 0, 0, 0]
	for slot in MatchSim.TEAM_SIZE:
		counts[CareerPlayer.group_of(Formation.role_at(formation, slot))] += 1
	return counts


## A squad in the order in which it plays best in a formation: the best
## goalkeeper, defenders, midfielder and forwards, each of the two best of a
## kind on his side where they have different ones and a third one between
## them, and after them the bench, the best first. A squad that is short of a
## kind fills the place with the best who are left.
static func best_order(squad: Array[CareerPlayer],
		formation := Formation.Kind.TWO_ONE_TWO) -> Array[CareerPlayer]:
	var left: Array[CareerPlayer] = squad.duplicate()
	left.sort_custom(is_better)
	var counts := playing(formation)
	var six: Array[CareerPlayer] = []
	var fifth: CareerPlayer = null
	for kind: CareerPlayer.Group in [CareerPlayer.Group.KEEPER, CareerPlayer.Group.DEFENDER,
			CareerPlayer.Group.MIDFIELDER, CareerPlayer.Group.FORWARD]:
		var chosen: Array[CareerPlayer] = []
		for person in left:
			if chosen.size() < counts[kind] and person.group() == kind:
				chosen.append(person)
		# Whoever is best among the others stands in: an outfield player before
		# a goalkeeper, unless it is the goal that is empty.
		for outfield_first: bool in [true, false]:
			for person in left:
				if chosen.size() < counts[kind] and not chosen.has(person) \
						and (person.data.is_keeper() != outfield_first
						or kind == CareerPlayer.Group.KEEPER):
					chosen.append(person)
		for person in chosen:
			left.erase(person)
		if kind != CareerPlayer.Group.KEEPER and chosen.size() == counts[kind] \
				and counts[kind] % 2 == 1:
			fifth = chosen.pop_back()
		if chosen.size() == 2 and int(chosen[0].data.role) > int(chosen[1].data.role):
			chosen.reverse()
		six.append_array(chosen)
	if fifth != null:
		six.insert(mini(Formation.FIFTH, six.size()), fifth)
	return six + left
