# SPDX-License-Identifier: GPL-2.0-or-later
class_name SeasonHubScreen
extends UiScreen
## Where a season is played from, and where one always comes back to: what
## comes next and the button to play it, the table, the news, the matchday
## that was played and the one to come, the cup as a tree, and the calendar.
##
## The screen shows a SeasonSession and does everything through it. It does
## not know where the season is kept. A session that has more to show than a
## season adds sheets of its own after these four (see HubSheet).

enum Sheet { OVERVIEW, MATCHDAY, CUP, CALENDAR }
## What the button that leads on does.
enum Step { PLAY, GO_ON, REVIEW }

const SHEET_NAMES: PackedStringArray = ["Overview", "Matchday", "Cup", "Calendar"]
const STEP_NAMES: PackedStringArray = ["Play match", "Go on", "End of season"]
const HINT_WIDE := "Page up and down, or LB and RB: other page   ·   Escape or B: back"
const HINT_NARROW := "Page up/down or LB/RB: other page"
const QUICK_NOTE := "A quick result: the match was not played on the pitch."
const GIVEN_UP_NOTE := "The match was given up. It counts as a %s defeat."

## The session that is shown. Set it before the screen is built, or leave it
## to the screen to take the one that is open.
var session: SeasonSession
## The names of the sheets, to change from one to the other.
var bar: TabBar
var sheets: Array[Control] = []
## The sheets the session has added. They are the last ones of `sheets`.
var extras: Array[HubSheet] = []
var leave: Button
var quick: Button
var play: Button
## Which division the table shows.
var division: UiChooser
var table: LeagueTableView
## The line below the table, for what the session has to say about it.
var note: Label
var strip: SeasonCalendar
var news: ScrollText
var played: MatchdayView
var coming: MatchdayView
var tree: CupTreeView
var calendar: SeasonCalendar
## What the card about the next match says, line by line.
var next_caption: Label
var next_title: FitLabel
## The weather and the time of day it is played at.
var next_weather: Label
var next_note: Label
## For the home team and the away team: the line, the kit, the name and what
## stands below it.
var next_sides: Array[Array] = []

var _left: Control
var _news_caption: Label
## The result that came in while the screen was being built, to be shown as
## soon as it is there.
var _arrived: MatchResult


func _init() -> void:
	super()
	heading = "Season"


func build() -> void:
	if session == null:
		session = SeasonSession.current
	if session == null or session.season == null:
		session = null
		body.add_child(Ui.paragraph("No season is being played.", UiTheme.DIM))
		leave = add_footer_button("Back", back)
		var only: Array[Control] = [leave]
		Ui.close_sides(only)
		return
	shield = PressShield.new()
	add_child(shield)
	hold_presses()
	_arrived = session.collect()
	strip = SeasonCalendar.new(true)
	played = MatchdayView.new()
	coming = MatchdayView.new()
	tree = CupTreeView.new()
	calendar = SeasonCalendar.new()
	_build_bar()
	_build_overview()
	_build_matchday()
	for view: Control in [tree, calendar]:
		var slab := PanelContainer.new()
		slab.theme_type_variation = UiTheme.SLAB
		slab.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slab.add_child(view)
		body.add_child(slab)
		sheets.append(slab)
	extras = session.extra_sheets()
	for extra in extras:
		extra.hub = self
		bar.add_tab(extra.title)
		body.add_child(extra)
		sheets.append(extra)
	leave = add_footer_button("Back to menu", back)
	quick = add_footer_button("Quick result", play_quick)
	play = add_footer_button(STEP_NAMES[Step.PLAY], go_on, UiTheme.PRIMARY, true)
	hint.text = HINT_WIDE
	refresh()
	show_sheet(Sheet.MATCHDAY if _arrived != null else Sheet.OVERVIEW)


func _ready() -> void:
	super()
	if session == null:
		(func() -> void: Ui.go(Ui.SEASON)).call_deferred()
	elif _arrived != null:
		_arrived = null
		show_result()
	elif step() == Step.REVIEW and session.is_in_review():
		go_on()


func first_focus() -> Control:
	return play if play != null else leave


func back() -> void:
	Ui.play(&"back")
	Ui.go(session.exit_scene if session != null else Ui.SEASON)


## Where room is short, the column on the left is narrower.
func fit() -> void:
	show_hint()
	_fit_bar()
	for extra in extras:
		extra.fit(is_roomy())
	if _left != null:
		_left.custom_minimum_size.x = 420.0 if size.x >= 1200.0 else 330.0
		for side in next_sides:
			(side[1] as KitView).custom_minimum_size = Vector2(34.0, 68.0) if is_roomy() \
					else Vector2(22.0, 44.0)


## What the button that leads on does as the season stands.
func step() -> Step:
	if session.season.is_over():
		return Step.REVIEW
	return Step.PLAY if session.season.awaits_result() else Step.GO_ON


## Does what comes next: starts the match of the person's team on the pitch,
## or plays a matchday on which it has none, or shows how the season ended.
func go_on() -> void:
	match step():
		Step.PLAY:
			session.play()
		Step.GO_ON:
			if session.go_on():
				refresh()
				show_sheet(Sheet.MATCHDAY)
				hold_presses()
		Step.REVIEW:
			var review := session.review()
			open(review)
			review.closed.connect(_on_review_closed, CONNECT_ONE_SHOT)


## Gives the match of the person's team a quick result instead of playing it.
func play_quick() -> void:
	if session.quick_result() == null:
		return
	refresh()
	show_sheet(Sheet.MATCHDAY)
	show_result()


## Lays the result of the match that was decided last over the screen.
func show_result() -> void:
	if session.last_result == null:
		return
	var screen := MatchdayResultScreen.new()
	screen.result = session.last_result
	screen.setup = session.last_setup
	if session.last_given_up:
		screen.note = GIVEN_UP_NOTE % Ui.defeat_text(session.last_result)
	elif session.last_quick:
		screen.note = QUICK_NOTE
	screen.note = (screen.note + " " + session.result_note()).strip_edges()
	open(screen)


## Changes to another sheet.
func show_sheet(index: int) -> void:
	var wanted := posmod(index, sheets.size())
	if bar.current_tab != wanted:
		bar.current_tab = wanted
	_show_sheet()


## The sheet that is shown.
func sheet() -> int:
	return bar.current_tab


## Shows the season as it stands.
func refresh() -> void:
	var season := session.season
	set_heading("Season %d" % season.number)
	_refresh_next()
	_refresh_news()
	var own_division := maxi(season.division_of(season.own_id), 0)
	division.index = own_division
	_show_table()
	strip.show_season(season)
	calendar.show_season(season)
	played.show_matchday(season, season.day - 1, "Played", "No matchday has been played yet.")
	coming.show_matchday(season, season.day, "Next", "The season is over.")
	tree.show_cup(season.cup, season.own_id)
	note.text = session.note()
	note.visible = note.text != ""
	for extra in extras:
		extra.refresh()
	var what := step()
	play.text = STEP_NAMES[what] if what != Step.REVIEW else session.review_name()
	quick.visible = what == Step.PLAY
	Ui.set_enabled(quick, what == Step.PLAY)
	show_hint()
	_link_focus()
	_keep_focus()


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
	if by != 0 and above() == null and bar != null:
		show_sheet(sheet() + by)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel") and above() == null and bar != null:
		var open_sheet := _open_extra()
		if open_sheet != null and open_sheet.cancel():
			get_viewport().set_input_as_handled()
			return
	super(event)


## The names of the sheets stand next to the sign, where there is room.
func _build_bar() -> void:
	bar = TabBar.new()
	for title in SHEET_NAMES:
		bar.add_tab(title)
	bar.clip_tabs = false
	bar.focus_mode = Control.FOCUS_ALL
	bar.anchor_left = 1.0
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sign_holder.add_child(bar)
	bar.tab_changed.connect(_on_tab_changed)


func _build_overview() -> void:
	var sheet_row := Ui.row(20)
	sheet_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sheet_row)
	sheets.append(sheet_row)
	var left := Ui.column(10)
	_left = left
	left.custom_minimum_size.x = 380.0
	sheet_row.add_child(left)

	var card := PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	left.add_child(card)
	var lines := Ui.column(4)
	card.add_child(lines)
	next_caption = Ui.label("", UiTheme.CAPTION)
	next_caption.clip_text = true
	lines.add_child(next_caption)
	lines.add_child(strip)
	next_title = FitLabel.new("", 22)
	lines.add_child(next_title)
	for side in 2:
		var line := Ui.row(10)
		var kit := KitView.new(30.0)
		kit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(kit)
		var texts := Ui.column(0)
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(texts)
		var team_name := FitLabel.new("", 20)
		texts.add_child(team_name)
		var below := Ui.label("", UiTheme.SMALL)
		texts.add_child(below)
		lines.add_child(line)
		next_sides.append([line, kit, team_name, below])
	next_weather = Ui.label("", UiTheme.SMALL)
	lines.add_child(next_weather)
	next_note = Ui.paragraph("", UiTheme.DIM)
	lines.add_child(next_note)

	var board := PanelContainer.new()
	board.theme_type_variation = UiTheme.SLAB
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(board)
	var board_lines := Ui.column(0)
	board.add_child(board_lines)
	_news_caption = Ui.label("", UiTheme.CAPTION)
	board_lines.add_child(_news_caption)
	news = ScrollText.new()
	news.focus_mode = Control.FOCUS_NONE
	news.add_theme_constant_override(&"line_separation", 1)
	news.draw.connect(_fit_news_focus)
	board_lines.add_child(news)

	var standings := PanelContainer.new()
	standings.theme_type_variation = UiTheme.SLAB
	standings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_row.add_child(standings)
	var table_lines := Ui.column(6)
	standings.add_child(table_lines)
	division = UiChooser.new(PackedStringArray(Season.DIVISION_NAMES), 0, 300.0)
	division.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	division.changed.connect(_show_table.unbind(1))
	table_lines.add_child(division)
	table = LeagueTableView.new()
	table_lines.add_child(table)
	note = Ui.label("", UiTheme.SMALL)
	note.clip_text = true
	table_lines.add_child(note)


func _build_matchday() -> void:
	var sheet_row := Ui.row(20)
	sheet_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sheet_row)
	sheets.append(sheet_row)
	for view: MatchdayView in [played, coming]:
		var slab := PanelContainer.new()
		slab.theme_type_variation = UiTheme.SLAB
		slab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slab.add_child(view)
		sheet_row.add_child(slab)


## What comes next for the person's team: the matchday, the two teams in the
## kits they will wear, and who is at home.
func _refresh_next() -> void:
	var season := session.season
	var setup := session.make_setup()
	if season.is_over():
		next_caption.text = Ui.caps("Season %d  ·  all %d played" % [season.number,
				season.matchday_count()])
		next_title.text = "The season is over"
	else:
		next_caption.text = Ui.caps("Season %d  ·  matchday %d of %d" % [season.number,
				season.day + 1, season.matchday_count()])
		next_title.text = season.next_title()
	for side in next_sides:
		(side[0] as Control).visible = setup != null
	next_weather.visible = setup != null
	next_note.visible = setup == null
	if setup == null:
		next_note.text = _no_match_text()
		return
	next_weather.text = Weather.describe(setup.weather, setup.time_at(setup.place(Ui.grounds())))
	var kits := setup.kits()
	for side in 2:
		var team := setup.teams[side]
		var own := team.id == season.own_id
		(next_sides[side][1] as KitView).show_kit(kits[side])
		(next_sides[side][2] as FitLabel).text = team.name
		(next_sides[side][3] as Label).text = "%s  ·  %s  ·  overall %d" % [
				"Home" if side == 0 else "Away", "your team" if own else "computer",
				roundi(team.rating() * 100.0)]


## What to say on a matchday without a match of the person's team.
func _no_match_text() -> String:
	var season := session.season
	if season.is_over():
		var summary := season.summary()
		if season.own_id == "" or summary.is_empty():
			return session.review_note()
		return "%s finished %s in the %s. %s" % [
				season.team_name(season.own_id), Season.ordinal(summary["own_position"]),
				CareerText.division(summary["own_division"]),
				session.review_note()]
	if season.own_id == "":
		return "Nobody has a team in this season: every match gets a quick result."
	if season.next_fixture() != null:
		return "%s have played. The other matches of the matchday are still to come." \
				% season.team_name(season.own_id)
	return "%s are out of the %s and have no match on this matchday. The ties are played " \
			% [season.team_name(season.own_id), season.cup.name] + "without them."


func _refresh_news() -> void:
	var season := session.season
	news.clear()
	news.plain = ""
	var lines: Array[String] = []
	lines.assign(season.news)
	_news_caption.text = Ui.caps("News of matchday %d" % season.day)
	if lines.is_empty():
		_news_caption.text = Ui.caps("News")
		lines = _opening_news()
	for i in lines.size():
		news.push_font_size(UiTheme.SIZE_SMALL)
		news.push_color(UiTheme.CHALK if i == 0 else UiTheme.DUST)
		news.add_text(lines[i])
		news.pop()
		news.pop()
		news.newline()
		if i < lines.size() - 1:
			news.push_font_size(4)
			news.newline()
			news.pop()
		news.plain += lines[i] + "\n"
	news.scroll_to_line(0)


## What there is to say before the first matchday of a season.
func _opening_news() -> Array[String]:
	var season := session.season
	var lines: Array[String] = ["Season %d begins: %d rounds in each division, and the %s." % [
			season.number, season.divisions[0].round_count(), season.cup.name]]
	if season.own_id != "":
		lines.append("%s play in the %s." % [season.team_name(season.own_id),
				season.own_league().name])
	lines.append_array(session.opening_news())
	if not season.history.is_empty():
		var last: Dictionary = season.history[-1]
		lines.append("%s are the champions to beat. %s hold the %s." % [
				season.team_name(last["champions"][0]), season.team_name(last["cup_winner"]),
				season.cup.name])
		var here := maxi(season.division_of(season.own_id), 0)
		var new := PackedStringArray()
		if here + 1 < season.divisions.size():
			new.append("%s have come up" % _names(last["promoted"][here + 1]))
		if here > 0:
			new.append("%s have come down" % _names(last["relegated"][here - 1]))
		lines.append("New in the %s: %s." % [season.divisions[here].name, ", ".join(new)])
	return lines


## "A and B" for a list of ids.
func _names(ids: Array) -> String:
	var names := PackedStringArray()
	for id: String in ids:
		names.append(session.season.team_name(id))
	return " and ".join(names)


## The table of the division the chooser stands on, with the places marked
## that change division at the end.
func _show_table() -> void:
	var season := session.season
	var shown := clampi(division.index, 0, season.divisions.size() - 1)
	table.show_league(season.divisions[shown], season.own_id, Season.going_up(shown),
			Season.going_down(shown))


func _on_tab_changed(_tab: int) -> void:
	if is_inside_tree():
		Ui.play(&"change")
	_show_sheet()


## Shows the sheet the bar stands on and hides the others.
func _show_sheet() -> void:
	for i in sheets.size():
		sheets[i].visible = i == bar.current_tab
	show_hint()
	_link_focus()
	_keep_focus()


## The sheet the session has added that is open, or null.
func _open_extra() -> HubSheet:
	return sheets[sheet()] as HubSheet if sheet() >= 0 else null


## What the keys do. A sheet the session has added may have keys of its own.
## If the season could not be saved, that is said here instead, on every sheet.
func show_hint() -> void:
	var problem := session.problem if session != null else ""
	EditorParts.tell(hint, problem, problem != "")
	if problem != "":
		return
	var open_sheet := _open_extra() if bar != null else null
	if open_sheet != null and open_sheet.hint() != "":
		hint.text = open_sheet.hint()
	else:
		hint.text = HINT_WIDE if size.x >= 1200.0 else HINT_NARROW


## Leads the focus anew through a sheet that shows other lines than before.
func link_sheet() -> void:
	_link_focus()


## Many names stand closer together where there is not much room for them.
func _fit_bar() -> void:
	if bar == null or extras.is_empty():
		return
	var across := 22.0 if size.x >= 1200.0 else 11.0
	for state: StringName in [&"tab_unselected", &"tab_hovered", &"tab_selected"]:
		var box := UiTheme.theme().get_stylebox(state, &"TabBar").duplicate() as StyleBoxFlat
		bar.add_theme_stylebox_override(state, UiTheme.padded(box, across, 9.0))


## If the focus was on something that is gone, it moves to the button that
## leads on.
func _keep_focus() -> void:
	if not is_inside_tree() or above() != null:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or not focused.is_visible_in_tree():
		Ui.focus(first_focus())


func _on_review_closed() -> void:
	refresh()
	show_sheet(Sheet.OVERVIEW)


## The news can be walked into, to read on, only where there is more of it
## than fits.
func _fit_news_focus() -> void:
	var wanted := Control.FOCUS_ALL if news.get_content_height() > news.size.y + 2.0 \
			else Control.FOCUS_NONE
	if wanted == news.focus_mode or (wanted == Control.FOCUS_NONE and news.has_focus()):
		return
	news.focus_mode = wanted
	_link_focus.call_deferred()


## Up and down go from the names of the sheets through what the open sheet
## has to set to the buttons, and round again.
func _link_focus() -> void:
	if bar == null or play == null:
		return
	var on_overview := sheet() == Sheet.OVERVIEW
	var open_sheet := _open_extra()
	var chain: Array[Control] = [bar]
	if on_overview:
		chain.append(division)
	elif open_sheet != null:
		chain.append_array(open_sheet.chain())
	chain.append(play)
	Ui.link_column(chain)
	var buttons: Array[Control] = [leave]
	if quick.visible:
		buttons.append(quick)
	buttons.append(play)
	Ui.link_row(buttons)
	var above_buttons := chain[chain.size() - 2]
	for button: Control in [leave, quick]:
		Ui.link(button, SIDE_TOP, above_buttons)
		Ui.link(button, SIDE_BOTTOM, bar)
	above_buttons.focus_next = above_buttons.get_path_to(leave)
	leave.focus_previous = leave.get_path_to(above_buttons)
	for i in buttons.size() - 1:
		buttons[i].focus_next = buttons[i].get_path_to(buttons[i + 1])
		buttons[i + 1].focus_previous = buttons[i + 1].get_path_to(buttons[i])
	play.focus_next = play.get_path_to(bar)
	bar.focus_previous = bar.get_path_to(play)
	bar.set_focus_neighbor(SIDE_LEFT, ^".")
	bar.set_focus_neighbor(SIDE_RIGHT, ^".")
	if open_sheet != null:
		open_sheet.link(bar, play)
	if on_overview:
		Ui.link(division, SIDE_LEFT, division)
		Ui.link(division, SIDE_RIGHT, division)
		if news.focus_mode == Control.FOCUS_ALL:
			Ui.link(leave, SIDE_TOP, news)
			Ui.link(news, SIDE_BOTTOM, leave)
			Ui.link(news, SIDE_TOP, bar)
			Ui.link(news, SIDE_RIGHT, division)
			Ui.link(news, SIDE_LEFT, news)
