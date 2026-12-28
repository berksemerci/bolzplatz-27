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


## Trodden earth with stones and hollows: harder than grass, and the ball
## does not always go where it was sent.
static func earth() -> Surface:
	var s := Surface.new()
	s.name = "earth"
	s.restitution = 0.62
	s.friction = 0.6
	s.rolling_resistance = 0.08
	s.bumps = 0.09
	return s
