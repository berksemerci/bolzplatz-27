// SPDX-License-Identifier: GPL-2.0-or-later
// Netting and wire mesh: a grid of thin lines that is worked out for every
// pixel, so that it fades to an even veil far away and does not shimmer.
// UV is in metres.
shader_type spatial;
render_mode blend_mix, cull_disabled, shadows_disabled, specular_disabled;

uniform vec3 colour : source_color = vec3(0.9, 0.9, 0.9);
// Distance between two wires and their thickness, in metres.
uniform float cell = 0.12;
uniform float thickness = 0.012;
uniform float opacity = 1.0;
// Turns the grid by an eighth of a circle, as in chain-link fencing.
uniform bool diagonal = false;

void fragment() {
	vec2 p = UV / cell;
	if (diagonal) {
		p = vec2(p.x + p.y, p.x - p.y) * 0.7071;
	}
	vec2 width = vec2(thickness / cell);
	vec2 per_pixel = max(fwidth(p), vec2(1e-5));
	vec2 drawn = clamp(width, per_pixel, vec2(0.5));
	vec2 soft = per_pixel * 1.5;
	vec2 to_line = 1.0 - abs(fract(p) * 2.0 - 1.0);
	vec2 grid = smoothstep(drawn + soft, drawn - soft, to_line);
	grid *= clamp(width / drawn, 0.0, 1.0);
	grid = mix(grid, width, clamp(per_pixel * 2.0 - 1.0, 0.0, 1.0));
	ALBEDO = colour;
	ALPHA = mix(grid.x, 1.0, grid.y) * opacity;
	// Thin wire has no side that faces the light: shade it as if it looked up.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
