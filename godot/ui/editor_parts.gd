# SPDX-License-Identifier: GPL-2.0-or-later
class_name EditorParts
extends RefCounted
## Small things the screens of the team editor are put together from.

const BUTTON_STATES: Array[StringName] = [
	&"normal", &"hover", &"focus", &"pressed", &"hover_pressed", &"disabled"]
## The most files that are named one by one where some are left out.
const MOST_REFUSED := 4
const ICON_STATES: Array[StringName] = [
	&"icon_normal_color", &"icon_hover_color", &"icon_focus_color", &"icon_pressed_color",
	&"icon_hover_pressed_color", &"icon_disabled_color"]
## A die that shows a three, in the shape of the plates of the interface.
const DIE := "<path d=\"M6 2 H22 V18 L18 22 H2 V6 Z\" fill=\"none\" stroke=\"#fff\" " \
		+ "stroke-width=\"2.4\"/><circle cx=\"7.6\" cy=\"7.6\" r=\"2\" fill=\"#fff\"/>" \
		+ "<circle cx=\"12\" cy=\"12\" r=\"2\" fill=\"#fff\"/>" \
		+ "<circle cx=\"16.4\" cy=\"16.4\" r=\"2\" fill=\"#fff\"/>"
## Two arrows, one up and one down: two players change places.
const SWAP := "<path d=\"M7 20 V5 M2.5 9.5 L7 4 L11.5 9.5 M17 4 V19 M12.5 14.5 L17 20 " \
		+ "L21.5 14.5\" fill=\"none\" stroke=\"#fff\" stroke-width=\"2.6\"/>"


## Gives a button of the theme less room around its text, for where many of
## them stand close together.
static func compact(button: Button, across: float, down: float, kind := &"Button") -> void:
	for state in BUTTON_STATES:
		var box := UiTheme.theme().get_stylebox(state, kind).duplicate() as StyleBoxFlat
		button.add_theme_stylebox_override(state, UiTheme.padded(box, across, down))


## A small plate filled with a colour, as the picture on a button.
static func swatch(colour: Color, width := 22) -> Texture2D:
	var edge := UiTheme.CHALK if colour.get_luminance() < 0.2 else UiTheme.TAR
	var far := width - 1
	return UiTheme.icon(width, width, "<path d=\"M%d 1 H%d V%d L%d %d H1 V%d Z\" " % [
			5, far, far - 4, far - 4, far, 5]
			+ "fill=\"#%s\" stroke=\"#%s\" stroke-width=\"1.6\"/>" % [
			colour.to_html(false), edge.to_html(false)])


## Lets the picture on a button keep its own colours, whatever state the
## button is in.
static func keep_icon_colours(button: Button) -> void:
	for state in ICON_STATES:
		button.add_theme_color_override(state, Color.WHITE)


## A small button with a die on it, for whatever can be drawn at random.
static func dice(action: Callable, tip: String) -> Button:
	var button := Ui.button("", action)
	button.icon = UiTheme.icon(24, 24, DIE)
	button.tooltip_text = tip
	compact(button, 10.0, 8.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


## A line of a form whose caption is never cut short and whose control takes
## the rest of the width. Lines whose captions are given the same width have
## their controls in one column.
static func row(caption: String, control: Control, caption_width := 0.0) -> UiRow:
	var line := UiRow.new(caption, control)
	line.caption.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	line.caption.size_flags_horizontal = Control.SIZE_FILL
	line.caption.custom_minimum_size.x = caption_width
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line


## Puts one more control at the end of a line of a form.
static func add_to_row(line: UiRow, control: Control) -> void:
	line.get_child(0).add_child(control)


## A line of small red print that says what is wrong, hidden while nothing is.
static func note() -> Label:
	var label := Ui.paragraph("", UiTheme.SMALL)
	label.add_theme_color_override(&"font_color", UiTheme.BRICK.lightened(0.3))
	label.visible = false
	return label


## Shows `text` in a note, or hides the note if there is nothing to say.
static func say(label: Label, text: String) -> void:
	label.text = text
	label.visible = text != ""


## Writes a line of small print that is always there, in red if it says what is
## wrong.
static func tell(label: Label, text: String, wrong := false) -> void:
	label.text = text
	if wrong:
		label.add_theme_color_override(&"font_color", UiTheme.BRICK.lightened(0.3))
	else:
		label.remove_theme_color_override(&"font_color")


## A note that names the files a database of teams or grounds has passed over
## and says why, for the list of them; hidden if there are none.
static func refused_note(refused: Array[Dictionary]) -> Label:
	var lines := PackedStringArray()
	for entry in refused.slice(0, MOST_REFUSED):
		lines.append("%s is left out. %s" % [entry["file"], entry["reason"]])
	var more := refused.size() - MOST_REFUSED
	if more > 0:
		lines.append("%d more %s left out." % [more, "file is" if more == 1 else "files are"])
	var label := note()
	say(label, "\n".join(lines))
	return label


## Makes a control show what it shows without letting anybody change it,
## for a team that is only looked at. It keeps its colours: nothing is wrong
## with it.
static func lock(control: Control) -> void:
	if control is LineEdit:
		(control as LineEdit).editable = false
	elif control is Slider:
		(control as Slider).editable = false
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.focus_mode = Control.FOCUS_NONE


## Puts a control at the right end of the strip a screen has its sign on.
static func put_beside_sign(holder: Control, control: Control) -> void:
	holder.add_child(control)
	control.anchor_left = 1.0
	control.anchor_right = 1.0
	control.anchor_top = 0.0
	control.anchor_bottom = 1.0
	control.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	control.offset_left = 0.0
	control.offset_right = 0.0
	control.offset_top = 0.0
	control.offset_bottom = -6.0
