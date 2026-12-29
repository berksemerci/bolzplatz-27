// SPDX-License-Identifier: GPL-2.0-or-later
// What a scoreboard shows: chalk on a slate, plates that flip over, or a field
// of lamps. The board around it is drawn like a stand.
//
// UV   the place on a plate, on the slate or on the field, from its upper left
// UV2  on a plate x: which figure it is, from 0 (tens of the home team) to 3,
//      or 4 + the cell of a letter; y: which part, as below
shader_type spatial;
// A flap has two sides.
render_mode cull_disabled;

#include "colour_space.gdshaderinc"

const int CHALK = 1;
const int PLATES = 2;
const int LAMPS = 3;
// The parts of a figure on plates: its upper half, its lower half, and the
// flap that falls from the one onto the other.
const int UPPER = 0;
const int LOWER = 1;
const int FLAP = 2;
// The cells of the pictures, as in blender/scoreboard/pictures.py.
const vec2 PLATE_CELLS = vec2(8.0, 5.0);
const float FIRST_FIGURE = 26.0;
const vec2 CHALK_PICTURE = vec2(1024.0, 1024.0);
const vec2 CHALK_SLATE = vec2(1024.0, 616.0);
const vec2 CHALK_CELL = vec2(128.0, 192.0);
const float CHALK_FIGURES = 640.0;
// On the slate, as parts of it: how large a figure is, how far apart two of
// them are, and where the middle of the first team is.
const vec2 CHALKED = vec2(0.262, 0.66);
const float CHALKED_STEP = 0.222;
const vec2 CHALKED_AT = vec2(0.25, 0.655);
const vec3 SLATE_CHALK = vec3(0.95, 0.94, 0.9);

uniform int kind = 1;
// Tens and ones of both teams, now and before the last change; -1 for none.
uniform ivec4 shown = ivec4(-1);
uniform ivec4 before = ivec4(-1);
// How far each of them has changed, from 0 to 1.
uniform vec4 turned = vec4(1.0);
// How high the axles are and how far in front.
uniform vec2 axle = vec2(0.0);
uniform sampler2D figures : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D chalk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// A lamp in every texel: its light, and in alpha whether it blinks.
uniform sampler2D field : filter_nearest, repeat_disable;
uniform sampler2D field_far : filter_linear, repeat_disable;
uniform float blink = 1.0;
// From 0 by day to 1 at night.
uniform float lamps = 0.0;

varying flat int cell;
varying flat int place;
varying vec2 at;

void vertex() {
	cell = -1;
	place = int(UV2.x + 0.5);
	at = UV;
	if (kind == PLATES) {
		if (place >= 4) {
			cell = place - 4;
		} else {
			int part = int(UV2.y + 0.5);
			float way = turned[place];
			bool is_new = part == UPPER || (part == LOWER ? way >= 1.0 : way > 0.5);
			int figure = is_new ? shown[place] : before[place];
			cell = figure < 0 ? -1 : int(FIRST_FIGURE) + figure;
			if (part == FLAP) {
				float angle = way * PI;
				float far = VERTEX.y - axle.x;
				VERTEX.y = axle.x + far * cos(angle);
				VERTEX.z = axle.y + far * sin(angle) + 0.002;
				NORMAL = vec3(0.0, -sin(angle), cos(angle));
				// On its other side is the lower half of the next figure.
				at.y = way > 0.5 ? 1.0 - UV.y : UV.y;
			}
		}
	}
}

// How much chalk a team's figures leave at a place on the slate.
float written(vec2 uv, vec2 dx, vec2 dy, int tens, int ones, float middle, float blur) {
	float found = 0.0;
	for (int i = 0; i < 2; i++) {
		int figure = i == 0 ? tens : ones;
		if (figure < 0) {
			continue;
		}
		float x = middle + (tens < 0 ? 0.0 : (float(i) - 0.5) * CHALKED_STEP);
		// Two of them have to be narrower.
		vec2 size = CHALKED * vec2(tens < 0 ? 1.0 : 0.84, 1.0);
		vec2 on = (uv - vec2(x, CHALKED_AT.y)) / size + 0.5;
		if (any(lessThan(on, vec2(0.02))) || any(greaterThan(on, vec2(0.98)))) {
			continue;
		}
		vec2 corner = vec2(float(figure % 8), float(figure / 8)) * CHALK_CELL
				+ vec2(0.0, CHALK_FIGURES);
		vec2 scale = CHALK_CELL / CHALK_PICTURE / size;
		found += textureGrad(chalk, (corner + on * CHALK_CELL) / CHALK_PICTURE,
				dx * scale * blur + vec2(blur - 1.0, 0.0) * 0.0012,
				dy * scale * blur + vec2(0.0, blur - 1.0) * 0.0012).r;
	}
	return found;
}

void fragment() {
	vec2 uv = at;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	if (kind == CHALK) {
		vec2 slate = CHALK_SLATE / CHALK_PICTURE;
		vec3 seen = as_light(textureGrad(chalk, uv * (slate - 0.002) + 0.001, dx * slate,
				dy * slate).rgb);
		float now = 0.0;
		float gone = 0.0;
		for (int team = 0; team < 2; team++) {
			float middle = CHALKED_AT.x + 0.5 * float(team);
			int k = team * 2;
			bool changed = shown[k] != before[k] || shown[k + 1] != before[k + 1];
			float way = changed ? turned[k + 1] : 1.0;
			// Written from the left to the right, once the old one is wiped away.
			float hand = smoothstep(0.0, 0.06, way * 2.2 - 1.15 - (uv.x - middle + 0.2) * 2.4);
			now += written(uv, dx, dy, shown[k], shown[k + 1], middle, 1.0)
					* (way < 1.0 ? hand : 1.0);
			if (changed && before[k + 1] >= 0) {
				gone += written(uv + vec2(0.012, -0.01), dx, dy, before[k], before[k + 1],
						middle, 1.0 + 6.0 * min(way * 2.0, 1.0))
						* mix(1.0, 0.13, min(way * 2.0, 1.0));
			}
		}
		seen = mix(seen, written_to_light(SLATE_CHALK) * 0.75, clamp(gone, 0.0, 1.0));
		seen = mix(seen, written_to_light(SLATE_CHALK), clamp(now * 1.15, 0.0, 1.0));
		ALBEDO = as_colour(seen);
	} else if (kind == PLATES) {
		float paint = 0.0;
		if (cell >= 0) {
			vec2 corner = vec2(float(cell % 8), float(cell / 8));
			paint = textureGrad(figures, (corner + clamp(uv, vec2(0.01), vec2(0.99))) / PLATE_CELLS,
					dx / PLATE_CELLS, dy / PLATE_CELLS).r;
		}
		if (place >= 4) {
			// Thin lines would fade from far away.
			paint = smoothstep(0.12, 0.68, paint);
			ALBEDO = as_colour(mix(written_to_light(vec3(0.91, 0.87, 0.76)),
					written_to_light(vec3(0.1, 0.11, 0.13)), paint));
			ROUGHNESS = 0.6;
		} else {
			// The gap at the axle, and a little shine on the black paint.
			float gap = 1.0 - smoothstep(0.004, 0.004 + max(fwidth(uv.y), 0.002),
					abs(uv.y - 0.5));
			vec3 plate = written_to_light(vec3(0.115, 0.12, 0.13)) 
					* mix(1.25, 0.9, fract(uv.y * 2.0));
			vec3 seen = mix(plate, written_to_light(vec3(0.97, 0.95, 0.88)), paint);
			ALBEDO = as_colour(seen * (1.0 - 0.8 * gap));
			ROUGHNESS = 0.55;
			SPECULAR = 0.35;
		}
	} else {
		vec2 count = vec2(textureSize(field, 0));
		vec2 on = uv * count;
		vec2 step_ = max(abs(dFdx(on)) + abs(dFdy(on)), vec2(0.001));
		float size = max(step_.x, step_.y);
		vec4 near = texture(field, uv);
		vec4 soft = texture(field_far, uv);
		near.rgb *= mix(1.0, blink, step(0.5, near.a));
		soft.rgb *= mix(1.0, blink, step(0.5, near.a));
		float off = length(fract(on) - 0.5);
		float lamp = 1.0 - smoothstep(0.40 - size * 0.5, 0.40 + size * 0.5, off);
		// From far away the lamps run into each other, before they would flicker.
		float far = smoothstep(0.28, 0.60, size);
		float lit_near = max(max(near.r, near.g), near.b);
		vec3 light_ = mix(near.rgb * lamp * (1.25 - 1.1 * off), soft.rgb * 0.62, far);
		// A lamp that is off is a bead of dark glass.
		vec3 dark = written_to_light(mix(vec3(0.075), vec3(0.17, 0.165, 0.16),
				lamp * (1.0 - far * 0.45)));
		ALBEDO = as_colour(dark * (1.0 - 0.6 * lit_near));
		ROUGHNESS = mix(0.7, 0.3, lamp * (1.0 - far));
		SPECULAR = 0.3;
		EMISSION = on_top(light_ * mix(2.1, 1.7, lamps), dark * 0.3);
	}
}
