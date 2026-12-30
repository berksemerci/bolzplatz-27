// SPDX-License-Identifier: GPL-2.0-or-later
// The ground of the empty lot: earth, thin dry grass, turf and gravel, laid
// out by a map and grown into each other where one stands higher than the
// other (blender/lot/soil.py). Light as in baked.gdshader.
shader_type spatial;
render_mode ambient_light_disabled;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode fog_disabled;
#endif

#include "baked.gdshaderinc"

// R grass, G damp and then water, B gravel, A wear (1 is clean).
uniform sampler2D ground_map : filter_linear_mipmap_anisotropic, repeat_disable;
// The part of the ground the map covers: x, z, width and depth in metres.
uniform vec4 map_place = vec4(-64.0, -44.0, 128.0, 68.0);

// The layers of the tiles, and how many metres each covers.
const float EARTH = 0.0;
const float TURF = 1.0;
const float GRAVEL = 2.0;
const float STRAW = 3.0;
const vec4 METRES = vec4(3.0, 2.6, 1.8, 2.6);

// On the pitch the shade of an evening is warmer than the sky makes it.
const vec3 EVENING = vec3(1.14, 0.96, 0.74);
// The pitch comes out paler by day in the Compatibility renderer, redder in the
// evening and darker at night. The ground around it follows.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const vec3 LIKE_THE_PITCH[3] = {
		vec3(1.18, 1.24, 1.38), vec3(1.56, 1.25, 1.0), vec3(0.76, 0.65, 0.66)};
#else
const vec3 LIKE_THE_PITCH[3] = {vec3(1.0), vec3(1.0), vec3(1.0)};
#endif

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	light_at = pick_light(UV2, CUSTOM0);
	day_at = UV2;
}

// How much of a layer shows where its share is `amount`: first where it
// stands high.
float grown(float amount, float high, float from, float to) {
	return smoothstep(from, to, amount + (high - 0.5) * 0.34);
}

void fragment() {
	vec2 at = (place.xz - map_place.xy) / map_place.zw;
	vec4 here = texture(ground_map, at);
	vec2 uv = place.xz / METRES.x;
	vec4 colour = texture(colour_tiles, vec3(uv, EARTH));
	vec4 surface = texture(surface_tiles, vec3(uv, EARTH));
	// The same earth again, larger and turned, so that no tile shows.
	vec2 wide = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * place.xz * 0.077;
	float broad = as_light(texture(colour_tiles, vec3(wide, EARTH)).rgb).g * 5.4;
	vec3 seen = as_light(colour.rgb);

	vec2 uv_straw = place.xz / METRES.w;
	vec4 other = texture(colour_tiles, vec3(uv_straw, STRAW));
	float share = grown(here.r, other.a, 0.12, 0.34);
	seen = mix(seen, as_light(other.rgb), share);
	surface = mix(surface, texture(surface_tiles, vec3(uv_straw, STRAW)), share);

	vec2 uv_turf = place.xz / METRES.y;
	other = texture(colour_tiles, vec3(uv_turf, TURF));
	share = grown(here.r, other.a, 0.44, 0.74);
	seen = mix(seen, as_light(other.rgb) * vec3(1.12, 1.1, 1.0), share);
	surface = mix(surface, texture(surface_tiles, vec3(uv_turf, TURF)), share);
	float green = share;

	vec2 uv_gravel = place.xz / METRES.z;
	other = texture(colour_tiles, vec3(uv_gravel, GRAVEL));
	share = grown(here.b, other.a, 0.3, 0.62);
	seen = mix(seen, as_light(other.rgb), share);
	surface = mix(surface, texture(surface_tiles, vec3(uv_gravel, GRAVEL)), share);

	seen *= mix(0.72, 1.2, clamp(broad * 0.5, 0.0, 1.0));
	seen *= mix(vec3(0.6, 0.56, 0.52), vec3(1.0), here.a);
	seen *= LIKE_THE_PITCH[light_time];
	float roughness = surface.r;
	// Rain soaks all of it and stands wherever it is low.
	float rained = wetness * (0.36 + 0.3 * weather_noise(place.xz * 0.31)
			+ 0.14 * weather_noise(place.xz * 1.1) - 0.2 * green);
	float damp = smoothstep(0.08, 0.5, max(here.g, rained)) * (1.0 - 0.4 * green * wetness);
	float water = smoothstep(0.56, 0.7, max(here.g * (1.0 + 0.4 * wetness), rained)
			+ (1.0 - surface.b) * 0.12);
	seen *= mix(vec3(1.0), vec3(0.5, 0.47, 0.44), damp);
	seen *= mix(1.0, 0.72, water);
	roughness = mix(roughness, 0.55, damp * 0.7);
	roughness = mix(roughness, 0.04, water);
	vec2 slopes = mix(surface.ag, vec2(0.5), water * 0.97);

	vec3 flat_normal = normalize(NORMAL);
	vec3 normal = bend(flat_normal, VERTEX, uv, slopes);
	if (water * wetness > 0.0) {
		vec2 ring = rings(place.xz, length(fwidth(place.xz)), TIME) * water;
		normal = normalize(normal + (VIEW_MATRIX * vec4(ring.x, 0.0, ring.y, 0.0)).xyz);
	}
	if (snow > 0.0) {
		// Blades and clods look out of it, and the paths are trodden.
		float lies = snow_on(place, normalize((INV_VIEW_MATRIX * vec4(flat_normal, 0.0)).xyz),
				under_sky());
		lies *= mix(0.55, 1.0, smoothstep(0.25, 0.55, weather_noise(place.xz * 0.27)
				+ 0.35 * (0.5 - surface.b) + 0.25 * green));
		seen = mix(seen, snow_colour(place) * LIKE_THE_PITCH[light_time], lies);
		roughness = mix(roughness, 0.92, lies);
		normal = normalize(mix(normal, flat_normal, lies * 0.7));
		green *= 1.0 - lies;
	}
	vec4 light_here = cloud_over(read_light(light_at));
	baked = light_here.rgb * (light_time == 1 && wetness + snow <= 0.0 ? EVENING : vec3(1.0));
	seen_sun = light_here.a;
	float open = clamp(dull(baked) * 4.0, 0.0, 1.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	baked *= 1.0 + 1.2 * dot(normal - flat_normal, up);
	baked *= mix(0.55, 1.0, mix(surface.b, 1.0, water));

	NORMAL = normal;
	float lost = haze(VERTEX);
	ALBEDO = as_colour(seen * (1.0 - lost));
	ROUGHNESS = roughness;
	EMISSION = through_air(mirror(normal, VIEW, INV_VIEW_MATRIX, roughness, open)
			* mix(1.0 - green * 0.6, 1.0, water) + without_sun(seen, baked, place),
			by_day(seen, baked), lost);
}
