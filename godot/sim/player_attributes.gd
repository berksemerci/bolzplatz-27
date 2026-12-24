# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerAttributes
extends RefCounted
## Ratings of a player, each from 0.0 (poor) to 1.0 (excellent).

var pace := 0.6
var acceleration := 0.6
var control := 0.6
var passing := 0.6
var shooting := 0.6
var stamina := 0.6
## Goalkeepers only: catching and reach.
var handling := 0.6


## Sprint speed in metres per second.
func top_speed() -> float:
	return lerpf(6.4, 8.6, pace)


## Acceleration from a standing start in metres per second squared.
func start_acceleration() -> float:
	return lerpf(5.5, 8.5, acceleration)


## Seconds of sprinting a full stamina bar lasts.
func sprint_seconds() -> float:
	return lerpf(14.0, 32.0, stamina)


## Fastest ball, relative to the player, he can bring under control.
func max_control_speed() -> float:
	return lerpf(11.0, 19.0, control)


## Fastest ball a goalkeeper can hold on to.
func max_catch_speed() -> float:
	return lerpf(13.0, 23.0, handling)
