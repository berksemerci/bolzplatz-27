# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetMatchScene
extends "res://match/match_scene.gd"
## A match of two machines as one of them shows it. The simulation belongs
## to a NetPlay, which plays a tick only when the commands of both machines
## for it are there; this scene asks it in every tick of the game, shows what
## was played, and stands still while there is nothing to play.
##
## It plays the NetPlay in `NetPlay.current`, which the screen that started
## the match has left there. Nothing in a match of two machines can be done
## by one of them alone: nobody joins or leaves a team on the way, the match
## is not started again, and a pause holds both.

const SCENE := "res://net/net_match.tscn"
## What a person at the other machine is called.
const OTHER_SIDE := "The other side"
## Frames the other machine gets to reach the end of the match as well,
## before this one may leave it.
const END_FRAMES := 120

var play: NetPlay

var _layer: NetMatchLayer
## The colours no person at this machine is shown in, for those at the
## other one.
var _spare_colours: Array[Color] = []
var _others := 0
var _frames_after_end := 0
var _left := false
## True if the person at this machine has chosen to go on to the result and
## only the other machine is still waited for.
var _wants_on := false


func _ready() -> void:
	play = NetPlay.current
	if play == null:
		# Started without a match to play: back to the first screen.
		set_process(false)
		set_physics_process(false)
		get_tree().change_scene_to_file.call_deferred(Ui.START)
		return
	setup = play.setup
	_hud.joining = false
	super()


func _exit_tree() -> void:
	if play == null:
		return
	play.session.leave()
	if NetPlay.current == play:
		NetPlay.current = null


func _unhandled_input(event: InputEvent) -> void:
	if play == null:
		return
	if event.is_action_pressed("match_help"):
		_hud.toggle_help()
	elif event.is_action_pressed("ui_accept") and sim.phase == MatchSim.Phase.FULL_TIME \
			and not _end_guard.refuses() and can_hand_over():
		hand_over()


func _physics_process(_delta: float) -> void:
	play.session.set_paused(_layer.holds_match())
	play.update()
	# Without a tick the figures stay where they are; with two in one frame
	# they go the way of both.
	_remember()
	while play.can_step():
		play.step()
		_after_tick()
	if play.session.finished:
		_frames_after_end += 1
	if _wants_on and can_hand_over():
		hand_over()


## True once the match is over and the other machine has had the time to
## see its end as well.
func can_hand_over() -> bool:
	var session := play.session
	return not _left and sim.phase == MatchSim.Phase.FULL_TIME and not _layer.has_notice() \
			and (session.other_finished or session.state == NetSession.State.OVER
			or _frames_after_end > END_FRAMES)


func can_go_on() -> bool:
	return super() and can_hand_over()


## Leaves the match that is over for the screen with its result.
func hand_over() -> void:
	_left = true
	play.session.leave()
	# The match cannot be played again from the result: that takes both
	# machines.
	Ui.last_setup = null
	if _game != null:
		_game.finish(MatchResult.from_sim(sim, setup))
	Ui.go(Ui.RESULT)


func _start_match() -> void:
	sim = play.sim
	_remember()
	_camera.snap_to(sim.ball.position, sim.pitch)
	_hud.show_message(setup.title, "%s against %s" % [_names[0], _names[1]], 2.5)


func _add_pause() -> void:
	_layer = NetMatchLayer.new(play.session, _go_on)
	add_child(_layer)


## Goes on to the result as soon as the other machine has seen the end too.
func _go_on() -> void:
	_wants_on = true


## The result is handed over as in a match somebody is waiting for.
func _hands_over() -> bool:
	return true


## Only the people who sit at this machine: the others have their own controls
## at theirs.
func people_here() -> Array[String]:
	var slots: Array[String] = []
	for input in play.people:
		if play.is_here(input) and input.prefix != "":
			slots.append(input.prefix)
	return slots


func _person_name(person: int) -> String:
	return super(person) if play.is_here(_inputs[person]) else OTHER_SIDE


## A person at this machine is taken in as in any match; one at the other
## machine gets a colour nobody here has, and is called the other side.
func _add_person(prefix: String, team: int, seat: int) -> void:
	super(prefix, team, seat)
	var person := _inputs.size() - 1
	var input := play.person_on(team, seat)
	if input == null:
		# Nobody plays this team, and nobody will.
		return
	# What this person holds down comes from the session.
	_inputs[person] = input
	if play.is_here(input):
		return
	if _spare_colours.is_empty():
		for slot in ControlScheme.SLOTS.size():
			if not play.setup.people(0).has(ControlScheme.SLOTS[slot]) \
					and not play.setup.people(1).has(ControlScheme.SLOTS[slot]):
				_spare_colours.append(_slot_colours[slot])
		if _spare_colours.is_empty():
			_spare_colours = _slot_colours
	var colour := _spare_colours[_others % _spare_colours.size()]
	_others += 1
	_colours[person] = colour
	_tags[person].text = "net"
	_tags[person].modulate = colour
	_hud.set_person(person, colour, OTHER_SIDE)
