# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiTheme
extends RefCounted
## The look of the interface: its colours, its sizes and the Theme made from
## them. A court between houses at night: asphalt, chalk, and one yellow that
## is kept for whatever has the focus.
##
## Everything is made here in code; nothing is read from a file. The engine's
## own font is used, heavier and wider apart for headings. Shapes are plates
## with two corners cut off, like the letters of the logo.

## Behind everything, and the text on yellow.
const TAR := Color("14161a")
## The ground the screens stand on.
const ASPHALT := Color("1d2026")
## Raised a little: buttons, cards, rows.
const KERB := Color("2c3038")
## Steel: edges, tracks, what cannot be used.
const FENCE := Color("5f6672")
## Text and lines.
const CHALK := Color("f4f1e8")
## Chalk rubbed thin: text that matters less.
const DUST := Color("b7b3a8")
## The loud one. It marks the focus and little else.
const SIGNAL := Color("ffcf1a")
const SIGNAL_DEEP := Color("d9a800")
## Red cards, and whatever cannot be undone.
const BRICK := Color("e5533b")
## The green of a painted court: what went well.
const COURT := Color("3fb984")

const SIZE_SMALL := 15
const SIZE_BODY := 19
const SIZE_BUTTON := 21
const SIZE_HEADING := 28
const SIZE_TITLE := 40
const SIZE_SCORE := 92

## How much is cut off the corners of a plate.
const CUT := 10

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
## A lower button with smaller letters, for a line of a long list.
const SLIM := &"ButtonSlim"
## Kinds of panel.
const CARD := &"Card"
const SIGN := &"Sign"
const SLAB := &"Slab"
const ROW := &"Row"
const ROW_FOCUS := &"RowFocus"
const ROW_OFF := &"RowOff"

static var _theme: Theme
static var _body: FontVariation
static var _heading: FontVariation


## The theme, made once.
static func theme() -> Theme:
	if _theme == null:
		_theme = build()
	return _theme


## The font of running text.
static func body_font() -> Font:
	if _body == null:
		_body = FontVariation.new()
		_body.base_font = ThemeDB.fallback_font
	return _body


## The font of headings, buttons and numbers: the same letters, heavier and
## set a little apart.
static func heading_font() -> Font:
	if _heading == null:
		_heading = FontVariation.new()
		_heading.base_font = ThemeDB.fallback_font
		_heading.variation_embolden = 0.7
		_heading.spacing_glyph = 1
	return _heading


## A flat plate with its top left and bottom right corners cut off.
static func plate(fill: Color, cut := CUT, border := 0, edge := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.corner_radius_top_left = cut
	box.corner_radius_bottom_right = cut
	box.corner_detail = 1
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
	_label(theme, CAPTION, heading_font(), SIZE_SMALL, DUST)
	_label(theme, STRONG, heading_font(), SIZE_BODY, CHALK)
	_label(theme, HEADING, heading_font(), SIZE_HEADING, CHALK)
	_label(theme, TITLE, heading_font(), SIZE_TITLE, CHALK)
	_label(theme, SCORE, heading_font(), SIZE_SCORE, CHALK)
	_label(theme, ON_SIGN, heading_font(), SIZE_HEADING, TAR)
	theme.set_color(&"default_color", &"RichTextLabel", CHALK)
	theme.set_color(&"selection_color", &"RichTextLabel", Color(SIGNAL, 0.35))
	theme.set_font(&"normal_font", &"RichTextLabel", body_font())
	theme.set_font(&"bold_font", &"RichTextLabel", heading_font())
	theme.set_font_size(&"normal_font_size", &"RichTextLabel", SIZE_BODY)
	theme.set_font_size(&"bold_font_size", &"RichTextLabel", SIZE_BODY)
	theme.set_constant(&"line_separation", &"RichTextLabel", 4)
	var inset := StyleBoxEmpty.new()
	inset.set_content_margin_all(10.0)
	theme.set_stylebox(&"normal", &"RichTextLabel", inset)
	theme.set_stylebox(&"focus", &"RichTextLabel", frame(SIGNAL, 3, 0))


static func _label(theme: Theme, kind: StringName, font: Font, size: int, colour: Color) -> void:
	theme.set_type_variation(kind, &"Label")
	theme.set_font(&"font", kind, font)
	theme.set_font_size(&"font_size", kind, size)
	theme.set_color(&"font_color", kind, colour)


static func _buttons(theme: Theme) -> void:
	for kind: StringName in [&"Button", &"OptionButton", &"MenuButton"]:
		_button(theme, kind, KERB, Color(FENCE, 0.55), CHALK, SIZE_BUTTON, 22.0, 10.0)
	_button_kind(theme, MENU_ENTRY, Color(KERB, 0.0), Color(KERB, 0.0), CHALK, SIZE_HEADING,
			20.0, 7.0)
	_button_kind(theme, PRIMARY, CHALK, CHALK, TAR, SIZE_BUTTON, 30.0, 10.0)
	_button_kind(theme, DANGER, KERB, Color(BRICK, 0.8), BRICK.lightened(0.25), SIZE_BUTTON,
			22.0, 10.0)
	_button_kind(theme, SLIM, KERB, Color(FENCE, 0.55), CHALK, SIZE_BODY, 14.0, 5.0)
	theme.set_icon(&"arrow", &"OptionButton", icon(16, 16,
			"<path d=\"M2 5 L8 11 L14 5\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3\"/>"))
	theme.set_constant(&"arrow_margin", &"OptionButton", 14)
	theme.set_constant(&"modulate_arrow", &"OptionButton", 1)
	theme.set_stylebox(&"focus", &"LinkButton", frame(SIGNAL, 3, 0, 3.0))
	theme.set_color(&"font_color", &"LinkButton", SIGNAL)
	theme.set_color(&"font_hover_color", &"LinkButton", CHALK)
	theme.set_color(&"font_focus_color", &"LinkButton", CHALK)
	theme.set_color(&"font_pressed_color", &"LinkButton", SIGNAL_DEEP)


static func _button_kind(theme: Theme, kind: StringName, fill: Color, edge: Color, text: Color,
		size: int, across: float, down: float) -> void:
	theme.set_type_variation(kind, &"Button")
	_button(theme, kind, fill, edge, text, size, across, down)


## A button is a plate. With the focus, or under the mouse, it is yellow all
## over and a little larger; while it is held down, a chalk edge shows around
## it.
static func _button(theme: Theme, kind: StringName, fill: Color, edge: Color, text: Color,
		size: int, across: float, down: float) -> void:
	var lit := padded(plate(SIGNAL), across, down)
	lit.set_expand_margin_all(3.0)
	var held := padded(plate(CHALK), across, down)
	held.set_expand_margin_all(6.0)
	var off := padded(plate(Color(KERB, 0.45), CUT, 2, Color(FENCE, 0.3)), across, down)
	theme.set_stylebox(&"normal", kind, padded(plate(fill, CUT, 2, edge), across, down))
	theme.set_stylebox(&"hover", kind, lit)
	theme.set_stylebox(&"focus", kind, lit)
	theme.set_stylebox(&"pressed", kind, held)
	theme.set_stylebox(&"hover_pressed", kind, held)
	theme.set_stylebox(&"disabled", kind, off)
	for mirrored: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		theme.set_stylebox(mirrored + "_mirrored", kind, theme.get_stylebox(mirrored, kind))
	theme.set_font(&"font", kind, heading_font())
	theme.set_font_size(&"font_size", kind, size)
	theme.set_color(&"font_color", kind, text)
	theme.set_color(&"icon_normal_color", kind, text)
	for state: String in ["hover", "focus", "pressed", "hover_pressed"]:
		theme.set_color("font_%s_color" % state, kind, TAR)
		theme.set_color("icon_%s_color" % state, kind, TAR)
	theme.set_color(&"font_disabled_color", kind, FENCE.lightened(0.15))
	theme.set_color(&"icon_disabled_color", kind, FENCE.lightened(0.15))
	theme.set_constant(&"h_separation", kind, 10)


static func _toggles(theme: Theme) -> void:
	var chalk := "#" + CHALK.to_html(false)
	var tar := "#" + TAR.to_html(false)
	var fence := "#" + FENCE.to_html(false)
	var signal_colour := "#" + SIGNAL.to_html(false)
	var track := "<path d=\"M9 1 H59 V25 L51 33 H1 V9 Z\" fill=\"%s\" stroke=\"%s\" " \
			+ "stroke-width=\"2\"/><path d=\"%s\" fill=\"%s\"/>"
	var knob_off := "M11 6 H28 V28 H6 V11 Z"
	var knob_on := "M32 6 H54 V23 L49 28 H32 Z"
	var switch_on := icon(60, 34, track % [signal_colour, signal_colour, knob_on, tar])
	var switch_off := icon(60, 34, track % [tar, fence, knob_off, "#" + DUST.to_html(false)])
	var switch_on_dull := icon(60, 34, track % [fence, fence, knob_on, tar])
	var switch_off_dull := icon(60, 34, track % [tar, fence, knob_off, fence])
	var box := "<path d=\"M7 1 H25 V19 L19 25 H1 V7 Z\" fill=\"%s\" stroke=\"%s\" " \
			+ "stroke-width=\"2\"/>"
	var tick := "<path d=\"M6 13 L11 18 L20 7\" fill=\"none\" stroke=\"%s\" stroke-width=\"4\"/>"
	var dot := "<path d=\"M10 8 H18 V14 L14 18 H8 V10 Z\" fill=\"%s\"/>"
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
		theme.set_stylebox(&"focus", kind, frame(SIGNAL, 3, 6, 1.0))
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
	var card := padded(plate(Color(KERB, 0.94), 16, 2, Color(FENCE, 0.45)), 16.0, 14.0)
	theme.set_stylebox(&"panel", &"Panel", card)
	theme.set_stylebox(&"panel", &"PanelContainer", card)
	_panel(theme, CARD, card)
	_panel(theme, SIGN, padded(plate(SIGNAL, 12), 20.0, 5.0))
	_panel(theme, SLAB, padded(plate(Color(TAR, 0.6), 12), 18.0, 14.0))
	_panel(theme, ROW, padded(plate(Color(KERB, 0.9), 8, 2, Color(KERB, 0.0)), 16.0, 4.0))
	var lit := padded(plate(KERB.lightened(0.06), 8, 3, SIGNAL), 16.0, 4.0)
	lit.border_width_left = 10
	_panel(theme, ROW_FOCUS, lit)
	_panel(theme, ROW_OFF, padded(plate(Color(KERB, 0.35), 8, 2, Color(KERB, 0.0)), 16.0, 4.0))
	var line := StyleBoxLine.new()
	line.color = Color(CHALK, 0.22)
	line.thickness = 2
	theme.set_stylebox(&"separator", &"HSeparator", line)
	theme.set_constant(&"separation", &"HSeparator", 12)
	var upright := line.duplicate() as StyleBoxLine
	upright.vertical = true
	theme.set_stylebox(&"separator", &"VSeparator", upright)
	theme.set_constant(&"separation", &"VSeparator", 12)
	theme.set_stylebox(&"panel", &"TooltipPanel", padded(plate(CHALK, 6), 10.0, 6.0))
	theme.set_color(&"font_color", &"TooltipLabel", TAR)
	theme.set_font(&"font", &"TooltipLabel", body_font())
	theme.set_font_size(&"font_size", &"TooltipLabel", SIZE_SMALL)


static func _panel(theme: Theme, kind: StringName, box: StyleBox) -> void:
	theme.set_type_variation(kind, &"PanelContainer")
	theme.set_stylebox(&"panel", kind, box)


static func _fields(theme: Theme) -> void:
	for kind: StringName in [&"LineEdit", &"TextEdit"]:
		theme.set_stylebox(&"normal", kind, padded(plate(TAR, 8, 2, FENCE), 14.0, 9.0))
		theme.set_stylebox(&"read_only", kind,
				padded(plate(Color(TAR, 0.5), 8, 2, Color(FENCE, 0.4)), 14.0, 9.0))
		theme.set_stylebox(&"focus", kind, frame(SIGNAL, 3, 8))
		theme.set_font(&"font", kind, body_font())
		theme.set_font_size(&"font_size", kind, SIZE_BODY)
		theme.set_color(&"font_color", kind, CHALK)
		theme.set_color(&"font_selected_color", kind, TAR)
		theme.set_color(&"font_placeholder_color", kind, FENCE.lightened(0.2))
		theme.set_color(&"selection_color", kind, SIGNAL)
		theme.set_color(&"caret_color", kind, SIGNAL)
	theme.set_color(&"font_uneditable_color", &"LineEdit", DUST)
	theme.set_color(&"font_readonly_color", &"TextEdit", DUST)
	theme.set_color(&"clear_button_color", &"LineEdit", DUST)
	theme.set_color(&"clear_button_color_pressed", &"LineEdit", SIGNAL)
	theme.set_constant(&"caret_width", &"LineEdit", 2)
	theme.set_icon(&"clear", &"LineEdit", icon(16, 16,
			"<path d=\"M3 3 L13 13 M13 3 L3 13\" fill=\"none\" stroke=\"#fff\" stroke-width=\"3\"/>"))


static func _sliders_and_bars(theme: Theme) -> void:
	var track := plate(TAR, 4, 2, FENCE)
	track.content_margin_top = 6.0
	track.content_margin_bottom = 6.0
	track.content_margin_left = 6.0
	track.content_margin_right = 6.0
	var chalk := "#" + CHALK.to_html(false)
	var grabber := "<path d=\"M6 1 H21 V23 L16 29 H1 V7 Z\" fill=\"%s\" stroke=\"%s\" " \
			+ "stroke-width=\"2\"/>"
	var tar := "#" + TAR.to_html(false)
	for kind: StringName in [&"HSlider", &"VSlider"]:
		theme.set_stylebox(&"slider", kind, track)
		theme.set_stylebox(&"grabber_area", kind, plate(DUST, 4))
		theme.set_stylebox(&"grabber_area_highlight", kind, plate(SIGNAL, 4))
		theme.set_icon(&"grabber", kind, icon(22, 30, grabber % [chalk, tar]))
		theme.set_icon(&"grabber_highlight", kind,
				icon(22, 30, grabber % ["#" + SIGNAL.to_html(false), tar]))
		theme.set_icon(&"grabber_disabled", kind,
				icon(22, 30, grabber % ["#" + FENCE.to_html(false), tar]))
		theme.set_icon(&"tick", kind, icon(4, 8, "<rect width=\"4\" height=\"8\" fill=\"%s\"/>"
				% chalk))
	theme.set_stylebox(&"background", &"ProgressBar", plate(TAR, 4, 2, Color(FENCE, 0.6)))
	theme.set_stylebox(&"fill", &"ProgressBar", plate(SIGNAL, 4))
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
		groove_lit.border_color = SIGNAL
		theme.set_stylebox(&"scroll", kind, groove)
		theme.set_stylebox(&"scroll_focus", kind, groove_lit)
		theme.set_stylebox(&"grabber", kind, plate(FENCE, 4))
		theme.set_stylebox(&"grabber_highlight", kind, plate(DUST, 4))
		theme.set_stylebox(&"grabber_pressed", kind, plate(SIGNAL, 4))
	theme.set_stylebox(&"focus", &"ScrollContainer", frame(SIGNAL, 3, 0, 4.0))


static func _tabs(theme: Theme) -> void:
	var idle := padded(plate(Color(KERB, 0.0), 8), 22.0, 9.0)
	idle.border_width_bottom = 3
	idle.border_color = Color(FENCE, 0.5)
	var hovered := padded(plate(Color(KERB, 0.7), 8), 22.0, 9.0)
	hovered.border_width_bottom = 3
	hovered.border_color = DUST
	var chosen := padded(plate(KERB, 8), 22.0, 9.0)
	chosen.border_width_bottom = 4
	chosen.border_color = SIGNAL
	for kind: StringName in [&"TabContainer", &"TabBar"]:
		theme.set_stylebox(&"tab_unselected", kind, idle)
		theme.set_stylebox(&"tab_hovered", kind, hovered)
		theme.set_stylebox(&"tab_selected", kind, chosen)
		theme.set_stylebox(&"tab_disabled", kind, idle)
		theme.set_stylebox(&"tab_focus", kind, frame(SIGNAL, 3, 8))
		theme.set_font(&"font", kind, heading_font())
		theme.set_font_size(&"font_size", kind, SIZE_BUTTON)
		theme.set_color(&"font_selected_color", kind, CHALK)
		theme.set_color(&"font_hovered_color", kind, CHALK)
		theme.set_color(&"font_unselected_color", kind, DUST)
		theme.set_color(&"font_disabled_color", kind, FENCE)
	theme.set_constant(&"h_separation", &"TabBar", 6)
	theme.set_constant(&"side_margin", &"TabContainer", 0)
	theme.set_stylebox(&"tabbar_background", &"TabContainer", StyleBoxEmpty.new())
	var page := padded(plate(Color(TAR, 0.55), 12), 22.0, 18.0)
	page.corner_radius_top_left = 0
	theme.set_stylebox(&"panel", &"TabContainer", page)


static func _popups(theme: Theme) -> void:
	var sheet := padded(plate(KERB, 8, 2, FENCE), 6.0, 6.0)
	theme.set_stylebox(&"panel", &"PopupMenu", sheet)
	theme.set_stylebox(&"panel", &"PopupPanel", sheet)
	var lit := StyleBoxFlat.new()
	lit.bg_color = SIGNAL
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
