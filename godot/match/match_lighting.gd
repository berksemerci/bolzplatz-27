# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchLighting
extends Node3D
## Sky, air and light of a match at one of three times of day. By day and in
## the evening one sun lights everything. At night the floodlights light the
## cage, and the streets around it are left to their lamps and the moon.
##
## Only `key` casts shadows.

enum TimeOfDay { DAY, EVENING, NIGHT }

## Render layer of the cage and everything in it, which the floodlights reach.
const PITCH_LAYER := 1
## Render layer of the neighbourhood around the cage.
const SURROUNDINGS_LAYER := 2
## The sky at each time of day, as it is seen all around (blender/sky).
const SKIES: Array[Texture2D] = [
	preload("res://art/sky/day.webp"),
	preload("res://art/sky/evening.webp"),
	preload("res://art/sky/night.webp"),
]

## The renderer for browsers adds light up in written colours, where twice
## the light is far less than twice the number. So much of the energy of a
## light looks about the same there.
const BROWSER_ENERGY := 0.36

var time_of_day := TimeOfDay.DAY
## False for a cage without floodlight masts. A night match there is lit by
## lamps that hang over it: warmer, and not as bright.
var masts := true
var environment := Environment.new()
## The sun, or at night the floodlights.
var key := DirectionalLight3D.new()
## Light from the other side that keeps the shaded side of a player readable.
var fill := DirectionalLight3D.new()
## At night: a little moonlight on the neighbourhood.
var moon := DirectionalLight3D.new()

var _sky := PanoramaSkyMaterial.new()


func _init() -> void:
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_agx_white = 8.0
	environment.tonemap_agx_contrast = 1.35
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.12
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.03
	environment.glow_hdr_threshold = 1.05
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.fog_enabled = true
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 75.0
	key.directional_shadow_split_1 = 0.45
	key.directional_shadow_blend_splits = true
	key.shadow_bias = 0.05
	key.shadow_normal_bias = 2.0
	key.shadow_blur = 1.6
	add_child(key)
	fill.shadow_enabled = false
	fill.light_specular = 0.0
	add_child(fill)
	moon.shadow_enabled = false
	moon.light_specular = 0.0
	moon.light_cull_mask = SURROUNDINGS_LAYER
	moon.light_color = Color(0.6, 0.7, 1.0)
	_aim(moon, 55.0, 160.0)
	add_child(moon)
	set_time_of_day(TimeOfDay.DAY)


## True if the game is drawn by the renderer for browsers and old computers,
## which has no blur and fewer lights.
static func in_browser_renderer() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## Reads "day", "evening" or "night"; anything else is day.
static func time_from_name(text: String) -> TimeOfDay:
	match text.to_lower():
		"evening":
			return TimeOfDay.EVENING
		"night":
			return TimeOfDay.NIGHT
	return TimeOfDay.DAY


## How brightly street lamps and windows shine now, from 0 to 1.
func lamps() -> float:
	match time_of_day:
		TimeOfDay.EVENING:
			return 0.55
		TimeOfDay.NIGHT:
			return 1.0
	return 0.0


## How much light spills out of the cage from its floodlights, from 0 to 1.
func floodlights() -> float:
	if time_of_day != TimeOfDay.NIGHT:
		return 0.0
	return 1.0 if masts else 0.55


## Takes the light of a ground: whether it has masts, and the time of day it
## is usually played at, unless another one is given (as GroundData.Daytime
## counts it). Without a ground it is the usual one, by day.
func show_ground(ground: GroundData, time := -1) -> void:
	masts = ground == null or ground.masts
	var shown := int(ground.time_of_day) if ground != null else int(TimeOfDay.DAY)
	if time >= 0 and time <= TimeOfDay.NIGHT:
		shown = time
	set_time_of_day(shown as TimeOfDay)


func set_time_of_day(time: TimeOfDay) -> void:
	time_of_day = time
	# By day nothing is bright enough to glow, and the pass is not free. But
	# the renderer of the browser keeps light brighter than white only while
	# there is glow; without it a sunny floor would burn out.
	environment.glow_enabled = time != TimeOfDay.DAY or in_browser_renderer()
	environment.glow_intensity = 0.05 if time == TimeOfDay.DAY else 0.55
	key.light_cull_mask = 0xFFFFF
	key.shadow_caster_mask = 0xFFFFFFFF
	fill.light_cull_mask = 0xFFFFF
	moon.visible = false
	match time:
		TimeOfDay.DAY:
			_light(key, Color(1.0, 0.91, 0.78), 2.3, 40.0, -58.0)
			_light(fill, Color(0.75, 0.85, 1.0), 0.18, 35.0, 120.0)
			_air(Color(0.62, 0.72, 0.86), 0.95, Color(0.72, 0.8, 0.88), 0.0007)
			environment.tonemap_exposure = 1.0
		TimeOfDay.EVENING:
			_light(key, Color(1.0, 0.7, 0.45), 2.9, 16.0, -70.0)
			_light(fill, Color(0.75, 0.72, 0.85), 0.2, 40.0, 120.0)
			_air(Color(0.74, 0.66, 0.66), 0.75, Color(0.85, 0.62, 0.52), 0.0012)
			environment.tonemap_exposure = 1.0
		TimeOfDay.NIGHT:
			_light(key, Color(0.9, 0.95, 1.0), 1.25, 56.0, -32.0)
			_light(fill, Color(0.85, 0.92, 1.0), 0.5, 48.0, 150.0)
			if not masts:
				_light(key, Color(1.0, 0.9, 0.74), 1.05, 64.0, -20.0)
				_light(fill, Color(1.0, 0.92, 0.8), 0.45, 50.0, 150.0)
			key.light_cull_mask = PITCH_LAYER
			key.shadow_caster_mask = PITCH_LAYER
			fill.light_cull_mask = PITCH_LAYER
			moon.visible = true
			moon.light_energy = 0.7
			_air(Color(0.2, 0.25, 0.42), 0.5, Color(0.05, 0.07, 0.13), 0.002)
			environment.tonemap_exposure = 1.0


func _light(light: DirectionalLight3D, colour: Color, energy: float, elevation: float,
		bearing: float) -> void:
	light.light_color = colour
	light.light_energy = energy * (BROWSER_ENERGY if in_browser_renderer() else 1.0)
	_aim(light, elevation, bearing)


## `elevation` is how high the light stands, `bearing` where it shines to:
## 0 is away from the camera, negative to the right.
func _aim(light: DirectionalLight3D, elevation: float, bearing: float) -> void:
	light.rotation_degrees = Vector3(-elevation, bearing, 0.0)


func _air(ambient: Color, ambient_energy: float, fog: Color, fog_density: float) -> void:
	_sky.panorama = SKIES[time_of_day]
	environment.ambient_light_color = ambient
	environment.ambient_light_energy = ambient_energy
	environment.fog_light_color = fog
	environment.fog_density = fog_density
