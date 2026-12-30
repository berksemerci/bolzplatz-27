# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Ground report: lets careers run with quick results, spends their money on
## the ground, and prints how fast it is built up, where the money comes from
## and what is left over. The prices of HomeGround and the figures of Earnings
## and Reputation are tuned on this report.
##
## Run it from the godot folder:
##
##   godot --headless --path . --script res://tools/ground_report.gd -- [seasons] [careers]
##
## `seasons` is the length of a career, 12 if left out, and `careers` how many
## are run, 8 if left out, each from a seed and with a team of its own. The
## options:
##
##   --seed=N       the seed of the first career; 1 if left out
##   --better=N     the team plays its matches as if every rating of its
##                  players were N higher, or lower if N is below 0
##   --order=cheap  builds whatever costs least next, as soon as it can. That
##                  is what happens if it is left out
##   --order=crowd  builds benches, stands and corners before anything else
##
## Two runs with the same arguments print the same report.

const CROWD_FIRST: Array[HomeGround.Part] = [
	HomeGround.Part.BENCHES, HomeGround.Part.STAND_NORTH, HomeGround.Part.STAND_EAST,
	HomeGround.Part.STAND_SOUTH, HomeGround.Part.STAND_WEST,
	HomeGround.Part.CORNER_NORTH_EAST, HomeGround.Part.CORNER_SOUTH_EAST,
	HomeGround.Part.CORNER_SOUTH_WEST, HomeGround.Part.CORNER_NORTH_WEST]


## What is added up over one season of all careers.
class Year:
	var divisions: Array[int] = []
	var built: Array[int] = []
	var left: Array[int] = []
	var reputations: Array[int] = []
	var income := 0
	## What those who watch bring in: gate, kiosk and advertising.
	var watched := 0
	## The part of it that is not bought: kiosk and advertising.
	var success := 0
	## The matches after which something was built, and all of them.
	var with_building := 0
	var matches := 0


var seasons := 12
var careers := 8
var first_seed := 1
var better := 0.0
var crowd_first := false

var years: Array[Year] = []
## The season in which the ground of each career was complete, or 0.
var complete: Array[int] = []
## The most matches in a row after which nothing could be built, for every
## career, as long as its ground was not complete.
var droughts: Array[int] = []


func _init() -> void:
	var numbers: Array[int] = []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			first_seed = int(argument.get_slice("=", 1))
		elif argument.begins_with("--better="):
			better = float(argument.get_slice("=", 1))
		elif argument.begins_with("--order="):
			crowd_first = argument.get_slice("=", 1) == "crowd"
		elif argument.is_valid_int():
			numbers.append(maxi(1, int(argument)))
	if numbers.size() > 0:
		seasons = numbers[0]
	if numbers.size() > 1:
		careers = numbers[1]
	for i in seasons:
		years.append(Year.new())
	for i in careers:
		_run(first_seed + i, i)
	_print_report()
	quit()


## One career from this seed.
func _run(seed_value: int, index: int) -> void:
	var entrants := TeamDatabase.built_in_teams()
	var career := Career.create(entrants, entrants[index * 5 % entrants.size()].id, seed_value)
	var done := 0
	var waited := 0
	var longest := 0
	for number in seasons:
		var year := years[number]
		year.divisions.append(career.season.division_of(career.own_id) + 1)
		while career.due() == Career.Stage.SEASON:
			var played := career.season.awaits_result()
			if played:
				career.record_result(_own_result(career))
			career.finish_matchday()
			if not played:
				continue
			for entry in career.latest_income():
				_note(year, entry)
			var something := _spend(career)
			year.matches += 1
			year.with_building += int(something)
			waited = 0 if something or career.home.is_complete() else waited + 1
			longest = maxi(longest, waited)
		_spend(career)
		if done == 0 and career.home.is_complete():
			done = number + 1
		year.built.append(career.home.built())
		year.left.append(career.money)
		year.reputations.append(career.reputation.value)
		career.finish_summer()
	complete.append(done)
	droughts.append(longest)


func _note(year: Year, entry: Dictionary) -> void:
	var amount := int(entry["amount"])
	var text: String = entry["text"]
	year.income += amount
	if text == "Kiosk" or text == "Advertising":
		year.success += amount
		year.watched += amount
	elif text.begins_with("Gate"):
		year.watched += amount


## A quick result for the person's team, which plays as much better than it is
## rated as was asked for.
func _own_result(career: Career) -> MatchResult:
	if better == 0.0:
		return career.quick_result()
	var setup := career.season.next_setup("")
	for i in 2:
		if setup.teams[i].id == career.own_id:
			setup.teams[i] = TeamData.from_dict(setup.teams[i].to_dict())
			for player in setup.teams[i].players:
				Development.set_rating(player, player.rating() + better)
	return QuickMatch.play(setup.teams[0], setup.teams[1], career.season.rng)


## Builds one step after the other until the next one is too dear. Returns
## true if anything was built.
func _spend(career: Career) -> bool:
	var any := false
	while true:
		var part := _next(career.home)
		if part < 0:
			return any
		var wanted: Array[int] = career.home.steps.duplicate()
		wanted[part] += 1
		if not career.build(wanted):
			return any
		any = true
	return any


## The part that is built up next, or -1 for a complete ground.
func _next(home: HomeGround) -> int:
	var best := -1
	var least := 0
	for i in HomeGround.PARTS.size():
		var part := i as HomeGround.Part
		if home.steps[part] >= HomeGround.step_count(part):
			continue
		var wanted: Array[int] = home.steps.duplicate()
		wanted[part] += 1
		if home.problem(wanted) != "":
			continue
		var price := HomeGround.price(part, wanted[part])
		if crowd_first and not CROWD_FIRST.has(part):
			price += 100000
		if best < 0 or price < least:
			best = part
			least = price
	return best


func _print_report() -> void:
	print("Ground report: %d careers of %d seasons, plays %+.2f better, %s first" % [careers,
			seasons, better, "stands" if crowd_first else "what is cheapest"])
	print("season  division  steps  coins left  reputation  income  watched  success  new after")
	for i in seasons:
		var year := years[i]
		print("%6d  %8.1f  %5d  %10d  %10d  %6d  %5d %%  %5d %%  %7d %%" % [i + 1,
				_mean(year.divisions), roundi(_mean(year.built)), roundi(_mean(year.left)),
				roundi(_mean(year.reputations)), year.income / careers,
				100 * year.watched / maxi(year.income, 1),
				100 * year.success / maxi(year.income, 1),
				100 * year.with_building / maxi(year.matches, 1)])
	complete.sort()
	print("ground complete in season: %s (0: not yet)" % [complete])
	print("most matches in a row without anything new: %s" % [droughts])


func _mean(values: Array[int]) -> float:
	var sum := 0.0
	for value in values:
		sum += value
	return sum / maxi(values.size(), 1)
