// SPDX-License-Identifier: GPL-2.0-or-later
// The ground of the neighbourhood, painted on one flat plane: the paved
// island the cage stands on, lawns, and a grid of streets with pavements
// beyond them. `xz` positions are in metres, as in the match.
shader_type spatial;

// The paved island: centre and half size.
uniform vec4 island = vec4(0.0, -1.0, 31.0, 20.0);
uniform float street_width = 7.0;
// Lawns: centre and half size each.
uniform vec4 lawns[12];
uniform int lawn_count = 0;
uniform vec3 paving : source_color = vec3(0.7, 0.68, 0.64);
uniform vec3 asphalt : source_color = vec3(0.33, 0.34, 0.37);
uniform vec3 grass : source_color = vec3(0.33, 0.5, 0.27);
uniform vec3 kerb : source_color = vec3(0.8, 0.79, 0.76);
uniform vec3 marking : source_color = vec3(0.86, 0.86, 0.82);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Light that spills out of the cage when the floodlights are on.
uniform float flood = 0.0;
uniform vec2 flood_reach = vec2(40.0, 28.0);
uniform vec3 flood_colour : source_color = vec3(0.85, 0.92, 1.0);

varying vec2 ground;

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

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = ground;
	float pixel = max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	float blotch = texture(noise, p / 31.0).r;
	float grain = texture(noise, p / 3.3).r;
	vec2 q = p - island.xy;

	// Streets run past the island on all four sides, as far as one can see.
	vec2 past = abs(q) - island.zw;
	float in_street_x = min(past.x, street_width - past.x);
	float in_street_z = min(past.y, street_width - past.y);
	float street = max(in_street_x, in_street_z);
	float on_street = clamp(street / pixel + 0.5, 0.0, 1.0);

	vec3 paved = paving * (0.9 + 0.16 * blotch + 0.05 * (grain - 0.5));
	float joints = max(grid_line(p.x, 1.5, 0.03, pixel), grid_line(p.y, 1.5, 0.03, pixel));
	paved *= 1.0 - 0.16 * joints;
	vec3 road = asphalt * (0.88 + 0.2 * blotch + 0.1 * (grain - 0.5));
	// A broken line down the middle of each street.
	float mid_x = abs(past.x - street_width * 0.5);
	float mid_z = abs(past.y - street_width * 0.5);
	float dashes_x = step(0.5, fract(p.y / 5.0)) * clamp((0.07 - mid_x) / pixel + 0.5, 0.0, 1.0);
	float dashes_z = step(0.5, fract(p.x / 5.0)) * clamp((0.07 - mid_z) / pixel + 0.5, 0.0, 1.0);
	float crossing = step(0.0, in_street_x) * step(0.0, in_street_z);
	road = mix(road, marking, max(dashes_x * step(in_street_z, 0.0),
			dashes_z * step(in_street_x, 0.0)) * (1.0 - crossing) * 0.8);

	vec3 colour = mix(paved, road, on_street);
	colour = mix(colour, kerb, clamp((0.09 - abs(street)) / pixel + 0.5, 0.0, 1.0));

	float lawn = 1e3;
	for (int i = 0; i < lawn_count; i++) {
		lawn = min(lawn, box(p - lawns[i].xy, lawns[i].zw) - 0.25);
	}
	vec3 green = grass * (0.82 + 0.3 * blotch + 0.12 * (grain - 0.5));
	colour = mix(colour, kerb, clamp((0.12 - lawn) / pixel + 0.5, 0.0, 1.0));
	colour = mix(colour, green, clamp(-lawn / pixel + 0.5, 0.0, 1.0));

	ALBEDO = colour;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	vec2 away = p / flood_reach;
	EMISSION = colour * flood_colour * flood * 0.55 * exp(-dot(away, away) * 2.2);
}
