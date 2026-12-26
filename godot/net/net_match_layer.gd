# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetMatchLayer
extends CanvasLayer
## What lies over a match of two machines when it does not simply run: the
## pause menu of the person at this machine, a line that says that the other
## side holds the match or cannot be heard, and the news that the match has
## come to an end before its time.
##
## Unlike the pause of a match at one machine, nothing here stops the scene:
## the session has to go on talking to the other machine all the while. The
## match stands still because the session plays no tick while either side
## holds it.

## Frames without a tick after which the line about waiting is shown.
const PATIENCE := 45
const OTHER_PAUSED := "The other side has paused the match."
const WAITING := "Waiting for the other side …"
const ENDED := "The match has ended"

var session: NetSession
## The line near the top of the screen; empty and hidden most of the time.
var banner: Label

var _banner_box: PanelContainer
var _menu: PauseMenu
var _notice: NetNoticeScreen
## True from the moment the menu is left until the buttons that left it are
## up again, so that they do not count as a pass or a tackle.
var _resuming := false
var _resume_seconds := 0.0


func _init(net_session: NetSession = null) -> void:
	session = net_session
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_banner_box = PanelContainer.new()
	_banner_box.theme_type_variation = UiTheme.CARD
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner_box)
	_banner_box.anchor_left = 0.5
	_banner_box.anchor_right = 0.5
	_banner_box.offset_top = 112.0
	_banner_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner = Ui.label("", UiTheme.STRONG)
	_banner_box.add_child(banner)
	_banner_box.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(Ui.PAUSE_ACTION) or _resuming or _notice != null:
		return
	get_viewport().set_input_as_handled()
	if _menu == null:
		pause()
	else:
		resume()


func _process(delta: float) -> void:
	if _resuming:
		_resume_seconds += delta
		var held := Input.is_action_pressed(&"ui_accept") \
				or Input.is_action_pressed(&"ui_cancel") \
				or Input.is_action_pressed(Ui.PAUSE_ACTION)
		if not held or _resume_seconds > 0.6:
			_resuming = false
	show_state()


## True while the person at this machine holds the match.
func holds_match() -> bool:
	return _menu != null or _resuming


## True once the screen says that the match has ended before its time.
func has_notice() -> bool:
	return _notice != null


## What the line near the top should say as the session stands.
func banner_text() -> String:
	if session == null or session.state != NetSession.State.PLAYING or _notice != null:
		return ""
	if session.other_paused:
		return OTHER_PAUSED
	if session.waiting > PATIENCE:
		return WAITING
	return ""


## Shows what the session has to say: the line near the top, and the end of
## a match that did not reach its last whistle.
func show_state() -> void:
	if session == null:
		return
	if _notice == null and session.state == NetSession.State.OVER \
			and NetSession.text(session.end) != "":
		if _menu != null:
			_menu.queue_free()
			_menu = null
		_resuming = false
		_notice = NetNoticeScreen.new(ENDED, NetSession.text(session.end))
		_notice.closed.connect(_leave)
		add_child(_notice)
	var text := banner_text()
	banner.text = text
	_banner_box.visible = text != ""


## Holds the match for both sides and shows the pause menu.
func pause() -> void:
	if _menu != null or _notice != null:
		return
	Ui.play(&"pause")
	_menu = PauseMenu.new()
	_menu.restart_allowed = false
	_menu.joining = false
	_menu.players = players()
	_menu.closed.connect(resume)
	_menu.leave_chosen.connect(_leave)
	add_child(_menu)


## The slots of the controls of the people who play at this machine. The match
## the layer hangs in knows them; without one it is player 1, as in every
## match that is agreed on the screen for it.
func players() -> Array[String]:
	var slots: Array[String] = ["p1"]
	var around := get_parent()
	if around != null and around.has_method(&"people_here"):
		slots = around.call(&"people_here")
	return slots


## Takes the menu away. The match goes on as soon as the button that did it
## has been let go, and the other side does not hold it either.
func resume() -> void:
	if _menu == null:
		return
	_menu.queue_free()
	_menu = null
	_resuming = true
	_resume_seconds = 0.0


## Gives the match up: back to the first screen, without a result.
func _leave() -> void:
	if session != null:
		session.leave()
	var game := Ui.game()
	if game != null:
		game.abandon()
	Ui.go(Ui.START)
