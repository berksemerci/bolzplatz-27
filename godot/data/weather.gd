# SPDX-License-Identifier: GPL-2.0-or-later
class_name Weather
extends RefCounted
## The weather a match is played in. It changes what is under the ball and
## under the players (see Surface.in_weather) and how everything looks and
## sounds (see WeatherView). When it rains and when it snows says the season
## (see Season.weather_on); every other match has fine weather.

enum Kind { CLEAR, RAIN, SNOW }

const KEYS: PackedStringArray = ["clear", "rain", "snow"]
const NAMES: PackedStringArray = ["Fine", "Rain", "Snow"]
## What a match is called for the time of day it is played at, in the order of
## GroundData.Daytime.
const MATCH_NAMES: PackedStringArray = ["day match", "evening match", "night match"]


## Reads "rain" or "snow"; anything else is fine weather.
static func from_name(text: String) -> Kind:
	return maxi(KEYS.find(text.to_lower()), 0) as Kind


## Weather and time in a few words: "Rain, night match".
static func describe(weather: Kind, time: int) -> String:
	return "%s, %s" % [NAMES[weather], MATCH_NAMES[time]]


## The same as a part of a sentence: "in the evening, in the rain".
static func in_words(weather: Kind, time: int) -> String:
	var words: String = ["by day", "in the evening", "at night"][time]
	return words + ["", ", in the rain", ", in the snow"][weather]
