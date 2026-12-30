// SPDX-License-Identifier: GPL-2.0-or-later
// How light falls on a player, for the shaders of his body, head and hair.
// Skin lets some light through: the edge of a shadow on it is soft and warm.
// Cloth is a little brighter where it is seen at a flat angle.

// Set by fragment(): how much of the surface behaves like skin and how much
// like cloth, from 0 to 1.
varying float skin_like;
varying float cloth_like;

#include "colour_space.gdshaderinc"

// Shadows are looked up a little outside the surface. The figures are small
// and round; else they would shade themselves in dots where light grazes them.
const float LIFT = 0.02;
// About what the sky gives, which the light of the sun comes on top of.
const vec3 AMBIENT = vec3(0.5);

float speck(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

// Soft random values between 0 and 1, one for each unit of `at`.
float grain(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = at - cell;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(speck(cell), speck(cell + vec2(1.0, 0.0)), f.x),
			mix(speck(cell + vec2(0.0, 1.0)), speck(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// How far the hair reaches down at a place on the head, in metres: it ends in
// strands, not in a line. `place` goes across and up.
float strands(vec2 place) {
	return 0.0035 * grain(place * vec2(260.0, 40.0)) + 0.0045 * grain(place * vec2(900.0, 90.0));
}

// 1 at the corners of the forehead, where hair goes first, for a point of the
// figure as it stands.
float at_temple(vec3 at) {
	vec2 corner = vec2((abs(at.x) - 0.040) / 0.022, (at.y - 1.708) / 0.050);
	return exp(-dot(corner, corner)) * smoothstep(0.0, -0.03, at.z);
}

// Hair that turns grey: single strands first, then more and more of them, and
// sooner at the temples than on top. `at` is a place in strands, `height` that
// above the ears in metres. Takes and gives light.
vec3 greyed(vec3 colour, float grey, vec2 at, float height) {
	float share = clamp(grey * 1.35 - max(height, 0.0) * 3.0 * (1.0 - grey), 0.0, 1.0);
	float strand = 0.6 * grain(at * vec2(700.0, 36.0)) + 0.4 * grain(at * vec2(1700.0, 70.0));
	// From further away the strands are one colour.
	float blur = clamp(fwidth(at.x) * 700.0, 0.0, 1.0);
	float white = mix(smoothstep(strand - 0.12, strand + 0.12, share * 1.15 - 0.07), share, blur);
	return mix(colour, vec3(0.50, 0.49, 0.475), white * 0.92);
}

float shine(vec3 n, vec3 v, vec3 l, float roughness) {
	vec3 h = normalize(v + l);
	float a = roughness * roughness;
	float a2 = a * a;
	float nh = clamp(dot(n, h), 0.0, 1.0);
	float nl = clamp(dot(n, l), 0.0, 1.0);
	float nv = clamp(dot(n, v), 0.02, 1.0);
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float spread = a2 / (PI * d * d + 1e-5);
	float k = (roughness + 1.0) * (roughness + 1.0) * 0.125;
	float shade = 1.0 / (4.0 * (nl * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	return spread * shade * nl;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 wrap = vec3(0.03) + skin_like * vec3(0.135, 0.070, 0.045) + cloth_like * 0.03;
	vec3 lit = clamp((nl + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
	vec3 arriving = LIGHT_COLOR * FULL_POWER * ATTENUATION;
	// The sheen of fine fibres along the outline.
	float edge = pow(1.0 - nv, 3.0) * clamp(nl + 0.3, 0.0, 1.0);
	DIFFUSE_LIGHT += on_top((lit + cloth_like * edge * 0.35) * arriving / PI, AMBIENT);
	float fresnel = 0.04 + 0.96 * pow(1.0 - clamp(dot(VIEW, normalize(VIEW + LIGHT)), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += on_top(shine(NORMAL, VIEW, LIGHT, ROUGHNESS) * fresnel * arriving
			* SPECULAR_AMOUNT, AMBIENT);
}
