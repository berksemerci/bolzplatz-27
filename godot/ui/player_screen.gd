# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerScreen
extends UiScreen
## One player of a team that is being made: his name, his number, where he
## plays, how he looks and his ten ratings. The figure of the match stands
## beside them in the kit of the team and turns slowly.
##
## It lies over the editor of the team and works on the same draft. Page up
## and page down, or LB and RB on a gamepad, go to the player before and
## after him.

## What the ratings are called on every screen, in the order of
## PlayerAttributes.NAMES: first those of the body, then those of the skill.
const RATING_NAMES: PackedStringArray = [
	"Pace", "Acceleration", "Stamina", "Strength", "Jumping",
	"Technique", "Passing", "Finishing", "Heading", "Handling"]
## How wide the captions of the lines are, so that the controls line up.
const CAPTION_WIDTH := 96.0
const RATING_WIDTH := 120.0
## How many faces there are to choose from besides the one he came with.
const FACES := 60
const NO_POINTS := "No points left for that: lower another rating, or one of another player."

var draft: TeamDraft
## Which player of the squad is shown.
var place := 0
## True for a team that is only looked at.
var read_only := false
var figure: FigureView
var meter: BudgetMeter
## Steps through the players of the squad.
var which: UiChooser
var where: Label
var overall: Label
var cost: Label
var name_field: TextField
var name_dice: Button
var number: UiChooser
var kind: UiChooser
var complexion: ChipChooser
var hair: UiChooser
var face: UiChooser
var sliders: Array[HSlider] = []
var values: Array[Label] = []
var name_note: Label
var number_note: Label
var kind_note: Label
var budget_note: Label
var leave: Button
var random: Button

var _kind_row: UiRow
var _rating_rows: Array[UiRow] = []
## For each complexion its skin, its hair and its boots.
var _chips: Array[Array] = []
var _face_names := PackedStringArray(["His own"])
## The numbers of the faces the players came with, to go back to.
var _own_faces: Dictionary[PlayerData, int] = {}
## True while the controls are being set to what the draft says.
var _showing := false
## True while a rating could not be raised as far as was asked.
var _refused := false


func _init(of: TeamDraft = null, at := 0, look_only := false) -> void:
	super()
	heading = "Player"
	draft = of
	place = at
	read_only = look_only


func build() -> void:
	if draft == null:
		draft = TeamDraft.fresh(Ui.teams())
	hint.text = "Page up and down, or LB and RB: other player"
	figure = FigureView.new(150.0, 236.0)
	meter = BudgetMeter.new()
	EditorParts.put_beside_sign(_sign_holder, meter)
	var parts := Ui.row(16)
	parts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(parts)

	var stand := Ui.column(2)
	parts.add_child(stand)
	stand.add_child(figure)
	var players := PackedStringArray()
	for i in draft.team.players.size():
		players.append("Player %d of %d" % [i + 1, draft.team.players.size()])
	which = UiChooser.new(players, place, 170.0)
	which.changed.connect(_on_which_changed)
	stand.add_child(which)
	where = Ui.label("", UiTheme.CAPTION)
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stand.add_child(where)
	overall = Ui.label("", UiTheme.STRONG)
	overall.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stand.add_child(overall)
	cost = Ui.label("", UiTheme.SMALL)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stand.add_child(cost)

	# The name has the whole width; below it, who he is on the left and how
	# good he is on the right.
	var sheet := Ui.column(6)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parts.add_child(sheet)
	name_field = TextField.new("Name of the player", TeamDraft.LONGEST_PLAYER_NAME)
	name_field.roll = _rolled_name
	name_field.edited.connect(_on_name_edited)
	var name_row := EditorParts.row("Name", name_field, CAPTION_WIDTH)
	name_dice = EditorParts.dice(roll_name, "Another name at random")
	EditorParts.add_to_row(name_row, name_dice)
	sheet.add_child(name_row)
	name_note = EditorParts.note()
	sheet.add_child(name_note)
	var halves := Ui.row(16)
	sheet.add_child(halves)
	var who := Ui.column(6)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(who)
	number = UiChooser.new(PackedStringArray(), 0, 150.0)
	number.changed.connect(_on_number_changed)
	who.add_child(EditorParts.row("Number", number, CAPTION_WIDTH))
	number_note = EditorParts.note()
	who.add_child(number_note)
	kind = UiChooser.new(TeamDraft.KIND_NAMES, 0, 150.0)
	kind.changed.connect(_on_kind_changed)
	_kind_row = EditorParts.row("Position", kind, CAPTION_WIDTH)
	who.add_child(_kind_row)
	kind_note = Ui.paragraph("His place among the five who start decides it.", UiTheme.SMALL)
	who.add_child(kind_note)
	for shade in PlayerLook.COMPLEXIONS:
		_chips.append([PlayerLook.skin(shade), PlayerLook.hair(shade), PlayerLook.boots(shade)])
	complexion = ChipChooser.new(_chips, 0, 150.0)
	complexion.changed.connect(_on_complexion_changed)
	who.add_child(EditorParts.row("Colours", complexion, CAPTION_WIDTH))
	hair = UiChooser.new(PlayerLook.HAIR_NAMES, 0, 150.0)
	hair.changed.connect(_on_hair_changed)
	who.add_child(EditorParts.row("Hair style", hair, CAPTION_WIDTH))
	for i in FACES:
		_face_names.append("No. %d" % (i + 1))
	face = UiChooser.new(_face_names, 0, 150.0)
	face.changed.connect(_on_face_changed)
	who.add_child(EditorParts.row("Face", face, CAPTION_WIDTH))
	# The camera is near his face while something about it can be changed.
	for control: Control in [complexion, hair, face]:
		control.focus_entered.connect(func() -> void: figure.close_up = true)
		control.focus_exited.connect(func() -> void: figure.close_up = false)

	var marks := Ui.column(3)
	marks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marks.size_flags_stretch_ratio = 1.15
	halves.add_child(marks)
	for i in PlayerAttributes.NAMES.size():
		var slider := HSlider.new()
		slider.step = 1.0
		slider.custom_minimum_size = Vector2(120.0, 24.0)
		slider.value_changed.connect(_on_rating_changed.bind(i))
		var line := EditorParts.row(RATING_NAMES[i], slider, RATING_WIDTH)
		var value := Ui.label("", UiTheme.STRONG)
		value.custom_minimum_size.x = 30.0
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		EditorParts.add_to_row(line, value)
		marks.add_child(line)
		sliders.append(slider)
		values.append(value)
		_rating_rows.append(line)
	budget_note = EditorParts.note()
	marks.add_child(budget_note)

	leave = add_footer_button("Back", back)
	random = add_footer_button("Random player", roll)
	if read_only:
		var locked: Array[Control] = [name_field, name_dice, number, kind, complexion, hair, face,
				random]
		locked.append_array(sliders)
		for control in locked:
			EditorParts.lock(control)
		random.visible = false
		name_dice.visible = false
	draft.changed.connect(_show)
	_link_focus()
	_show()


func first_focus() -> Control:
	return which if read_only else name_field


## Where room is short, the lines are lower.
func fit() -> void:
	for line in _rating_rows:
		line.custom_minimum_size.y = 42.0 if is_roomy() else 28.0
	figure.custom_minimum_size = Vector2(224.0, 320.0) if is_roomy() else Vector2(170.0, 236.0)


## Goes to the player `by` places further on in the squad, round and round.
func step(by: int) -> void:
	show_place(place + by)
	Ui.play(&"change")


## Shows another player of the squad.
func show_place(at: int) -> void:
	place = posmod(at, draft.team.players.size())
	_refused = false
	_show()


## Draws the player anew: name, number, look and ratings.
func roll() -> void:
	if not read_only:
		_refused = false
		draft.roll_player(place)


## Draws another name for him.
func roll_name() -> void:
	if not read_only:
		draft.roll_player_name(place)


func _unhandled_input(event: InputEvent) -> void:
	var by := 0
	if event.is_action_pressed(&"ui_page_down"):
		by = 1
	elif event.is_action_pressed(&"ui_page_up"):
		by = -1
	elif event is InputEventJoypadButton and event.pressed:
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_RIGHT_SHOULDER:
			by = 1
		elif button == JOY_BUTTON_LEFT_SHOULDER:
			by = -1
	if by != 0 and above() == null:
		step(by)
		get_viewport().set_input_as_handled()
		return
	super(event)


func _rolled_name() -> String:
	draft.roll_player_name(place)
	return draft.player(place).name


func _on_which_changed(index: int) -> void:
	show_place(index)


func _on_name_edited(text: String) -> void:
	if text != draft.player(place).name:
		draft.set_player_name(place, text)


func _on_number_changed(_index: int) -> void:
	draft.set_number(place, int(number.text()))


func _on_kind_changed(index: int) -> void:
	draft.set_kind(place, index)


func _on_complexion_changed(index: int) -> void:
	draft.set_look(place, PlayerLook.with_complexion(draft.player(place).look, index))


func _on_hair_changed(index: int) -> void:
	draft.set_look(place, PlayerLook.with_hair_style(draft.player(place).look, index))


func _on_face_changed(index: int) -> void:
	var player := draft.player(place)
	if not _own_faces.has(player):
		_own_faces[player] = PlayerLook.face(player.look)
	draft.set_look(place, PlayerLook.with_face(player.look,
			_own_faces[player] if index == 0 else index))


func _on_rating_changed(wanted: float, index: int) -> void:
	if _showing or read_only:
		return
	var now := draft.set_points(place, PlayerAttributes.NAMES[index], roundi(wanted))
	var refused := now < roundi(wanted)
	if refused != _refused:
		_refused = refused
		_show()


## Shows the player as the draft has him.
func _show() -> void:
	var player := draft.player(place)
	var starts := TeamDraft.starts(place)
	var own_kind := TeamDraft.kind_of(player.role)
	which.index = place
	where.text = Ui.caps("Starts" if starts else "On the bench")
	if name_field.text != player.name:
		name_field.text = player.name
	var one_kind := PackedStringArray([TeamDraft.KIND_NAMES[own_kind]])
	if read_only:
		# What cannot be changed is shown as the one value it has.
		var one_look: Array[Array] = [_chips[PlayerLook.complexion(player.look)]]
		number.labels = PackedStringArray([str(player.number)])
		kind.labels = one_kind
		complexion.chips = one_look
		hair.labels = PackedStringArray([PlayerLook.HAIR_NAMES[PlayerLook.hair_style(player.look)]])
		face.labels = PackedStringArray(["His own"])
	else:
		var free := draft.free_numbers(place)
		if not free.has(player.number):
			free.append(player.number)
			free.sort()
		var numbers := PackedStringArray()
		for one in free:
			numbers.append(str(one))
		number.labels = numbers
		number.index = free.find(player.number)
		kind.labels = one_kind if starts else TeamDraft.KIND_NAMES
		kind.index = 0 if starts else own_kind
		_kind_row.set_enabled(not starts)
		complexion.index = PlayerLook.complexion(player.look)
		hair.index = PlayerLook.hair_style(player.look)
		face.labels = _face_names
		face.index = PlayerLook.face(player.look) if PlayerLook.face(player.look) <= FACES else 0
	kind_note.visible = starts and not read_only
	_showing = true
	for i in sliders.size():
		var points := draft.points(place, PlayerAttributes.NAMES[i])
		sliders[i].min_value = mini(draft.lowest_points(), points)
		sliders[i].max_value = maxi(draft.highest_points(), points)
		sliders[i].set_value_no_signal(points)
		values[i].text = str(points)
	_showing = false
	figure.show_figure(KitPalette.kit_of(draft.team), player, own_kind == 0)
	meter.show_team(draft.team)
	overall.text = "Overall %d" % roundi(player.rating() * 100.0)
	cost.text = "costs %s" % TeamBudget.points(TeamBudget.price(player))
	EditorParts.say(name_note, draft.problem_at(TeamDraft.at_player(place)))
	EditorParts.say(number_note, draft.problem_at(TeamDraft.at_number(place)))
	var over := draft.problem_at(TeamDraft.AT_FIVE if starts else TeamDraft.AT_BENCH)
	EditorParts.say(budget_note, over if over != "" else (NO_POINTS if _refused else ""))


## Up and down walk through everything from the name to the last rating and
## on to the buttons; left and right change what they stand on.
func _link_focus() -> void:
	var chain: Array[Control] = [which, name_field, number, kind, complexion, hair, face]
	chain.append_array(sliders)
	chain.append(leave)
	Ui.link_column(chain)
	Ui.link(name_field, SIDE_RIGHT, name_dice)
	Ui.link(name_dice, SIDE_LEFT, name_field)
	Ui.link(name_dice, SIDE_TOP, which)
	Ui.link(name_dice, SIDE_BOTTOM, number)
	name_dice.focus_next = name_dice.get_path_to(number)
	name_dice.focus_previous = name_dice.get_path_to(name_field)
	var buttons: Array[Control] = [leave, random]
	Ui.link_row(buttons, true)
	for button in buttons:
		Ui.link(button, SIDE_TOP, sliders[-1])
		Ui.link(button, SIDE_BOTTOM, which)
	leave.focus_next = leave.get_path_to(random)
	random.focus_previous = random.get_path_to(leave)
	random.focus_next = random.get_path_to(which)
	which.focus_previous = which.get_path_to(random)
	chain.append(name_dice)
	Ui.close_sides(chain)
