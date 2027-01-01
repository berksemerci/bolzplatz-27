# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiTheme
extends RefCounted
## The look of the interface: its colours, its sizes and the Theme made from
## them. Words stand directly on the live scene behind the menus, in warm white
## on the ink of a late evening; plates are plain and quiet. One loud colour, the
## accent, is kept for whatever has the focus. In a career it is the colour of
## the person's own team.
##
## Everything but the letters is made here in code. The letters are the game's
## own, see art/fonts.

## Behind everything, and the text on the accent.
const TAR := Color("101723")
## The shade over the scene.
const ASPHALT := Color("17202e")
## Raised a little: buttons, cards, rows.
const KERB := Color("283346")
## Steel: edges, tracks, what cannot be used.
const FENCE := Color("66748a")
## Text and lines.
const CHALK := Color("fff8ec")
## Rubbed thin: text that matters less.
const DUST := Color("c9c6bf")
## What a button or a line of a form stands on: light enough to be seen on any
## shade, and the scene shows through a little.
const PLATE := Color(0.235, 0.294, 0.392, 0.72)
## The accent where no team gives it another one: a low sun.
const EMBER := Color("ff8a58")
## Red cards, and whatever cannot be undone.
const BRICK := Color("ff6b7a")
## The green of a painted court: what went well.
const COURT := Color("52d69c")

const SIZE_SMALL := 16
const SIZE_BODY := 20
const SIZE_BUTTON := 24
const SIZE_HEADING := 32
const SIZE_TITLE := 46
const SIZE_SCORE := 104

const BODY_FONT := "res://art/fonts/bolzplatz_text.ttf"
const HEADING_FONT := "res://art/fonts/bolzplatz_heading.ttf"

## The room on both sides of the name of a sheet.
const TAB_ACROSS := 16.0
## How round the corners of a plate are.
const CUT := 3
## An accent is never darker than this (its luminance), so that it stands out
## from the shade and ink can be read on it.
const DARKEST_ACCENT := 0.26

## Kinds of label, for `theme_type_variation`.
const DIM := &"LabelDim"
const SMALL := &"LabelSmall"
const CAPTION := &"LabelCaption"
const STRONG := &"LabelStrong"
const HEADING := &"Heading"
const TITLE := &"Title"
const SCORE := &"Score"
const ON_SIGN := &"LabelOnSign"
## Kinds of button.
const MENU_ENTRY := &"MenuEntry"
const PRIMARY := &"ButtonPrimary"
const DANGER := &"ButtonDanger"
## A word without a plate, in a line of small things to do.
const WORD := &"ButtonWord"
## A lower button with smaller letters, for a line of a long list.
const SLIM := &"ButtonSlim"
## Kinds of panel.
const CARD := &"Card"
const SIGN := &"Sign"
const SLAB := &"Slab"
const ROW := &"Row"
const ROW_FOCUS := &"RowFocus"
const ROW_OFF := &"RowOff"

## The loud one. It marks the focus and little else.
static var accent := EMBER

static var _theme: Theme
static var _body: FontVariation
static var _heading: FontVariation


## The theme, made once.
static func theme() -> Theme:
	if _theme == null:
		_theme = build()
	return _theme


## Takes another accent. Returns true if that changes the theme, which then has
## to be laid over the engine's again (see UiHost).
static func take_accent(colour: Color) -> bool:
	if colour == accent:
		return false
	accent = colour
	_theme = null
	return true


## The accent a team gives the menus: its shirt, or its shorts if the shirt has
## no colour of its own, light enough to be seen on ink.
static func accent_of(shirt: Color, shorts: Color) -> Color:
	for cloth: Color in [shirt, shorts]:
		if cloth.s < 0.25 or cloth.v < 0.2:
			continue
		var found := Color(cloth, 1.0)
		while luminance(found) < DARKEST_ACCENT:
			found = found.lerp(Color.WHITE, 0.06)
		return found
	return EMBER


## How light a colour is to the eye, from 0 to 1.
static func luminance(colour: Color) -> float:
	var linear := colour.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


## The font of running text.
static func body_font() -> Font:
	if _body == null:
		_body = _with_spare(BODY_FONT)
	return _body


## The font of headings, buttons and numbers.
static func heading_font() -> Font:
	if _heading == null:
		_heading = _with_spare(HEADING_FONT)
	return _heading


## One of the game's own fonts. What it has no letter for, as in a name from
## another alphabet, comes from the font built into the engine.
static func _with_spare(path: String) -> FontVariation:
	var font := FontVariation.new()
	if ResourceLoader.exists(path):
		font.base_font = load(path)
		font.fallbacks = [ThemeDB.fallback_font]
	else:
		font.base_font = ThemeDB.fallback_font
	return font


## A flat plate.
static func plate(fill: Color, cut := CUT, border := 0, edge := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(cut)
	box.set_border_width_all(border)
	box.border_color = edge
	return box


## The same plate with room for what stands on it.
static func padded(box: StyleBoxFlat, across: float, down: float) -> StyleBoxFlat:
	box.content_margin_left = across
	box.content_margin_right = across
	box.content_margin_top = down
	box.content_margin_bottom = down
	return box


## A frame without a middle, drawn around what has the focus.
static func frame(colour: Color, width := 3, cut := CUT, grow := 0.0) -> StyleBoxFlat:
	var box := plate(Color.TRANSPARENT, cut, width, colour)
	box.draw_center = false
	box.set_expand_margin_all(grow)
	return box


## A small picture drawn from a few SVG shapes. It stays sharp at any scale.
static func icon(width: int, height: int, shapes: String) -> Texture2D:
	return DPITexture.create_from_string(
			"<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" "
			% [width, height] + "viewBox=\"0 0 %d %d\">%s</svg>" % [width, height, shapes])


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = body_font()
	theme.default_font_size = SIZE_BODY
	_labels(theme)
	_buttons(theme)
	_toggles(theme)
	_panels(theme)
	_fields(theme)
	_sliders_and_bars(theme)
	_tabs(theme)
	_popups(theme)
	return theme


static func _labels(theme: Theme) -> void:
	theme.set_color(&"font_color", &"Label", CHALK)
	theme.set_constant(&"line_spacing", &"Label", 4)
	_label(theme, DIM, body_font(), SIZE_BODY, DUST)
	_label(theme, SMALL, body_font(), SIZE_SMALL, DUST)
	_label(theme, CAPTION, heading_font(), SIZE_BODY, DUST)
	_label(theme, STRONG, heading_font(), SIZE_BODY, CHALK)
	_label(theme, HEADING, heading_font(), SIZE_HEADING, CHALK)
	_label(theme, TITLE, heading_font(), SIZE_TITLE, CHALK)
	_label(theme, SCORE, heading_font(), SIZE_SCORE, CHALK)
	_label(theme, ON_SIGN, heading_font(), SIZE_TITLE, CHALK)
	theme.set_color(&"default_color", &"RichTextLabel", CHALK)
	theme.set_color(&"selection_color", &"RichTextLabel", Color(accent, 0.35))
	theme.set_font(&"normal_font", &"RichTextLabel", body_font())
	theme.set_font(&"bold_font", &"RichTextLabel", heading_font())
	theme.set_font_size(&"normal_font_size", &"RichTextLabel", SIZE_BODY)
	theme.set_font_size(&"bold_font_size", &"RichTextLabel", SIZE_BODY)
	theme.set_constant(&"line_separation", &"RichTextLabel", 4)
	var inset := StyleBoxEmpty.new()
	inset.set_content_margin_all(10.0)
	theme.set_stylebox(&"normal", &"RichTextLabel", inset)
	theme.set_stylebox(&"focus", &"RichTextLabel", frame(accent, 3, 0))


static func _label(theme: Theme, kind: StringName, font: Font, size: int, colour: Color) -> void:
	theme.set_type_variation(kind, &"Label")
	theme.set_font(&"font", kind, font)
	theme.set_font_size(&"font_size", kind, size)
	theme.set_color(&"font_color", kind, colour)


static func _buttons(theme: Theme) -> void:
	for kind: StringName in [&"Button", &"OptionButton", &"MenuButton"]:
		_button(theme, kind, PLATE, CHALK, SIZE_BUTTON, 20.0, 8.0)
	_button_kind(theme, MENU_ENTRY, Color.TRANSPARENT, CHALK, SIZE_HEADING, 0.0, 0.0)
	_button_kind(theme, WORD, Color.TRANSPARENT, CHALK, SIZE_BUTTON, 12.0, 6.0)
	for state: StringName in [&"normal", &"hover", &"focus", &"pressed", &"hover_pressed"]:
		theme.set_stylebox(state, MENU_ENTRY, StyleBoxEmpty.new())
	for state: String in ["hover", "focus", "pressed", "hover_pressed"]:
		theme.set_color("font_%s_color" % state, MENU_ENTRY, Color.WHITE)
	_button_kind(theme, PRIMARY, CHALK, TAR, SIZE_BUTTON, 28.0, 8.0)
	_button_kind(theme, DANGER, PLATE, BRICK, SIZE_BUTTON, 20.0, 8.0)
	_button_kind(theme, SLIM, PLATE, CHALK, SIZE_BODY, 12.0, 4.0)
	theme.set_icon(&"arrow", &"OptionButton", icon(16, 16,
			"<path d=\"M2 5 L8 11 L14 5\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3\"/>"))
	theme.set_constant(&"arrow_margin", &"OptionButton", 14)
	theme.set_constant(&"modulate_arrow", &"OptionButton", 1)
	theme.set_stylebox(&"focus", &"LinkButton", frame(accent, 3, 0, 3.0))
	theme.set_color(&"font_color", &"LinkButton", accent)
	theme.set_color(&"font_hover_color", &"LinkButton", CHALK)
	theme.set_color(&"font_focus_color", &"LinkButton", CHALK)
	theme.set_color(&"font_pressed_color", &"LinkButton", accent.darkened(0.2))


static func _button_kind(theme: Theme, kind: StringName, fill: Color, text: Color, size: int,
		across: float, down: float) -> void:
	theme.set_type_variation(kind, &"Button")
	_button(theme, kind, fill, text, size, across, down)


## A button is a plain plate. With the focus it takes the accent all over, so
## that only one thing on the screen has it; under the mouse it is pale, and
## while it is held down chalk.
static func _button(theme: Theme, kind: StringName, fill: Color, text: Color, size: int,
		across: float, down: float) -> void:
	var lit := padded(plate(accent), across, down)
	var held := padded(plate(CHALK), across, down)
	theme.set_stylebox(&"normal", kind, padded(plate(fill), across, down))
	theme.set_stylebox(&"hover", kind, padded(plate(DUST), across, down))
	theme.set_stylebox(&"focus", kind, lit)
	theme.set_stylebox(&"pressed", kind, held)
	theme.set_stylebox(&"hover_pressed", kind, held)
	theme.set_stylebox(&"disabled", kind, padded(plate(Color(KERB, 0.3)), across, down))
	for mirrored: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		theme.set_stylebox(mirrored + "_mirrored", kind, theme.get_stylebox(mirrored, kind))
	theme.set_font(&"font", kind, heading_font())
	theme.set_font_size(&"font_size", kind, size)
	theme.set_color(&"font_color", kind, text)
	theme.set_color(&"icon_normal_color", kind, text)
	for state: String in ["hover", "focus", "pressed", "hover_pressed"]:
		theme.set_color("font_%s_color" % state, kind, TAR)
		theme.set_color("icon_%s_color" % state, kind, TAR)
	theme.set_color(&"font_disabled_color", kind, FENCE)
	theme.set_color(&"icon_disabled_color", kind, FENCE)
	theme.set_constant(&"h_separation", kind, 10)


static func _toggles(theme: Theme) -> void:
	var chalk := "#" + CHALK.to_html(false)
	var tar := "#" + TAR.to_html(false)
	var fence := "#" + FENCE.to_html(false)
	var signal_colour := "#" + accent.to_html(false)
	var track := "<rect x=\"1\" y=\"3\" width=\"58\" height=\"28\" rx=\"14\" fill=\"%s\" " \
			+ "stroke=\"%s\" stroke-width=\"2\"/><circle cx=\"%s\" cy=\"17\" r=\"10\" fill=\"%s\"/>"
	var knob_off := "15"
	var knob_on := "45"
	var switch_on := icon(60, 34, track % [signal_colour, signal_colour, knob_on, tar])
	var switch_off := icon(60, 34, track % [tar, fence, knob_off, "#" + DUST.to_html(false)])
	var switch_on_dull := icon(60, 34, track % [fence, fence, knob_on, tar])
	var switch_off_dull := icon(60, 34, track % [tar, fence, knob_off, fence])
	var box := "<rect x=\"1\" y=\"1\" width=\"24\" height=\"24\" rx=\"4\" fill=\"%s\" " \
			+ "stroke=\"%s\" stroke-width=\"2\"/>"
	var tick := "<path d=\"M6 13 L11 18 L20 7\" fill=\"none\" stroke=\"%s\" stroke-width=\"4\"/>"
	var dot := "<circle cx=\"13\" cy=\"13\" r=\"6\" fill=\"%s\"/>"
	var checked := icon(26, 26, box % [signal_colour, signal_colour] + tick % tar)
	var unchecked := icon(26, 26, box % [tar, fence])
	var checked_dull := icon(26, 26, box % [fence, fence] + tick % tar)
	var radio_checked := icon(26, 26, box % [tar, signal_colour] + dot % signal_colour)
	var radio_checked_dull := icon(26, 26, box % [tar, fence] + dot % fence)
	for kind: StringName in [&"CheckButton", &"CheckBox"]:
		var room := StyleBoxEmpty.new()
		room.set_content_margin_all(6.0)
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			theme.set_stylebox(state, kind, room)
		theme.set_stylebox(&"focus", kind, frame(accent, 3, 6, 1.0))
		theme.set_font(&"font", kind, body_font())
		theme.set_font_size(&"font_size", kind, SIZE_BODY)
		for state: String in ["", "hover_", "pressed_", "hover_pressed_", "focus_"]:
			theme.set_color("font_%scolor" % state, kind, CHALK)
		theme.set_color(&"font_disabled_color", kind, FENCE.lightened(0.15))
		theme.set_constant(&"h_separation", kind, 12)
	for suffix: String in ["", "_mirrored"]:
		theme.set_icon("checked" + suffix, &"CheckButton", switch_on)
		theme.set_icon("unchecked" + suffix, &"CheckButton", switch_off)
		theme.set_icon("checked_disabled" + suffix, &"CheckButton", switch_on_dull)
		theme.set_icon("unchecked_disabled" + suffix, &"CheckButton", switch_off_dull)
	for kind: StringName in [&"CheckBox", &"PopupMenu"]:
		theme.set_icon(&"checked", kind, checked)
		theme.set_icon(&"unchecked", kind, unchecked)
		theme.set_icon(&"checked_disabled", kind, checked_dull)
		theme.set_icon(&"unchecked_disabled", kind, unchecked)
		theme.set_icon(&"radio_checked", kind, radio_checked)
		theme.set_icon(&"radio_unchecked", kind, unchecked)
		theme.set_icon(&"radio_checked_disabled", kind, radio_checked_dull)
		theme.set_icon(&"radio_unchecked_disabled", kind, unchecked)
	theme.set_icon(&"submenu", &"PopupMenu", icon(16, 16,
			"<path d=\"M5 2 L11 8 L5 14\" fill=\"none\" stroke=\"%s\" stroke-width=\"3\"/>" % chalk))


static func _panels(theme: Theme) -> void:
	var card := padded(plate(Color(TAR, 0.6), 4), 20.0, 16.0)
	theme.set_stylebox(&"panel", &"Panel", card)
	theme.set_stylebox(&"panel", &"PanelContainer", card)
	_panel(theme, CARD, card)
	_panel(theme, SIGN, StyleBoxEmpty.new())
	_panel(theme, SLAB, padded(plate(Color(TAR, 0.45), 4), 20.0, 14.0))
	_panel(theme, ROW, padded(plate(PLATE), 18.0, 4.0))
	var lit := padded(plate(KERB.lightened(0.05)), 18.0, 4.0)
	lit.border_width_left = 7
	lit.border_color = accent
	_panel(theme, ROW_FOCUS, lit)
	_panel(theme, ROW_OFF, padded(plate(Color(KERB, 0.3)), 18.0, 4.0))
	var line := StyleBoxLine.new()
	line.color = Color(CHALK, 0.22)
	line.thickness = 2
	theme.set_stylebox(&"separator", &"HSeparator", line)
	theme.set_constant(&"separation", &"HSeparator", 12)
	var upright := line.duplicate() as StyleBoxLine
	upright.vertical = true
	theme.set_stylebox(&"separator", &"VSeparator", upright)
	theme.set_constant(&"separation", &"VSeparator", 12)
	theme.set_stylebox(&"panel", &"TooltipPanel", padded(plate(CHALK), 10.0, 6.0))
	theme.set_color(&"font_color", &"TooltipLabel", TAR)
	theme.set_font(&"font", &"TooltipLabel", body_font())
	theme.set_font_size(&"font_size", &"TooltipLabel", SIZE_SMALL)


static func _panel(theme: Theme, kind: StringName, box: StyleBox) -> void:
	theme.set_type_variation(kind, &"PanelContainer")
	theme.set_stylebox(&"panel", kind, box)


static func _fields(theme: Theme) -> void:
	for kind: StringName in [&"LineEdit", &"TextEdit"]:
		theme.set_stylebox(&"normal", kind,
				padded(plate(Color(TAR, 0.85), CUT, 2, FENCE), 14.0, 9.0))
		theme.set_stylebox(&"read_only", kind,
				padded(plate(Color(TAR, 0.5), CUT, 2, Color(FENCE, 0.4)), 14.0, 9.0))
		theme.set_stylebox(&"focus", kind, frame(accent, 3))
		theme.set_font(&"font", kind, body_font())
		theme.set_font_size(&"font_size", kind, SIZE_BODY)
		theme.set_color(&"font_color", kind, CHALK)
		theme.set_color(&"font_selected_color", kind, TAR)
		theme.set_color(&"font_placeholder_color", kind, FENCE.lightened(0.2))
		theme.set_color(&"selection_color", kind, accent)
		theme.set_color(&"caret_color", kind, accent)
	theme.set_color(&"font_uneditable_color", &"LineEdit", DUST)
	theme.set_color(&"font_readonly_color", &"TextEdit", DUST)
	theme.set_color(&"clear_button_color", &"LineEdit", DUST)
	theme.set_color(&"clear_button_color_pressed", &"LineEdit", accent)
	theme.set_constant(&"caret_width", &"LineEdit", 2)
	theme.set_icon(&"clear", &"LineEdit", icon(16, 16,
			"<path d=\"M3 3 L13 13 M13 3 L3 13\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3\"/>"))


static func _sliders_and_bars(theme: Theme) -> void:
	var track := plate(Color(FENCE, 0.5))
	track.content_margin_top = 6.0
	track.content_margin_bottom = 6.0
	track.content_margin_left = 6.0
	track.content_margin_right = 6.0
	var chalk := "#" + CHALK.to_html(false)
	var grabber := "<circle cx=\"12\" cy=\"12\" r=\"10\" fill=\"%s\" stroke=\"%s\" " \
			+ "stroke-width=\"3\"/>"
	var tar := "#" + TAR.to_html(false)
	for kind: StringName in [&"HSlider", &"VSlider"]:
		theme.set_stylebox(&"slider", kind, track)
		theme.set_stylebox(&"grabber_area", kind, plate(DUST))
		theme.set_stylebox(&"grabber_area_highlight", kind, plate(accent))
		theme.set_icon(&"grabber", kind, icon(24, 24, grabber % [chalk, tar]))
		theme.set_icon(&"grabber_highlight", kind,
				icon(24, 24, grabber % ["#" + accent.to_html(false), tar]))
		theme.set_icon(&"grabber_disabled", kind,
				icon(24, 24, grabber % ["#" + FENCE.to_html(false), tar]))
		theme.set_icon(&"tick", kind, icon(4, 8, "<rect width=\"4\" height=\"8\" fill=\"%s\"/>"
				% chalk))
	theme.set_stylebox(&"background", &"ProgressBar", plate(Color(FENCE, 0.4)))
	theme.set_stylebox(&"fill", &"ProgressBar", plate(accent))
	theme.set_color(&"font_color", &"ProgressBar", CHALK)
	theme.set_color(&"font_outline_color", &"ProgressBar", TAR)
	theme.set_constant(&"outline_size", &"ProgressBar", 5)
	theme.set_font(&"font", &"ProgressBar", heading_font())
	theme.set_font_size(&"font_size", &"ProgressBar", SIZE_SMALL)
	for kind: StringName in [&"VScrollBar", &"HScrollBar"]:
		var groove := StyleBoxFlat.new()
		groove.bg_color = Color(TAR, 0.7)
		groove.set_content_margin_all(6.0)
		var groove_lit := groove.duplicate() as StyleBoxFlat
		groove_lit.set_border_width_all(2)
		groove_lit.border_color = accent
		theme.set_stylebox(&"scroll", kind, groove)
		theme.set_stylebox(&"scroll_focus", kind, groove_lit)
		theme.set_stylebox(&"grabber", kind, plate(FENCE))
		theme.set_stylebox(&"grabber_highlight", kind, plate(DUST))
		theme.set_stylebox(&"grabber_pressed", kind, plate(accent))
	theme.set_stylebox(&"focus", &"ScrollContainer", frame(accent, 3, 0, 4.0))


static func _tabs(theme: Theme) -> void:
	# The names of the sheets are words with a line under the one that is open.
	var idle := padded(plate(Color.TRANSPARENT, 0), TAB_ACROSS, 8.0)
	var hovered := padded(plate(Color.TRANSPARENT, 0), TAB_ACROSS, 8.0)
	hovered.border_width_bottom = 4
	hovered.border_color = Color(DUST, 0.6)
	var chosen := padded(plate(Color.TRANSPARENT, 0), TAB_ACROSS, 8.0)
	chosen.border_width_bottom = 4
	chosen.border_color = accent
	for kind: StringName in [&"TabContainer", &"TabBar"]:
		theme.set_stylebox(&"tab_unselected", kind, idle)
		theme.set_stylebox(&"tab_hovered", kind, hovered)
		theme.set_stylebox(&"tab_selected", kind, chosen)
		theme.set_stylebox(&"tab_disabled", kind, idle)
		theme.set_stylebox(&"tab_focus", kind, frame(accent, 3))
		theme.set_font(&"font", kind, heading_font())
		theme.set_font_size(&"font_size", kind, SIZE_BUTTON)
		theme.set_color(&"font_selected_color", kind, CHALK)
		theme.set_color(&"font_hovered_color", kind, CHALK)
		theme.set_color(&"font_unselected_color", kind, DUST)
		theme.set_color(&"font_disabled_color", kind, FENCE)
	theme.set_constant(&"h_separation", &"TabBar", 0)
	theme.set_constant(&"side_margin", &"TabContainer", 0)
	theme.set_stylebox(&"tabbar_background", &"TabContainer", StyleBoxEmpty.new())
	var page := padded(plate(Color(TAR, 0.45), 4), 22.0, 18.0)
	theme.set_stylebox(&"panel", &"TabContainer", page)


static func _popups(theme: Theme) -> void:
	var sheet := padded(plate(KERB), 6.0, 6.0)
	theme.set_stylebox(&"panel", &"PopupMenu", sheet)
	theme.set_stylebox(&"panel", &"PopupPanel", sheet)
	var lit := StyleBoxFlat.new()
	lit.bg_color = accent
	theme.set_stylebox(&"hover", &"PopupMenu", lit)
	var line := StyleBoxLine.new()
	line.color = Color(CHALK, 0.22)
	line.thickness = 2
	theme.set_stylebox(&"separator", &"PopupMenu", line)
	theme.set_font(&"font", &"PopupMenu", body_font())
	theme.set_font_size(&"font_size", &"PopupMenu", SIZE_BODY)
	theme.set_color(&"font_color", &"PopupMenu", CHALK)
	theme.set_color(&"font_hover_color", &"PopupMenu", TAR)
	theme.set_color(&"font_disabled_color", &"PopupMenu", FENCE.lightened(0.15))
	theme.set_color(&"font_separator_color", &"PopupMenu", DUST)
	theme.set_color(&"font_accelerator_color", &"PopupMenu", DUST)
	theme.set_constant(&"v_separation", &"PopupMenu", 10)
	theme.set_constant(&"h_separation", &"PopupMenu", 10)
	theme.set_constant(&"item_start_padding", &"PopupMenu", 12)
	theme.set_constant(&"item_end_padding", &"PopupMenu", 12)
