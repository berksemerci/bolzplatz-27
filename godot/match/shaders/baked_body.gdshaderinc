// SPDX-License-Identifier: GPL-2.0-or-later
// All of the shader for things made in Blender, but for its first lines: one
// shader draws them once, another in many copies with a paint each (COPIES).

#include "baked.gdshaderinc"

varying vec3 place;
varying vec4 look;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	look = COLOR;
	light_at = pick_light(UV2, CUSTOM0);
	day_at = UV2;
#ifdef COPIES
	if (int(COLOR.a * 255.0 + 0.5) / 16 == COPY) {
		look.rgb *= INSTANCE_CUSTOM.rgb;
	}
#endif
}

void fragment() {
	int code = int(look.a * 255.0 + 0.5);
	int material = code % 16;
	int by = code / 16;
	vec3 paint = look.rgb * look.rgb;
	if (by >= 1 && by <= 6) {
		paint *= as_light(paints[by - 1]);
		if (by <= 3 && by >= 2 && wall_material >= 0) {
			material = wall_material;
		}
	}
	vec4 colour = texture(colour_tiles, vec3(UV, float(material)));
	colour.rgb = as_light(colour.rgb);
	vec4 surface = texture(surface_tiles, vec3(UV, float(material)));
	float takes = clamp((colour.a * 255.0 - 12.0) / 243.0, 0.0, 1.0);
	vec3 seen = colour.rgb * mix(vec3(1.0), paint, takes);
	vec3 smooth_normal = normalize(NORMAL);
	vec3 normal = bend(smooth_normal, VERTEX, UV, surface.ag);
	float roughness = surface.r;
	vec4 light_here = cloud_over(read_light(light_at));
	baked = light_here.rgb;
	seen_sun = light_here.a;
	float open = clamp(dull(baked) * 4.0, 0.0, 1.0);

	if (by >= GLASS) {
		normal = smooth_normal;
		seen = by == LAMP ? paint * 0.8 : vec3(0.02, 0.025, 0.028);
		roughness = by == LAMP ? 0.4 : 0.06;
	}
	float lies = weather_here(seen, roughness, place, smooth_normal, INV_VIEW_MATRIX,
			by >= GLASS ? 0.0 : mix(0.35, 1.0, surface.r));
	normal = normalize(mix(normal, smooth_normal, lies * 0.85));
	// Baked light comes from all around; let a bend in the surface show in it.
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	baked *= 1.0 + 0.45 * dot(normal - smooth_normal, up);
	baked *= mix(0.55, 1.0, surface.b);

	NORMAL = normal;
	float lost = haze(VERTEX);
	ALBEDO = as_colour(seen * (1.0 - lost));
	ROUGHNESS = roughness;
	vec3 glow = mirror(normal, VIEW, INV_VIEW_MATRIX, roughness, open)
			+ without_sun(seen, baked, place);
	if (by == LIT_GLASS) {
		float on = step(look.r * look.r * 0.85 + 0.1, lamps);
		// Not every room is lit alike: green dims it, blue makes it warmer.
		glow += as_light(window_light) * mix(vec3(1.0), vec3(1.0, 0.72, 0.42), look.b)
				* on * 1.4 * (1.0 - look.g * look.g);
	} else if (by == LAMP) {
		glow += as_light(lamp_light) * step(0.3, lamps) * 6.0;
	}
	EMISSION = through_air(glow, by_day(seen, baked), lost);
}
