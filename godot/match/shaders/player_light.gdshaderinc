// SPDX-License-Identifier: GPL-2.0-or-later
// How light falls on a player, for the shaders of his body, head and hair.
// Skin lets some light through: the edge of a shadow on it is soft and warm.
// Cloth is a little brighter where it is seen at a flat angle.

// Set by fragment(): how much of the surface behaves like skin and how much
// like cloth, from 0 to 1.
varying float skin_like;
varying float cloth_like;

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
	vec3 wrap = vec3(0.03) + skin_like * vec3(0.20, 0.08, 0.04) + cloth_like * 0.03;
	vec3 lit = clamp((nl + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
	vec3 arriving = LIGHT_COLOR * ATTENUATION;
	DIFFUSE_LIGHT += lit * arriving / PI;
	// The sheen of fine fibres along the outline.
	float edge = pow(1.0 - nv, 3.0) * clamp(nl + 0.3, 0.0, 1.0);
	DIFFUSE_LIGHT += cloth_like * edge * 0.35 * arriving / PI;
	float fresnel = 0.04 + 0.96 * pow(1.0 - clamp(dot(VIEW, normalize(VIEW + LIGHT)), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += shine(NORMAL, VIEW, LIGHT, ROUGHNESS) * fresnel * arriving
			* SPECULAR_AMOUNT;
}
