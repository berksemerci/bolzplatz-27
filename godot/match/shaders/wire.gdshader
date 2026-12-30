// SPDX-License-Identifier: GPL-2.0-or-later
// Netting and wire mesh: a grid of round strands that is worked out for every
// pixel, so that it fades to an even veil far away and does not shimmer.
// UV is in metres. A net gives way where a ball has struck it.
shader_type spatial;

#include "colour_space.gdshaderinc"
render_mode blend_mix, cull_disabled, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.9, 0.9, 0.9);
// Distance between two strands and their thickness, in metres.
uniform float cell = 0.12;
uniform float thickness = 0.012;
uniform float opacity = 1.0;
uniform float shine = 0.2;
// Turns the grid by an eighth of a circle, as in chain-link fencing.
uniform bool diagonal = false;
// Where something has struck it, in the space of the mesh, and how far it is
// pushed out there.
uniform vec3 struck_at = vec3(0.0);
uniform vec3 push = vec3(0.0);
uniform float push_reach = 0.75;

// What single strands are dyed in, from the vertices. White changes nothing.
varying vec3 dye;

void vertex() {
	dye = written_to_light(COLOR.rgb);
	vec3 away = (VERTEX - struck_at) / push_reach;
	VERTEX += push * exp(-dot(away, away));
}

void fragment() {
	vec2 p = UV / cell;
	if (diagonal) {
		p = vec2(p.x + p.y, p.x - p.y) * 0.7071;
	}
	vec2 width = vec2(thickness / cell);
	vec2 per_pixel = max(fwidth(p), vec2(1e-5));
	vec2 drawn = clamp(width, per_pixel, vec2(0.5));
	vec2 soft = per_pixel * 1.5;
	vec2 across = fract(p + 0.5) - 0.5;
	vec2 to_line = abs(across) * 2.0;
	vec2 grid = smoothstep(drawn + soft, drawn - soft, to_line);
	grid *= clamp(width / drawn, 0.0, 1.0);
	grid = mix(grid, width, clamp(per_pixel * 2.0 - 1.0, 0.0, 1.0));
	ALPHA = mix(grid.x, 1.0, grid.y) * opacity;

	// The way the strands run, as seen by the camera.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec2 ux = dFdx(p);
	vec2 uy = dFdy(p);
	vec3 along_u = normalize(dx * uy.y - dy * ux.y + vec3(1e-6));
	vec3 along_v = normalize(dy * ux.x - dx * uy.x + vec3(1e-6));
	vec3 facing = normalize(VIEW);
	// Round strands, where they are wide enough to be seen; from afar, the
	// light that all their sides send back together.
	float seen = clamp(width.x / max(per_pixel.x, per_pixel.y) - 0.6, 0.0, 1.0);
	bool on_x = grid.x > grid.y;
	float side = clamp((on_x ? across.x : across.y) * 2.0 / width.x, -0.95, 0.95) * seen;
	vec3 round_way = on_x ? along_u : along_v;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(facing * sqrt(1.0 - side * side) + round_way * side + up * 0.55);
	// Strands lie over and under each other, and twine has a twist.
	float crossing = grid.x * grid.y * seen;
	float twist = 0.5 + 0.5 * sin((on_x ? p.y : p.x) * cell / thickness * 2.4 + side * 1.6);
	vec3 strand = as_light(colour) * dye * 0.8 * (1.0 - 0.25 * crossing)
			* mix(0.55, 0.8 + 0.2 * twist, seen);
	ALBEDO = as_colour(strand);
	ROUGHNESS = 0.55;
	SPECULAR = shine;
}
