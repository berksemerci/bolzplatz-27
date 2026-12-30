// SPDX-License-Identifier: GPL-2.0-or-later
// Crowns of trees and hedges. The alpha of the vertex colour says how much
// a vertex sways in the wind: 0 at the foot of a crown, 1 at its top.
shader_type spatial;

#include "weather.gdshaderinc"

uniform float wind = 1.0;
uniform float flood = 0.0;
uniform vec2 flood_reach = vec2(40.0, 28.0);

varying vec3 world;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = world.x * 0.31 + world.z * 0.23;
	VERTEX.x += sin(TIME * 1.3 + phase) * 0.07 * COLOR.a * wind;
	VERTEX.z += cos(TIME * 1.05 + phase * 1.4) * 0.05 * COLOR.a * wind;
}

void fragment() {
	vec3 colour = to_linear(COLOR.rgb);
	ROUGHNESS = 1.0;
	colour *= 1.0 - 0.25 * wetness;
	if (snow > 0.0) {
		vec3 way = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		colour = mix(colour, snow_colour(world), snow * smoothstep(0.12, 0.5, way.y
				+ (weather_noise(world.xz * 3.1) - 0.5) * 0.35));
	}
	ALBEDO = colour;
	SPECULAR = 0.1;
	vec2 away = world.xz / flood_reach;
	EMISSION = colour * flood * 0.3 * exp(-dot(away, away) * 2.2)
			* clamp(1.0 + world.y / 12.0, 0.0, 1.0);
}
