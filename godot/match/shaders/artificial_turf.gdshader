// SPDX-License-Identifier: GPL-2.0-or-later
// Artificial turf, from a piece that was modelled blade by blade in Blender
// (blender/pitch/turf.py): rows of green yarn with sand and rubber between
// them. It comes in rolls whose pile leans one way, and the next roll lies
// the other way round: that is what makes stripes, more than the two greens
// do. A line is a strip of white yarn. Where many feet have been the yarn is
// thin and lies flat, and the sand shows.
shader_type spatial;

#include "colour_space.gdshaderinc"
#include "pitch_lines.gdshaderinc"

#define COLOUR_KEPT 0.55
#define LOW_SUN vec3(0.90, 1.08, 1.0)
#include "low_sun.gdshaderinc"

// As GroundData.Pattern counts them.
const int ACROSS = 1;
const int ALONG = 2;
const int CHECKS = 3;
const int AREAS = 4;

const float TILE = 1.5;
// How far the tips of the yarn hang over, and how wide a roll is where no
// stripe says so.
const float LEAN = 0.016;
const float ROLL = 4.0;
// How steeply the pile as a whole looks back the way it came. A part of it is
// taken off, or two rolls would be as different as day and dusk.
const float MEAN_SLOPE = -0.27;

uniform int pattern = 1;
uniform float stripe_width = 4.0;
uniform vec3 colour_a : source_color = vec3(0.36, 0.6, 0.28);
uniform vec3 colour_b : source_color = vec3(0.31, 0.54, 0.25);
// Sand; the crumbs of rubber in it are nearly black.
uniform vec3 worn : source_color = vec3(0.56, 0.52, 0.34);
uniform vec3 line_colour : source_color = vec3(0.95, 0.95, 0.92);
// From 0, new, to 1, worn out.
uniform float wear_amount = 0.5;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec2 floor_half = vec2(23.0, 13.0);
uniform sampler2D floor_light : hint_default_white, repeat_disable, filter_linear;
// Red: tone, green: where the infill shows, blue: how high it stands. The
// pile leans towards the top of the picture.
uniform sampler2D turf_surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// The whole floor. Red: where feet have been, blue: where dust drifts to.
uniform sampler2D marks_picture : repeat_disable, filter_linear_mipmap_anisotropic;

#include "weather_floor.gdshaderinc"

varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
	upright = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

// Which of two kinds of roll lies at `along`: x is 1 or 0, y how far the
// nearest seam is.
vec2 roll_at(float along, float width) {
	float place = along / width;
	float seam = abs(fract(place + 0.5) - 0.5) * width;
	return vec2(1.0 - mod(floor(place), 2.0), seam);
}

void fragment() {
	vec2 p = ground;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float pixel = max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	vec2 on_floor = p / (floor_half * 2.0) + 0.5;
	float blotch = texture(noise, p / 71.0 + vec2(0.13, 0.61)).r;
	float fine = texture(noise, p / 6.1 + vec2(0.37, 0.11)).r;
	vec3 marks = texture(marks_picture, on_floor).rgb;

	// The rolls: which way they were laid, and how far the next seam is. The
	// edge between two of them is as wide as a pixel.
	vec2 side = vec2(1.0, 0.0);
	vec2 way = vec2(0.0, -1.0);
	vec2 q = p + half_size;
	vec2 roll = roll_at(q.x, ROLL);
	float first = 1.0;
	if (pattern == ACROSS) {
		roll = roll_at(q.x, stripe_width);
		first = roll.x;
	} else if (pattern == ALONG) {
		side = vec2(0.0, 1.0);
		way = vec2(1.0, 0.0);
		roll = roll_at(q.y, stripe_width);
		first = roll.x;
	} else if (pattern == CHECKS) {
		roll = roll_at(q.x, stripe_width);
		vec2 other = roll_at(q.y, stripe_width);
		first = abs(roll.x + other.x - 1.0) < 0.5 ? 0.0 : 1.0;
		roll.y = min(roll.y, other.y);
	} else if (pattern == AREAS) {
		vec2 area = vec2(abs(p.x) - (half_size.x - penalty_area.x * 0.5), p.y);
		float inside = min(box(area, vec2(penalty_area.x * 0.5, penalty_area.y)),
				length(p) - centre_radius);
		inside = min(inside, -box(p, half_size));
		first = step(0.0, inside);
		roll.y = abs(inside);
	}
	float turned = first * 2.0 - 1.0;
	// The colours meet softly over a pixel, whatever the pattern is.
	float shown = 0.5 + turned * 0.5 * clamp(roll.y / pixel + 0.5, 0.5, 1.0);
	if (pattern == 0) {
		shown = 0.85 + 0.15 * roll.x;
	}
	vec2 pile = way * turned;

	vec2 uv = vec2(dot(p, side), -dot(p, pile)) / TILE;
	vec2 uv_dx = vec2(dot(dx, side), -dot(dx, pile)) / TILE;
	vec2 uv_dy = vec2(dot(dy, side), -dot(dy, pile)) / TILE;
	vec3 stuff = textureGrad(turf_surface, uv, uv_dx, uv_dy).rgb;
	vec3 bent = direction(textureGrad(turf_normal, uv, uv_dx, uv_dy).rg);

	// Worn yarn is short and thin: what does not stand high is gone first.
	float trodden = marks.r * marks.r * wear_amount * 1.15 + wear_amount * 0.30 * (blotch - 0.25);
	trodden = clamp(trodden + (fine - 0.5) * 0.16 * wear_amount, 0.0, 1.0);
	float thin = smoothstep(0.18, 0.62, trodden + (0.45 - stuff.b) * 0.5);
	thin *= smoothstep(0.1, 0.4, trodden);
	float bare = clamp(stuff.g * (0.55 + 0.45 * min(trodden * 2.5, 1.0)) + thin * 0.50, 0.0, 1.0);

	// Two yarns are stitched together, a green and one that is more olive.
	vec3 green = mix(as_light(colour_b), as_light(colour_a), shown);
	float olive = smoothstep(0.40, 0.70, stuff.r) * 0.5;
	green = mix(green, green * vec3(1.32, 1.05, 0.72), olive);
	// Years of sun and soles take the shine and the colour off it.
	float grey = dot(green, vec3(0.2126, 0.7152, 0.0722));
	float faded = 0.22 + wear_amount * 0.10 + trodden * 0.25;
	green = mix(green, vec3(grey) * vec3(1.04, 1.05, 0.72), faded);
	green *= 0.96 + 0.08 * blotch;

	// The white yarn begins where its tufts are stitched in, and its tips hang
	// over the green ones.
	vec2 root = p - pile * LEAN * stuff.b * clamp(1.0 - pixel / 0.02, 0.0, 1.0);
	vec3 yarn = green;
	float drawn = 0.0;
	if (line_kind == PAINTED) {
		drawn = clamp(0.5 - lines(root) / pixel, 0.0, 1.0);
		// Trodden into the sand it goes grey, but it is never gone.
		yarn = mix(green, as_light(line_colour) * mix(1.0, 0.72, trodden), drawn);
	} else if (line_kind == SCRAPED) {
		vec2 slip = vec2(blotch, fine) - 0.5;
		drawn = clamp(0.5 - lines(p + slip * 0.06) / max(pixel, 0.03), 0.0, 1.0);
	}
	float tone = clamp(stuff.r, 0.0, 1.0) * 2.0;
	yarn *= tone * tone;

	// Between the tufts it is dark; sand lies open only where they are gone.
	vec3 sand = as_light(worn) * (0.10 + 1.35 * stuff.r);
	vec3 deep = mix(yarn * 0.45, sand * 0.55, 0.35 + 0.3 * wear_amount);
	vec3 infill = mix(deep, sand, smoothstep(0.15, 0.7, trodden));
	if (line_kind == PAINTED) {
		infill = mix(infill, as_light(line_colour) * 0.55, drawn * 0.45);
	}
	vec3 colour = mix(yarn, infill, bare);
	if (line_kind == SCRAPED) {
		// A heel pushes the yarn aside, and the pale sand comes up.
		vec3 pale = mix(as_light(worn), as_light(line_colour), 0.5) * (0.4 + 1.2 * stuff.r);
		colour = mix(colour, pale, drawn * 0.75);
	}
	if (line_kind == CHALKED) {
		float chalk = chalk_left(by_hand(p, dx, dy).r, trodden, stuff.b);
		chalk *= 0.75 + 0.5 * stuff.b;
		colour = mix(colour, as_light(line_colour) * (0.75 + 0.5 * stuff.r), min(chalk, 0.95));
	}
	// Dust and leaves drift to the rim of an old pitch.
	colour = mix(colour, sand, marks.b * wear_amount * 0.16);

	// Two rolls never meet quite: a dark gap, and a little sand in it.
	float gap = 1.0 - smoothstep(0.003, 0.009 + pixel * 0.7, roll.y);
	gap *= (1.0 - 0.85 * drawn) * min(1.0, 0.012 / pixel);
	colour *= 1.0 - (0.35 + 0.25 * wear_amount) * gap;

	// Yarn that leans away shows its long bright side, yarn that leans towards
	// somebody only its tips and the shade between them.
	vec3 seen_from = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float towards = dot(seen_from.xz, pile);
	float upstanding = 1.0 - 0.75 * trodden;
	colour *= 1.0 - (pattern == 0 ? 0.04 : 0.06) * towards * upstanding;

	// Trodden yarn lies in every direction. Far away a pixel holds hundreds of
	// blades, and what is left is the slope of the pile as a whole.
	vec2 slope = side * bent.x + pile * bent.y;
	slope *= mix(1.0, 0.45, max(trodden, bare * 0.5));
	slope -= pile * MEAN_SLOPE * 0.45;
	vec3 near = vec3(slope.x, -slope.y, sqrt(max(1.0 - dot(slope, slope), 0.1)));

	ROUGHNESS = mix(0.62, 0.95, clamp(trodden + bare + wear_amount * 0.4, 0.0, 1.0));
	SPECULAR = 0.22 * (1.0 - bare);
	if (wetness > 0.0) {
		// It drains well: water stands only where the yarn is thin.
		rain_on_floor(p, pixel, clamp(1.0 - stuff.b + thin * 1.5, 0.0, 2.0), 0.74, 0.5,
				vec4(0.0), 0.1, TIME, colour, ROUGHNESS, SPECULAR, near);
	}
	if (snow > 0.0) {
		snow_over_floor(p, 1.0 - stuff.b, colour, ROUGHNESS, SPECULAR, near);
	}
	rope_at = vec4(99.0, 0.0, 1.0, 0.0);
	roped = 0.0;
	if (line_kind == ROPED) {
		Rope rope = laid_rope(p, dx, dy, pixel);
		colour = under_rope(colour, rope, as_light(rope_colour));
		near = bent_by_rope(near, rope);
		rope_at = vec4(rope.across, rope.past, rope.side);
		roped = rope.cover;
		ROUGHNESS = mix(ROUGHNESS, 1.0, rope.cover);
	}
	// The strip around the pitch is a shade darker.
	colour *= mix(1.0, 0.92, smoothstep(0.0, 0.3, box(p, half_size)));
	NORMAL_MAP = near * 0.5 + 0.5;
	ALBEDO = as_colour(colour);
	AO = texture(floor_light, on_floor).r * (0.78 + 0.22 * smoothstep(0.0, 0.5, stuff.b));
	AO_LIGHT_AFFECT = 0.2;
}
