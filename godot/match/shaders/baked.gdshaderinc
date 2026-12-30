// SPDX-License-Identifier: GPL-2.0-or-later
// What the shaders of a place made in Blender share: its materials, the
// paints a ground chooses, and light that was computed beforehand.
//
// The light of the sky and what other surfaces throw back is baked, as a
// share of the light of the sun (blender/harbour/bake.py). It is added where
// the sun itself is, so that it follows whatever sun a match has. The sun
// is worked out here as always, behind the shadows of whatever moves.
//
// UV   where a point lies on its material, in tiles
// UV2  where it lies on the light map; or, if x is above 1, its light by day
//      (x - 1) and how much of the sun it sees (1 - y)
// CUSTOM0  the same in the evening (xy) and at night (zw)
// COLOR rgb: the root of its paint; a: (material + 16 * who paints it) / 255

#include "air.gdshaderinc"
#include "weather.gdshaderinc"

uniform sampler2DArray colour_tiles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_tiles : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light_map : filter_linear_mipmap, repeat_disable;
// That of the day, whatever time it is: it knows what lies under a roof, where
// neither rain nor snow comes.
uniform sampler2D day_map : hint_default_white, filter_linear_mipmap, repeat_disable;
// Which light that is: 0 day, 1 evening, 2 night.
uniform int light_time = 0;
uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_enable;
uniform float sky_energy = 1.0;
// The mean colour of the baked light, for what carries only its amount.
uniform vec3 shade_colour = vec3(0.93, 1.0, 1.12);
// How strong the light of the lamps is that is baked for the night, and what
// the floodlights spill.
uniform float night_strength = 0.0;
uniform vec3 flood_light = vec3(0.7, 0.85, 1.0);
uniform float flood = 0.0;
uniform vec2 flood_reach = vec2(40.0, 28.0);
// The light of the pitch that runs out over an open ground: how strong it is
// at the edge, half the size of the pitch, and how far it reaches.
uniform float pool = 0.0;
uniform vec3 pool_light = vec3(1.0, 0.9, 0.74);
uniform vec2 pool_size = vec2(22.0, 12.0);
uniform float pool_reach = 6.5;
// From 0 by day to 1 at night.
uniform float lamps = 0.0;
uniform vec3 window_light : source_color = vec3(1.0, 0.78, 0.46);
uniform vec3 lamp_light : source_color = vec3(1.0, 0.86, 0.62);
// The paints of kit.py: accent, wall, wall_2, first, second, third.
uniform vec3 paints[6] : source_color;
// The material walls are made of, or -1 for the one they have.
uniform int wall_material = -1;

const float BRIGHTEST = 0.8;
const int COPY = 7;
const int GLASS = 8;
const int LIT_GLASS = 9;
const int LAMP = 10;

varying vec3 baked;
varying float seen_sun;
varying vec2 light_at;
varying vec2 day_at;

// The sky as a panorama is laid out: up is at the top, away from the camera
// of a match at both ends.
vec3 sky_towards(vec3 way, float blur) {
	vec2 at = vec2(atan(way.x, -way.z) / TAU, acos(clamp(way.y, -1.0, 1.0)) / PI);
	return as_light(textureLod(sky, at, blur).rgb) * sky_energy;
}

// Turns the slopes of a material into a normal, without tangents in the mesh.
vec3 bend(vec3 normal, vec3 vertex, vec2 uv, vec2 slopes) {
	vec3 dx = dFdx(vertex);
	vec3 dy = dFdy(vertex);
	vec2 du = dFdx(uv);
	vec2 dv = dFdy(uv);
	vec3 across = cross(dy, normal);
	vec3 along = cross(normal, dx);
	vec3 t = across * du.x + along * dv.x;
	vec3 b = across * du.y + along * dv.y;
	float turned = dot(dx, across) < 0.0 ? -1.0 : 1.0;
	float long = turned * inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-20));
	vec2 flat_part = slopes * 2.0 - 1.0;
	float up = sqrt(max(0.05, 1.0 - dot(flat_part, flat_part)));
	return normalize(t * long * flat_part.x - b * long * flat_part.y + normal * up);
}

// Where a corner has its light at this time of day.
vec2 pick_light(vec2 day, vec4 later) {
	return light_time == 0 || later.xy == vec2(0.0) ? day : (light_time == 1 ? later.xy : later.zw);
}

// The baked light of a point, and in `a` how much of the sun it sees.
vec4 read_light(vec2 uv2) {
	vec4 mapped = texture(light_map, uv2);
	if (uv2.x > 1.001) {
		float amount = max(uv2.x - 1.004, 0.0);
		// Under a lamp light is warm, away from it that of the night sky.
		vec3 tint = light_time == 2 ? mix(vec3(0.62, 0.92, 1.6), vec3(1.25, 0.94, 0.55),
				smoothstep(0.02, 0.08, amount)) : shade_colour;
		return vec4(amount * tint, clamp(1.0 - uv2.y, 0.0, 1.0));
	}
	return vec4(mapped.rgb * mapped.rgb * BRIGHTEST,
			clamp((mapped.a * 255.0 - 16.0) / 239.0, 0.0, 1.0));
}

float dull(vec3 colour) {
	return dot(colour, vec3(0.2126, 0.7152, 0.0722));
}

// Under clouds: no sun, and a sky that is as grey as it is bright. At night the
// baked light is that of the lamps and stays.
vec4 cloud_over(vec4 light_here) {
	float covered = max(wetness, snow);
	if (covered > 0.0 && light_time < 2) {
		light_here.rgb = mix(light_here.rgb,
				vec3(dull(light_here.rgb)) * vec3(0.95, 1.0, 1.07), covered * 0.8);
	}
	return light_here;
}

// How open a point is to what falls from the sky, from 0 to 1.
float under_sky() {
	float seen = day_at.x > 1.001 ? max(day_at.x - 1.004, 0.0)
			: dull(pow(texture(day_map, day_at).rgb, vec3(2.0))) * BRIGHTEST;
	return clamp(seen * 3.4, 0.0, 1.0);
}

// Rain and snow on something that was baked. Returns how much snow lies on it.
float weather_here(inout vec3 colour, inout float roughness, vec3 at, vec3 normal,
		mat4 to_world, float drinks) {
	if (wetness + snow <= 0.0) {
		return 0.0;
	}
	return weather(colour, roughness, at, normalize((to_world * vec4(normal, 0.0)).xyz), drinks,
			under_sky());
}

// What a smooth surface shows of the sky. `open` is how open the point is.
vec3 mirror(vec3 normal, vec3 view, mat4 to_world, float roughness, float open) {
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 5.0);
	float gloss = 1.0 - roughness;
	vec3 way = normalize((to_world * vec4(reflect(-view, normal), 0.0)).xyz);
	// Below the horizon there is ground, not sky.
	float above = smoothstep(-0.25, 0.1, way.y);
	way.y = abs(way.y);
	return sky_towards(normalize(way), roughness * 7.0)
			* (0.04 + 0.96 * edge * gloss) * gloss * open * mix(0.25, 1.0, above);
}

// The light a point gets without a sun: at night, and from the floodlights.
vec3 without_sun(vec3 colour, vec3 light, vec3 place) {
	vec2 away = place.xz / flood_reach;
	float spill = flood * 0.9 * exp(-dot(away, away) * 2.2);
	vec2 outside = max(abs(place.xz) - pool_size, 0.0);
	float near_pitch = pool * exp(-length(outside) / pool_reach);
	return colour * light * night_strength + colour * pool_light * near_pitch
			+ colour * min(dull(light) * 6.0, 1.0) * flood_light * spill * 0.2;
}

// About what a point sends back of the sun and of the baked light by day.
vec3 by_day(vec3 colour, vec3 light) {
	return colour * (light * 2.1 + seen_sun * 1.4) * step(night_strength, 0.01);
}


void light() {
	// A light without gloss stands in for the light that comes from all
	// around, which is baked here.
	if (LIGHT_IS_DIRECTIONAL && SPECULAR_AMOUNT < 0.01) {
		DIFFUSE_LIGHT += vec3(0.0);
	} else {
		vec3 power = LIGHT_COLOR * FULL_POWER / PI;
		float meets = max(dot(NORMAL, LIGHT), 0.0);
		float sun = LIGHT_IS_DIRECTIONAL ? 1.0 : 0.0;
		float seen = ATTENUATION * mix(1.0, seen_sun, sun);
		DIFFUSE_LIGHT += as_colour(power * meets * seen + baked * dull(power) * sun * cloud_light);
		vec3 between = normalize(LIGHT + VIEW);
		float a = max(ROUGHNESS * ROUGHNESS, 0.004);
		float h = max(dot(NORMAL, between), 0.0);
		float d = h * h * (a * a - 1.0) + 1.0;
		float spread = a * a / (d * d);
		float k = a * 0.5 + 0.0001;
		float v = max(dot(NORMAL, VIEW), 0.0);
		float dark = 0.25 / ((meets * (1.0 - k) + k) * (v * (1.0 - k) + k));
		float f = 0.04 + 0.96 * pow(1.0 - max(dot(LIGHT, between), 0.0), 5.0);
		SPECULAR_LIGHT += on_top(power * min(spread * dark * f * meets, 12.0) * seen
				* SPECULAR_AMOUNT, vec3(0.2));
	}
}
