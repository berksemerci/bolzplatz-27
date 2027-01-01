# SPDX-License-Identifier: GPL-2.0-or-later
extends CanvasLayer
## Lives for the whole run under the name "UiHost". It gives every screen the
## theme and the live scene behind it, reads the settings and keeps the window as
## they say, fades from one screen to the next, and makes every button answer to
## the mouse and to the focus in the same way.

const OUT_SECONDS := 0.12
const IN_SECONDS := 0.2
## The sound of the bank that is heard for each sound the interface asks for.
const SOUNDS := {
	&"move": SoundBank.UI_MOVE, &"change": SoundBank.UI_MOVE,
	&"accept": SoundBank.UI_CONFIRM, &"kick_off": SoundBank.UI_CONFIRM,
	&"back": SoundBank.UI_BACK, &"pause": SoundBank.UI_BACK,
}

## While true, a control that gets the focus does so without sound or jump.
var quiet := false
## The scene behind the menus.
var stage := MenuStage.new()

var _cover := ColorRect.new()
var _changing := false
## When the mouse was moved last, in milliseconds since the start.
var _mouse_moved_at := -10000
## One player for each sound of the interface, by the name of the sound.
var _voices := {}


func _enter_tree() -> void:
	Ui.host = self
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_spread_theme()
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if Ui.host == self:
		Ui.host = null
		Ui.sound_player = Callable()
		SoundBank.close()


func _ready() -> void:
	_cover.color = Color(UiTheme.TAR, 0.0)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cover)
	add_child(stage)
	_take_controls()
	Ui.settings.load_file()
	apply_display()
	apply_sound()
	_add_voices()
	Ui.settings.changed.connect(_on_setting_changed)


func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and not motion.relative.is_zero_approx():
		_mouse_moved_at = Time.get_ticks_msec()
	_note_what_is_in_use(event)


## The hints name the keys of what was used last.
func _note_what_is_in_use(event: InputEvent) -> void:
	var on_pad := HintLine.pad_in_use
	if event is InputEventKey or event is InputEventMouseButton:
		on_pad = false
	elif event is InputEventJoypadButton:
		on_pad = true
	if on_pad != HintLine.pad_in_use:
		HintLine.pad_in_use = on_pad
		get_tree().call_group(HintLine.GROUP, &"queue_redraw")


## Changes to the scene at this path behind a short fade.
func go(scene: String) -> void:
	change(func() -> void: get_tree().change_scene_to_file(scene))


## Starts a match behind the same fade.
func play_match(setup: MatchSetup, return_scene: String) -> void:
	var game := Ui.game()
	if game != null:
		change(func() -> void:
			stage.close()
			game.play(setup, return_scene))


## Covers the screen, calls `swap`, and uncovers what is there then. A second
## change that is asked for in the meantime is dropped.
func change(swap: Callable) -> void:
	if _changing:
		return
	_changing = true
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().gui_release_focus()
	var fade := create_tween()
	fade.tween_property(_cover, ^"color:a", 1.0, OUT_SECONDS)
	await fade.finished
	get_tree().paused = false
	swap.call()
	await get_tree().process_frame
	await get_tree().process_frame
	fade = create_tween()
	fade.tween_property(_cover, ^"color:a", 0.0, IN_SECONDS)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_changing = false


## Gives whatever has the focus another colour: the one of a team in its career,
## and the game's own everywhere else.
func take_accent(colour: Color) -> void:
	if UiTheme.take_accent(colour):
		_spread_theme()


## Lays the theme of the interface over the one the engine comes with, so
## that every control gets it wherever it stands: a theme on the window
## would not reach what hangs below a CanvasLayer, as the pause menu does.
func _spread_theme() -> void:
	var everywhere := ThemeDB.get_default_theme()
	everywhere.merge_with(UiTheme.theme())
	everywhere.default_font_size = UiTheme.SIZE_BODY


## Makes the window what the settings say.
func apply_display() -> void:
	var settings := Ui.settings
	Engine.max_fps = settings.value("display", "max_fps")
	get_tree().root.content_scale_factor = settings.value("display", "ui_scale")
	stage.live = settings.value("display", "live_menus")
	if DisplayServer.get_name() == "headless":
		return
	var fullscreen: bool = settings.value("display", "fullscreen")
	var is_fullscreen := DisplayServer.window_get_mode() in [
			DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if fullscreen != is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED
			if settings.value("display", "vsync") else DisplayServer.VSYNC_DISABLED)


func _on_setting_changed(section: String, _key: String) -> void:
	if section == "display":
		apply_display()
	elif section == "sound":
		apply_sound()
	Ui.settings.save_file()


## Makes every audio bus as loud as the settings say.
func apply_sound() -> void:
	for volume in GameSettings.VOLUMES:
		AudioSettings.set_volume(StringName(volume.capitalize()),
				Ui.settings.value("sound", volume))


## Gives the interface its voices. The sounds come from the bank the match
## uses, which begins to make them here.
func _add_voices() -> void:
	SoundBank.shared()
	for sound: StringName in [SoundBank.UI_MOVE, SoundBank.UI_CONFIRM, SoundBank.UI_BACK]:
		var voice := AudioStreamPlayer.new()
		voice.bus = AudioSettings.INTERFACE
		add_child(voice)
		_voices[sound] = voice
	Ui.sound_player = _play_sound


## Plays a sound of the interface. In the first moments of the game there may
## be none yet, and nobody waits for it.
func _play_sound(sound: StringName) -> void:
	var name_in_bank: StringName = SOUNDS.get(sound, &"")
	var voice: AudioStreamPlayer = _voices.get(name_in_bank)
	var bank := SoundBank.shared()
	if voice == null or not bank.is_ready():
		return
	if voice.stream == null:
		voice.stream = bank.stream(name_in_bank)
	voice.play()


## Shows the interface the controls the game plays with, and gives the
## settings their "Controls" tab. The singleton is looked up, not named, so
## that this file can be loaded where it is not there; then the interface
## keeps a scheme of its own, which is written into the input map here so
## that the keys of the match, the pause button among them, exist.
func _take_controls() -> void:
	var input_actions := get_node_or_null(^"/root/InputActions")
	if input_actions != null:
		Ui.controls = input_actions.scheme
	else:
		Ui.controls.apply()
	SettingsScreen.set_tab(SettingsScreen.CONTROLS, ControlsTab.fill)


func _on_node_added(node: Node) -> void:
	if not (node is BaseButton or node is UiChooser) or node.has_meta(&"ui_hooked"):
		return
	node.set_meta(&"ui_hooked", true)
	var control := node as Control
	control.mouse_entered.connect(_on_mouse_entered.bind(control))
	control.focus_entered.connect(_on_focus_entered.bind(control))
	if node is BaseButton:
		var pressable := node as BaseButton
		pressable.button_down.connect(_squeeze.bind(control, true))
		pressable.button_up.connect(_squeeze.bind(control, false))
		pressable.pressed.connect(Ui.play.bind(&"accept"))


## The mouse and the keys move the same focus: what the mouse goes over has
## it. A mouse that lies still does not take the focus away when a new screen
## comes up under it.
func _on_mouse_entered(control: Control) -> void:
	if Time.get_ticks_msec() - _mouse_moved_at > 300:
		return
	if control.focus_mode == Control.FOCUS_ALL and not control.has_focus():
		control.grab_focus()


func _on_focus_entered(control: Control) -> void:
	if quiet:
		return
	Ui.play(&"move")


func _squeeze(control: Control, down: bool) -> void:
	var size := control.size.max(Vector2.ONE)
	control.pivot_offset = size * 0.5
	var press := control.create_tween()
	press.tween_property(control, ^"scale",
			Vector2.ONE - Vector2(5.0, 3.0) / size if down else Vector2.ONE, 0.06)
