// SPDX-License-Identifier: GPL-2.0-or-later
// Calm water of a harbour. Whatever it reflects stands below it a second
// time, upside down, and has been drawn before: the water shows that picture
// through its small waves. This works the same in every renderer.
shader_type spatial;
render_mode ambient_light_disabled, depth_draw_always, shadows_disabled;

#include "colour_space.gdshaderinc"
#include "weather.gdshaderinc"

uniform sampler2D before : hint_screen_texture, filter_linear, repeat_disable;
// Waves that repeat: RG their slopes, B foam.
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable;
// How near a wall or a hull is: 1 at it, 0 a few metres away.
uniform sampler2D shore : filter_linear, repeat_disable;
uniform vec4 shore_place = vec4(-80.0, -81.0, 160.0, 61.0);
uniform vec3 deep_water : source_color = vec3(0.2, 0.29, 0.27);
uniform vec3 shallow_water : source_color = vec3(0.3, 0.37, 0.31);
uniform float night_strength = 0.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 slope(vec2 at) {
	vec2 a = texture(waves, at / 7.3 + vec2(0.011, 0.017) * TIME).rg - 0.5;
	vec2 b = texture(waves, at.yx / 3.1 + vec2(-0.023, 0.014) * TIME).gr - 0.5;
	vec2 c = texture(waves, at / 19.0 + vec2(-0.006, 0.008) * TIME).rg - 0.5;
	return a * 0.5 + b * 0.3 + c * 0.55;
}

void fragment() {
	vec2 at = (place.xz - shore_place.xy) / shore_place.zw;
	float inside = step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y) * step(at.y, 1.0);
	float near_wall = texture(shore, at).r * inside;
	vec2 lean = slope(place.xz) * mix(0.34, 0.2, near_wall);
	if (wetness > 0.0) {
		// Drops break the mirror up: rings close by, a dull skin further off.
		lean += rings(place.xz, length(fwidth(place.xz)), TIME) * 0.5 * wetness;
		lean += (vec2(weather_noise(place.xz * 5.0 + TIME * 6.0),
				weather_noise(place.zx * 5.0 - TIME * 6.0)) - 0.5) * 0.1 * wetness;
	}
	vec3 normal = normalize(vec3(-lean.x, 1.0, -lean.y));
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	float steep = clamp(dot(normal, view), 0.0, 1.0);
	// Many waves in one pixel show the sky more than a flat surface would.
	float shows = 0.03 + 0.97 * pow(1.0 - steep, 4.0);
	float away = length(CAMERA_POSITION_WORLD - place);
	vec2 push = vec2(lean.x * 0.16, lean.y * 0.3 + 0.004) * clamp(26.0 / away, 0.15, 1.2);
	vec2 screen = clamp(SCREEN_UV + push, vec2(0.002), vec2(0.998));
	vec3 mirrored = as_light(texture(before, screen).rgb);
	float foam = smoothstep(0.86, 1.0, near_wall)
			* smoothstep(0.45, 0.75, texture(waves, place.xz / 1.7 + lean * 0.4).b);

	vec3 body = mix(as_light(deep_water), as_light(shallow_water), near_wall * 0.4)
			* mix(1.0, 0.62, near_wall);
	ALBEDO = as_colour(mix(body, vec3(0.62, 0.64, 0.6), foam * 0.55) * (1.0 - shows * 0.8));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = 0.09;
	vec3 dim = body * vec3(0.05, 0.075, 0.14) * night_strength * 0.1;
	EMISSION = on_top(mirrored * shows * (1.0 - foam * 0.5) + dim,
			as_light(ALBEDO) * 1.4 * step(night_strength, 0.01));
}

void light() {
	if (!(LIGHT_IS_DIRECTIONAL && SPECULAR_AMOUNT < 0.01)) {
		vec3 power = LIGHT_COLOR * FULL_POWER / PI;
		// Light goes into the water and comes back out of it, whatever way a
		// wave leans.
		// The lamps of a pitch are too far away and too low for that.
		DIFFUSE_LIGHT += as_colour(power * (0.45 * ATTENUATION + 0.2 * cloud_light)
				* (LIGHT_IS_DIRECTIONAL ? 1.0 : 0.0));
		vec3 between = normalize(LIGHT + VIEW);
		float h = max(dot(NORMAL, between), 0.0);
		SPECULAR_LIGHT += on_top(power * pow(h, 420.0) * 5.0 * ATTENUATION
				* SPECULAR_AMOUNT, vec3(0.2));
	}
}
