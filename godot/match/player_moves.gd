# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerMoves
extends RefCounted
## The movements that go with an event of the match: kicks, headers,
## challenges, falls, getting up, celebrations, and what a referee does with
## his arms. Each is a handful of key poses with their times; between them
## every part moves along a smooth curve.
##
## A key pose names only what matters in it. Angles are in degrees, lengths in
## metres, and they mean what PlayerPose says: a trunk [leans forward, twists
## left, tilts right], an arm [forward, outward, turned in], a leg [forward,
## outward, foot turned out]. Everything is written for somebody who kicks with
## his right foot; "far" is his other side, and for a left-footed player all
## of it is mirrored.
##
##   hips    where the pelvis is, [right, up, back]: moved by that much, or in
##           a move on the ground its height and place
##   turn    how the pelvis is turned, chest and head against what is below
##   spin    a roll about his own length, for a body that lies
##   jump    how far he is off the ground
##   arm, elbow, wrist, leg, knee, foot, and the same with "far_" before it

## Time 0 of a kick or a header is when the ball is struck.
const PASS := [
	[-0.07, {"turn": [5, -16, 2], "chest": [6, -4, 0], "leg": [-30, 8, 25], "knee": -58, "foot": 5,
		"arm": [-14, 24], "elbow": 35, "far_arm": [30, 26], "far_elbow": 40, "hips": [-0.02, -0.03, 0]}],
	[0.0, {"turn": [4, -2, 4], "chest": [9, 0, 0], "leg": [14, 5, 58], "knee": -26, "foot": 12,
		"arm": [-30, 30], "elbow": 30, "far_arm": [18, 34], "far_elbow": 32,
		"hips": [-0.03, -0.04, -0.02]}],
	[0.09, {"turn": [2, 12, 4], "chest": [10, 6, 0], "leg": [40, 0, 52], "knee": -12, "foot": 14,
		"arm": [-38, 28], "elbow": 28, "far_arm": [4, 34], "far_elbow": 30,
		"hips": [-0.03, -0.02, -0.05]}],
	[0.2, {"turn": [4, 14, 2], "chest": [8, 4, 0], "leg": [40, -4, 34], "knee": -26, "foot": 6,
		"arm": [-26, 22], "elbow": 34, "far_arm": [2, 26], "far_elbow": 36,
		"hips": [-0.02, -0.02, -0.05]}],
	[0.38, {"turn": [4, 4, 0], "chest": [5, 0, 0], "leg": [16, 2, 10], "knee": -30, "foot": 0,
		"arm": [-8, 14], "elbow": 30, "far_arm": [8, 14], "far_elbow": 30, "hips": [0, 0, 0]}]]
const SHOT := [
	[-0.08, {"turn": [0, -34, 6], "chest": [-12, -14, 0], "leg": [-48, 16, 6], "knee": -104,
		"foot": -25,
		"arm": [-28, 40], "elbow": 40, "far_arm": [48, 62], "far_elbow": 18, "hips": [-0.04, -0.05, 0.02],
		"head": [22, 20, 0]}],
	[0.0, {"turn": [-4, -4, 12], "chest": [6, -2, -4], "leg": [18, 12, 4], "knee": -40, "foot": -38,
		"arm": [-44, 44], "elbow": 28, "far_arm": [30, 70], "far_elbow": 22,
		"hips": [-0.07, -0.06, -0.02],
		"head": [30, 6, 0]}],
	[0.06, {"turn": [-9, 18, 13], "chest": [16, 8, -5], "leg": [60, 6, 0], "knee": -8, "foot": -38,
		"arm": [-56, 40], "elbow": 24, "far_arm": [-4, 62], "far_elbow": 26,
		"hips": [-0.07, -0.02, -0.07],
		"head": [26, -6, 0]}],
	[0.15, {"turn": [-14, 38, 9], "chest": [24, 12, -4], "leg": [80, -10, 0], "knee": -14, "foot": -34,
		"arm": [-62, 34], "elbow": 30, "far_arm": [-32, 48], "far_elbow": 34,
		"hips": [-0.05, 0.02, -0.12],
		"head": [10, -18, 0], "jump": 0.03}],
	[0.27, {"turn": [-6, 42, 4], "chest": [18, 8, 0], "leg": [70, -14, 0], "knee": -44, "foot": -20,
		"arm": [-36, 28], "elbow": 46, "far_arm": [-30, 34], "far_elbow": 44, "hips": [-0.02, 0.0, -0.13],
		"head": [0, -20, 0], "jump": 0.04}],
	[0.42, {"turn": [8, 18, 0], "chest": [10, 0, 0], "leg": [36, -4, 0], "knee": -44, "foot": 0,
		"arm": [-4, 20], "elbow": 50, "far_arm": [-8, 20], "far_elbow": 48, "hips": [0, -0.04, -0.08],
		"head": [0, -6, 0], "jump": 0.0}],
	[0.58, {"turn": [6, 0, 0], "chest": [4, 0, 0], "leg": [12, 0, 0], "knee": -28, "foot": 0,
		"arm": [4, 14], "elbow": 40, "far_arm": [4, 14], "far_elbow": 40, "hips": [0, 0, 0],
		"head": [0, 0, 0]}]]
## A small push with the foot that takes the ball along.
const TOUCH := [
	[-0.03, {"leg": [-6, 4, 12], "knee": -40, "foot": -8}],
	[0.05, {"leg": [30, 3, 18], "knee": -26, "foot": -14}],
	[0.13, {"leg": [34, 2, 10], "knee": -34, "foot": -6}],
	[0.24, {"leg": [18, 2, 4], "knee": -36, "foot": 0}]]
const HEADER := [
	[-0.13, {"jump": 0.12, "turn": [-6, 0, 0], "chest": [-20, 0, 0], "head": [-24, 0, 0],
		"arm": [40, 48],
		"elbow": 60, "far_arm": [40, 48], "far_elbow": 60, "leg": [-14, 6, 0], "knee": -48,
		"far_leg": [-8, 6, 0], "far_knee": -62, "hips": [0, 0, 0]}],
	[0.0, {"jump": 0.34, "turn": [10, 0, 0], "chest": [18, 0, 0], "head": [22, 0, 0], "arm": [-24, 46],
		"elbow": 74, "far_arm": [-24, 46], "far_elbow": 74, "leg": [16, 6, 0], "knee": -30,
		"far_leg": [22, 6, 0], "far_knee": -40, "hips": [0, 0, 0]}],
	[0.12, {"jump": 0.27, "turn": [14, 0, 0], "chest": [20, 0, 0], "head": [14, 0, 0],
		"arm": [-34, 40],
		"elbow": 60, "far_arm": [-34, 40], "far_elbow": 60, "leg": [18, 6, 0], "knee": -22,
		"far_leg": [10, 6, 0], "far_knee": -24}],
	[0.28, {"jump": 0.0, "hips": [0, -0.13, 0], "turn": [16, 0, 0], "chest": [10, 0, 0],
		"head": [-10, 0, 0], "arm": [6, 34], "elbow": 40, "far_arm": [6, 34], "far_elbow": 40}],
	[0.5, {"jump": 0.0, "hips": [0, 0, 0], "turn": [4, 0, 0], "chest": [4, 0, 0], "head": [0, 0, 0],
		"arm": [2, 14], "elbow": 30, "far_arm": [2, 14], "far_elbow": 30}]]
## A leg put in for the ball.
const LUNGE := [
	[-0.05, {"hips": [0, -0.06, 0], "turn": [10, -10, 0], "leg": [-10, 8, 20], "knee": -50}],
	[0.05, {"hips": [0, -0.17, -0.06], "turn": [12, 14, -6], "chest": [8, -6, 0], "leg": [48, 10, 40],
		"knee": -20, "foot": 14, "arm": [-30, 48], "elbow": 36, "far_arm": [34, 56], "far_elbow": 30}],
	[0.17, {"hips": [0, -0.16, -0.08], "turn": [14, 12, -5], "chest": [8, -4, 0], "leg": [50, 6, 34],
		"knee": -32, "foot": 10, "arm": [-22, 44], "elbow": 40, "far_arm": [24, 48], "far_elbow": 36}],
	[0.38, {"hips": [0, 0, 0], "turn": [6, 0, 0], "chest": [4, 0, 0], "leg": [16, 3, 0], "knee": -30,
		"foot": 0, "arm": [0, 16], "elbow": 34, "far_arm": [0, 16], "far_elbow": 34}]]
## The opponent has gone by: he catches his balance.
const BEATEN := [
	[0.0, {"hips": [0, -0.04, 0], "turn": [10, 0, 0], "arm": [10, 30], "far_arm": [10, 30]}],
	[0.14, {"hips": [0.06, -0.15, 0], "turn": [4, 22, 16], "chest": [10, 10, -14], "arm": [30, 74],
		"elbow": 24, "far_arm": [-36, 58], "far_elbow": 30, "head": [0, 26, -8]}],
	[0.32, {"hips": [0.02, -0.1, 0], "turn": [16, 16, 4], "chest": [10, 6, -4], "arm": [14, 40],
		"elbow": 40, "far_arm": [-20, 34], "far_elbow": 40, "head": [-6, 22, 0]}],
	[0.55, {"hips": [0, 0, 0], "turn": [6, 0, 0], "chest": [4, 0, 0], "arm": [0, 14], "elbow": 34,
		"far_arm": [0, 14], "far_elbow": 34, "head": [0, 0, 0]}]]
const PUSH := [
	[0.0, {"arm": [48, 14], "elbow": 100, "far_arm": [48, 14], "far_elbow": 100, "chest": [0, 0, 0]}],
	[0.1, {"arm": [84, 6], "elbow": 14, "far_arm": [80, 6], "far_elbow": 16, "chest": [16, 0, 0],
		"turn": [12, 0, 0], "wrist": [-50, 0, 0], "far_wrist": [-50, 0, 0]}],
	[0.24, {"arm": [66, 12], "elbow": 34, "far_arm": [64, 12], "far_elbow": 34, "chest": [8, 0, 0],
		"turn": [6, 0, 0], "wrist": [-20, 0, 0], "far_wrist": [-20, 0, 0]}],
	[0.45, {"arm": [10, 14], "elbow": 34, "far_arm": [10, 14], "far_elbow": 34, "chest": [2, 0, 0],
		"turn": [2, 0, 0], "wrist": [0, 0, 0], "far_wrist": [0, 0, 0]}]]
const PULL := [
	[0.0, {"arm": [50, 10], "elbow": 60, "chest": [6, 0, 0]}],
	[0.1, {"arm": [82, 2], "elbow": 8, "chest": [16, 24, 0], "turn": [10, 14, 0]}],
	[0.34, {"arm": [70, 4], "elbow": 46, "chest": [-6, 14, 0], "turn": [-8, 8, 0],
		"far_arm": [-30, 40],
		"hips": [0, -0.08, 0]}],
	[0.6, {"arm": [8, 14], "elbow": 34, "chest": [2, 0, 0], "turn": [2, 0, 0], "far_arm": [0, 14],
		"hips": [0, 0, 0]}]]
## Shoved or held, but still on his feet.
const STUMBLE := [
	[0.0, {"turn": [6, 0, 0], "chest": [-10, 0, 0], "head": [-14, 0, 0], "arm": [-20, 40],
		"far_arm": [-20, 40], "hips": [0, 0, 0]}],
	[0.16, {"turn": [26, 8, 6], "chest": [16, 6, 6], "head": [-14, 0, 0], "arm": [60, 54], "elbow": 30,
		"far_arm": [34, 66], "far_elbow": 26, "hips": [0.03, -0.12, -0.06]}],
	[0.36, {"turn": [20, -6, -4], "chest": [14, -4, -4], "head": [-16, 0, 0], "arm": [20, 50],
		"elbow": 40, "far_arm": [56, 48], "far_elbow": 36, "hips": [-0.02, -0.1, -0.04]}],
	[0.65, {"turn": [4, 0, 0], "chest": [4, 0, 0], "head": [0, 0, 0], "arm": [0, 14], "elbow": 34,
		"far_arm": [0, 14], "far_elbow": 34, "hips": [0, 0, 0]}]]
## A goalkeeper throws the ball out over his shoulder.
const THROW := [
	[0.0, {"turn": [-4, -34, 0], "chest": [-8, -24, 6], "arm": [-50, 84], "elbow": 50,
		"far_arm": [84, 14],
		"far_elbow": 14, "far_leg": [36, 4, 0], "far_knee": -36, "hips": [0, -0.03, 0.04]}],
	[0.1, {"turn": [0, -8, 4], "chest": [2, -8, 8], "arm": [110, 66], "elbow": 74, "far_arm": [50, 30],
		"far_elbow": 40, "far_leg": [30, 4, 0], "far_knee": -14, "hips": [0, -0.06, -0.06]}],
	[0.18, {"turn": [8, 14, 6], "chest": [18, 16, 4], "arm": [146, 10], "elbow": 14,
		"far_arm": [-10, 34],
		"far_elbow": 60, "hips": [0, -0.09, -0.12]}],
	[0.3, {"turn": [14, 24, 2], "chest": [28, 18, 0], "arm": [50, -14], "elbow": 20,
		"far_arm": [-36, 26],
		"far_elbow": 50, "hips": [0, -0.08, -0.12]}],
	[0.55, {"turn": [4, 0, 0], "chest": [4, 0, 0], "arm": [4, 14], "elbow": 34, "far_arm": [0, 14],
		"far_elbow": 34, "hips": [0, 0, 0]}]]

## A slide on the outside of the far leg, which is folded under him; the other
## one goes for the ball.
const SLIDE := [
	[0.0, {"hips": [0, 0.74, 0.02], "turn": [-6, -10, 0], "chest": [14, 0, 0], "head": [10, 0, 0],
		"leg": [46, 4, 10], "knee": -40, "foot": 0, "far_leg": [-6, 10, 0], "far_knee": -64,
		"far_foot": -10, "arm": [30, 50], "elbow": 40, "far_arm": [-30, 40], "far_elbow": 30}],
	[0.13, {"hips": [-0.04, 0.3, 0.16], "turn": [-42, -14, -10], "chest": [24, 6, 0],
		"head": [18, 6, 0],
		"leg": [46, 6, 12], "knee": -14, "foot": 6, "far_leg": [56, 34, 20], "far_knee": -112,
		"far_foot": -20, "arm": [40, 62], "elbow": 30, "far_arm": [-50, 34], "far_elbow": 14}],
	[0.24, {"hips": [-0.06, 0.17, 0.22], "turn": [-56, -16, -14], "chest": [26, 10, 4],
		"head": [30, 8, 0], "leg": [36, 4, 16], "knee": -4, "foot": 14, "far_leg": [62, 42, 30],
		"far_knee": -124, "far_foot": -30, "arm": [58, 66], "elbow": 26, "far_arm": [-66, 26],
		"far_elbow": 10}],
	[0.6, {"hips": [-0.06, 0.16, 0.2], "turn": [-46, -18, -12], "chest": [28, 12, 4],
		"head": [18, 10, 0],
		"leg": [40, 4, 14], "knee": -16, "foot": 8, "far_leg": [60, 42, 30], "far_knee": -124,
		"far_foot": -30, "arm": [40, 48], "elbow": 40, "far_arm": [-58, 28], "far_elbow": 14}]]
## Up again over the folded leg, with the way he still has.
const UP_FROM_SLIDE := [
	[0.0, {"hips": [-0.05, 0.2, 0.18], "turn": [-34, -16, -10], "chest": [30, 10, 4],
		"head": [4, 8, 0],
		"leg": [56, 4, 10], "knee": -42, "foot": 0, "far_leg": [56, 36, 24], "far_knee": -124,
		"far_foot": -30, "arm": [50, 34], "elbow": 40, "far_arm": [-52, 30], "far_elbow": 14}],
	[0.18, {"hips": [-0.02, 0.44, 0.02], "turn": [12, -8, 0], "chest": [26, 6, 0], "head": [-16, 0, 0],
		"leg": [86, 6, 4], "knee": -92, "foot": 6, "far_leg": [8, 8, 0], "far_knee": -104,
		"far_foot": -50, "arm": [62, 22], "elbow": 50, "far_arm": [-20, 34], "far_elbow": 20}],
	[0.36, {"hips": [0, 0.74, -0.03], "turn": [26, 0, 0], "chest": [16, 0, 0], "head": [-22, 0, 0],
		"leg": [58, 4, 0], "knee": -66, "foot": -10, "far_leg": [6, 6, 0], "far_knee": -58,
		"far_foot": -30, "arm": [-12, 20], "elbow": 50, "far_arm": [40, 20], "far_elbow": 60}],
	[0.5, {"hips": [0, 0.9, 0], "turn": [12, 0, 0], "chest": [6, 0, 0], "head": [-8, 0, 0],
		"leg": [22, 3, 0], "knee": -30, "foot": 0, "far_leg": [6, 3, 0], "far_knee": -20, "far_foot": 0,
		"arm": [10, 14], "elbow": 34, "far_arm": [0, 14], "far_elbow": 34}]]

## Falls are written as if he fell the way he faces; PlayerView turns them the
## way he was knocked. Here `turn` leans that way, whichever it is.
const FALL_FORWARD := [
	[0.0, {"hips": [0, 0.84, 0], "turn": [16, 0, 0], "chest": [-6, 0, 0], "head": [-10, 0, 0],
		"leg": [-24, 4, 0], "knee": -46, "foot": -30, "far_leg": [24, 4, 0], "far_knee": -40,
		"far_foot": 0, "arm": [50, 30], "elbow": 40, "far_arm": [30, 40], "far_elbow": 40}],
	[0.13, {"hips": [0, 0.68, -0.08], "turn": [52, 0, 0], "chest": [-8, 0, 0], "head": [-30, 0, 0],
		"leg": [-20, 6, 0], "knee": -60, "foot": -40, "far_leg": [0, 6, 0], "far_knee": -50,
		"far_foot": -30, "arm": [124, 24], "elbow": 34, "far_arm": [110, 30], "far_elbow": 40}],
	[0.26, {"hips": [0, 0.28, -0.12], "turn": [84, 0, 0], "chest": [-14, 0, 0], "head": [-34, 0, 0],
		"leg": [-16, 8, 0], "knee": -44, "foot": -46, "far_leg": [-6, 8, 0], "far_knee": -56,
		"far_foot": -44, "arm": [140, 32], "elbow": 78, "far_arm": [134, 36], "far_elbow": 84}],
	[0.4, {"hips": [0, 0.15, -0.14], "turn": [91, 0, 0], "chest": [-10, 0, 0], "head": [-28, 0, 0],
		"leg": [-2, 10, 0], "knee": -30, "foot": -50, "far_leg": [0, 8, 0], "far_knee": -10,
		"far_foot": -50, "arm": [138, 40], "elbow": 96, "far_arm": [150, 34], "far_elbow": 64}],
	[0.8, {"hips": [0, 0.14, -0.14], "turn": [90, 0, 0], "chest": [-6, 0, 0], "head": [-8, 14, 0],
		"leg": [2, 10, 0], "knee": -16, "foot": -50, "far_leg": [10, 14, 0], "far_knee": -34,
		"far_foot": -50, "arm": [132, 44], "elbow": 100, "far_arm": [146, 40], "far_elbow": 80}]]
const FALL_BACKWARD := [
	[0.0, {"hips": [0, 0.82, 0], "turn": [10, 0, 0], "chest": [20, 0, 0], "head": [16, 0, 0],
		"leg": [30, 4, 0], "knee": -40, "foot": 10, "far_leg": [10, 6, 0], "far_knee": -40, "far_foot": 0,
		"arm": [50, 54], "elbow": 30, "far_arm": [40, 60], "far_elbow": 30}],
	[0.15, {"hips": [0, 0.5, -0.06], "turn": [40, 0, 0], "chest": [26, 0, 0], "head": [26, 0, 0],
		"leg": [62, 8, 0], "knee": -36, "foot": 14, "far_leg": [50, 8, 0], "far_knee": -60,
		"far_foot": 10, "arm": [-30, 50], "elbow": 22, "far_arm": [-34, 56], "far_elbow": 22}],
	[0.28, {"hips": [0, 0.17, -0.08], "turn": [66, 0, 0], "chest": [24, 0, 0], "head": [30, 0, 0],
		"leg": [84, 10, 0], "knee": -40, "foot": 10, "far_leg": [70, 10, 0], "far_knee": -66,
		"far_foot": 6, "arm": [-44, 56], "elbow": 34, "far_arm": [-46, 60], "far_elbow": 34}],
	[0.42, {"hips": [0, 0.16, -0.12], "turn": [86, 0, 0], "chest": [8, 0, 0], "head": [22, 0, 0],
		"leg": [88, 14, 0], "knee": -58, "foot": 0, "far_leg": [64, 12, 0], "far_knee": -76,
		"far_foot": 0, "arm": [6, 62], "elbow": 30, "far_arm": [2, 66], "far_elbow": 30}],
	[0.8, {"hips": [0, 0.14, -0.12], "turn": [88, 0, 0], "chest": [4, 0, 0], "head": [6, 16, 0],
		"leg": [54, 12, 0], "knee": -100, "foot": 0, "far_leg": [16, 14, 0], "far_knee": -30,
		"far_foot": 0, "arm": [20, 56], "elbow": 60, "far_arm": [8, 60], "far_elbow": 30}]]
const FALL_SIDEWAYS := [
	[0.0, {"hips": [0, 0.82, 0], "turn": [12, 0, 0], "chest": [0, 0, -10], "leg": [6, 14, 0],
		"knee": -30, "foot": 0, "far_leg": [16, 4, 0], "far_knee": -44, "far_foot": 0, "arm": [40, 60],
		"elbow": 24, "far_arm": [20, 66], "far_elbow": 30, "head": [0, 0, -12]}],
	[0.15, {"hips": [0, 0.52, -0.06], "turn": [48, 0, 0], "chest": [6, 0, -14], "leg": [20, 24, 0],
		"knee": -40, "foot": 0, "far_leg": [44, 6, 0], "far_knee": -70, "far_foot": 0, "arm": [60, 70],
		"elbow": 24, "far_arm": [50, 80], "far_elbow": 26, "head": [6, 0, -20]}],
	[0.28, {"hips": [0, 0.2, -0.1], "turn": [78, 0, 0], "chest": [10, 0, -8], "leg": [30, 26, 0],
		"knee": -46, "foot": -10, "far_leg": [58, 4, 0], "far_knee": -86, "far_foot": -10,
		"arm": [80, 46], "elbow": 50, "far_arm": [90, 60], "far_elbow": 50, "head": [10, 0, -16]}],
	[0.42, {"hips": [0, 0.15, -0.12], "turn": [89, 0, 0], "chest": [16, 0, 0], "leg": [44, 14, 0],
		"knee": -70, "foot": -20, "far_leg": [62, 2, 0], "far_knee": -92, "far_foot": -20,
		"arm": [76, 20], "elbow": 70, "far_arm": [84, 26], "far_elbow": 70, "head": [16, 0, 0]}],
	[0.8, {"hips": [0, 0.14, -0.12], "turn": [90, 0, 0], "chest": [14, 0, 0], "leg": [36, 6, 0],
		"knee": -66, "foot": -20, "far_leg": [54, 2, 0], "far_knee": -84, "far_foot": -20,
		"arm": [70, 10], "elbow": 60, "far_arm": [80, 14], "far_elbow": 60, "head": [10, 0, 0]}]]
## On his side with a knee drawn up, holding his shin, and rocking.
const HURT := [
	[0.0, {"leg": [92, 4, 0], "knee": -100, "foot": -10, "far_leg": [48, 2, 0], "far_knee": -70,
		"far_foot": -20, "chest": [34, 0, 0], "head": [24, 0, 0]}],
	[0.5, {"leg": [104, 4, 0], "knee": -108, "foot": -10, "far_leg": [30, 2, 0], "far_knee": -46,
		"far_foot": -20, "chest": [42, 0, 0], "head": [32, 0, 0]}],
	[1.0, {"leg": [92, 4, 0], "knee": -100, "foot": -10, "far_leg": [48, 2, 0], "far_knee": -70,
		"far_foot": -20, "chest": [34, 0, 0], "head": [24, 0, 0]}]]
## Up over hands and knees, for somebody who lies on his front or his side,
## and over a crouch, for one who lies on his back.
const UP_FROM_FRONT := [
	[0.0, {"hips": [0, 0.34, 0.06], "turn": [66, 0, 0], "chest": [-8, 0, 0], "head": [-20, 0, 0],
		"leg": [60, 8, 0], "knee": -86, "foot": -50, "far_leg": [26, 8, 0], "far_knee": -80,
		"far_foot": -50, "arm": [92, 16], "elbow": 26, "far_arm": [96, 18], "far_elbow": 26}],
	[0.25, {"hips": [0, 0.5, 0.04], "turn": [36, 0, 0], "chest": [18, 0, 0], "head": [-22, 0, 0],
		"leg": [96, 6, 4], "knee": -98, "foot": 0, "far_leg": [22, 6, 0], "far_knee": -108,
		"far_foot": -54, "arm": [50, 10], "elbow": 40, "far_arm": [60, 20], "far_elbow": 14}],
	[0.48, {"hips": [0, 0.74, 0], "turn": [34, 0, 0], "chest": [16, 0, 0], "head": [-24, 0, 0],
		"leg": [62, 4, 2], "knee": -70, "foot": -4, "far_leg": [24, 6, 0], "far_knee": -66,
		"far_foot": -26, "arm": [30, 14], "elbow": 40, "far_arm": [16, 22], "far_elbow": 36}],
	[0.7, {"hips": [0, 0.91, 0], "turn": [8, 0, 0], "chest": [6, 0, 0], "head": [-6, 0, 0],
		"leg": [12, 3, 2], "knee": -18, "foot": 4, "far_leg": [8, 3, 2], "far_knee": -14, "far_foot": 4,
		"arm": [4, 12], "elbow": 24, "far_arm": [4, 12], "far_elbow": 24}]]
const UP_FROM_BACK := [
	[0.0, {"hips": [0, 0.17, 0.1], "turn": [-44, 0, 0], "chest": [30, 0, 0], "head": [20, 0, 0],
		"leg": [92, 10, 0], "knee": -92, "foot": 0, "far_leg": [84, 12, 0], "far_knee": -100,
		"far_foot": 0, "arm": [-56, 30], "elbow": 10, "far_arm": [-56, 30], "far_elbow": 10}],
	[0.22, {"hips": [0, 0.3, 0.12], "turn": [2, 0, 0], "chest": [34, 0, 0], "head": [-4, 0, 0],
		"leg": [104, 10, 6], "knee": -122, "foot": 10, "far_leg": [92, 12, 6], "far_knee": -124,
		"far_foot": 0, "arm": [52, 20], "elbow": 20, "far_arm": [-30, 26], "far_elbow": 10}],
	[0.46, {"hips": [0, 0.62, 0.06], "turn": [36, 0, 0], "chest": [22, 0, 0], "head": [-24, 0, 0],
		"leg": [84, 8, 4], "knee": -90, "foot": 4, "far_leg": [70, 8, 4], "far_knee": -94, "far_foot": 0,
		"arm": [46, 16], "elbow": 30, "far_arm": [40, 18], "far_elbow": 30}],
	[0.7, {"hips": [0, 0.91, 0], "turn": [8, 0, 0], "chest": [6, 0, 0], "head": [-6, 0, 0],
		"leg": [12, 3, 2], "knee": -18, "foot": 4, "far_leg": [8, 3, 2], "far_knee": -14, "far_foot": 4,
		"arm": [4, 12], "elbow": 24, "far_arm": [4, 12], "far_elbow": 24}]]

## A goalkeeper throws himself to his right. `hips` is for a ball low down;
## PlayerView lifts him for a higher one. Here, too, `turn` leans the way he
## goes.
const DIVE := [
	[0.0, {"hips": [0, 0.74, 0], "turn": [14, 0, 0], "chest": [14, 0, 0], "leg": [40, 14, 20],
		"knee": -72, "foot": 0, "far_leg": [34, 20, 10], "far_knee": -70, "far_foot": 0, "arm": [50, 34],
		"elbow": 70, "far_arm": [50, 30], "far_elbow": 70, "head": [0, 0, 0]}],
	[0.12, {"hips": [0, 0.6, -0.08], "turn": [50, 0, 0], "chest": [0, 0, -4], "leg": [44, 10, 10],
		"knee": -66, "foot": -10, "far_leg": [-4, 26, 0], "far_knee": -14, "far_foot": -40,
		"arm": [128, 14], "elbow": 34, "far_arm": [120, 4], "far_elbow": 44, "head": [-6, 0, 10]}],
	[0.28, {"hips": [0, 0.4, 0.05], "turn": [80, 0, 0], "chest": [-8, 0, -6], "leg": [14, 4, 0],
		"knee": -40, "foot": -40, "far_leg": [-12, 14, 0], "far_knee": -20, "far_foot": -46,
		"arm": [166, 4], "elbow": 8, "far_arm": [160, -10], "far_elbow": 14, "head": [-8, 0, 14]}],
	[0.45, {"hips": [0, 0.17, 0.18], "turn": [90, 0, 0], "chest": [0, 0, 8], "leg": [24, 4, 0],
		"knee": -44, "foot": -40, "far_leg": [40, 8, 0], "far_knee": -76, "far_foot": -30,
		"arm": [160, 6], "elbow": 16, "far_arm": [148, -12], "far_elbow": 30, "head": [0, 0, 16]}],
	[0.8, {"hips": [0, 0.15, 0.2], "turn": [90, 0, 0], "chest": [10, 0, 6], "leg": [46, 4, 0],
		"knee": -80, "foot": -30, "far_leg": [60, 4, 0], "far_knee": -96, "far_foot": -30,
		"arm": [120, 10], "elbow": 50, "far_arm": [100, 0], "far_elbow": 60, "head": [6, 0, 8]}]]

## Celebrations. They go round for as long as there is something to cheer.
const LEAP := [
	[0.0, {"hips": [0, -0.1, 0], "jump": 0.0, "arm": [60, 40], "elbow": 80, "far_arm": [20, 20],
		"far_elbow": 70, "turn": [10, 0, 0], "head": [-10, 0, 0]}],
	[0.24, {"hips": [0, 0.02, 0], "jump": 0.42, "arm": [172, 10], "elbow": 22, "far_arm": [-10, 30],
		"far_elbow": 80, "turn": [-6, 6, 0], "chest": [-8, 6, -4], "head": [-20, 0, 0],
		"leg": [40, 4, 0], "knee": -86, "far_leg": [-6, 4, 0], "far_knee": -40}],
	[0.5, {"hips": [0, -0.12, 0], "jump": 0.0, "arm": [100, 26], "elbow": 90, "far_arm": [30, 20],
		"far_elbow": 80, "turn": [12, 0, 0], "chest": [8, 0, 0], "head": [-8, 0, 0],
		"leg": [16, 4, 0], "knee": -30, "far_leg": [10, 4, 0], "far_knee": -30}],
	[0.62, {"hips": [0, -0.1, 0], "jump": 0.0, "arm": [60, 40], "elbow": 80, "far_arm": [20, 20],
		"far_elbow": 70, "turn": [10, 0, 0], "chest": [0, 0, 0], "head": [-10, 0, 0]}]]
const ARMS_UP := [
	[0.0, {"arm": [158, 26], "elbow": 14, "far_arm": [158, 26], "far_elbow": 14, "chest": [-10, 0, 0],
		"head": [-16, 0, 0]}],
	[0.35, {"arm": [170, 38], "elbow": 22, "far_arm": [170, 38], "far_elbow": 22, "chest": [-14, 5, 0],
		"head": [-20, 0, 0], "jump": 0.0}],
	[0.7, {"arm": [158, 26], "elbow": 14, "far_arm": [158, 26], "far_elbow": 14, "chest": [-10, 0, 0],
		"head": [-16, 0, 0]}]]
const WINGS := [
	[0.0, {"arm": [10, 88], "elbow": 6, "far_arm": [10, 88], "far_elbow": 6, "chest": [6, 0, -12],
		"head": [-8, 0, -6]}],
	[0.6, {"arm": [10, 88], "elbow": 6, "far_arm": [10, 88], "far_elbow": 6, "chest": [6, 0, 12],
		"head": [-8, 0, 6]}],
	[1.2, {"arm": [10, 88], "elbow": 6, "far_arm": [10, 88], "far_elbow": 6, "chest": [6, 0, -12],
		"head": [-8, 0, -6]}]]
const FIST := [
	[0.0, {"arm": [66, 20], "elbow": 118, "chest": [8, 0, 0], "head": [4, 0, 0]}],
	[0.18, {"arm": [44, 22], "elbow": 96, "chest": [16, 6, 0], "head": [8, 0, 0],
		"hips": [0, -0.05, 0]}],
	[0.4, {"arm": [70, 20], "elbow": 122, "chest": [4, 0, 0], "head": [-6, 0, 0], "hips": [0, 0, 0]}],
	[0.6, {"arm": [66, 20], "elbow": 118, "chest": [8, 0, 0], "head": [4, 0, 0]}]]
## What he shows when the others have scored, or when he does not agree.
const DISMAY := [
	[0.0, {"head": [0, 0, 0], "chest": [0, 0, 0]}],
	[0.45, {"head": [30, 0, 0], "chest": [14, 0, 0], "arm": [10, 30, 30], "elbow": 74,
		"far_arm": [10, 30, 30], "far_elbow": 74}],
	[2.2, {"head": [26, 10, 0], "chest": [12, 0, 0], "arm": [10, 30, 30], "elbow": 74,
		"far_arm": [10, 30, 30], "far_elbow": 74}],
	[2.7, {"head": [4, 0, 0], "chest": [4, 0, 0], "arm": [2, 10, 0], "elbow": 20,
		"far_arm": [2, 10, 0],
		"far_elbow": 20}]]
const HEAD_IN_HANDS := [
	[0.0, {"head": [0, 0, 0], "arm": [40, 30], "elbow": 60, "far_arm": [40, 30], "far_elbow": 60}],
	[0.35, {"head": [14, 0, 0], "chest": [-6, 0, 0], "arm": [128, 46], "elbow": 136,
		"far_arm": [128, 46], "far_elbow": 136}],
	[1.5, {"head": [22, 0, 0], "chest": [10, 0, 0], "arm": [122, 44], "elbow": 138,
		"far_arm": [122, 44], "far_elbow": 138}],
	[2.1, {"head": [10, 0, 0], "chest": [6, 0, 0], "arm": [10, 14], "elbow": 30, "far_arm": [10, 14],
		"far_elbow": 30}]]
const PROTEST := [
	[0.0, {"arm": [10, 14], "elbow": 30, "far_arm": [10, 14], "far_elbow": 30, "chest": [0, 0, 0]}],
	[0.25, {"arm": [40, 42, -40], "elbow": 52, "far_arm": [40, 42, -40], "far_elbow": 52,
		"chest": [-6, 0, 0], "head": [-6, 0, 0]}],
	[0.6, {"arm": [54, 34, -40], "elbow": 60, "far_arm": [54, 34, -40], "far_elbow": 60,
		"chest": [6, 0, 0], "head": [4, 10, 0]}],
	[0.95, {"arm": [36, 46, -40], "elbow": 44, "far_arm": [36, 46, -40], "far_elbow": 44,
		"chest": [-4, 0, 0], "head": [-4, -10, 0]}],
	[1.4, {"arm": [50, 36, -40], "elbow": 56, "far_arm": [50, 36, -40], "far_elbow": 56,
		"chest": [4, 0, 0], "head": [2, 6, 0]}],
	[1.9, {"arm": [4, 12, 0], "elbow": 24, "far_arm": [4, 12, 0], "far_elbow": 24, "chest": [2, 0, 0],
		"head": [10, 0, 0]}]]

## The referee.
const WHISTLE := [
	[0.0, {"arm": [30, 14], "elbow": 60, "head": [0, 0, 0]}],
	[0.12, {"arm": [66, 18, 30], "elbow": 134, "head": [4, 0, 0], "chest": [-3, 0, 0]}],
	[0.6, {"arm": [66, 18, 30], "elbow": 134, "head": [4, 0, 0], "chest": [-3, 0, 0]}],
	[0.85, {"arm": [10, 14, 0], "elbow": 36, "head": [0, 0, 0], "chest": [0, 0, 0]}]]
const SHOW_CARD := [
	[0.0, {"arm": [10, 12], "elbow": 40, "head": [6, 0, 0]}],
	[0.3, {"arm": [28, 6, 44], "elbow": 116, "head": [26, 0, 0]}],
	[0.5, {"arm": [34, 6, 44], "elbow": 120, "head": [22, 0, 0]}],
	[0.8, {"arm": [176, 8, 0], "elbow": 6, "head": [-4, 0, 0], "chest": [-7, 0, -4]}],
	[2.3, {"arm": [174, 8, 0], "elbow": 8, "head": [0, 0, 0], "chest": [-6, 0, -4]}],
	[2.8, {"arm": [10, 12, 0], "elbow": 30, "head": [0, 0, 0], "chest": [0, 0, 0]}]]
const POINT := [
	[0.0, {"arm": [20, 14], "elbow": 60}],
	[0.22, {"arm": [92, 4], "elbow": 4, "chest": [2, 10, 0]}],
	[1.3, {"arm": [90, 4], "elbow": 5, "chest": [2, 10, 0]}],
	[1.7, {"arm": [6, 12], "elbow": 26, "chest": [0, 0, 0]}]]
const PLAY_ON := [
	[0.0, {"arm": [10, 12], "elbow": 50, "far_arm": [10, 12], "far_elbow": 50}],
	[0.25, {"arm": [70, 14], "elbow": 10, "far_arm": [70, 14], "far_elbow": 10, "chest": [2, 0, 0]}],
	[0.55, {"arm": [98, 18], "elbow": 6, "far_arm": [98, 18], "far_elbow": 6, "chest": [-4, 0, 0]}],
	[1.0, {"arm": [92, 18], "elbow": 8, "far_arm": [92, 18], "far_elbow": 8, "chest": [-2, 0, 0]}],
	[1.35, {"arm": [6, 12], "elbow": 26, "far_arm": [6, 12], "far_elbow": 26, "chest": [0, 0, 0]}]]


## One part of a move: its times, its values, and how fast it changes there.
class Track:
	extends RefCounted
	var times := PackedFloat32Array()
	var values := PackedVector3Array()
	var slopes := PackedVector3Array()

	func add(time: float, value: Vector3) -> void:
		times.append(time)
		values.append(value)

	## Works out the slopes: through every key the curve goes the way that
	## leads from the one before to the one after, and at a turning point it
	## is level, so that nothing swings past its key.
	func smooth() -> void:
		var count := times.size()
		slopes.resize(count)
		for i in range(1, count - 1):
			var before := (values[i] - values[i - 1]) / (times[i] - times[i - 1])
			var after := (values[i + 1] - values[i]) / (times[i + 1] - times[i])
			var slope := Vector3.ZERO
			for axis in 3:
				if before[axis] * after[axis] > 0.0:
					slope[axis] = 2.0 * before[axis] * after[axis] / (before[axis] + after[axis])
			slopes[i] = slope

	func at(time: float) -> Vector3:
		var last := times.size() - 1
		if time <= times[0]:
			return values[0]
		if time >= times[last]:
			return values[last]
		var i := 0
		while time > times[i + 1]:
			i += 1
		var span := times[i + 1] - times[i]
		var u := (time - times[i]) / span
		var u2 := u * u
		var u3 := u2 * u
		return values[i] * (2.0 * u3 - 3.0 * u2 + 1.0) + slopes[i] * ((u3 - 2.0 * u2 + u) * span) \
				+ values[i + 1] * (3.0 * u2 - 2.0 * u3) + slopes[i + 1] * ((u3 - u2) * span)


## The parts of the move, by name. Angles are in radians.
var tracks: Dictionary[StringName, Track] = {}
var begins := 0.0
var ends := 0.0

static var _made: Dictionary[StringName, PlayerMoves] = {}


## The move of that name, for instance &"SHOT". Everybody shares it.
static func named(move: StringName) -> PlayerMoves:
	if not _made.has(move):
		_made[move] = PlayerMoves.new((PlayerMoves as Script).get_script_constant_map()[move])
	return _made[move]


func _init(keys: Array) -> void:
	begins = keys[0][0]
	ends = keys[-1][0]
	for key: Array in keys:
		var parts: Dictionary = key[1]
		for part: String in parts:
			if not tracks.has(part):
				tracks[StringName(part)] = Track.new()
			var value := Vector3.ZERO
			if parts[part] is Array:
				for axis in mini((parts[part] as Array).size(), 3):
					value[axis] = float(parts[part][axis])
			else:
				value.x = float(parts[part])
			if part != "hips" and part != "jump":
				value *= PI / 180.0
			tracks[StringName(part)].add(key[0], value)
	for part in tracks:
		tracks[part].smooth()


func has(part: StringName) -> bool:
	return tracks.has(part)


func at(part: StringName, time: float) -> Vector3:
	return tracks[part].at(time)


## Lays the upper part of the move over a pose, as far as `weight` goes. His
## right side is `side` 1; for a left-footed player it is 0.
func lay_over(pose: PlayerPose, time: float, side: int, weight: float) -> void:
	var mirror := 1.0 if side == 1 else -1.0
	if tracks.has(&"hips"):
		pose.hips += at(&"hips", time) * Vector3(mirror, 1.0, 1.0) * weight
	if tracks.has(&"jump"):
		pose.hips.y += at(&"jump", time).x * weight
	if tracks.has(&"turn"):
		var turn := at(&"turn", time)
		pose.hips_turn = pose.hips_turn.slerp(
				PlayerPose.body(turn.x, turn.y * mirror, turn.z * mirror), weight)
	_lay_chest_and_arms(pose, time, side, weight)


## Lays the legs of the move over a pose.
func lay_legs(pose: PlayerPose, time: float, side: int, weight: float) -> void:
	for which in 2:
		var name_leg := [&"far_leg", &"leg"][which] as StringName
		if not tracks.has(name_leg):
			continue
		var of := side if which == 1 else 1 - side
		var leg := at(name_leg, time)
		pose.leg[of] = pose.leg[of].slerp(
				PlayerPose.leg_turn(of, leg.x, leg.y, leg.z), weight)
		var name_knee := [&"far_knee", &"knee"][which] as StringName
		if tracks.has(name_knee):
			pose.knee[of] = lerpf(pose.knee[of], at(name_knee, time).x, weight)
		var name_foot := [&"far_foot", &"foot"][which] as StringName
		if tracks.has(name_foot):
			pose.foot[of] = pose.foot[of].slerp(
					Quaternion(Vector3.RIGHT, at(name_foot, time).x), weight)


## True if the move says what the leg of that side does.
func moves_leg(of: int, side: int) -> bool:
	return tracks.has(&"leg" if of == side else &"far_leg")


## Makes the whole pose of a move on the ground. `way` is the direction he
## goes down in, as an angle from the way he faces (positive to his left).
func lie(pose: PlayerPose, time: float, side: int, way := 0.0) -> void:
	var mirror := 1.0 if side == 1 else -1.0
	var hips := at(&"hips", time) * Vector3(mirror, 1.0, 1.0)
	pose.hips = Vector3(0.0, hips.y, 0.0) + Basis(Vector3.UP, way) * Vector3(hips.x, 0.0, hips.z)
	var turn := at(&"turn", time)
	pose.hips_turn = Quaternion(Vector3.UP, way) \
			* PlayerPose.body(turn.x, turn.y * mirror, turn.z * mirror) * Quaternion(Vector3.UP, -way)
	pose.chest = Quaternion.IDENTITY
	pose.head = Quaternion.IDENTITY
	pose.hand[0] = Quaternion.IDENTITY
	pose.hand[1] = Quaternion.IDENTITY
	_lay_chest_and_arms(pose, time, side, 1.0)
	lay_legs(pose, time, side, 1.0)


func _lay_chest_and_arms(pose: PlayerPose, time: float, side: int, weight: float) -> void:
	var mirror := 1.0 if side == 1 else -1.0
	if tracks.has(&"chest"):
		var chest := at(&"chest", time)
		pose.chest = pose.chest.slerp(
				PlayerPose.body(chest.x, chest.y * mirror, chest.z * mirror), weight)
	if tracks.has(&"head"):
		var head := at(&"head", time)
		pose.head = pose.head.slerp(
				PlayerPose.body(head.x, head.y * mirror, head.z * mirror), weight)
	for which in 2:
		var of := side if which == 1 else 1 - side
		var name_arm := [&"far_arm", &"arm"][which] as StringName
		if tracks.has(name_arm):
			var arm := at(name_arm, time)
			pose.arm[of] = pose.arm[of].slerp(
					PlayerPose.arm_turn(of, arm.x, arm.y, arm.z), weight)
		var name_elbow := [&"far_elbow", &"elbow"][which] as StringName
		if tracks.has(name_elbow):
			pose.elbow[of] = lerpf(pose.elbow[of], at(name_elbow, time).x, weight)
		var name_wrist := [&"far_wrist", &"wrist"][which] as StringName
		if tracks.has(name_wrist):
			var wrist := at(name_wrist, time)
			pose.hand[of] = pose.hand[of].slerp(Quaternion.from_euler(
					Vector3(wrist.x, wrist.y, wrist.z)), weight)
