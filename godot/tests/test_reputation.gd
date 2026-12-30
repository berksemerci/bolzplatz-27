# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## What the town thinks of a team in a career, and what comes and goes with
## it.


func test_winning_brings_a_kiosk_and_advertisers() -> void:
	var fame := Reputation.new()
	check(fame.value == 0 and fame.kiosk == 0 and fame.adverts == 0, "nobody knows a new team")
	check(fame.outlook() == "A kiosk opens at 25.", "but there is something to look forward to")
	for win in 4:
		fame.take_match(1)
	check(fame.value == 24 and fame.kiosk == 0 and fame.news.is_empty(), "24 are not enough")
	fame.take_match(0)
	check(fame.value == 25 and fame.kiosk == 1 and fame.news == ["A kiosk opens at your ground."],
			"at 25 a kiosk opens (%s)" % [fame.news])
	fame.take_match(1)
	fame.take_match(1)
	check(fame.adverts == 1 and fame.news.size() == 1, "at 35 the first advertiser comes")
	for win in 20:
		fame.take_match(1)
	check(fame.value == Reputation.MOST and fame.kiosk == 3 and fame.adverts == 4,
			"and in the end there is everything")
	check(fame.outlook() == "", "with nothing left to come")


func test_losing_takes_them_away_again() -> void:
	var fame := Reputation.new()
	fame.value = 50
	fame._settle()
	check(fame.kiosk == 2 and fame.adverts == 2, "at 50 there are a hut and two boards")
	fame.take_match(-1)
	fame.take_match(-1)
	check(fame.value == 40 and fame.kiosk == 2 and fame.adverts == 2, "they are patient at 40")
	fame.take_match(-1)
	check(fame.kiosk == 1 and fame.adverts == 1 and fame.news.size() == 2,
			"but not at 35 (%s)" % [fame.news])
	fame.take_season(-1)
	check(fame.value == 5 and fame.kiosk == 0 and fame.adverts == 0,
			"going down takes nearly everything")
	fame.take_match(-1)
	fame.take_match(-1)
	check(fame.value == 0, "below nothing there is nothing")
	fame.take_season(1)
	check(fame.value == Reputation.PROMOTION, "and going up helps")
	fame.take_season(0)
	check(fame.value == Reputation.PROMOTION, "staying changes nothing")


func test_it_shows_at_the_ground_and_is_saved() -> void:
	var career := Career.create(TeamDatabase.built_in_teams(), "canalside-otters", 2, "x")
	career.reputation.value = 66
	career.reputation._settle()
	var ground := career.home_ground()
	check(ground.kiosk == 2 and ground.adverts == 3, "the ground has a kiosk and three boards")
	check(career.home.ground().kiosk == 0, "which are not part of what was built")
	var copy := Career.from_dict(JSON.parse_string(JSON.stringify(career.to_dict())))
	check(copy.reputation.value == 66 and copy.reputation.kiosk == 2
			and copy.reputation.adverts == 3, "it is saved")
	var odd := Reputation.from_dict({"value": 900, "kiosk": -3, "adverts": "many"})
	check(odd.value == 100 and odd.kiosk == 3 and odd.adverts == 4,
			"and what makes no sense is put right")
