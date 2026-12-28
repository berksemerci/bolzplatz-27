// SPDX-License-Identifier: GPL-2.0-or-later
// The lines of the pitch, for whatever they are drawn on.

uniform vec2 half_size = vec2(20.0, 10.0);
uniform vec2 penalty_area = vec2(7.0, 5.65);
uniform float penalty_spot = 6.0;
uniform float centre_radius = 3.0;
uniform float corner_radius = 0.8;
uniform float line_width = 0.12;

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
