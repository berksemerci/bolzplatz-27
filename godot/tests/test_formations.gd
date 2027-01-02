# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The three formations: who stands where, and how a team goes from one to
## another with the squad it has. How a formation is played is a matter of
## the simulation and checked there.

## Nobody stands closer to a team-mate than this, in metres.
const APART := 2.0
## How many defenders, midfielders and forwards every formation has.
const MEN: Array[Array] = [[2, 1, 2], [3, 0, 2], [2, 0, 3]]


func _kinds() -> Array[Formation.Kind]:
	var kinds: Array[Formation.Kind] = []
	kinds.assign(Formation.Kind.values())
	return kinds


## A team of the game that plays 2-1-2, as a new copy.
func _team() -> TeamData:
	return TeamDatabase.built_in_teams()[0]


func _text(team: TeamData) -> String:
	return JSON.stringify(team.to_dict())


func test_every_formation_has_a_goalkeeper_and_five_in_front_of_him() -> void:
	check(Formation.NAMES.size() == _kinds().size() and Formation.ABOUT.size() == _kinds().size()
			and Formation.ROLES.size() == _kinds().size() and MEN.size() == _kinds().size(),
			"every formation has a name, a sentence and its positions")
	for kind in _kinds():
		var name := Formation.NAMES[kind]
		var counts: Array[int] = [0, 0, 0, 0]
		var seen := {}
		for slot in MatchSim.TEAM_SIZE:
			var role := Formation.role_at(kind, slot)
			seen[role] = true
			counts[CareerPlayer.group_of(role)] += 1
			check((role == PlayerSim.Role.KEEPER) == (slot == 0), "%s: only the first is in goal"
					% name)
			if slot != Formation.FIFTH:
				check(role == Formation.role_at(Formation.Kind.TWO_ONE_TWO, slot),
						"%s: only the fifth man has another position than in the others" % name)
		check(Formation.ROLES[kind].size() == MatchSim.TEAM_SIZE
				and seen.size() == MatchSim.TEAM_SIZE, "%s: six positions, all different" % name)
		check(counts.slice(1) == MEN[kind], "%s: %d defenders, %d midfielders and %d forwards"
				% [name, counts[1], counts[2], counts[3]])
		check(name == "-".join(counts.slice(1).filter(func(men: int) -> bool: return men > 0)),
				"%s is called after them" % name)
		check(Formation.named(name) == kind, "and is found by its name")
	for text: String in ["", "4-4-2", "2-1-2 ", "0"]:
		check(Formation.named(text) == Formation.Kind.TWO_ONE_TWO,
				"'%s' is no formation, so it is the usual one" % text)


func test_everybody_is_at_home_in_one_of_the_first_six_positions() -> void:
	for role: PlayerSim.Role in PlayerSim.Role.values():
		var home := Formation.home_role(role)
		check(home <= PlayerSim.Role.MIDFIELDER and Formation.are_alike(home, role)
				and Formation.home_role(home) == home,
				"who plays in position %d is at home in %d" % [role, home])
		check(int(Formation.is_defender(role)) + int(Formation.is_forward(role))
				+ int(role == PlayerSim.Role.KEEPER) + int(role == PlayerSim.Role.MIDFIELDER) == 1,
				"position %d is of one kind" % role)
		for other: PlayerSim.Role in PlayerSim.Role.values():
			check(Formation.are_alike(role, other)
					== (CareerPlayer.group_of(role) == CareerPlayer.group_of(other)),
					"positions %d and %d are alike if they are of one kind" % [role, other])


func test_nobody_stands_on_top_of_another() -> void:
	var pitch := Pitch.new()
	for table: Array in [Formation.DEFEND, Formation.ATTACK, Formation.KICK_OFF_OWN,
			Formation.KICK_OFF_OTHER]:
		check(table.size() == _kinds().size(), "there are places for every formation")
		for kind in _kinds():
			var places: Array = table[kind]
			var closest := INF
			var inside := true
			for slot in places.size():
				var at: Vector2 = places[slot]
				if absf(at.x) > pitch.half_length or absf(at.y) > pitch.half_width:
					inside = false
				for other in slot:
					closest = minf(closest, at.distance_to(places[other]))
			check(places.size() == MatchSim.TEAM_SIZE and inside, "%s: six places on the pitch"
					% Formation.NAMES[kind])
			check(closest >= APART, "%s: no two are closer than %.1f m (%.1f m)" % [
					Formation.NAMES[kind], APART, closest])
			check(places[0].x < places.slice(1).map(
					func(at: Vector2) -> float: return at.x).min() - APART,
					"%s: the goalkeeper is behind everybody" % Formation.NAMES[kind])
			check(places[1].y < 0.0 and places[2].y > 0.0 and places[4].y < places[5].y,
					"%s: left is left and right is right" % Formation.NAMES[kind])


func test_a_kick_off_is_taken_by_the_rules() -> void:
	var circle := Pitch.new().centre_circle_radius
	for kind in _kinds():
		var name := Formation.NAMES[kind]
		for table: Array in [Formation.KICK_OFF_OWN, Formation.KICK_OFF_OTHER]:
			for at: Vector2 in table[kind]:
				check(at.x < 0.0, "%s: %s is in the own half" % [name, at])
		for at: Vector2 in Formation.KICK_OFF_OTHER[kind]:
			check(at.x <= -PlayerSim.BODY_RADIUS and at.length() >= circle + PlayerSim.BODY_RADIUS,
					"%s: %s is outside the centre circle while the others take it" % [name, at])
		var away: Array = Formation.KICK_OFF_OWN[kind].map(
				func(at: Vector2) -> float: return at.length())
		away.sort()
		check(away[0] < 1.0 and away[0] == Formation.KICK_OFF_OWN[kind][4].length()
				and away[1] > APART and away[1] < 5.0, "%s: one of the forwards is at the ball, "
				% name + "with somebody near to pass to (%.1f m, %.1f m)" % [away[0], away[1]])


func test_a_team_goes_to_every_formation_and_back() -> void:
	var used := {}
	for team in TeamDatabase.built_in_teams():
		var usual := team.formation
		used[usual] = true
		var six := team.line_up()
		var everybody := team.players.duplicate()
		for first in _kinds():
			for second in _kinds():
				for kind: Formation.Kind in [first, second, usual]:
					team.take_formation(kind)
					var fits := team.formation == kind
					for slot in MatchSim.TEAM_SIZE:
						if team.role_at(slot) != Formation.role_at(kind, slot) \
								or not Formation.are_alike(team.players[slot].role,
								team.role_at(slot)):
							fits = false
						if slot != Formation.FIFTH and team.players[slot] != six[slot]:
							fits = false
					check(fits, "%s in %s: everybody is where he is at home, and only the fifth "
							% [team.name, Formation.NAMES[kind]] + "man is another one")
					check(team.problem() == "" and team.players.size() == everybody.size()
							and everybody.all(func(one: PlayerData) -> bool:
									return team.players.has(one)), "and nobody is lost")
				check(team.line_up() == six, "%s: by %s and %s and back it is the same six" % [
						team.name, Formation.NAMES[first], Formation.NAMES[second]])
	check(used.size() == _kinds().size(), "the teams of the game play in all of them")


func test_the_best_who_fits_comes_off_the_bench() -> void:
	var team := _team()
	check(team.formation == Formation.Kind.TWO_ONE_TWO, "a team plays 2-1-2")
	var midfielder := team.players[Formation.FIFTH]
	var weaker := team.players[7]
	var better := PlayerData.from_dict(weaker.to_dict())
	better.role = PlayerSim.Role.DEFENDER_RIGHT
	better.number = 40
	better.name = "Better One"
	better.attributes.passing += 0.1
	team.players.append(better)
	team.take_formation(Formation.Kind.THREE_TWO)
	check(team.players[Formation.FIFTH] == better and team.players[9] == midfielder
			and team.players[7] == weaker,
			"of two defenders on the bench the better one plays, whatever his side")
	weaker.attributes.passing += 0.3
	team.take_formation(Formation.Kind.THREE_TWO)
	check(team.players[Formation.FIFTH] == better, "and he stays as long as he fits")


func test_a_team_without_somebody_who_fits_keeps_its_fifth_man() -> void:
	var team := _team()
	var midfielder := team.players[Formation.FIFTH]
	team.players.remove_at(7)
	var order := team.players.duplicate()
	team.take_formation(Formation.Kind.THREE_TWO)
	check(team.formation == Formation.Kind.THREE_TWO and team.players == order
			and team.players[Formation.FIFTH] == midfielder
			and team.role_at(Formation.FIFTH) == PlayerSim.Role.DEFENDER_MIDDLE
			and team.problem() == "", "without a defender on the bench the midfielder defends")
	team.take_formation(Formation.Kind.TWO_THREE)
	check(Formation.is_forward(team.players[Formation.FIFTH].role),
			"but there is a forward, who comes in")
	team = _team()
	team.players.resize(MatchSim.TEAM_SIZE)
	order = team.players.duplicate()
	for kind in _kinds():
		team.take_formation(kind)
		check(team.formation == kind and team.players == order and team.problem() == "",
				"and six without a bench play %s as they are" % Formation.NAMES[kind])


func test_another_formation_for_one_match_leaves_the_team_alone() -> void:
	var team := _team()
	team.built_in = false
	var before := _text(team)
	var order := team.players.duplicate()
	check(team.in_formation(team.formation) == team, "a team in its own formation is itself")
	for kind: Formation.Kind in [Formation.Kind.THREE_TWO, Formation.Kind.TWO_THREE]:
		var other := team.in_formation(kind)
		check(other != team and other.formation == kind and other.id == team.id
				and other.name == team.name and not other.built_in
				and Formation.are_alike(other.players[Formation.FIFTH].role,
				Formation.role_at(kind, Formation.FIFTH)), "the copy plays %s"
				% Formation.NAMES[kind])
		check(other.players.all(func(one: PlayerData) -> bool: return order.has(one))
				and other.players.size() == order.size(), "with the same players, not with twins")
		check(_text(team) == before and team.players == order
				and team.formation == Formation.Kind.TWO_ONE_TWO, "and the team is as it was")


func test_a_saved_team_keeps_its_formation() -> void:
	for kind in _kinds():
		var team := _team().in_formation(kind)
		var read := TeamData.from_dict(JSON.parse_string(_text(team)))
		check(read.formation == kind and _text(read) == _text(team),
				"a team that plays %s does so when it is read again" % Formation.NAMES[kind])
	var team := _team().in_formation(Formation.Kind.THREE_TWO)
	for nonsense: Variant in [null, 1, 2.5, true, "", "4-4-2", [], ["2-3"], {"a": 1}]:
		var values: Dictionary = JSON.parse_string(_text(team))
		values["formation"] = nonsense
		var read := TeamData.from_dict(values)
		check(read.formation == Formation.Kind.TWO_ONE_TWO and read.problem() == ""
				and read.players.size() == team.players.size(),
				"%s is no formation: the team plays the usual one, with nobody added" % [nonsense])
