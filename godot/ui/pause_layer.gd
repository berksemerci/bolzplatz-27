# SPDX-License-Identifier: GPL-2.0-or-later
class_name PauseLayer
extends CanvasLayer
## Stops a match and shows the pause menu over it. Escape, or Start on a
## gamepad, pauses; the match stands still until the menu is left and then
## goes on exactly where it was.
##
## The match scene adds one of these and tells it only when to pause without
## being asked. The layer keeps running while the rest of the scene is paused.

const TO_RESULT := "On to the result"
const LEAVE_OVER := "Leave the match"

## The match that is being played.
var setup: MatchSetup
## Called to start the match again from the kick-off.
var restart := Callable()
## Called to go on to the result of a match that is over. Not valid if nobody
## waits for the result.
var go_on := Callable()

var _menu: PauseMenu
## True from the moment the menu is left until the buttons that left it are
## up again, so that they do not count as a pass or a tackle.
var _resuming := false
var _resume_seconds := 0.0


func _init(match_setup: MatchSetup = null, restart_match := Callable(),
		go_on_to_result := Callable()) -> void:
	setup = match_setup
	restart = restart_match
	go_on = go_on_to_result
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	if _menu != null or _resuming:
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(Ui.PAUSE_ACTION) or _resuming:
		return
	get_viewport().set_input_as_handled()
	if _menu == null:
		pause()
	else:
		resume()


func _process(delta: float) -> void:
	if not _resuming:
		return
	_resume_seconds += delta
	var held := Input.is_action_pressed(&"ui_accept") or Input.is_action_pressed(&"ui_cancel") \
			or Input.is_action_pressed(Ui.PAUSE_ACTION)
	if not held or _resume_seconds > 0.6:
		_resuming = false
		get_tree().paused = false


func is_paused() -> bool:
	return _menu != null


## True if the match may be started again: nobody waits for its result, or
## it is one that was started just for fun.
func can_restart() -> bool:
	if not restart.is_valid():
		return false
	var game := Ui.game()
	return Ui.is_casual(setup) or game == null or not game.returns_after_match()


## The slots of the controls ("p1" to "p4") of the people who play the match
## right now, the home team's first. The match the layer hangs in knows who
## has joined or left; without one, the setup says who held a team at the
## kick-off.
func players() -> Array[String]:
	var slots: Array[String] = []
	var around := get_parent()
	if around != null and around.has_method(&"people_here"):
		slots = around.call(&"people_here")
	elif setup != null:
		slots.assign(setup.people(0) + setup.people(1))
	return slots


## True once the final whistle of the match has gone.
func is_over() -> bool:
	var sim := _sim()
	return sim != null and sim.phase == MatchSim.Phase.FULL_TIME


## Stops the match and shows the menu. `reason` is the sentence that says why,
## if nobody has asked for it.
func pause(reason := "") -> void:
	if _menu != null:
		return
	_resuming = false
	get_tree().paused = true
	Ui.play(&"pause")
	_menu = make_menu(reason)
	_menu.closed.connect(resume)
	_menu.restart_chosen.connect(_on_restart_chosen)
	_menu.leave_chosen.connect(_on_leave_chosen)
	add_child(_menu)


## The menu for the match as it stands. One that is over cannot be given up
## any more: the menu leads on to its result instead.
func make_menu(reason := "") -> PauseMenu:
	var menu := PauseMenu.new()
	menu.reason = reason
	menu.restart_allowed = can_restart()
	menu.players = players()
	menu.joining = not Ui.counts(setup)
	if is_over():
		menu.way_out = TO_RESULT if go_on.is_valid() else LEAVE_OVER
	elif Ui.counts(setup):
		var defeat := Ui.forfeit(setup, -1, _sim())
		menu.forfeits = defeat != null
		if defeat != null:
			menu.forfeit_score = Ui.defeat_text(defeat)
	return menu


## Takes the menu away. The match goes on as soon as the button that did it
## has been let go.
func resume() -> void:
	if _menu == null:
		return
	_menu.queue_free()
	_menu = null
	_resuming = true
	_resume_seconds = 0.0


func _on_restart_chosen() -> void:
	restart.call()
	resume()


## Gives the match up, without a result: back to the first screen, or for a
## match that counts, back to whoever waits for it. A match that is over keeps
## its result.
func _on_leave_chosen() -> void:
	if is_over() and go_on.is_valid():
		go_on.call()
		return
	var game := Ui.game()
	if game != null:
		game.abandon()
	Ui.leave_match(setup, _sim())


## The match the layer hangs in, or null.
func _sim() -> MatchSim:
	return get_parent().get(&"sim") as MatchSim if get_parent() != null else null
