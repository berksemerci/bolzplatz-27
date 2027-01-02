# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Up to four people in a match at one machine: who steers whom, that a match
## with one person a team is still the match it was, that a match with two
## people in a team is reproducible and the same at both ends of the pitch,
## and that the setup and the screens ask for the match that is then played.

const SEEDS: Array[int] = [11, 22, 33]
const HALF_SECONDS := 20.0
## A guard against a match that never ends.
const MAX_TICKS := 20000
## The largest first difference between a match and its mirror image that
## still counts as rounding (see test_symmetry.gd).
const ROUNDING := 1e-4

## What `_played` gives for the three seeds with nobody playing, with a puppet
## in the home team, and with one in each team. Every machine has to get the
## same to the last bit, whatever its system: that is what lets two of them
## play one match over the network (see sim/same_math.gd). A change that is
## meant to alter how a match plays has to record them anew: the test prints
## what it got.
const RECORDED := {
	"nobody": ["9f4196aad09b36a1", "b6d38a8dc2163d2d", "05c00b905aebbe50"],
	"one": ["b229b6afd213723c", "40bed9ab5d41bea6", "a7feba94b75417b6"],
	"one each": ["b50057356be565a2", "139861cb32f13ff6", "9d086d5cb64de3af"],
}

const GAMEPAD_GUID := "03000000c82d00000161000000010000"


## A person made of dice. He runs after the ball, or at the goal when he has
## it, and now and then passes, shoots, slides or switches, the same way in
## every match that is the same. Whatever he does he does as his team plays,
## so a match at the other ends gets the same person turned round.
class Puppet:
	extends RefCounted
	var team := 0
	var seat := 0
	var dice := RandomNumberGenerator.new()
	var _wander := Vector2.ZERO
	var _sprint := false
	var _ticks_left := 0

	func _init(team_index: int, seat_index: int, seed_value: int) -> void:
		team = team_index
		seat = seat_index
		dice.seed = seed_value

	func act(sim: MatchSim) -> void:
		if _ticks_left <= 0:
			_ticks_left = dice.randi_range(10, 50)
			var angle := dice.randf() * TAU
			_wander = Vector2(SameMath.cosine(angle), SameMath.sine(angle)) * (1.0 if dice.randf() < 0.85 else 0.0)
			_sprint = dice.randf() < 0.4
		_ticks_left -= 1
		var roll := dice.randf()
		var power := dice.randf()
		# The first person of a team is asked for the way he always was.
		var id := sim.human_player[team] if seat == 0 else sim.person_player(team, seat)
		if id < 0:
			return
		var p := sim.players[id]
		var cmd := p.command
		cmd.clear()
		var has_ball := sim.controller == id
		var goal := Vector3(sim.attack_dir[team] * sim.pitch.half_length, 0.0, 0.0)
		var to_target := MatchSim.flat((goal if has_ball else sim.ball.position) - p.position)
		var wander := sim.to_pitch(team, _wander.x, _wander.y)
		cmd.move = (to_target.normalized() + wander * 0.6).limit_length(1.0)
		cmd.sprint = _sprint
		if sim.phase == MatchSim.Phase.RESTART:
			if sim.restart_taker == id and sim.restart_ready and roll < 0.1:
				cmd.action = PlayerCommand.Action.PASS
				cmd.power = power
				cmd.aim = wander
		elif roll < 0.03:
			if has_ball or sim.pass_receiver == id:
				cmd.action = PlayerCommand.Action.PASS
				cmd.power = power
				cmd.aim = wander
			elif seat == 0:
				sim.switch_player(team)
			else:
				sim.switch_player(team, seat)
		elif roll < 0.045:
			if has_ball:
				cmd.action = PlayerCommand.Action.SHOOT
				cmd.power = power
				cmd.aim = (MatchSim.flat(goal - p.position).normalized() + wander * 0.3).normalized()
			elif sim.phase == MatchSim.Phase.IN_PLAY:
				cmd.action = PlayerCommand.Action.TACKLE
				cmd.aim = cmd.move


## What a match is at this tick, as bytes: the ball, the players, the dice
## and where the match stands.
func _state(sim: MatchSim) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_32(sim.tick_count)
	buffer.put_64(sim.rng.state)
	for value: int in [sim.phase, sim.score[0], sim.score[1], sim.controller, sim.held_by,
			sim.pass_receiver, sim.human_player[0], sim.human_player[1]]:
		buffer.put_8(value)
	for vector: Vector3 in [sim.ball.position, sim.ball.velocity, sim.ball.spin]:
		buffer.put_float(vector.x)
		buffer.put_float(vector.y)
		buffer.put_float(vector.z)
	for p in sim.players:
		for vector: Vector3 in [p.position, p.velocity, p.heading]:
			buffer.put_float(vector.x)
			buffer.put_float(vector.y)
			buffer.put_float(vector.z)
		buffer.put_double(p.stamina)
	return buffer.data_array


## Puppets for `people[team]` people in each team. Two matches that get
## puppets from the same seed get the same people.
func _puppets(sim: MatchSim, people: Array[int], seed_value: int) -> Array[Puppet]:
	var puppets: Array[Puppet] = []
	for team in 2:
		for seat in people[team]:
			if seat == 0:
				sim.set_human(team, true)
			else:
				sim.set_person(team, seat, true)
			puppets.append(Puppet.new(team, seat, seed_value * 10 + team + seat * 100))
	return puppets


## Plays a match to its end with these puppets and returns a fingerprint of
## every tick of it. `each_tick` is called after every tick, if it is given.
func _played(sim: MatchSim, puppets: Array[Puppet], each_tick := Callable()) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	while sim.phase != MatchSim.Phase.FULL_TIME and sim.tick_count < MAX_TICKS:
		for puppet in puppets:
			puppet.act(sim)
		sim.tick()
		hashing.update(_state(sim))
		if each_tick.is_valid():
			each_tick.call()
	return hashing.finish().hex_encode().left(16)


## A match in open play in which nobody moves on his own: everybody stands
## where the test puts him, the home team spread over its half and the away
## team out of the way. The ball lies where nobody reaches it.
func _still_match() -> MatchSim:
	var sim := MatchSim.new(11)
	sim.phase = MatchSim.Phase.IN_PLAY
	sim.restart_ready = false
	var places: Array[Vector3] = [Vector3(-19.0, 0.0, 0.0), Vector3(-10.0, 0.0, -4.0),
			Vector3(-10.0, 0.0, 4.0), Vector3(-13.0, 0.0, 0.0),
			Vector3(-2.0, 0.0, -5.0), Vector3(-2.0, 0.0, 5.0)]
	for p in sim.players:
		p.auto_move = false
		p.frozen = true
		p.velocity = Vector3.ZERO
		p.heading = Vector3.RIGHT
		p.position = places[p.slot] if p.team == 0 else Vector3(14.0 + p.slot, 0.0, 9.0)
	sim.ball.place(Vector3(8.0, 0.0, -8.0))
	return sim


## Lays the ball at the feet of a player.
func _ball_to(sim: MatchSim, id: int) -> void:
	var p := sim.players[id]
	sim.ball.place(p.position + p.heading * 0.5)
	sim.controller = -1


## Asks a player for a pass to a team-mate, as his person or the computer
## would, and lets the match play it.
func _pass(sim: MatchSim, from: int, to: int) -> void:
	_ball_to(sim, from)
	sim.players[from].request_action(PlayerCommand.Action.PASS, 0.3, Vector3.ZERO, to)
	sim.tick()


## The players the people of a team steer, by seat.
func _steered(sim: MatchSim, team: int) -> Array[int]:
	var ids: Array[int] = []
	for seat in MatchSim.MAX_PEOPLE:
		ids.append(sim.person_player(team, seat))
	return ids


## What is wrong with who steers whom right now, or "" if nothing is: nobody
## steers a goalkeeper, a player who was sent off or a player of the other
## team, no two people steer one player, and nobody sits where no person is.
func _seating_problem(sim: MatchSim) -> String:
	for team in 2:
		var seen := {}
		for seat in MatchSim.MAX_PEOPLE:
			var id := sim.person_player(team, seat)
			if id < 0:
				continue
			var p := sim.players[id]
			if not sim.has_person(team, seat):
				return "an empty seat steers player %d" % id
			if p.team != team or p.is_keeper() or p.sent_off:
				return "seat %d of team %d steers player %d" % [seat, team, id]
			if seen.has(id):
				return "two people steer player %d" % id
			if sim.seat_of(id) != seat:
				return "player %d does not know who steers him" % id
			seen[id] = true
	return ""


func _key_event(physical_keycode: Key, pressed := true) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode
	event.pressed = pressed
	return event


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## The controls of the game with a gamepad for each of the players 3 and 4.
func _four_devices() -> ControlScheme:
	var scheme := ControlScheme.new()
	scheme.gamepad_connected(61, "Some Gamepad", GAMEPAD_GUID)
	scheme.gamepad_connected(62, "Some Gamepad", GAMEPAD_GUID)
	scheme.set_gamepad("p3", 61)
	scheme.set_gamepad("p4", 62)
	return scheme


func test_people_of_one_team_sit_on_different_players() -> void:
	var sim := MatchSim.new(3)
	check(sim.people_count(0) == 0 and _steered(sim, 0) == [-1, -1, -1, -1],
			"a match starts with nobody playing")
	sim.set_human(0, true)
	check(sim.human_player[0] == sim.restart_taker and sim.person_player(0, 0) == sim.restart_taker,
			"the first person of the team that kicks off takes the kick-off")
	sim.set_person(0, 1, true)
	check(sim.person_player(0, 1) == 5, "the second gets the other forward")
	check(sim.human_team[0] and sim.has_person(0, 1) and not sim.has_person(0, 2)
			and sim.people_count(0) == 2, "two people play for the team")
	sim.set_person(0, 2, true)
	sim.set_person(0, 3, true)
	check(_steered(sim, 0) == [4, 5, 3, 2], "four people steer all but one of the outfield players")
	check(sim.seat_of(0) < 0 and sim.seat_of(3) == 2, "and nobody the goalkeeper")
	check(_seating_problem(sim) == "", "all is in order: %s" % _seating_problem(sim))
	check(sim.people_count(1) == 0 and sim.first_person_to_ball(1) < 0,
			"the other team is still the computer's")
	sim.set_person(1, 2, true)
	check(not sim.human_team[1] and sim.human_player[1] < 0 and sim.person_player(1, 2) == 10,
			"a team can have a second person without a first")


func test_a_pass_to_a_team_mates_player_stays_with_him() -> void:
	var sim := _still_match()
	sim.set_human(0, true)
	sim.set_person(0, 1, true)
	check(_steered(sim, 0) == [4, 5, -1, -1], "two people steer the two forwards")
	_pass(sim, 4, 5)
	check(sim.pass_receiver == 5 and sim.passes[0] == 1, "one passes to the other's player")
	check(_steered(sim, 0) == [4, 5, -1, -1], "and both keep the player they had")
	_pass(sim, 5, 4)
	check(_steered(sim, 0) == [4, 5, -1, -1], "also the other way round")


func test_a_pass_to_a_free_player_goes_to_the_person_who_passed() -> void:
	var sim := _still_match()
	sim.set_human(0, true)
	sim.set_person(0, 1, true)
	sim.players[1].request_action(PlayerCommand.Action.SHOOT, 0.5, Vector3.ZERO, -1)
	_pass(sim, 4, 1)
	check(sim.pass_receiver == 1, "the first person passes to a player nobody steers")
	check(_steered(sim, 0) == [1, 5, -1, -1], "and steers him from then on; the other stays")
	check(sim.players[1].pending_action == PlayerCommand.Action.NONE,
			"what the computer had asked of that player is dropped")
	check(sim.seat_of(4) < 0, "the player he left is the computer's")
	_pass(sim, 5, 4)
	check(_steered(sim, 0) == [1, 4, -1, -1], "the second person follows his own pass as well")


func test_a_free_player_on_the_ball_goes_to_the_nearest_person() -> void:
	var sim := _still_match()
	sim.set_human(0, true)
	sim.set_person(0, 1, true)
	_ball_to(sim, 2)
	sim.tick()
	check(sim.controller == 2, "a player nobody steers has the ball at his feet")
	check(_steered(sim, 0) == [4, 2, -1, -1],
			"he goes to the person whose player stood nearest: %s" % [_steered(sim, 0)])
	# The computer passes from one free player to another: the receiver is
	# 8 m from the second person's player and 10 m from the first one's.
	_pass(sim, 1, 5)
	check(sim.pass_receiver == 5 and _steered(sim, 0) == [4, 5, -1, -1],
			"a pass between two free players goes to the nearest person too: %s" % [
			_steered(sim, 0)])
	# The goalkeeper throws the ball out to a free player.
	sim.held_by = 0
	sim.controller = 0
	sim.players[0].request_action(PlayerCommand.Action.PASS, 0.3, Vector3.ZERO, 1)
	sim.tick()
	check(sim.held_by < 0 and sim.pass_receiver == 1, "the goalkeeper throws the ball out")
	check(_steered(sim, 0) == [1, 5, -1, -1], "and the nearest person gets the receiver: %s" % [
			_steered(sim, 0)])
	check(_seating_problem(sim) == "", "all is in order: %s" % _seating_problem(sim))


func test_switching_never_takes_a_team_mates_player() -> void:
	var sim := _still_match()
	sim.set_human(0, true)
	sim.set_person(0, 1, true)
	# The ball lies next to the second person's player.
	sim.ball.place(Vector3(-3.5, 0.0, 5.0))
	sim.tick()
	check(sim.intercept_times[5] < sim.intercept_times[2]
			and sim.intercept_times[2] < sim.intercept_times[1],
			"the second person's player is first to the ball, then two free players")
	sim.switch_player(0)
	check(_steered(sim, 0) == [2, 5, -1, -1],
			"the first person gets the nearest free player, not his team-mate's: %s" % [
			_steered(sim, 0)])
	sim.switch_player(0, 1)
	check(sim.person_player(0, 1) != 2 and sim.person_player(0, 1) != 5
			and sim.person_player(0, 0) == 2, "and the second person another free one")
	sim.set_person(0, 2, true)
	sim.set_person(0, 3, true)
	var free := 1
	while sim.seat_of(free) >= 0:
		free += 1
	sim.switch_player(0, 3)
	check(sim.person_player(0, 3) == free, "with four people one player is free to switch to")
	free = 1
	while sim.seat_of(free) >= 0:
		free += 1
	sim._send_off(sim.players[free])
	var before := _steered(sim, 0)
	check(not before.has(-1), "once he has gone every outfield player has somebody")
	for seat in MatchSim.MAX_PEOPLE:
		sim.switch_player(0, seat)
	check(_steered(sim, 0) == before, "then the switch key changes nothing")
	sim.switch_player(1, 1)
	check(_steered(sim, 1) == [-1, -1, -1, -1], "nor does it for a seat nobody sits on")


func test_a_restart_is_taken_by_whoever_steers_the_taker() -> void:
	var sim := _still_match()
	sim.set_human(0, true)
	sim.set_person(0, 1, true)
	sim._start_restart(MatchSim.Restart.KICK_IN, 0, Vector3(-2.0, 0.0, 10.0))
	check(sim.restart_taker == 5 and _steered(sim, 0) == [4, 5, -1, -1],
			"a kick-in next to the second person's player is his, and nothing changes")
	sim._start_restart(MatchSim.Restart.KICK_IN, 0, Vector3(-10.0, 0.0, -10.0))
	check(sim.restart_taker == 1, "a kick-in next to a free player is that player's")
	check(_steered(sim, 0) == [1, 5, -1, -1],
			"and he goes to the person whose player stood nearest: %s" % [_steered(sim, 0)])
	sim._start_restart(MatchSim.Restart.KICK_OFF, 0, Vector3.ZERO)
	check(sim.restart_taker == 4 and _steered(sim, 0) == [4, 5, -1, -1],
			"so does a kick-off: %s" % [_steered(sim, 0)])
	sim._start_restart(MatchSim.Restart.GOAL_KICK, 0, Vector3(-17.0, 0.0, 0.0))
	check(sim.restart_taker == 0 and _steered(sim, 0) == [4, 5, -1, -1],
			"a goal kick is the goalkeeper's, whom nobody steers")
	sim._start_restart(MatchSim.Restart.KICK_IN, 1, Vector3(2.0, 0.0, 10.0))
	check(_steered(sim, 0) == [4, 5, -1, -1] and _steered(sim, 1) == [-1, -1, -1, -1],
			"and a restart of the computer's team is nobody's")


func test_a_person_whose_player_is_sent_off_gets_a_free_one_or_sits_out() -> void:
	var sim := _still_match()
	sim.set_human(0, true)
	sim.set_person(0, 1, true)
	sim._send_off(sim.players[5])
	var second := sim.person_player(0, 1)
	check(second >= 1 and second <= 3, "the person whose player went off gets a free one (%d)"
			% second)
	check(sim.person_player(0, 0) == 4, "and his team-mate keeps his own")
	sim.set_person(0, 2, true)
	sim.set_person(0, 3, true)
	check(not _steered(sim, 0).has(-1) and _seating_problem(sim) == "",
			"four people steer the four outfield players who are left")
	sim._send_off(sim.players[sim.person_player(0, 2)])
	check(sim.person_player(0, 2) < 0 and sim.has_person(0, 2),
			"with no free player left, the person whose player goes off sits out")
	check(sim.person_player(0, 0) == 4 and sim.person_player(0, 1) == second,
			"the others keep their players")
	check(_seating_problem(sim) == "", "all is in order: %s" % _seating_problem(sim))
	sim.set_person(0, 1, false)
	check(sim.person_player(0, 2) == second and not sim.has_person(0, 1),
			"until a team-mate leaves: then he takes the player set free")


func test_leaving_and_joining_leaves_the_others_alone() -> void:
	var sim := _still_match()
	for team in 2:
		sim.set_human(team, true)
		sim.set_person(team, 1, true)
	check(_steered(sim, 0) == [4, 5, -1, -1] and _steered(sim, 1) == [10, 11, -1, -1],
			"two against two")
	sim.set_human(1, false)
	check(not sim.human_team[1] and sim.human_player[1] < 0, "the first person of a team leaves")
	check(sim.person_player(1, 1) == 11 and sim.people_count(1) == 1 and _steered(sim, 0)
			== [4, 5, -1, -1], "and everybody else plays on with the player he had")
	sim.switch_player(1, 1)
	check(sim.person_player(1, 1) != 11, "the one who stayed can switch to the player set free")
	sim.set_human(1, true)
	check(sim.human_team[1] and sim.human_player[1] != sim.person_player(1, 1)
			and sim.human_player[1] > MatchSim.TEAM_SIZE,
			"who comes back gets a player nobody steers")
	check(_seating_problem(sim) == "", "all is in order: %s" % _seating_problem(sim))


func test_the_computer_plays_the_players_nobody_steers() -> void:
	var sim := MatchSim.new(5)
	sim.set_human(0, true)
	sim.set_person(0, 1, true)
	var mark := Vector3(0.25, 0.0, 0.5)
	for p in sim.players:
		p.auto_move = false
		p.command.move = mark
	sim.phase = MatchSim.Phase.IN_PLAY
	sim.ball.place(Vector3(3.0, 0.0, 2.0))
	sim.tick()
	for p in sim.players:
		var steered := sim.seat_of(p.id) >= 0
		check((p.command.move == mark) == steered, "player %d %s" % [p.id,
				"is left to his person" if steered else "is told what to do by the computer"])
	check(sim.seat_of(4) == 0 and sim.seat_of(5) == 1 and sim.seat_of(1) < 0,
			"the two forwards are the people's")
	# Two people close to the ball: the computer sends nobody else after it.
	sim.players[4].position = Vector3(2.0, 0.0, 2.0)
	sim.players[5].position = Vector3(9.0, 0.0, 2.0)
	sim.players[1].position = Vector3(-6.0, 0.0, 2.0)
	sim.players[2].position = Vector3(-8.0, 0.0, 2.0)
	sim.players[3].position = Vector3(-10.0, 0.0, 2.0)
	sim._prediction_dirty = true
	sim._update_prediction()
	check(sim.first_person_to_ball(0) == 4, "the person nearest to the ball is the one who counts")
	check(sim.brains[0]._pick_chaser(sim, sim.first_person_to_ball(0)) < 0,
			"a ball a person reaches first is left to him")
	sim.players[4].position = Vector3(-15.0, 0.0, -8.0)
	sim.players[5].position = Vector3(-16.0, 0.0, 8.0)
	sim._prediction_dirty = true
	sim._update_prediction()
	check(sim.brains[0]._pick_chaser(sim, sim.first_person_to_ball(0)) == 1,
			"a ball both people are far from is fetched by the nearest free player")


func test_four_people_play_a_whole_match_in_any_split() -> void:
	var splits: Array[Array] = [[2, 2], [3, 1], [4, 0], [2, 0], [1, 3]]
	for index in splits.size():
		var people: Array[int] = []
		people.assign(splits[index])
		var sim := MatchSim.new(40 + index)
		sim.half_seconds = 15.0
		var puppets := _puppets(sim, people, 40 + index)
		var problems: Array[String] = []
		var changes := [0]
		var last := [_steered(sim, 0), _steered(sim, 1)]
		_played(sim, puppets, func() -> void:
			var problem := _seating_problem(sim)
			if problem != "" and problems.is_empty():
				problems.append("%s at tick %d" % [problem, sim.tick_count])
			for team in 2:
				var now := _steered(sim, team)
				if now != last[team]:
					changes[0] += 1
					last[team] = now)
		check(sim.phase == MatchSim.Phase.FULL_TIME, "%s reaches full time" % [people])
		check(problems.is_empty(), "%s: nobody ever steers what he must not (%s)" % [people,
				problems])
		check(sim.people_count(0) == people[0] and sim.people_count(1) == people[1],
				"%s: everybody is still there at the end" % [people])
		check(changes[0] > 20, "%s: players change hands during the match (%d times)" % [
				people, changes[0]])
		print("    %s people: %d : %d, passes %s, players changed hands %d times" % [people,
				sim.score[0], sim.score[1], sim.passes, changes[0]])


func test_every_machine_plays_the_match_that_was_recorded() -> void:
	var cases := {"nobody": [0, 0], "one": [1, 0], "one each": [1, 1]}
	for case: String in cases:
		var people: Array[int] = []
		people.assign(cases[case])
		var got: Array[String] = []
		for seed_value in SEEDS:
			var sim := MatchSim.new(seed_value)
			sim.half_seconds = HALF_SECONDS
			var puppets: Array[Puppet] = []
			for team in 2:
				if people[team] > 0:
					sim.set_human(team, true)
					puppets.append(Puppet.new(team, 0, seed_value * 10 + team))
			got.append(_played(sim, puppets))
		check(got == RECORDED[case], "%s: tick for tick the match that was recorded (got %s)" % [
				case, got])


func test_two_people_in_a_team_give_the_same_match_twice() -> void:
	var prints: Array[String] = []
	for run in 3:
		var seed_value := 77 if run < 2 else 78
		var sim := MatchSim.new(seed_value)
		sim.half_seconds = HALF_SECONDS
		prints.append(_played(sim, _puppets(sim, [2, 1], seed_value)))
	check(prints[0] == prints[1], "one seed and the same people: one match (%s, %s)" % [
			prints[0], prints[1]])
	check(prints[0] != prints[2], "another seed: another match")


## The same match as `MatchSim.new(seed_value)`, with the teams at the other
## ends of the pitch.
func _turned_match(seed_value: int) -> MatchSim:
	var sim := MatchSim.new(seed_value)
	sim.attack_dir[0] = -sim.attack_dir[0]
	sim.attack_dir[1] = -sim.attack_dir[1]
	sim.events.clear()
	sim._start_restart(MatchSim.Restart.KICK_OFF, sim.restart_team, Vector3.ZERO)
	sim._snap_to_auto_targets()
	return sim


## How far `b` is from being `a` turned by half a circle.
func _apart(a: MatchSim, b: MatchSim) -> float:
	var worst := 0.0
	for i in a.players.size():
		var p := a.players[i]
		var q := b.players[i]
		if p.sent_off != q.sent_off:
			return INF
		if p.sent_off:
			# He stands behind the far fence whichever way his team plays.
			continue
		worst = maxf(worst, (p.position + q.position).length())
		worst = maxf(worst, (p.velocity + q.velocity).length())
		worst = maxf(worst, (p.heading + q.heading).length())
	var turned := Vector3(-b.ball.position.x, b.ball.position.y, -b.ball.position.z)
	worst = maxf(worst, (a.ball.position - turned).length())
	turned = Vector3(-b.ball.velocity.x, b.ball.velocity.y, -b.ball.velocity.z)
	worst = maxf(worst, (a.ball.velocity - turned).length())
	return worst


func test_a_match_with_two_people_in_a_team_is_the_same_the_other_way_round() -> void:
	var exact_seconds := 0.0
	for seed_value in SEEDS:
		var a := MatchSim.new(seed_value)
		var b := _turned_match(seed_value)
		a.half_seconds = HALF_SECONDS
		b.half_seconds = HALF_SECONDS
		var people: Array[int] = [2, 2]
		var puppets_a := _puppets(a, people, seed_value)
		var puppets_b := _puppets(b, people, seed_value)
		check(_steered(a, 0) == _steered(b, 0) and _steered(a, 1) == _steered(b, 1),
				"seed %d: the same people start with the same players" % seed_value)
		while a.phase != MatchSim.Phase.FULL_TIME and a.tick_count < MAX_TICKS:
			for puppet in puppets_a:
				puppet.act(a)
			for puppet in puppets_b:
				puppet.act(b)
			a.tick()
			b.tick()
			var apart := _apart(a, b)
			var same_hands := _steered(a, 0) == _steered(b, 0) and _steered(a, 1) == _steered(b, 1)
			if apart > 0.0 or a.phase != b.phase or a.controller != b.controller or not same_hands:
				check(a.phase == b.phase and a.controller == b.controller and same_hands
						and apart < ROUNDING, ("seed %d: after %.1f s the two matches are %.6f "
						+ "apart, more than rounding") % [seed_value,
						a.tick_count / float(MatchSim.TICK_RATE), apart])
				break
			exact_seconds += MatchSim.DT
	print("    exact images of each other for %.1f s in all" % exact_seconds)
	# All of this proves nothing if the matches part before anybody has played.
	check(exact_seconds > SEEDS.size() * 5.0,
			"the matches are exact images for a while (were for %.1f s)" % exact_seconds)


func test_a_setup_with_three_and_four_people_makes_the_match_it_says() -> void:
	var database := TeamDatabase.new()
	var setup := MatchSetup.new(database.teams[0], database.teams[1])
	setup.seed_value = 6
	check(setup.people(0).is_empty() and setup.people(1).is_empty(), "a new setup has no people")
	setup.set_people(0, ["p1", "p3", "p4"])
	setup.set_people(1, ["p2"])
	check(setup.controls == ["p1", "p2"], "the first person of each team is where he always was")
	check(setup.more_controls[0] == PackedStringArray(["p3", "p4"])
			and setup.more_controls[1].is_empty(), "and the others are next to him")
	check(setup.is_human(0) and setup.is_human(1), "both teams are played by people")
	var sim := setup.create_sim()
	check(sim.people_count(0) == 3 and sim.people_count(1) == 1, "three against one")
	check(_steered(sim, 0) == [4, 5, 3, -1] and _steered(sim, 1) == [10, -1, -1, -1],
			"by seat, in the order of the setup: %s %s" % [_steered(sim, 0), _steered(sim, 1)])
	check(_seating_problem(sim) == "", "all is in order: %s" % _seating_problem(sim))

	setup.set_people(0, ["p2", "p4", "p1", "p3"])
	setup.set_people(1, [])
	sim = setup.create_sim()
	check(setup.controls == ["p2", ""] and not setup.is_human(1), "four in one team")
	check(sim.people_count(0) == 4 and sim.people_count(1) == 0 and not _steered(sim, 0).has(-1)
			and not sim.human_team[1], "is four people against the computer")

	setup.set_people(0, ["p1", "p2"])
	setup.set_people(1, ["p3", "p4"])
	sim = setup.create_sim()
	check(sim.people_count(0) == 2 and sim.people_count(1) == 2, "two against two")

	var old := MatchSetup.new(database.teams[0], database.teams[1])
	old.seed_value = 6
	old.controls = ["", "p1"]
	check(old.people(0).is_empty() and old.people(1) == PackedStringArray(["p1"]),
			"a setup that only says who the first person is has one person")
	sim = old.create_sim()
	check(sim.people_count(0) == 0 and sim.people_count(1) == 1 and sim.human_team[1],
			"and makes the match it always made")
	old.more_controls[1] = PackedStringArray(["p1", "", "p2"])
	check(old.people(1) == PackedStringArray(["p1", "p2"]),
			"nobody is counted twice, and an empty place is nobody")
	old.controls[1] = ""
	check(old.people(1).is_empty() and old.create_sim().people_count(1) == 0,
			"without a first person a team is the computer's")


func test_who_joins_during_the_match_gets_controls_nobody_holds() -> void:
	var setup := MatchSetup.friendly(TeamDatabase.new())
	setup.controls = ["", ""]
	check(setup.free_slot(0) == "p1" and setup.free_slot(1) == "p2",
			"the home team is player 1's and the away team player 2's")
	setup.controls = ["p1", ""]
	check(setup.free_slot(1) == "p2", "the second player joins the away team with his own keys")
	setup.controls = ["p2", ""]
	check(setup.free_slot(1) == "p1", "or with the first player's, if he has taken those")
	setup.controls = ["", "p1"]
	check(setup.free_slot(0) == "p2", "and the other way round")
	setup.set_people(0, ["p1", "p2"])
	setup.set_people(1, [])
	check(setup.free_slot(1) == "p3", "two together are joined by player 3")
	setup.set_people(0, ["p1", "p2", "p3"])
	check(setup.free_slot(1) == "p4", "three together by player 4")
	setup.set_people(0, ["p1", "p2", "p3", "p4"])
	check(setup.free_slot(1) == "", "and four together by nobody")


func test_the_hud_has_a_panel_for_each_person() -> void:
	var colours := PersonColours.pick([])
	var hud := MatchHud.new()
	var people: Array[int] = [hud.add_person("p1", 0, colours[0]),
			hud.add_person("p2", 1, colours[1]), hud.add_person("p3", 0, colours[2]),
			hud.add_person("p4", 0, colours[3])]
	var root := Control.new()
	hud.add_child(root)
	hud._build_people(root)
	check(people == [0, 1, 2, 3], "people are numbered as they come")
	check(hud._columns[0].get_child_count() == 3 and hud._columns[1].get_child_count() == 1,
			"three panels on the side of the home team, one on the side of the away team")
	var titles := hud._columns[0].find_children("", "Label", true, false)
	check(titles.size() == 3 and (titles[1] as Label).text == "Player 3"
			and (titles[1] as Label).get_theme_color("font_color") == colours[2],
			"each is named after its person and has his colour")
	check(not hud._panels[0].visible and not hud._panels[3].visible,
			"a panel is hidden until its person plays")
	hud.show_player(3, true, 0.5, 0.25)
	check(hud._panels[3].visible and not hud._panels[2].visible
			and is_equal_approx(hud._stamina[3].value, 0.5)
			and is_equal_approx(hud._power[3].value, 0.25), "and shows his bars when he does")
	hud.free()


func test_each_person_moves_his_own_player_with_his_own_keys() -> void:
	var scheme := ControlScheme.new()
	scheme.apply()
	var setup := MatchSetup.friendly(TeamDatabase.new())
	setup.seed_value = 4
	setup.set_people(0, ["p1", "p2"])
	var sim := setup.create_sim()
	var inputs: Array[HumanInput] = [HumanInput.new("p1", 0, 0), HumanInput.new("p2", 0, 1)]
	_send(_key_event(KEY_D))
	_send(_key_event(KEY_UP))
	for input in inputs:
		input.apply(sim)
	var first := sim.players[sim.person_player(0, 0)].command
	var second := sim.players[sim.person_player(0, 1)].command
	check(first != second, "two people of one team steer two players")
	check(first.move.is_equal_approx(Vector3(1.0, 0.0, 0.0)), "the keys of player 1 move the one")
	check(second.move.is_equal_approx(Vector3(0.0, 0.0, -1.0)), "those of player 2 the other")
	_send(_key_event(KEY_D, false))
	_send(_key_event(KEY_UP, false))
	sim.phase = MatchSim.Phase.IN_PLAY
	var before := _steered(sim, 0)
	_send(_key_event(KEY_KP_0))
	for input in inputs:
		input.apply(sim)
	_send(_key_event(KEY_KP_0, false))
	for input in inputs:
		input.apply(sim)
	check(sim.person_player(0, 0) == before[0], "the switch key of player 2 leaves player 1 alone")
	check(sim.person_player(0, 1) != before[1] and sim.person_player(0, 1) != before[0],
			"and gives player 2 a player nobody steered")


func test_every_person_has_a_colour_of_his_own() -> void:
	var database := TeamDatabase.new()
	var plain := PersonColours.pick([])
	check(plain.size() == 4 and plain == PersonColours.COLOURS.slice(0, 4),
			"four people, four colours")
	var changed := 0
	for home in database.teams:
		for away in database.teams:
			if home == away:
				continue
			var kits := MatchSetup.new(home, away).kits()
			var shirts: Array[Color] = [kits[0]["shirt"], kits[1]["shirt"]]
			var colours := PersonColours.pick(shirts)
			var narrowest := INF
			for a in colours.size():
				for shirt in shirts:
					narrowest = minf(narrowest, TeamData.colour_distance(colours[a], shirt))
				for b in range(a + 1, colours.size()):
					narrowest = minf(narrowest, TeamData.colour_distance(colours[a], colours[b]))
			check(narrowest >= PersonColours.TOO_CLOSE, ("%s against %s: the four colours are "
					+ "told apart from each other and from the shirts (%.2f)") % [home.name,
					away.name, narrowest])
			if colours != plain:
				changed += 1
	check(changed > 0, "a colour that looks like a shirt gives way (in %d pairings)" % changed)


func test_the_quick_match_asks_for_the_sides_that_were_picked() -> void:
	QuickMatchScreen.remembered = {}
	var screen := QuickMatchScreen.new()
	screen.database = TeamDatabase.new()
	screen.scheme = _four_devices()
	screen.ensure_built()
	check(screen.make_setup().people(0) == PackedStringArray(["p1"])
			and screen.make_setup().people(1).is_empty(), "it starts with one player, as ever")
	screen.who.index = QuickMatchScreen.Who.SIDES
	var setup := screen.make_setup()
	check(setup.people(0) == PackedStringArray(["p1", "p2"]) and setup.people(1).is_empty(),
			"own sides start with two people together")
	screen.sides.assign([0, 1, 0, 0])
	screen.who.changed.emit(screen.who.index)
	setup = screen.make_setup()
	check(setup.people(0) == PackedStringArray(["p1", "p3", "p4"])
			and setup.people(1) == PackedStringArray(["p2"]), "three against one is three against one")
	check(setup.controls == ["p1", "p2"] and setup.levels == [2, 2],
			"with the first person of each team where he always was")
	var sim := setup.create_sim()
	check(sim.people_count(0) == 3 and sim.people_count(1) == 1 and _seating_problem(sim) == "",
			"and so is the match")
	check(screen.who.text() == "Sides: three against one", "the line says so: %s" % screen.who.text())
	check(screen.cards[0].tag.text == "Home  ·  players 1, 3 and 4"
			and screen.cards[1].tag.text == "Away  ·  player 2",
			"and so do the cards: %s, %s" % [screen.cards[0].tag.text, screen.cards[1].tag.text])
	check(not Ui.focusable(screen).has(screen.level), "with people in both teams no computer plays")
	screen.sides.assign([1, 1, 1, 1])
	screen.who.changed.emit(screen.who.index)
	setup = screen.make_setup()
	check(setup.people(0).is_empty() and setup.people(1) == PackedStringArray(["p1", "p2", "p3",
			"p4"]) and setup.create_sim().people_count(1) == 4, "four together are four together")
	check(screen.who.text() == "Sides: four together" and Ui.focusable(screen).has(screen.level),
			"against a computer that can be set: %s" % screen.who.text())
	screen.level.index = 4
	check(screen.make_setup().levels == [4, 2], "the computer plays the team nobody plays")
	screen.sides.assign([0, 1, 0, 1])
	check(screen.make_setup().create_sim().people_count(0) == 2
			and screen.make_setup().create_sim().people_count(1) == 2, "two against two")
	screen.who.index = QuickMatchScreen.Who.TWO
	setup = screen.make_setup()
	check(setup.controls == ["p1", "p2"] and setup.people(0).size() == 1
			and setup.people(1).size() == 1, "the old choices are still what they were")
	screen.who.index = QuickMatchScreen.Who.SIDES
	screen.who.changed.emit(screen.who.index)
	screen.free()
	var again := QuickMatchScreen.new()
	again.scheme = _four_devices()
	again.ensure_built()
	check(again.who.index == QuickMatchScreen.Who.SIDES and again.sides == [0, 1, 0, 1],
			"the next visit starts from the sides picked last")
	again.free()
	QuickMatchScreen.remembered = {}


func test_a_slot_without_a_device_cannot_play() -> void:
	QuickMatchScreen.remembered = {}
	var screen := QuickMatchScreen.new()
	screen.scheme = ControlScheme.new()
	screen.ensure_built()
	screen.who.index = QuickMatchScreen.Who.SIDES
	screen.sides.assign([0, 1, 1, 0])
	var setup := screen.make_setup()
	check(setup.people(0) == PackedStringArray(["p1"]) and setup.people(1) == PackedStringArray(
			["p2"]), "without gamepads only the two keyboard layouts play")
	screen.scheme.gamepad_connected(63, "Some Gamepad", GAMEPAD_GUID)
	setup = screen.make_setup()
	check(setup.people(0) == PackedStringArray(["p1"]) and setup.people(1) == PackedStringArray(
			["p2"]), "the first gamepad goes to player 1, who plays already")
	screen.scheme.set_gamepad("p3", 63)
	check(screen.make_setup().people(1) == PackedStringArray(["p2", "p3"]),
			"a gamepad for player 3 lets him play")
	screen.scheme.gamepad_disconnected(63)
	screen.free()
	QuickMatchScreen.remembered = {}


func test_the_sides_are_picked_on_a_screen_of_their_own() -> void:
	QuickMatchScreen.remembered = {}
	var screen := QuickMatchScreen.new()
	screen.database = TeamDatabase.new()
	screen.scheme = _four_devices()
	screen.scheme.set_gamepad("p4", ControlScheme.NO_GAMEPAD)
	screen.ensure_built()
	check(Ui.reachable(screen.first_focus()).has(screen.pick_sides),
			"the button that leads there can be reached")
	check(Ui.reachable(screen.pick_sides).has(screen.kick_off)
			and Ui.reachable(screen.pick_sides).has(screen.home), "and left again")
	screen.pick_sides.pressed.emit()
	var sides := screen.above() as SidesScreen
	sides.ensure_built()
	check(sides != null and screen.who.index == QuickMatchScreen.Who.SIDES,
			"it opens the screen and makes its sides the ones that count")
	check(sides.choosers.size() == 4 and sides.rows.size() == 4, "four people, four lines")
	check(sides.team_names == [screen.database.teams[0].name, screen.database.teams[1].name],
			"the sides are called by the names of the teams")
	check(sides.first_focus() == sides.choosers[0], "the focus starts on the first person")
	var reached := Ui.reachable(sides.first_focus())
	check(reached.has(sides.choosers[1]) and reached.has(sides.choosers[2])
			and reached.has(sides.done), "everybody who can play can be reached, and the way out")
	check(not Ui.focusable(sides).has(sides.choosers[3]) and not reached.has(sides.choosers[3]),
			"a player without a device is passed over")
	check(sides.rows[3].caption.text.contains(SidesScreen.NO_DEVICE)
			and sides.rows[0].caption.text.contains("Keyboard, first layout")
			and sides.rows[2].caption.text.contains("Some Gamepad"),
			"each line says what its player plays with")
	check(sides.choosers[0].index == SidesScreen.Place.HOME
			and sides.choosers[2].index == SidesScreen.Place.OUT, "and where he stands")
	sides.choosers[2].step(1)
	sides.choosers[1].step(1)
	sides.choosers[1].step(1)
	check(screen.sides == [0, 1, 1, -1], "left and right move a person from side to side: %s" % [
			screen.sides])
	check(screen.make_setup().people(1) == PackedStringArray(["p2", "p3"]),
			"and the match is played by whoever was picked")
	check(sides.summary.text.contains("players 2 and 3") and sides.summary.text.contains(
			"player 1"), "the screen sums it up: %s" % sides.summary.text)
	sides.choosers[2].step(1)
	check(screen.sides[2] == 1, "a chooser stops at its ends")
	screen.scheme.set_gamepad("p3", ControlScheme.NO_GAMEPAD)
	check(screen.make_setup().people(1) == PackedStringArray(["p2"])
			and not Ui.focusable(sides).has(sides.choosers[2])
			and sides.choosers[2].index == SidesScreen.Place.OUT,
			"a person whose gamepad is gone plays no more")
	sides.done.pressed.emit()
	check(screen.above() == null and screen.page.visible, "\"Done\" leads back")
	check(screen.who.text() == "Sides: one against one", "to a line that says what was picked: %s"
			% screen.who.text())
	screen.free()
	QuickMatchScreen.remembered = {}


func test_people_and_splits_are_put_into_words() -> void:
	check(SidesScreen.people_text([]) == "the computer", "nobody")
	check(SidesScreen.people_text(["p2"]) == "player 2", "one")
	check(SidesScreen.people_text(["p1", "p3"]) == "players 1 and 3", "two")
	check(SidesScreen.people_text(["p1", "p2", "p4"]) == "players 1, 2 and 4", "three")
	check(SidesScreen.people_text(["p1", "p2", "p3", "p4"]) == "players 1, 2, 3 and 4", "four")
	var splits := {[0, 0]: "nobody", [1, 0]: "one player", [0, 1]: "one player",
			[2, 0]: "two together", [0, 3]: "three together", [4, 0]: "four together",
			[1, 1]: "one against one", [2, 1]: "two against one", [1, 3]: "one against three",
			[2, 2]: "two against two"}
	for split: Array in splits:
		check(SidesScreen.split_text(split[0], split[1]) == splits[split], "%s is \"%s\"" % [
				split, SidesScreen.split_text(split[0], split[1])])
