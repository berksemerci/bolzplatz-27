// SPDX-License-Identifier: GPL-2.0-or-later
// How light falls on earth and asphalt. A sun that stands low rakes over
// every clod and stone: half the floor would be black and the rest burn, and
// grey would turn brown. It is held back there, as the surroundings are,
// whose evening light was baked. A rope on the ground throws its shadow.
// Include pitch_lines.gdshaderinc first, define COLOUR_KEPT, which is how
// much of its colour a low sun keeps, and LOW_SUN, a tint for it, and set the
// varyings.

// Straight up, as the camera sees it: set in vertex().
varying vec3 upright;
// Where the nearest rope is: how far away, how far past its end, and which
// way, and how much of the ground is rope itself: set in fragment().
varying vec4 rope_at;
varying float roped;

void light() {
	float level = max(dot(normalize(upright), LIGHT), 0.0);
	float low = 1.0 - smoothstep(0.3, 0.6, level);
	float meets = mix(max(dot(NORMAL, LIGHT), 0.0), level, low * 0.6 * (1.0 - roped));
	vec3 power = LIGHT_COLOR / PI;
	float grey = dot(power, vec3(0.2126, 0.7152, 0.0722));
	power = mix(power, vec3(grey) * LOW_SUN, low * (1.0 - COLOUR_KEPT));
	if (line_kind == ROPED) {
		vec3 to_light = (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz;
		power *= mix(past_rope(rope_at.x, rope_at.y, rope_at.zw, to_light), 1.0, roped);
	}
	DIFFUSE_LIGHT += power * meets * ATTENUATION;
}
