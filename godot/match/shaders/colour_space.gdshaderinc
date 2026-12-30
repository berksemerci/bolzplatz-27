// SPDX-License-Identifier: GPL-2.0-or-later
// The Compatibility renderer hands colours to a shader as they are written,
// lights them like that and takes them back the same way; the others count
// in light. A shader that mixes or multiplies colours turns them into light
// first (`as_light`) and back at the end (`as_colour`).

vec3 written_to_light(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

vec3 light_to_written(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308)));
}

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// What MatchLighting has taken off the lights for this renderer.
const float FULL_POWER = 1.0 / 0.36;

// A colour of the renderer (a texture or uniform with source_color) as light.
vec3 as_light(vec3 c) {
	return written_to_light(c);
}

// Light as the renderer wants it: ALBEDO, EMISSION, and what falls on both.
vec3 as_colour(vec3 c) {
	return light_to_written(c);
}

// Light that comes on top of what a surface sends back already, `below`:
// EMISSION and SPECULAR_LIGHT. Both are added up as written, where the same
// step is worth less the brighter it starts.
vec3 on_top(vec3 c, vec3 below) {
	return light_to_written(below + c) - light_to_written(below);
}
#else
const float FULL_POWER = 1.0;

vec3 as_light(vec3 c) {
	return c;
}

vec3 as_colour(vec3 c) {
	return c;
}

vec3 on_top(vec3 c, vec3 below) {
	return c;
}
#endif
