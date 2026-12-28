// SPDX-License-Identifier: GPL-2.0-or-later
// The bare earth of an empty lot, from pictures made in Blender
// (blender/pitch/earth.py). Its lines were scraped with a heel: a groove
// down to the damp earth, and what came out of it heaped along both sides.
// Without a fence around it the floor frays out into what lies beyond.
shader_type spatial;

#include "colour_space.gdshaderinc"
#include "pitch_lines.gdshaderinc"

const float TILE = 3.0;

// Dry earth and damp earth.
uniform vec3 colour_a : source_color = vec3(0.56, 0.46, 0.34);
uniform vec3 colour_b : source_color = vec3(0.48, 0.38, 0.28);
uniform vec3 grass_colour : source_color = vec3(0.41, 0.46, 0.22);
uniform vec3 line_colour : source_color = vec3(0.85, 0.77, 0.6);
// From 0, a lot that is overgrown, to 1, one where nothing grows any more.
uniform float wear_amount = 0.5;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Half the size of the whole floor.
uniform vec2 floor_half = vec2(23.0, 13.0);
uniform bool frayed = false;
uniform sampler2D floor_light : hint_default_white, repeat_disable, filter_linear;
// Red: tone, green: stones, blue: how high it stands.
uniform sampler2D earth_surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// The whole floor: its hollows and ruts, and what is where on it. Red: pale
// dust, green: grass, blue: damp.
uniform sampler2D earth_relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth_marks : repeat_disable, filter_linear_mipmap_anisotropic;

varying vec2 ground;
// Straight up, as the camera sees it.
varying vec3 upright;

void vertex() {
	ground = VERTEX.xz;
	upright = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 p = ground;
	vec2 on_floor = p / (floor_half * 2.0) + 0.5;
	float pixel = max(max(fwidth(p.x), fwidth(p.y)), 1e-4);
	float fine = texture(noise, p / 6.1 + vec2(0.37, 0.11)).r;
	if (frayed) {
		vec2 inwards = floor_half - abs(p);
		float left = min(inwards.x, inwards.y) / 1.5;
		if (left < fine * 0.7 + texture(noise, p / 1.3).r * 0.3) {
			discard;
		}
	}

	vec3 stuff = texture(earth_surface, p / TILE).rgb;
	// Again, larger and turned, so that nobody sees it repeat.
	vec3 again = texture(earth_surface, vec2(p.y, -p.x) / (TILE * 2.7) + 0.31).rgb;
	stuff.r += (again.r - 0.5) * 0.5;
	stuff.b += (again.b - 0.5) * 0.4;
	vec3 marks = texture(earth_marks, on_floor).rgb;

	vec3 dry = as_light(colour_a);
	vec3 damp = as_light(colour_b);
	vec3 colour = mix(dry, damp, clamp(marks.b + (0.5 - stuff.b) * 0.35, 0.0, 1.0));
	colour = mix(colour, dry * 1.28, marks.r * (0.35 + 0.5 * wear_amount));
	float tone = clamp(stuff.r, 0.0, 1.0) * 2.0;
	colour *= tone * tone;
	// Stones are greyer than the earth they lie in.
	colour = mix(colour, vec3(dot(colour, vec3(0.3, 0.6, 0.1))) * vec3(1.12, 1.06, 0.98),
			stuff.g * 0.7);

	// Weeds grow in the hollows between the clods first.
	float grown = marks.g * (1.5 - 0.7 * wear_amount);
	float blades = texture(noise, p / vec2(0.9, 1.4)).r;
	grown = smoothstep(0.3, 0.62, grown + (blades - 0.5) * 0.45 - (stuff.b - 0.5) * 0.3);
	vec3 weed = as_light(grass_colour) * (0.55 + 0.9 * blades) * mix(vec3(1.0),
			vec3(1.35, 1.12, 0.8), fine);
	colour = mix(colour, weed, grown * 0.85);

	// A heel does not draw as straight as a brush, nor press as hard all along.
	vec2 slip = vec2(texture(noise, p / 21.0 + vec2(0.2, 0.7)).r,
			texture(noise, p / 21.0 + vec2(0.8, 0.3)).r) - 0.5;
	float away = lines(p + slip * 0.13) + (fine - 0.5) * 0.035;
	float pressed = smoothstep(0.12, 0.4, texture(noise, p / 9.0 + vec2(0.61, 0.17)).r + 0.12);
	pressed *= 1.0 - 0.45 * marks.r * wear_amount;
	float groove = clamp(0.5 - away / max(pixel, 0.02), 0.0, 1.0) * pressed;
	float heap = exp(-pow((away - 0.035) / max(0.032, pixel * 0.6), 2.0)) * pressed;
	vec3 scraped = as_light(line_colour);
	colour = mix(colour, scraped * (0.78 + 0.44 * stuff.r), groove * 0.86);
	colour = mix(colour, damp * 0.62, heap * 0.5);

	vec3 near = texture(earth_normal, p / TILE).rgb * 2.0 - 1.0;
	vec3 broad = texture(earth_relief, on_floor).rgb * 2.0 - 1.0;
	near.xy = near.xy * (1.0 - 0.4 * groove) + broad.xy * 1.1;
	NORMAL_MAP = normalize(vec3(near.xy, max(near.z, 0.2))) * 0.5 + 0.5;
	ALBEDO = as_colour(colour);
	ROUGHNESS = 1.0 - 0.15 * marks.b * (1.0 - grown);
	SPECULAR = 0.0;
	AO = texture(floor_light, on_floor).r * (0.8 + 0.2 * smoothstep(0.1, 0.5, stuff.b));
	AO_LIGHT_AFFECT = 0.2;
}

// A sun that stands low rakes over every clod: half the floor would be black
// and the rest burn. It is held back there, as the surroundings are, whose
// evening light was baked.
void light() {
	float level = max(dot(normalize(upright), LIGHT), 0.0);
	float low = 1.0 - smoothstep(0.3, 0.6, level);
	float meets = mix(max(dot(NORMAL, LIGHT), 0.0), level, low * 0.6);
	vec3 power = LIGHT_COLOR / PI;
	float grey = dot(power, vec3(0.2126, 0.7152, 0.0722));
	power = mix(power, vec3(grey), low * 0.45);
	DIFFUSE_LIGHT += power * meets * ATTENUATION;
}
