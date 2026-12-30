// SPDX-License-Identifier: GPL-2.0-or-later
// Falling rain. Nothing is simulated: every drop has a place in a box that is
// repeated without end, falls through it as time goes by, and is drawn where
// that box is nearest to the camera. So one mesh is enough, wherever the camera
// goes, and the drops cost the graphics card alone.
//
// VERTEX  the place of a drop in the box, from 0 to 1
// UV      the corner of its streak, from -1 to 1
// UV2     two chances of its own, from 0 to 1
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords,
		specular_disabled;

#include "colour_space.gdshaderinc"

// How large the box is, and where the drops fall, in metres per second.
uniform vec3 room = vec3(18.0, 13.0, 18.0);
uniform vec3 fall = vec3(1.2, -9.5, 0.4);
// How long and wide a streak is, in metres, and how much of the light is kept.
uniform float long = 0.34;
uniform float wide = 0.0035;
uniform float strength = 0.35;
// Nearer than this there is nothing, and the box ends softly.
uniform float nearest = 1.2;
// Where it stays dry: boxes from corner to corner, up to that height.
const int DRY = 6;
uniform vec4 dry[DRY];
uniform float dry_up_to[DRY];

varying float seen;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
	vec3 middle = eye + normalize(vec3(ahead.x, 0.0, ahead.z) + 1e-4) * room.z * 0.42;
	vec3 way = fall * (0.86 + 0.28 * UV2.x);
	vec3 at = middle + (fract((VERTEX * room + way * TIME - middle) / room) - 0.5) * room;
	float far = distance(at, eye);
	vec3 along = normalize(way);
	vec3 across = normalize(cross(along, at - eye));
	// A streak is never thinner than a pixel; it gets fainter instead.
	float pixel = far * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float drawn = max(wide, pixel * 0.85);
	vec3 edge = abs(at - middle) / room * 2.0;
	seen = strength * min(wide / drawn, 1.0) * (0.55 + 0.45 * UV2.y)
			* smoothstep(nearest * 0.6, nearest * 1.6, far)
			* (1.0 - smoothstep(0.75, 1.0, max(edge.x, edge.z)));
	for (int i = 0; i < DRY; i++) {
		if (at.y < dry_up_to[i] && all(greaterThan(at.xz, dry[i].xy))
				&& all(lessThan(at.xz, dry[i].zw))) {
			seen = 0.0;
		}
	}
	at += along * UV.y * long * 0.5 + across * UV.x * drawn * 0.5;
	// What is not seen is not drawn either.
	VERTEX = seen > 0.004 ? at : eye;
	NORMAL = normalize(eye - at);
}

void fragment() {
	float ends = 1.0 - UV.y * UV.y;
	ALBEDO = as_colour(vec3(0.72, 0.77, 0.82));
	ALPHA = seen * ends;
	ROUGHNESS = 1.0;
}

void light() {
	// A drop bends light on: against a lamp it is far brighter than before it.
	float towards = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 6.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (0.35 + 2.4 * towards);
}
