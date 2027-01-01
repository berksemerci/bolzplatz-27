// SPDX-License-Identifier: GPL-2.0-or-later
// The picture of the live scene with the shade that words need to be read on
// it: from the left, from below and from above, or all over and out of focus.
shader_type canvas_item;

uniform vec3 ink : source_color = vec3(0.09, 0.125, 0.18);
// How dark each side gets, and how far into the picture that reaches.
uniform vec2 left = vec2(0.0);
uniform vec2 below = vec2(0.0);
uniform vec2 above = vec2(0.0);
// How dark it is everywhere.
uniform float all_over = 0.0;
// How far everything is out of focus, as a share of the height.
uniform float blur = 0.0;
// How much of the picture can be seen while it changes.
uniform float light = 1.0;

const int TAPS = 28;

float from_edge(float way, vec2 shade) {
	float gone = clamp(way / max(shade.y, 0.001), 0.0, 1.0);
	return shade.x * (1.0 - gone * gone * (3.0 - 2.0 * gone));
}

void fragment() {
	vec3 seen;
	if (blur > 0.0005) {
		// Points in a spiral, turned differently at every pixel: a few of them
		// look like many.
		vec2 reach = vec2(blur * TEXTURE_PIXEL_SIZE.x / TEXTURE_PIXEL_SIZE.y, blur);
		float turned = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec3 sum = vec3(0.0);
		for (int i = 0; i < TAPS; i++) {
			float angle = (float(i) + turned) * 2.3999632;
			float off = sqrt((float(i) + 0.5) / float(TAPS));
			sum += texture(TEXTURE, UV + vec2(cos(angle), sin(angle)) * off * reach).rgb;
		}
		seen = sum / float(TAPS);
	} else {
		seen = texture(TEXTURE, UV).rgb;
	}
	float shade = 1.0 - (1.0 - from_edge(UV.x, left)) * (1.0 - from_edge(1.0 - UV.y, below))
			* (1.0 - from_edge(UV.y, above)) * (1.0 - all_over) * light;
	COLOR = vec4(mix(seen, ink, shade), 1.0);
}
