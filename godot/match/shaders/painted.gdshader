// SPDX-License-Identifier: GPL-2.0-or-later
// Painted steel and wood, and bare concrete. The colour of the paint is in
// the vertices, how much of the sky a point sees in their alpha. The textures
// say how the paint lies and where it has come off.
shader_type spatial;

// Red: tone, where 0.5 leaves the colour as it is. Green: roughness. Blue:
// where there is still paint.
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 under : source_color = vec3(0.42, 0.25, 0.16);

varying vec3 paint;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	paint = to_linear(COLOR.rgb);
}

void fragment() {
	vec3 look = texture(surface, UV).rgb;
	vec3 colour = mix(under, paint, look.b);
	// A tone is written as it looks: squared, it is light.
	float tone = look.r * 2.0;
	ALBEDO = colour * tone * tone * mix(0.75, 1.0, COLOR.a);
	ROUGHNESS = look.g;
	SPECULAR = 0.4;
	NORMAL_MAP = texture(normals, UV).rgb;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.25;
}
