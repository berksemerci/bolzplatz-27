// SPDX-License-Identifier: GPL-2.0-or-later
// What one sees through at a stand: the shade on the ground under it, which
// is dark, and panes of glass, which are light. Alpha says how much.
shader_type spatial;
render_mode blend_mix;

#include "colour_space.gdshaderinc"

void fragment() {
	bool glass = COLOR.r > 0.4;
	ALBEDO = as_colour(written_to_light(COLOR.rgb) * (glass ? 0.6 : 1.0));
	ALPHA = COLOR.a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (glass) {
		// A pane has two faces and looks the way it is seen from.
		vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		face *= dot(face, VIEW) < 0.0 ? -1.0 : 1.0;
		NORMAL = face;
		ROUGHNESS = 0.12;
		SPECULAR = 0.6;
		ALPHA = mix(COLOR.a, 0.62, pow(1.0 - clamp(dot(face, VIEW), 0.0, 1.0), 4.0));
	}
}
