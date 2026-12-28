// SPDX-License-Identifier: GPL-2.0-or-later
// The floor of the cage. What it is made of is `surface`: artificial turf,
// a meadow, a painted hard court, asphalt or red ash. Its stripes, checks or
// painted areas, its worn patches and its lines are drawn here and not as
// meshes, so that they stay crisp at any distance and never flicker. A court
// takes its grain and the marks of its years from pictures (blender/pitch).
shader_type spatial;

#include "colour_space.gdshaderinc"

const int TURF = 0;
const int MEADOW = 1;
const int COURT = 2;
const int ASPHALT = 3;
const int ASH = 4;

const int ACROSS = 1;
const int ALONG = 2;
const int CHECKS = 3;
const int AREAS = 4;

uniform vec2 half_size = vec2(20.0, 10.0);
uniform vec2 penalty_area = vec2(7.0, 5.65);
uniform float penalty_spot = 6.0;
uniform float centre_radius = 3.0;
uniform float corner_radius = 0.8;
uniform float line_width = 0.12;
uniform int surface = 0;
uniform int pattern = 1;
uniform float stripe_width = 4.0;
uniform vec3 colour_a : source_color = vec3(0.36, 0.6, 0.28);
uniform vec3 colour_b : source_color = vec3(0.31, 0.54, 0.25);
uniform vec3 worn : source_color = vec3(0.56, 0.52, 0.34);
uniform vec3 line_colour : source_color = vec3(0.95, 0.95, 0.92);
// From 0, a new pitch, to 1, one that is worn out. 0.5 is the usual.
uniform float wear_amount = 0.5;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Half the size of the whole floor, up to the fence.
uniform vec2 floor_half = vec2(23.0, 13.0);
// How much of the sky each spot of the floor sees.
uniform sampler2D floor_light : repeat_disable, filter_linear;
// The grain of a court, `court_tile` metres wide. Red: tone, green:
// roughness, blue: how high the grain stands.
uniform float court_tile = 2.4;
uniform sampler2D court_surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D court_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// The whole floor. Red: how worn it is, green: dirt and scuffs, blue: cracks.
uniform sampler2D court_marks : repeat_disable, filter_linear_mipmap_anisotropic;

varying vec2 ground;

float box(vec2 p, vec2 half_extent) {
	vec2 d = abs(p) - half_extent;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// Distance to a line of the given width whose outer edge is where `d` is 0.
float inner_band(float d, float width) {
	return abs(d + width * 0.5) - width * 0.5;
}

float lines(vec2 p) {
	float w = line_width;
	vec2 q = vec2(abs(p.x), p.y);
	float d = inner_band(box(p, half_size), w);
	d = min(d, max(abs(p.x) - w * 0.5, abs(p.y) - half_size.y));
	d = min(d, inner_band(length(p) - centre_radius, w));
	d = min(d, length(p) - 0.16);
	vec2 area_centre = vec2(half_size.x - penalty_area.x * 0.5, 0.0);
	d = min(d, inner_band(box(q - area_centre, vec2(penalty_area.x * 0.5, penalty_area.y)), w));
	d = min(d, length(q - vec2(half_size.x - penalty_spot, 0.0)) - 0.12);
	vec2 corner = abs(p) - half_size;
	d = min(d, max(inner_band(length(corner) - corner_radius, w), max(corner.x, corner.y)));
	return d;
}

// Stripes of `stripe_width` along one axis: 0 on one, 1 on the next, with
// an edge `soft` metres wide between them.
float stripes(float along, float soft) {
	float stripe = abs(fract(along / (stripe_width * 2.0)) - 0.5) * 4.0 - 1.0;
	return smoothstep(-1.0, 1.0, stripe * stripe_width * 0.5 / soft);
}

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	vec2 p = ground;
	float pixel = max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	float blotch = texture(noise, p / 23.0).r;
	float grain = texture(noise, p / 2.7 + vec2(0.37, 0.11)).r;
	float wide = texture(noise, p / 71.0 + vec2(0.13, 0.61)).r;
	bool painted = surface == COURT || surface == ASPHALT;

	// Mown grass has soft edges between its stripes, paint has sharp ones.
	float soft = max(pixel, painted ? 0.012 : (surface == TURF ? 0.08 : 0.45));
	float first = 1.0;
	if (pattern == ACROSS) {
		first = stripes(p.x + half_size.x, soft);
	} else if (pattern == ALONG) {
		first = stripes(p.y + half_size.y, soft);
	} else if (pattern == CHECKS) {
		float a = stripes(p.x + half_size.x, soft);
		float b = stripes(p.y + half_size.y, soft);
		first = a * b + (1.0 - a) * (1.0 - b);
	} else if (pattern == AREAS) {
		// The penalty areas, the centre circle and the strip around the pitch.
		vec2 area = vec2(abs(p.x) - (half_size.x - penalty_area.x * 0.5), p.y);
		float inside = min(box(area, vec2(penalty_area.x * 0.5, penalty_area.y)),
				length(p) - centre_radius);
		inside = min(inside, -box(p, half_size));
		first = clamp(inside / soft + 0.5, 0.0, 1.0);
	}
	vec3 bare = as_light(worn);
	vec3 colour = mix(as_light(colour_b), as_light(colour_a), first);

	// What the stuff itself looks like.
	float line_wear = 0.0;
	vec2 on_floor = p / (floor_half * 2.0) + 0.5;
	vec3 stuff = vec3(0.5, 1.0, 0.5);
	vec3 marks = vec3(0.0);
	if (surface == COURT) {
		stuff = texture(court_surface, p / court_tile).rgb;
		// Again, larger and turned, so that nobody sees it repeat.
		stuff += (texture(court_surface, vec2(p.y, -p.x) / (court_tile * 3.7)).rgb - 0.5) * 0.45;
		marks = texture(court_marks, on_floor).rgb;
		NORMAL_MAP = texture(court_normal, p / court_tile).rgb;
	}
	if (surface == TURF) {
		colour *= 0.9 + 0.2 * blotch + 0.06 * (grain - 0.5);
	} else if (surface == MEADOW) {
		colour *= 0.84 + 0.2 * blotch + 0.14 * wide + 0.1 * (grain - 0.5);
		// Patches that have gone yellow, and daisies where nobody treads.
		colour = mix(colour, colour * vec3(1.18, 1.06, 0.62), smoothstep(0.5, 0.85, wide) * 0.4);
		float daisy = texture(noise, p / 4.1 + vec2(0.71, 0.29)).r;
		float meadowed = smoothstep(0.45, 0.7, texture(noise, p / 37.0 + vec2(0.5, 0.2)).r);
		colour = mix(colour, vec3(0.9, 0.9, 0.78), smoothstep(0.86, 0.95, daisy) * meadowed * 0.7);
	} else if (surface == COURT) {
		float tone = stuff.r * 2.0;
		colour *= tone * tone;
	} else if (surface == ASPHALT) {
		float stones = texture(noise, p / 0.9 + vec2(0.23, 0.57)).r;
		colour *= 0.86 + 0.14 * blotch + 0.1 * wide + 0.16 * (stones - 0.5);
		// Patches of newer tar, a little darker, and cracks.
		vec2 cell = floor(p / vec2(3.7, 2.9) + vec2(0.31, 0.77));
		float patch = textureLod(noise, (cell + 0.5) / 64.0, 0.0).r;
		colour *= 1.0 - 0.2 * step(0.86, patch);
		float crack = abs(texture(noise, p / 11.0 + vec2(0.4, 0.9)).r - 0.5);
		float cracked = smoothstep(0.5, 0.75, texture(noise, p / 29.0).r);
		colour *= 1.0 - 0.45 * cracked * clamp((0.006 - crack) / 0.004, 0.0, 1.0)
				* clamp(0.06 / pixel, 0.0, 1.0);
		line_wear = 0.35 * smoothstep(0.35, 0.8, blotch);
	} else {
		float stones = texture(noise, p / 1.1 + vec2(0.23, 0.57)).r;
		// Damp ground is darker, dust is lighter, and the rake leaves streaks.
		colour *= 0.82 + 0.16 * blotch + 0.2 * wide + 0.14 * (stones - 0.5);
		colour *= 1.0 + 0.03 * sin(p.y * 7.0 + blotch * 5.0);
		line_wear = 0.3 * smoothstep(0.3, 0.8, blotch);
	}

	// Trodden ground where the goalkeepers stand and around the centre spot,
	// and on a pitch that is worn out in other places too.
	vec2 mouth = vec2(abs(p.x) - (half_size.x - 1.2), p.y) / vec2(3.2, 3.6);
	float wear = exp(-dot(mouth, mouth) * 1.6) + 0.45 * exp(-dot(p, p) / 5.0);
	wear *= wear_amount * 2.0;
	float more = max(wear_amount * 2.0 - 1.0, 0.0);
	wear += more * (0.5 * smoothstep(0.5, 0.9, wide) + 0.5 * exp(-dot(mouth, mouth) * 0.5));
	wear = smoothstep(0.3, 0.95, wear * (0.55 + 0.9 * blotch) + 0.25 * (grain - 0.5));
	if (surface == COURT) {
		// Paint goes first where the grain stands high.
		float gone = marks.r * (0.35 + 1.3 * wear_amount) + (stuff.b - 0.5) * 0.7;
		wear = smoothstep(0.52, 0.66, gone);
		float thin = smoothstep(0.1, 0.55, gone);
		colour = mix(colour, mix(colour, bare, 0.35), thin * 0.5);
		colour = mix(colour, bare * bare * 1.25 * stuff.r * 2.0, wear * 0.8);
	} else {
		colour = mix(colour, bare * (0.85 + 0.3 * grain), wear * 0.6);
	}

	// The strip between the lines and the fence is a shade darker.
	colour *= mix(1.0, surface == COURT ? 0.95 : 0.86, smoothstep(0.0, 0.4, box(p, half_size)));

	float line = clamp(0.5 - lines(p) / pixel, 0.0, 1.0);
	// A thin line far away would turn grey: keep some of its strength.
	line = max(line, 0.0) * (0.92 - 0.25 * wear) * (1.0 - line_wear - 0.5 * more * blotch);
	vec3 paint = as_light(line_colour);
	if (surface == COURT) {
		line *= 1.0 - 0.75 * wear;
		paint *= 0.72 + 0.4 * stuff.r;
	}
	colour = mix(colour, paint, line);
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
	if (surface == COURT) {
		float dirt = marks.g * (0.25 + 0.75 * min(wear_amount * 1.6, 1.0));
		colour = mix(colour, vec3(0.105, 0.095, 0.08), dirt * 0.62);
		colour *= 1.0 - 0.7 * marks.b * (0.4 + wear_amount);
		ROUGHNESS = clamp(mix(stuff.g, 0.95, max(wear, dirt)), 0.3, 1.0);
		SPECULAR = 0.45;
	}
	ALBEDO = as_colour(colour);
	AO = texture(floor_light, on_floor).r;
	AO_LIGHT_AFFECT = 0.15;
}
