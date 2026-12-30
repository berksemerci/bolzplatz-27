// SPDX-License-Identifier: GPL-2.0-or-later
// Painted steel and wood, and bare concrete. The colour of the paint is in
// the vertices, how much of the sky a point sees in their alpha. The textures
// say how the paint lies and where it has come off.
shader_type spatial;

#include "colour_space.gdshaderinc"
#include "weather.gdshaderinc"

// Red: tone, where 0.5 leaves the colour as it is. Green: roughness. Blue:
// where there is still paint.
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 under : source_color = vec3(0.42, 0.25, 0.16);
// Rust is not lighter and darker but another colour where it is young: with
// two tones, `under` goes over into this one as red grows.
uniform bool two_tones = false;
uniform vec3 under_young : source_color = vec3(0.7, 0.4, 0.2);
// How much of what it sends back is what stands around it, for bare metal.
uniform float metal = 0.0;

varying vec3 paint;

void vertex() {
	paint = written_to_light(COLOR.rgb);
}

void fragment() {
	vec3 look = texture(surface, UV).rgb;
	vec3 colour = mix(as_light(under), paint, look.b);
	// A tone is written as it looks: squared, it is light.
	float tone = look.r * 2.0;
	colour *= tone * tone;
	if (two_tones) {
		colour = mix(mix(as_light(under), as_light(under_young), look.r),
				paint * tone * tone, look.b);
	}
	colour *= mix(0.75, 1.0, COLOR.a);
	ROUGHNESS = look.g;
	float lies = 0.0;
	if (wetness + snow > 0.0) {
		lies = weather(colour, ROUGHNESS, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz,
				normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), look.g * 0.6, COLOR.a);
	}
	ALBEDO = as_colour(colour);
	METALLIC = metal * (1.0 - lies);
	SPECULAR = 0.4;
	NORMAL_MAP = texture(normals, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0 - 0.85 * lies;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.25;
}
