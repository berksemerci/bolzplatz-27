// SPDX-License-Identifier: GPL-2.0-or-later
// What is built for those who watch (blender/stands/): one shader for all the
// stuffs it is made of, so that a whole stand is drawn in one go. Another
// draws the seats, in many copies with a paint each (COPIES), and a third the
// masts of the floodlights (MASTS).
//
// COLOR  the paint as it is written, or a code: green for that of the boards,
//        blue for the second paint of the place, white, and black for none.
//        Alpha: how much of the sky a point sees
// UV     its place on the tiles, or on the picture of the signs
// UV2    x: (the stuff + how much paint is left) / 16. y: how weathered timber
//        is, or how freely cloth moves

#include "colour_space.gdshaderinc"
#include "weather.gdshaderinc"

// See blender/stands/tiles.py.
uniform sampler2DArray look_tiles : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_tiles : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 board_paint : source_color = vec3(0.83, 0.8, 0.74);
uniform vec3 accent_paint : source_color = vec3(0.3, 0.5, 0.5);
uniform vec3 fresh_wood : source_color = vec3(0.86, 0.64, 0.38);
uniform vec3 grey_wood : source_color = vec3(0.55, 0.51, 0.45);
// Half the size of the cage: everything stands outside it.
uniform vec2 cage = vec2(23.2, 13.2);
// 1 for a stand with an upper tier, which keeps light from the rows below.
uniform float decked = 0.0;
// 1 where the rows run around the corner of the cage and not to a right angle.
uniform float round_corners = 0.0;
// From 0 by day to 1 at night, and how much light spills from the pitch.
uniform float lamps = 0.0;
uniform float flood = 0.0;
// How bright its own lamps are by day.
uniform float own_lamps = 0.0;
// Lamps of its own: each from one point to another, with its strength in w.
uniform vec4 lamp_from[8];
uniform vec4 lamp_to[8];
uniform vec3 lamp_light : source_color = vec3(1.0, 0.84, 0.6);
#ifdef MASTS
// How brightly the floodlights shine, and in which colour.
uniform float shining = 0.0;
uniform vec3 shine : source_color = vec3(1.0);
#endif

const int TIMBER = 0;
const int STEEL = 1;
const int ZINC = 2;
const int RUST = 3;
const int PLASTIC = 4;
const int SHEET = 5;
const int CONCRETE = 6;
const int CLOTH = 7;
const int PLATE = 8;
const int SIGN = 9;
const int LAMP = 10;
const int GLASS = 11;
// The colours of what is not painted, and of what shows where paint is gone.
const vec3 BARE[9] = {vec3(0.0), vec3(0.62, 0.63, 0.63), vec3(0.6, 0.63, 0.66),
		vec3(0.3, 0.16, 0.1), vec3(0.2), vec3(0.6, 0.63, 0.66), vec3(0.66, 0.64, 0.6),
		vec3(0.8, 0.77, 0.7), vec3(0.6, 0.62, 0.64)};
const vec3 MOON = vec3(0.09, 0.115, 0.19);
const vec3 RUSTY = vec3(0.42, 0.25, 0.16);
const vec3 OLD_RUST = vec3(0.3, 0.16, 0.1);
const vec3 YOUNG_RUST = vec3(0.74, 0.42, 0.2);
// The front of the upper deck and of the roof: how far back, how high.
const vec2 DECK = vec2(3.7, 3.68);
const vec2 ROOF = vec2(3.3, 7.86);

varying vec3 paint;
varying vec3 world;
varying flat int stuff;
varying float sky;

void vertex() {
	stuff = int(UV2.x * 16.0);
	bool plain = max(max(abs(COLOR.r - 0.5), abs(COLOR.g - 0.5)), abs(COLOR.b - 0.5)) > 0.498
			&& min(min(abs(COLOR.r - 0.5), abs(COLOR.g - 0.5)), abs(COLOR.b - 0.5)) > 0.498;
	vec3 written = COLOR.rgb;
	paint = written_to_light(written);
	if (plain) {
		if (COLOR.r > 0.5) {
			paint = written_to_light(vec3(0.93, 0.92, 0.89));
		} else if (COLOR.g > 0.5) {
			paint = as_light(board_paint);
		} else if (COLOR.b > 0.5) {
			paint = as_light(accent_paint);
		} else {
			paint = written_to_light(BARE[min(stuff, 8)]);
		}
	}
#ifdef COPIES
	if (plain && COLOR.r > 0.5) {
		paint = written_to_light(INSTANCE_CUSTOM.rgb);
	}
#endif
	sky = COLOR.a;
#ifdef COPIES
	sky *= INSTANCE_CUSTOM.a;
#endif
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (stuff == CLOTH && UV2.y > 0.0) {
		// Cloth moves in the wind, the more the further it is from where it hangs.
		float t = TIME * 3.4 + world.x * 0.9 + world.z * 0.7;
		float free = UV2.y;
		// Both sides of a cloth have to go the same way.
		vec3 way = NORMAL * (dot(NORMAL, vec3(0.31, 0.05, 0.95)) < 0.0 ? -1.0 : 1.0);
		vec3 blow = way * (sin(t - free * 7.0) * 0.11 + sin(t * 1.7 - free * 11.0) * 0.045);
		blow.y -= 0.05 * free * (1.0 + 0.6 * sin(t * 0.7));
		VERTEX += blow * free;
	}
}

// Turns the slopes of a tile into a normal, without tangents in the mesh.
vec3 bend(vec3 normal, vec3 vertex, vec2 uv, vec2 slopes) {
	vec3 across = cross(dFdy(vertex), normal);
	vec3 along = cross(normal, dFdx(vertex));
	vec2 du = dFdx(uv);
	vec2 dv = dFdy(uv);
	vec3 t = across * du.x + along * dv.x;
	vec3 b = across * du.y + along * dv.y;
	float turned = dot(dFdx(vertex), across) < 0.0 ? -1.0 : 1.0;
	float long = turned * inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-20));
	float up = sqrt(max(0.05, 1.0 - dot(slopes, slopes)));
	return normalize(t * long * slopes.x - b * long * slopes.y + normal * up);
}

// What is left of the light from all around under a deck and a roof, for a
// point so far back and so high: the part of the sky between the pitch and
// the edge of what is above it.
float under_cover(float back, float height) {
	if (back > 6.52) {
		return 1.0;
	}
	// The deck climbs with its rows.
	bool below = back > DECK.x && height < DECK.y + 0.18 + (back - DECK.x) * 0.35;
	vec2 over = below ? DECK : ROOF;
	vec2 to_edge = vec2(back - over.x, max(over.y - height, 0.0));
	float open = 0.5 - 0.5 * to_edge.x / max(length(to_edge), 0.01);
	return over.y < height ? 1.0 : mix(below ? 0.45 : 0.62, 1.0, open);
}

void fragment() {
	bool is_sign = stuff == SIGN;
	vec3 tile = vec3(UV, float(min(stuff, 8)));
	vec3 look = texture(look_tiles, tile).rgb;
	vec4 surface = texture(surface_tiles, tile);
	vec3 smooth_normal = normalize(NORMAL);
	vec2 slopes = vec2(surface.g, surface.a) * 2.0 - 1.0;
	float tone = look.r * 2.0;
	float rough = surface.r;
	float gloss = 0.35;
	float metal = 0.0;
	vec3 seen;
	float left = clamp((fract(UV2.x * 16.0) - 0.02) / 0.96, 0.0, 1.0);
	if (stuff == TIMBER) {
		// As in timber.gdshader.
		float age = clamp(UV2.y, 0.0, 1.0);
		vec2 texels = vec2(textureSize(look_tiles, 0).xy)
				* max(length(dFdx(UV)), length(dFdy(UV)));
		float soft = mix(0.03, 0.4, clamp(log2(max(texels.x, 1.0)) * 0.2, 0.0, 1.0));
		float edge = mix(1.0 + soft, -soft, left);
		float cover = smoothstep(edge - soft, edge + soft, look.g);
		float grain = 1.0 + (tone - 1.0) * mix(0.75, 1.15, age);
		vec3 wood = mix(as_light(fresh_wood), as_light(grey_wood), sqrt(age))
				* grain * grain * (1.0 - 0.45 * look.b);
		float coat = 1.0 + (tone - 1.0) * 0.38;
		seen = mix(wood, paint * coat * coat, cover);
		rough = mix(0.92, 0.62, cover);
	} else if (is_sign) {
		seen = as_light(texture(signs, UV).rgb);
		rough = 0.7;
		slopes = vec2(0.0);
		gloss = 0.25;
	} else if (stuff == LAMP) {
#ifdef MASTS
		// The mirror behind the glass is brighter where the bulb is.
		seen = paint * mix(0.45, 1.5, left * left);
		rough = 0.12;
		gloss = 0.6;
#else
		seen = vec3(0.75);
		rough = 0.3;
#endif
		slopes = vec2(0.0);
	} else if (stuff == GLASS) {
		// Panes with the dust of years: rough where it lies.
		seen = paint * mix(0.75, 1.2, look.r);
		rough = 0.18 + 0.3 * look.r;
		gloss = 0.6;
		slopes = vec2(0.0);
	} else if (stuff == RUST) {
		seen = mix(mix(written_to_light(OLD_RUST), written_to_light(YOUNG_RUST), look.r),
				paint * tone * tone, look.g);
	} else {
		// Where paint is kept well there are no chips, and no stains around them.
		float kept = smoothstep(0.0, 0.8, left);
		float cover = mix(look.g, 1.0, kept);
		tone = mix(tone, clamp(tone, 0.95, 1.04), kept);
		if (stuff == STEEL) {
			rough = mix(rough, 0.55, kept);
			slopes *= 1.0 - 0.75 * kept;
		}
		seen = mix(written_to_light(RUSTY), paint, cover) * tone * tone;
		metal = stuff == ZINC || stuff == PLATE ? 0.45 * cover : 0.0;
		gloss = stuff == CLOTH ? 0.1 : 0.4;
	}

	vec2 out_there = abs(world.xz) - cage;
	bool at_end = out_there.x > out_there.y;
	float back = max(out_there.x, out_there.y);
	vec3 outward = at_end ? vec3(sign(world.x), 0.0, 0.0) : vec3(0.0, 0.0, sign(world.z));
	if (round_corners > 0.5 && min(out_there.x, out_there.y) > 0.0) {
		back = length(out_there);
		outward = vec3(out_there.x * sign(world.x), 0.0, out_there.y * sign(world.z)) / back;
	}
	vec3 up_there = normalize((INV_VIEW_MATRIX * vec4(smooth_normal, 0.0)).xyz);
	// At the edge of a face a point may lie a little outside it.
	float seen_sky = clamp(sky, 0.0, 1.0);
	float open = seen_sky * mix(1.0, surface.b, float(stuff <= PLATE));
	if (decked > 0.5) {
		open *= under_cover(back, world.y);
	}
	float lies = 0.0;
	if (wetness + snow > 0.0) {
		// The roof keeps most of it off the rows below, and the deck all of it.
		float sheltered = decked > 0.5 && world.y < ROOF.y - 0.3 ? smoothstep(3.6, 2.6, back) : 1.0;
		lies = weather(seen, rough, world, up_there, stuff == TIMBER || stuff == CONCRETE
				|| stuff == CLOTH ? 1.0 : 0.3, seen_sky * sheltered);
		slopes *= 1.0 - 0.85 * lies;
		metal *= 1.0 - lies;
	}
	// At night light comes from the masts at the corners of the pitch, about as
	// high as the roof: what looks away from the pitch, lies on top or is far
	// behind gets little of it.
	float away = smoothstep(0.1, 0.7, dot(up_there, outward)) * smoothstep(0.6, 1.4, back);
	float on_top_of_it = smoothstep(6.9, 7.5, world.y) * max(up_there.y, 0.0);
	float reach = exp(-max(back - 2.0, 0.0) / 9.0) * (1.0 - 0.8 * max(away, on_top_of_it));
	float dark = smoothstep(0.6, 1.0, lamps);
	// There the moon is what is left, as on the houses behind.
	vec3 moonlit = seen * MOON * (1.0 - reach) * (0.5 + 0.5 * up_there.y) * dark;
	seen *= mix(1.0, reach, dark);

	NORMAL = bend(smooth_normal, VERTEX, UV, slopes);
	vec3 glow = vec3(0.0);
	float lit = smoothstep(0.3, 1.0, max(lamps, own_lamps));
	if (lit > 0.0) {
		vec3 bent = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		for (int i = 0; i < 8; i++) {
			if (lamp_from[i].w <= 0.0) {
				continue;
			}
			vec3 line = lamp_to[i].xyz - lamp_from[i].xyz;
			float at = clamp(dot(world - lamp_from[i].xyz, line) / max(dot(line, line), 0.001),
					0.0, 1.0);
			vec3 to_lamp = lamp_from[i].xyz + line * at - world;
			float far = length(to_lamp);
			glow += max(dot(bent, to_lamp / far) * 0.85 + 0.1, 0.0) * lamp_from[i].w
					/ (0.35 + far * far) * as_light(lamp_light);
		}
		glow *= max(seen, vec3(0.0)) * lit * sqrt(seen_sky);
		if (stuff == LAMP) {
			glow = as_light(lamp_light) * 5.0 * smoothstep(0.3, 0.5, max(lamps, own_lamps));
		} else if (stuff == GLASS) {
			// The light inside, brighter near the ceiling.
			glow += as_light(lamp_light) * (0.45 + 0.35 * look.r) * lit;
		}
		glow += moonlit;
	}
#ifdef MASTS
	if (stuff == LAMP) {
		// What is left of its paint says how brightly it shines at this point.
		glow = as_light(shine) * 9.0 * left * left * shining;
	}
#endif
	ALBEDO = as_colour(seen * mix(0.72, 1.0, open));
	EMISSION = on_top(glow, seen * 0.06);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = gloss;
	AO = open;
	AO_LIGHT_AFFECT = 0.25;
}
