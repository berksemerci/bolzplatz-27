// SPDX-License-Identifier: GPL-2.0-or-later
// The shade under somebody who watches: a soft spot, and if he stands on the
// ground also the long one the sun makes of him.
//
// COLOR.rg: where he looks. INSTANCE_CUSTOM: 1 if he stands; how far it is to
// the fence in front of him.
shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled;

// Where the light shines to along the ground, and how much longer a shadow is
// than what throws it.
uniform vec2 away = vec2(0.0, -1.0);
uniform float longer = 1.2;
uniform float strength = 0.5;

const float TALL = 1.6;
const float WIDE = 0.55;

varying vec2 at;
varying flat vec2 looks;
varying flat float reach;

void vertex() {
	looks = COLOR.rg;
	float stands = INSTANCE_CUSTOM.x;
	// Towards the fence it ends before it.
	float ahead = max(dot(away, looks), 0.02);
	reach = stands * min(TALL * longer, max(INSTANCE_CUSTOM.y - 0.25, 0.0) / ahead);
	vec2 side = vec2(-away.y, away.x);
	float along = VERTEX.z > 0.0 ? reach + WIDE : -WIDE;
	at = away * along + side * VERTEX.x * WIDE;
	VERTEX = vec3(at.x, 0.0, at.y);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	// Under his feet, a little in front of the seat.
	float near = length(at - looks * (reach > 0.0 ? 0.0 : 0.22)) / WIDE;
	float spot = 1.0 - smoothstep(0.0, 1.0, near);
	float along = clamp(dot(at, away), 0.0, max(reach, 0.001));
	float off = length(at - away * along);
	float far = along / max(reach, 0.001);
	float body = mix(0.13, 0.20, smoothstep(0.0, 0.5, far));
	float blur = mix(0.05, 0.16, far);
	float long_one = (1.0 - smoothstep(body - blur, body + blur, off)) * (1.0 - 0.45 * far)
			* step(0.001, reach);
	ALBEDO = vec3(0.0);
	ALPHA = max(spot * spot * 0.8, long_one) * strength;
}
