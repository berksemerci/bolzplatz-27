# SPDX-License-Identifier: GPL-2.0-or-later
class_name Ui
extends RefCounted
## What every screen of the interface reaches for: where the screens are, how
## to get from one to the next, the settings, a sound, and the few controls
## all of them are built from.
##
## Everything here is static, so a screen can be built and tested without the
## game running around it. What needs a node (the theme on the window, the
## fade between two screens) is done by the "UiHost" singleton, which
## announces itself in `host`.

const START := "res://ui/start.tscn"
const QUICK_MATCH := "res://ui/quick_match.tscn"
const GROUNDS := "res://ui/grounds.tscn"
const RESULT := "res://ui/result.tscn"
const MATCH := "res://match/match.tscn"
const CAREER := "res://ui/career.tscn"
const SEASON := "res://ui/season.tscn"
const SEASON_HUB := "res://ui/season_hub.tscn"
const CUP := "res://ui/cup.tscn"
const CUP_HUB := "res://ui/cup_hub.tscn"

## Pressed to pause a match: Escape, or Start on a gamepad. The controls keep
## it with the other keys of the match (ControlScheme.MATCH_KEYS).
const PAUSE_ACTION := &"match_pause"
## The goals by which a match counts as lost for whoever gives it up.
const FORFEIT_GOALS := 3

## The singleton that lives for the whole run, or null where there is none.
static var host: Node
## The player's settings. The host reads them from their file at the start
## and writes them back whenever one changes.
static var settings := GameSettings.new()
## The controls: who holds which keys and which gamepad, and what is bound to
## what. The host puts the game's own here at the start; where there is no
## host, this is a scheme of its own that saves nowhere.
static var controls := ControlScheme.new()
## Set this to hear the interface: it is called with the name of every sound
## that `play` is asked for.
static var sound_player := Callable()
## The scene asked for last, also where no host is there to change to it.
static var wanted_scene := ""
## The match started last from the interface, to play it again.
static var last_setup: MatchSetup
## True once the arguments of the command line have sent the game straight
## into a match, so that it does not happen a second time.
static var went_straight_to_match := false
## The match that was given up last, if somebody was waiting for its result.
## Whoever waited finds it here and puts null back.
static var given_up: MatchSetup

## The match that was left last and how it stood, to know what giving it up
## costs.
static var _left_setup: MatchSetup
static var _left_sim: MatchSim
static var _casual_setup: MatchSetup
## Where the match that was started last comes back to.
static var _return_scene := RESULT
static var _opening: StageShot
static var _spare_teams: TeamDatabase
static var _spare_grounds: GroundDatabase


## Asks for a sound of the interface. There is no sound yet: nothing is heard
## until somebody sets `sound_player`. The names in use are "move" (the focus
## went somewhere else), "accept" (a button was pressed), "change" (a value
## was changed), "back" (a screen was left), "pause" and "kick_off".
static func play(sound: StringName) -> void:
	if sound_player.is_valid():
		sound_player.call(sound)


## Leaves the screen that is shown for the scene at this path.
static func go(scene: String) -> void:
	wanted_scene = scene
	if host != null:
		host.go(scene)


## Starts a match from the interface and comes back to `return_scene` with
## its result. `casual` says that nobody but the player waits for the result,
## so the match may be started again from the pause menu; a match of a
## season or a cup is not, and giving it up counts as losing it.
static func play_match(setup: MatchSetup, return_scene := RESULT, casual := true) -> void:
	last_setup = setup
	_casual_setup = setup if casual else null
	_return_scene = return_scene
	given_up = null
	_left_setup = null
	_left_sim = null
	wanted_scene = MATCH
	play(&"kick_off")
	if host != null:
		host.play_match(setup, return_scene)


## True for a match that was started from the interface just for fun: it may
## be started again at will.
static func is_casual(setup: MatchSetup) -> bool:
	return setup != null and setup == _casual_setup


## True for a match that was started from the interface for somebody who
## waits for its result: it cannot be started again, and giving it up counts.
static func counts(setup: MatchSetup) -> bool:
	return setup != null and setup == last_setup and setup != _casual_setup


## Leaves a match that is being played without a result. One that counts
## leads back to where it was started from and is noted in `given_up`; any
## other one leads to the first screen. `sim` is the match as it stands.
static func leave_match(setup: MatchSetup, sim: MatchSim = null) -> void:
	if counts(setup):
		given_up = setup
		_left_setup = setup
		_left_sim = sim
		go(_return_scene)
	else:
		go(START)


## What a match that was given up counts as: lost by three goals by the team
## a person played, or by `loser` if that is 0 or 1. If that team is further
## behind already, the match counts as it stands: giving up never makes a
## result better. `sim` is the match that is being played; without it, the one
## that was left last is asked. Null if nobody played and no loser is named.
static func forfeit(setup: MatchSetup, loser := -1, sim: MatchSim = null) -> MatchResult:
	if setup == null or setup.teams.size() < 2:
		return null
	if loser < 0:
		for team in 2:
			if setup.is_human(team):
				loser = team
				break
	if loser < 0 or loser > 1:
		return null
	if sim == null and setup == _left_setup:
		sim = _left_sim
	if sim != null and sim.score[1 - loser] - sim.score[loser] > FORFEIT_GOALS:
		var beaten := MatchResult.from_sim(sim, setup)
		beaten.given_up = true
		return beaten
	var result := MatchResult.new()
	result.given_up = true
	for team in 2:
		result.team_ids[team] = setup.teams[team].id
		result.team_names[team] = setup.teams[team].name
	result.score[1 - loser] = FORFEIT_GOALS
	return result


## The score of a defeat as the team that lost reads it: "0:3".
static func defeat_text(result: MatchResult) -> String:
	return "%d:%d" % [mini(result.score[0], result.score[1]),
			maxi(result.score[0], result.score[1])]


## True if the command line asks to skip the menu: "--demo" for a match the
## computer plays alone, "--match" for one against the computer.
static func wants_match_at_once() -> bool:
	if went_straight_to_match:
		return false
	var arguments := OS.get_cmdline_user_args()
	return arguments.has("--demo") or arguments.has("--match")


## The "Game" singleton, or null where the game is not running.
static func game() -> Node:
	if host == null or not host.is_inside_tree():
		return null
	return host.get_node_or_null(^"/root/Game")


## The live scene behind the screens, or null where there is none, as in the
## tests.
static func stage() -> MenuStage:
	return host.get(&"stage") if host != null and host.is_inside_tree() else null


## What the menus open with: two teams of the game at the ground of one of them.
## It is another one every time the game is started.
static func opening_shot() -> StageShot:
	if _opening == null:
		var built_in := TeamDatabase.built_in_teams()
		var home := built_in[randi() % built_in.size()]
		var ground := grounds().find(home.ground)
		var away := built_in[(built_in.find(home) + 1) % built_in.size()]
		_opening = StageShot.run(home, away, ground if ground != null else GroundData.new())
	return _opening


## The teams there are to play with.
static func teams() -> TeamDatabase:
	var running := game()
	if running != null:
		return running.teams
	if _spare_teams == null:
		_spare_teams = TeamDatabase.new()
	return _spare_teams


## The grounds there are to play at.
static func grounds() -> GroundDatabase:
	var running := game()
	if running != null:
		return running.grounds
	if _spare_grounds == null:
		_spare_grounds = GroundDatabase.new()
	return _spare_grounds


## The version of the game as the project settings have it.
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


## Gives a control the focus without the sound and the little jump that go
## with moving there by hand.
static func focus(control: Control) -> void:
	if control == null or not control.is_inside_tree():
		return
	if host != null:
		host.quiet = true
	control.grab_focus()
	if host != null:
		host.quiet = false


static func label(text: String, kind := &"") -> Label:
	var result := Label.new()
	result.text = text
	result.theme_type_variation = kind
	return result


## A label that breaks its text into lines as wide as there is room.
static func paragraph(text: String, kind := &"") -> Label:
	var result := label(text, kind)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return result


static func button(text: String, action: Callable, kind := &"") -> Button:
	var result := Button.new()
	result.text = text
	result.theme_type_variation = kind
	if action.is_valid():
		result.pressed.connect(action)
	return result


static func column(separation := 8) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override(&"separation", separation)
	return result


static func row(separation := 12) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override(&"separation", separation)
	return result


## Empty room that takes whatever is left over in a row or a column.
static func spring() -> Control:
	var result := Control.new()
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


## Switches a control on or off. One that is off cannot have the focus.
static func set_enabled(control: Control, enabled: bool) -> void:
	if control is BaseButton:
		(control as BaseButton).disabled = not enabled
	elif control is UiChooser:
		(control as UiChooser).disabled = not enabled
	control.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE


## Opens a tab. Asked directly, a TabContainer that is not in the scene tree
## only takes a note and opens the tab once it gets there; its bar changes at
## once, wherever it is.
static func show_tab(tabs: TabContainer, index: int) -> void:
	tabs.get_tab_bar().current_tab = posmod(index, tabs.get_tab_count())


## Makes up and down walk through these controls in the order given, and Tab
## likewise. They must have a parent in common already. With `around`, the
## last one leads back to the first.
static func link_column(controls: Array[Control], around := true) -> void:
	_link(controls, around, SIDE_TOP, SIDE_BOTTOM)


## The same for left and right.
static func link_row(controls: Array[Control], around := false) -> void:
	_link(controls, around, SIDE_LEFT, SIDE_RIGHT)


## Makes one side of `from` lead to `to`.
static func link(from: Control, side: Side, to: Control) -> void:
	from.set_focus_neighbor(side, from.get_path_to(to))


## Keeps the focus where it is for every side that leads nowhere yet, so that
## it never jumps to whatever happens to lie in that direction.
static func close_sides(controls: Array[Control]) -> void:
	for control in controls:
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			if control.get_focus_neighbor(side).is_empty():
				control.set_focus_neighbor(side, ^".")


## Every control under `root` that can take the focus as things stand.
static func focusable(root: Node) -> Array[Control]:
	var found: Array[Control] = []
	_collect_focusable(root, found)
	return found


## The controls the focus can get to from `start` with the arrow keys and
## Tab, following the neighbours the screens have set.
static func reachable(start: Control) -> Array[Control]:
	var found: Array[Control] = []
	if start == null:
		return found
	var open: Array[Control] = [start]
	while not open.is_empty():
		var control: Control = open.pop_back()
		if found.has(control):
			continue
		found.append(control)
		var paths: Array[NodePath] = [control.focus_next, control.focus_previous]
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			paths.append(control.get_focus_neighbor(side))
		for path in paths:
			var next := _follow(control, path, 0)
			if next != null and not found.has(next):
				open.append(next)
	return found


## Where a neighbour leads: to the control itself or, as the engine does it,
## past one that is hidden or cannot take the focus.
static func _follow(from: Control, path: NodePath, depth: int) -> Control:
	if path.is_empty() or depth > 16:
		return null
	var target := from.get_node_or_null(path) as Control
	if target == null or target == from:
		return null
	if target.focus_mode == Control.FOCUS_ALL and _shown(target):
		return target
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		if from.get_focus_neighbor(side) == path:
			return _follow(target, target.get_focus_neighbor(side), depth + 1)
	if from.focus_next == path:
		return _follow(target, target.focus_next, depth + 1)
	return _follow(target, target.focus_previous, depth + 1)


## True if neither the control nor anything above it is hidden. Unlike
## `is_visible_in_tree`, it also answers outside the scene tree.
static func _shown(control: Control) -> bool:
	var node: Node = control
	while node != null:
		if _hidden(node):
			return false
		node = node.get_parent()
	return true


## True for a node that is not drawn. The page of a tab container is hidden
## unless it is the open one; outside the scene tree only the container
## knows which that is.
static func _hidden(node: Node) -> bool:
	var tabs := node.get_parent() as TabContainer
	if tabs != null and tabs.get_tab_idx_from_control(node as Control) >= 0:
		return tabs.get_current_tab_control() != node
	return node is CanvasItem and not (node as CanvasItem).visible


static func _collect_focusable(node: Node, found: Array[Control]) -> void:
	if _hidden(node):
		return
	if node is Control and (node as Control).focus_mode == Control.FOCUS_ALL:
		found.append(node)
	for child in node.get_children(true):
		_collect_focusable(child, found)


static func _link(controls: Array[Control], around: bool, before: Side, after: Side) -> void:
	var count := controls.size()
	for i in count:
		var control := controls[i]
		var previous := controls[(i + count - 1) % count] if around or i > 0 else control
		var next := controls[(i + 1) % count] if around or i < count - 1 else control
		control.set_focus_neighbor(before, control.get_path_to(previous))
		control.set_focus_neighbor(after, control.get_path_to(next))
		if before == SIDE_TOP:
			control.focus_previous = control.get_path_to(previous)
			control.focus_next = control.get_path_to(next)
