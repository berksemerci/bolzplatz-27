# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerGroundSheet
extends HubSheet
## The ground of a career in the hub: the money, where the last of it came
## from, and for every part of the ground a line to pick how far it is to be
## built up. One page is for what the match is played on, one for those who
## watch, with the reputation of the team, one for the stands in the corners,
## and the last for the lights and the scoreboard. The picture beside them
## shows the ground as it would be.
## Nothing is paid before "Build" is pressed, and any number of parts can be
## built at once.

const SHEET_HINT := "Left and right: pick a step   ·   Escape or B: put everything back"
const PICK := "Pick what to build. Your next home match is played on it."
const COMPLETE := "Your ground is complete."
const TOO_MUCH := "%s. You need %s more."
const COSTS := "%s. That leaves %s."
const BUILT := "Built: %s."
const NO_INCOME := "Every match brings money in, and a win brings the most."
const PAGES: PackedStringArray = ["Pitch", "Spectators", "Corners", "Lights"]
## The first part on each page.
const PAGE_FROM: Array[int] = [0, HomeGround.Part.BENCHES, HomeGround.Part.CORNER_NORTH_EAST,
	HomeGround.Part.FLOODLIGHTS]
const LIGHT := "Two lights are enough to play in the evening too, and four to play at night."
const EXAMPLE := "%s corners would look like this. The shape is chosen once, for all four."
const REPUTATION := "Reputation %d of %d. %s"
const ROOM := "Room for %d, about %d come."

var session: CareerSession
var money: FitLabel
var income: Label
## Which of the PAGES is shown.
var page: UiChooser
## What the town thinks of the team and what that has brought.
var reputation: Label
## For each part of the ground the control that picks its step.
var choosers: Array[UiChooser] = []
## What the pitch is laid with in the end, court or turf.
var floor: UiChooser
## The shape of the corner stands, as long as there is none.
var shape: UiChooser
var build: Button
var clear: Button
## What the picked steps cost, or what stands in the way.
var message: Label
var preview: GroundPreview

var _pips: Array[StepPips] = []
var _prices: Array[Label] = []
var _lines: Array[UiRow] = []
var _caption: Label
var _floor_line: UiRow
var _shape_line: UiRow
var _left: Container
## Said until something else is picked.
var _news := ""


func _init(shown: CareerSession = null) -> void:
	super("Ground")
	session = shown
	var halves := Ui.row(20)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(halves)
	_left = Ui.column(6)
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(_left)
	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	_left.add_child(card)
	var lines := Ui.column(2)
	card.add_child(lines)
	_caption = Ui.label("", UiTheme.CAPTION)
	lines.add_child(_caption)
	var top := Ui.row(12)
	lines.add_child(top)
	money = FitLabel.new("", 28)
	money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(money)
	page = UiChooser.new(PAGES, 0, 190.0)
	page.changed.connect(_on_page_changed.unbind(1))
	page.focus_entered.connect(func() -> void: preview.circle())
	top.add_child(page)
	income = Ui.paragraph("", UiTheme.SMALL)
	lines.add_child(income)
	for part in HomeGround.PARTS.size():
		if part == PAGE_FROM[2]:
			_add_shape()
		_add_part(part as HomeGround.Part)
	floor = UiChooser.new(HomeGround.FLOOR_NAMES, 0, 216.0)
	floor.changed.connect(_on_picked.unbind(1))
	floor.focus_entered.connect(_look_at.bind(int(HomeGround.Part.SURFACE)))
	_floor_line = UiRow.new("Final surface", floor)
	EditorParts.add_to_row(_floor_line, _price_label())
	_left.add_child(_floor_line)
	reputation = Ui.paragraph("", UiTheme.SMALL)
	_left.add_child(reputation)
	_left.add_child(Ui.spring())
	message = Ui.paragraph("", UiTheme.SMALL)
	_left.add_child(message)
	var buttons := Ui.row(12)
	_left.add_child(buttons)
	clear = Ui.button("Put back", put_back)
	buttons.add_child(clear)
	build = Ui.button("Build", build_picked)
	build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(build)
	preview = GroundPreview.new()
	preview.reach = 0.7
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.size_flags_stretch_ratio = 1.15
	halves.add_child(preview)


## The step every part is to reach, by HomeGround.Part.
func picked() -> Array[int]:
	var home := session.career.home
	var wanted: Array[int] = []
	for part in choosers.size():
		wanted.append(home.steps[part] + choosers[part].index)
	return wanted


func refresh() -> void:
	var career := session.career
	var home := career.home
	# This also counts the match that was played last.
	income.text = _income_text(career.latest_income())
	preview.shirts = [career.own_team().shirt, GroundWorld.GUESTS]
	_caption.text = "Your ground  ·  %d of %d steps built" % [home.built(),
			HomeGround.all_steps()]
	money.text = CareerText.money(career.money)
	if not home.is_floor_open():
		floor.index = home.floor
	if not home.is_shape_open():
		shape.index = home.corners
	for part in choosers.size():
		choosers[part].index = 0
	_name_steps()
	_show_page()
	_show_picked()


func fit(roomy: bool) -> void:
	_left.add_theme_constant_override(&"separation", 6 if roomy else 3)
	income.visible = roomy
	for line: UiRow in _lines + [_floor_line, _shape_line]:
		line.control.custom_minimum_size = Vector2(216.0, UiChooser.HEIGHT) if roomy \
				else Vector2(178.0, 26.0)
		line.custom_minimum_size.y = 46.0 if roomy else 34.0
	preview.size_flags_stretch_ratio = 1.15 if roomy else 0.78


func chain() -> Array[Control]:
	var controls: Array[Control] = [page]
	if _shape_line.visible:
		controls.append(shape)
	for part in choosers.size():
		if _is_on_page(part):
			controls.append(choosers[part])
	if _floor_line.visible:
		controls.append(floor)
	controls.append(build)
	return controls


func link(_above: Control, below: Control) -> void:
	var controls := chain()
	for control in controls:
		Ui.link(control, SIDE_LEFT, clear if control == build else control)
		Ui.link(control, SIDE_RIGHT, control)
	Ui.link(clear, SIDE_LEFT, clear)
	Ui.link(clear, SIDE_RIGHT, build)
	Ui.link(clear, SIDE_TOP, controls[-2])
	Ui.link(clear, SIDE_BOTTOM, below)
	controls[-2].focus_next = controls[-2].get_path_to(clear)
	clear.focus_previous = clear.get_path_to(controls[-2])
	clear.focus_next = clear.get_path_to(build)
	build.focus_previous = build.get_path_to(clear)


## Turns to one of the PAGES. What is picked on the other one stays picked.
func show_page(index: int) -> void:
	page.index = index
	_on_page_changed()


## Puts back whatever is picked.
func cancel() -> bool:
	if not _is_anything_picked():
		return false
	put_back()
	return true


func hint() -> String:
	return SHEET_HINT if _is_anything_picked() else ""


func put_back() -> void:
	if _is_anything_picked():
		Ui.play(&"back")
	for chooser in choosers:
		chooser.index = 0
	_news = ""
	_show_picked()


## Pays for what is picked and builds it.
func build_picked() -> void:
	var wanted := picked()
	var names := _picked_names()
	if not session.build(wanted, floor.index as HomeGround.Floor, shape.index as Seating.Shape):
		Ui.play(&"back")
		_show_picked()
		return
	Ui.play(&"confirm")
	_news = BUILT % ", ".join(names)
	if hub != null:
		hub.refresh()
	else:
		refresh()


func _add_shape() -> void:
	shape = UiChooser.new(GroundData.CORNER_SHAPE_NAMES, 0, 216.0)
	shape.changed.connect(_on_picked.unbind(1))
	shape.focus_entered.connect(func() -> void:
		_show_picked()
		preview.aim(GroundTour.SHAPE_VIEW[0], GroundTour.SHAPE_VIEW[1]))
	shape.focus_exited.connect(func() -> void:
		if session != null:
			_show_picked())
	_shape_line = UiRow.new("Shape", shape)
	EditorParts.add_to_row(_shape_line, _price_label())
	_left.add_child(_shape_line)


func _add_part(part: HomeGround.Part) -> void:
	var chooser := UiChooser.new([], 0, 216.0)
	chooser.around = false
	chooser.changed.connect(_on_picked.unbind(1))
	chooser.changed.connect(_look_at.bind(int(part)).unbind(1))
	chooser.focus_entered.connect(_look_at.bind(int(part)))
	if part == HomeGround.Part.FLOODLIGHTS:
		chooser.focus_entered.connect(_show_picked)
		chooser.focus_exited.connect(func() -> void:
			if session != null:
				_show_picked())
	choosers.append(chooser)
	var line := UiRow.new(
			(HomeGround.PARTS[part]["name"] as String).trim_suffix(" corner"), chooser)
	var pips := StepPips.new(HomeGround.step_count(part))
	var inner := chooser.get_parent()
	inner.add_child(pips)
	inner.move_child(pips, chooser.get_index())
	var price := _price_label()
	inner.add_child(price)
	_pips.append(pips)
	_prices.append(price)
	_lines.append(line)
	_left.add_child(line)


## What stands at the end of every line, so that all of them end alike.
func _price_label() -> Label:
	var label := Ui.label("", UiTheme.STRONG)
	label.custom_minimum_size.x = 62.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label


## What there is to pick for every part: what is there, and all that can
## come after it.
func _name_steps() -> void:
	var home := session.career.home
	for part in choosers.size():
		var names := PackedStringArray()
		for step in range(home.steps[part], HomeGround.step_count(part as HomeGround.Part) + 1):
			names.append(HomeGround.step_name(part as HomeGround.Part, step,
					floor.index as HomeGround.Floor))
		choosers[part].labels = names


func _on_picked() -> void:
	_news = ""
	_name_steps()
	_show_picked()
	if hub != null:
		hub.show_hint()


## Shows the ground as it would be with what is picked, and what it costs.
func _show_picked() -> void:
	var career := session.career
	var home := career.home
	var wanted := picked()
	for part in choosers.size():
		_pips[part].show_steps(home.steps[part], wanted[part])
		var price := 0
		for step in range(home.steps[part] + 1, wanted[part] + 1):
			price += HomeGround.price(part as HomeGround.Part, step)
		_prices[part].text = CareerText.thousands(price) if price > 0 else ""
	var example := shape.has_focus() and _is_without_corners(wanted)
	# What a lamp is worth is seen at night.
	var lights := HomeGround.Part.FLOODLIGHTS
	var dark := choosers[lights].has_focus() and wanted[lights] > 0
	preview.show_ground(career.home_ground(home.preview(_with_corners(wanted) if example
			else wanted, floor.index as HomeGround.Floor, shape.index as Seating.Shape)),
			GroundData.Daytime.NIGHT if dark else GroundData.Daytime.DAY)
	var cost := home.cost(wanted)
	build.text = "Build" if cost == 0 else "Build for %s" % CareerText.money(cost)
	if example:
		EditorParts.tell(message, EXAMPLE % shape.text())
	elif not _is_anything_picked():
		var idle := COMPLETE if home.is_complete() else PICK
		EditorParts.tell(message, _news if _news != "" else idle)
	elif home.problem(wanted) != "":
		EditorParts.tell(message, home.problem(wanted), true)
	elif cost > career.money:
		EditorParts.tell(message, TOO_MUCH % [CareerText.money(cost),
				CareerText.money(cost - career.money)], true)
	else:
		EditorParts.tell(message, COSTS % [CareerText.money(cost),
				CareerText.money(career.money - cost)])


func _on_page_changed() -> void:
	_show_page()
	if hub != null:
		hub.link_sheet()


func _show_page() -> void:
	for part in _lines.size():
		_lines[part].visible = _is_on_page(part)
	_floor_line.visible = page.index == 0 and session.career.home.is_floor_open()
	_shape_line.visible = page.index == 2 and session.career.home.is_shape_open()
	reputation.visible = page.index > 0
	reputation.text = LIGHT if page.index == 3 else _reputation_text()


func _is_on_page(part: int) -> bool:
	return part >= PAGE_FROM[page.index] \
			and (page.index == PAGES.size() - 1 or part < PAGE_FROM[page.index + 1])


## True if no corner would have a stand with these steps.
func _is_without_corners(wanted: Array[int]) -> bool:
	return HomeGround.CORNERS.all(func(part: HomeGround.Part) -> bool: return wanted[part] == 0)


## The same ground with all its stands complete, to see what shape the corners
## have before anything is picked.
func _with_corners(wanted: Array[int]) -> Array[int]:
	var shown := wanted.duplicate()
	for part in HomeGround.STANDS + HomeGround.CORNERS:
		shown[part] = Seating.TIERS
	return shown


## "Reputation 43 of 100. Tea table, 1 advertiser. Another advertiser comes
## at 50. Room for 100, about 47 come."
func _reputation_text() -> String:
	var career := session.career
	var fame := career.reputation
	var brought := PackedStringArray()
	if fame.kiosk > 0:
		brought.append(Reputation.KIOSK_NAMES[fame.kiosk])
	if fame.adverts > 0:
		brought.append("%d advertiser%s" % [fame.adverts, "" if fame.adverts == 1 else "s"])
	var parts := PackedStringArray([REPUTATION % [fame.value, Reputation.MOST,
			"" if brought.is_empty() else ", ".join(brought) + "."]])
	parts.append(fame.outlook())
	parts.append(ROOM % [career.home.capacity(), career.usual_crowd()])
	return " ".join(parts).replace("  ", " ")


func _is_anything_picked() -> bool:
	for chooser in choosers:
		if chooser.index > 0:
			return true
	return false


func _picked_names() -> PackedStringArray:
	var names := PackedStringArray()
	for chooser in choosers:
		if chooser.index > 0:
			names.append(CareerText.lower(chooser.text()))
	return names


## The picture shows the part whose line has the focus, or was changed last,
## at the step that is picked.
func _look_at(part: int) -> void:
	var view := GroundTour.view(part, picked()[part])
	preview.aim(view[0], view[1])


## "Last: win 70, 2 goals 10, clean sheet 10."
func _income_text(lines: Array[Dictionary]) -> String:
	if lines.is_empty():
		return NO_INCOME
	var parts := PackedStringArray()
	for entry in lines:
		parts.append("%s %d" % [CareerText.lower(entry["text"]), entry["amount"]])
	return "Last in: %s." % ", ".join(parts)
