// SPDX-License-Identifier: GPL-2.0-or-later
// A soft dark spot on the ground under a player or the ball.
shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled;

uniform float strength = 0.35;
// Lets one object make its own spot fainter.
instance uniform float fade = 1.0;

void fragment() {
	float edge = 1.0 - smoothstep(0.0, 1.0, length(UV - vec2(0.5)) * 2.0);
	ALBEDO = vec3(0.0);
	ALPHA = edge * edge * strength * fade;
}
