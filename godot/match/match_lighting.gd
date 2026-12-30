# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchLighting
extends Node3D
## Sky, air and light of a match at one of three times of day. By day and in
## the evening one sun lights everything. At night the floodlights light the
## cage, and the streets around it are left to their lamps and the moon.
##
## An empty lot has the floodlights that have been built there: each mast is
## a light of its own, from where it stands. As long as there is none a match at
## night has only the moon and the lamps of the street.
##
## By day only `key` casts shadows, at night on a lot every mast does.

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

## The Compatibility renderer adds light up in written colours, where twice
## the light is far less than twice the number. So much of the energy of a
## light looks about the same there.
const COMPATIBILITY_ENERGY := 0.36

## For each step of the floodlights of a lot: how bright a mast makes the middle
## of the pitch, and its colour.
const MAST_POWER: Array[float] = [0.0, 0.72, 0.72, 0.72, 0.72, 0.95, 1.18]
const SMALL_LAMP := Color(1.0, 0.86, 0.66)
const STRONG_LAMP := Color(1.0, 0.95, 0.86)
const STADIUM_LAMP := Color(0.93, 0.96, 1.0)
const MOONLIGHT := Color(0.62, 0.74, 1.0)
## How bright the pitch is for what stands around it at each of these steps.
const FLOOD_OF: Array[float] = [0.0, 0.2, 0.35, 0.45, 0.55, 0.8, 1.0]
## How much of that they give in the evening, when it is not dark yet.
const AT_DUSK := 0.4
## A lamp loses less on its way than the real ones do, or the corners under
## it would be glaring.
const MAST_DECAY := 0.7
## That renderer adds the lights up in written colours, where four of them come
## to less than they do elsewhere.
const COMPATIBILITY_MASTS := 1.3
const MAST_RANGE := 75.0

var time_of_day := TimeOfDay.DAY
## The floodlights of an empty lot as GroundData.lights, or -1 for a ground that
## is lit by `key` alone.
var lights := -1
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
## The masts of a lot, by Seating.MASTS.
var spots: Array[SpotLight3D] = []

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
	for i in Seating.MASTS.size():
		var spot := SpotLight3D.new()
		spot.light_cull_mask = PITCH_LAYER
		spot.shadow_caster_mask = PITCH_LAYER
		spot.spot_range = MAST_RANGE
		spot.spot_attenuation = MAST_DECAY
		spot.spot_angle = 56.0
		spot.spot_angle_attenuation = 0.8
		spot.shadow_bias = 0.03
		spot.shadow_normal_bias = 0.5
		spot.shadow_blur = 0.8
		spot.visible = false
		add_child(spot)
		spots.append(spot)
	set_time_of_day(TimeOfDay.DAY)


## True if the game is drawn by the Compatibility renderer, which Godot falls
## back to on old computers and which has no blur and fewer lights.
static func in_compatibility_renderer() -> bool:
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
	if lights >= 0:
		return FLOOD_OF[lights] * masts_on()
	if time_of_day != TimeOfDay.NIGHT:
		return 0.0
	return 1.0 if masts else 0.55


## How brightly the lamps of the masts of a lot shine, from 0 to 1.
func masts_on() -> float:
	return [0.0, AT_DUSK, 1.0][time_of_day] if lights > 0 else 0.0


## Takes over which floodlights a ground has, but not its time of day.
func take_masts(ground: GroundData) -> void:
	masts = ground == null or ground.masts
	lights = ground.lights if ground != null and Seating.is_open(ground) else -1
	if lights <= 0:
		return
	var places := Seating.masts(ground)
	for i in places.size():
		var lamp := places[i].origin + Vector3.UP * Seating.LAMP_HEIGHTS[lights]
		# Across the pitch, a little short of its middle.
		var aim := Vector3(lamp.x * 0.12, 0.0, lamp.z * 0.1)
		spots[i].transform = Transform3D(Basis.looking_at(aim - lamp, Vector3.UP), lamp)


## Takes the light of a ground: whether it has masts, and the time of day it
## is usually played at, unless another one is given (as GroundData.Daytime
## counts it). Without a ground it is the usual one, by day.
func show_ground(ground: GroundData, time := -1) -> void:
	take_masts(ground)
	var shown := int(ground.time_of_day) if ground != null else int(TimeOfDay.DAY)
	if time >= 0 and time <= TimeOfDay.NIGHT:
		shown = time
	set_time_of_day(shown as TimeOfDay)


func set_time_of_day(time: TimeOfDay) -> void:
	time_of_day = time
	# By day nothing is bright enough to glow, and the pass is not free. But
	# the Compatibility renderer keeps light brighter than white only while
	# there is glow; without it a sunny floor would burn out.
	environment.glow_enabled = time != TimeOfDay.DAY or in_compatibility_renderer()
	environment.glow_intensity = 0.05 if time == TimeOfDay.DAY else 0.55
	key.light_cull_mask = 0xFFFFF
	key.shadow_caster_mask = 0xFFFFFFFF
	key.shadow_enabled = true
	fill.light_cull_mask = 0xFFFFF
	moon.visible = false
	for i in spots.size():
		spots[i].visible = i < lights and time != TimeOfDay.DAY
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
	if lights >= 0:
		_light_lot()


## What of the light at night comes from the masts that are there, and what
## is left to the moon.
func _light_lot() -> void:
	var small := lights <= Seating.MASTS.size()
	for spot in spots:
		spot.light_color = SMALL_LAMP if small else STRONG_LAMP if lights == 5 else STADIUM_LAMP
		spot.light_energy = MAST_POWER[lights] * masts_on() * pow(26.0, MAST_DECAY) \
				* (COMPATIBILITY_ENERGY * COMPATIBILITY_MASTS if in_compatibility_renderer() else 1.0)
		# In the Compatibility renderer every shadow would draw the whole ground once more.
		spot.shadow_enabled = not in_compatibility_renderer() and time_of_day == TimeOfDay.NIGHT
	if time_of_day == TimeOfDay.NIGHT:
		# Where there is much light the moon is not seen, and the shadows of the
		# masts are.
		# That of the moon would be lost among them.
		key.shadow_enabled = in_compatibility_renderer() or lights < 2
		var moonlight := lerpf(1.0, 0.3, FLOOD_OF[lights])
		_light(key, MOONLIGHT, 0.5 * moonlight, 56.0, -32.0)
		_light(fill, MOONLIGHT, 0.2 * moonlight, 48.0, 150.0)


func _light(light: DirectionalLight3D, colour: Color, energy: float, elevation: float,
		bearing: float) -> void:
	light.light_color = colour
	light.light_energy = energy * (COMPATIBILITY_ENERGY if in_compatibility_renderer() else 1.0)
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
