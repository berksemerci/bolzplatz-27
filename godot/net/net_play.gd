# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetPlay
extends RefCounted
## A match of two machines as one of them plays it: the simulation of this
## machine, and the session that says when a tick is played and with which
## commands. The match scene, the tests and the tool that tries two programs
## against each other all play through this class, so they play alike.
##
## Call `update` once per frame, then `step` for as long as `can_step` says.

## Every so many ticks the two machines compare their matches.
const CHECK_EVERY := 30

## The match the scene of a network match is to play. Set by the screen that
## starts it.
static var current: NetPlay

var session: NetSession
var offer: NetOffer
## The number of this machine in the offer: 0 for the host, 1 for the other.
var machine := 0
var setup: MatchSetup
var sim: MatchSim
## Everybody who plays, in the order of the offer. A person at the other
## machine has no controls here.
var people: Array[HumanInput] = []
## The pad states the tick played last was played with.
var last_states := PackedInt32Array()

var _here: Array[HumanInput] = []


## `slots` are the controls ("p1" to "p4") of the people at this machine, in
## their order.
func _init(net_session: NetSession, slots := PackedStringArray(["p1"])) -> void:
	session = net_session
	offer = session.offer
	machine = 0 if session.hosting else 1
	setup = offer.make_setup(machine, slots)
	sim = setup.create_sim()
	var seats: Array[int] = [0, 0]
	var here := 0
	for person in offer.machines.size():
		var team := offer.sides[person]
		var prefix := ""
		if offer.machines[person] == machine:
			if here < slots.size():
				prefix = slots[here]
			here += 1
		var input := HumanInput.new(prefix, team, seats[team])
		seats[team] += 1
		people.append(input)
		if offer.machines[person] == machine:
			_here.append(input)


## The person who sits on `seat` of `team`, or null.
func person_on(team: int, seat: int) -> HumanInput:
	for input in people:
		if input.team == team and input.seat == seat:
			return input
	return null


## True for a person who sits at this machine.
func is_here(input: HumanInput) -> bool:
	return _here.has(input)


## Receives and sends. `states` are the pad states of the people at this
## machine; without them their keys and gamepads are read.
func update(states := PackedInt32Array()) -> void:
	if states.is_empty():
		for input in _here:
			states.append(input.read() if input.prefix != "" else HumanInput.NEUTRAL)
	session.update(states)


func can_step() -> bool:
	return session.can_step()


## Plays one tick with the commands both machines have for it.
func step() -> void:
	last_states = session.step()
	for person in people.size():
		people[person].apply_state(sim, last_states[person])
	sim.tick()
	if sim.phase == MatchSim.Phase.FULL_TIME:
		session.report(sim.tick_count, NetChecksum.of(sim))
		session.finish()
	elif sim.tick_count % CHECK_EVERY == 0:
		session.report(sim.tick_count, NetChecksum.of(sim))
