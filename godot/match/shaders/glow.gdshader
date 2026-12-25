// SPDX-License-Identifier: GPL-2.0-or-later
// A soft pool of light on the ground under a lamp. The colour of a pool is
// in its vertices.
shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled;

uniform float strength = 0.0;

void fragment() {
	float edge = 1.0 - smoothstep(0.0, 1.0, length(UV - vec2(0.5)) * 2.0);
	ALBEDO = COLOR.rgb * COLOR.rgb;
	ALPHA = edge * edge * strength;
}
