# SPDX-License-Identifier: GPL-2.0-or-later
class_name MainMenu
extends UiScreen
## The first screen: the logo and the list of what there is to do.
##
## The command line can skip it: with "--demo" or "--match" among the
## arguments after "--", the game goes straight into a match.

## The menu from top to bottom, one line per entry: what it is called and
## where it leads, either the path of a scene or a method of this screen.
var entries: Array[Array] = [
	["Quick match", Ui.QUICK_MATCH],
	["Career", Ui.CAREER],
	["Network match", NetMenuScreen.SCENE],
	["Season", Ui.SEASON],
	["Cup", Ui.CUP],
	["Teams", "res://ui/teams.tscn"],
	["Grounds", Ui.GROUNDS],
	["Settings", open_settings],
	["Credits", open_credits],
	["Quit", quit],
]

## More entries than this stand in two columns, so that all of them are seen
## at once, also with a large interface.
const ONE_COLUMN := 5

## False where the game cannot reach another machine, as in the Web build:
## the entry that leads to a network match is left out there.
var network := EnetTransport.available()

var _buttons: Array[Control] = []


func _ready() -> void:
	if Ui.wants_match_at_once():
		Ui.went_straight_to_match = true
		get_tree().change_scene_to_file.call_deferred(Ui.MATCH)
		return
	super()


func build() -> void:
	hint.text = "Bolzplatz 27  ·  version %s" % Ui.version()
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.svg") as Texture2D
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.custom_minimum_size = Vector2(400.0, 140.0) if entries.size() > ONE_COLUMN \
			else Vector2(500.0, 175.0)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(logo)
	body.add_child(Ui.label(Ui.caps("Community Edition  ·  street football, five a side"),
			UiTheme.CAPTION))
	var gap := Control.new()
	gap.custom_minimum_size.y = 8.0
	body.add_child(gap)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var lists := Ui.row(24)
	scroll.add_child(lists)
	for entry in entries:
		if entry[1] is Callable and entry[1] == quit and OS.has_feature("web"):
			continue
		if entry[1] is String and entry[1] == NetMenuScreen.SCENE and not network:
			continue
		var button := Ui.button(entry[0], _choose.bind(entry[1]), UiTheme.MENU_ENTRY)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.x = 380.0
		_buttons.append(button)
	var rows := _buttons.size()
	if rows > ONE_COLUMN:
		rows = ceili(rows / 2.0)
	for i in _buttons.size():
		if i % rows == 0:
			lists.add_child(Ui.column(4))
		lists.get_child(-1).add_child(_buttons[i])
	Ui.link_column(_buttons)
	for i in range(rows, _buttons.size()):
		Ui.link(_buttons[i], SIDE_LEFT, _buttons[i - rows])
		Ui.link(_buttons[i - rows], SIDE_RIGHT, _buttons[i])
	if rows < _buttons.size() and _buttons.size() % 2 == 1:
		Ui.link(_buttons[rows - 1], SIDE_RIGHT, _buttons[-1])
	Ui.close_sides(_buttons)


func first_focus() -> Control:
	return _buttons[0] if not _buttons.is_empty() else null


## Escape does nothing here: the way out is the last entry.
func back() -> void:
	pass


## The button of the entry with this name, or null.
func entry_button(text: String) -> Button:
	for button: Button in _buttons:
		if button.text == text:
			return button
	return null


func open_settings() -> void:
	open(SettingsScreen.new())


func open_credits() -> void:
	open(CreditsScreen.new())


func quit() -> void:
	if is_inside_tree():
		get_tree().quit()


func _choose(target: Variant) -> void:
	if target is Callable:
		(target as Callable).call()
	else:
		Ui.go(str(target))
