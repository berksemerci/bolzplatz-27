// SPDX-License-Identifier: GPL-2.0-or-later
// The lines of the pitch, for whatever they are drawn on: where they are,
// and what they look like when they are not simply painted. What chalk, a
// broken brick and a rope leave there are pictures (blender/pitch/lines.py)
// that follow the lines.

// How the lines were made, as GroundData.Lines counts it.
const int PAINTED = 0;
const int SCRAPED = 1;
const int ROPED = 2;
const int CHALKED = 3;

uniform int line_kind = 0;
uniform vec2 half_size = vec2(20.0, 10.0);
uniform vec2 penalty_area = vec2(7.0, 5.65);
uniform float penalty_spot = 6.0;
uniform float centre_radius = 3.0;
uniform float corner_radius = 0.8;
uniform float line_width = 0.12;
uniform vec3 rope_colour : source_color = vec3(0.93, 0.86, 0.71);
uniform vec3 brick_colour : source_color = vec3(0.8, 0.53, 0.43);
// Red: chalk, green: brick, blue: paint laid on with a brush.
uniform sampler2D line_looks : repeat_enable, filter_linear_mipmap_anisotropic;
// Red: tone, green: where there is rope, blue: how high it stands.
uniform sampler2D rope_surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rope_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

// How much of a line the pictures show: its length and width in metres.
const vec2 LINE_PICTURE = vec2(6.0, 0.32);
const vec2 ROPE_PICTURE = vec2(0.4, 0.1);
const float ROPE_RADIUS = 0.028;
const float SPOT_CENTRE = 0.16;
const float SPOT_PENALTY = 0.12;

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
	d = min(d, length(p) - SPOT_CENTRE);
	vec2 area_centre = vec2(half_size.x - penalty_area.x * 0.5, 0.0);
	d = min(d, inner_band(box(q - area_centre, vec2(penalty_area.x * 0.5, penalty_area.y)), w));
	d = min(d, length(q - vec2(half_size.x - penalty_spot, 0.0)) - SPOT_PENALTY);
	vec2 corner = abs(p) - half_size;
	d = min(d, max(inner_band(length(corner) - corner_radius, w), max(corner.x, corner.y)));
	return d;
}

// A place beside the nearest line.
struct Stretch {
	// Metres from the middle of the line, and along it.
	float across;
	float along;
	// How far the place is beyond the end of the line, if it is.
	float past;
	// Which way the line goes, and which way `across` grows.
	vec2 way;
	vec2 side;
};

// Takes the line that is offered if it is nearer. Where two meet, the one
// that came first goes on and the other stops at it.
void offer(inout Stretch best, float across, float along, float past, vec2 way, vec2 side,
		float reach) {
	float now = max(abs(best.across), best.past);
	if (now > reach && max(abs(across), past) < now) {
		best = Stretch(across, along, max(past, 0.0), way, side);
	}
}

// The line next to `p`. Its middle lies `inset` inside the edge of the
// pitch, and it is `reach` wide to either side.
Stretch nearest_line(vec2 p, float inset, float reach) {
	vec2 q = abs(p);
	vec2 s = vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);
	vec2 h = half_size - inset;
	Stretch best = Stretch(99.0, 0.0, 99.0, vec2(1.0, 0.0), vec2(0.0, 1.0));
	offer(best, q.y - h.y, p.x + s.y * 1.7, q.x - h.x, vec2(1.0, 0.0), vec2(0.0, s.y), reach);
	offer(best, q.x - h.x, p.y + s.x * 2.3, q.y - h.y, vec2(0.0, 1.0), vec2(s.x, 0.0), reach);
	float front = half_size.x - penalty_area.x + inset;
	float side = penalty_area.y - inset;
	offer(best, q.x - front, p.y + s.x * 0.9, q.y - side, vec2(0.0, 1.0), vec2(s.x, 0.0), reach);
	offer(best, q.y - side, p.x * s.y + 3.1, max(front - q.x, q.x - h.x), vec2(s.y, 0.0),
			vec2(0.0, s.y), reach);
	float far = max(length(p), 1e-4);
	vec2 out_way = p / far;
	vec2 round_way = vec2(-out_way.y, out_way.x);
	// Ropes lie on top of each other: the halfway line is over the circle.
	offer(best, p.x, p.y, q.y - h.y, vec2(0.0, 1.0), vec2(1.0, 0.0), reach);
	offer(best, far - centre_radius + inset, atan(p.y, p.x) * centre_radius, 0.0, round_way,
			out_way, reach);
	vec2 corner = q - half_size;
	far = max(length(corner), 1e-4);
	out_way = corner / far * s;
	offer(best, far - corner_radius + inset, atan(corner.y, corner.x) * corner_radius,
			max(corner.x, corner.y), vec2(-out_way.y, out_way.x), out_way, reach);
	return best;
}

// Distance to the edge of the nearer of the two kinds of spot, less than 0
// on it, and the way from its middle to `p`.
vec3 nearest_spot(vec2 p) {
	vec2 to_penalty = vec2(abs(p.x) - half_size.x + penalty_spot, p.y);
	float centre = length(p) - SPOT_CENTRE;
	float penalty = length(to_penalty) - SPOT_PENALTY;
	return centre < penalty ? vec3(centre, p) : vec3(penalty, to_penalty);
}

// What a hand has strewn or drawn at `p`, as in `line_looks`. `dx` and `dy`
// are how `p` changes from one pixel to the next.
vec3 by_hand(vec2 p, vec2 dx, vec2 dy) {
	Stretch line = nearest_line(p, line_width * 0.5, line_width * 0.5);
	vec3 spot = nearest_spot(p);
	if (spot.x < 0.05 && spot.x < abs(line.across) - line_width * 0.5) {
		// The same again, wound up: the edge of a spot is the edge of a line.
		// It is filled in with strokes beside each other.
		line.across = max(spot.x + line_width * 0.5, 0.0);
		line.across += (abs(fract(spot.z * 22.0) - 0.5) - 0.25) * 0.14 * step(spot.x, -0.025);
		line.along = spot.y * 1.3 + spot.z * 0.4;
		line.past = 0.0;
	}
	vec2 uv = vec2(line.along, line.across) / LINE_PICTURE + vec2(0.0, 0.5);
	vec2 uv_dx = vec2(dot(dx, line.way), dot(dx, line.side)) / LINE_PICTURE;
	vec2 uv_dy = vec2(dot(dy, line.way), dot(dy, line.side)) / LINE_PICTURE;
	float inside = step(abs(line.across), LINE_PICTURE.y * 0.5)
			* (1.0 - smoothstep(0.01, 0.07, line.past));
	return textureGrad(line_looks, uv, uv_dx, uv_dy).rgb * inside;
}

// Where chalk has been trodden about, less of it is left: `trodden` from 0
// to 1, `high` how high the ground stands there.
float chalk_left(float chalk, float trodden, float high) {
	float left = chalk * (1.0 - 0.6 * trodden) - trodden * 0.25 * (1.0 - high);
	return clamp(left * 1.12, 0.0, 1.0);
}

// A rope that was laid out from peg to peg and not pulled tight.
struct Rope {
	// How much of it is seen, how much light it takes from the ground.
	float cover;
	float shade;
	vec3 colour;
	// Which way its surface looks, along x and z.
	vec2 slope;
	// Where it is, for the shadow it throws.
	float across;
	float past;
	vec2 side;
};

vec2 slack(vec2 p) {
	vec2 q = abs(p);
	float from_peg = min(distance(q, half_size), distance(q, vec2(0.0, half_size.y)));
	from_peg = min(from_peg, distance(q, vec2(half_size.x, penalty_area.y)));
	from_peg = min(from_peg, distance(q, vec2(half_size.x - penalty_area.x, penalty_area.y)));
	vec2 bend = vec2(sin(p.y * 1.13 + 0.7) + 0.55 * sin(p.y * 2.71 + p.x * 0.5 + 2.0),
			sin(p.x * 0.91 + 0.3) + 0.55 * sin(p.x * 2.33 + p.y * 0.4 + 1.1));
	return bend * 0.045 * smoothstep(0.1, 2.2, from_peg);
}

Rope laid_rope(vec2 p, vec2 dx, vec2 dy, float pixel) {
	vec2 at = p + slack(p);
	// From afar it must not get lost: it is never thinner than three
	// pixels, and paler where its strands cannot be told apart.
	float wide = max(1.0, pixel * 0.8 / ROPE_RADIUS);
	float blurred = smoothstep(0.008, 0.035, pixel);
	Stretch line = nearest_line(at, ROPE_RADIUS, ROPE_RADIUS * wide);
	vec3 spot = nearest_spot(p);
	float far = length(spot.yz);
	float radius = far - spot.x;
	if (spot.x < 0.004) {
		// A spot is a rope wound up like a snail.
		vec2 out_way = spot.yz / max(far, 1e-4);
		float turn = atan(spot.z, spot.y) / (2.0 * PI);
		float thick = ROPE_RADIUS * 2.0;
		float winding = clamp(round(far / thick - turn), 0.0, floor(radius / thick - 0.5));
		float coiled = far - (winding + turn) * thick;
		if (abs(coiled) < max(abs(line.across), ROPE_RADIUS)) {
			line.across = coiled;
			line.along = turn * 2.0 * PI * far;
			line.past = 0.0;
			line.way = vec2(-out_way.y, out_way.x);
			line.side = out_way;
			wide = 1.0;
		}
	}
	Rope rope;
	vec2 metres = ROPE_PICTURE * vec2(1.0, wide);
	vec2 uv = vec2(line.along, -line.across) / metres + vec2(0.0, 0.5);
	vec2 uv_dx = vec2(dot(dx, line.way), dot(dx, -line.side)) / metres;
	vec2 uv_dy = vec2(dot(dy, line.way), dot(dy, -line.side)) / metres;
	vec3 stuff = textureGrad(rope_surface, uv, uv_dx, uv_dy).rgb;
	vec2 bent = textureGrad(rope_normal, uv, uv_dx, uv_dy).rg * 2.0 - 1.0;
	float inside = step(abs(line.across), metres.y * 0.5)
			* (1.0 - smoothstep(0.0, 0.03, line.past));
	rope.cover = clamp(stuff.g * 1.15, 0.0, 1.0) * inside;
	rope.colour = vec3(clamp(stuff.r * 2.0, 0.0, 1.6) * (0.55 + 0.6 * stuff.b));
	rope.colour = mix(rope.colour, vec3(1.12), blurred * 0.75);
	// Up in the picture is where `across` grows.
	rope.slope = (line.way * bent.x + line.side * bent.y) * (1.0 - 0.5 * blurred);
	float gap = max(abs(line.across) - ROPE_RADIUS * wide, line.past);
	rope.shade = exp(-max(gap, 0.0) / 0.022) * (0.6 - 0.25 * blurred);
	rope.across = line.across;
	rope.past = line.past;
	rope.side = line.side;
	return rope;
}

// How much of a light a rope beside a place on the ground lets through.
// `to_light` points to the light, y is up.
float past_rope(float across, float past, vec2 side, vec3 to_light) {
	// A low sun would draw a black band along it: shorter does.
	vec2 cut = vec2(dot(to_light.xz, side), max(to_light.y, 0.5));
	cut /= length(cut);
	// The rope is a circle that touches the ground; the ray may pass it.
	vec2 middle = vec2(-across, ROPE_RADIUS);
	float ahead = dot(middle, cut);
	float miss = abs(middle.x * cut.y - middle.y * cut.x);
	float hit = 1.0 - smoothstep(ROPE_RADIUS * 0.8, ROPE_RADIUS * 1.15, miss);
	return 1.0 - hit * step(0.0, ahead) * step(past, 0.02);
}

// The ground with a rope on it, and the normal map of both.
vec3 under_rope(vec3 below, Rope rope, vec3 tint) {
	return mix(below * (1.0 - rope.shade), tint * rope.colour, rope.cover);
}

vec3 bent_by_rope(vec3 below, Rope rope) {
	vec2 slope = rope.slope * 0.9;
	vec3 round_top = vec3(slope.x, -slope.y, sqrt(max(1.0 - dot(slope, slope), 0.05)));
	return normalize(mix(below, round_top, rope.cover));
}

// A normal map as a direction. The game keeps only its red and green.
vec3 direction(vec2 red_green) {
	vec2 flat_part = red_green * 2.0 - 1.0;
	return vec3(flat_part, sqrt(max(1.0 - dot(flat_part, flat_part), 0.0)));
}
