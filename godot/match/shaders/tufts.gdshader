// SPDX-License-Identifier: GPL-2.0-or-later
// Tufts of grass, weeds and flowers of the empty lot: modelled blades
// (blender/lot/growth.py) in many copies. They take the baked light of the
// ground they stand on, and are lit like it, so that they belong to it.
//
// COLOR rgb: the root of their paint
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode fog_disabled;
#endif

#include "baked.gdshaderinc"

// Lead from x, z and 1 to the place on the light map.
uniform vec3 light_u;
uniform vec3 light_v;
uniform float wind = 1.0;
// Nothing grows where a floor has been laid: from x and z to x and z.
const int FLOORS = 2;
uniform vec4 floors[FLOORS];

varying vec3 place;
varying vec3 paint;
varying vec4 ground_light;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	for (int i = 0; i < FLOORS; i++) {
		if (all(greaterThan(root, floors[i].xy)) && all(lessThan(root, floors[i].zw))) {
			VERTEX = vec3(0.0);
		}
	}
	vec3 foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 tint = INSTANCE_CUSTOM.rgb * INSTANCE_CUSTOM.rgb;
	paint = COLOR.rgb * COLOR.rgb * tint;
	vec3 on_ground = vec3(foot.xz, 1.0);
	vec4 mapped = textureLod(light_map, vec2(dot(on_ground, light_u), dot(on_ground, light_v)), 0.0);
	ground_light = vec4(mapped.rgb * mapped.rgb * BRIGHTEST,
			clamp((mapped.a * 255.0 - 16.0) / 239.0, 0.0, 1.0));
	ground_light = cloud_over(ground_light);
	if (snow > 0.0) {
		// The tips look out of the snow, and some of it hangs on them.
		paint = mix(paint, SNOW_COLOUR, snow * (0.35 + 0.45 * weather_chance(foot.xz * 7.0)));
		VERTEX.y *= 1.0 - 0.35 * snow;
	}
	paint *= 1.0 - 0.22 * wetness;
	float bends = clamp(VERTEX.y, 0.0, 0.6) * 0.16 * wind;
	float phase = foot.x * 0.6 + foot.z * 0.4;
	VERTEX.x += (sin(TIME * 1.7 + phase) + 0.5 * sin(TIME * 4.3 + phase * 3.0)) * bends;
	// Seen as part of the ground, not as single blades.
	NORMAL = normalize(mix(NORMAL * sign(NORMAL.y + 0.001), vec3(0.0, 1.0, 0.0), 0.72));
}

void fragment() {
	baked = ground_light.rgb
			* (light_time == 1 && wetness + snow <= 0.0 ? vec3(1.14, 0.96, 0.74) : vec3(1.0));
	seen_sun = ground_light.a;
	NORMAL = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	NORMAL = dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) < 0.0 ? -NORMAL : NORMAL;
	float lost = haze(VERTEX);
	ALBEDO = as_colour(paint * (1.0 - lost));
	ROUGHNESS = mix(0.75, 0.4, wetness);
	EMISSION = through_air(without_sun(paint, baked, place), by_day(paint, baked), lost);
}
