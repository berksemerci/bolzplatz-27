# SPDX-License-Identifier: GPL-2.0-or-later
class_name SidesScreen
extends UiScreen
## Who plays on which side: a line for each of the four people who can sit at
## one machine, with what he plays with and a choice between the home team,
## the away team and not playing. A slot without a keyboard layout and
## without a gamepad cannot play.
##
## The quick-match screen lays this screen over itself. It gives it the sides
## chosen so far and hears `changed` whenever one of them is another.

## Sent when a slot got another side.
signal changed

## The places of a chooser, from left to right like the two teams on the
## screen below.
enum Place { HOME, OUT, AWAY }

const INTRO := "Up to four people can play at this machine, in any split: together " \
		+ "against the computer or against each other. Everybody steers one outfield " \
		+ "player of his team at a time."
const NO_DEVICE := "needs a gamepad"

## For each of the slots "p1" to "p4" the team its person plays for: 0 the
## home team, 1 the away team, -1 neither.
var sides: Array[int] = [-1, -1, -1, -1]
## What the two teams are called.
var team_names: Array[String] = ["Home team", "Away team"]
## The colour each slot is shown in during the match (see PersonColours).
var colours: Array[Color] = PersonColours.pick([])
## The controls of the game, which know what each slot plays with. Set it
## before the screen is built, or leave it to the screen to ask the game.
var scheme: ControlScheme
var choosers: Array[UiChooser] = []
var rows: Array[UiRow] = []
var summary: Label
var done: Button


func _init() -> void:
	super()
	heading = "Who plays"


## The controls the game plays with, or those it starts with where the game
## is not running.
static func game_scheme() -> ControlScheme:
	var actions: Node = null
	if Ui.host != null and Ui.host.is_inside_tree():
		actions = Ui.host.get_node_or_null(^"/root/InputActions")
	return actions.scheme if actions != null else ControlScheme.new()


## The slots that play for `team` (0 or 1) with these sides, leaving out
## those that have nothing to play with.
static func people_of(team: int, chosen: Array[int],
		controls: ControlScheme) -> PackedStringArray:
	var people := PackedStringArray()
	for index in ControlScheme.SLOTS.size():
		if chosen[index] == team and controls.has_working_device(ControlScheme.SLOTS[index]):
			people.append(ControlScheme.SLOTS[index])
	return people


## "player 1", "players 1 and 3", "players 1, 2 and 4"; "the computer" for
## nobody.
static func people_text(people: PackedStringArray) -> String:
	if people.is_empty():
		return "the computer"
	var numbers := PackedStringArray()
	for slot in people:
		numbers.append(slot.trim_prefix("p"))
	if numbers.size() == 1:
		return "player " + numbers[0]
	return "players %s and %s" % [", ".join(numbers.slice(0, -1)), numbers[numbers.size() - 1]]


## A split in a few words: "two against one", "three together", "nobody".
static func split_text(home_count: int, away_count: int) -> String:
	var words: Array[String] = ["nobody", "one", "two", "three", "four"]
	var more := maxi(home_count, away_count)
	var fewer := mini(home_count, away_count)
	if more == 0:
		return "nobody"
	if fewer == 0:
		return "one player" if more == 1 else "%s together" % words[more]
	return "%s against %s" % [words[home_count], words[away_count]]


func build() -> void:
	if scheme == null:
		scheme = game_scheme()
	body.add_child(Ui.paragraph(INTRO, UiTheme.DIM))
	var form := Ui.column(8)
	body.add_child(form)
	var places := PackedStringArray([team_names[0], "Not playing", team_names[1]])
	for index in ControlScheme.SLOTS.size():
		var chooser := UiChooser.new(places, Place.OUT, 300.0)
		chooser.around = false
		chooser.changed.connect(_on_place_changed.bind(index))
		var row := UiRow.new("", chooser)
		# A patch of the colour his player is marked with on the pitch.
		var patch := ColorRect.new()
		patch.color = colours[index]
		patch.custom_minimum_size = Vector2(14.0, 26.0)
		patch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var line := row.caption.get_parent()
		line.add_child(patch)
		line.move_child(patch, 0)
		form.add_child(row)
		choosers.append(chooser)
		rows.append(row)
	summary = Ui.label("", UiTheme.STRONG)
	body.add_child(summary)
	done = add_footer_button("Done", back, UiTheme.PRIMARY, true)
	hint.text = "Left and right: change   ·   Escape or B: back"
	var chain: Array[Control] = []
	chain.assign(choosers)
	chain.append(done)
	Ui.link_column(chain)
	Ui.close_sides(chain)
	scheme.devices_changed.connect(_on_devices_changed)
	show_sides()


func first_focus() -> Control:
	for chooser in choosers:
		if chooser.focus_mode == Control.FOCUS_ALL:
			return chooser
	return done


## Shows the sides as they are, and what each slot plays with right now. A
## slot that has nothing to play with stands on "Not playing" until it has.
func show_sides() -> void:
	for index in ControlScheme.SLOTS.size():
		var slot := ControlScheme.SLOTS[index]
		var can_play := scheme.has_working_device(slot)
		var side := sides[index] if can_play else -1
		choosers[index].index = [Place.OUT, Place.HOME, Place.AWAY][side + 1]
		rows[index].caption.text = "%s  ·  %s" % [ControlScheme.slot_name(slot),
				scheme.device_text(slot) if can_play else NO_DEVICE]
		rows[index].set_enabled(can_play)
	var parts := PackedStringArray()
	for team in 2:
		parts.append("%s: %s" % [team_names[team], people_text(people_of(team, sides, scheme))])
	summary.text = "   ·   ".join(parts)


func _on_devices_changed() -> void:
	show_sides()
	# The focus may have stood on a line that cannot be used any more.
	if is_inside_tree() and get_viewport().gui_get_focus_owner() == null:
		Ui.focus(first_focus())


func _on_place_changed(place: int, index: int) -> void:
	sides[index] = [0, -1, 1][place]
	show_sides()
	changed.emit()
