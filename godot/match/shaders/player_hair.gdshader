// SPDX-License-Identifier: GPL-2.0-or-later
// The hair of a player. The texture holds the shape of the locks and how
// light each of them is; the colour comes from the game.
// blender/players/portrait.py makes it.
shader_type spatial;

#include "player_light.gdshaderinc"

uniform sampler2D hair_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hair : source_color = vec3(0.2, 0.13, 0.08);
// How far the end of a pony tail has swung from where it hangs.
uniform vec3 swing = vec3(0.0);

// How far inside the hairline a point is, in metres.
varying float inside;

void vertex() {
	inside = (COLOR.g - 0.5) * 0.04;
	VERTEX += swing * COLOR.r * COLOR.r;
}

void fragment() {
	LIGHT_VERTEX = VERTEX + NORMAL * LIFT;
	if (inside < strands(UV2) - 0.002) {
		discard;
	}
	vec3 lock = texture(hair_map, UV).rgb;
	float bright = lock.b * 1.7;
	ALBEDO = as_colour(clamp(as_light(hair) * bright * bright + 0.012 * bright, 0.0, 0.8));
	NORMAL_MAP = vec3(lock.rg, 1.0);
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	AO = clamp(lock.b * 2.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
	skin_like = 0.0;
	cloth_like = 0.35;
}
