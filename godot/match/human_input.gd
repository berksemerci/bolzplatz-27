# SPDX-License-Identifier: GPL-2.0-or-later
class_name HumanInput
extends RefCounted
## Turns one local player's keys and gamepad into the command of the player
## he controls. Call `apply` once per simulation tick, before `MatchSim.tick`.
##
## Pass and shoot are charged: the kick happens when the button is released,
## and the time it was held sets the power. Without the ball, the pass button
## switches to the team-mate nearest to the ball and the shoot button is a
## slide tackle in the direction he runs.

## Holding a button for this long gives full power.
const FULL_CHARGE_SECONDS := 0.7
const MIN_CHARGE_SECONDS := 0.1

var prefix := "p1"
var team := 0
## His seat in that team: 0 for its first person, see MatchSim.set_person.
var seat := 0
## Power of the kick being charged, from 0 to 1, or -1 when none is.
var charge := -1.0

var _charging := PlayerCommand.Action.NONE
var _held_ticks := 0
var _pass_was_down := false
var _shoot_was_down := false
var _switch_was_down := false


func _init(action_prefix: String, team_index: int, seat_index := 0) -> void:
	prefix = action_prefix
	team = team_index
	seat = seat_index


func apply(sim: MatchSim) -> void:
	var id := sim.person_player(team, seat)
	if id < 0:
		return
	var p := sim.players[id]
	var cmd := p.command
	cmd.clear()
	# The camera looks from the near touchline: screen up is negative z.
	var stick := Input.get_vector(prefix + "_left", prefix + "_right",
			prefix + "_up", prefix + "_down")
	cmd.move = Vector3(stick.x, 0.0, stick.y)
	cmd.sprint = Input.is_action_pressed(prefix + "_sprint")

	var pass_down := Input.is_action_pressed(prefix + "_pass")
	var shoot_down := Input.is_action_pressed(prefix + "_shoot")
	var switch_down := Input.is_action_pressed(prefix + "_switch")

	if switch_down and not _switch_was_down:
		sim.switch_player(team, seat)
	if pass_down and not _pass_was_down:
		if _may_kick(sim, p):
			_start_charge(PlayerCommand.Action.PASS)
		else:
			sim.switch_player(team, seat)
	if shoot_down and not _shoot_was_down:
		if _may_kick(sim, p) and not _opponent_has_ball(sim):
			_start_charge(PlayerCommand.Action.SHOOT)
		elif sim.phase == MatchSim.Phase.IN_PLAY and _charging == PlayerCommand.Action.NONE:
			cmd.action = PlayerCommand.Action.TACKLE
			cmd.aim = cmd.move

	if _charging != PlayerCommand.Action.NONE:
		_held_ticks += 1
		var held := _held_ticks * MatchSim.DT
		charge = clampf((held - MIN_CHARGE_SECONDS)
				/ (FULL_CHARGE_SECONDS - MIN_CHARGE_SECONDS), 0.0, 1.0)
		var released := not pass_down if _charging == PlayerCommand.Action.PASS else not shoot_down
		if released or charge >= 1.0:
			cmd.action = _charging
			cmd.power = charge
			cmd.aim = cmd.move
			_charging = PlayerCommand.Action.NONE
			charge = -1.0

	_pass_was_down = pass_down
	_shoot_was_down = shoot_down
	_switch_was_down = switch_down


func _start_charge(action: PlayerCommand.Action) -> void:
	if _charging == PlayerCommand.Action.NONE:
		_charging = action
		_held_ticks = 0
		charge = 0.0


func _opponent_has_ball(sim: MatchSim) -> bool:
	if sim.held_by >= 0:
		return sim.players[sim.held_by].team != team
	return sim.controller >= 0 and sim.players[sim.controller].team != team


## True if a pass or shot makes sense: his team has the ball, the ball is at
## his feet or on its way to him, or he is about to take a restart.
func _may_kick(sim: MatchSim, p: PlayerSim) -> bool:
	if sim.phase == MatchSim.Phase.RESTART:
		return sim.restart_taker == p.id
	if sim.controller >= 0 and sim.players[sim.controller].team == team:
		return true
	if sim.pass_receiver == p.id:
		return true
	return MatchSim.flat_distance(p.position, sim.ball.position) < 2.0
