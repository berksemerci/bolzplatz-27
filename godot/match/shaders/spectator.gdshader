// SPDX-License-Identifier: GPL-2.0-or-later
// The people who watch. There is nothing but this shader that moves them:
// from a few numbers for each person and what happened when, it works out
// what everybody does now, and reads from a picture where the bones are then.
// blender/spectators/poses.py makes that picture, shell.py says which bones a
// vertex follows. SpectatorsView sets everything else.
//
// INSTANCE_CUSTOM: a number from 0 to 1 that makes a person different from
// all others; who and where he is (`CHILD` and so on); the number he shares
// with the neighbour he talks to; how much of the sky he sees.
// COLOR: which colours of the palette he wears: jacket, hat or scarf; trousers
// or hair; shoes; skin. For a head or a scarf the third one says if he has what
// is sold here, which is a part of some of these meshes.
shader_type spatial;

#include "player_light.gdshaderinc"

const float RATE = 12.5;
// What `INSTANCE_CUSTOM.y` is made of.
const int CHILD = 1;
const int STANDS = 2;
const int AWAY = 4;
const int LEFT = 8;
const int RIGHT = 16;
const int STRIPES = 32;
const int ASIDE = 64;
const int SELLS = 128;
const int DRINKS = 256;

// What a vertex is a part of (blender/spectators/outfits.py).
const int TOP = 0;
const int BOTTOM = 1;
const int SHOE = 2;
const int SKIN = 3;
const int HEAD = 4;
const int HAT = 5;
const int SCARF = 6;
const int GOODS = 7;
const float HEAD_BONE = 2.0;
// How high the mouth is on a head as it was made.
const float MOUTH = 1.578;

// What people do, in the order of poses.json.
const int REST = 0;
const int TENSE = 1;
const int CROSSED = 2;
const int CHIN = 3;
const int BACK = 4;
const int TALK_LEFT = 5;
const int TALK_RIGHT = 6;
const int CLAP = 7;
const int SHOUT = 8;
const int POINT = 9;
const int CHEER = 10;
const int FISTS = 11;
const int OVATION = 12;
const int SEATED = 13;
const int HANDS_TO_HEAD = 14;
const int SLUMP = 15;
const int GASP = 16;
const int STAND = 17;
const int STAND_CROSSED = 18;
const int STAND_TALK_LEFT = 19;
const int STAND_TALK_RIGHT = 20;
const int STAND_CLAP = 21;
const int STAND_CHEER = 22;
const int STAND_FISTS = 23;
const int STAND_HEAD = 24;
const int STAND_GASP = 25;
const int APPLAUD = 26;
const int STAND_DRINK = 27;
const int VEND = 28;
const int VEND_OFFER = 29;
const int VEND_CALL = 30;
const int CLIPS = 31;

// What can move them.
const int JOY = 1;
const int DISMAY = 2;
const int SUSPENSE = 3;
const int APPLAUSE = 4;
const int WELCOME = 5;

// People do one thing for so many rows of the picture; it starts and ends
// where the loop of sitting still does.
const float SPELL = 192.0;
const float STILL = 48.0;

uniform sampler2D poses : filter_linear, repeat_disable;
uniform sampler2D shape_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D look_map : filter_linear_mipmap_anisotropic, repeat_disable;
// First row, and how many lead in, go round and lead out.
uniform vec4 clips[CLIPS];
uniform vec3 palette[64];
// The joint of the neck of an adult and of a child, which wears the same head
// a little smaller.
uniform vec3 neck_adult = vec3(0.0, 1.49, -0.012);
uniform vec3 neck_child = vec3(0.0, 1.045, -0.010);

uniform float clock = 0.0;
// Where the ball is, for the quick and for the slow.
uniform vec3 ball_now = vec3(0.0);
uniform vec3 ball_before = vec3(0.0);
// What moved the people of the home and of the away team last, and what
// before that: when, what, how many of them, and for how many seconds.
uniform vec4 moments[4];
// How much of the light on the pitch reaches them.
// (Not called `lit`: light() has a value of that name, and one of the renderers
// would take this one for it.)
uniform float reaches = 1.0;

varying flat vec3 paint;
varying flat vec3 other;
varying flat vec4 stripes;
varying flat int part;
varying flat float open_sky;
varying vec3 at_rest;
varying float height;
// How much light the rest of him and whoever sits beside him leave.
varying float clear;
// How far his mouth is open.
varying flat float shouts;

float dice(float a, float b) {
	return fract(sin(a * 91.713 + b * 47.311) * 24634.6345);
}

// The row of the picture a clip is at, `x` rows after it began, if it is to
// take `rows` in all.
float row_of(int clip, float x, float rows) {
	vec4 c = clips[clip];
	float middle = rows - c.y - c.w;
	if (x < c.y) {
		return c.x + x;
	}
	if (x > c.y + middle) {
		return c.x + c.y + c.z + min(x - c.y - middle, c.w - 1.0);
	}
	// As many rounds as fit, a little faster or slower.
	float rounds = max(1.0, round(middle / c.z));
	return c.x + c.y + mod((x - c.y) / middle * rounds * c.z, c.z);
}

float still(int clip, float x, float rows) {
	float rounds = max(1.0, round(rows / clips[clip].z));
	return clips[clip].x + clips[clip].y + mod(x / max(rows, 1.0) * rounds, 1.0) * clips[clip].z;
}

vec3 turned(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

void bone_at(float bone, float row, float child, out vec4 turn, out vec3 move) {
	vec2 size = vec2(textureSize(poses, 0));
	float column = child * size.x * 0.5 + bone * 2.0 + 0.5;
	turn = textureLod(poses, vec2(column, row + 0.5) / size, 0.0);
	move = textureLod(poses, vec2(column + 1.0, row + 0.5) / size, 0.0).xyz;
}

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	int who = int(INSTANCE_CUSTOM.y + 0.5);
	float pair = INSTANCE_CUSTOM.z;
	open_sky = INSTANCE_CUSTOM.w;
	bool stands = (who & STANDS) != 0;
	float child = float(who & CHILD);
	vec2 bones = vec2(mod(UV2.x, 16.0), floor(UV2.x / 16.0));
	part = int(UV2.y + 0.05);
	float share = (UV2.y - float(part)) / 0.9;

	// --- what he does by himself ---
	float now = clock * RATE + pair * SPELL * 13.0;
	float spell = floor(now / SPELL);
	float x = now - spell * SPELL;
	float mood = dice(seed, mod(spell, 97.0));
	bool talks = (who & (LEFT | RIGHT)) != 0 && dice(pair, mod(spell, 89.0) + 0.5) < 0.42;
	int clip = REST;
	float rows = SPELL;
	float from = 0.0;
	float watching = 1.0;
	shouts = 0.0;
	if (talks) {
		clip = (who & LEFT) != 0 ? TALK_LEFT : TALK_RIGHT;
		watching = 0.12;
	} else if (mood < 0.20) {
		clip = TENSE;
	} else if (mood < 0.40) {
		clip = CROSSED;
	} else if (mood < 0.54) {
		clip = CHIN;
		watching = 0.7;
	} else if (mood < 0.72) {
		clip = BACK;
	} else if (mood < 0.77) {
		clip = CLAP;
		rows = 55.0;
	} else if (mood < 0.80) {
		clip = SHOUT;
		rows = 46.0;
	} else if (mood < 0.85) {
		clip = POINT;
		rows = 40.0;
	}
	if (stands) {
		clip = talks ? ((who & LEFT) != 0 ? STAND_TALK_LEFT : STAND_TALK_RIGHT)
				: mood < 0.45 ? STAND_CROSSED : mood < 0.52 ? STAND_CLAP : STAND;
		rows = clip == STAND_CLAP ? 55.0 : SPELL;
	}
	int none = stands ? STAND : REST;
	if ((who & ASIDE) != 0) {
		// He has other things to do than to watch.
		watching = 0.0;
	}
	if ((who & DRINKS) != 0) {
		clip = STAND_DRINK;
		none = STAND_DRINK;
		rows = SPELL;
	} else if ((who & SELLS) != 0) {
		none = VEND;
		clip = mood < 0.55 ? VEND_OFFER : mood < 0.9 ? VEND_CALL : VEND;
		rows = clip == VEND ? SPELL : 69.0;
		from = 60.0;
	} else if (rows < SPELL) {
		from = STILL * floor(dice(seed, spell + 7.0) * 2.99);
	} else if (!talks) {
		// Not everybody changes what he does at once.
		from = STILL * floor(dice(seed, mod(spell, 83.0) + 3.0) * 1.99);
		rows = SPELL - from;
	}
	float row;
	if (clip == none || x < from) {
		row = still(none, clip == none ? x : x, clip == none ? SPELL : from);
	} else if (x < from + rows) {
		row = row_of(clip, x - from, rows);
	} else {
		row = still(none, x - from - rows, SPELL - from - rows);
	}

	vec4 turn_a;
	vec4 turn_b;
	vec3 move_a;
	vec3 move_b;
	bone_at(bones.x, row, child, turn_a, move_a);
	bone_at(bones.y, row, child, turn_b, move_b);

	// --- what the match makes him do: the last thing, over the one before ---
	int side = (who & AWAY) != 0 ? 2 : 0;
	float taste = dice(seed, 5.3);
	for (int i = (who & ASIDE) != 0 ? -1 : 1; i >= 0; i--) {
		vec4 moment = moments[side + i];
		int kind = int(moment.y + 0.5);
		float along = (clock - moment.x) * RATE;
		if (kind == 0 || along > (moment.w * 1.5 + 4.0) * RATE
				|| dice(seed, mod(moment.x, 61.0)) > moment.z) {
			continue;
		}
		int does = CLAP;
		float slow = 0.7;
		if (kind == JOY) {
			does = taste < 0.36 ? CHEER : taste < 0.58 ? FISTS : taste < 0.82 ? OVATION : SEATED;
			slow = 0.45;
			if (stands) {
				does = taste < 0.55 ? STAND_CHEER : STAND_FISTS;
			}
		} else if (kind == DISMAY) {
			does = stands ? STAND_HEAD : taste < 0.68 ? HANDS_TO_HEAD : SLUMP;
			slow = 0.9;
		} else if (kind == SUSPENSE) {
			does = stands ? STAND_GASP : taste < 0.72 ? GASP : HANDS_TO_HEAD;
			slow = 0.35;
		} else if (stands) {
			does = STAND_CLAP;
		} else if (kind == WELCOME) {
			does = taste < 0.82 ? APPLAUD : CLAP;
		} else if (taste < 0.2) {
			does = APPLAUD;
		}
		if (kind == WELCOME) {
			slow = 2.2;
		}
		vec4 c = clips[does];
		// They settle one by one.
		float lasts = kind == WELCOME ? 0.9 + 0.3 * dice(seed, 8.9) : 0.55 + 0.9 * dice(seed, 8.9);
		float whole = max(moment.w * RATE * lasts, c.y + c.w + c.z);
		float y = along - slow * RATE * dice(seed, 2.7);
		if (y <= 0.0 || y >= whole) {
			continue;
		}
		float r = row_of(does, y, whole);
		// The clips begin and end sitting still, which he may not have done.
		float weight = smoothstep(0.0, 4.0, y) * smoothstep(0.0, 6.0, whole - y);
		vec4 turn;
		vec3 move;
		bone_at(bones.x, r, child, turn, move);
		turn_a = mix(turn_a, dot(turn_a, turn) < 0.0 ? -turn : turn, weight);
		move_a = mix(move_a, move, weight);
		bone_at(bones.y, r, child, turn, move);
		turn_b = mix(turn_b, dot(turn_b, turn) < 0.0 ? -turn : turn, weight);
		move_b = mix(move_b, move, weight);
		watching = mix(watching, 0.75, weight);
		// Not all of them all the time.
		float loud = kind == JOY ? 1.0 : kind >= APPLAUSE ? 0.0 : 0.6;
		float pulse = 0.55 + 0.45 * sin(clock * (4.0 + 3.0 * seed) + seed * 50.0);
		shouts = mix(shouts, loud * pulse * step(taste * 0.7, 0.6), weight);
	}
	if (clip == SHOUT && !stands && x > from + 5.0 && x < from + rows - 6.0) {
		shouts = max(shouts, 0.8);
	}
	if (clip == VEND_CALL && x > from + 8.0 && x < from + rows - 8.0) {
		shouts = 0.45 + 0.4 * sin(clock * 5.0);
	}
	turn_a = normalize(turn_a);
	turn_b = normalize(turn_b);

	// --- the figure ---
	vec3 p = VERTEX;
	at_rest = p;
	vec3 neck = mix(neck_adult, neck_child, child);
	if (part >= HEAD) {
		p = neck + (p - neck_adult) * mix(1.0, part == SCARF ? 0.72 : 0.92, child);
		p.y -= part == SCARF ? 0.0 : 0.016 * child * smoothstep(1.47, 1.54, VERTEX.y);
	} else if (part <= BOTTOM) {
		p += NORMAL * (dice(seed, 1.7) - 0.35) * 0.018;
	}
	float handed = dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? -1.0 : 1.0;
	vec3 n = NORMAL;
	vec3 t = TANGENT;
	// Heads follow the ball, some quicker than others.
	float follows = (bones.x == HEAD_BONE ? share : 0.0) + (bones.y == HEAD_BONE ? 1.0 - share : 0.0);
	if (follows > 0.0) {
		vec3 seen = mix(ball_now, ball_before, dice(seed, 3.1));
		vec3 way = (seen - (MODEL_MATRIX * vec4(0.0, 1.2, 0.0, 1.0)).xyz) * mat3(MODEL_MATRIX);
		float side_way = atan(way.x, max(way.z, 0.05));
		side_way = clamp(side_way + 0.10 * sin(clock * 0.41 + seed * 40.0), -1.15, 1.15);
		float down = clamp(atan(-way.y, length(way.xz)), -0.3, 0.45);
		side_way *= watching * follows;
		down *= watching * follows * 0.8;
		vec2 cs = vec2(cos(side_way), sin(side_way));
		vec2 cd = vec2(cos(down), sin(down));
		mat3 look = mat3(vec3(cs.x, 0.0, -cs.y), vec3(0.0, 1.0, 0.0), vec3(cs.y, 0.0, cs.x))
				* mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cd.x, cd.y), vec3(0.0, -cd.y, cd.x));
		p = neck + look * (p - neck);
		n = look * n;
		t = look * t;
	}
	VERTEX = mix(turned(turn_b, p) + move_b, turned(turn_a, p) + move_a, share);
	n = mix(turned(turn_b, n), turned(turn_a, n), share);
	t = mix(turned(turn_b, t), turned(turn_a, t), share);
	NORMAL = normalize(n);
	TANGENT = normalize(t - NORMAL * dot(NORMAL, t));
	BINORMAL = cross(NORMAL, TANGENT) * handed;
	height = VERTEX.y;
	if (part == GOODS && COLOR.z < 0.5) {
		// All of it in one point: he has nothing of that.
		VERTEX = vec3(0.0);
	}

	// --- what shades him: his arms his sides, his chest his lap ---
	float size = mix(1.0, 0.7, child);
	clear = 1.0;
	if (part == TOP) {
		bool sleeve = max(bones.x, bones.y) > HEAD_BONE;
		float low = 1.0 - smoothstep(0.90, 1.22, at_rest.y / size);
		clear = sleeve ? 1.0 - 0.45 * max(-NORMAL.x * sign(at_rest.x), 0.0)
				: (1.0 - 0.45 * abs(NORMAL.x)) * (1.0 - 0.35 * low * (stands ? 0.4 : 1.0));
	} else if (part == BOTTOM || part == SHOE) {
		clear = 1.0 - 0.40 * max(-NORMAL.x * sign(at_rest.x), 0.0);
		clear *= mix(0.62, 1.0, smoothstep(0.0, 0.26, at_rest.z / size + (stands ? 0.2 : 0.0)));
	}
	// The sky gives less to what looks down.
	clear *= mix(0.62, 1.0, smoothstep(-0.9, 0.5, NORMAL.y));

	// --- what he wears ---
	vec4 wears = COLOR;
	int first = part == BOTTOM ? int(wears.y + 0.5) : part == SHOE ? int(wears.z + 0.5)
			: part == SKIN || part == HEAD ? int(wears.w + 0.5) : int(wears.x + 0.5);
	paint = palette[first];
	other = part == HEAD ? palette[int(wears.y + 0.5)] : vec3(1.0);
	stripes = vec4(palette[int(wears.z + 0.5)],
			part == TOP && (who & STRIPES) != 0 ? 1.0 : 0.0);
}

void fragment() {
	LIGHT_VERTEX = VERTEX + NORMAL * LIFT;
	vec3 shape = texture(shape_map, UV).rgb;
	vec4 look = texture(look_map, UV);
	float painted = clamp((look.a - 0.08) / 0.92, 0.0, 1.0);
	if (part == HEAD) {
		// On top there is only hair. The picture is too narrow there to say so.
		painted *= 1.0 - smoothstep(1.765, 1.775, at_rest.y);
	}
	vec3 bright = look.rgb * look.rgb * 1.6;
	vec3 cloth = paint;
	if (stripes.a > 0.5) {
		float band = sin(at_rest.y * 70.0);
		float blur = fwidth(at_rest.y) * 70.0 + 0.15;
		cloth = mix(paint, stripes.rgb, smoothstep(-blur, blur, band - 0.35));
	}
	vec3 colour = mix(bright * other, bright * cloth, painted);
	if (part == HEAD && shouts > 0.05 && at_rest.z > 0.04) {
		// An open mouth, with the upper teeth in it.
		vec2 mouth = at_rest.xy - vec2(0.0, MOUTH - 0.007 * shouts);
		float edge = length(mouth / vec2(0.019, 0.004 + 0.016 * shouts));
		float blur = fwidth(edge) + 0.12;
		vec3 inside = mix(vec3(0.10, 0.02, 0.02), vec3(0.22, 0.21, 0.19),
				smoothstep(0.004, 0.006, mouth.y - 0.002 * shouts) * step(0.3, shouts));
		colour = mix(inside, colour, smoothstep(1.0 - blur, 1.0 + blur, edge));
	}
	skin_like = 0.0;
	cloth_like = 1.0;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	if (part == HEAD) {
		skin_like = painted;
		cloth_like = 0.0;
		ROUGHNESS = mix(0.68, 0.62, painted);
	} else if (part == SKIN) {
		skin_like = 1.0;
		cloth_like = 0.0;
		ROUGHNESS = 0.62;
	} else if (part == SHOE) {
		cloth_like = 0.2;
		ROUGHNESS = 0.55;
	}
	// Legs are in the shade of whoever sits in front, and of the seat.
	float closed = pow(shape.b, 1.5) * clear * mix(0.55, 1.0, smoothstep(0.0, 0.62, height));
	ALBEDO = as_colour(min(colour, vec3(0.8)) * mix(0.55, 1.0, closed) * reaches);
	NORMAL_MAP = vec3(shape.rg, 1.0);
	// Seen from so far away, all of it would look like clay.
	NORMAL_MAP_DEPTH = part == HEAD ? 0.45 : 0.6;
	// The sky is taken off in the way the renderer counts.
	AO = as_colour(vec3(closed * open_sky)).r;
	AO_LIGHT_AFFECT = 0.2;
}
