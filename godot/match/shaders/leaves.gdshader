// SPDX-License-Identifier: GPL-2.0-or-later
// Crowns of trees made in Blender: many small cards with a twig on each,
// from blender/harbour/trees.py. The light falls on the crown as a whole.
//
// COLOR rgb: where the crown looks at this card (0.5 is 0); a: its tint
// UV2 x: 1.004 + how much light of the sky reaches the card, 1 - y: the sun
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, depth_prepass_alpha;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode fog_disabled;
#endif

#include "air.gdshaderinc"
#include "weather.gdshaderinc"

uniform sampler2D twigs : source_color, filter_linear_mipmap, repeat_disable;
// Which twig: -1 for what the mesh says, else a tile of the picture.
uniform int tile = -1;
uniform float wind = 1.0;
uniform float lamps = 0.0;
uniform float flood = 0.0;
uniform vec2 flood_reach = vec2(40.0, 28.0);
uniform vec3 shade_colour = vec3(0.93, 1.0, 1.12);
uniform float night_strength = 0.0;
// How much more of the light of the night reaches what grows low and dense,
// whose twigs hide each other from the sky.
uniform float night_share = 1.0;

varying vec3 place;
varying vec3 leaf_paint;
varying vec2 open;
varying vec3 looks;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	leaf_paint = INSTANCE_CUSTOM.rgb * INSTANCE_CUSTOM.rgb;
	float own = COLOR.a * 255.0 / 15.0;
	leaf_paint *= 0.82 + 0.36 * own;
	leaf_paint.r *= 0.92 + 0.2 * fract(own * 7.3);
	open = vec2(max(UV2.x - 1.004, 0.0), clamp(1.0 - UV2.y, 0.0, 1.0));
	looks = normalize((MODELVIEW_MATRIX * vec4(COLOR.rgb * 2.0 - 1.0, 0.0)).xyz);
	float phase = place.x * 0.31 + place.z * 0.23;
	float bends = clamp((VERTEX.y - 1.5) * 0.02, 0.0, 0.12) * wind;
	VERTEX.x += (sin(TIME * 1.3 + phase) + 0.4 * sin(TIME * 3.7 + place.y * 2.1 + phase)) * bends;
	VERTEX.z += cos(TIME * 1.05 + phase * 1.4 + place.y) * bends * 0.7;
	if (tile >= 0) {
		UV = fract(UV * 2.0) * 0.5 + vec2(float(tile % 2), float(tile / 2)) * 0.5;
	}
}

void fragment() {
	vec4 twig = texture(twigs, UV);
	ALPHA = clamp((twig.a - 0.42) / max(fwidth(twig.a), 0.0001) + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 leaf = as_light(twig.rgb) * leaf_paint * 0.85;
	ROUGHNESS = 0.6;
	leaf *= 1.0 - 0.25 * wetness;
	if (snow > 0.0) {
		// It lies on the crown where that looks up, and on every twig a little.
		float up = (INV_VIEW_MATRIX * vec4(normalize(looks), 0.0)).y;
		float lies = snow * smoothstep(0.1, 0.62, up * 0.7 + open.x * 0.5
				+ (weather_noise(place.xz * 2.9 + place.y * 2.3) - 0.62) * 0.9
				+ (weather_noise(place.xy * 9.0 + place.z * 7.0) - 0.5) * 0.7
				+ (twig.g - 0.3) * 0.6);
		leaf = mix(leaf, snow_colour(place) * mix(0.6, 0.95, open.x), lies * 0.9);
		ROUGHNESS = 0.9;
	}
	float lost = haze(VERTEX);
	ALBEDO = as_colour(leaf * (1.0 - lost));
	NORMAL = normalize(looks);
	vec2 away = place.xz / flood_reach;
	float spill = flood * 0.18 * exp(-dot(away, away) * 2.2);
	// Once they are white they need less of it.
	vec3 glow = leaf * (vec3(0.4, 0.56, 0.86) * night_strength * night_share
			* mix(1.0, 0.4, snow) * open.x
			+ spill * open.x * vec3(2.4, 2.8, 3.2));
	EMISSION = through_air(glow, leaf * open.y * step(night_strength, 0.01), lost);
}

void light() {
	// The lamps of a pitch hardly reach the trees around it: what they spill is
	// in the glow above.
	if (LIGHT_IS_DIRECTIONAL && SPECULAR_AMOUNT >= 0.01) {
		vec3 power = LIGHT_COLOR * FULL_POWER / PI;
		float meets = dot(NORMAL, LIGHT);
		// Light goes round a crown and through its leaves.
		float round_it = clamp((meets + 0.35) / 1.35, 0.0, 1.0);
		float through = pow(clamp(-dot(VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 3.0) * 0.3;
		float seen = mix(0.35, 1.0, ATTENUATION) * open.y;
		DIFFUSE_LIGHT += as_colour(power * (round_it * seen + through * seen * 0.6)
				+ open.x * mix(shade_colour, vec3(0.95, 1.0, 1.07), max(wetness, snow))
				* dot(power, vec3(0.2126, 0.7152, 0.0722)) * cloud_light);
	}
}
