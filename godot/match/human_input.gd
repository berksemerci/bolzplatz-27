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
##
## For a match of two machines the same is done in two steps: `read` packs
## what he holds down into one number, a pad state, and `apply_state` steers
## with such a number, which gives the same command on every machine.

## Holding a button for this long gives full power.
const FULL_CHARGE_SECONDS := 0.7
const MIN_CHARGE_SECONDS := 0.1
## The buttons of a pad state, from its bit 16 on.
const SPRINT := 1
const PASS := 2
const SHOOT := 4
const SWITCH := 8
## What a stick pushed all the way is in a pad state.
const STICK_STEPS := 127
## The pad state of somebody who touches nothing.
const NEUTRAL := 128 | 128 << 8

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
	var stick := Input.get_vector(prefix + "_left", prefix + "_right",
			prefix + "_up", prefix + "_down")
	_steer(sim, stick, Input.is_action_pressed(prefix + "_sprint"),
			Input.is_action_pressed(prefix + "_pass"), Input.is_action_pressed(prefix + "_shoot"),
			Input.is_action_pressed(prefix + "_switch"))


## What he holds down right now as a pad state: the stick in steps from -127
## to 127, moved up by 128, in the lowest byte (left to right) and the next
## one (up to down), and above them a bit for each button that is down.
func read() -> int:
	var stick := Input.get_vector(prefix + "_left", prefix + "_right",
			prefix + "_up", prefix + "_down")
	var state := (roundi(stick.x * STICK_STEPS) + 128) | (roundi(stick.y * STICK_STEPS) + 128) << 8
	var buttons := {"_sprint": SPRINT, "_pass": PASS, "_shoot": SHOOT, "_switch": SWITCH}
	for action: String in buttons:
		if Input.is_action_pressed(prefix + action):
			state |= buttons[action] << 16
	return state


## Steers with a pad state as `read` gives it, here or on another machine.
## Any number will do: what is out of range counts as the nearest that is not.
func apply_state(sim: MatchSim, state: int) -> void:
	var stick := Vector2(_axis(state), _axis(state >> 8)).limit_length(1.0)
	var buttons := state >> 16
	_steer(sim, stick, (buttons & SPRINT) != 0, (buttons & PASS) != 0,
			(buttons & SHOOT) != 0, (buttons & SWITCH) != 0)


static func _axis(byte: int) -> float:
	return clampi((byte & 0xFF) - 128, -STICK_STEPS, STICK_STEPS) / float(STICK_STEPS)


func _steer(sim: MatchSim, stick: Vector2, sprint: bool, pass_down: bool, shoot_down: bool,
		switch_down: bool) -> void:
	var id := sim.person_player(team, seat)
	if id < 0:
		return
	var p := sim.players[id]
	var cmd := p.command
	cmd.clear()
	# The camera looks from the near touchline: screen up is negative z.
	cmd.move = Vector3(stick.x, 0.0, stick.y)
	cmd.sprint = sprint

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
