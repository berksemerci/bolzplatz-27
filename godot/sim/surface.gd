# SPDX-License-Identifier: GPL-2.0-or-later
class_name Surface
extends RefCounted
## Physical properties of a playing surface.

var name := "grass"
## Share of the normal speed a ball keeps after a bounce.
var restitution := 0.6
## Sliding friction between ball and surface.
var friction := 0.6
## A rolling ball decelerates by this value times g.
var rolling_resistance := 0.1


static func grass() -> Surface:
	return Surface.new()


static func wet_grass() -> Surface:
	var s := Surface.new()
	s.name = "wet_grass"
	s.restitution = 0.5
	s.friction = 0.35
	s.rolling_resistance = 0.07
	return s


static func hard_court() -> Surface:
	var s := Surface.new()
	s.name = "hard_court"
	s.restitution = 0.78
	s.friction = 0.5
	s.rolling_resistance = 0.03
	return s
