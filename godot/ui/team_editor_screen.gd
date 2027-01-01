# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamEditorScreen
extends UiScreen
## Makes or changes a team: its names on the first tab, its two kits on the
## second and its squad of nine on the third. It works on a TeamDraft, and
## nothing reaches the teams of the game before "Save" is pressed. Leaving
## with changes asks first.
##
## What keeps the team from being saved is said in red next to the thing
## that is wrong, on every tab, as soon as it is wrong. "Save" then says it
## once more and goes there.
##
## With `read_only` the same screen shows a team that cannot be changed.

## Sent when a team that is only looked at is to be copied and changed.
signal copy_wanted
## Sent when the team has been saved.
signal saved

const TEAM := 0
const KITS := 1
const SQUAD := 2
const TAB_NAMES: PackedStringArray = ["Team", "Kits", "Squad"]
const HINTS: PackedStringArray = [
	"Page up and down, or LB and RB: other tab   ·   A: write   ·   X: draw a name",
	"Choose a part of a kit, then a colour for it",
	"Enter or A: the player   ·   X: change places"]
const LOOK_HINT := "Page up and down, or LB and RB: other tab   ·   Escape or B: back"
const PICK_HINT := "Choose who %s changes places with"
const SIX := "The six who start"
const BENCH := "Bench"
const CLASH := "The two shirts look too much alike. Against a team in these colours there " \
		+ "is no kit to change into."
const NO_LIMIT := "A team without the limit can be as good as you like. Competitions leave " \
		+ "it out."
## The three sliders a colour is mixed with: what each is called, how far it
## goes and how far one step takes it.
const MIX_NAMES: PackedStringArray = ["Hue", "Saturation", "Brightness"]
const MIX_TOPS: Array[float] = [356.0, 100.0, 100.0]
const MIX_STEPS: Array[float] = [4.0, 2.0, 2.0]

var draft: TeamDraft
## True for a team that is only looked at.
var read_only := false
var tabs: TabContainer
var meter: BudgetMeter

var name_field: TextField
var name_dice: Button
var short_field: TextField
var ground_chooser: UiChooser
var formation: UiChooser
var unlimited: CheckButton
var name_note: Label
var short_note: Label
var card: TeamCard

## The first and the second kit as they are drawn, and their goalkeepers'.
var kit_views: Array[KitView] = []
var keeper_views: Array[KitView] = []
## The six parts of the two kits, in the order of TeamDraft.COLOURS.
var slots: Array[Button] = []
## Which of them the palette and the sliders change.
var slot := 0
var slot_caption: Label
var swatches: Array[SwatchButton] = []
var mixers: Array[HSlider] = []
var clash_note: Label

var rows: Array[SquadRow] = []
var swaps: Array[Button] = []
## The lines above the six who start and above the bench. They say what
## the players below them are, or what is wrong with them.
var six_note: Label
var bench_note: Label
var figure: FigureView
var side_name: FitLabel
var side_role: Label
var side_cost: Label
var side_values: Array[Label] = []
var side_bars: Array[RatingBar] = []

var leave: Button
var random_squad: Button
var copy_button: Button
var save_button: Button

## The player who waits to change places with another one, or -1.
var _picked := -1
## The player the figure beside the squad shows.
var _shown := 0
var _slot_colours: Array[Color] = []
var _mix_rows: Array[UiRow] = []
var _team_rows: Array[UiRow] = []
## True while the controls are being set to what the draft says.
var _showing := false


func _init(of: TeamDraft = null, look_only := false) -> void:
	super()
	draft = of
	read_only = look_only
	heading = "Team" if look_only else "Team editor"


func build() -> void:
	if draft == null:
		draft = TeamDraft.fresh(Ui.teams())
	meter = BudgetMeter.new()
	card = TeamCard.new()
	figure = FigureView.new(150.0, 236.0)
	EditorParts.put_beside_sign(_sign_holder, meter)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(tabs)
	var pages: Array[ScrollContainer] = []
	for title in TAB_NAMES:
		var scroll := ScrollContainer.new()
		scroll.name = title
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		tabs.add_child(scroll)
		pages.append(scroll)
	_build_team(pages[TEAM])
	_build_kits(pages[KITS])
	_build_squad(pages[SQUAD])

	leave = add_footer_button("Back", back)
	random_squad = add_footer_button("Random squad", roll_squad)
	copy_button = add_footer_button("Copy to change", copy_wanted.emit)
	save_button = add_footer_button("Save", save, UiTheme.PRIMARY, true)
	copy_button.visible = read_only
	save_button.visible = not read_only
	if read_only:
		var locked: Array[Control] = [name_field, name_dice, short_field, ground_chooser,
				formation, unlimited]
		locked.append_array(slots)
		locked.append_array(swatches)
		locked.append_array(mixers)
		for control in locked:
			EditorParts.lock(control)
		name_dice.visible = false
	tabs.get_tab_bar().focus_mode = Control.FOCUS_ALL
	tabs.tab_changed.connect(_on_tab_changed)
	draft.changed.connect(_refresh)
	_show_footer()
	_link_focus()
	_refresh()


func first_focus() -> Control:
	match tabs.current_tab:
		TEAM:
			return leave if read_only else name_field
		KITS:
			return leave if read_only else slots[slot]
		_:
			return rows[_shown]


## Where room is short, the lines of the lists are lower.
func fit() -> void:
	var roomy := is_roomy()
	for row in rows:
		row.custom_minimum_size.y = 40.0 if roomy else 30.0
	# Closer together, the five lines of the first tab and the words below them
	# fit in without having to be moved.
	_team_rows[0].get_parent().add_theme_constant_override(&"separation", 6 if roomy else 3)
	for line in _team_rows:
		line.custom_minimum_size.y = 50.0 if roomy else 42.0
	for field: TextField in [name_field, short_field]:
		field.custom_minimum_size.y = 42.0 if roomy else 36.0
	for chooser: UiChooser in [ground_chooser, formation]:
		chooser.custom_minimum_size.y = UiChooser.HEIGHT if roomy else 34.0
	for swatch in swatches:
		swatch.custom_minimum_size.y = 32.0 if roomy else 26.0
	for line in _mix_rows:
		line.custom_minimum_size.y = 42.0 if roomy else 36.0
	for view in kit_views:
		view.custom_minimum_size = Vector2(54.0, 108.0) if roomy else Vector2(44.0, 88.0)
	for view in keeper_views:
		view.custom_minimum_size = Vector2(34.0, 68.0) if roomy else Vector2(28.0, 56.0)
	# The card has no room for the six who start where room is short. They
	# are on the next tab but one.
	card.squad.visible = roomy
	figure.custom_minimum_size = Vector2(176.0, 290.0) if roomy else Vector2(150.0, 236.0)


## Leaves the editor. A player who was picked to change places is let go
## first; changes that were not saved are asked about.
func back() -> void:
	if _picked >= 0:
		_picked = -1
		_refresh()
		return
	if read_only or not draft.is_changed():
		close()
		return
	var name := draft.team.name.strip_edges()
	var question := QuestionScreen.new("Leave without saving?",
			"What was changed on %s is lost." % (name if name != "" else "the team"),
			["Save and leave", "Leave without saving", "Stay"], 1)
	open(question)
	question.answered.connect(_on_leave_answered)


## Saves the team if nothing is wrong with it. If something is, it says what
## and goes to where it is.
func save() -> bool:
	if read_only:
		return false
	var wrong := draft.problems()
	if not wrong.is_empty():
		_point_at(wrong[0][0], wrong[0][1])
		return false
	var failed := draft.save()
	if failed != "":
		_say(failed, true)
		return false
	_say("Saved. %s can be chosen for a match now." % draft.team.name, false)
	saved.emit()
	return true


## Makes one of the six parts of the two kits the one that gets its colour
## from the palette and the sliders, and goes to the palette.
func choose_slot(index: int) -> void:
	slot = index
	_refresh()
	var found := KitPalette.find(draft.colour(slot))
	Ui.focus(swatches[maxi(found, 0)])


## Gives the part that is chosen a colour of the palette.
func pick_colour(index: int) -> void:
	if not read_only:
		draft.set_colour(slot, KitPalette.colour(index))


## The colour the three sliders stand for.
func mixed() -> Color:
	return Color.from_hsv(mixers[0].value / 360.0, mixers[1].value / 100.0,
			mixers[2].value / 100.0)


## Draws the whole squad anew.
func roll_squad() -> void:
	if not read_only:
		_picked = -1
		draft.roll_squad()


## Picks a player to change places with another one, or lets the one picked
## before change places with this one. Picked twice, he is let go.
func pick(place: int) -> void:
	if read_only:
		return
	var other := _picked
	_picked = place if other < 0 else -1
	if other >= 0 and other != place:
		draft.swap(other, place)
	else:
		_refresh()
	Ui.focus(rows[place])


## The player who waits to change places with another one, or -1.
func picked() -> int:
	return _picked


## Opens a player of the squad on a screen of his own.
func open_player(place: int) -> PlayerScreen:
	var screen := PlayerScreen.new(draft, place, read_only)
	open(screen)
	if above() != screen:
		screen.free()
		return null
	screen.closed.connect(_on_player_closed.bind(screen))
	return screen


## Shows a player of the squad beside the list.
func show_player(place: int) -> void:
	_shown = place
	var player := draft.player(place)
	var kind := TeamDraft.kind_of(player.role)
	figure.show_figure(KitPalette.kit_of(draft.team), player, kind == 0)
	side_name.text = player.name
	side_role.text = "No. %d  ·  %s" % [player.number, TeamDraft.KIND_NAMES[kind]]
	side_cost.text = "Overall %d  ·  costs %s" % [roundi(player.rating() * 100.0),
			TeamBudget.points(TeamBudget.price(player))]
	for i in side_bars.size():
		var value: float = player.attributes.get(PlayerAttributes.NAMES[i])
		side_values[i].text = str(roundi(value * 100.0))
		side_bars[i].rating = value


func _unhandled_input(event: InputEvent) -> void:
	if above() != null:
		return
	var step := 0
	if event.is_action_pressed(&"ui_page_down"):
		step = 1
	elif event.is_action_pressed(&"ui_page_up"):
		step = -1
	elif event is InputEventJoypadButton and event.pressed:
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_RIGHT_SHOULDER:
			step = 1
		elif button == JOY_BUTTON_LEFT_SHOULDER:
			step = -1
		elif button == JOY_BUTTON_X and get_viewport().gui_get_focus_owner() is SquadRow:
			pick((get_viewport().gui_get_focus_owner() as SquadRow).place)
			get_viewport().set_input_as_handled()
			return
	if step != 0:
		Ui.show_tab(tabs, tabs.current_tab + step)
		get_viewport().set_input_as_handled()
		return
	super(event)


func _build_team(page: Control) -> void:
	var halves := Ui.row(24)
	halves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(halves)
	var form := Ui.column(6)
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.size_flags_stretch_ratio = 1.5
	halves.add_child(form)
	name_field = TextField.new("Name of the team", TeamDraft.LONGEST_NAME)
	name_field.roll = _rolled_name
	name_field.edited.connect(_on_name_edited)
	var name_row := EditorParts.row("Name", name_field, 72.0)
	name_dice = EditorParts.dice(draft.roll_name, "Another name at random")
	EditorParts.add_to_row(name_row, name_dice)
	form.add_child(name_row)
	name_note = EditorParts.note()
	form.add_child(name_note)
	short_field = TextField.new("Three letters for the scoreboard", 3, true)
	short_field.custom_minimum_size.x = 90.0
	short_field.edited.connect(_on_short_name_edited)
	short_field.focus_exited.connect(_on_short_name_left)
	form.add_child(UiRow.new("Three letters for the scoreboard", short_field))
	short_note = EditorParts.note()
	form.add_child(short_note)
	var names: PackedStringArray = []
	for ground in Ui.grounds().grounds:
		names.append(ground.name)
	ground_chooser = UiChooser.new(names)
	ground_chooser.changed.connect(_on_ground_changed)
	form.add_child(EditorParts.row("Ground", ground_chooser, 96.0))
	formation = UiChooser.new(Formation.NAMES)
	formation.changed.connect(
			func(kind: int) -> void: draft.set_formation(kind as Formation.Kind))
	form.add_child(EditorParts.row("Formation", formation, 96.0))
	unlimited = CheckButton.new()
	unlimited.toggled.connect(_on_unlimited_toggled)
	form.add_child(UiRow.new("No limit on ratings", unlimited))
	_team_rows.assign(form.get_children().filter(
			func(line: Node) -> bool: return line is UiRow))
	form.add_child(Ui.paragraph(NO_LIMIT, UiTheme.SMALL))
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	halves.add_child(card)


func _build_kits(page: Control) -> void:
	var halves := Ui.row(28)
	halves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(halves)
	var left := Ui.column(8)
	halves.add_child(left)
	var pair := Ui.row(22)
	left.add_child(pair)
	for which in 2:
		var block := Ui.column(5)
		pair.add_child(block)
		block.add_child(Ui.label("First kit" if which == 0 else "Second kit",
				UiTheme.CAPTION))
		var looks := Ui.row(8)
		looks.alignment = BoxContainer.ALIGNMENT_CENTER
		block.add_child(looks)
		var view := KitView.new(54.0)
		looks.add_child(view)
		kit_views.append(view)
		var keeper := KitView.new(34.0)
		keeper.size_flags_vertical = Control.SIZE_SHRINK_END
		looks.add_child(keeper)
		keeper_views.append(keeper)
		for part in 3:
			var index := which * 3 + part
			var button := Ui.button(TeamDraft.COLOUR_NAMES[index], choose_slot.bind(index))
			button.toggle_mode = true
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.custom_minimum_size.x = 204.0
			button.add_theme_font_size_override(&"font_size", UiTheme.SIZE_SMALL + 2)
			EditorParts.compact(button, 12.0, 7.0)
			button.add_theme_stylebox_override(&"pressed",
					UiTheme.padded(UiTheme.plate(UiTheme.CHALK), 12.0, 7.0))
			EditorParts.keep_icon_colours(button)
			block.add_child(button)
			slots.append(button)
	clash_note = EditorParts.note()
	clash_note.custom_minimum_size.x = 320.0
	left.add_child(clash_note)

	var right := Ui.column(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.visible = not read_only
	halves.add_child(right)
	slot_caption = Ui.label("", UiTheme.CAPTION)
	right.add_child(slot_caption)
	var grid := GridContainer.new()
	grid.columns = KitPalette.COLUMNS
	grid.add_theme_constant_override(&"h_separation", 7)
	grid.add_theme_constant_override(&"v_separation", 7)
	right.add_child(grid)
	for i in KitPalette.size():
		var swatch := SwatchButton.new(KitPalette.colour(i), KitPalette.COLOURS[i][0])
		swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swatch.pressed.connect(pick_colour.bind(i))
		grid.add_child(swatch)
		swatches.append(swatch)
	var caption := Ui.label("Or mix one", UiTheme.CAPTION)
	caption.custom_minimum_size.y = 24.0
	caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	right.add_child(caption)
	for i in MIX_NAMES.size():
		var slider := HSlider.new()
		slider.max_value = MIX_TOPS[i]
		slider.step = MIX_STEPS[i]
		slider.custom_minimum_size = Vector2(180.0, 28.0)
		slider.value_changed.connect(_on_mixed.unbind(1))
		var line := EditorParts.row(MIX_NAMES[i], slider, 104.0)
		right.add_child(line)
		mixers.append(slider)
		_mix_rows.append(line)


func _build_squad(page: Control) -> void:
	var halves := Ui.row(22)
	halves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(halves)
	var list := Ui.column(3)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_stretch_ratio = 1.25
	halves.add_child(list)
	six_note = Ui.label("", UiTheme.CAPTION)
	list.add_child(six_note)
	bench_note = Ui.label("", UiTheme.CAPTION)
	for place in TeamDatabase.SQUAD_SIZE:
		if place == MatchSim.TEAM_SIZE:
			list.add_child(bench_note)
		var line := Ui.row(6)
		list.add_child(line)
		var row := SquadRow.new(place)
		row.pressed.connect(_on_row_pressed.bind(place))
		row.focus_entered.connect(show_player.bind(place))
		line.add_child(row)
		rows.append(row)
		var swap := Ui.button("", pick.bind(place))
		swap.icon = UiTheme.icon(24, 24, EditorParts.SWAP)
		swap.tooltip_text = "Change places with another player"
		swap.expand_icon = true
		swap.custom_minimum_size = Vector2(40.0, 28.0)
		EditorParts.compact(swap, 8.0, 3.0)
		swap.visible = not read_only
		line.add_child(swap)
		swaps.append(swap)

	var side := Ui.row(12)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(side)
	figure.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	side.add_child(figure)
	var facts := Ui.column(3)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(facts)
	side_name = FitLabel.new("", 22)
	facts.add_child(side_name)
	side_role = Ui.label("", UiTheme.SMALL)
	facts.add_child(side_role)
	side_cost = Ui.label("", UiTheme.SMALL)
	facts.add_child(side_cost)
	facts.add_child(HSeparator.new())
	for title in PlayerScreen.RATING_NAMES:
		var line := Ui.row(8)
		facts.add_child(line)
		var caption := Ui.label(title, UiTheme.SMALL)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.clip_text = true
		line.add_child(caption)
		var value := Ui.label("", UiTheme.CAPTION)
		value.custom_minimum_size.x = 24.0
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)
		side_values.append(value)
		var bar := RatingBar.new(70.0, 9.0)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
		side_bars.append(bar)


## Shows everything as the draft has it.
func _refresh() -> void:
	if above() is PlayerScreen:
		return
	var team := draft.team
	if name_field.text != team.name:
		name_field.text = team.name
	if short_field.text != team.short_name:
		short_field.text = team.short_name
	ground_chooser.index = Ui.grounds().grounds.find(Ui.grounds().home_of(team))
	formation.index = team.formation
	unlimited.set_pressed_no_signal(team.unlimited)
	var whose := TeamsScreen.OF_THE_GAME if read_only else TeamsScreen.OWN
	card.show_team(team, KitPalette.kit_of(team),
			whose + ("  ·  no limit" if team.unlimited else ""))
	meter.show_team(team)
	var wrong := {}
	for entry in draft.problems():
		if not wrong.has(entry[0]):
			wrong[entry[0]] = entry[1]
	EditorParts.say(name_note, wrong.get(TeamDraft.AT_NAME, ""))
	EditorParts.say(short_note, wrong.get(TeamDraft.AT_SHORT_NAME, ""))
	_show_kits()
	for place in rows.size():
		rows[place].show_player(draft.player(place), wrong.has(TeamDraft.at_player(place)),
				wrong.has(TeamDraft.at_number(place)))
		rows[place].picked = place == _picked
	_caption(six_note, SIX, wrong.get(TeamDraft.AT_SIX, ""))
	_caption(bench_note, BENCH, wrong.get(TeamDraft.AT_BENCH, ""))
	show_player(_shown)
	_show_hint()


func _show_kits() -> void:
	for which in 2:
		var kit := KitPalette.kit_of(draft.team, which == 1)
		kit_views[which].show_kit(kit)
		keeper_views[which].show_kit(kit, true)
	_slot_colours.resize(slots.size())
	for index in slots.size():
		var colour := draft.colour(index)
		if slots[index].icon == null or _slot_colours[index] != colour:
			_slot_colours[index] = colour
			slots[index].icon = EditorParts.swatch(colour)
			slots[index].text = "%s  ·  %s" % [TeamDraft.COLOUR_NAMES[index],
					KitPalette.name_of(colour)]
		slots[index].set_pressed_no_signal(index == slot and not read_only)
	var chosen := draft.colour(slot)
	slot_caption.text = "%s kit  ·  %s  ·  %s" % ["First" if slot < 3 else "Second",
			TeamDraft.COLOUR_NAMES[slot], KitPalette.name_of(chosen)]
	var found := KitPalette.find(chosen)
	for i in swatches.size():
		swatches[i].current = i == found
	# The sliders keep their places while they are the ones that change the
	# colour: a grey would lose its hue otherwise.
	if not mixed().is_equal_approx(chosen):
		_showing = true
		if chosen.s > 0.0 and chosen.v > 0.0:
			mixers[0].value = chosen.h * 360.0
		mixers[1].value = chosen.s * 100.0
		mixers[2].value = chosen.v * 100.0
		_showing = false
	EditorParts.say(clash_note, CLASH if draft.kits_clash() else "")


## Shows what a part of the squad is called, or in red what is wrong with it.
func _caption(label: Label, title: String, wrong: String) -> void:
	label.text = wrong if wrong != "" else title
	label.theme_type_variation = UiTheme.SMALL if wrong != "" else UiTheme.CAPTION
	if wrong != "":
		label.add_theme_color_override(&"font_color", UiTheme.BRICK.lightened(0.3))
	else:
		label.remove_theme_color_override(&"font_color")


func _show_hint() -> void:
	hint.remove_theme_color_override(&"font_color")
	if _picked >= 0:
		hint.text = PICK_HINT % draft.player(_picked).name
	elif read_only:
		hint.text = LOOK_HINT
	else:
		hint.text = HINTS[tabs.current_tab]


## Says something in the small print along the bottom, in red if it is
## about something that is wrong.
func _say(text: String, wrong: bool) -> void:
	hint.text = text
	if wrong:
		hint.add_theme_color_override(&"font_color", UiTheme.BRICK.lightened(0.3))
	else:
		hint.add_theme_color_override(&"font_color", UiTheme.COURT.lightened(0.2))


## Opens the tab a problem is on, goes to the control it is about and says
## what it is.
func _point_at(where: String, text: String) -> void:
	var tab := SQUAD
	var target: Control = rows[0]
	if where == TeamDraft.AT_NAME:
		tab = TEAM
		target = name_field
	elif where == TeamDraft.AT_SHORT_NAME:
		tab = TEAM
		target = short_field
	elif where == TeamDraft.AT_BENCH:
		target = rows[MatchSim.TEAM_SIZE]
	elif where != TeamDraft.AT_SIX:
		target = rows[clampi(int(where.get_slice("/", 1)), 0, rows.size() - 1)]
	if tabs.current_tab != tab:
		Ui.show_tab(tabs, tab)
	if target is SquadRow:
		_shown = (target as SquadRow).place
		_refresh()
	Ui.focus(target)
	_say(text, true)


func _show_footer() -> void:
	random_squad.visible = not read_only and tabs.current_tab == SQUAD


func _rolled_name() -> String:
	draft.roll_name()
	return draft.team.name


func _on_name_edited(text: String) -> void:
	if text != draft.team.name:
		draft.set_name(text)


func _on_short_name_edited(text: String) -> void:
	if text != draft.team.short_name:
		draft.set_short_name(text)


## Three letters that were taken away and not put back are suggested anew.
func _on_short_name_left() -> void:
	if draft.team.short_name == "" and not read_only:
		draft.suggest_short_name()


func _on_ground_changed(index: int) -> void:
	draft.set_ground(Ui.grounds().grounds[index])


func _on_unlimited_toggled(on: bool) -> void:
	draft.set_unlimited(on)


func _on_mixed() -> void:
	if not _showing and not read_only:
		draft.set_colour(slot, mixed())


func _on_row_pressed(place: int) -> void:
	if _picked >= 0:
		pick(place)
	else:
		open_player(place)


func _on_player_closed(screen: PlayerScreen) -> void:
	_shown = screen.place
	_refresh()
	Ui.focus(rows[_shown])


func _on_leave_answered(index: int) -> void:
	if index == 1 or (index == 0 and save()):
		close()


func _on_tab_changed(_tab: int) -> void:
	Ui.play(&"change")
	_picked = -1
	_show_footer()
	_link_focus()
	_refresh()
	if is_inside_tree() and not tabs.get_tab_bar().has_focus():
		Ui.focus(first_focus())


## Up and down go from the tabs through what the open one shows to the
## buttons along the bottom and round again.
func _link_focus() -> void:
	var bar: Control = tabs.get_tab_bar()
	var chain: Array[Control] = [bar]
	var others: Array[Control] = []
	match tabs.current_tab:
		TEAM:
			chain.append_array([name_field, short_field, ground_chooser,
					formation, unlimited])
			Ui.link(name_field, SIDE_RIGHT, name_dice)
			Ui.link(name_dice, SIDE_LEFT, name_field)
			Ui.link(name_dice, SIDE_TOP, bar)
			Ui.link(name_dice, SIDE_BOTTOM, short_field)
			name_dice.focus_next = name_dice.get_path_to(short_field)
			name_dice.focus_previous = name_dice.get_path_to(name_field)
			others.append(name_dice)
		KITS:
			chain.append_array(slots.slice(0, 3))
			others.append_array(_link_kits(bar))
		SQUAD:
			chain.append_array(rows)
			for place in rows.size():
				var swap := swaps[place]
				Ui.link(rows[place], SIDE_RIGHT, swap)
				Ui.link(swap, SIDE_LEFT, rows[place])
				Ui.link(swap, SIDE_TOP, swaps[place - 1] if place > 0 else bar)
				Ui.link(swap, SIDE_BOTTOM, swaps[place + 1] if place + 1 < swaps.size()
						else save_button)
				swap.focus_next = swap.get_path_to(rows[(place + 1) % rows.size()])
				swap.focus_previous = swap.get_path_to(rows[place])
				others.append(swap)
	var last: Control = mixers[-1] if tabs.current_tab == KITS else chain[-1]
	var buttons := link_footer(last, bar)
	chain.append(buttons[0])
	Ui.link_column(chain)
	for button in link_footer(last, bar):
		Ui.link(button, SIDE_TOP, chain[-2])
		Ui.link(button, SIDE_BOTTOM, bar)
	others.append_array(chain.slice(1, -1))
	Ui.close_sides(others)


## The ways through the kits: the parts of the first kit, those of the
## second, the palette to their right and the sliders below it. Returns the
## controls that are not in the chain from the tabs down.
func _link_kits(bar: Control) -> Array[Control]:
	var linked: Array[Control] = []
	var columns := KitPalette.COLUMNS
	var last_row := swatches.size() - columns
	for part in 3:
		var first := slots[part]
		var second := slots[part + 3]
		Ui.link(first, SIDE_RIGHT, second)
		Ui.link(second, SIDE_LEFT, first)
		Ui.link(second, SIDE_RIGHT, swatches[part * columns])
		Ui.link(second, SIDE_TOP, slots[part + 2] if part > 0 else bar)
		Ui.link(second, SIDE_BOTTOM, slots[part + 4] if part < 2 else save_button)
		second.focus_next = second.get_path_to(slots[part + 4] if part < 2 else swatches[0])
		second.focus_previous = second.get_path_to(slots[part + 2] if part > 0 else slots[2])
		linked.append(second)
	for i in swatches.size():
		var swatch := swatches[i]
		var column := i % columns
		var beside := slots[3 + mini(floori(i / float(columns)), 2)]
		Ui.link(swatch, SIDE_LEFT, swatches[i - 1] if column > 0 else beside)
		Ui.link(swatch, SIDE_RIGHT, swatches[i + 1] if column < columns - 1 else swatch)
		Ui.link(swatch, SIDE_TOP, swatches[i - columns] if i >= columns else bar)
		Ui.link(swatch, SIDE_BOTTOM, swatches[i + columns] if i < last_row else mixers[0])
		swatch.focus_next = swatch.get_path_to(swatches[i + 1] if i + 1 < swatches.size()
				else mixers[0])
		swatch.focus_previous = swatch.get_path_to(swatches[i - 1] if i > 0 else slots[5])
		linked.append(swatch)
	for i in mixers.size():
		var mixer := mixers[i]
		Ui.link(mixer, SIDE_TOP, mixers[i - 1] if i > 0 else swatches[last_row])
		Ui.link(mixer, SIDE_BOTTOM, mixers[i + 1] if i + 1 < mixers.size() else save_button)
		if i + 1 < mixers.size():
			mixer.focus_next = mixer.get_path_to(mixers[i + 1])
		mixer.focus_previous = mixer.get_path_to(mixers[i - 1] if i > 0 else swatches[-1])
		linked.append(mixer)
	return linked
