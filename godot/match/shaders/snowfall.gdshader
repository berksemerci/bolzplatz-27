// SPDX-License-Identifier: GPL-2.0-or-later
// Falling snow, drawn as the rain is (see rain.gdshader), but slow, and every
// flake sways on its own way down.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords,
		specular_disabled;

#include "colour_space.gdshaderinc"

uniform vec3 room = vec3(18.0, 12.0, 18.0);
uniform vec3 fall = vec3(0.75, -1.15, 0.2);
uniform float wide = 0.024;
uniform float strength = 0.95;
uniform float nearest = 1.0;
const int DRY = 6;
uniform vec4 dry[DRY];
uniform float dry_up_to[DRY];

varying float seen;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
	vec3 middle = eye + normalize(vec3(ahead.x, 0.0, ahead.z) + 1e-4) * room.z * 0.42;
	vec3 way = fall * vec3(0.7 + 0.6 * UV2.y, 0.75 + 0.5 * UV2.x, 1.0);
	vec3 at = VERTEX * room + way * TIME;
	float phase = UV2.x * TAU;
	at.x += 0.22 * sin(TIME * (0.9 + 0.8 * UV2.y) + phase);
	at.z += 0.2 * cos(TIME * (0.7 + 0.9 * UV2.x) + phase * 1.7);
	at = middle + (fract((at - middle) / room) - 0.5) * room;
	float far = distance(at, eye);
	float pixel = far * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float own = wide * (0.6 + 0.8 * UV2.y);
	float drawn = max(own, pixel * 1.7);
	vec3 edge = abs(at - middle) / room * 2.0;
	seen = strength * min(own * own / (drawn * drawn) * 1.3, 1.0)
			* smoothstep(nearest * 0.6, nearest * 1.6, far)
			* (1.0 - smoothstep(0.75, 1.0, max(edge.x, edge.z)));
	for (int i = 0; i < DRY; i++) {
		if (at.y < dry_up_to[i] && all(greaterThan(at.xz, dry[i].xy))
				&& all(lessThan(at.xz, dry[i].zw))) {
			seen = 0.0;
		}
	}
	at += (INV_VIEW_MATRIX[0].xyz * UV.x + INV_VIEW_MATRIX[1].xyz * UV.y) * drawn * 0.5;
	VERTEX = seen > 0.004 ? at : eye;
	NORMAL = normalize(eye - at);
}

void fragment() {
	float edge = 1.0 - smoothstep(0.35, 1.0, length(UV));
	ALBEDO = as_colour(vec3(0.9, 0.93, 0.97));
	ALPHA = seen * edge;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * 0.8;
}
