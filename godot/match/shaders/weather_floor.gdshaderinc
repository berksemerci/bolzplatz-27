// SPDX-License-Identifier: GPL-2.0-or-later
// Rain and snow on the floor of a pitch, whatever it is laid with: puddles
// where it is lowest, and snow that many feet have trodden thin. The lines are
// swept, as somebody does before every match in winter. Include it after
// pitch_lines.gdshaderinc and after the uniform `noise`.

#include "weather.gdshaderinc"

// How much a place was run about on: in front of the goals and around the
// middle more than elsewhere.
float busy(vec2 p) {
	vec2 mouth = vec2(abs(p.x) - half_size.x + 1.4, p.y) / vec2(3.4, 3.2);
	return max(exp(-dot(mouth, mouth)), 0.7 * exp(-dot(p, p) / 9.0));
}

// How much rain has made of the floor at `p`: x is how damp it is, y how much
// water stands there. `low` is how deep a spot lies in the grain of the floor
// (0 to 1), and `full` how rarely water stands on it: at 0.5 on half of it, at
// 0.8 nearly nowhere. `shore` is how softly a puddle ends, among blades of
// grass very softly.
vec2 standing_water(vec2 p, float low, float full, float shore) {
	float hollow = 0.52 * texture(noise, p / 173.0 + vec2(0.21, 0.77)).r
			+ 0.3 * texture(noise, p / 79.0 + vec2(0.63, 0.09)).r
			+ 0.18 * texture(noise, p / 27.0 + vec2(0.17, 0.41)).r;
	hollow += (low - 0.5) * 0.07;
	float edge = full + (1.0 - wetness) * 0.3;
	return vec2(wetness * (0.78 + 0.22 * smoothstep(edge - 0.2, edge, hollow)),
			smoothstep(edge, edge + shore, hollow) * step(0.01, wetness));
}

// The floor in the rain. `near` is its normal map as a direction; `drinks` as
// in soak(); `mud` is what colours the water.
void rain_on_floor(vec2 p, float pixel, float low, float full, float drinks, vec4 mud,
		float shore, float time, inout vec3 colour, inout float roughness, inout float gloss,
		inout vec3 near) {
	vec2 water = standing_water(p, low, full, shore);
	colour *= 1.0 - (0.26 + 0.42 * drinks) * water.x;
	roughness = mix(roughness, mix(0.32, 0.44, drinks), water.x * 0.9);
	gloss = mix(gloss, 0.45, water.x);
	colour = mix(colour * (1.0 - 0.45 * water.y), mud.rgb, water.y * mud.a);
	roughness = mix(roughness, 0.035, water.y);
	gloss = mix(gloss, 0.62, water.y);
	near = mix(near, vec3(0.0, 0.0, 1.0), max(water.y * 0.985, water.x * 0.35));
	if (water.y > 0.0) {
		vec2 ring = rings(p, pixel, time) * water.y;
		near.xy += vec2(ring.x, -ring.y);
	}
}

// How much snow is left on the floor at `p`, from 0 to 1.
float snow_on_floor(vec2 p, float low) {
	float small = texture(noise, p / 4.3 + vec2(0.09, 0.87)).r;
	float tiny = texture(noise, p.yx / 1.37 + vec2(0.47, 0.29)).r;
	float patch = 0.4 * texture(noise, p / 151.0 + vec2(0.33, 0.58)).r
			+ 0.28 * texture(noise, p / 53.0 + vec2(0.71, 0.13)).r
			+ 0.18 * texture(noise, p / 15.0 + vec2(0.09, 0.87)).r + 0.14 * small;
	float beyond = box(p, half_size);
	// Past the touchlines nobody has trodden it down.
	float lies = patch + (low - 0.5) * 0.26 + (tiny - 0.5) * 0.12 - 0.12 * busy(p)
			+ 0.3 * smoothstep(0.15, 1.5, beyond);
	float cover = mix(0.22, 1.0, smoothstep(0.38, 0.54, lies));
	// The broom is as wide as a foot is long, and not led with a ruler.
	float broom = lines(p) + (small - 0.5) * 0.1 + (tiny - 0.5) * 0.07;
	cover *= smoothstep(0.045, 0.1, broom);
	// What it took lies beside the line.
	cover = min(cover + 0.4 * exp(-pow((broom - 0.16) / 0.05, 2.0)), 1.0);
	return snow * cover;
}

// The floor under trodden snow.
void snow_over_floor(vec2 p, float low, inout vec3 colour, inout float roughness,
		inout float gloss, inout vec3 near) {
	float cover = snow_on_floor(p, low);
	vec3 white = snow_colour(vec3(p.x, 0.0, p.y));
	// It has melted into the floor around the patches, and what feet left of it
	// has taken on the colour of the floor.
	colour *= 1.0 - 0.3 * snow;
	colour = mix(colour, mix(white, colour, 0.16), cover * 0.86);
	roughness = mix(mix(roughness, 0.55, 0.5 * snow), 0.9, cover);
	gloss = mix(gloss, 0.3, cover);
	near = mix(near, vec3(0.0, 0.0, 1.0), cover * 0.55);
}
