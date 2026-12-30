// SPDX-License-Identifier: GPL-2.0-or-later
// Timber of any age, with whatever is left of its paint. The colour of the
// paint is in the vertices, how much of the sky a point sees in their alpha.
// The second place on the texture is none: it says how much of the paint is
// left (x, from 0 to 1) and how weathered the wood is (y, from 0 to 1).
shader_type spatial;

#include "colour_space.gdshaderinc"
#include "weather.gdshaderinc"

// Red: tone of the grain, where 0.5 leaves the colour as it is. Green: the
// order in which paint comes off, where it is low first. Blue: cracks, knots.
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 fresh_wood : source_color = vec3(0.86, 0.64, 0.38);
uniform vec3 grey_wood : source_color = vec3(0.55, 0.51, 0.45);

varying vec3 paint;

void vertex() {
	paint = written_to_light(COLOR.rgb);
}

void fragment() {
	vec3 look = texture(surface, UV).rgb;
	float left = clamp(UV2.x, 0.0, 1.0);
	float age = clamp(UV2.y, 0.0, 1.0);
	// From afar the texture is an average, in which no paint has an edge: the
	// edge gets as wide as what the average has lost.
	vec2 texels = vec2(textureSize(surface, 0)) * max(length(dFdx(UV)), length(dFdy(UV)));
	float soft = mix(0.025, 0.4, clamp(log2(max(texels.x, 1.0)) * 0.2, 0.0, 1.0));
	float edge = mix(1.0 + soft, -soft, left);
	float cover = smoothstep(edge - soft, edge + soft, look.g);
	// Paint is thin and dirty where it is about to come off.
	float thin = cover * (1.0 - smoothstep(edge + soft, edge + soft + 0.16, look.g))
			* (1.0 - left);

	// A tone is written as it looks: squared, it is light.
	float grain = 1.0 + (look.r * 2.0 - 1.0) * mix(0.75, 1.15, age);
	vec3 wood = mix(as_light(fresh_wood), as_light(grey_wood), sqrt(age))
			* grain * grain * (1.0 - 0.45 * look.b);
	float coat = 1.0 + (look.r * 2.0 - 1.0) * 0.38;
	vec3 colour = mix(wood, paint * coat * coat * (1.0 - 0.35 * thin), cover);
	colour *= mix(0.7, 1.0, COLOR.a);
	ROUGHNESS = mix(0.92, 0.62, cover);
	float lies = 0.0;
	if (wetness + snow > 0.0) {
		lies = weather(colour, ROUGHNESS, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz,
				normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), mix(1.0, 0.4, cover), COLOR.a);
	}
	ALBEDO = as_colour(colour);
	SPECULAR = 0.35;
	NORMAL_MAP = texture(normals, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.0, 0.6, cover) * (1.0 - 0.85 * lies);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.25;
}
