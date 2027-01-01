# SPDX-License-Identifier: GPL-2.0-or-later
class_name MainMenu
extends UiScreen
## The first screen: the logo and what there is to do, in large words on the
## live scene, with the small things in a line below.
##
## The command line can skip it: with "--demo" or "--match" among the
## arguments after "--", the game goes straight into a match.

## The ways to play from top to bottom, one line per entry: what it is called,
## where it leads, either the path of a scene or a method of this screen, and
## what is said about it while it has the focus.
var entries: Array[Array] = [
	["Career", Ui.CAREER, "From an empty lot to a full ground, as far as you get"],
	["Quick match", Ui.QUICK_MATCH, "Any two teams on any ground, for up to four people"],
	["Season", Ui.SEASON, "Four divisions and the Town Cup, without the building"],
	["Cup", Ui.CUP, "Lose once and you are out"],
	["Network match", NetMenuScreen.SCENE, "Against somebody at another computer"],
]
## The others, from left to right.
var small_entries: Array[Array] = [
	["Teams", "res://ui/teams.tscn"],
	["Grounds", Ui.GROUNDS],
	["Settings", open_settings],
	["Credits", open_credits],
	["Quit", quit],
]

## False where the game cannot reach another machine: the entry that leads to
## a network match is left out there.
var network := EnetTransport.available()

## The large words and the small ones.
var _buttons: Array[Control] = []
var _small: Array[Control] = []


func _init() -> void:
	super()
	shade = UiBackdrop.Shade.OPEN


func _ready() -> void:
	if Ui.wants_match_at_once():
		Ui.went_straight_to_match = true
		get_tree().change_scene_to_file.call_deferred(Ui.MATCH)
		return
	super()


func build() -> void:
	hint.text = _where_this_is() + "Version %s" % Ui.version()
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.svg") as Texture2D
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.custom_minimum_size = Vector2(300.0, 105.0)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(logo)
	var list := Ui.column(0)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(list)
	for entry in entries:
		if entry[1] is String and entry[1] == NetMenuScreen.SCENE and not network:
			continue
		var about: String = entry[2] if entry.size() > 2 else ""
		if entry[1] is String and entry[1] == Ui.CAREER:
			about = _latest_career(about)
		var button := MenuEntry.new(entry[0], about)
		button.pressed.connect(_choose.bind(entry[1]))
		_buttons.append(button)
		list.add_child(button)
		if button.detail != null:
			list.add_child(button.detail)
	for entry in small_entries:
		var button := Ui.button(entry[0], _choose.bind(entry[1]), UiTheme.WORD)
		_small.append(button)
		footer.add_child(button)
		footer.move_child(button, hint.get_index())
	_link_focus()


## Up and down walk through the large words and on to the small ones, left and
## right through the small ones.
func _link_focus() -> void:
	var chain: Array[Control] = _buttons.duplicate()
	chain.append(_small[0])
	Ui.link_column(chain)
	Ui.link_row(_small, true)
	for button in _small:
		Ui.link(button, SIDE_TOP, _buttons[-1])
		Ui.link(button, SIDE_BOTTOM, _buttons[0])
	Ui.close_sides(_buttons)


## The name of the ground in the live scene and the time of day there.
func _where_this_is() -> String:
	if Ui.host == null:
		return ""
	var shown := Ui.opening_shot()
	return "%s, %s   ·   " % [shown.ground.name,
			Weather.in_words(Weather.Kind.CLEAR, shown.time if shown.time >= 0
			else shown.ground.time_of_day as int)]


## What the career that was played last is, or `otherwise` if there is none.
func _latest_career(otherwise: String) -> String:
	if Ui.host == null:
		return otherwise
	var saved := CareerStore.new().list()
	if saved.is_empty():
		return otherwise
	var last := saved[0]
	var who: String = last["name"] if last["team"] == "" else last["team"]
	return "%s, season %d" % [who, last["season"]]


func scene_behind() -> StageShot:
	return Ui.opening_shot() if Ui.host != null else null


func first_focus() -> Control:
	return _buttons[0] if not _buttons.is_empty() else null


## Escape does nothing here: the way out is the last entry.
func back() -> void:
	pass


## The button of the entry with this name, or null.
func entry_button(text: String) -> Button:
	for button: Button in _buttons + _small:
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
