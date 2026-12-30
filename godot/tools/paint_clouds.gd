# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Paints the skies of rain and snow, one for each time of day: a closed cover
## of cloud, laid out like the panoramas of fine weather (blender/sky), and
## saves them in art/sky. Needs a window:
##
##     godot --path godot --script res://tools/paint_clouds.gd
##
## Import the project again afterwards. The clouds are worked out by a shader
## from noise of its own and are the same every time.

const SIZE := Vector2i(2048, 1024)
const QUALITY := 0.92
## For every time of day: the light and the dark parts of the cloud, what shines
## through it where the sun is, what the horizon and the ground look like, all as
## they are written.
const SKIES := {
	"day_clouds": [Color(0.79, 0.81, 0.84), Color(0.52, 0.56, 0.61), Color(0.93, 0.93, 0.92),
			Color(0.77, 0.79, 0.81), Color(0.36, 0.36, 0.35)],
	"evening_clouds": [Color(0.52, 0.53, 0.6), Color(0.27, 0.3, 0.39), Color(0.75, 0.6, 0.55),
			Color(0.6, 0.54, 0.55), Color(0.2, 0.2, 0.22)],
	"night_clouds": [Color(0.17, 0.17, 0.2), Color(0.075, 0.085, 0.12), Color(0.17, 0.17, 0.2),
			Color(0.3, 0.24, 0.2), Color(0.06, 0.06, 0.07)],
}
const CODE := """
shader_type canvas_item;

uniform vec3 pale;
uniform vec3 dark;
uniform vec3 sunny;
uniform vec3 horizon;
uniform vec3 below;

float chance(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(chance(cell), chance(cell + vec2(1.0, 0.0)), f.x),
			mix(chance(cell + vec2(0.0, 1.0)), chance(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float heaps(vec2 p) {
	float sum = 0.0;
	float share = 0.5;
	for (int i = 0; i < 7; i++) {
		sum += noise(p) * share;
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 17.1;
		share *= 0.52;
	}
	return sum;
}

void fragment() {
	float turn = (UV.x - 0.5) * TAU;
	float rise = (0.5 - UV.y) * PI;
	// Both ends look towards negative z.
	vec3 way = vec3(-sin(turn) * cos(rise), sin(rise), cos(turn) * cos(rise));
	// The cover is a level sheet far above: it runs together at the horizon.
	float up = max(way.y, 0.0);
	vec2 p = way.xz / (up + 0.09) * 1.15;
	vec2 pushed = vec2(heaps(p * 0.5 + 3.1), heaps(p * 0.5 + 41.7)) - 0.5;
	vec2 q = p * vec2(0.62, 1.0) + pushed * 0.9;
	float thick = heaps(q);
	float wide = heaps(p * 0.23 + 71.3);
	float body = smoothstep(0.22, 0.78, thick * 0.6 + wide * 0.4);
	// The side of a heap towards the light is pale, the other one dark.
	float lean = heaps(q + vec2(-0.13, 0.1)) - thick;
	vec3 colour = mix(pale, dark, body);
	colour *= 1.0 + clamp(lean * 0.75, -0.1, 0.1);
	vec3 sun = normalize(vec3(-0.72, 0.62, 0.32));
	float near_sun = pow(max(dot(way, sun), 0.0), 5.0);
	colour = mix(colour, sunny, near_sun * (0.62 - 0.4 * body));
	// Far away rain and snow hide the clouds.
	colour = mix(horizon, colour, smoothstep(0.0, 0.3, up));
	colour = mix(colour, below, smoothstep(0.005, -0.09, way.y));
	COLOR = vec4(colour + (chance(UV * 4096.0) - 0.5) / 255.0, 1.0);
}
"""


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run this with a window.")
		quit(1)
		return
	_paint.call_deferred()


func _paint() -> void:
	var viewport := SubViewport.new()
	viewport.size = SIZE * 2
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var sheet := ColorRect.new()
	sheet.size = Vector2(SIZE * 2)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = CODE
	sheet.material = material
	viewport.add_child(sheet)
	for name: String in SKIES:
		var colours: Array = SKIES[name]
		for i in 5:
			var colour: Color = colours[i]
			material.set_shader_parameter(["pale", "dark", "sunny", "horizon", "below"][i],
					Vector3(colour.r, colour.g, colour.b))
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := viewport.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		var path := "res://art/sky/%s.webp" % name
		print("%s: %s" % [path, error_string(picture.save_webp(path, true, QUALITY))])
	quit()
