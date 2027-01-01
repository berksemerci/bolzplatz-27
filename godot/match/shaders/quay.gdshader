// SPDX-License-Identifier: GPL-2.0-or-later
// The paving of a place made in Blender. As baked.gdshader, and on top a map
// of what years of use have left on the ground: puddles, moss, sand, stains.
shader_type spatial;
render_mode ambient_light_disabled;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode fog_disabled;
#endif

#include "baked.gdshaderinc"

// R water, G moss, B sand and dust, A stains (1 is clean).
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_disable;
// The part of the ground the map covers: x, z, width and depth in metres.
uniform vec4 wear_place = vec4(-64.0, -22.0, 128.0, 48.0);

varying vec3 place;
varying vec4 look;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	look = COLOR;
	light_at = pick_light(UV2, CUSTOM0);
	day_at = UV2;
}

void fragment() {
	int code = int(look.a * 255.0 + 0.5);
	int material = code % 16;
	int by = code / 16;
	vec3 paint = look.rgb * look.rgb;
	if (by >= 1 && by <= 6) {
		paint *= as_light(paints[by - 1]);
	}
	vec4 colour = texture(colour_tiles, vec3(UV, float(material)));
	colour.rgb = as_light(colour.rgb);
	vec4 surface = texture(surface_tiles, vec3(UV, float(material)));
	float takes = clamp((colour.a * 255.0 - 12.0) / 243.0, 0.0, 1.0);
	vec3 seen = colour.rgb * mix(vec3(1.0), paint, takes);
	vec3 flat_normal = normalize(NORMAL);
	vec2 slopes = surface.ag;
	float roughness = surface.r;

	vec2 at = (place.xz - wear_place.xy) / wear_place.zw;
	float here = step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y) * step(at.y, 1.0)
			* step(-0.3, place.y);
	vec4 worn = mix(vec4(0.0, 0.0, 0.0, 1.0), texture(wear, at), here);
	// How deep a point lies between the stones: water, moss and sand get
	// there first.
	float deep = 1.0 - surface.b;
	float low = clamp(deep * 1.6 + (1.0 - takes) * 0.5, 0.0, 1.0);
	// Paving far away repeats; the wear breaks that up.
	seen *= mix(0.8, 1.12, as_light(texture(colour_tiles,
			vec3(place.xz * 0.021, 0.0)).rgb).g * 2.6);
	float sand = smoothstep(0.35, 0.65, worn.b * (0.55 + low));
	seen = mix(seen, vec3(0.36, 0.29, 0.2) * (0.8 + 0.5 * colour.g), sand * 0.8);
	float green = smoothstep(0.35, 0.6, worn.g * (0.5 + low));
	seen = mix(seen, vec3(0.055, 0.075, 0.022) * (0.6 + 2.2 * colour.g), green * 0.85);
	roughness = mix(roughness, 0.96, max(sand, green));
	seen *= mix(vec3(0.42, 0.4, 0.38), vec3(1.0), worn.a);
	// Rain fills the old puddles, and many more between the stones, but not
	// under a roof.
	float falls = wetness > 0.0 ? wetness * smoothstep(0.1, 0.4, under_sky()) : 0.0;
	float rained = falls * (0.34 + 0.3 * weather_noise(place.xz * 0.37)
			+ 0.12 * weather_noise(place.xz * 1.3)) * step(-0.3, place.y);
	float damp = smoothstep(0.1, 0.45, max(worn.r, rained));
	float under_water = smoothstep(0.42, 0.62, max(worn.r * (1.0 + 0.5 * falls), rained)
			+ low * 0.18);
	seen *= mix(1.0, 0.5, damp);
	roughness = mix(roughness, 0.38, damp * 0.8);
	roughness = mix(roughness, 0.05, under_water);
	slopes = mix(slopes, vec2(0.5), under_water * 0.94);

	vec3 normal = bend(flat_normal, VERTEX, UV, slopes);
	if (under_water * falls > 0.0) {
		vec2 ring = rings(place.xz, length(fwidth(place.xz)), TIME) * under_water;
		normal = normalize(normal + (VIEW_MATRIX * vec4(ring.x, 0.0, ring.y, 0.0)).xyz);
	}
	float lies = snow > 0.0 ? snow_on(place, normalize((INV_VIEW_MATRIX
			* vec4(flat_normal, 0.0)).xyz), under_sky()) : 0.0;
	if (lies > 0.0) {
		// Where people walk it is trodden, and dark in the joints.
		lies *= mix(0.62, 1.0, smoothstep(0.35, 0.6, weather_noise(place.xz * 0.23)
				+ 0.2 * surface.b));
		seen = mix(seen, snow_colour(place), lies);
		roughness = mix(roughness, 0.92, lies);
		normal = normalize(mix(normal, flat_normal, lies * 0.7));
	}
	vec4 light_here = cloud_over(read_light(light_at));
	baked = light_here.rgb;
	seen_sun = light_here.a;
	float open = clamp(dull(baked) * 4.0, 0.0, 1.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	baked *= 1.0 + 1.2 * dot(normal - flat_normal, up);
	baked *= mix(0.55, 1.0, mix(surface.b, 1.0, under_water));

	NORMAL = normal;
	float lost = haze(VERTEX);
	ALBEDO = as_colour(seen * (1.0 - lost));
	ROUGHNESS = roughness;
	EMISSION = through_air(mirror(normal, VIEW, INV_VIEW_MATRIX, roughness, open)
			+ without_sun(seen, baked, place), by_day(seen, baked), lost);
}
