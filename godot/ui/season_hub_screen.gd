# SPDX-License-Identifier: GPL-2.0-or-later
class_name SeasonHubScreen
extends UiScreen
## Where a season is played from, and where one always comes back to. The first
## page is the live one: the person's six on their ground, whom they play next,
## the button to do it, and how they stand. The others are for reading: the
## matchday that was played and the one to come, the table with the news, the cup
## as a tree, and the calendar.
##
## The screen shows a SeasonSession and does everything through it. It does
## not know where the season is kept. A session that has more to show than a
## season adds sheets of its own after these five (see HubSheet).

enum Sheet { OVERVIEW, MATCHDAY, LEAGUE, CUP, CALENDAR }
## What the button that leads on does.
enum Step { PLAY, GO_ON, REVIEW }

const SHEET_NAMES: PackedStringArray = ["Overview", "Matchday", "League", "Cup", "Calendar"]
## How much smaller the name over the page may become to leave room beside it.
const SMALLEST_NAME := 24
const BESIDE_NAME := 22.0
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
var news: ScrollText
var played: MatchdayView
var coming: MatchdayView
var tree: CupTreeView
var calendar: SeasonCalendar
## What the live page says about the next match, from the top: when it is, whom
## it is against, and where, in what weather and how good they are.
var next_caption: Label
var next_name: FitLabel
var next_about: Label
## The formation the person's team plays in, from the next match on.
var formation: UiChooser
var short_table: ShortTable
## What there is to spend, over the page on the right.
var purse: Label

var _news_caption: Label
var _formation_line: Control
## The result that came in while the screen was being built, to be shown as
## soon as it is there.
var _arrived: MatchResult


func _init() -> void:
	super()
	heading = "Season"
	shade = UiBackdrop.Shade.FRONT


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
	played = MatchdayView.new()
	coming = MatchdayView.new()
	tree = CupTreeView.new()
	calendar = SeasonCalendar.new()
	_build_bar()
	_build_overview()
	_build_matchday()
	_build_league()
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


func scene_behind() -> StageShot:
	return session.home_scene() if session != null else null


## The colour of the person's team.
func accent() -> Color:
	var own := session.season.team(session.season.own_id) if session != null else null
	return UiTheme.accent_of(own.shirt, own.shorts) if own != null else super()


func first_focus() -> Control:
	return play if play != null else leave


func back() -> void:
	Ui.play(&"back")
	Ui.go(session.exit_scene if session != null else Ui.SEASON)


func fit() -> void:
	show_hint()
	_fit_bar()
	for extra in extras:
		extra.fit(is_roomy())
	if next_name != null:
		next_name.font_size = 62 if is_roomy() else 46
		next_about.add_theme_font_size_override(&"font_size",
				UiTheme.SIZE_BODY if is_roomy() else UiTheme.SIZE_SMALL + 1)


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


## Makes the person's team play in another formation from now on.
func take_formation(kind: int) -> void:
	session.take_formation(kind as Formation.Kind)
	refresh()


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
	set_heading(season.team_name(season.own_id) if season.own_id != ""
			else "Season %d" % season.number)
	purse.text = session.purse()
	_refresh_next()
	_refresh_news()
	var own_division := maxi(season.division_of(season.own_id), 0)
	division.index = own_division
	_show_table()
	short_table.show_lines(_own_table())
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
	_fit_bar()
	update_scene()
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


## The names of the sheets stand beside that of the team, and at the end of the
## line what there is to spend.
func _build_bar() -> void:
	bar = TabBar.new()
	for title in SHEET_NAMES:
		bar.add_tab(title)
	bar.clip_tabs = false
	bar.focus_mode = Control.FOCUS_ALL
	bar.anchor_top = 0.5
	bar.anchor_bottom = 0.5
	bar.grow_vertical = Control.GROW_DIRECTION_BOTH
	_sign_holder.add_child(bar)
	bar.tab_changed.connect(_on_tab_changed)
	purse = Ui.label("", UiTheme.HEADING)
	EditorParts.put_beside_sign(_sign_holder, purse)
	purse.offset_bottom = 0.0
	_sign.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	for label: Label in [_sign, purse]:
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _build_overview() -> void:
	var live := Control.new()
	live.size_flags_vertical = Control.SIZE_EXPAND_FILL
	live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(live)
	sheets.append(live)
	live.add_child(LineUpNames.new())
	var next := Ui.column(0)
	next.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	next.anchor_right = 0.62
	next.offset_right = -20.0
	next.grow_vertical = Control.GROW_DIRECTION_BEGIN
	live.add_child(next)
	next_caption = Ui.label("", UiTheme.CAPTION)
	next_caption.clip_text = true
	next.add_child(next_caption)
	next_name = FitLabel.new("", 62)
	next.add_child(next_name)
	next_about = Ui.paragraph("")
	next.add_child(next_about)
	_formation_line = Ui.row(10)
	next.add_child(_formation_line)
	_formation_line.add_child(Ui.label("Your formation", UiTheme.CAPTION))
	formation = UiChooser.new(Formation.NAMES, 0, 190.0)
	formation.custom_minimum_size.y = 34.0
	formation.changed.connect(take_formation)
	_formation_line.add_child(formation)
	short_table = ShortTable.new()
	short_table.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	short_table.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	short_table.grow_vertical = Control.GROW_DIRECTION_BEGIN
	live.add_child(short_table)


## The news on the left, and on the right the table of any division.
func _build_league() -> void:
	var sheet_row := Ui.row(20)
	sheet_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sheet_row)
	sheets.append(sheet_row)
	var board := PanelContainer.new()
	board.theme_type_variation = UiTheme.SLAB
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.size_flags_stretch_ratio = 0.62
	sheet_row.add_child(board)
	var board_lines := Ui.column(6)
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


## What comes next for the person's team: the matchday, whom they play, where
## and when, and how good the two are.
func _refresh_next() -> void:
	var season := session.season
	var setup := session.make_setup()
	_formation_line.visible = setup != null
	next_caption.text = "Season %d" % season.number
	if not season.is_over():
		next_caption.text += "  ·  %s" % season.next_title()
	if setup == null:
		next_name.text = "The season is over" if season.is_over() else "No match today"
		next_about.text = _no_match_text()
		return
	var own := 0 if setup.teams[0].id == season.own_id else 1
	formation.index = setup.teams[own].formation
	var ground := setup.place(Ui.grounds())
	next_name.text = setup.teams[1 - own].name
	next_about.text = "%s, %s. They are overall %d, you %d." % [
			"At home" if own == 0 else "Away at %s" % ground.name,
			Weather.in_words(setup.weather, setup.time_at(ground)),
			roundi(setup.teams[1 - own].rating() * 100.0),
			roundi(setup.teams[own].rating() * 100.0)]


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
	_news_caption.text = "News of matchday %d" % season.day
	if lines.is_empty():
		_news_caption.text = "News"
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


## The table of the division the person's team plays in.
func _own_table() -> Array[Dictionary]:
	var season := session.season
	return LeagueTableView.lines_of(season.divisions[maxi(season.division_of(season.own_id), 0)],
			season.own_id)


func _on_tab_changed(_tab: int) -> void:
	if is_inside_tree():
		Ui.play(&"change")
	_show_sheet()


## Shows the sheet the bar stands on and hides the others.
func _show_sheet() -> void:
	for i in sheets.size():
		sheets[i].visible = i == bar.current_tab
	backdrop.shade = UiBackdrop.Shade.FRONT if sheet() == Sheet.OVERVIEW \
			else UiBackdrop.Shade.CALM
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


## Puts the names of the sheets beside that of the team, closer together and
## the name smaller where there is not much room.
func _fit_bar() -> void:
	if bar == null:
		return
	var wide := size.x >= 1200.0
	var across := UiTheme.TAB_ACROSS if wide else 9.0
	bar.add_theme_font_size_override(&"font_size",
			UiTheme.SIZE_BUTTON if wide else UiTheme.SIZE_BODY)
	purse.add_theme_font_size_override(&"font_size",
			UiTheme.SIZE_HEADING if wide else UiTheme.SIZE_BUTTON)
	for state: StringName in [&"tab_unselected", &"tab_hovered", &"tab_selected"]:
		var box := UiTheme.theme().get_stylebox(state, &"TabBar").duplicate() as StyleBoxFlat
		bar.add_theme_stylebox_override(state, UiTheme.padded(box, across, 8.0))
	var font := UiTheme.heading_font()
	var room := size.x - 2.0 * maxf(MARGIN.x, (size.x - WIDEST) * 0.5) \
			- bar.get_combined_minimum_size().x - purse.get_combined_minimum_size().x \
			- BESIDE_NAME * 2.0
	var letters := maxi(UiDraw.fitted_size(font, heading, room, UiTheme.SIZE_TITLE), SMALLEST_NAME)
	_sign.add_theme_font_size_override(&"font_size", letters)
	_sign_holder.custom_minimum_size.y = bar.get_combined_minimum_size().y
	bar.offset_left = UiDraw.width_of(font, heading, letters) + BESIDE_NAME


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
	var on_league := sheet() == Sheet.LEAGUE
	var open_sheet := _open_extra()
	var chain: Array[Control] = [bar]
	if on_league:
		chain.append(division)
	elif open_sheet != null:
		chain.append_array(open_sheet.chain())
	elif sheet() == Sheet.OVERVIEW and _formation_line.visible:
		chain.append(formation)
		Ui.link(formation, SIDE_LEFT, formation)
		Ui.link(formation, SIDE_RIGHT, formation)
	chain.append(play)
	Ui.link_column(chain)
	var above_buttons := chain[chain.size() - 2]
	for button in link_footer(above_buttons, bar):
		if button != play:
			Ui.link(button, SIDE_TOP, above_buttons)
			Ui.link(button, SIDE_BOTTOM, bar)
	bar.set_focus_neighbor(SIDE_LEFT, ^".")
	bar.set_focus_neighbor(SIDE_RIGHT, ^".")
	if open_sheet != null:
		open_sheet.link(bar, play)
	if on_league:
		Ui.link(division, SIDE_LEFT, division)
		Ui.link(division, SIDE_RIGHT, division)
		if news.focus_mode == Control.FOCUS_ALL:
			Ui.link(leave, SIDE_TOP, news)
			Ui.link(news, SIDE_BOTTOM, leave)
			Ui.link(news, SIDE_TOP, bar)
			Ui.link(news, SIDE_RIGHT, division)
			Ui.link(news, SIDE_LEFT, news)
