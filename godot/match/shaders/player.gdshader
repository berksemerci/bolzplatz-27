// SPDX-License-Identifier: GPL-2.0-or-later
// A player from the neck down: skin, shirt, shorts, socks, boots, gloves.
// The textures say what is where and how it is shaped; every colour, and the
// number on the shirt, comes from the game. blender/players/kit.py lists what
// the channels of the textures mean.
shader_type spatial;
render_mode cull_disabled;

#include "player_light.gdshaderinc"
#include "weather.gdshaderinc"

const int JERSEY = 0;
const int COLLAR = 1;
const int SHORTS = 2;
const int SOCK = 3;
const int SKIN = 4;
const int BOOT = 5;
const int GLOVE = 6;

uniform sampler2D shape_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mask_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D digits_map : filter_linear_mipmap, repeat_disable;

uniform vec3 shirt : source_color = vec3(0.8, 0.1, 0.1);
uniform vec3 shirt_trim : source_color = vec3(0.95);
uniform vec3 shorts : source_color = vec3(0.95);
uniform vec3 shorts_trim : source_color = vec3(0.8, 0.1, 0.1);
uniform vec3 socks : source_color = vec3(0.8, 0.1, 0.1);
uniform vec3 socks_trim : source_color = vec3(0.95);
uniform vec3 number_colour : source_color = vec3(0.95);
uniform vec3 skin : source_color = vec3(0.8, 0.6, 0.45);
uniform vec3 boots : source_color = vec3(0.1);
uniform vec3 boots_trim : source_color = vec3(0.9);
uniform vec3 gloves : source_color = vec3(0.95);
// Tens and ones of the shirt number; -1 for a place without a digit.
uniform vec2 number = vec2(-1.0, -1.0);

varying flat int part;
varying flat float side_of_shirt;
varying flat float turn;

void vertex() {
	part = int(COLOR.r * 15.0 + 0.5);
	side_of_shirt = COLOR.g;
	turn = COLOR.b * TAU;
}

// Turns a normal of a repeating pattern to how its piece lies in the texture.
vec2 turned(vec2 n) {
	return vec2(n.x * cos(turn) - n.y * sin(turn), n.x * sin(turn) + n.y * cos(turn));
}

// How far a point is inside a digit: 0 on its edge, positive inside. `at` is
// measured from the middle of the digit, in heights of a digit.
float digit(float which, vec2 at) {
	vec2 cell = vec2(at.x * 1.5 + 0.5, 0.5 - at.y);
	if (which < 0.0) {
		return -1.0;
	}
	vec2 near = clamp(cell, vec2(0.03, 0.01), vec2(0.97, 0.99));
	return textureLod(digits_map, vec2((which + near.x) * 0.1, near.y), 0.0).r - 0.5
			- length(cell - near);
}

// The number as a height above the edge of its digits, around the origin.
float number_at(vec2 at, float height) {
	vec2 p = at / height;
	if (number.x < 0.0) {
		return digit(number.y, p);
	}
	return max(digit(number.x, p + vec2(0.31, 0.0)), digit(number.y, p - vec2(0.31, 0.0)));
}

void fragment() {
	LIGHT_VERTEX = VERTEX + NORMAL * LIFT;
	vec3 shape = texture(shape_map, UV).rgb;
	vec3 mask = texture(mask_map, UV).rgb;
	vec2 bend = shape.rg * 2.0 - 1.0;
	float closed = shape.b;
	vec3 shirt_light = as_light(shirt);
	vec3 trim_light = as_light(shirt_trim);
	vec3 skin_light = as_light(skin);
	vec3 boots_light = as_light(boots);
	vec3 laces_light = as_light(boots_trim);
	vec3 colour = shirt_light;
	float rough = 0.8;
	float shiny = 0.5;
	float uneven = 0.86 + 0.28 * mask.b;
	skin_like = 0.0;
	cloth_like = 1.0;
	if (part == SKIN) {
		vec4 pores = texture(detail_map, UV2 * 22.0);
		bend += (pores.ba * 2.0 - 1.0) * 0.30;
		float red = clamp((mask.b - 0.5) * 2.0, -1.0, 1.0);
		colour = skin_light * mix(vec3(1.0), vec3(1.04, 0.70, 0.62), clamp(red * 0.75, -0.25, 1.0));
		colour = mix(colour, skin_light * vec3(1.10, 0.92, 0.88) + 0.03, mask.r);
		rough = mix(0.70 - 0.14 * grain(UV2 * 170.0), 0.36, mask.r);
		shiny = 0.38;
		skin_like = 1.0;
		cloth_like = 0.0;
	} else if (part == BOOT) {
		colour = mix(boots_light, laces_light, mask.r);
		colour = mix(colour, mix(boots_light * 0.4 + 0.015, vec3(0.05), 0.4), mask.g);
		colour = mix(colour, mix(laces_light, vec3(0.72), 0.6), mask.b);
		rough = mix(0.40, 0.75, max(mask.g, mask.b));
		cloth_like = 0.0;
	} else {
		vec4 knit = texture(detail_map, UV2 * 62.0);
		vec2 thread = (knit.rg * 2.0 - 1.0) * 0.55;
		float dark = 0.0;
		if (part == JERSEY) {
			colour = mix(shirt_light, trim_light, mask.r);
			if (side_of_shirt > 0.75) {
				float d = number_at(UV2 - vec2(0.0, 1.235), 0.225);
				float blur = clamp(fwidth(d), 0.004, 0.4);
				colour = mix(colour, as_light(number_colour), smoothstep(-blur, blur, d));
			} else if (side_of_shirt > 0.25) {
				float d = number_at(UV2 - vec2(0.070, 1.285), 0.062);
				float blur = clamp(fwidth(d), 0.004, 0.4);
				colour = mix(colour, as_light(number_colour), smoothstep(-blur, blur, d));
			}
		} else if (part == COLLAR) {
			colour = trim_light;
			thread = vec2(0.0);
		} else if (part == SHORTS) {
			colour = mix(as_light(shorts), as_light(shorts_trim), mask.r);
			thread *= 0.6;
		} else if (part == SOCK) {
			colour = mix(as_light(socks), as_light(socks_trim), mask.r);
			// Ribs that run up the leg, until they are too fine to see.
			float along = UV2.x * 1500.0;
			float seen = clamp(1.4 - fwidth(along) * 0.6, 0.0, 1.0);
			thread = vec2(cos(along) * 0.42, 0.0) * seen;
			dark = (0.5 - 0.5 * sin(along)) * 0.22 * seen;
		} else {
			colour = mix(as_light(gloves), trim_light, mask.r);
			colour = mix(colour, as_light(gloves) * 0.82, mask.g);
			thread *= 1.0 - mask.g;
			rough = 0.7;
		}
		bend += turned(thread);
		colour *= uneven * (1.0 - 0.45 * mask.g * float(part != GLOVE)) * (1.0 - dark);
		shiny = 0.35;
	}
	drench(colour, rough, cloth_like);
	// The inside of a sleeve or a leg of the shorts is in the dark.
	if (!FRONT_FACING) {
		colour *= 0.55;
		closed *= 0.5;
	}
	ALBEDO = as_colour(min(colour, vec3(0.8)) * mix(0.72, 1.0, closed));
	NORMAL_MAP = vec3(bend * 0.5 + 0.5, 1.0);
	ROUGHNESS = rough;
	SPECULAR = shiny;
	AO = closed;
	AO_LIGHT_AFFECT = 0.25;
}
