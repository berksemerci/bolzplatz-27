// SPDX-License-Identifier: GPL-2.0-or-later
// The ground under the cage, which shows along the foot of its fence. All the
// other ground came out of Blender. Positions are in metres, as in the match.
shader_type spatial;

#include "weather.gdshaderinc"

uniform vec3 colour : source_color = vec3(0.7, 0.68, 0.64);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Light that spills out of the cage when the floodlights are on.
uniform float flood = 0.0;
uniform vec2 flood_reach = vec2(40.0, 28.0);
uniform vec3 flood_colour : source_color = vec3(0.85, 0.92, 1.0);

// What a bridge keeps dry: from one z to another, up to a height.
uniform vec3 shelter = vec3(0.0);

varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = ground;
	float pixel = max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	float blotch = texture(noise, p / 31.0).r;
	float grain = texture(noise, p / 3.3).r;
	vec3 floor_colour = colour * (0.88 + 0.2 * blotch + 0.1 * (grain - 0.5));

	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	float open = 1.0;
	if (shelter.z > 0.0) {
		// The wind carries a little of it under the bridge.
		float under = min(p.y - shelter.x, shelter.y - p.y);
		open = 1.0 - smoothstep(-0.2, 0.7, under + weather_noise(p * 1.1) - 0.5);
	}
	if (wetness > 0.0) {
		float hollow = weather_noise(p * 0.29) * 0.6 + weather_noise(p * 0.97) * 0.4;
		float damp = wetness * open;
		float water = smoothstep(0.66, 0.71, hollow) * damp;
		floor_colour *= (1.0 - 0.45 * damp) * (1.0 - 0.35 * water);
		ROUGHNESS = mix(mix(ROUGHNESS, 0.45, damp * 0.8), 0.04, water);
		SPECULAR = mix(mix(SPECULAR, 0.5, damp), 0.65, water);
		if (water > 0.0) {
			vec2 ring = rings(p, pixel, TIME) * water;
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(ring.x, 0.0, ring.y, 0.0)).xyz);
		}
	}
	if (snow > 0.0) {
		float patch = weather_noise(p * 0.21) * 0.5 + weather_noise(p * 1.7) * 0.3
				+ weather_noise(p * 6.1) * 0.2;
		float lies = snow * smoothstep(0.2, 0.42, patch + 0.12) * open;
		floor_colour = mix(floor_colour, snow_colour(vec3(p.x, 0.0, p.y)), lies);
		ROUGHNESS = mix(ROUGHNESS, 0.92, lies);
	}
	ALBEDO = floor_colour;
	vec2 away = p / flood_reach;
	EMISSION = floor_colour * flood_colour * flood * 0.55 * exp(-dot(away, away) * 2.2);
}
