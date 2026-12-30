# SPDX-License-Identifier: GPL-2.0-or-later
class_name FigureView
extends SubViewportContainer
## A player as the match draws him, in a small view of his own: the same
## figure in the same kit, standing on the spot and turning slowly, so that
## his face, his boots and the number on his back all come past. For a
## `close_up` the camera goes up to his face, and he only looks to and fro.

## The shaders of the figure expect the lights of the Compatibility renderer to
## be as much weaker as MatchLighting makes them; see colour_space.gdshaderinc.
const COMPATIBILITY_ENERGY := 0.36
## Seconds for one turn.
const TURN_SECONDS := 9.0
## Seconds he takes to look to both sides in a close-up, and how far he turns.
const SWAY_SECONDS := 8.0
const SWAY := 0.75
## Seconds the camera takes to get there.
const APPROACH_SECONDS := 0.45
const FAR_AT := Vector3(0.0, 1.12, 4.5)
const NEAR_AT := Vector3(0.0, 1.62, 1.35)

## Whether the camera is near his face.
var close_up := false
## The figure that is shown, or null before the first one.
var figure: PlayerView

var _view := SubViewport.new()
var _stage := Node3D.new()
## A player who stands still, for the figure to take its pose from.
var _standing := PlayerSim.new()
var _angle := 0.6
var _sway := 0.0
var _camera := Camera3D.new()
## How far the camera has come, from 0 to 1 at his face.
var _near := 0.0
## What the figure was made from, to make a new one only for a new look.
var _made_from: Array = []


func _init(width := 190.0, height := 280.0) -> void:
	custom_minimum_size = Vector2(width, height)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.gui_disable_input = true
	add_child(_view)
	_view.add_child(_stage)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.66, 0.72, 0.82)
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 5.0
	var world := WorldEnvironment.new()
	world.environment = environment
	_stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.95, 0.86)
	key.light_energy = 1.25
	key.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	_stage.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.75, 0.85, 1.0)
	fill.light_energy = 0.3
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		key.light_energy *= COMPATIBILITY_ENERGY
		fill.light_energy *= COMPATIBILITY_ENERGY
	fill.light_specular = 0.0
	fill.rotation_degrees = Vector3(-25.0, 150.0, 0.0)
	_stage.add_child(fill)
	_camera.fov = 26.0
	_stage.add_child(_camera)
	_place_camera()


## Shows a player in a kit as MatchSetup.kits() gives it; a `keeper` wears the
## goalkeeper's shirt, long sleeves and gloves.
func show_figure(kit: Dictionary, player: PlayerData, keeper := false) -> void:
	var from := [kit, player.look, player.number, player.age, keeper]
	if figure != null and from == _made_from:
		return
	_made_from = from
	if figure != null:
		_stage.remove_child(figure)
		figure.queue_free()
	else:
		_near = float(close_up)
		_angle = 0.0 if close_up else _angle
		_place_camera()
	figure = PlayerView.new()
	if keeper:
		figure.setup(kit["keeper_shirt"], kit["keeper_shorts"], player.look, player.number, true,
				PlayerView.AS_SHIRT, player.age)
	else:
		figure.setup(kit["shirt"], kit["shorts"], player.look, player.number, false,
				kit["socks"], player.age)
	_stage.add_child(figure)
	_pose(0.0)


func _process(delta: float) -> void:
	if figure != null and is_visible_in_tree():
		if close_up:
			_sway = fposmod(_sway + delta * TAU / SWAY_SECONDS, TAU)
			_angle = lerp_angle(_angle, SWAY * sin(_sway), 1.0 - exp(-7.0 * delta))
		else:
			_angle = fposmod(_angle + delta * TAU / TURN_SECONDS, TAU)
		if _near != float(close_up):
			_near = move_toward(_near, float(close_up), delta / APPROACH_SECONDS)
			_place_camera()
		_pose(delta)


func _place_camera() -> void:
	var share := smoothstep(0.0, 1.0, _near)
	_camera.position = FAR_AT.lerp(NEAR_AT, share)
	_camera.rotation_degrees = Vector3(-2.6 * (1.0 - share), 0.0, 0.0)


func _pose(delta: float) -> void:
	figure.show_player(Vector3.ZERO, Vector3(sin(_angle), 0.0, cos(_angle)), _standing, delta)
