// SPDX-License-Identifier: GPL-2.0-or-later
// The head of a player: skin with brows and beard, eyes and lashes. All
// players share the textures, which hold colours relative to the tone of the
// skin; what is somebody's own comes from the game (see PlayerFace).
// blender/players/portrait.py makes them.
shader_type spatial;

#include "player_light.gdshaderinc"
#include "weather.gdshaderinc"

const int EYE = 7;
const int LASH = 8;
const float IRIS = 0.0059;
const float PUPIL = 0.0024;

uniform sampler2D skin_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D shape_map : filter_linear_mipmap_anisotropic, repeat_disable;
// The same as shape_map with the lines of an old man.
uniform sampler2D old_map : filter_linear_mipmap_anisotropic, repeat_disable;
// Single hairs of brows (red) and beard (green), dots of a shaved beard (blue).
uniform sampler2D hairs_map : filter_linear_mipmap_anisotropic, repeat_disable;
// Where a beard grows: lip, chin, sides; alpha: from the edge of a brow to its middle.
uniform sampler2D areas_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail_map : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 skin : source_color = vec3(0.8, 0.6, 0.45);
uniform vec3 hair : source_color = vec3(0.2, 0.13, 0.08);
// 1 if there is hair on the head, for the small hairs along its edge.
uniform float fringe = 0.0;
// How much of the hair is grey, and how far it has drawn back at the temples.
uniform float grey = 0.0;
uniform float receding = 0.0;
// How much beard there is above the lip, on the chin and at the sides.
uniform vec3 beard_parts = vec3(0.0);
uniform float stubble = 0.0;
uniform float brows = 0.5;
uniform float freckles = 0.0;
uniform float lips = 0.5;
// How deep the lines of age are.
uniform float lined = 0.0;
uniform vec3 iris : source_color = vec3(0.3, 0.18, 0.1);

varying flat int part;
// How far inside the hairline a point is, in metres.
varying float inside;
varying float height;

void vertex() {
	part = int(COLOR.r * 15.0 + 0.5);
	inside = (COLOR.g - 0.5) * 0.04 - receding * at_temple(VERTEX);
	height = VERTEX.y - 1.66;
}

void fragment() {
	LIGHT_VERTEX = VERTEX + NORMAL * LIFT;
	skin_like = 1.0;
	cloth_like = 0.0;
	if (part == EYE) {
		float r = length(UV2);
		float blur = max(fwidth(r), 0.0002);
		float ring = 0.55 + 0.45 * smoothstep(IRIS, IRIS * 0.62, r);
		float rays = 0.88 + 0.12 * sin(atan(UV2.y, UV2.x) * 23.0);
		vec3 colour = mix(as_light(iris) * ring * rays, vec3(0.004),
				smoothstep(PUPIL + blur, PUPIL - blur, r));
		vec3 white = vec3(0.40, 0.355, 0.335) * (1.0 - 0.55 * smoothstep(0.006, 0.0125, r));
		// A dark ring runs around the iris.
		colour *= 1.0 - 0.6 * smoothstep(IRIS * 0.80, IRIS, r);
		colour = mix(colour, white, smoothstep(IRIS - blur - 0.0002, IRIS + blur + 0.0002, r));
		// The upper lid and its lashes throw a shade on the eye, the corners lie deep.
		float lit = 1.0 - 0.70 * smoothstep(-0.0010, 0.0050, UV2.y);
		ALBEDO = as_colour(colour * lit * (1.0 - 0.35 * smoothstep(0.006, 0.013, abs(UV2.x))));
		ROUGHNESS = 0.12;
		SPECULAR = 0.5;
		skin_like = 0.3;
	} else if (part == LASH) {
		ALBEDO = as_colour(as_light(hair) * 0.25 + 0.006);
		ROUGHNESS = 0.8;
		SPECULAR = 0.2;
	} else {
		vec4 tint = texture(skin_map, UV);
		vec3 shape = mix(texture(shape_map, UV).rgb, texture(old_map, UV).rgb, lined);
		vec3 hairs = texture(hairs_map, UV).rgb;
		vec4 areas = texture(areas_map, UV);
		vec4 pores = texture(detail_map, UV2 * 22.0);
		// Brows: thin ones have only the hairs along their middle.
		float brow_edge = mix(0.93, 0.50, brows);
		float covered = hairs.r * smoothstep(brow_edge - 0.05, brow_edge + 0.09, areas.a)
				* mix(0.75, 1.0, brows);
		// Beard: dense where there is much of it, single hairs where there is little.
		float grown = clamp(dot(areas.rgb, beard_parts), 0.0, 1.0);
		float full = smoothstep(0.5, 0.95, grown);
		covered = max(covered, smoothstep(1.0 - grown, 1.35 - grown, hairs.g) * grown);
		covered = max(covered, full * (0.72 + 0.28 * hairs.g));
		// A shaved beard is a grey shade with dots in it.
		float shaved = max(areas.r, max(areas.g, areas.b)) * stubble * (1.0 - covered);
		shaved *= 0.30 + 0.50 * hairs.b;
		float edge = smoothstep(-0.004, 0.003, inside + 0.0055 - strands(UV2));
		covered = max(covered, edge * 0.985 * fringe);
		// Brows and stubble are too fine for their own light and shade.
		vec2 bend = (shape.rg * 2.0 - 1.0) * (1.0 - 0.75 * covered);
		bend += (pores.ba * 2.0 - 1.0) * 0.22;
		// Brows and beards are darker than the hair, and never lighter than the skin.
		vec3 bare = as_light(skin);
		vec3 bristle = mix(min(as_light(hair) * 0.30, bare * 0.40), as_light(hair) * 0.16,
				step(0.0, inside + 0.004) * fringe);
		bristle = greyed(bristle, grey * (height > 0.0 ? 0.5 : 0.8), UV2 * vec2(1.0, 14.0), 0.0)
				* mix(1.0, 0.72, grey);
		vec3 relative = as_light(tint.rgb) * 1.25;
		// Lips and cheeks are what is red about a face: more on one, less on another.
		float red = clamp((relative.r - relative.g) * 2.2, 0.0, 1.0);
		relative *= mix(vec3(1.0), vec3(1.0, 0.80, 0.80), red * (lips - 0.5));
		relative *= mix(vec3(1.0), vec3(0.78, 0.60, 0.48),
				clamp((1.0 - tint.a) / 0.95, 0.0, 1.0) * freckles);
		vec3 colour = mix(bare * relative, mix(bare * 0.35, bristle, 0.6), shaved);
		colour = mix(colour, bristle * mix(0.75, 1.15, hairs.g), covered);
		// Shade in the folds of skin is red, not grey.
		colour *= mix(mix(vec3(0.72, 0.5, 0.45), vec3(0.6), covered), vec3(1.0), shape.b);
		float oily = grain(UV2 * 170.0) * 0.6 + grain(UV2 * 520.0) * 0.4;
		float rough = mix(0.72 - 0.16 * oily, 0.8, covered);
		drench(colour, rough, covered * 0.8);
		ALBEDO = as_colour(colour);
		NORMAL_MAP = vec3(bend * 0.5 + 0.5, 1.0);
		ROUGHNESS = rough;
		SPECULAR = mix(0.36, 0.15, covered);
		AO = shape.b;
		AO_LIGHT_AFFECT = 0.25;
		skin_like = 1.0 - covered;
	}
}
