// SPDX-License-Identifier: GPL-2.0-or-later
// The soft glow around a lamp that one looks into, as a sheet that turns to
// the camera. What is in front of a lamp is in front of its glow.
//
// VERTEX  the middle of the lamp, the same for all corners of a sheet
// NORMAL  where the lamp shines to
// UV      the corner, from -1 to 1
// UV2     x: how far the glow reaches, in metres. y: how strong it is
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled,
		world_vertex_coords, fog_disabled;

uniform float shining = 0.0;
uniform vec3 shine : source_color = vec3(1.0);

varying float power;

void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - VERTEX;
	float far = length(to_eye);
	to_eye /= far;
	// From behind there is no lamp to see, from the side little of it.
	float facing = smoothstep(-0.1, 0.8, dot(normalize(NORMAL), to_eye));
	power = facing * shining * UV2.y;
	float reach = UV2.x * (0.6 + 0.4 * facing) * step(0.001, power);
	// Before the housing of the lamp, or that would cut into the glow.
	VERTEX += to_eye * min(0.45, far * 0.3) + (INV_VIEW_MATRIX[0].xyz * UV.x
			+ INV_VIEW_MATRIX[1].xyz * UV.y) * reach;
}

void fragment() {
	float edge = max(1.0 - length(UV), 0.0);
	float glow = clamp(edge * edge * (0.35 + 0.65 * edge * edge) * power, 0.0, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// This renderer adds up colours as they are written, where little light is
	// a larger number.
	ALBEDO = shine * shine;
	ALPHA = pow(glow, 0.7) * 0.68;
#else
	ALBEDO = shine;
	ALPHA = glow;
#endif
}
