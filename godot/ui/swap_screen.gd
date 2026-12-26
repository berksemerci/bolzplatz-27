# SPDX-License-Identifier: GPL-2.0-or-later
class_name SwapScreen
extends UiScreen
## Asks another team for a player: one of the person's own players on the
## one side, all the players of the other teams who play the same kind of
## position on the other. The list leaves out those who would not come for
## him, or shows them faintly if somebody wants to see everybody.

const SHOW_NAMES: PackedStringArray = ["Who comes", "Everybody"]
const ANY_TEAM := "Any team"
const NOBODY := "Nobody would come for him. Offer another player, or look at everybody."

var session: CareerSession
## The player who came and the one who went for him, or null if nothing came
## of it.
var got: CareerPlayer
var given: CareerPlayer
## Whom the person offers.
var mine: UiChooser
var team: UiChooser
var shown: UiChooser
var rows: Array[PersonRow] = []
## The player who is chosen, or null.
var current: CareerPlayer
var duel: PlayerDuel
var warning: Label
var leave: Button
var ask: Button

var _own: Array[CareerPlayer] = []
var _others: Array[TeamData] = []
var _list: VBoxContainer
var _scroll: ScrollContainer
var _nobody: Label
var _mouse: MouseWatch


func _init(of: CareerSession = null) -> void:
	super()
	heading = "Ask for a player"
	session = of


func build() -> void:
	var career := session.career
	hint.text = "Enter or A on a player: ask for him"
	add_child(PadRepeat.new())
	_mouse = MouseWatch.new()
	add_child(_mouse)
	_own = career.squad()
	var names := PackedStringArray()
	for member in _own:
		names.append("%s, %s" % [member.data.name, TeamDraft.KIND_SHORT[int(member.group())]])
	var team_names := PackedStringArray([ANY_TEAM])
	for other in career.teams:
		if other.id != career.own_id:
			_others.append(other)
	_others.sort_custom(func(a: TeamData, b: TeamData) -> bool: return a.name < b.name)
	for other in _others:
		team_names.append(other.name)
	var halves := Ui.row(20)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(halves)
	var left := Ui.column(4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.4
	halves.add_child(left)
	mine = UiChooser.new(names, _spare(), 260.0)
	mine.changed.connect(_fill.unbind(1))
	left.add_child(EditorParts.row("You give", mine, 76.0))
	var filters := Ui.row(6)
	left.add_child(filters)
	team = UiChooser.new(team_names, 0, 180.0)
	team.changed.connect(_fill.unbind(1))
	shown = UiChooser.new(SHOW_NAMES, 0, 130.0)
	shown.changed.connect(_fill.unbind(1))
	for chooser: UiChooser in [team, shown]:
		var line := EditorParts.row("From" if chooser == team else "Show", chooser)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		filters.add_child(line)
	left.add_child(PersonRow.headings("Player", true, 10.0))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_scroll)
	var inside := Ui.column(0)
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(inside)
	_list = Ui.column(3)
	inside.add_child(_list)
	_nobody = Ui.paragraph(NOBODY, UiTheme.DIM)
	inside.add_child(_nobody)
	var slab := PanelContainer.new()
	slab.theme_type_variation = UiTheme.SLAB
	slab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(slab)
	var column := Ui.column(6)
	slab.add_child(column)
	duel = PlayerDuel.new()
	column.add_child(duel)
	warning = EditorParts.note()
	column.add_child(warning)
	leave = add_footer_button("Back", back)
	ask = add_footer_button("Ask for him", ask_for_current, UiTheme.PRIMARY, true)
	_fill()


func first_focus() -> Control:
	return mine


## Whom the person offers.
func offered() -> CareerPlayer:
	return _own[mine.index] if mine.index < _own.size() else null


## Shows a player of another team beside the one who is offered for him.
func choose(wanted: CareerPlayer) -> void:
	current = wanted
	for row in rows:
		row.current = row.member == wanted
	var other := session.career.team_of(wanted) if wanted != null else null
	duel.show_pair(offered(), wanted, "Yours", other.name if other != null else "")
	var problem := session.career.swap_problem(offered(), wanted) if wanted != null else ""
	EditorParts.say(warning, problem)
	Ui.set_enabled(ask, wanted != null and problem == "")
	_link_focus()


## Asks for the player who is chosen, once somebody has said yes to it.
func ask_for_current() -> void:
	var giving := offered()
	if current == null or session.career.swap_problem(giving, current) != "":
		return
	var other := session.career.team_of(current)
	var question := QuestionScreen.new("Give %s for %s?" % [giving.data.name,
			current.data.name], "%s agree. It is the only swap you can ask for this summer."
			% other.name, ["Make the swap", "Keep %s" % giving.data.name])
	open(question)
	question.answered.connect(_on_answered.bind(giving, current))


func _on_answered(index: int, giving: CareerPlayer, wanted: CareerPlayer) -> void:
	if index == 0 and session.career.ask_for(giving, wanted):
		got = wanted
		given = giving
		close()


## Who is offered at first: the one on the bench who is worth least.
func _spare() -> int:
	var found := 0
	for place in range(MatchSim.TEAM_SIZE, _own.size()):
		if found == 0 or _own[place].value() < _own[found].value():
			found = place
	return found


## Lists the players who fit what the choosers stand on, the best first.
func _fill() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	rows.clear()
	var career := session.career
	var giving := offered()
	var found: Array[CareerPlayer] = []
	var from := _others.slice(team.index - 1, team.index) if team.index > 0 else _others
	for other in from:
		for member in career.squad(other.id):
			if giving != null and member.group() == giving.group() and (shown.index == 1
					or career.swap_problem(giving, member) == ""):
				found.append(member)
	found.sort_custom(Development.is_better)
	for member in found:
		var comes := career.swap_problem(giving, member) == ""
		var row := PersonRow.new(member, career.team_of(member).name, not comes)
		row.pressed.connect(_on_row_pressed.bind(row))
		row.focus_entered.connect(_on_row_focused.bind(row))
		_list.add_child(row)
		rows.append(row)
	_nobody.visible = found.is_empty()
	_scroll.scroll_vertical = 0
	if not found.has(current):
		current = found[0] if not found.is_empty() else null
	choose(current)
	_show_current.call_deferred()


## Scrolls the list to the player who is chosen.
func _show_current() -> void:
	for row in rows:
		if row.member == current and is_inside_tree():
			_scroll.ensure_control_visible(row)


func _on_row_pressed(row: PersonRow) -> void:
	if current != row.member:
		choose(row.member)
	elif not _mouse.leads():
		ask_for_current()


func _on_row_focused(row: PersonRow) -> void:
	if not _mouse.leads():
		choose(row.member)


## Down from the choosers through the list to the buttons, and round again.
func _link_focus() -> void:
	var chain: Array[Control] = [mine, team, shown]
	chain.append_array(rows)
	var last: Control = ask if ask.focus_mode == Control.FOCUS_ALL else leave
	chain.append(last)
	Ui.link_column(chain)
	for chooser: Control in [mine, team, shown]:
		Ui.link(chooser, SIDE_LEFT, chooser)
		Ui.link(chooser, SIDE_RIGHT, chooser)
	for row in rows:
		Ui.link(row, SIDE_LEFT, row)
		Ui.link(row, SIDE_RIGHT, last)
	var buttons: Array[Control] = [leave]
	if last == ask:
		buttons.append(ask)
	Ui.link_row(buttons, true)
	for button in buttons:
		Ui.link(button, SIDE_TOP, chain[-2])
		Ui.link(button, SIDE_BOTTOM, mine)
	if last == ask:
		chain[-2].focus_next = chain[-2].get_path_to(leave)
		leave.focus_previous = leave.get_path_to(chain[-2])
		leave.focus_next = leave.get_path_to(ask)
		ask.focus_previous = ask.get_path_to(leave)
