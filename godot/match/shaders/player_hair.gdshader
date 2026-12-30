// SPDX-License-Identifier: GPL-2.0-or-later
// The hair of a player. The texture holds the shape of the locks and how
// light each of them is; the colour comes from the game.
// blender/players/portrait.py makes it.
shader_type spatial;
// Beside the head one looks into the hair from below: it has an inside.
render_mode cull_disabled;

#include "player_light.gdshaderinc"
#include "weather.gdshaderinc"

uniform sampler2D hair_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hair : source_color = vec3(0.2, 0.13, 0.08);
// How much of it is grey, and how far it has drawn back at the temples.
uniform float grey = 0.0;
uniform float receding = 0.0;
// How far the end of a pony tail has swung from where it hangs.
uniform vec3 swing = vec3(0.0);

// How far inside the hairline a point is, in metres.
varying float inside;
varying float temple;

void vertex() {
	inside = (COLOR.g - 0.5) * 0.04;
	temple = at_temple(VERTEX);
	VERTEX += swing * COLOR.r * COLOR.r;
}

void fragment() {
	LIGHT_VERTEX = VERTEX + NORMAL * LIFT;
	if (inside < strands(UV2) - 0.002 + receding * temple) {
		discard;
	}
	vec3 lock = texture(hair_map, UV).rgb;
	float bright = lock.b * 1.7;
	vec3 colour = greyed(as_light(hair), grey, UV2, UV2.y);
	float rough = 0.55;
	drench(colour, rough, 0.8);
	// White hair lets more light through: its depths are not as dark.
	ALBEDO = as_colour(clamp(colour * mix(bright * bright, bright, grey * 0.7)
			+ 0.012 * bright, 0.0, 0.8));
	NORMAL_MAP = vec3(lock.rg, 1.0);
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	if (!FRONT_FACING) {
		ALBEDO *= 0.35;
		SPECULAR = 0.0;
	}
	AO = clamp(lock.b * 2.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
	skin_like = 0.0;
	cloth_like = 0.35;
}
