// SPDX-License-Identifier: GPL-2.0-or-later
// Houses and street furniture with their colour in the vertices. The alpha
// of the vertex colour says what a face is:
//   1.0           an ordinary face
//   0.75          window glass that stays dark
//   0.3 to 0.65   window glass that is lit at night, the sooner the lower
//   0.0           the glass of a lamp
shader_type spatial;

#include "weather.gdshaderinc"

// From 0 by day to 1 at night.
uniform float lamps = 0.0;
uniform vec3 window_light : source_color = vec3(1.0, 0.78, 0.46);
uniform vec3 lamp_light : source_color = vec3(1.0, 0.9, 0.72);
// Light that spills out of the cage when the floodlights are on.
uniform float flood = 0.0;
uniform vec2 flood_reach = vec2(40.0, 28.0);
// What a bridge keeps dry: from one z to another, up to a height.
uniform vec3 shelter = vec3(0.0);

varying vec3 world;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 colour = to_linear(COLOR.rgb);
	float kind = COLOR.a;
	float glass = 1.0 - step(0.9, kind);
	float lamp = 1.0 - step(0.1, kind);
	float lit_window = step(0.2, kind) * (1.0 - step(0.7, kind))
			* step((kind - 0.3) / 0.35 * 0.85 + 0.1, lamps);
	ROUGHNESS = mix(0.9, 0.25, glass);
	bool dry = world.z > shelter.x && world.z < shelter.y && world.y < shelter.z;
	if (wetness + snow > 0.0 && !dry) {
		weather(colour, ROUGHNESS, world, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz),
				0.8 * (1.0 - glass), 1.0);
	}
	ALBEDO = mix(colour, colour * 0.25, lit_window);
	SPECULAR = mix(0.3, 0.6, glass);
	vec2 away = world.xz / flood_reach;
	// The light does not reach what lies far below a cage on a roof.
	float reached = clamp(1.0 + world.y / 12.0, 0.0, 1.0);
	vec3 glow = colour * flood * 0.3 * exp(-dot(away, away) * 2.2) * (1.0 - glass) * reached;
	glow += window_light * lit_window * (0.9 + 0.9 * colour.b) * 1.5;
	glow += lamp_light * lamp * step(0.3, lamps) * 5.0;
	EMISSION = glow;
}
