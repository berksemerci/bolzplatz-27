# SPDX-License-Identifier: GPL-2.0-or-later
class_name Surface
extends RefCounted
## Physical properties of a playing surface.

## Distance between two bumps, in metres.
const BUMP_SPACING := 0.45

var name := "grass"
## Share of the normal speed a ball keeps after a bounce.
var restitution := 0.6
## Sliding friction between ball and surface.
var friction := 0.6
## A rolling ball decelerates by this value times g.
var rolling_resistance := 0.1
## How far the ground leans at most where it is bumpy, as height per metre. 0
## is a level floor.
var bumps := 0.0
## How well the players stand on it: what is left of how hard they can start,
## stop and turn.
var footing := 1.0
## True for earth, which turns to mud in the rain.
var is_soft := false


## Which way the ground points up at a place. Bumps are where they are: the
## same spot always leans the same way, in every match and on every machine.
func normal_at(p: Vector3) -> Vector3:
	if bumps == 0.0:
		return Vector3.UP
	var x := p.x / BUMP_SPACING
	var z := p.z / BUMP_SPACING
	var column := floori(x)
	var row := floori(z)
	var s := x - column
	var t := z - row
	s = s * s * (3.0 - 2.0 * s)
	t = t * t * (3.0 - 2.0 * t)
	var near := _lean(column, row).lerp(_lean(column + 1, row), s)
	var far := _lean(column, row + 1).lerp(_lean(column + 1, row + 1), s)
	var lean := near.lerp(far, t) * bumps
	return Vector3(lean.x, 1.0, lean.y).normalized()


## Which way a knot of the grid leans, from -1 to 1 both ways.
static func _lean(column: int, row: int) -> Vector2:
	var h := (column * 374761393 + row * 668265263) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	h ^= h >> 16
	return Vector2((h & 0xffff) / 32767.5 - 1.0, (h >> 16) / 32767.5 - 1.0)


static func grass() -> Surface:
	return Surface.new()


## This surface in some weather; in fine weather it is this one. On a wet floor
## the ball skids and runs further, but mud holds it and takes the bounce out
## of it. Snow does both, and more of it.
func in_weather(weather: Weather.Kind) -> Surface:
	if weather == Weather.Kind.CLEAR:
		return self
	var s := Surface.new()
	s.bumps = bumps
	s.is_soft = is_soft
	if weather == Weather.Kind.SNOW:
		s.name = "snow_on_" + name
		s.restitution = restitution * 0.75
		s.friction = friction * 0.7
		s.rolling_resistance = rolling_resistance * 1.45
		s.footing = 0.85
	elif is_soft:
		s.name = "wet_" + name
		s.restitution = restitution * 0.82
		s.friction = friction * 0.8
		s.rolling_resistance = rolling_resistance * 1.25
		s.footing = 0.88
	else:
		s.name = "wet_" + name
		s.restitution = restitution * 0.92
		s.friction = friction * 0.65
		s.rolling_resistance = rolling_resistance * 0.85
		s.footing = 0.92
	return s


## Trodden earth with stones and hollows: harder than grass, and the ball
## does not always go where it was sent.
static func earth() -> Surface:
	var s := Surface.new()
	s.name = "earth"
	s.is_soft = true
	s.restitution = 0.62
	s.friction = 0.6
	s.rolling_resistance = 0.08
	s.bumps = 0.09
	return s


## Earth whose ruts were filled and raked.
static func levelled_earth() -> Surface:
	var s := earth()
	s.name = "levelled_earth"
	s.rolling_resistance = 0.085
	s.bumps = 0.05
	return s


## Earth that was rolled until it is nearly as true as a court.
static func packed_earth() -> Surface:
	var s := earth()
	s.name = "packed_earth"
	s.rolling_resistance = 0.09
	s.bumps = 0.02
	return s


## Asphalt: the ball jumps a little higher and runs a little further.
static func asphalt() -> Surface:
	var s := Surface.new()
	s.name = "asphalt"
	s.restitution = 0.66
	s.friction = 0.58
	s.rolling_resistance = 0.09
	return s


## Old asphalt, mended more than once: the edges of the patches stand up.
static func patched_asphalt() -> Surface:
	var s := asphalt()
	s.name = "patched_asphalt"
	s.bumps = 0.015
	return s
