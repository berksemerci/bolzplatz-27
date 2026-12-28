// SPDX-License-Identifier: GPL-2.0-or-later
// The inside of a bowl far below the water: the sky upside down. The water
// shows it wherever nothing that is reflected stands in front of it.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_enable;
uniform float sky_energy = 1.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(place - CAMERA_POSITION_WORLD);
	way.y = max(abs(way.y), 0.004);
	vec2 at = vec2(atan(way.x, -way.z) / TAU, acos(clamp(way.y, -1.0, 1.0)) / PI);
	ALBEDO = textureLod(sky, at, 1.0).rgb * sky_energy;
}
