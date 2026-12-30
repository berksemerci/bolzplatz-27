// SPDX-License-Identifier: GPL-2.0-or-later
// Haze between a thing and the camera, for things that are far away.
//
// The Compatibility renderer draws what a light with shadows adds in a second
// go, and puts the haze of the scene on each: far things came out pale. So
// the shaders of whole places turn the haze of the scene off there (their
// render_mode) and mix it in here, once. BakedPlace passes on what air the
// scene has.

#include "colour_space.gdshaderinc"

uniform vec3 air_colour : source_color = vec3(0.72, 0.8, 0.88);
uniform float air_density = 0.0;

// How much of a point in view space is lost in haze.
float haze(vec3 vertex) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return 1.0 - exp(-length(vertex) * air_density);
#else
	return 0.0;
#endif
}

// What a point shines with itself, `glow`, on top of what it sends back of
// other light, `below`, both seen through the haze.
vec3 through_air(vec3 glow, vec3 below, float lost) {
	return on_top(glow * (1.0 - lost) + as_light(air_colour) * lost, below * (1.0 - lost));
}
