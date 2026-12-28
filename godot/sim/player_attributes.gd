# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerAttributes
extends RefCounted
## Ratings of a player, each from 0.0 (poor) to 1.0 (excellent).

## The ratings by name, in the order in which they are stored and shown.
const NAMES: Array[StringName] = [
	&"pace", &"acceleration", &"control", &"passing", &"shooting", &"stamina", &"handling"]

var pace := 0.6
var acceleration := 0.6
var control := 0.6
var passing := 0.6
var shooting := 0.6
var stamina := 0.6
## Goalkeepers only: how quickly he reacts, how seldom a shot slips past his
## hands and how hard a shot he can hold.
var handling := 0.6


## Sprint speed in metres per second.
func top_speed() -> float:
	return lerpf(6.85, 8.3, pace)


## Acceleration from a standing start in metres per second squared.
func start_acceleration() -> float:
	return lerpf(6.5, 7.85, acceleration)


## Seconds of sprinting a full stamina bar lasts.
func sprint_seconds() -> float:
	return lerpf(14.0, 32.0, stamina)


## Share of his strength that running at top speed for a whole match would
## cost him. He runs about a third of that.
func match_fatigue() -> float:
	return lerpf(3.25, 0.0, stamina)


## Fastest ball, relative to the player, he can bring under control.
func max_control_speed() -> float:
	return lerpf(11.0, 19.0, control)


## Fastest ball a goalkeeper can hold on to.
func max_catch_speed() -> float:
	return lerpf(13.0, 23.0, handling)


## Time a goalkeeper needs to react to a shot, as a share of what the AI of
## his team gives a middling one.
func save_reaction() -> float:
	return lerpf(1.31, 0.79, handling)


## How easily a shot slips past a goalkeeper's hands: 1 for a middling one.
func save_error() -> float:
	return lerpf(1.62, 0.59, handling)


## Standard deviation of the direction of a pass played standing, in degrees.
func pass_error() -> float:
	return 2.2 * SameMath.exponential(2.0 * (0.6 - passing))


## Standard deviation of the strength of a pass, as a share of it.
func pass_weight_error() -> float:
	return 0.03 * SameMath.exponential(2.0 * (0.6 - passing))


## How firmly he passes: a firm pass gives opponents less time to step in.
func pass_firmness() -> float:
	return lerpf(0.88, 1.08, passing)


## How far his shots stray, compared to SHOT_ERROR_SOFT and SHOT_ERROR_HARD.
func shot_error() -> float:
	return lerpf(1.46, 0.69, shooting)


## How hard he shoots, compared to an average player.
func shot_speed() -> float:
	return lerpf(0.9, 1.1, shooting)


func copy() -> PlayerAttributes:
	var other := PlayerAttributes.new()
	for rating in NAMES:
		other.set(rating, get(rating))
	return other


func to_dict() -> Dictionary:
	var values := {}
	for rating in NAMES:
		values[String(rating)] = snappedf(get(rating), 0.001)
	return values


## Ratings that are missing keep their default; all are kept between 0 and 1.
static func from_dict(values: Dictionary) -> PlayerAttributes:
	var attributes := PlayerAttributes.new()
	for rating in NAMES:
		var key := String(rating)
		if values.has(key):
			attributes.set(rating, clampf(float(values[key]), 0.0, 1.0))
	return attributes
