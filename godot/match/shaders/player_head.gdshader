// SPDX-License-Identifier: GPL-2.0-or-later
// The head of a player: skin with brows and beard, eyes and lashes. The
// textures hold colours relative to the tone of the skin, which comes from
// the game, as does the colour of the hair.
// blender/players/portrait.py makes them.
shader_type spatial;

#include "player_light.gdshaderinc"

const int EYE = 7;
const int LASH = 8;
const float IRIS = 0.0059;
const float PUPIL = 0.0024;

uniform sampler2D skin_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D shape_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail_map : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 skin : source_color = vec3(0.8, 0.6, 0.45);
uniform vec3 hair : source_color = vec3(0.2, 0.13, 0.08);
uniform vec3 iris : source_color = vec3(0.3, 0.18, 0.1);

varying flat int part;

void vertex() {
	part = int(COLOR.r * 15.0 + 0.5);
}

void fragment() {
	skin_like = 1.0;
	cloth_like = 0.0;
	if (part == EYE) {
		float r = length(UV2);
		float blur = max(fwidth(r), 0.0002);
		float ring = 0.55 + 0.45 * smoothstep(IRIS, IRIS * 0.62, r);
		float rays = 0.88 + 0.12 * sin(atan(UV2.y, UV2.x) * 23.0);
		vec3 colour = mix(iris * ring * rays, vec3(0.004), smoothstep(PUPIL + blur, PUPIL - blur, r));
		vec3 white = vec3(0.52, 0.49, 0.47) * (1.0 - 0.35 * smoothstep(0.007, 0.012, r));
		colour = mix(colour, white, smoothstep(IRIS - blur, IRIS + blur, r));
		// The upper lid throws a shade on the eye.
		ALBEDO = colour * mix(1.0, 0.45, smoothstep(-0.001, 0.0065, UV2.y));
		ROUGHNESS = 0.12;
		SPECULAR = 0.5;
		skin_like = 0.3;
	} else if (part == LASH) {
		ALBEDO = hair * 0.25 + 0.006;
		ROUGHNESS = 0.8;
		SPECULAR = 0.2;
	} else {
		vec4 tint = texture(skin_map, UV);
		vec3 shape = texture(shape_map, UV).rgb;
		vec4 pores = texture(detail_map, UV2 * 22.0);
		vec2 bend = shape.rg * 2.0 - 1.0 + (pores.ba * 2.0 - 1.0) * 0.22;
		float covered = clamp((1.0 - tint.a) / 0.95, 0.0, 1.0);
		vec3 colour = mix(skin * tint.rgb * 1.25, hair * 0.8, covered);
		// Shade in the folds of skin is red, not grey.
		ALBEDO = colour * mix(mix(vec3(0.72, 0.5, 0.45), vec3(0.6), covered), vec3(1.0), shape.b);
		NORMAL_MAP = vec3(bend * 0.5 + 0.5, 1.0);
		ROUGHNESS = mix(0.5, 0.62, covered);
		SPECULAR = 0.45;
		AO = shape.b;
		AO_LIGHT_AFFECT = 0.25;
		skin_like = 1.0 - covered;
	}
}
