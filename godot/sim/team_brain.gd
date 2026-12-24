# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamBrain
extends RefCounted
## First, simple team AI. It fills in the commands of every player of one
## team that is not controlled by a human.
##
## Roles each tick: the player on the ball dribbles, passes or shoots; without
## the ball, the player who can reach it first goes for it; everybody else
## holds a position that moves with the ball. The goalkeeper stands between
## ball and goal, comes for loose balls and dives for shots.

## Positions by role as (towards the opponent's goal, to the right) when the
## ball is on the centre spot.
const DEFEND: Array[Vector2] = [
	Vector2(-19.0, 0.0), Vector2(-11.0, -4.0), Vector2(-11.0, 4.0),
	Vector2(-3.0, -5.0), Vector2(-3.0, 5.0)]
const ATTACK: Array[Vector2] = [
	Vector2(-19.0, 0.0), Vector2(-5.0, -4.5), Vector2(-5.0, 4.5),
	Vector2(8.0, -5.5), Vector2(9.0, 4.5)]

var team := 0
## Seconds a player needs on the ball before he can pass or shoot.
var reaction_time := 0.3
## Shots are tried from inside this distance.
var shooting_range := 15.0
## Seconds the goalkeeper needs to react to a shot.
var keeper_reaction_time := 0.3

var _dive_wait := 0.0


func _init(team_index: int) -> void:
	team = team_index


func think(sim: MatchSim) -> void:
	_dive_wait = maxf(0.0, _dive_wait - MatchSim.DT)
	var first := team * MatchSim.TEAM_SIZE
	var in_play := sim.phase == MatchSim.Phase.IN_PLAY
	var we_control := sim.controller >= 0 and sim.players[sim.controller].team == team
	var human := sim.human_player[team]
	var chaser := -1
	var cover := -1
	var our_pass := sim.pass_receiver >= 0 and sim.players[sim.pass_receiver].team == team
	if in_play and not we_control and not our_pass and sim.held_by < 0:
		chaser = _pick_chaser(sim, human)
		if chaser < 0:
			cover = _pick_cover(sim, human)

	for i in range(first, first + MatchSim.TEAM_SIZE):
		if i == human:
			continue
		var p := sim.players[i]
		p.command.clear()
		if p.auto_move or p.is_busy():
			continue
		if p.frozen:
			_take_restart(sim, p)
		elif p.is_keeper():
			_keeper(sim, p)
		elif sim.phase == MatchSim.Phase.RESTART:
			if sim.restart_type == MatchSim.Restart.KICK_OFF:
				_move_to(p, p.auto_target, false)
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
		else:
			_move_to(p, _anchor(sim, p, we_control), false)


# --- outfield players -------------------------------------------------------

func _pick_chaser(sim: MatchSim, human: int) -> int:
	var best := -1
	for i in range(team * MatchSim.TEAM_SIZE + 1, (team + 1) * MatchSim.TEAM_SIZE):
		if i == human:
			continue
		if best < 0 or sim.intercept_times[i] < sim.intercept_times[best]:
			best = i
	# A human who is about as close goes for the ball himself.
	if human >= 0 and best >= 0 \
			and sim.intercept_times[human] <= sim.intercept_times[best] + 0.5:
		return -1
	return best


func _pick_cover(sim: MatchSim, human: int) -> int:
	var point := _cover_point(sim)
	var best := -1
	var best_distance := INF
	for i in range(team * MatchSim.TEAM_SIZE + 1, (team + 1) * MatchSim.TEAM_SIZE):
		if i == human:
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
	return ball + to_goal.normalized() * minf(5.0, to_goal.length() * 0.5)


func _chase(sim: MatchSim, p: PlayerSim) -> void:
	var target := sim.intercept_points[p.id]
	if sim.controller >= 0:
		# An opponent has it: close him down from the side of the own goal.
		var carrier := sim.players[sim.controller]
		var ball := MatchSim.flat(sim.ball.position)
		var goal := Vector3(sim.own_goal_x(team), 0.0, 0.0)
		target = ball + carrier.velocity * 0.3 + (goal - ball).normalized() * 0.4
	_move_to(p, target, true, false)


func _cover(sim: MatchSim, p: PlayerSim) -> void:
	_move_to(p, _cover_point(sim), true)


func _carrier(sim: MatchSim, p: PlayerSim) -> void:
	var cmd := p.command
	var dir := sim.attack_dir[team]
	var pitch := sim.pitch
	var goal := Vector3(dir * pitch.half_length, 0.0, 0.0)
	var to_goal := MatchSim.flat(goal - p.position)
	var goal_distance := maxf(to_goal.length(), 0.01)
	var goal_dir := to_goal / goal_distance
	var threat := _nearest_opponent(sim, p.position)
	var threat_distance := MatchSim.flat_distance(threat.position, p.position)
	var may_decide := sim.control_time >= reaction_time

	var depth := (goal.x - p.position.x) * dir
	if may_decide and goal_distance < shooting_range and depth > 1.0 \
			and absf(p.position.z) < depth * 1.3 + 2.0 \
			and _lane_clear(sim, sim.ball.position, goal, 0.9, false):
		var keeper := sim.keeper_of(1 - team)
		var side := -1.0 if keeper.position.z > 0.0 else 1.0
		if absf(keeper.position.z) < 0.3:
			side = -1.0 if p.position.z > 0.0 else 1.0
		var target := Vector3(goal.x, 0.0, side * (pitch.goal_half_width - 0.6))
		cmd.action = PlayerCommand.Action.SHOOT
		cmd.aim = MatchSim.flat(target - sim.ball.position).normalized()
		cmd.power = clampf(0.3 + goal_distance / 28.0, 0.35, 0.8)
		return

	var pressured := threat_distance < 3.0
	if may_decide and (pressured or (sim.tick_count + p.id * 7) % 30 == 0):
		var mate := _best_pass(sim, p, pressured)
		if mate != null:
			cmd.action = PlayerCommand.Action.PASS
			cmd.pass_target = mate.id
			cmd.power = 0.3
			return

	var move := goal_dir
	if threat_distance < 4.5:
		var to_threat := MatchSim.flat(threat.position - p.position) / maxf(threat_distance, 0.01)
		if to_threat.dot(goal_dir) > 0.0:
			# Go round him on the side he is not on.
			var sideways := goal_dir.cross(Vector3.UP)
			if sideways.dot(to_threat) > 0.0:
				sideways = -sideways
			move = (goal_dir + sideways * 0.9).normalized()
	if absf(p.position.z) > pitch.half_width - 1.5 and move.z * p.position.z > 0.0:
		move = Vector3(move.x, 0.0, -move.z * 0.5).normalized()
	cmd.move = move
	cmd.sprint = threat_distance > 5.0 and p.stamina > 0.25


## The best team-mate to pass to, or null if nobody is worth it.
func _best_pass(sim: MatchSim, p: PlayerSim, under_pressure: bool) -> PlayerSim:
	var dir := sim.attack_dir[team]
	var best: PlayerSim = null
	var best_score := -1.0 if under_pressure else 5.0
	for i in range(team * MatchSim.TEAM_SIZE, (team + 1) * MatchSim.TEAM_SIZE):
		var mate := sim.players[i]
		if mate == p:
			continue
		var distance := MatchSim.flat_distance(p.position, mate.position)
		if distance < 3.0 or distance > 26.0:
			continue
		if not _lane_clear(sim, sim.ball.position, mate.position, 1.2, true):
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


func _take_restart(sim: MatchSim, p: PlayerSim) -> void:
	if not sim.restart_ready or sim.phase_time - sim.restart_ready_time < 0.7:
		return
	var mate := _best_pass(sim, p, true)
	if mate == null:
		for i in range(team * MatchSim.TEAM_SIZE + 1, (team + 1) * MatchSim.TEAM_SIZE):
			var other := sim.players[i]
			if other != p and (mate == null or MatchSim.flat_distance(other.position, p.position)
					< MatchSim.flat_distance(mate.position, p.position)):
				mate = other
	p.command.action = PlayerCommand.Action.PASS
	p.command.pass_target = mate.id
	p.command.power = 0.3


# --- goalkeeper -------------------------------------------------------------------

func _keeper(sim: MatchSim, p: PlayerSim) -> void:
	var cmd := p.command
	var dir := sim.attack_dir[team]
	var side := -dir
	var pitch := sim.pitch
	var goal_x := sim.own_goal_x(team)
	var in_play := sim.phase == MatchSim.Phase.IN_PLAY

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

	var reacted := (sim.tick_count - sim.last_touch_tick) * MatchSim.DT >= keeper_reaction_time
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
	var base := ATTACK[p.role] if attacking else DEFEND[p.role]
	var dir := sim.attack_dir[team]
	var forward := base.x + sim.ball.position.x * dir * 0.45
	var right := base.y + sim.ball.position.z * dir * 0.3
	var is_forward := p.role == PlayerSim.Role.FORWARD_LEFT \
			or p.role == PlayerSim.Role.FORWARD_RIGHT
	if attacking and is_forward and sim.controller >= 0 and sim.controller != p.id:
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
	var best := sim.players[first + 1]
	for i in range(first + 2, first + MatchSim.TEAM_SIZE):
		if MatchSim.flat_distance(sim.players[i].position, point) \
				< MatchSim.flat_distance(best.position, point):
			best = sim.players[i]
	return best


## True if no opponent stands within `width` metres of the line a-b.
func _lane_clear(sim: MatchSim, a: Vector3, b: Vector3, width: float,
		include_keeper: bool) -> bool:
	var first := (1 - team) * MatchSim.TEAM_SIZE
	for i in range(first if include_keeper else first + 1, first + MatchSim.TEAM_SIZE):
		if Kicks.distance_to_segment(sim.players[i].position, a, b) < width:
			return false
	return true
