# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Slide tackles, fouls, the advantage rule, cards, free kicks and penalties.


## Gives every foul and never a card.
class Whistler extends Referee:
	func judge_foul(_rng: RandomNumberGenerator, _offending_team: int, _foul_seen: Foul) -> Call:
		return Call.FOUL

	func judge_card(_rng: RandomNumberGenerator, _offending_team: int, _foul_seen: Foul) -> Card:
		return Card.NONE


## Gives every foul and a yellow card with it.
class Booker extends Whistler:
	func judge_card(_rng: RandomNumberGenerator, _offending_team: int, _foul_seen: Foul) -> Card:
		return Card.YELLOW


## Gives every foul and a red card with it.
class Butcher extends Whistler:
	func judge_card(_rng: RandomNumberGenerator, _offending_team: int, _foul_seen: Foul) -> Card:
		return Card.RED


## Sees nothing.
class Blind extends Referee:
	func judge_foul(_rng: RandomNumberGenerator, _offending_team: int, _foul_seen: Foul) -> Call:
		return Call.NOTHING


func _run(sim: MatchSim, seconds: float) -> void:
	for i in roundi(seconds * MatchSim.TICK_RATE):
		sim.tick()


## A match in which both teams are steered by the test, so that the AI does
## not move the players it is about.
func _match(referee: Referee) -> MatchSim:
	var sim := MatchSim.new(11)
	sim.referee = referee
	sim.set_human(0, true)
	sim.set_human(1, true)
	return sim


## Puts the match into open play with only `active` free to move. Everybody
## else is parked in a corner and frozen.
func _open_play(sim: MatchSim, active: Array[int]) -> void:
	sim.phase = MatchSim.Phase.IN_PLAY
	sim.restart_ready = false
	sim.held_by = -1
	sim.controller = -1
	for p in sim.players:
		if p.sent_off:
			continue
		p.auto_move = false
		p.command.clear()
		p.cancel_action()
		p.velocity = Vector3.ZERO
		p.down_time = 0.0
		p.slide_time = 0.0
		p.touch_lock = 0.0
		p.touch_cooldown = 0.0
		p.frozen = not active.has(p.id)
		if p.frozen:
			var corner := 1.0 if p.team == 0 else -1.0
			p.position = Vector3(corner * (21.0 + p.id % MatchSim.TEAM_SIZE * 0.4), 0.0, 12.0)


## `victim` stands at `at` with the ball at his feet, facing along the pitch,
## and has it under control.
func _give_ball(sim: MatchSim, victim: PlayerSim, at: Vector3) -> void:
	sim.human_player[victim.team] = victim.id
	victim.position = at
	victim.heading = Vector3.RIGHT
	sim.ball.place(at + Vector3.RIGHT * 0.5)
	sim.tick()


## `slider` starts a slide tackle at `victim` from `offset` away. From behind
## he arrives at the man before the ball; from the front at the ball first.
func _start_tackle(sim: MatchSim, slider: PlayerSim, victim: PlayerSim, offset: Vector3) -> void:
	sim.human_player[slider.team] = slider.id
	slider.position = victim.position + offset
	slider.heading = -offset.normalized()
	slider.command.action = PlayerCommand.Action.TACKLE
	slider.command.aim = -offset.normalized()


## Runs the match for `seconds` and returns the events of each type that
## happened, the last one of each.
func _collect(sim: MatchSim, seconds: float) -> Dictionary:
	var seen := {}
	for i in roundi(seconds * MatchSim.TICK_RATE):
		sim.tick()
		for event in sim.events:
			seen[event["type"]] = event
	return seen


## Player `slider_id` slides into `victim_id` from behind at `at`.
func _foul(sim: MatchSim, slider_id: int, victim_id: int, at: Vector3) -> Dictionary:
	_open_play(sim, [slider_id, victim_id])
	_give_ball(sim, sim.players[victim_id], at)
	_start_tackle(sim, sim.players[slider_id], sim.players[victim_id], Vector3(-2.4, 0.0, 0.0))
	return _collect(sim, 1.0)


func test_slide_tackle_is_a_lunge_that_leaves_him_on_the_ground() -> void:
	var sim := _match(Referee.new())
	_open_play(sim, [10])
	var slider := sim.players[10]
	sim.human_player[1] = 10
	slider.position = Vector3(0.0, 0.0, 5.0)
	sim.ball.place(Vector3(10.0, 0.0, -5.0))
	var stamina := slider.stamina
	slider.command.action = PlayerCommand.Action.TACKLE
	slider.command.aim = Vector3.LEFT
	sim.tick()
	check(slider.slide_time > 0.0, "he is sliding")
	check(slider.is_busy(), "and cannot do anything else")
	check(slider.stamina < stamina, "a slide costs stamina")
	slider.command.move = Vector3(0.0, 0.0, 1.0)
	_run(sim, PlayerSim.SLIDE_SECONDS + 0.1)
	check_between(-slider.position.x, 1.5, 3.2, "the slide carries him two to three metres")
	check_near(slider.position.z, 5.0, 0.01, "in a straight line, whatever he steers")
	check(slider.slide_time <= 0.0 and slider.down_time > 0.0, "then he lies on the ground")
	_run(sim, PlayerSim.SLIDE_DOWN_SECONDS + 0.1)
	check(not slider.is_busy(), "and gets up again")


func test_goalkeeper_and_player_on_the_ball_do_not_slide() -> void:
	var sim := _match(Referee.new())
	_open_play(sim, [4, 6])
	var keeper := sim.players[6]
	sim.human_player[1] = 6
	keeper.position = Vector3(15.0, 0.0, 0.0)
	_give_ball(sim, sim.players[4], Vector3.ZERO)
	keeper.command.action = PlayerCommand.Action.TACKLE
	sim.players[4].command.action = PlayerCommand.Action.TACKLE
	sim.tick()
	check(keeper.slide_time <= 0.0, "a goalkeeper does not slide")
	check(sim.players[4].slide_time <= 0.0, "nor does the player who has the ball")


func test_slide_tackle_from_the_front_wins_the_ball() -> void:
	var sim := _match(Referee.new())
	_open_play(sim, [4, 10])
	var carrier := sim.players[4]
	var slider := sim.players[10]
	_give_ball(sim, carrier, Vector3.ZERO)
	check(sim.controller == 4, "the forward has the ball")
	_start_tackle(sim, slider, carrier, Vector3(3.0, 0.0, 0.0))
	var seen := _collect(sim, 1.0)
	check(seen.has(&"slide_tackle"), "the slide reaches the ball")
	check(seen.get(&"slide_tackle", {}).get("from", -1) == 4, "and takes it off the forward")
	check(sim.tackles[1] == 1, "which counts as a ball won")
	check(sim.last_touch_team == 1 and sim.controller != 4, "the forward has lost it")
	check(sim.ball.position.x < -0.5, "the ball is knocked on in the direction of the slide")
	check(not seen.has(&"knock_down") and carrier.down_time <= 0.0, "the forward stays on his feet")
	check(sim.fouls == [0, 0] and sim.phase == MatchSim.Phase.IN_PLAY, "no foul: play goes on")


func test_slide_tackle_from_behind_is_a_foul_and_a_free_kick() -> void:
	var sim := _match(Whistler.new())
	var seen := _foul(sim, 10, 4, Vector3(2.0, 0.0, 3.0))
	check(seen.has(&"knock_down"), "the forward is brought down")
	check(not seen.has(&"slide_tackle"), "the slide never reached the ball")
	check(seen.has(&"foul"), "the referee gives the foul")
	check(sim.fouls == [0, 1], "against the tackler's team")
	check(sim.phase == MatchSim.Phase.OUT, "play stops")
	check(sim.players[4].down_time > 0.0, "the fouled player is on the ground")
	check(not seen.has(&"card"), "this referee shows no card")

	_run(sim, MatchSim.FOUL_SECONDS + 0.1)
	check(sim.phase == MatchSim.Phase.RESTART, "then the restart is set up")
	check(sim.restart_type == MatchSim.Restart.FREE_KICK, "a free kick")
	check(sim.restart_team == 0, "for the team that was fouled")
	check(MatchSim.flat_distance(sim.restart_spot, Vector3(2.0, 0.0, 3.0)) < 0.3,
			"where the foul happened")
	check(sim.players[sim.restart_taker].team == 0, "taken by one of its players")
	for i in 600:
		sim.tick()
		if sim.restart_ready:
			break
	check(sim.restart_ready, "the free kick is ready within ten seconds")
	for i in range(MatchSim.TEAM_SIZE, 2 * MatchSim.TEAM_SIZE):
		check(MatchSim.flat_distance(sim.players[i].position, sim.restart_spot)
				>= MatchSim.FREE_KICK_DISTANCE - 0.01, "opponent %d keeps his distance" % i)
	check(sim.ball.velocity == Vector3.ZERO and sim.phase == MatchSim.Phase.RESTART,
			"the ball waits for the human who takes it")


func test_referee_who_sees_nothing_lets_play_go_on() -> void:
	var sim := _match(Blind.new())
	var seen := _foul(sim, 10, 4, Vector3.ZERO)
	check(seen.has(&"knock_down"), "the forward is brought down")
	check(seen.has(&"no_foul") and not seen.has(&"foul"), "but no foul is given")
	check(sim.fouls == [0, 0], "none is counted")
	check(sim.phase == MatchSim.Phase.IN_PLAY, "play goes on")


func test_foul_in_the_own_penalty_area_is_a_penalty() -> void:
	var sim := _match(Whistler.new())
	# Team 1 defends the goal at positive x in the first half.
	var seen := _foul(sim, 10, 4, Vector3(15.0, 0.0, 1.0))
	check(seen.get(&"foul", {}).get("restart", -1) == MatchSim.Restart.PENALTY,
			"a foul inside the area is a penalty")
	sim.set_human(0, false)
	sim.set_human(1, false)
	var kicked := false
	var outside := true
	var keeper_on_line := false
	var taker := -1
	for i in 1200:
		sim.tick()
		for event in sim.events:
			if event["type"] == &"shot":
				kicked = event.get("penalty", false)
				taker = event["player"]
		if kicked:
			for p in sim.players:
				if p.id != taker and not p.is_keeper() \
						and sim.pitch.in_penalty_area(p.position, 1.0):
					outside = false
			keeper_on_line = absf(sim.players[6].position.x - 19.7) < 0.05
			break
	check(sim.restart_type == MatchSim.Restart.PENALTY and sim.restart_team == 0,
			"the fouled team gets it")
	check(MatchSim.flat_distance(sim.restart_spot, sim.pitch.penalty_spot(1.0)) < 0.01,
			"from the penalty spot")
	check(kicked, "the AI takes the penalty")
	check(taker >= 1 and taker < MatchSim.TEAM_SIZE, "with an outfield player of its own")
	for i in range(1, MatchSim.TEAM_SIZE):
		check(sim.players[taker].attributes.shooting >= sim.players[i].attributes.shooting,
				"nobody in the team shoots better than the taker (player %d)" % i)
	check(outside, "everybody else waits outside the penalty area")
	check(keeper_on_line, "the goalkeeper is on his line when it is struck")
	check(sim.shots[0] == 1, "the penalty counts as a shot")
	check(sim.ball.velocity.x > 10.0, "and flies at the goal")
	_run(sim, 4.0)
	check(sim.phase != MatchSim.Phase.RESTART or sim.restart_type != MatchSim.Restart.PENALTY,
			"the match goes on after it")


func test_penalty_goes_where_the_taker_aims() -> void:
	for aim_z: float in [-1.0, 0.0, 1.0]:
		var sim := _match(Whistler.new())
		_foul(sim, 10, 4, Vector3(15.0, 0.0, 1.0))
		for i in 900:
			sim.tick()
			if sim.restart_ready:
				break
		var taker := sim.players[sim.restart_taker]
		check(sim.human_player[0] == taker.id, "the human takes the penalty himself")
		taker.command.action = PlayerCommand.Action.SHOOT
		taker.command.aim = Vector3(0.0, 0.0, aim_z)
		taker.command.power = 0.3
		sim.tick()
		check(sim.phase == MatchSim.Phase.IN_PLAY, "the kick starts play")
		var slope := sim.ball.velocity.z / sim.ball.velocity.x
		if aim_z == 0.0:
			check_between(slope, -0.1, 0.1, "no direction: down the middle")
		else:
			check_between(slope * aim_z, 0.13, 0.37, "aimed to one side: into that corner")


func test_second_yellow_card_sends_the_player_off() -> void:
	var sim := _match(Booker.new())
	var seen := _foul(sim, 10, 4, Vector3.ZERO)
	var offender := sim.players[10]
	check(seen.has(&"card") and not seen[&"card"]["red"], "a yellow card for the first foul")
	check(offender.yellow_cards == 1 and not offender.sent_off, "he is booked and stays on")
	check(sim.yellow_cards == [0, 1] and sim.red_cards == [0, 0], "one yellow card is counted")

	seen = _foul(sim, 10, 4, Vector3.ZERO)
	check(seen.has(&"card") and seen[&"card"]["red"] and seen[&"card"]["second_yellow"],
			"the second yellow is a red")
	check(offender.sent_off, "he is sent off")
	check(sim.sent_off_count(1) == 1 and sim.red_cards == [0, 1], "his team is a man down")
	check(absf(offender.position.z) > sim.pitch.half_width + sim.pitch.run_off,
			"he is outside the fence")
	check(sim.human_player[1] != 10, "the human gets another player")
	check(sim.intercept_times[8] < 1e5, "who is still on the pitch")

	var at := offender.position
	_run(sim, 6.0)
	check(offender.position == at, "a player who was sent off does not move")
	check(sim.restart_taker != 10 and sim.pass_receiver != 10, "and takes no part in the match")


func test_third_red_card_loses_the_match() -> void:
	# What it stands at when the third man goes, and what the match is lost by.
	for case: Array in [[[0, 0], [3, 0]], [[1, 2], [3, 0]], [[5, 2], [5, 0]], [[3, 4], [3, 0]]]:
		var sim := _match(Butcher.new())
		_foul(sim, 11, 4, Vector3.ZERO)
		_foul(sim, 10, 4, Vector3.ZERO)
		check(sim.sent_off_count(1) == 2 and sim.forfeited_by == -1, "with three players left it goes on")
		sim.score.assign(case[0])
		for team in 2:
			for goal: int in case[0][team]:
				sim.goals.append({"minute": 10, "team": team,
						"player": team * MatchSim.TEAM_SIZE + 4, "own_goal": false})
		var seen := _foul(sim, 8, 4, Vector3.ZERO)
		check(sim.players[8].sent_off and sim.red_cards == [0, 3], "a third player is sent off")
		check(sim.forfeited_by == 1 and seen.has(&"card"), "his team cannot go on")
		check(sim.phase == MatchSim.Phase.OUT, "but first the referee shows the card")
		seen = _collect(sim, MatchSim.RED_SECONDS + 0.2)
		check(sim.phase == MatchSim.Phase.FULL_TIME and seen.has(&"full_time"), "then it is over")
		check(sim.score == case[1], "%s becomes %s, not %s" % [case[0], case[1], sim.score])
		check(sim.winner() == 0, "for the team that is still there")
		check(sim.goals.size() == case[0][0] and sim.goals.all(func(goal: Dictionary) -> bool:
				return goal["team"] == 0), "the goals of the team that forfeits do not count")
		var result := MatchResult.from_sim(sim, MatchSetup.friendly(TeamDatabase.new()))
		check(result.forfeited_by == 1 and result.winner() == 0, "the result says so")
		var kept := MatchResult.from_dict(result.to_dict())
		check(kept.forfeited_by == 1 and kept.score == result.score, "also once it has been saved")


func test_stopping_a_chance_costs_a_card() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var fair := Referee.new()
	fair.competence = 1.0
	var soft := Foul.new()
	soft.kind = Foul.Kind.TRIP
	soft.impact = 3.0
	for case: Array in [
			[Foul.Chance.CLEAR, false, Foul.Kind.TRIP, Referee.Card.RED, "a clear chance is a red card"],
			[Foul.Chance.CLEAR, true, Foul.Kind.TRIP, Referee.Card.YELLOW,
				"with a penalty for it a yellow one"],
			[Foul.Chance.CLEAR, true, Foul.Kind.PULL, Referee.Card.RED,
				"unless he never went for the ball"],
			[Foul.Chance.PROMISING, false, Foul.Kind.PULL, Referee.Card.YELLOW,
				"a promising attack is a yellow card"],
			[Foul.Chance.NONE, false, Foul.Kind.TRIP, Referee.Card.NONE, "a soft trip is none"]]:
		soft.chance = case[0]
		soft.in_area = case[1]
		soft.kind = case[2]
		var usual := 0
		for i in 400:
			usual += int(fair.judge_card(rng, 0, soft) == case[3])
		check(usual > 390, "%s (%d of 400)" % [case[4], usual])


func test_the_match_sees_what_a_foul_has_spoiled() -> void:
	for case: Array in [[10.0, INF, Foul.Chance.CLEAR], [10.0, 0.5, Foul.Chance.PROMISING],
			[1.0, INF, Foul.Chance.PROMISING], [-10.0, INF, Foul.Chance.NONE]]:
		var sim := _match(Referee.new())
		_open_play(sim, [4, 10])
		var victim := sim.players[4]
		if case[1] < INF:
			sim.players[8].position = Vector3(case[0] + 4.0, 0.0, case[1])
		_give_ball(sim, victim, Vector3(case[0], 0.0, 0.0))
		victim.velocity = Vector3(5.0, 0.0, 0.0)
		check(sim._chance_of(victim, sim.players[10]) == case[2], "at %.0f m, a defender at %s"
				% [case[0], case[1]])
		victim.velocity = Vector3(-5.0, 0.0, 0.0)
		check(sim._chance_of(victim, sim.players[10]) == Foul.Chance.NONE, "going back he has none")
		victim.velocity = Vector3(5.0, 0.0, 0.0)
		sim.controller = -1
		check(sim._chance_of(victim, sim.players[10]) == Foul.Chance.NONE, "nor without the ball")


func test_a_clumsy_challenge_on_his_feet_can_be_a_foul() -> void:
	var kinds := {}
	var fouls := 0
	for seed_value in 400:
		var sim := MatchSim.new(seed_value + 1)
		sim.referee = Whistler.new()
		var behind := seed_value % 2 == 0
		_open_play(sim, [4, 10])
		var carrier := sim.players[4]
		var challenger := sim.players[10]
		_give_ball(sim, carrier, Vector3.ZERO)
		carrier.velocity = Vector3(3.0, 0.0, 0.0)
		challenger.position = carrier.position + Vector3(-0.7 if behind else 0.7, 0.0, 0.1)
		challenger.velocity = Vector3(6.0 if behind else -4.0, 0.0, 0.0)
		sim.events.clear()
		sim._challenge(challenger, carrier)
		for event in sim.events:
			if event["type"] == &"contact":
				fouls += 1
				kinds[event["kind"]] = kinds.get(event["kind"], 0) + 1
				check(sim.phase == MatchSim.Phase.OUT and sim.fouls == [0, 1], "it is whistled for")
				check((carrier.down_time > 0.0) == (event["kind"] == &"trip" or behind),
						"whoever is tripped or run over goes down")
	check_between(fouls, 8, 90, "now and then a challenge gets the man (%s)" % kinds)
	check(kinds.has(&"push"), "from behind it is a push")


func test_hard_tackles_are_punished_harder() -> void:
	var gentle := Foul.new()
	gentle.impact = 3.0
	var hard := Foul.new()
	hard.impact = 8.0
	check(hard.hardness() > gentle.hardness() + 1.0, "speed counts")
	gentle.from_side = true
	check(gentle.hardness() > 0.0, "so does the side he comes from")
	hard.kind = Foul.Kind.TRIP
	check(hard.hardness() < 1.5, "a trip is less than a slide")
	var player := PlayerSim.new()
	player.knock_down(Vector3(2.0, 0.0, 0.0), 1.0)
	check(player.down_time > PlayerSim.KNOCKED_DOWN_SECONDS, "who is hit hard stays down longer")
	check(player.fall_direction.is_equal_approx(Vector3.RIGHT), "and falls the way he was pushed")


func test_advantage_lets_the_fouled_team_play_on() -> void:
	var sim := _match(Booker.new())
	_open_play(sim, [4, 10])
	var victim := sim.players[4]
	# A team-mate waits for the pass.
	sim.players[5].position = Vector3(9.0, 0.0, 0.0)
	_give_ball(sim, victim, Vector3.ZERO)
	_start_tackle(sim, sim.players[10], victim, Vector3(-2.4, 0.0, 0.0))
	_run(sim, 0.15)
	# The ball is gone before the tackle arrives.
	victim.command.action = PlayerCommand.Action.PASS
	victim.command.pass_target = 5
	victim.command.power = 0.3
	var seen := _collect(sim, 0.4)
	check(seen.has(&"knock_down"), "the passer is brought down after his pass")
	check(seen.has(&"advantage") and not seen.has(&"foul"), "the referee plays advantage")
	check(sim.advantage_team == 0 and sim.phase == MatchSim.Phase.IN_PLAY, "play goes on")
	check(sim.fouls == [0, 1], "the foul is counted all the same")
	check(not seen.has(&"card"), "the card waits")

	seen = _collect(sim, MatchSim.ADVANTAGE_SECONDS + 0.5)
	check(sim.controller == 5, "the pass has arrived")
	check(sim.advantage_team == -1 and sim.phase == MatchSim.Phase.IN_PLAY,
			"after two seconds the foul is forgotten")
	check(not seen.has(&"foul") and not seen.has(&"card"), "without a whistle")

	# The card is shown when play next stops.
	sim.ball.place(Vector3(0.0, 0.0, sim.pitch.half_width + 0.5))
	seen = _collect(sim, 0.1)
	check(seen.has(&"out"), "the ball goes out")
	check(seen.has(&"card") and sim.players[10].yellow_cards == 1, "now he is booked")


func test_advantage_is_called_back_if_the_ball_is_lost() -> void:
	var sim := _match(Whistler.new())
	_open_play(sim, [4, 10])
	var victim := sim.players[4]
	# A team-mate waits for the pass.
	sim.players[5].position = Vector3(9.0, 0.0, 0.0)
	# An opponent stands in the way of the pass.
	var thief := sim.players[11]
	thief.position = Vector3(4.5, 0.0, 0.0)
	thief.heading = Vector3.LEFT
	_give_ball(sim, victim, Vector3.ZERO)
	_start_tackle(sim, sim.players[10], victim, Vector3(-2.4, 0.0, 0.0))
	_run(sim, 0.15)
	victim.command.action = PlayerCommand.Action.PASS
	victim.command.pass_target = 5
	victim.command.power = 0.3
	var seen := _collect(sim, 0.3)
	check(seen.has(&"advantage"), "the referee plays advantage at first")
	seen = _collect(sim, MatchSim.ADVANTAGE_SECONDS)
	check(seen.has(&"foul") and seen.get(&"foul", {}).get("called_back", false),
			"when the opponents win the ball he gives the foul after all")
	check(sim.fouls == [0, 1], "it is counted once")
	_run(sim, MatchSim.FOUL_SECONDS + 0.1)
	check(sim.restart_type == MatchSim.Restart.FREE_KICK and sim.restart_team == 0,
			"a free kick for the fouled team")
	check(MatchSim.flat_distance(sim.restart_spot, Vector3.ZERO) < 0.5, "where the foul happened")


func test_kick_off_without_the_usual_taker() -> void:
	var sim := _match(Butcher.new())
	# Team 0's usual kick-off taker is sent off for a foul.
	_foul(sim, 4, 10, Vector3.ZERO)
	check(sim.players[4].sent_off, "the forward who takes the kick-offs is sent off")
	sim.set_human(0, false)
	sim.set_human(1, false)
	# Then his team concedes a goal.
	sim.phase = MatchSim.Phase.IN_PLAY
	sim.ball.place(Vector3(-sim.pitch.half_length - 0.6, 0.5, 0.0))
	sim.tick()
	check(sim.score == [0, 1], "a goal for team 1")
	_run(sim, MatchSim.GOAL_SECONDS + 0.2)
	check(sim.restart_type == MatchSim.Restart.KICK_OFF and sim.restart_team == 0,
			"team 0 kicks off")
	check(sim.restart_taker == 5, "with its other forward")
	_run(sim, 9.0)
	check(sim.phase == MatchSim.Phase.IN_PLAY, "and the match goes on")
	check(MatchSim.flat_distance(sim.players[4].position, Vector3.ZERO) > 10.0,
			"without the player who was sent off")


func test_ai_match_under_a_merciless_referee() -> void:
	var sim := MatchSim.new(5)
	sim.referee = Butcher.new()
	sim.half_seconds = 90.0
	var limit_x := sim.pitch.half_length + sim.pitch.run_off + 0.5
	var limit_z := sim.pitch.half_width + sim.pitch.run_off + 0.5
	var counts := {}
	var broken := false
	var ticks := 0
	while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 60000:
		sim.tick()
		ticks += 1
		for event in sim.events:
			counts[event["type"]] = counts.get(event["type"], 0) + 1
		# A ball that has gone out may fly over the fence. One in play is inside it.
		var b := sim.ball.position
		var outside := absf(b.x) > limit_x or absf(b.z) > limit_z
		if is_nan(b.x) or is_nan(b.z) or (outside and sim.phase == MatchSim.Phase.IN_PLAY):
			broken = true
			break
		var taker_gone := sim.phase == MatchSim.Phase.RESTART \
				and sim.players[sim.restart_taker].sent_off
		if sim.human_player != [-1, -1] or taker_gone \
				or (sim.controller >= 0 and sim.players[sim.controller].sent_off):
			broken = true
			break
	print("    %d ticks, score %d:%d, fouls %s, red cards %s, free kicks and penalties: %s"
			% [ticks, sim.score[0], sim.score[1], sim.fouls, sim.red_cards, counts.get(&"foul", 0)])
	check(not broken, "the match stays in order")
	check(sim.phase == MatchSim.Phase.FULL_TIME, "it reaches full time")
	check(sim.red_cards[0] + sim.red_cards[1] >= 1, "players were sent off")
	var too_few := maxi(sim.red_cards[0], sim.red_cards[1]) == MatchSim.FORFEIT_SENT_OFF
	check(too_few == (sim.forfeited_by >= 0), "it is forfeited if a team has too few left")
	if sim.forfeited_by >= 0:
		check(sim.score[sim.forfeited_by] == 0, "and then that team has not scored")
	for team in 2:
		check(sim.sent_off_count(team) <= MatchSim.FORFEIT_SENT_OFF,
				"team %d keeps at least two players" % team)
		check(sim.sent_off_count(team) == sim.red_cards[team],
				"team %d: every red card is a player off the pitch" % team)


## A slide at the usual speed.
func _slide(ball_distance: float, from_behind: bool, from_side: bool, played_ball: bool) -> Foul:
	var foul := Foul.new()
	foul.impact = 5.0
	foul.ball_distance = ball_distance
	foul.from_behind = from_behind
	foul.from_side = from_side
	foul.played_ball = played_ball
	return foul


func test_referee_personality_changes_his_decisions() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var samples := 4000
	var sharp := Referee.new()
	sharp.competence = 1.0
	var poor := Referee.new()
	poor.competence = 0.2
	var biased := Referee.new()
	biased.bias = 1.0
	var slide := Foul.new()
	var given := {"sharp": 0, "poor": 0, "for": 0, "against": 0}
	for i in samples:
		if sharp.judge_foul(rng, 0, slide) == Referee.Call.FOUL:
			given["sharp"] += 1
		if poor.judge_foul(rng, 0, slide) == Referee.Call.FOUL:
			given["poor"] += 1
		if biased.judge_foul(rng, 0, slide) == Referee.Call.FOUL:
			given["for"] += 1
		if biased.judge_foul(rng, 1, slide) == Referee.Call.FOUL:
			given["against"] += 1
	check_between(float(given["sharp"]) / samples, 0.85, 1.0, "a competent referee sees most fouls")
	check_between(float(given["poor"]) / samples, 0.05, 0.4, "a poor one misses most of them")
	check(given["for"] * 3 < given["against"],
			"a biased referee whistles far more against the team he does not favour")

	var fair := Referee.new()
	var strict := Referee.new()
	strict.strictness = 1.0
	var cards := {"front": 0, "side": 0, "behind": 0, "behind_red": 0,
			"late_behind_red": 0, "strict": 0, "ball_first": 0}
	for i in samples:
		if fair.judge_card(rng, 0, _slide(0.5, false, false, false)) != Referee.Card.NONE:
			cards["front"] += 1
		var behind := fair.judge_card(rng, 0, _slide(0.5, true, false, false))
		if behind != Referee.Card.NONE:
			cards["behind"] += 1
		if behind == Referee.Card.RED:
			cards["behind_red"] += 1
		if fair.judge_card(rng, 0, _slide(5.0, true, false, false)) == Referee.Card.RED:
			cards["late_behind_red"] += 1
		if fair.judge_card(rng, 0, _slide(0.0, true, false, true)) != Referee.Card.NONE:
			cards["ball_first"] += 1
		if fair.judge_card(rng, 0, _slide(0.5, false, true, false)) != Referee.Card.NONE:
			cards["side"] += 1
		if strict.judge_card(rng, 0, _slide(0.5, false, true, false)) != Referee.Card.NONE:
			cards["strict"] += 1
	check(float(cards["front"]) / samples < 0.02, "a fair tackle from the front is no card")
	check_between(float(cards["behind"]) / samples, 0.5, 0.9, "from behind it usually is one")
	check(float(cards["behind_red"]) / samples < 0.05, "but seldom a red one")
	check(cards["ball_first"] * 1.5 < cards["behind"],
			"and less often if he got the ball before the man")
	check_between(float(cards["late_behind_red"]) / samples, 0.05, 0.4,
			"late and from behind is a red card more often")
	check(float(cards["side"]) / samples < 0.15, "a tackle from the side is seldom a card")
	check(float(cards["strict"]) / samples > 0.5, "but a strict referee books most of them")


func test_a_ball_at_head_height_is_headed() -> void:
	for case: Array in [[14.0, &"shot"], [-14.0, &"header"], [0.0, &"header"]]:
		var sim := _match(Referee.new())
		_open_play(sim, [4, 5, 10])
		var p := sim.players[4]
		var dir := sim.attack_dir[0]
		p.position = Vector3(case[0] * dir, 0.0, 1.0)
		sim.players[5].position = Vector3((case[0] - 1.0) * dir, 0.0, -5.0)
		sim.controller = -1
		sim.ball.position = p.position + Vector3(0.1, 1.8, 0.0)
		sim.ball.velocity = Vector3(0.0, -1.0, 6.0)
		sim.events.clear()
		sim._ball_contacts()
		var seen: Array = sim.events.filter(func(event: Dictionary) -> bool:
			return event["type"] == case[1] and event["player"] == 4)
		check(seen.size() == 1, "%.0f m up the pitch it is a %s" % [case[0], case[1]])
		if case[1] == &"shot":
			check(seen.size() == 1 and seen[0].get("header") == true and sim.shots[0] == 1,
					"with the head, and it counts as a shot")
			check(sim.ball.velocity.x * dir > 8.0, "at the goal")
		elif case[0] < 0.0:
			check(sim.ball.velocity.x * dir > 3.0 and sim.ball.velocity.y > 2.0,
					"away from his own goal")
		check(sim.last_touch_player == 4 and p.touch_lock > 0.0, "and he has played it")
	var p := PlayerSim.new()
	check(not p.can_head(Vector3(0.0, 0.9, 0.0)), "too low for a header")
	check(not p.can_head(Vector3(0.0, 2.6, 0.0)), "too high for one")
	check(not p.can_head(Vector3(1.0, 1.8, 0.0)), "too far away")
