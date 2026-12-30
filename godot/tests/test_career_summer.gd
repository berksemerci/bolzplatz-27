# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The summer between two seasons of a career, step by step: everybody a
## year older, those who stop, the newcomers and who takes them, and swaps.

const OWN := "canalside-otters"


func _career(seed_value := 1, own := OWN) -> Career:
	return Career.create(TeamDatabase.built_in_teams(), own, seed_value, "Test")


## Plays the season to its end, with quick results for the person's team.
func _play_on(career: Career) -> void:
	while career.due() == Career.Stage.SEASON:
		if career.season.awaits_result():
			career.record_result(career.quick_result())
		career.finish_matchday()


## Plays and walks on until this step of a summer is due.
func _to_stage(career: Career, wanted: Career.Stage) -> void:
	_play_on(career)
	while career.due() != wanted:
		career.advance()


## Goes from summer to summer until the newcomers of one are as `wanted`
## says, a function of the career. False if thirty summers are not enough.
func _to_newcomers(career: Career, wanted: Callable) -> bool:
	for year in 30:
		_to_stage(career, Career.Stage.NEWCOMERS)
		if wanted.call(career):
			return true
		career.finish_summer()
	return false


func _text(career: Career) -> String:
	return JSON.stringify(career.to_dict())


func _copy(career: Career) -> Career:
	return Career.from_dict(JSON.parse_string(_text(career)))


## The keys of a squad.
func _keys(squad: Array[CareerPlayer]) -> Array[int]:
	var keys: Array[int] = []
	for member in squad:
		keys.append(member.id)
	keys.sort()
	return keys


## Everybody of every team.
func _everybody(career: Career) -> Array[CareerPlayer]:
	var result: Array[CareerPlayer] = []
	for team in career.teams:
		result.append_array(career.squad(team.id))
	return result


## Checks that every team has eight players it can play with: a goalkeeper
## first, and no two with one number or one name.
func _check_squads(career: Career, when: String) -> void:
	var sound := true
	var said := ""
	for team in career.teams:
		var names := {}
		var numbers := {}
		for member in career.squad(team.id):
			names[member.data.name] = true
			numbers[member.data.number] = true
		if team.players.size() != 8 or team.problem() != "" or names.size() != 8 \
				or numbers.size() != 8 or not team.players[0].is_keeper():
			sound = false
			said = "%s: %s" % [team.name, team.problem()]
	check(sound, "%s every team has eight players with a goalkeeper first (%s)" % [when, said])


## The first of these who plays this position, or null.
func _of_role(people: Array[CareerPlayer], role: PlayerSim.Role) -> CareerPlayer:
	for one in people:
		if one.data.role == role:
			return one
	return null


## Those of these who play this kind of position, the one worth most first.
func _of_kind(people: Array[CareerPlayer], kind: CareerPlayer.Group) -> Array[CareerPlayer]:
	var result: Array[CareerPlayer] = []
	for one in people:
		if one.group() == kind:
			result.append(one)
	result.sort_custom(Development.is_worth_more)
	return result


func test_a_summer_is_walked_step_by_step() -> void:
	var career := _career(3)
	_play_on(career)
	check(career.due() == Career.Stage.SUMMARY and not career.season_report().is_empty()
			and career.retirements().is_empty() and career.newcomers().is_empty()
			and career.offers().is_empty() and career.open_places().is_empty(),
			"after the last matchday the season is summed up")
	var ages := {}
	var ratings := {}
	for member in _everybody(career):
		ages[member.id] = member.age
		ratings[member.id] = member.rating()
	check(career.advance() == Career.Stage.DEVELOPMENT, "then everybody develops")
	var older := true
	var written := true
	var changed := 0
	for member in _everybody(career):
		if member.age != ages[member.id] + 1:
			older = false
		if absf(member.rating_before() - ratings[member.id]) > 0.000001:
			written = false
		if member.rating_change() != 0.0:
			changed += 1
	check(older, "everybody is a year older")
	check(written and changed > 80, "and how he changed is written down (%d changed)" % changed)
	var report := career.development_report()
	check(report.size() == 8 and report[0].rating_change() > 0.0
			and report[7].rating_change() < 0.0, "the squad has those who grew and those who lost")
	for i in range(1, report.size()):
		check(report[i - 1].rating_change() >= report[i].rating_change(),
				"who gained most comes first (%+.3f)" % report[i].rating_change())
	check(career.development_report(career.teams[0].id)[0].rating_change() > 0.0,
			"and so it is with any other team")
	check(career.advance() == Career.Stage.RETIREMENTS, "then some say that they stop")
	var stopping := 0
	for member in _everybody(career):
		if member.retiring:
			stopping += 1
	check(stopping > 0 and career.retirements().size() == stopping,
			"%d players stop" % stopping)
	_check_squads(career, "while they still have their places")
	check(career.advance() == Career.Stage.NEWCOMERS, "then the youngsters come")
	var waiting := 0
	for member in _everybody(career):
		if member.retiring:
			waiting += 1
			check(career.team_of(member) == career.own_team(),
					"only the person's team still has somebody who stops")
	check(waiting == career.open_places().size()
			and career.newcomers().size() == Career.NEWCOMERS + Career.FOLLOWERS * waiting,
			"two newcomers wait for the person, and two more for every place that is open")
	_check_squads(career, "with the newcomers of the other teams in their places")
	check(career.advance() == Career.Stage.OFFERS and career.newcomers().is_empty()
			and career.open_places().is_empty() and career.offers().size() <= Career.MOST_OFFERS,
			"then swaps are offered")
	check(career.retirements().size() == stopping and career.season.number == 1,
			"it is still the summer of the first season")
	check(career.advance() == Career.Stage.SEASON and career.season.number == 2
			and career.season.day == 0 and career.offers().is_empty()
			and not career.target.is_empty() and career.advance() == Career.Stage.SEASON,
			"and then the second season starts")
	_check_squads(career, "in which")
	var fresh := true
	for member in _everybody(career):
		if member.season_matches != 0 or member.season_goals != 0 or member.retiring:
			fresh = false
	check(fresh, "nobody has played in it yet, and nobody is about to stop")
	check(Career.stage_title(Career.Stage.SUMMARY) == "Season summary"
			and Career.stage_title(Career.Stage.OFFERS) == "Swap offers",
			"every step has a name for a screen")


func test_a_summer_in_one_go_is_the_summer_step_by_step() -> void:
	var in_one_go := _career(9)
	var by_steps := _career(9)
	for year in 3:
		_play_on(in_one_go)
		_play_on(by_steps)
		check(in_one_go.finish_summer(), "a summer in one go")
		var steps := 0
		while by_steps.due() != Career.Stage.SEASON:
			by_steps.advance()
			steps += 1
		check(steps == 5, "is a summer of five steps")
	check(_text(in_one_go) == _text(by_steps), "and both careers are the same after three")
	var watching := _career(9, "")
	_play_on(watching)
	check(watching.due() == Career.Stage.SUMMARY and watching.season_report().is_empty()
			and watching.seasons.is_empty(), "a career that is nobody's has summers too")
	_to_stage(watching, Career.Stage.NEWCOMERS)
	check(watching.newcomers().is_empty() and watching.suggested_signings().is_empty()
			and watching.open_places().is_empty(), "nobody has to choose in them")
	_to_stage(watching, Career.Stage.OFFERS)
	check(watching.offers().is_empty() and not watching.can_ask(), "and nobody is offered a swap")
	check(watching.finish_summer() and watching.season.number == 2
			and watching.honours()["seasons"] == 0, "then the next season starts")
	_check_squads(watching, "in a career that is nobody's")


func test_who_plays_grows_more_than_who_watches() -> void:
	var career := _career(12)
	var played := 0.0
	var watched := 0.0
	var players := 0
	var watchers := 0
	for year in 8:
		_play_on(career)
		var before := {}
		for team in career.teams:
			var most := 0
			for member in career.squad(team.id):
				most = maxi(most, member.season_matches)
			for member in career.squad(team.id):
				before[member.id] = [member.rating(), member.potential - member.rating(),
						Development.growth_rate(member.age), float(member.season_matches) / most]
		career.advance()
		for member in _everybody(career):
			var was: Array = before[member.id]
			if was[1] < 0.04 or was[2] <= 0.0:
				continue
			var covered: float = (member.rating() - was[0]) / (was[1] * was[2])
			if was[3] > 0.99:
				played += covered
				players += 1
			elif was[3] < 0.01:
				watched += covered
				watchers += 1
		career.finish_summer()
	check(players >= 40 and watchers >= 40,
			"eight summers have enough who can still grow (%d played, %d watched)" % [players,
			watchers])
	check_between(played / maxi(players, 1), 0.85, 1.15,
			"who started every match grows as much as his age lets him")
	check_between(watched / maxi(watchers, 1), 0.3, 0.5, "who never played grows 40 % of that")


func test_the_old_stop_and_the_young_follow() -> void:
	var career := _career(5)
	var stopped := 0
	var came := 0
	var ages := 0.0
	for year in 10:
		_to_stage(career, Career.Stage.RETIREMENTS)
		var leaving: Array[CareerPlayer] = []
		for member in _everybody(career):
			if member.retiring:
				leaving.append(member)
		var list := career.retirements()
		var sound := list.size() == leaving.size()
		var own_first := true
		for i in list.size():
			var entry := list[i]
			var who: CareerPlayer = null
			for member in leaving:
				if member.id == entry["id"]:
					who = member
			if who == null or entry["name"] != who.data.name or entry["age"] != who.age \
					or entry["age"] < (35 if who.data.is_keeper() else 33) \
					or entry["matches"] != who.matches or entry["goals"] != who.goals \
					or career.team(entry["team"]) != career.team_of(who) \
					or entry["team_name"] != career.team_of(who).name \
					or entry["role"] != int(who.data.role):
				sound = false
			if i > 0 and entry["team"] == OWN and list[i - 1]["team"] != OWN:
				own_first = false
			ages += entry["age"]
		check(sound, "summer %d: those who stop are old, and the list says who they were"
				% (year + 1))
		check(own_first, "those of the person's team come first")
		career.finish_summer()
		var gone := true
		for member in leaving:
			if career.team_of(member) != null or career.person(member.data) != null:
				gone = false
		check(gone, "who stopped is in no squad of season %d" % career.season.number)
		var joined := 0
		var young := true
		for member in _everybody(career):
			if member.joined != career.season.number:
				continue
			joined += 1
			if member.age < 16 or member.age > 18 or member.matches != 0 \
					or not member.changes.is_empty() or member.potential <= member.rating():
				young = false
		check(joined >= leaving.size() and young,
				"%d youngsters have come for the %d who stopped" % [joined, leaving.size()])
		stopped += leaving.size()
		came += joined
	_check_squads(career, "after ten summers")
	check_between(float(stopped), 50.0, 150.0, "about 0.3 players a team stop in a summer")
	check_between(ages / stopped, 34.0, 36.5, "at about thirty-five")
	check(came > stopped, "and the teams take more youngsters than they have to (%d for %d)"
			% [came, stopped])
	var oldest := 0
	var youngest := 99
	for member in _everybody(career):
		oldest = maxi(oldest, member.age)
		youngest = mini(youngest, member.age)
	check(oldest <= 40 and oldest >= 33 and youngest <= 17,
			"the town has young and old (%d to %d)" % [youngest, oldest])


func test_squads_stay_at_eight_with_a_goalkeeper() -> void:
	var career := _career(7)
	for year in 12:
		_play_on(career)
		while career.due() != Career.Stage.SEASON:
			var step := career.due()
			_check_squads(career, "summer %d, %s:" % [year + 1, Career.stage_title(step)])
			career.advance()
		var lined_up := true
		var said := ""
		for team in career.teams:
			var squad := career.squad(team.id)
			var kinds: Array[int] = [0, 0, 0]
			for member in squad:
				kinds[member.group()] += 1
			if team.id == OWN:
				if kinds[CareerPlayer.Group.KEEPER] < 1:
					lined_up = false
					said = team.name
				continue
			if kinds != Development.SQUAD or squad != Development.best_order(squad) \
					or squad[1].group() != CareerPlayer.Group.DEFENDER \
					or squad[2].group() != CareerPlayer.Group.DEFENDER \
					or squad[3].group() != CareerPlayer.Group.FORWARD \
					or squad[4].group() != CareerPlayer.Group.FORWARD:
				lined_up = false
				said = "%s %s" % [team.name, kinds]
		check(lined_up, "season %d: every other team has two goalkeepers, three defenders and "
				% career.season.number + "three forwards, and its best five start (%s)" % said)
	_check_squads(career, "after twelve summers")
	var keys := {}
	for member in _everybody(career):
		keys[member.id] = true
	check(keys.size() == 256, "and everybody has a key of his own")


func test_a_newcomer_follows_everybody_who_stops() -> void:
	var career := _career(2)
	check(career.signing_problem(null, null) == "Newcomers are taken in the summer.",
			"nobody is taken during a season")
	check(_to_newcomers(career, func(c: Career) -> bool: return not c.open_places().is_empty()),
			"one summer somebody of the person's team stops")
	var open := career.open_places()
	var leaving := open[0]
	var arrivals := career.newcomers()
	check(arrivals.size() == Career.NEWCOMERS + Career.FOLLOWERS * open.size(),
			"two youngsters come for his place and two as every summer")
	var same_role := 0
	var names := {}
	for member in _everybody(career):
		names[member.data.name] = true
	var fresh := true
	for newcomer in arrivals:
		if newcomer.data.role == leaving.data.role:
			same_role += 1
		if names.has(newcomer.data.name) or newcomer.age > 18 or newcomer.id <= 0 \
				or career.team_of(newcomer) != null:
			fresh = false
		names[newcomer.data.name] = true
	check(same_role >= Career.FOLLOWERS, "two of them play where he played")
	check(fresh, "each is young, in no team yet, and has a name nobody else has")
	var plan := career.suggested_signings()
	check(plan.size() >= open.size(), "the career suggests somebody for every open place")
	for i in open.size():
		check(arrivals.has(plan[i][0]) and open.has(plan[i][1])
				and plan[i][0].group() == plan[i][1].group(),
				"%s for %s" % [plan[i][0].data.name, plan[i][1].data.name])
	var best := _of_kind(arrivals, leaving.group())[0]
	check(plan[0][0] == best or open.size() > 1,
			"the one of his kind who is worth most follows him")
	var stranger := career.squad(career.teams[0].id)[6]
	check(career.signing_problem(stranger, leaving) == "He is not one of the newcomers."
			and career.signing_problem(best, stranger) == "He is not in the squad."
			and not career.sign(stranger, leaving) and not career.sign(best, stranger),
			"only a newcomer can be taken, and only for a place in the squad")
	var cautious := _copy(career)
	var before := _keys(career.squad())
	var number := leaving.data.number
	check(career.signing_problem(best, leaving) == "" and career.sign(best, leaving),
			"the person takes him for the place")
	check(career.team_of(best) == career.own_team() and best.data.number == number
			and best.joined == career.season.number + 1 and career.person(best.data) == best
			and career.team_of(leaving) == null and career.person(leaving.data) == null
			and not career.newcomers().has(best) and not career.open_places().has(leaving)
			and career.newcomers().size() == arrivals.size() - 1,
			"he is in the squad with the number of the one who stopped, who is gone")
	check(not career.sign(best, career.squad()[7]), "nobody is taken twice")
	_check_squads(career, "after that")
	check(cautious.advance(false) == Career.Stage.OFFERS, "left alone, the summer goes on")
	var after := _keys(cautious.squad())
	var gone := 0
	var came := 0
	for key in before:
		if not after.has(key):
			gone += 1
	for key in after:
		if not before.has(key):
			came += 1
	check(gone == open.size() and came == open.size() and cautious.open_places().is_empty()
			and cautious.newcomers().is_empty(),
			"and the career fills the open places, and only those")
	for member in open:
		check(not after.has(member.id), "%s has stopped" % member.data.name)
	check(after.has(best.id) or open.size() > 1, "with the one who is worth most")
	_check_squads(cautious, "after a summer left alone")


func test_a_place_has_to_be_left_for_everybody_who_stops() -> void:
	var career := _career(2)
	check(_to_newcomers(career, func(c: Career) -> bool: return not c.open_places().is_empty()),
			"one summer somebody of the person's team stops")
	var open := career.open_places()
	var taken := 0
	var refused := ""
	for newcomer in career.newcomers():
		var staying: CareerPlayer = null
		for member in career.squad():
			if not member.retiring and not member.data.is_keeper():
				staying = member
		var problem := career.signing_problem(newcomer, staying)
		if problem != "":
			refused = problem
			break
		check(career.sign(newcomer, staying), "a newcomer for somebody who stays")
		taken += 1
	check(refused == "A newcomer has to be left for the place of everybody who stops."
			and career.newcomers().size() == open.size() and taken >= 1,
			"as long as one is left for every place that is open (%s)" % refused)
	check(career.open_places() == open and career.advance(false) == Career.Stage.OFFERS
			and career.open_places().is_empty(), "who then takes it")
	_check_squads(career, "after that")


func test_the_squad_keeps_a_goalkeeper() -> void:
	var career := _career(6)
	var wanted := func(c: Career) -> bool:
		var outfield := 0
		for newcomer in c.newcomers():
			if not newcomer.data.is_keeper():
				outfield += 1
		return outfield >= 2 and c.open_places().is_empty()
	check(_to_newcomers(career, wanted), "one summer two outfield players come and nobody stops")
	var keepers := _of_kind(career.squad(), CareerPlayer.Group.KEEPER)
	var arrivals := career.newcomers()
	check(keepers.size() == 2 and arrivals.size() == 2, "the squad has two goalkeepers")
	var on_bench := keepers[0] if career.squad()[0] == keepers[1] else keepers[1]
	var in_goal := career.squad()[0]
	check(career.sign(arrivals[0], on_bench), "the goalkeeper on the bench can be let go")
	check(career.signing_problem(arrivals[1], in_goal) == "The squad needs a goalkeeper."
			and not career.sign(arrivals[1], in_goal) and career.squad()[0] == in_goal
			and career.newcomers().size() == 1 and career.newcomers()[0] == arrivals[1],
			"the last one cannot")
	_check_squads(career, "with one goalkeeper")
	check(career.sign(arrivals[1], career.squad()[7]), "somebody else can")
	career.finish_summer()
	var one_keeper := func(c: Career) -> bool:
		return _of_role(c.newcomers(), PlayerSim.Role.KEEPER) != null
	check(_to_newcomers(career, one_keeper), "another summer a goalkeeper comes")
	var young := _of_role(career.newcomers(), PlayerSim.Role.KEEPER)
	in_goal = career.squad()[0]
	if in_goal.retiring:
		check(career.sign(young, in_goal), "he follows the goalkeeper who stops")
	else:
		check(career.signing_problem(young, in_goal) == "" and career.sign(young, in_goal),
				"he can take the place of the only goalkeeper")
	check(career.squad()[0] == young and career.team_of(in_goal) == null,
			"and then he is the one who starts")
	_check_squads(career, "with a new goalkeeper")
	check(_copy(career) != null, "and the career can be saved")


func test_the_career_takes_the_newcomers_who_are_worth_it() -> void:
	var career := _career(11)
	var summers := 0
	var taken := 0
	var passed_over := 0
	for year in 14:
		_to_stage(career, Career.Stage.NEWCOMERS)
		summers += 1
		var squad := career.squad()
		var before := _keys(squad)
		var arrivals := career.newcomers()
		var plan := career.suggested_signings()
		var open := career.open_places().size()
		var cautious := _copy(career)
		check(cautious.advance(false) == Career.Stage.OFFERS and (open > 0
				or _keys(cautious.squad()) == before), "without defaults nobody is taken who "
				+ "does not follow somebody")
		career.advance()
		var after := career.squad()
		var sound := plan.size() <= arrivals.size()
		var said := ""
		for i in plan.size():
			var newcomer: CareerPlayer = plan[i][0]
			var leaves: CareerPlayer = plan[i][1]
			if not after.has(newcomer) or after.has(leaves) or not squad.has(leaves) \
					or not arrivals.has(newcomer):
				sound = false
				said = "%s for %s is not what happened" % [newcomer.data.name, leaves.data.name]
			if i < open:
				continue
			taken += 1
			var better := 0
			for member in after:
				if member.group() == leaves.group() and Development.is_better(member, leaves):
					better += 1
			if newcomer.group() != leaves.group() or newcomer.value() <= leaves.value() \
					or better < Development.PLAYING[leaves.group()]:
				sound = false
				said = "%s (%.3f) for %s (%.3f), %d better" % [newcomer.data.name,
						newcomer.value(), leaves.data.name, leaves.value(), better]
		for newcomer in arrivals:
			if not after.has(newcomer):
				passed_over += 1
		check(sound and after.size() == 8, "summer %d: a newcomer is taken for somebody of his "
				% summers + "kind who is worth less and does not play (%s)" % said)
		career.finish_summer()
	check(taken >= 3 and passed_over >= 10, "in fourteen summers %d were taken for somebody "
			% taken + "who stayed, and %d went home" % passed_over)
	_check_squads(career, "after fourteen summers of defaults")


func test_offers_are_fair() -> void:
	var count := 0
	var summers := 0
	var sound := true
	var said := ""
	for seed_value: int in [1, 2, 3]:
		var career := _career(seed_value)
		for year in 10:
			_to_stage(career, Career.Stage.OFFERS)
			summers += 1
			var offers := career.offers()
			var from := {}
			var wanted := {}
			if offers.size() > Career.MOST_OFFERS:
				sound = false
				said = "%d offers" % offers.size()
			for offer in offers:
				count += 1
				var other := career.team(offer.team_id)
				var gain := offer.yours.value() - offer.theirs.value()
				var older := offer.yours if offer.yours.age > offer.theirs.age else offer.theirs
				var younger := offer.theirs if older == offer.yours else offer.yours
				if other == null or other == career.own_team() \
						or career.team_of(offer.theirs) != other \
						or career.team_of(offer.yours) != career.own_team() \
						or offer.theirs.group() != offer.yours.group() \
						or older.age - younger.age < Career.YEARS_APART \
						or gain < 0.0 or gain > Career.FAIR_GAIN \
						or absf(gain - offer.gain()) > 0.000001 \
						or older.rating() < younger.rating() - 0.0021 \
						or from.has(offer.team_id) or wanted.has(offer.yours.id):
					sound = false
					said = "%s (%d, %.3f) for %s (%d, %.3f)" % [offer.theirs.data.name,
							offer.theirs.age, offer.theirs.value(), offer.yours.data.name,
							offer.yours.age, offer.yours.value()]
				from[offer.team_id] = true
				wanted[offer.yours.id] = true
			career.finish_summer()
	check(sound, "every offer is for the same kind of position, youth for experience, and "
			+ "worth the same to within 0.02 (%s)" % said)
	check(count >= summers * 2 / 3 and count <= summers * Career.MOST_OFFERS,
			"one or two teams make an offer in most summers (%d in %d)" % [count, summers])


func test_an_offer_that_is_accepted_is_a_swap() -> void:
	var career := _career(15)
	_to_stage(career, Career.Stage.OFFERS)
	var offers := career.offers()
	check(not offers.is_empty(), "a swap is offered")
	if offers.is_empty():
		return
	var offer := offers[0]
	var other := career.team(offer.team_id)
	var here := career.squad().find(offer.yours)
	var there := career.squad(other.id).find(offer.theirs)
	var numbers: Array[int] = [offer.yours.data.number, offer.theirs.data.number]
	var matches := offer.yours.matches
	check(career.accept_offer(offer), "the person accepts it")
	check(career.squad()[here] == offer.theirs and career.squad(other.id)[there] == offer.yours
			and offer.theirs.data.number == numbers[0] and offer.yours.data.number == numbers[1]
			and offer.theirs.joined == 2 and offer.yours.joined == 2
			and offer.yours.matches == matches,
			"the two have changed teams, places and numbers")
	check(not career.offers().has(offer) and not career.accept_offer(offer)
			and career.squad()[here] == offer.theirs, "and the offer is gone")
	for left in career.offers():
		check(left.yours != offer.yours and left.theirs != offer.theirs,
				"no offer is left for somebody who has gone")
	_check_squads(career, "after the swap")
	var again := Career.create(TeamDatabase.built_in_teams(), OWN, 15, "Test")
	_to_stage(again, Career.Stage.OFFERS)
	var declined := again.offers()[0]
	again.decline_offer(declined)
	check(not again.offers().has(declined) and not again.accept_offer(declined)
			and again.team_of(declined.yours) == again.own_team(),
			"an offer that is turned down is gone as well")
	check(not career.accept_offer(declined), "and an offer of another career is none")
	career.advance()
	check(career.due() == Career.Stage.SEASON and career.offers().is_empty()
			and not career.accept_offer(offer), "the summer ends and the offers with it")
	_play_on(career)
	var list := career.all_time_appearances(100)
	var came := {}
	var went := {}
	for entry in list:
		if entry["id"] == offer.theirs.id:
			came = entry
		if entry["id"] == offer.yours.id:
			went = entry
	check((here >= 5 and came.is_empty()) or (came.get("first") == 2
			and came.get("matches") == offer.theirs.season_matches),
			"who came counts for his new team from the second season on")
	check(went.is_empty() or (went.get("last") == 1 and went.get("matches") == matches),
			"and who went keeps what he did for it")


func test_no_swap_brings_two_of_one_name_together() -> void:
	var career := _career(15)
	_to_stage(career, Career.Stage.OFFERS)
	var offer := career.offers()[0]
	var squad := career.squad()
	var mate := squad[0] if squad[0] != offer.yours else squad[1]
	var name_before := mate.data.name
	mate.data.name = offer.theirs.data.name
	check(not career.accept_offer(offer) and career.team_of(offer.yours) == career.own_team(),
			"nobody comes who has the name of somebody who is there")
	mate.data.name = name_before
	var other := career.squad(offer.team_id)
	mate = other[0] if other[0] != offer.theirs else other[1]
	name_before = mate.data.name
	mate.data.name = offer.yours.data.name
	check(not career.accept_offer(offer), "and nobody goes where there is one of his name")
	mate.data.name = name_before
	check(career.accept_offer(offer), "without them the swap is made")


func test_players_who_are_shown_as_worth_the_same_are_worth_the_same() -> void:
	var career := _career(4)
	_to_stage(career, Career.Stage.OFFERS)
	var same := 0
	var close := 0
	for mine in career.squad():
		for team in career.teams:
			if team.id == OWN:
				continue
			for theirs in career.squad(team.id):
				if mine.group() != theirs.group():
					continue
				var agreed := career.swap_problem(mine, theirs) == ""
				var shown := [CareerText.points(mine.value()).to_int(),
						CareerText.points(theirs.value()).to_int()]
				check(agreed == (shown[0] >= shown[1]), "%d for %d" % shown)
				if shown[0] == shown[1]:
					same += 1
					close += 1 if mine.value() < theirs.value() else 0
	check(same > 0 and close > 0, "%d pairs are shown the same, %d of them with the other a "
			% [same, close] + "little better")


func test_the_person_may_ask_another_team_for_one_player() -> void:
	var career := _career(4)
	var other := career.teams[0]
	check(other.id != OWN and not career.can_ask() and career.swap_problem(career.squad()[3],
			career.squad(other.id)[3]) == "Swaps are made in the summer."
			and not career.ask_for(career.squad()[3], career.squad(other.id)[3]),
			"nobody is asked for during a season")
	_to_stage(career, Career.Stage.OFFERS)
	check(career.can_ask(), "in the summer the person may ask")
	var mine := _of_kind(career.squad(), CareerPlayer.Group.FORWARD)
	var theirs: Array[CareerPlayer] = []
	for team in career.teams:
		if team.id != OWN:
			theirs.append_array(_of_kind(career.squad(team.id), CareerPlayer.Group.FORWARD))
	theirs.sort_custom(Development.is_worth_more)
	var best := theirs[0]
	var keeper := career.squad()[0]
	check(career.swap_problem(mine[-1], best) == "%s would lose by it."
			% career.team_of(best).name and not career.ask_for(mine[-1], best)
			and career.team_of(best) != career.own_team(),
			"a team does not give its best forward for a worse one")
	check(career.swap_problem(keeper, best) == "%s want a player for the same position."
			% career.team_of(best).name, "nor a forward for a goalkeeper")
	check(career.swap_problem(best, theirs[1]) == "He is not in the squad."
			and career.swap_problem(mine[0], mine[1]) == "He does not play for another team."
			and career.swap_problem(mine[0], null) == "He does not play for another team.",
			"and a swap is one of the person's players for one of another team")
	var wanted: CareerPlayer = null
	for candidate in theirs:
		if candidate.value() <= mine[0].value() and candidate.rating() > mine[0].rating():
			wanted = candidate
			break
	if wanted == null:
		wanted = theirs[-1]
	var giving := career.team_of(wanted)
	var here := career.squad().find(mine[0])
	var there := career.squad(giving.id).find(wanted)
	var numbers: Array[int] = [mine[0].data.number, wanted.data.number]
	var namesake := wanted.data.name
	wanted.data.name = mine[1].data.name
	check(career.swap_problem(mine[0], wanted)
			== "Two players of one name cannot play for the same team.",
			"nobody comes who has the name of somebody who is there")
	wanted.data.name = namesake
	check(mine[0].value() >= wanted.value() and career.swap_problem(mine[0], wanted) == "",
			"%s do not lose by giving %s (%.3f) for %s (%.3f)" % [giving.name, wanted.data.name,
			wanted.value(), mine[0].data.name, mine[0].value()])
	check(career.ask_for(mine[0], wanted), "so they agree")
	check(career.squad()[here] == wanted and career.squad(giving.id)[there] == mine[0]
			and wanted.data.number == numbers[0] and mine[0].data.number == numbers[1],
			"and the two change teams, places and numbers")
	check(not career.can_ask() and career.swap_problem(mine[1], theirs[-1])
			== "One swap can be asked for in a summer." and not career.ask_for(mine[1],
			theirs[-1]), "one swap can be asked for in a summer")
	for offer in career.offers():
		check(offer.yours != mine[0] and offer.theirs != wanted,
				"no offer is left for somebody who has gone")
	_check_squads(career, "after the swap")
	var copy := _copy(career)
	check(copy != null and not copy.can_ask() and _text(copy) == _text(career),
			"a saved career remembers that the person has asked")
	career.finish_summer()
	_to_stage(career, Career.Stage.OFFERS)
	check(career.can_ask(), "the next summer the person may ask again")
