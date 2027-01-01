# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamBrain
extends RefCounted
## First, simple team AI. It fills in the commands of every player of one
## team that is not controlled by a human.
##
## Roles each tick: the player on the ball dribbles, passes or shoots, and
## goes after the ball when it gets away from his feet. He shoots from close
## in whenever a corner of the goal is open, and from further out only now
## and then. Without the ball, the player who can reach it first goes for it
## and a second one gets between the ball and the goal; everybody else holds
## a position that moves with the ball. A loose ball close to the own goal is
## played first time. The goalkeeper stands between ball and goal, comes for
## loose balls and dives for shots. A defender who cannot get to the ball on
## his feet may slide for it, and thinks twice before he does so from behind,
## in his own penalty area or on a yellow card, and he does not do it at all
## when one more red card would lose the match.
##
## A team plays at one of five levels. The level sets how quickly the team
## decides and reacts and how well it chooses, on the ball and without it;
## the players and what they are able to do stay the same.

## How well a team decides and reacts. NORMAL is the team the balance of the
## match was tuned with.
enum Level { BEGINNER, EASY, NORMAL, HARD, EXPERT }

## How far the places of a formation move with the ball, as shares of its way
## from the centre spot, up the pitch and across it. A midfielder goes further
## along with it than the others, and so does the one of three defenders who
## steps up while his team has the ball.
const FOLLOWS := Vector2(0.45, 0.3)
const MIDDLE_FOLLOWS := Vector2(0.5, 0.35)
## A goalkeeper who goes the right way gets to a soft penalty in the corner,
## but not to a hard one.
const PENALTY_DIVE_SPEED := 2.6
## A defender this close to the line of a shot is in its way.
const SHOT_LANE_WIDTH := 0.8
## A dribbled ball further from the foot than this has got away.
const BALL_AHEAD_DISTANCE := 1.5
## Seconds a player sticks to the side he has chosen to go round an opponent.
const DODGE_SECONDS := 0.8
## So many corners go high into the middle, if somebody is there.
const CROSS_SHARE := 0.6

## What a level sets: for each variable one value per level, from BEGINNER to
## EXPERT. The one in the middle is NORMAL and is the variable's own default.
## The values were chosen by letting the levels play each other: see
## tools/difficulty_report.gd.
const LEVEL_VALUES := {
	&"reaction_time": [0.6, 0.45, 0.3, 0.3, 0.2],
	&"settling_pace": [0.7, 0.8, 1.0, 1.0, 1.0],
	&"pressure_distance": [4.0, 3.6, 3.0, 2.6, 2.0],
	&"pass_lane_width": [1.0, 1.1, 1.2, 1.2, 1.2],
	&"pass_reading": [0.0, 0.0, 0.0, 0.1, 0.3],
	&"sure_shooting_range": [11.0, 10.5, 10.0, 10.0, 10.0],
	&"shot_corner_margin": [1.0, 0.8, 0.6, 0.6, 0.6],
	&"defence_reaction_time": [0.2, 0.15, 0.0, 0.0, 0.0],
	&"closing_distance": [0.8, 0.7, 0.4, 0.4, 0.4],
	&"covers": [false, true, true, true, true],
	&"cover_distance": [5.0, 5.0, 5.0, 4.0, 2.5],
	&"marking": [0.0, 0.0, 0.0, 0.0, 1.0],
	&"keeper_reaction_time": [0.42, 0.37, 0.3, 0.26, 0.18],
}

var team := 0
## The level the team plays at. Change it with set_level().
var level := Level.NORMAL
## Seconds a player needs on the ball before he can pass or shoot.
var reaction_time := 0.3
## Shots are tried from inside this distance.
var shooting_range := 15.0
## From inside this distance he shoots whenever he sees the goal. From
## further out he does so only if he has nothing better to do with the ball.
var sure_shooting_range := 10.0
## Share of his spells on the ball in which he fancies a shot from further out.
var long_shot_rate := 0.3
## A loose ball this close to the own goal is cleared, not brought under control.
var clearing_range := 10.0
## Seconds an average goalkeeper needs to react to a shot.
var keeper_reaction_time := 0.3
## How often a defender who could slide for the ball does so, from 0 to 1.
var slide_tackle_rate := 0.12
## A free kick this close to the goal is defended with a wall.
var wall_range := 16.0
## Share of his pace at which a player moves with the ball until his
## `reaction_time` is over: below 1 he dwells on it while he makes up his mind.
var settling_pace := 1.0
## With an opponent this close he is closed down, and passes to whoever is
## free. The cooler he is, the nearer he lets an opponent come first.
var pressure_distance := 3.0
## An opponent this close to the line of a pass is in its way.
var pass_lane_width := 1.2
## How much wider he takes that lane to be for every metre the pass has
## travelled: an opponent further along it has more time to step in.
var pass_reading := 0.0
## How far inside the post he aims a shot, in metres.
var shot_corner_margin := 0.6
## Seconds the team needs after it has lost the ball before anybody goes
## for it or gets behind it.
var defence_reaction_time := 0.0
## How far on the side of his own goal the player who closes down a man
## running with the ball stays away from it, in metres. From further off
## the ball is out of his reach until it is brought to him.
var closing_distance := 0.4
## True if a second player gets between the ball and the goal.
var covers := true
## How far from the ball he does so, in metres. Nearer, he is sooner there
## when the first defender is beaten.
var cover_distance := 5.0
## How closely the players without a task stand to an opponent who could be
## passed to, from 0 (they hold their positions) to 1 (they mark him).
var marking := 0.0

var _dive_wait := 0.0
## Seconds since the team lost the ball, 0 while it has it or play has stopped.
var _lost_time := 0.0
## Per player of the team: seconds until he may think about sliding again.
var _slide_wait := PackedFloat32Array()
## Side each player goes round an opponent on (-1 or 1) and the seconds he
## still sticks to it.
var _dodge_side := PackedFloat32Array()
var _dodge_time := PackedFloat32Array()


func _init(team_index: int) -> void:
	team = team_index
	_slide_wait.resize(MatchSim.TEAM_SIZE)
	_dodge_side.resize(MatchSim.TEAM_SIZE)
	_dodge_time.resize(MatchSim.TEAM_SIZE)


## Makes the team play at `value`. A level changes how the team decides and
## how quickly it reacts, not what its players are able to do.
func set_level(value: Level) -> void:
	level = value
	for variable: StringName in LEVEL_VALUES:
		set(variable, LEVEL_VALUES[variable][value])


func think(sim: MatchSim) -> void:
	_dive_wait = maxf(0.0, _dive_wait - MatchSim.DT)
	for i in _slide_wait.size():
		_slide_wait[i] = maxf(0.0, _slide_wait[i] - MatchSim.DT)
		_dodge_time[i] = maxf(0.0, _dodge_time[i] - MatchSim.DT)
	var first := team * MatchSim.TEAM_SIZE
	var in_play := sim.phase == MatchSim.Phase.IN_PLAY
	var we_control := sim.controller >= 0 and sim.players[sim.controller].team == team
	var human := sim.first_person_to_ball(team)
	var chaser := -1
	var cover := -1
	var our_pass := sim.pass_receiver >= 0 and sim.players[sim.pass_receiver].team == team
	var defending := in_play and not we_control and not our_pass and sim.held_by < 0
	_lost_time = _lost_time + MatchSim.DT if defending else 0.0
	if defending and _lost_time > defence_reaction_time:
		# One man goes to the ball, a second one gets between it and the goal.
		chaser = _pick_chaser(sim, human)
		if covers:
			cover = _pick_cover(sim, chaser)
	var marks := {}
	if marking > 0.0 and defending and sim.controller >= 0:
		marks = _marks(sim, chaser, cover)
	var wall := {}
	if sim.phase == MatchSim.Phase.RESTART and sim.restart_team != team \
			and sim.restart_type == MatchSim.Restart.FREE_KICK:
		wall = _wall(sim)

	for i in range(first, first + MatchSim.TEAM_SIZE):
		if sim.seat_of(i) >= 0 and not _takes_over(sim, i):
			continue
		var p := sim.players[i]
		p.command.clear()
		if p.sent_off or p.auto_move or p.is_busy():
			continue
		if p.frozen:
			_take_restart(sim, p)
		elif p.is_keeper():
			_keeper(sim, p)
		elif sim.phase == MatchSim.Phase.RESTART:
			if sim.restart_type == MatchSim.Restart.KICK_OFF \
					or sim.restart_type == MatchSim.Restart.PENALTY:
				_move_to(p, p.auto_target, false)
			elif wall.has(i):
				_move_to(p, wall[i], true)
			else:
				_move_to(p, _anchor(sim, p, sim.restart_team == team), false)
		elif not in_play:
			_move_to(p, _anchor(sim, p, false), false)
		elif sim.controller == i:
			_carrier(sim, p)
		elif i == chaser:
			_chase(sim, p)
		elif i == cover:
			_cover(sim, p)
		elif sim.pass_receiver == i:
			_move_to(p, sim.intercept_points[i], true, false)
			p.command.touch = _carry_direction(sim, p)
		elif marks.has(i):
			_move_to(p, marks[i], true)
		else:
			_move_to(p, _anchor(sim, p, we_control), false)


# --- outfield players -------------------------------------------------------

func _pick_chaser(sim: MatchSim, human: int) -> int:
	var best := -1
	for i in range(team * MatchSim.TEAM_SIZE + 1, (team + 1) * MatchSim.TEAM_SIZE):
		if sim.seat_of(i) >= 0 or sim.players[i].sent_off:
			continue
		if best < 0 or sim.intercept_times[i] < sim.intercept_times[best]:
			best = i
	# An opponent on the ball is left to a human who is about as close. A
	# loose ball is not: whoever gets there first goes.
	var margin := 0.5 if sim.controller >= 0 else 0.0
	if human >= 0 and best >= 0 \
			and sim.intercept_times[human] <= sim.intercept_times[best] + margin:
		return -1
	return best


func _pick_cover(sim: MatchSim, chaser: int) -> int:
	var point := _cover_point(sim)
	var best := -1
	var best_distance := INF
	for i in range(team * MatchSim.TEAM_SIZE + 1, (team + 1) * MatchSim.TEAM_SIZE):
		if sim.seat_of(i) >= 0 or i == chaser or sim.players[i].sent_off:
			continue
		var distance := MatchSim.flat_distance(sim.players[i].position, point)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


## A point between the ball and the own goal.
func _cover_point(sim: MatchSim) -> Vector3:
	var ball := MatchSim.flat(sim.ball.position)
	var goal := Vector3(sim.own_goal_x(team), 0.0, 0.0)
	var to_goal := goal - ball
	return ball + to_goal.normalized() * minf(cover_distance, to_goal.length() * 0.5)


func _chase(sim: MatchSim, p: PlayerSim) -> void:
	var target := sim.intercept_points[p.id]
	if sim.controller < 0 and sim.intercept_times[p.id] < 0.4:
		var own_goal := Vector3(sim.own_goal_x(team), 0.0, 0.0)
		var pace := MatchSim.flat(sim.ball.velocity - p.velocity).length()
		if MatchSim.flat_distance(sim.ball.position, own_goal) < clearing_range \
				and pace <= p.attributes.max_control_speed():
			# No time for a first touch here: play it first time, to a
			# team-mate if one is free, otherwise away from the goal.
			var mate := _best_pass(sim, p, true)
			if mate != null and not mate.is_keeper():
				p.command.action = PlayerCommand.Action.PASS
				p.command.pass_target = mate.id
				p.command.power = 0.4
			else:
				# Up the pitch along the nearer flank, short enough to stay in play.
				var wide := 1.0 if sim.ball.position.z >= 0.0 else -1.0
				var up_field := Vector3(own_goal.x + sim.attack_dir[team] * 28.0, 0.0,
						wide * (sim.pitch.half_width - 3.0))
				p.command.action = PlayerCommand.Action.SHOOT
				p.command.aim = MatchSim.flat(up_field - sim.ball.position).normalized()
				p.command.power = 0.2
	if sim.controller >= 0:
		# An opponent has it: close him down from the side of the own goal.
		var carrier := sim.players[sim.controller]
		var ball := MatchSim.flat(sim.ball.position)
		var goal := Vector3(sim.own_goal_x(team), 0.0, 0.0)
		var stand_off := closing_distance
		if carrier.velocity.length() < 1.0:
			# A man who stands on the ball is not given more room than a step.
			stand_off = minf(stand_off, 0.4)
		target = ball + carrier.velocity * 0.3 + (goal - ball).normalized() * stand_off
		if _wants_to_slide(sim, p, carrier):
			p.command.action = PlayerCommand.Action.TACKLE
			p.command.aim = MatchSim.flat(ball + carrier.velocity * 0.2 - p.position)
			return
	else:
		p.command.touch = _carry_direction(sim, p)
	_move_to(p, target, true, false)


## True if `p`, who is closing down `carrier`, should slide for the ball now.
func _wants_to_slide(sim: MatchSim, p: PlayerSim, carrier: PlayerSim) -> bool:
	var slot := p.id - team * MatchSim.TEAM_SIZE
	if _slide_wait[slot] > 0.0 or p.stamina < 0.15 or carrier.is_keeper() \
			or sim.ball.position.y > 0.4:
		return false
	var ball := MatchSim.flat(sim.ball.position)
	var to_ball := MatchSim.flat(ball + carrier.velocity * 0.2 - p.position)
	var distance := to_ball.length()
	if distance < 1.3 or distance > 2.6:
		return false
	var direction := to_ball / distance
	# He has to be running at the ball already.
	var speed := p.velocity.length()
	if speed < 2.0 or p.velocity.dot(direction) < speed * 0.7:
		return false
	# 1 means from straight behind the player on the ball, -1 from the front.
	var approach := direction.dot(carrier.heading)
	var chance := slide_tackle_rate
	if approach > 0.5:
		# From behind is asking for a card: only close to the own goal.
		var goal := Vector3(sim.own_goal_x(team), 0.0, 0.0)
		chance = slide_tackle_rate * 0.4 if MatchSim.flat_distance(ball, goal) < 13.0 else 0.0
	if approach > 0.0 and sim.pitch.in_penalty_area(carrier.position, -sim.attack_dir[team]):
		# Not worth a penalty.
		chance = 0.0
	if MatchSim.flat_distance(p.position, ball) > MatchSim.flat_distance(p.position, carrier.position):
		# The man is between him and the ball.
		chance *= 0.3
	if p.yellow_cards > 0:
		chance *= 0.4
	if sim.sent_off_count(team) >= MatchSim.FORFEIT_SENT_OFF - 1:
		# One more red card and the match is lost.
		chance = 0.0
	_slide_wait[slot] = 1.5
	if sim.rng.randf() >= chance:
		return false
	_slide_wait[slot] = 5.0
	return true


func _cover(sim: MatchSim, p: PlayerSim) -> void:
	_move_to(p, _cover_point(sim), true)


## Where the players without a task stand while an opponent has the ball, by
## player id: each between his position and the nearest opponent who could be
## passed to, a metre from that man on the side of the own goal if `marking`
## is 1. No two of them take the same man.
func _marks(sim: MatchSim, chaser: int, cover: int) -> Dictionary:
	var places := {}
	var taken := {}
	var goal := Vector3(sim.own_goal_x(team), 0.0, 0.0)
	var theirs := (1 - team) * MatchSim.TEAM_SIZE
	for i in range(team * MatchSim.TEAM_SIZE + 1, (team + 1) * MatchSim.TEAM_SIZE):
		var p := sim.players[i]
		if sim.seat_of(i) >= 0 or i == chaser or i == cover or p.sent_off:
			continue
		var anchor := _anchor(sim, p, false)
		var best := -1
		var best_distance := INF
		for j in range(theirs + 1, theirs + MatchSim.TEAM_SIZE):
			if j == sim.controller or taken.has(j) or sim.players[j].sent_off:
				continue
			var distance := MatchSim.flat_distance(sim.players[j].position, anchor)
			if distance < best_distance:
				best_distance = distance
				best = j
		if best < 0:
			continue
		taken[best] = true
		var man := MatchSim.flat(sim.players[best].position)
		places[i] = anchor.lerp(man + (goal - man).normalized(), marking)
	return places


func _carrier(sim: MatchSim, p: PlayerSim) -> void:
	var cmd := p.command
	var dir := sim.attack_dir[team]
	var pitch := sim.pitch
	var goal := Vector3(dir * pitch.half_length, 0.0, 0.0)
	var goal_distance := maxf(MatchSim.flat_distance(goal, p.position), 0.01)
	var threat := _nearest_opponent(sim, p.position)
	var threat_distance := MatchSim.flat_distance(threat.position, p.position)
	var may_decide := sim.control_time >= reaction_time

	# Whatever else he does, he stays with the ball.
	_run_with_ball(sim, p, threat_distance > 5.0 and p.stamina > 0.25)
	if not may_decide and settling_pace < 1.0:
		# He has only just got the ball and does not know yet where to go with it.
		cmd.move *= settling_pace
		cmd.sprint = false

	var depth := (goal.x - p.position.x) * dir
	var shot_aim := Vector3.ZERO
	if may_decide and goal_distance < shooting_range and depth > 1.0 \
			and absf(p.position.z) < depth * 1.3 + 2.0:
		shot_aim = _shot_aim(sim, p, goal)
	var sees_goal := shot_aim != Vector3.ZERO
	if sees_goal and goal_distance < sure_shooting_range:
		_shoot(p, shot_aim, goal_distance)
		return

	var pressured := threat_distance < pressure_distance
	if may_decide and (pressured or (sim.tick_count + p.id * 7) % 30 == 0):
		var mate := _best_pass(sim, p, pressured)
		if mate != null:
			cmd.action = PlayerCommand.Action.PASS
			cmd.pass_target = mate.id
			cmd.power = 0.3
			return
	# From further out he shoots only in some of his spells on the ball, and
	# then when he is closed down or has looked for something better in vain.
	var spell_start := sim.tick_count - roundi(sim.control_time * MatchSim.TICK_RATE)
	var fancies_it := (spell_start * 7919 + p.id * 104729) % 100 < long_shot_rate * 100.0
	if sees_goal and fancies_it and (pressured or sim.control_time > 0.8):
		_shoot(p, shot_aim, goal_distance)
		return


## The way a player wants to take the ball: towards the goal, round the
## nearest opponent in his way and off the touchline.
func _carry_direction(sim: MatchSim, p: PlayerSim) -> Vector3:
	var goal := Vector3(sim.attack_dir[team] * sim.pitch.half_length, 0.0, 0.0)
	var to_goal := MatchSim.flat(goal - p.position)
	var goal_dir := to_goal / maxf(to_goal.length(), 0.01)
	var threat := _nearest_opponent(sim, p.position)
	var threat_distance := MatchSim.flat_distance(threat.position, p.position)
	var move := goal_dir
	if threat_distance < 4.5:
		var to_threat := MatchSim.flat(threat.position - p.position) / maxf(threat_distance, 0.01)
		if to_threat.dot(goal_dir) > 0.0:
			# Go round him on the side he is not on, and stick to that side
			# for a moment unless he is clearly on it now.
			var sideways := goal_dir.cross(Vector3.UP)
			var index := p.id - team * MatchSim.TEAM_SIZE
			var where := sideways.dot(to_threat)
			if _dodge_time[index] <= 0.0 or where * _dodge_side[index] > 0.3:
				_dodge_side[index] = -1.0 if where > 0.0 else 1.0
				_dodge_time[index] = DODGE_SECONDS
			move = (goal_dir + sideways * (_dodge_side[index] * 0.9)).normalized()
	if absf(p.position.z) > sim.pitch.half_width - 1.5 and move.z * p.position.z > 0.0:
		move = Vector3(move.x, 0.0, -move.z * 0.5).normalized()
	return move


## Moves the player who has the ball: the way he wants to take it while it is
## at his feet or just ahead of him on that way, and after it when it is not.
func _run_with_ball(sim: MatchSim, p: PlayerSim, sprint: bool) -> void:
	var carry := _carry_direction(sim, p)
	p.command.touch = carry
	p.command.move = carry
	p.command.sprint = sprint
	var to_ball := MatchSim.flat(sim.ball.position - p.foot_point())
	var gap := to_ball.length()
	if gap <= PlayerSim.FOOT_REACH:
		return
	# He runs on to a ball he has pushed ahead. He goes and gets one that has
	# got away from him, and one he wants to kick.
	var ahead := gap < BALL_AHEAD_DISTANCE and to_ball.dot(carry) > 0.8 * gap
	if ahead and p.pending_action == PlayerCommand.Action.NONE:
		return
	var target := sim.intercept_points[p.id]
	if MatchSim.flat_distance(target, p.position) < 0.3:
		target = sim.ball.position + sim.ball.velocity * 0.15
	var to_target := MatchSim.flat(target - p.position)
	if to_target.length() > 0.05:
		p.command.move = to_target.normalized()
		p.command.sprint = sprint or gap > 1.2


## Where to aim a shot: at the corner the goalkeeper has left open, or at the
## other one if a defender stands in the way. Zero if both are blocked.
func _shot_aim(sim: MatchSim, p: PlayerSim, goal: Vector3) -> Vector3:
	var keeper := sim.keeper_of(1 - team)
	var side := -1.0 if keeper.position.z > 0.0 else 1.0
	if absf(keeper.position.z) < 0.3:
		side = -1.0 if p.position.z > 0.0 else 1.0
	for corner: float in [side, -side]:
		var target := Vector3(goal.x, 0.0,
				corner * (sim.pitch.goal_half_width - shot_corner_margin))
		if _lane_clear(sim, sim.ball.position, target, SHOT_LANE_WIDTH, false):
			return MatchSim.flat(target - sim.ball.position).normalized()
	return Vector3.ZERO


func _shoot(p: PlayerSim, aim: Vector3, goal_distance: float) -> void:
	p.command.action = PlayerCommand.Action.SHOOT
	p.command.aim = aim
	p.command.power = clampf(0.3 + goal_distance / 28.0, 0.35, 0.8)


## The best team-mate to pass to, or null if nobody is worth it.
func _best_pass(sim: MatchSim, p: PlayerSim, under_pressure: bool) -> PlayerSim:
	var dir := sim.attack_dir[team]
	var best: PlayerSim = null
	var best_score := -1.0 if under_pressure else 5.0
	for i in range(team * MatchSim.TEAM_SIZE, (team + 1) * MatchSim.TEAM_SIZE):
		var mate := sim.players[i]
		if mate == p or mate.sent_off:
			continue
		var distance := MatchSim.flat_distance(p.position, mate.position)
		if distance < 3.0 or distance > 26.0:
			continue
		if not _lane_clear(sim, sim.ball.position, mate.position, pass_lane_width, true,
				pass_reading):
			continue
		var space := minf(MatchSim.flat_distance(
				_nearest_opponent(sim, mate.position).position, mate.position), 6.0)
		if space < 1.5:
			continue
		var progress := (mate.position.x - p.position.x) * dir
		var score := progress * 0.6 + space * 0.8 - distance * 0.08
		if mate.is_keeper():
			score -= 6.0
		if score > best_score:
			best_score = score
			best = mate
	return best


## True if the computer takes a restart for the person whose turn it is: he
## has let all the time he had go by. If he kicks in the very same tick, his
## own kick counts.
func _takes_over(sim: MatchSim, id: int) -> bool:
	return sim.phase == MatchSim.Phase.RESTART and sim.restart_ready and sim.restart_taker == id \
			and sim.restart_seconds_left() <= 0.0 \
			and sim.players[id].command.action == PlayerCommand.Action.NONE


func _take_restart(sim: MatchSim, p: PlayerSim) -> void:
	if not sim.restart_ready or sim.phase_time - sim.restart_ready_time < 0.7:
		return
	var cmd := p.command
	var pitch := sim.pitch
	var ball := MatchSim.flat(sim.ball.position)
	var goal := Vector3(sim.attack_dir[team] * pitch.half_length, 0.0, 0.0)
	if sim.restart_type == MatchSim.Restart.PENALTY:
		# One corner or the other, and not so hard that it flies wide.
		var corner := (-1.0 if sim.rng.randf() < 0.5 else 1.0) * sim.attack_dir[team]
		var target := goal + Vector3(0.0, 0.0, corner * (pitch.goal_half_width - 0.5))
		cmd.action = PlayerCommand.Action.SHOOT
		cmd.aim = (target - ball).normalized()
		cmd.power = sim.rng.randf_range(0.45, 0.8)
		return
	if sim.restart_type == MatchSim.Restart.FREE_KICK:
		var goal_distance := MatchSim.flat_distance(ball, goal)
		if goal_distance < shooting_range:
			# Shoot if the wall leaves a corner open, the far one first.
			var keeper := sim.keeper_of(1 - team)
			var far := -1.0 if keeper.position.z > 0.0 else 1.0
			for corner: float in [far, -far]:
				var target := goal + Vector3(0.0, 0.0, corner * (pitch.goal_half_width - 0.5))
				if _lane_clear(sim, ball, target, 0.7, false):
					cmd.action = PlayerCommand.Action.SHOOT
					cmd.aim = (target - ball).normalized()
					cmd.power = clampf(0.35 + goal_distance / 28.0, 0.45, 0.85)
					return
			if sim.rng.randf() < 0.4:
				# No way round the wall: try to lift it over.
				cmd.action = PlayerCommand.Action.SHOOT
				cmd.aim = (goal + Vector3(0.0, 0.0, far * (pitch.goal_half_width - 0.5))
						- ball).normalized()
				cmd.power = 0.9
				return
	var mate := _best_pass(sim, p, true)
	if sim.restart_type == MatchSim.Restart.CORNER and sim.rng.randf() < CROSS_SHARE:
		# Into the middle, to whoever is nearest to the goal.
		var before_goal := goal * 0.8
		for i in range(team * MatchSim.TEAM_SIZE + 1, (team + 1) * MatchSim.TEAM_SIZE):
			var other := sim.players[i]
			if other == p or other.sent_off or MatchSim.flat_distance(other.position, ball) \
					< MatchSim.CROSS_SHORTEST:
				continue
			if mate == null or MatchSim.flat_distance(other.position, before_goal) \
					< MatchSim.flat_distance(mate.position, before_goal):
				mate = other
	if mate == null:
		for i in range(team * MatchSim.TEAM_SIZE + 1, (team + 1) * MatchSim.TEAM_SIZE):
			var other := sim.players[i]
			if other == p or other.sent_off:
				continue
			if mate == null or MatchSim.flat_distance(other.position, p.position) \
					< MatchSim.flat_distance(mate.position, p.position):
				mate = other
	if mate == null:
		mate = sim.keeper_of(team)
	cmd.action = PlayerCommand.Action.PASS
	cmd.pass_target = mate.id
	cmd.power = 0.3


## Places for a two-man wall between a free kick and the own goal, by player
## id. Empty if the kick is too far out to be a shot.
func _wall(sim: MatchSim) -> Dictionary:
	var places := {}
	var spot := sim.restart_spot
	var goal := Vector3(sim.own_goal_x(team), 0.0, 0.0)
	if MatchSim.flat_distance(spot, goal) > wall_range \
			or MatchSim.flat_distance(spot, goal) < MatchSim.FREE_KICK_DISTANCE + 2.0:
		return places
	# Cover the near half of the goal; the goalkeeper takes the rest.
	var near := signf(spot.z) if absf(spot.z) > 1.0 else 0.0
	var cover := goal + Vector3(0.0, 0.0, near * sim.pitch.goal_half_width * 0.5)
	var along := (cover - spot).normalized()
	var across := Vector3(-along.z, 0.0, along.x)
	var centre := spot + along * (MatchSim.FREE_KICK_DISTANCE + 0.1)
	var taken := {}
	for offset: float in [-0.35, 0.35]:
		var place := centre + across * offset
		var best := -1
		var best_distance := INF
		for i in range(team * MatchSim.TEAM_SIZE + 1, (team + 1) * MatchSim.TEAM_SIZE):
			if sim.seat_of(i) >= 0 or taken.has(i) or sim.players[i].sent_off:
				continue
			var distance := MatchSim.flat_distance(sim.players[i].position, place)
			if distance < best_distance:
				best_distance = distance
				best = i
		if best >= 0:
			taken[best] = true
			places[best] = place
	return places


# --- goalkeeper -------------------------------------------------------------------

func _keeper(sim: MatchSim, p: PlayerSim) -> void:
	var cmd := p.command
	var dir := sim.attack_dir[team]
	var side := -dir
	var pitch := sim.pitch
	var goal_x := sim.own_goal_x(team)
	var in_play := sim.phase == MatchSim.Phase.IN_PLAY

	if sim.restart_type == MatchSim.Restart.PENALTY and sim.restart_team != team:
		if sim.phase == MatchSim.Phase.RESTART:
			# On his line until the ball is kicked.
			_move_to(p, Vector3(goal_x + dir * 0.3, 0.0, 0.0), false)
			cmd.aim = MatchSim.flat(sim.ball.position - p.position).normalized()
			return
		if in_play and sim.tick_count - sim.penalty_kick_tick == 1:
			_face_penalty(sim, p)
			return

	if sim.held_by == p.id:
		if in_play and sim.hold_time > 1.0:
			var mate := _best_pass(sim, p, true)
			if mate != null:
				cmd.action = PlayerCommand.Action.PASS
				cmd.pass_target = mate.id
			elif sim.hold_time > 3.5:
				cmd.action = PlayerCommand.Action.SHOOT
		return

	if in_play and sim.controller == p.id:
		# The ball is at his feet: play it at once.
		var mate := _best_pass(sim, p, true)
		if mate != null:
			cmd.action = PlayerCommand.Action.PASS
			cmd.pass_target = mate.id
			cmd.power = 0.4
		else:
			cmd.action = PlayerCommand.Action.SHOOT
			cmd.aim = Vector3(dir, 0.0, 0.0)
			cmd.power = 0.7
		return

	var reacted := (sim.tick_count - sim.last_touch_tick) * MatchSim.DT \
			>= _keeper_reaction(sim, p)
	if in_play and sim.controller < 0:
		var crossing := sim.goal_line_crossing(side)
		if reacted and crossing.x >= 0.0 and crossing.x < 1.0 \
				and absf(crossing.z) < pitch.goal_half_width + 0.5 \
				and crossing.y < pitch.goal_height + 0.3:
			# A shot on target: get in its way.
			var limit := pitch.goal_half_width - 0.2
			var target := Vector3(goal_x + dir * 0.5, 0.0, clampf(crossing.z, -limit, limit))
			var lateral := target.z - p.position.z
			if absf(lateral) > 0.9 and crossing.x < 0.6 and _dive_wait <= 0.0:
				var speed := minf(absf(lateral) / maxf(crossing.x, 0.2), 4.5)
				p.start_dive(Vector3(0.0, 0.0, signf(lateral) * speed))
				_dive_wait = 1.5
			else:
				_move_to(p, target, true, false)
			return
		if pitch.in_penalty_area(sim.intercept_points[p.id], side):
			# A loose ball in his area that he reaches first.
			var theirs := INF
			for i in range((1 - team) * MatchSim.TEAM_SIZE, (2 - team) * MatchSim.TEAM_SIZE):
				theirs = minf(theirs, sim.intercept_times[i])
			if sim.intercept_times[p.id] < theirs - 0.1:
				_move_to(p, sim.intercept_points[p.id], true, false)
				return

	# Stand between the ball and the middle of the goal.
	var goal_centre := Vector3(goal_x, 0.0, 0.0)
	var ball := MatchSim.flat(sim.ball.position)
	var to_ball := ball - goal_centre
	var distance := maxf(to_ball.length(), 0.01)
	var target := goal_centre + to_ball / distance * clampf(distance * 0.12, 0.6, 2.5)
	var limit := pitch.goal_half_width - 0.2
	target.z = clampf(target.z, -limit, limit)
	if (target.x - goal_x) * dir < 0.4:
		target.x = goal_x + dir * 0.4
	_move_to(p, target, false)
	cmd.aim = (ball - p.position).normalized()


## Seconds this goalkeeper needs to react to the ball that was just played. A
## good goalkeeper is quicker, and nobody is equally quick every time.
func _keeper_reaction(sim: MatchSim, p: PlayerSim) -> float:
	var luck := float((sim.last_touch_tick * 7919 + p.id * 104729) % 1000) / 1000.0
	return keeper_reaction_time * p.attributes.save_reaction() * lerpf(0.85, 1.15, luck)


## A penalty is too fast to react to. He picks a side as it is struck, or
## stays where he is; a good goalkeeper reads the taker more often.
func _face_penalty(sim: MatchSim, p: PlayerSim) -> void:
	var crossing := sim.goal_line_crossing(-sim.attack_dir[team])
	var choice := 0.0
	if crossing.x >= 0.0 and absf(crossing.z) > 0.6:
		choice = signf(crossing.z)
	if sim.rng.randf() > 0.05 + 0.15 * p.attributes.handling:
		# He did not read it: a guess.
		var roll := sim.rng.randf()
		choice = (-1.0 if roll < 0.4 else (1.0 if roll < 0.8 else 0.0)) * sim.attack_dir[team]
	_dive_wait = 1.5
	if choice != 0.0:
		p.start_dive(Vector3(0.0, 0.0, choice * PENALTY_DIVE_SPEED))


# --- helpers ------------------------------------------------------------------------

func _move_to(p: PlayerSim, target: Vector3, sprint: bool, slow_down := true) -> void:
	var to_target := MatchSim.flat(target - p.position)
	var distance := to_target.length()
	if distance < 0.25:
		return
	var strength := clampf(distance / 1.5, 0.25, 1.0) if slow_down else 1.0
	p.command.move = to_target / distance * strength
	p.command.sprint = sprint and distance > 3.0


## Where the player should be when he is not involved with the ball.
func _anchor(sim: MatchSim, p: PlayerSim, attacking: bool) -> Vector3:
	var places: Array = (Formation.ATTACK if attacking else Formation.DEFEND)[sim.formations[team]]
	var base: Vector2 = places[p.slot]
	var dir := sim.attack_dir[team]
	var follows := FOLLOWS
	if p.role == PlayerSim.Role.MIDFIELDER \
			or (attacking and p.role == PlayerSim.Role.DEFENDER_MIDDLE):
		follows = MIDDLE_FOLLOWS
	var forward := base.x + sim.ball.position.x * dir * follows.x
	var right := base.y + sim.ball.position.z * dir * follows.y
	if attacking and Formation.is_forward(p.role) and sim.controller >= 0 \
			and sim.controller != p.id:
		# Offer a pass ahead of the player on the ball, and away from him.
		var carrier := sim.players[sim.controller]
		var carrier_right := carrier.position.z * dir
		forward = maxf(forward, carrier.position.x * dir + 3.0)
		if absf(right - carrier_right) < 4.0:
			right = carrier_right + (5.0 if base.y >= carrier_right else -5.0)
	forward = clampf(forward, -sim.pitch.half_length + 2.0, sim.pitch.half_length - 3.0)
	right = clampf(right, -sim.pitch.half_width + 1.0, sim.pitch.half_width - 1.0)
	return sim.to_pitch(team, forward, right)


## Nearest outfield opponent to a point.
func _nearest_opponent(sim: MatchSim, point: Vector3) -> PlayerSim:
	var first := (1 - team) * MatchSim.TEAM_SIZE
	var best: PlayerSim = null
	for i in range(first + 1, first + MatchSim.TEAM_SIZE):
		var other := sim.players[i]
		if other.sent_off:
			continue
		if best == null or MatchSim.flat_distance(other.position, point) \
				< MatchSim.flat_distance(best.position, point):
			best = other
	return best if best != null else sim.keeper_of(1 - team)


## True if no opponent stands within `width` metres of the line a-b. With
## `widening` the lane grows wider by that much for every metre from a.
func _lane_clear(sim: MatchSim, a: Vector3, b: Vector3, width: float,
		include_keeper: bool, widening := 0.0) -> bool:
	var first := (1 - team) * MatchSim.TEAM_SIZE
	for i in range(first if include_keeper else first + 1, first + MatchSim.TEAM_SIZE):
		if sim.players[i].sent_off:
			continue
		var limit := width
		if widening > 0.0:
			var along := MatchSim.flat(b - a).normalized()
			limit += widening * clampf(MatchSim.flat(sim.players[i].position - a).dot(along),
					0.0, MatchSim.flat_distance(a, b))
		if Kicks.distance_to_segment(sim.players[i].position, a, b) < limit:
			return false
	return true
