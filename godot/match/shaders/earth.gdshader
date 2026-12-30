// SPDX-License-Identifier: GPL-2.0-or-later
// The bare earth of an empty lot, from pictures made in Blender: as it was
// found (blender/pitch/earth.py), with its ruts filled and raked, or rolled
// until it is hard (blender/pitch/levelled.py). Its first lines were scraped
// with a heel: a groove down to the damp earth, and what came out of it
// heaped along both sides. Without a fence around it the floor frays out
// into what lies beyond.
shader_type spatial;

#include "colour_space.gdshaderinc"
#include "pitch_lines.gdshaderinc"

#define COLOUR_KEPT 0.55
#define LOW_SUN vec3(1.0)
#include "low_sun.gdshaderinc"

// As GroundData.PitchSurface counts them.
const int EARTH = 5;
const int LEVELLED = 6;
const int PACKED = 7;

const float TILE = 3.0;
// How long the picture of one pull of the rake is, and how far one is from
// the next.
const vec2 PULL = vec2(3.2, 1.6);
// How wide the roller is.
const float ROLLER = 1.3;

uniform int surface = 5;
// Dry earth and damp earth.
uniform vec3 colour_a : source_color = vec3(0.56, 0.46, 0.34);
uniform vec3 colour_b : source_color = vec3(0.48, 0.38, 0.28);
uniform vec3 grass_colour : source_color = vec3(0.41, 0.46, 0.22);
uniform vec3 line_colour : source_color = vec3(0.85, 0.77, 0.6);
// From 0, a lot that is overgrown, to 1, one where nothing grows any more.
uniform float wear_amount = 0.5;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Half the size of the whole floor.
uniform vec2 floor_half = vec2(23.0, 13.0);
uniform bool frayed = false;
uniform sampler2D floor_light : hint_default_white, repeat_disable, filter_linear;
// Red: tone, green: stones, blue: how high it stands.
uniform sampler2D earth_surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// The whole floor: its hollows and ruts, and what is where on it. Red: pale
// dust, green: grass, blue: damp. On rolled earth red is where feet have
// polished it and blue where dust lies.
uniform sampler2D earth_relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_marks : repeat_disable, filter_linear_mipmap_anisotropic;
// What somebody has made of it: one pull of the rake, or rolled earth, whose
// green is not stones but hairline cracks.
uniform sampler2D made_surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D made_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

#include "weather_floor.gdshaderinc"

varying vec2 ground;

// The earth under a rake that was pulled beside itself again and again.
struct Pull {
	vec3 stuff;
	vec3 bent;
	float shade;
};

Pull pull_of_rake(vec2 p, vec2 dx, vec2 dy, float slant, float other) {
	vec2 side = vec2(cos(slant), sin(slant));
	vec2 way = vec2(-side.y, side.x);
	vec2 q = vec2(dot(p, side), dot(p, way));
	// The way back beside the way there.
	float u = (q.x + 0.34 * sin(q.y * 0.33 + 1.0) + 0.09 * sin(q.y * 0.83 + q.x * 0.3)) / PULL.y;
	float number = floor(u);
	float back = mod(number, 2.0) * 2.0 - 1.0;
	float chance = textureLod(noise, vec2(number * 0.371 + 0.09, 0.61 + other), 0.0).r;
	vec2 uv = vec2(q.y * back / PULL.x + chance * 7.0, u);
	vec2 uv_dx = vec2(dot(dx, way) * back / PULL.x, dot(dx, side) / PULL.y);
	vec2 uv_dy = vec2(dot(dy, way) * back / PULL.x, dot(dy, side) / PULL.y);
	Pull pull;
	pull.stuff = textureGrad(made_surface, uv, uv_dx, uv_dy).rgb;
	vec3 bent = direction(textureGrad(made_normal, uv, uv_dx, uv_dy).rg);
	// The arm that pulls it tires: the furrows fade out, and begin again.
	float hard = smoothstep(0.30, 0.70, texture(noise, vec2(number * 0.37 + other, q.y / 110.0)).r);
	pull.stuff.rb = mix(vec2(0.5), pull.stuff.rb, 0.35 + 0.65 * hard);
	vec2 slope = (way * bent.x * back - side * bent.y) * (0.25 + 0.75 * hard);
	pull.bent = vec3(slope.x, -slope.y, bent.z);
	pull.shade = 1.0 + back * 0.022 + (chance - 0.5) * 0.04;
	return pull;
}

void vertex() {
	ground = VERTEX.xz;
	upright = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 p = ground;
	vec2 on_floor = p / (floor_half * 2.0) + 0.5;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float pixel = max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	float fine = texture(noise, p / 6.1 + vec2(0.37, 0.11)).r;
	if (frayed) {
		vec2 inwards = floor_half - abs(p);
		float left = min(inwards.x, inwards.y) / 1.5;
		if (left < fine * 0.7 + texture(noise, p / 1.3).r * 0.3) {
			discard;
		}
	}

	vec3 marks = texture(earth_marks, on_floor).rgb;
	vec3 stuff;
	vec3 near;
	float strip = 1.0;
	float cracks = 0.0;
	float polish = 0.0;
	if (surface == PACKED) {
		stuff = texture(made_surface, p / TILE).rgb;
		vec3 again = texture(made_surface, vec2(p.y, -p.x) / (TILE * 2.7) + 0.31).rgb;
		cracks = stuff.g;
		// The cracks of the larger picture would be far too wide.
		again.rb = mix(again.rb, vec2(0.5), smoothstep(0.03, 0.2, again.g));
		stuff = vec3(stuff.r + (again.r - 0.5) * 0.5, 0.0, stuff.b + (again.b - 0.5) * 0.4);
		near = direction(texture(made_normal, p / TILE).rg);
		// One lap of the roller beside the other.
		float lap = (p.y + 0.10 * sin(p.x * 0.21)) / ROLLER;
		strip = 0.97 + 0.06 * textureLod(noise, vec2(floor(lap) * 0.371 + 0.11, 0.33), 0.0).r;
		strip *= 1.0 - 0.07 * smoothstep(0.44, 0.5, abs(fract(lap) - 0.5));
	} else {
		stuff = texture(earth_surface, p / TILE).rgb;
		// Again, larger and turned, so that nobody sees it repeat.
		vec3 again = texture(earth_surface, vec2(p.y, -p.x) / (TILE * 2.7) + 0.31).rgb;
		stuff.r += (again.r - 0.5) * 0.5;
		stuff.b += (again.b - 0.5) * 0.4;
		near = texture(earth_normal, p / TILE).rgb * 2.0 - 1.0;
	}
	if (surface == LEVELLED) {
		// Most of it was raked to and fro, and some of it again at a slant.
		Pull straight = pull_of_rake(p, dx, dy, 0.05, 0.0);
		Pull slanted = pull_of_rake(p, dx, dy, 0.60, 0.43);
		float over = smoothstep(0.50, 0.66, texture(noise, p / 170.0 + vec2(0.17, 0.52)).r);
		vec3 raked = mix(straight.stuff, slanted.stuff, over);
		vec3 bent = mix(straight.bent, slanted.bent, over);
		raked.r += (stuff.r - 0.5) * 0.25;
		// Feet have trodden it flat where the game goes on.
		float flat_again = smoothstep(0.25, 0.75, marks.r + (stuff.b - 0.5) * 0.35);
		stuff = mix(raked, stuff, flat_again * 0.85);
		near = mix(bent, direction(near.xy * 0.5 + 0.5), flat_again * 0.85);
		strip = mix(mix(straight.shade, slanted.shade, over), 1.0, flat_again);
		// Turned over all alike: what was damp has dried.
		marks.b *= 0.35;
	}

	vec3 dry = as_light(colour_a);
	vec3 damp = as_light(colour_b);
	vec3 colour;
	float wet = marks.b;
	if (surface == PACKED) {
		// Pressed earth is pale and even; dust makes it paler still.
		wet = 0.0;
		colour = mix(damp, dry, 0.75 + 0.5 * stuff.b);
		colour = mix(colour, vec3(dot(dry, vec3(0.3, 0.6, 0.1))) * vec3(1.62, 1.44, 1.18),
				marks.b * 0.55 + 0.12);
		polish = marks.r * (0.45 + 0.55 * wear_amount);
		colour = mix(colour, dry * vec3(0.90, 0.86, 0.80), polish * 0.75);
	} else {
		colour = mix(dry, damp, clamp(marks.b + (0.5 - stuff.b) * 0.35, 0.0, 1.0));
		colour = mix(colour, dry * 1.28, marks.r * (0.35 + 0.5 * wear_amount));
	}
	float tone = clamp(stuff.r, 0.0, 1.0) * 2.0;
	colour *= tone * tone * strip;
	// Stones are greyer than the earth they lie in.
	colour = mix(colour, vec3(dot(colour, vec3(0.3, 0.6, 0.1))) * vec3(1.12, 1.06, 0.98),
			stuff.g * 0.7);
	colour *= 1.0 - 0.72 * cracks;

	// Weeds grow in the hollows between the clods first.
	float grown = marks.g * (1.5 - 0.7 * wear_amount);
	float blades = texture(noise, p / vec2(0.9, 1.4)).r;
	grown = smoothstep(0.3, 0.62, grown + (blades - 0.5) * 0.45 - (stuff.b - 0.5) * 0.3);
	vec3 weed = as_light(grass_colour) * (0.55 + 0.9 * blades) * mix(vec3(1.0),
			vec3(1.35, 1.12, 0.8), fine);
	colour = mix(colour, weed, grown * 0.85);

	// How flat a line has made the ground.
	float smoothed = 0.0;
	Rope rope;
	rope_at = vec4(99.0, 0.0, 1.0, 0.0);
	roped = 0.0;
	if (line_kind == SCRAPED) {
		// A heel does not draw as straight as a brush, nor press as hard all along.
		vec2 slip = vec2(texture(noise, p / 21.0 + vec2(0.2, 0.7)).r,
				texture(noise, p / 21.0 + vec2(0.8, 0.3)).r) - 0.5;
		float away = lines(p + slip * 0.13) + (fine - 0.5) * 0.035;
		float pressed = smoothstep(0.12, 0.4, texture(noise, p / 9.0 + vec2(0.61, 0.17)).r + 0.12);
		pressed *= 1.0 - 0.45 * marks.r * wear_amount;
		float groove = clamp(0.5 - away / max(pixel, 0.02), 0.0, 1.0) * pressed;
		float heap = exp(-pow((away - 0.035) / max(0.032, pixel * 0.6), 2.0)) * pressed;
		vec3 scraped = as_light(line_colour);
		colour = mix(colour, scraped * (0.78 + 0.44 * stuff.r), groove * 0.86);
		colour = mix(colour, damp * 0.62, heap * 0.5);
		smoothed = 0.4 * groove;
	} else if (line_kind == ROPED) {
		rope = laid_rope(p, dx, dy, pixel);
		colour = under_rope(colour, rope, as_light(rope_colour));
		rope_at = vec4(rope.across, rope.past, rope.side);
		roped = rope.cover;
	} else if (line_kind == CHALKED) {
		float chalk = chalk_left(by_hand(p, dx, dy).r, marks.r * wear_amount, stuff.b);
		colour = mix(colour, as_light(line_colour) * (0.86 + 0.28 * stuff.r), chalk * 0.94);
		smoothed = 0.55 * chalk;
	} else {
		// Paint stays on what stands up, and the earth crumbles away under it.
		float paint = clamp(0.5 - lines(p) / max(pixel, 0.006), 0.0, 1.0);
		float broken = by_hand(p, dx, dy).b * 0.5 + stuff.b * 0.75 + stuff.g * 0.2;
		paint *= smoothstep(0.22, 0.46, broken - 0.3 * marks.r * wear_amount);
		colour = mix(colour, as_light(line_colour) * (0.70 + 0.5 * stuff.r), paint * 0.93);
		smoothed = 0.35 * paint;
	}

	near.xy *= 1.0 - smoothed;
	if (surface == EARTH) {
		vec3 broad = texture(earth_relief, on_floor).rgb * 2.0 - 1.0;
		near.xy += broad.xy * 1.1;
	}
	near = normalize(vec3(near.xy, max(near.z, 0.2)));
	ROUGHNESS = 1.0 - 0.15 * wet * (1.0 - grown) - 0.5 * polish * (1.0 - roped);
	SPECULAR = 0.4 * polish * (1.0 - roped);
	if (wetness > 0.0) {
		// Mud: water runs together in the ruts, and is as brown as they are.
		float sunk = clamp(1.0 - stuff.b + marks.b * 1.6 + busy(p) - grown, 0.0, 2.5);
		rain_on_floor(p, pixel, sunk, surface == PACKED ? 0.64 : 0.6, 1.0,
				vec4(damp * 0.42, 0.6), 0.035, TIME, colour, ROUGHNESS, SPECULAR, near);
	}
	if (snow > 0.0) {
		snow_over_floor(p, 1.0 - stuff.b, colour, ROUGHNESS, SPECULAR, near);
	}
	if (line_kind == ROPED) {
		near = bent_by_rope(near, rope);
	}
	NORMAL_MAP = near * 0.5 + 0.5;
	ALBEDO = as_colour(colour);
	AO = texture(floor_light, on_floor).r * (0.8 + 0.2 * smoothstep(0.1, 0.5, stuff.b));
	AO_LIGHT_AFFECT = 0.2;
}
