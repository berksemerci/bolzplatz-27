// SPDX-License-Identifier: GPL-2.0-or-later
// The floor of the cage: mown stripes, a little unevenness, worn patches in
// front of the goals, and the lines, which are drawn here and not as meshes
// so that they stay crisp at any distance and never flicker.
shader_type spatial;

uniform vec2 half_size = vec2(20.0, 10.0);
uniform vec2 penalty_area = vec2(7.0, 5.65);
uniform float penalty_spot = 6.0;
uniform float centre_radius = 3.0;
uniform float corner_radius = 0.8;
uniform float line_width = 0.12;
uniform float stripe_width = 4.0;
uniform vec3 grass_light : source_color = vec3(0.36, 0.6, 0.28);
uniform vec3 grass_dark : source_color = vec3(0.31, 0.54, 0.25);
uniform vec3 worn : source_color = vec3(0.56, 0.52, 0.34);
uniform vec3 line_colour : source_color = vec3(0.95, 0.95, 0.92);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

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

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	vec2 p = ground;
	float pixel = max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	float blotch = texture(noise, p / 23.0).r;
	float grain = texture(noise, p / 2.7 + vec2(0.37, 0.11)).r;

	// Mown stripes across the pitch, with soft edges.
	float stripe = abs(fract((p.x + half_size.x) / (stripe_width * 2.0)) - 0.5) * 4.0 - 1.0;
	float mown = smoothstep(-1.0, 1.0, stripe * stripe_width * 0.5 / max(pixel, 0.08));
	vec3 colour = mix(grass_dark, grass_light, mown);
	colour *= 0.9 + 0.2 * blotch + 0.06 * (grain - 0.5);

	// Trodden ground where the goalkeepers stand and around the centre spot.
	vec2 mouth = vec2(abs(p.x) - (half_size.x - 1.2), p.y) / vec2(3.2, 3.6);
	float wear = exp(-dot(mouth, mouth) * 1.6) + 0.45 * exp(-dot(p, p) / 5.0);
	wear = smoothstep(0.3, 0.95, wear * (0.55 + 0.9 * blotch) + 0.25 * (grain - 0.5));
	colour = mix(colour, worn * (0.85 + 0.3 * grain), wear * 0.6);

	// The strip between the lines and the fence is a shade darker.
	colour *= mix(1.0, 0.86, smoothstep(0.0, 0.4, box(p, half_size)));

	float line = clamp(0.5 - lines(p) / pixel, 0.0, 1.0);
	// A thin line far away would turn grey: keep some of its strength.
	line = max(line, 0.0) * (0.92 - 0.25 * wear);
	ALBEDO = mix(colour, line_colour, line);
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
}
