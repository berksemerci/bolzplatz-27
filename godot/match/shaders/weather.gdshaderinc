// SPDX-License-Identifier: GPL-2.0-or-later
// What rain and snow make of a surface. How wet everything is and how much
// snow lies are said once for all shaders, by WeatherView; in fine weather
// and in the menus both are 0, and nothing here changes anything.
//
// Colours are light here, not as they are written (see
// colour_space.gdshaderinc).

// From 0, dry, to 1: it has rained for hours, and still does.
global uniform float wetness;
// From 0 to 1: as much as lies in a town where people are about.
global uniform float snow;
// How much brighter the light of the sky is, measured by the sun, than on the
// day the light of the places was baked for: the sun is behind clouds.
global uniform float cloud_light;

const vec3 SNOW_COLOUR = vec3(0.84, 0.86, 0.88);

float weather_chance(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Noise without a picture, from 0 to 1, with a knot at every whole number.
float weather_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(weather_chance(cell), weather_chance(cell + vec2(1.0, 0.0)), f.x),
			mix(weather_chance(cell + vec2(0.0, 1.0)), weather_chance(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// How much snow lies at `at` on something that looks `way`, both as the world
// has them, from 0 to 1. `open` is how much of the sky the point sees.
float snow_on(vec3 at, vec3 way, float open) {
	vec2 p = at.xz + at.y * vec2(0.71, 0.37);
	float broken = weather_noise(p * 1.3) * 0.5 + weather_noise(p * 5.1) * 0.3
			+ weather_noise(p * 19.0) * 0.2 - 0.5;
	return snow * smoothstep(0.32, 0.6, way.y + broken * 0.36)
			* smoothstep(0.22, 0.5, open + broken * 0.3);
}

// Snow at a place: a little uneven, and bluer where it is less trodden.
vec3 snow_colour(vec3 at) {
	float tone = weather_noise(at.xz * 0.41) * 0.6 + weather_noise(at.xz * 3.7) * 0.4;
	return SNOW_COLOUR * (0.86 + 0.18 * tone);
}

// Water on a surface: what drinks it gets darker (`drinks` from 0, steel or
// glass, to 1, earth or bare wood), and everything gets smoother, most of all
// what looks up.
void soak(inout vec3 colour, inout float roughness, float drinks, float up, float open) {
	float wet = wetness * smoothstep(0.1, 0.5, open) * (0.55 + 0.45 * clamp(up, 0.0, 1.0));
	colour *= 1.0 - 0.55 * drinks * wet;
	roughness = mix(roughness, min(roughness, mix(0.2, 0.42, drinks)), wet * 0.9);
}

// Somebody who has been out in the rain for a while: what he wears soaks it up
// and gets darker (`drinks` 1), skin shines and hardly changes its colour (0).
void drench(inout vec3 colour, inout float roughness, float drinks) {
	colour *= 1.0 - mix(0.05, 0.34, drinks) * wetness;
	roughness = mix(roughness, min(roughness, mix(0.36, 0.56, drinks)), wetness);
}

// All of it for a thing that stands in the open. Returns how much snow covers
// it, for the caller to smooth its normal with.
float weather(inout vec3 colour, inout float roughness, vec3 at, vec3 way, float drinks,
		float open) {
	if (wetness > 0.0) {
		soak(colour, roughness, drinks, way.y, open);
	}
	if (snow > 0.0) {
		float cover = snow_on(at, way, open);
		colour = mix(colour, snow_colour(at), cover);
		roughness = mix(roughness, 0.92, cover);
		return cover;
	}
	return 0.0;
}

// The rings that drops make on standing water, as a slope. `pixel` is how wide
// a pixel is there: what is too small to be seen is left out.
vec2 rings(vec2 p, float pixel, float time) {
	vec2 slope = vec2(0.0);
	float shown = clamp(1.4 - pixel / 0.035, 0.0, 1.0);
	if (shown <= 0.0) {
		return slope;
	}
	for (int i = 0; i < 3; i++) {
		vec2 q = p / (0.21 + 0.06 * float(i)) + float(i) * 7.31;
		vec2 cell = floor(q);
		float since = time * 1.7 + weather_chance(cell + float(i) * 19.0) * 8.0;
		float turn = floor(since);
		float age = since - turn;
		vec2 middle = 0.3 + 0.4 * vec2(weather_chance(cell + turn * 1.7),
				weather_chance(cell.yx - turn * 2.3));
		vec2 off = q - cell - middle;
		float far = length(off);
		float wave = clamp((far - age * 0.42) * 26.0, -PI, PI);
		float fades = (1.0 - age) * (1.0 - age) * smoothstep(0.42, 0.24, far);
		slope += off / max(far, 0.02) * sin(wave) * fades;
	}
	return slope * 0.34 * shown;
}
