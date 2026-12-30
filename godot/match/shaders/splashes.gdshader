// SPDX-License-Identifier: GPL-2.0-or-later
// Where drops strike the ground of a pitch: a few droplets fly up over a ring of
// water, fall back, and the next one strikes somewhere else.
//
// VERTEX  a place on the floor, x and z from 0 to 1
// UV      the corner of the sheet: x from -1 to 1, y from 0 (below) to 1
// UV2     two chances of its own, from 0 to 1
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords,
		specular_disabled;

#include "colour_space.gdshaderinc"

// The part of the ground they fall on: from x and z, to x and z.
uniform vec4 area = vec4(-24.5, -14.5, 24.5, 14.5);
uniform float strength = 0.42;
uniform vec2 size = vec2(0.13, 0.075);

varying float age;
varying float seen;
varying float own;

float chance(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	float since = TIME * (4.2 + 1.6 * UV2.y) + UV2.x * 10.0;
	float turn = floor(since);
	age = since - turn;
	vec2 on = fract(VERTEX.xz + vec2(chance(vec2(turn, UV2.x * 91.0)),
			chance(vec2(UV2.y * 73.0, turn))));
	vec3 at = vec3(mix(area.x, area.z, on.x), 0.004, mix(area.y, area.w, on.y));
	vec3 eye = CAMERA_POSITION_WORLD;
	float far = distance(at, eye);
	float pixel = far * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	vec2 drawn = max(size * (0.7 + 0.6 * UV2.x), vec2(pixel * 2.0));
	seen = strength * (1.0 - age * age) * min(size.x / drawn.x, 1.0)
			* mix(1.0, 0.3, smoothstep(6.0, 24.0, far));
	own = turn * 0.37 + UV2.y * 57.0;
	at += INV_VIEW_MATRIX[0].xyz * UV.x * drawn.x * 0.5 + vec3(0.0, UV.y * drawn.y, 0.0);
	VERTEX = at;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 at = vec2(UV.x * size.x * 0.5, UV.y * size.y);
	float blur = length(fwidth(at));
	float water = 0.0;
	for (int i = 0; i < 5; i++) {
		float to_side = chance(vec2(own, float(i) * 3.1)) * 2.0 - 1.0;
		float high = 0.45 + 0.55 * chance(vec2(float(i) * 5.7, own));
		vec2 drop = vec2(to_side * age * 0.42 * size.x, high * 3.4 * age * (1.0 - age) * size.y);
		water += 1.0 - smoothstep(0.0012, 0.0034 + blur * 0.7, distance(at, drop));
	}
	// The ring it leaves, seen from the side.
	float ring = length(vec2(at.x, (at.y - 0.006) * 3.2)) - age * 0.4 * size.x;
	water += 0.5 * (1.0 - smoothstep(0.002, 0.006 + blur, abs(ring))) * (1.0 - age);
	ALBEDO = as_colour(vec3(0.8, 0.84, 0.88));
	ALPHA = clamp(water, 0.0, 1.0) * seen;
	ROUGHNESS = 1.0;
}

void light() {
	float towards = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 4.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (0.5 + 1.6 * towards);
}
