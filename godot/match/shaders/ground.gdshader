// SPDX-License-Identifier: GPL-2.0-or-later
// The ground around the cage, painted on one flat plane: the island the cage
// stands on, streets with pavements past its four sides, the land beyond
// them, and patches of other ground on top: lawns, water, garden beds,
// gravel. `xz` positions are in metres, as in the match.
shader_type spatial;

#include "weather.gdshaderinc"

// What a piece of ground is made of. StadiumView.Floor has the same list.
const int GRASS = 0;
const int WATER = 1;
const int BEDS = 2;
const int HARD = 3;
const int GRAVEL = 4;
const int SLABS = 5;
const int SETTS = 6;
const int FELT = 7;

// The island: centre and half size.
uniform vec4 island = vec4(0.0, -1.0, 31.0, 20.0);
uniform float street_width = 7.0;
// Which streets there are: past the far side, the near side, the left end
// and the right end.
uniform vec4 streets = vec4(1.0);
// The island and the land beyond the streets: a colour, not gamma-encoded,
// and in `a` what it is made of. Neither can be water.
uniform vec4 island_look = vec4(0.448, 0.42, 0.367, 5.0);
uniform vec4 outside_look = vec4(0.448, 0.42, 0.367, 5.0);
// 1 draws a kerb around the island where no street runs past it.
uniform float island_kerb = 0.0;
// Patches: centre and half size each, and a look as above.
uniform vec4 patches[32];
uniform vec4 patch_look[32];
uniform int patch_count = 0;
uniform vec3 asphalt : source_color = vec3(0.33, 0.34, 0.37);
uniform vec3 kerb : source_color = vec3(0.8, 0.79, 0.76);
uniform vec3 marking : source_color = vec3(0.86, 0.86, 0.82);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Light that spills out of the cage when the floodlights are on.
uniform float flood = 0.0;
uniform vec2 flood_reach = vec2(40.0, 28.0);
uniform vec3 flood_colour : source_color = vec3(0.85, 0.92, 1.0);

// What a bridge keeps dry: from one z to another, up to a height.
uniform vec3 shelter = vec3(0.0);

varying vec2 ground;
varying float height;

float box(vec2 p, vec2 half_extent) {
	vec2 d = abs(p) - half_extent;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// 1 on a line of the given width at every multiple of `spacing`.
float grid_line(float x, float spacing, float width, float pixel) {
	float to_line = abs(fract(x / spacing + 0.5) - 0.5) * spacing;
	float seen = max(width, pixel);
	return clamp((seen * 0.5 - to_line) / pixel + 0.5, 0.0, 1.0) * (width / seen);
}

// The colour of ground of one kind at `p`. `shine` comes back as 1 for
// ground that mirrors the sky.
vec3 floor_colour(int kind, vec3 base, vec2 p, float pixel, float blotch, float grain,
		float time, out float shine) {
	shine = 0.0;
	if (kind == GRASS) {
		return base * (0.82 + 0.3 * blotch + 0.12 * (grain - 0.5));
	}
	if (kind == WATER) {
		vec2 drift = vec2(time * 0.05, time * 0.031);
		float ripple = 0.6 * texture(noise, p / 9.0 + drift).r
				+ 0.4 * texture(noise, p / 4.3 - drift * 1.4 + vec2(0.4, 0.7)).r;
		shine = 1.0;
		return base * (0.78 + 0.4 * ripple) + vec3(0.1) * smoothstep(0.68, 0.8, ripple);
	}
	if (kind == BEDS) {
		// Rows of plants on dug earth. Far away the rows run into each other.
		float row = abs(fract(p.y / 0.7) - 0.5) * 2.0;
		float plants = mix(0.45, smoothstep(0.75, 0.3, row), clamp(0.3 / pixel, 0.0, 1.0));
		vec3 earth = base * (0.82 + 0.22 * grain + 0.1 * blotch);
		return mix(earth, vec3(0.07, 0.19, 0.05) * (0.7 + 0.6 * blotch), plants * 0.85);
	}
	if (kind == HARD) {
		return base * (0.88 + 0.2 * blotch + 0.1 * (grain - 0.5));
	}
	if (kind == GRAVEL) {
		float stones = texture(noise, p / 0.8 + vec2(0.19, 0.83)).r;
		return base * (0.8 + 0.26 * stones + 0.12 * blotch);
	}
	if (kind == SETTS) {
		// Small stones in rows, each row half a stone along from the last.
		vec2 stone = p / vec2(0.26, 0.17);
		stone.x += 0.5 * floor(stone.y);
		float tint = texture(noise, stone / 64.0).r;
		float joints = max(grid_line(stone.x * 0.26, 0.26, 0.03, pixel),
				grid_line(p.y, 0.17, 0.03, pixel));
		return base * (0.8 + 0.26 * tint + 0.1 * blotch) * (1.0 - 0.3 * joints);
	}
	if (kind == FELT) {
		// Roofing laid in strips.
		return base * (0.9 + 0.12 * blotch + 0.08 * (grain - 0.5))
				* (1.0 - 0.25 * grid_line(p.x, 1.0, 0.05, pixel));
	}
	vec3 paved = base * (0.9 + 0.16 * blotch + 0.05 * (grain - 0.5));
	float joints = max(grid_line(p.x, 1.5, 0.03, pixel), grid_line(p.y, 1.5, 0.03, pixel));
	return paved * (1.0 - 0.16 * joints);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground = world.xz;
	height = world.y;
}

void fragment() {
	vec2 p = ground;
	float pixel = max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	float blotch = texture(noise, p / 31.0).r;
	float grain = texture(noise, p / 3.3).r;
	vec2 q = p - island.xy;
	float shine = 0.0;
	float unused;

	vec2 past = abs(q) - island.zw;
	float beyond = max(past.x, past.y);
	vec3 colour = mix(
			floor_colour(int(island_look.a + 0.5), island_look.rgb, p, pixel, blotch, grain,
					TIME, unused),
			floor_colour(int(outside_look.a + 0.5), outside_look.rgb, p, pixel, blotch, grain,
					TIME, unused),
			clamp(beyond / pixel + 0.5, 0.0, 1.0));
	colour = mix(colour, kerb, island_kerb * clamp((0.09 - abs(beyond)) / pixel + 0.5, 0.0, 1.0));

	// Streets run past the island as far as one can see.
	vec2 positive = step(vec2(0.0), q);
	float has_x = mix(streets.z, streets.w, positive.x);
	float has_z = mix(streets.x, streets.y, positive.y);
	float in_street_x = min(past.x, street_width - past.x) - (1.0 - has_x) * 1e4;
	float in_street_z = min(past.y, street_width - past.y) - (1.0 - has_z) * 1e4;
	float street = max(in_street_x, in_street_z);
	float on_street = clamp(street / pixel + 0.5, 0.0, 1.0);
	vec3 road = asphalt * (0.88 + 0.2 * blotch + 0.1 * (grain - 0.5));
	// A broken line down the middle of each street.
	float mid_x = abs(past.x - street_width * 0.5);
	float mid_z = abs(past.y - street_width * 0.5);
	float dashes_x = step(0.5, fract(p.y / 5.0)) * clamp((0.07 - mid_x) / pixel + 0.5, 0.0, 1.0);
	float dashes_z = step(0.5, fract(p.x / 5.0)) * clamp((0.07 - mid_z) / pixel + 0.5, 0.0, 1.0);
	float crossing = step(0.0, in_street_x) * step(0.0, in_street_z);
	road = mix(road, marking, max(dashes_x * step(in_street_z, 0.0),
			dashes_z * step(in_street_x, 0.0)) * (1.0 - crossing) * 0.8);
	colour = mix(colour, road, on_street);
	colour = mix(colour, kerb, clamp((0.09 - abs(street)) / pixel + 0.5, 0.0, 1.0));

	for (int i = 0; i < patch_count; i++) {
		int kind = int(patch_look[i].a + 0.5);
		float edge = box(p - patches[i].xy, patches[i].zw);
		if (kind <= BEDS) {
			// Lawns, water and beds have round corners and a kerb around them.
			edge -= 0.25;
			colour = mix(colour, kerb, clamp((0.12 - edge) / pixel + 0.5, 0.0, 1.0));
		}
		float cover = clamp(-edge / pixel + 0.5, 0.0, 1.0);
		if (cover > 0.0) {
			float mirrors;
			colour = mix(colour, floor_colour(kind, patch_look[i].rgb, p, pixel, blotch, grain,
					TIME, mirrors), cover);
			shine = mix(shine, mirrors, cover);
		}
	}

	ROUGHNESS = mix(0.95, 0.08, shine);
	SPECULAR = mix(0.2, 0.7, shine);
	float open = 1.0;
	if (shelter.z > 0.0) {
		// Wheels and the wind carry a little of it under the bridge.
		float under = min(p.y - shelter.x, shelter.y - p.y);
		open = 1.0 - smoothstep(-0.2, 0.7, under + weather_noise(p * 1.1) - 0.5);
	}
	if (wetness > 0.0) {
		// Puddles stand in the streets, seldom on what drinks.
		float hollow = weather_noise(p * 0.29) * 0.6 + weather_noise(p * 0.97) * 0.4
				+ 0.08 * on_street;
		float damp = wetness * (1.0 - shine) * open;
		float water = smoothstep(0.66, 0.71, hollow) * damp;
		colour *= (1.0 - 0.45 * damp) * (1.0 - 0.35 * water);
		ROUGHNESS = mix(mix(ROUGHNESS, 0.45, damp * 0.8), 0.04, water);
		SPECULAR = mix(mix(SPECULAR, 0.5, damp), 0.65, water);
		if (water + shine > 0.0) {
			vec2 ring = rings(p, pixel, TIME) * max(water, shine);
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(ring.x, 0.0, ring.y, 0.0)).xyz);
		}
	}
	if (snow > 0.0) {
		float patch = weather_noise(p * 0.21) * 0.5 + weather_noise(p * 1.7) * 0.3
				+ weather_noise(p * 6.1) * 0.2;
		// Wheels have worn four tracks into the snow of a street.
		float wheel_x = abs(abs(abs(past.x - street_width * 0.5) - 1.75) - 0.75);
		float wheel_z = abs(abs(abs(past.y - street_width * 0.5) - 1.75) - 0.75);
		float wheels = max(smoothstep(0.55, 0.2, wheel_x) * step(0.0, in_street_x),
				smoothstep(0.55, 0.2, wheel_z) * step(0.0, in_street_z));
		float lies = snow * smoothstep(0.2, 0.42, patch + 0.12 - 0.3 * wheels) * (1.0 - shine);
		lies *= mix(1.0, 0.8, on_street) * open;
		colour = mix(colour * mix(1.0, 0.6, wheels * open), snow_colour(vec3(p.x, 0.0, p.y)), lies);
		ROUGHNESS = mix(ROUGHNESS, 0.92, lies);
	}
	ALBEDO = colour;
	vec2 away = p / flood_reach;
	EMISSION = colour * flood_colour * flood * 0.55 * exp(-dot(away, away) * 2.2)
			* (1.0 - shine) * step(-1.0, height);
}
