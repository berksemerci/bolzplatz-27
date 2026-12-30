// SPDX-License-Identifier: GPL-2.0-or-later
// Asphalt, from pictures made in Blender (blender/pitch/asphalt.py): new and
// even, laid in three lanes with a joint between them, or old and mended,
// with patches of several ages, tar along their edges, cracks with moss in
// them and the stains of puddles. Without a fence new asphalt ends at a
// narrow edging of concrete, and old asphalt has broken off.
shader_type spatial;

#include "colour_space.gdshaderinc"
#include "pitch_lines.gdshaderinc"

#define COLOUR_KEPT 0.25
// Next to a red sky grey would look violet: a warm sun without blue in it.
#define LOW_SUN vec3(0.90, 1.18, 0.88)
#include "low_sun.gdshaderinc"

const float TILE = 2.0;
// Where the lanes of new asphalt meet, from the middle, and the one joint
// across them, where the work stopped for a night.
const float LANE = 4.4;
const float NIGHT = -8.6;
const float EDGING = 0.12;

// True for asphalt that was mended more than once.
uniform bool patched = false;
// Asphalt as it is on most of the floor, and tar that is still black.
uniform vec3 colour_a : source_color = vec3(0.24, 0.25, 0.27);
uniform vec3 colour_b : source_color = vec3(0.2, 0.21, 0.23);
uniform vec3 worn : source_color = vec3(0.45, 0.44, 0.42);
uniform vec3 line_colour : source_color = vec3(0.95, 0.95, 0.92);
uniform vec3 moss_colour : source_color = vec3(0.36, 0.42, 0.17);
uniform vec3 edging_colour : source_color = vec3(0.66, 0.64, 0.6);
// From 0, new, to 1, worn out.
uniform float wear_amount = 0.5;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec2 floor_half = vec2(23.0, 13.0);
// True if no fence stands around it.
uniform bool open_edge = false;
uniform sampler2D floor_light : hint_default_white, repeat_disable, filter_linear;
// Red: tone, green: stones that show once the tar is off them, blue: how
// high it stands.
uniform sampler2D asphalt_surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// The whole floor. Mended asphalt: how pale it is, tar, cracks. New asphalt:
// what is worn, dirt and scuffs (blender/pitch/court.py).
uniform sampler2D marks_picture : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;

#include "weather_floor.gdshaderinc"

varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
	upright = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 p = ground;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float pixel = max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	vec2 on_floor = p / (floor_half * 2.0) + 0.5;
	float blotch = texture(noise, p / 23.0).r;
	float fine = texture(noise, p / 6.1 + vec2(0.37, 0.11)).r;
	vec3 stuff = texture(asphalt_surface, p / TILE).rgb;
	// Again, larger and turned, so that nobody sees it repeat.
	vec3 again = texture(asphalt_surface, vec2(p.y, -p.x) / (TILE * 3.3) + 0.31).rgb;
	stuff.r += (again.r - 0.5) * 0.3;
	vec3 marks = texture(marks_picture, on_floor).rgb;
	vec3 near = direction(texture(asphalt_normal, p / TILE).rg);

	// How pale the tar has gone, how many stones show, and what is poured or
	// torn there.
	float age;
	float tar = 0.0;
	float cracks = 0.0;
	float dirt = 0.0;
	vec3 colour;
	if (patched) {
		age = clamp(marks.r + (wear_amount - 0.5) * 0.3, 0.0, 1.0);
		tar = smoothstep(0.25, 0.6, marks.g);
		cracks = marks.b;
		vec3 broad = direction(texture(relief, on_floor).rg);
		near.xy = near.xy * (0.55 + 0.6 * age) * (1.0 - 0.75 * tar) + broad.xy * 1.6;
		colour = mix(as_light(colour_b), as_light(colour_a), smoothstep(0.1, 0.55, age));
		colour = mix(colour, as_light(worn), smoothstep(0.5, 1.0, age) * 0.75);
	} else {
		float lane = p.y + 0.02 * sin(p.x * 0.7);
		float joint = abs(abs(lane) - LANE);
		float across = abs(p.x - NIGHT - 0.015 * sin(p.y * 1.3)) + step(LANE, abs(lane)) * 9.0;
		joint = min(joint, across);
		// The lanes were not laid on the same day: no two are quite as dark.
		float shade = lane > LANE ? 0.93 : (lane < -LANE ? 1.07 : (p.x > NIGHT ? 1.0 : 0.88));
		age = 0.10 + wear_amount * (0.75 * marks.r + 0.25 * again.b);
		cracks = 0.8 * (1.0 - smoothstep(0.006, 0.012 + pixel * 0.6, joint));
		tar = 0.55 * (1.0 - smoothstep(0.02, 0.045 + pixel * 0.5, joint)) * step(0.25, fine);
		dirt = marks.g * (0.25 + 0.85 * wear_amount);
		near.xy *= 0.55 * (1.0 - 0.7 * tar);
		// Tar is hardly blue, whatever colour a person has picked for it.
		colour = as_light(colour_a);
		vec3 grey = vec3(dot(colour, vec3(0.2126, 0.7152, 0.0722)));
		colour = mix(colour, grey * vec3(1.01, 1.0, 0.97), 0.45);
		colour *= shade * (0.96 + 0.08 * blotch);
		colour = mix(colour, as_light(worn), smoothstep(0.15, 0.75, age) * 0.7);
	}
	float tone = clamp(stuff.r, 0.0, 1.0) * 2.0;
	colour *= mix(1.0, tone * tone, patched ? 0.8 : 0.55);
	// Stones of the river, grey, brown and nearly white.
	float bare = stuff.g * smoothstep(0.15, 0.95, age);
	vec3 stone = as_light(worn) * mix(vec3(1.5, 1.42, 1.3), vec3(1.3, 1.36, 1.45), fine);
	colour = mix(colour, stone * (0.6 + 0.8 * stuff.r), bare * 0.55);
	colour = mix(colour, vec3(0.075, 0.068, 0.058), dirt * 0.45);

	// Everything that lies on the asphalt or is drawn on it goes on before the
	// tar and the cracks, which break it.
	Rope rope;
	float drawn = 0.0;
	if (line_kind == SCRAPED) {
		// Scratched with a piece of brick.
		drawn = by_hand(p, dx, dy).g * smoothstep(0.1, 0.55, stuff.b + 0.12) * (1.0 - 0.6 * cracks);
		colour = mix(colour, as_light(brick_colour) * (0.75 + 0.5 * stuff.r), drawn * 0.85);
	} else if (line_kind == CHALKED) {
		float trodden = patched ? 0.0 : marks.r * wear_amount;
		vec2 mouth = vec2(abs(p.x) - half_size.x + 1.2, p.y) / vec2(2.6, 2.6);
		trodden = max(trodden, exp(-dot(mouth, mouth)) * 0.8);
		drawn = chalk_left(by_hand(p, dx, dy).r, trodden, stuff.b);
		colour = mix(colour, as_light(line_colour) * (0.86 + 0.28 * stuff.r), drawn * 0.93);
	} else if (line_kind == PAINTED) {
		float brushed = by_hand(p, dx, dy).b;
		drawn = clamp(0.5 - lines(p) / pixel, 0.0, 1.0);
		// Years of soles take the paint off, off the high stones first.
		float gone = wear_amount * (0.60 + 0.4 * blotch) + (patched ? 0.12 : 0.0);
		gone += (patched ? 0.0 : marks.r * 0.5 * wear_amount) + stuff.g * 0.3 - brushed * 0.12;
		gone += (stuff.b - 0.5) * 0.7 + (again.b - 0.5) * 0.5;
		drawn *= 1.0 - 0.85 * smoothstep(0.45, 0.80, gone);
		drawn *= (1.0 - 0.9 * smoothstep(0.2, 0.7, cracks));
		colour = mix(colour, as_light(line_colour) * (0.66 + 0.5 * stuff.r), drawn * 0.92);
	}

	tar *= (patched ? 0.88 : 0.45) * (1.0 - drawn * 0.5);
	colour = mix(colour, as_light(colour_b) * 0.42, tar);
	colour *= 1.0 - 0.8 * cracks;
	if (patched) {
		// Moss finds the cracks that nobody walks on.
		float green = smoothstep(0.25, 0.7, cracks) * smoothstep(0.42, 0.62,
				texture(noise, p / 37.0 + vec2(0.3, 0.8)).r * 0.8 + fine * 0.3);
		colour = mix(colour, as_light(moss_colour) * (0.5 + 0.8 * stuff.b), green * 0.8);
	}
	ROUGHNESS = clamp(0.93 - 0.4 * tar - (1.0 - age) * 0.12 + 0.1 * bare, 0.3, 1.0);
	SPECULAR = 0.15;
	if (wetness > 0.0) {
		// Old asphalt has sunk here and there, and where it cracked.
		float sunk = clamp(1.0 - stuff.b + (patched ? 0.6 * cracks + 0.3 * age : 0.0), 0.0, 1.5);
		rain_on_floor(p, pixel, sunk, patched ? 0.6 : 0.63, 0.75, vec4(0.0), 0.035,
				TIME, colour,
				ROUGHNESS, SPECULAR, near);
	}
	if (snow > 0.0) {
		snow_over_floor(p, 1.0 - stuff.b, colour, ROUGHNESS, SPECULAR, near);
	}
	rope_at = vec4(99.0, 0.0, 1.0, 0.0);
	roped = 0.0;
	if (line_kind == ROPED) {
		rope = laid_rope(p, dx, dy, pixel);
		colour = under_rope(colour, rope, as_light(rope_colour));
		rope_at = vec4(rope.across, rope.past, rope.side);
		roped = rope.cover;
		ROUGHNESS = mix(ROUGHNESS, 1.0, rope.cover);
	}

	if (open_edge) {
		vec2 inwards = floor_half - abs(p);
		float left = min(inwards.x, inwards.y);
		if (patched) {
			// It breaks off in lumps, and crumbs of it lie about.
			float bite = texture(noise, p / 41.0 + vec2(0.7, 0.2)).r * 0.55
					+ texture(noise, p / 13.0).r * 0.24 + fine * 0.10;
			left -= bite;
			float crumbs = textureLod(asphalt_surface, p / 9.0 + 0.13, 1.0).b;
			if (left < 0.0 && crumbs < 0.66 - left * 0.8) {
				discard;
			}
			float side = 1.0 - smoothstep(0.0, 0.05, left);
			colour *= 1.0 - 0.6 * side * step(0.0, left);
			vec2 outwards = inwards.x < inwards.y ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y));
			near = mix(near, normalize(vec3(outwards.x, -outwards.y, 0.9)), side * step(0.0, left) * 0.7);
		} else {
			// Edging stones of a metre, set in mortar.
			float edge = 1.0 - smoothstep(EDGING, EDGING + pixel, left);
			float seam = 1.0 - smoothstep(0.008, 0.014 + pixel, abs(left - EDGING));
			float along = inwards.x < inwards.y ? p.y : p.x;
			seam = max(seam, edge * (1.0 - smoothstep(0.004, 0.010 + pixel * 0.5,
					abs(fract(along) - 0.5))));
			colour = mix(colour, as_light(edging_colour) * (0.7 + 0.6 * stuff.r)
					* (0.85 + 0.3 * fine), edge);
			colour *= 1.0 - 0.6 * seam;
			ROUGHNESS = mix(ROUGHNESS, 0.95, edge);
		}
	}
	near = normalize(vec3(near.xy, max(near.z, 0.2)));
	if (line_kind == ROPED) {
		near = bent_by_rope(near, rope);
	}
	NORMAL_MAP = near * 0.5 + 0.5;
	ALBEDO = as_colour(colour);
	AO = texture(floor_light, on_floor).r;
	AO_LIGHT_AFFECT = 0.15;
}
