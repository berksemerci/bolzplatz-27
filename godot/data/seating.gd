# SPDX-License-Identifier: GPL-2.0-or-later
class_name Seating
extends RefCounted
## Where people watch a match at an empty lot that has been built up: who
## stands along the lines, the benches, and a stand on each side of the pitch
## in up to three tiers. What is built, who sits there and what stops the ball
## all follow these numbers, and so does blender/stands/plan.py.
##
## Everything is measured from the edge of the cage, in the middle of a side,
## by somebody who looks at the pitch: `along` to the right, `up`, and `back`
## away from the pitch. `side_frame` turns that into the axes of the game,
## where people look along positive z.
##
## A stand is made of blocks: one behind each goal, two along each touchline.
## A block has rows of twenty seats, ten on each side of an aisle.

## The camera of a match looks from the south; east is where x grows.
enum Stand { NORTH, EAST, SOUTH, WEST }
enum Kind { STANDING, BENCH, SEAT }

const SIDE_KEYS: PackedStringArray = ["stand_north", "stand_east", "stand_south", "stand_west"]
const SIDE_NAMES: PackedStringArray = ["North stand", "East stand", "South stand", "West stand"]
const TIERS := 3

## People who come and stand there when nothing has been built.
const STANDING := 12

## A block: how wide it is, its aisle, and the width of a seat.
const BLOCK_WIDTH := 13.2
const AISLE := 1.2
const SEAT_WIDTH := 0.6
const ROW_SEATS := 20
## For every tier its rows: how far back the seats are and how high the floor
## under the feet is.
const ROWS: Array[Array] = [
	[Vector2(1.9, 0.35), Vector2(2.75, 0.75)],
	[Vector2(3.6, 1.2), Vector2(4.45, 1.65)],
	[Vector2(4.3, 4.0), Vector2(5.15, 4.5), Vector2(6.0, 5.0)]]
## How deep a row is, and how high a seat is above its floor.
const ROW_DEPTH := 0.85
const SEAT_HEIGHT := 0.44
## Where the back wall of a stand with three tiers is, and how high its roof.
const STAND_DEPTH := 6.6
const ROOF := 7.6

## The benches of each step: the side they stand on and how far along it.
## Three to a bench of this kind would be mean: six fit.
const BENCHES: Array[Array] = [
	[[Stand.NORTH, -2.3], [Stand.NORTH, 2.3]],
	[[Stand.SOUTH, -2.3], [Stand.SOUTH, 2.3]],
	[[Stand.NORTH, -20.4], [Stand.NORTH, 20.4], [Stand.SOUTH, -20.4], [Stand.SOUTH, 20.4]]]
const BENCH_BACK := 0.95
const BENCH_SEATS := 6
const BENCH_WIDTH := 3.6

## Where the kiosk stands, its hatch towards the pitch, and the room it has:
## half its width, its depth and its height.
const KIOSK := Vector3(-18.6, 0.0, 4.2)
const KIOSK_SIZE := Vector3(2.4, 2.9, 2.8)
## Where the middles of the advertising boards are. They lean against the
## enclosure on the far side, inside it.
const ADVERTS: Array[float] = [-4.4, 4.4, -13.2, 13.2]
const ADVERT_SIZE := Vector2(6.0, 0.9)

## Who watches from where: the kind of place, the side it is on, its tier (0
## for a place that is not in a stand) and where, looking along positive z of
## `at`, whose origin is the floor under the feet of who stands and the point
## under the middle of a seat, on its floor.
class Place:
	extends RefCounted
	var kind := Kind.STANDING
	var side := Stand.NORTH
	var tier := 0
	var at := Transform3D.IDENTITY


## From the frame of a side to the axes of the game, for a cage of the usual
## size.
static func side_frame(side: Stand) -> Transform3D:
	var pitch := Pitch.new()
	var ends := pitch.half_length + pitch.run_off + Pitch.FENCE_THICKNESS
	var sides := pitch.half_width + pitch.run_off + Pitch.FENCE_THICKNESS
	match side:
		Stand.EAST:
			return Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(ends, 0.0, 0.0))
		Stand.SOUTH:
			return Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, sides))
		Stand.WEST:
			return Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-ends, 0.0, 0.0))
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -sides))


## A point of a side in the axes of the game.
static func point(side: Stand, along: float, up: float, back: float) -> Vector3:
	return side_frame(side) * Vector3(along, up, -back)


## The middles of the blocks of a stand, along its side.
static func blocks(side: Stand) -> Array[float]:
	if side == Stand.EAST or side == Stand.WEST:
		return [0.0]
	return [-BLOCK_WIDTH * 0.5, BLOCK_WIDTH * 0.5]


## How many tiers the stand on a side of this ground has.
static func tiers(ground: GroundData, side: Stand) -> int:
	return int(ground.get(SIDE_KEYS[side])) if is_open(ground) else 0


## True if there is room around the pitch to build anything of this.
static func is_open(ground: GroundData) -> bool:
	return ground.setting == GroundData.Setting.LOT


## True if anything has been built around the pitch.
static func is_built_up(ground: GroundData) -> bool:
	if not is_open(ground):
		return false
	for key in SIDE_KEYS:
		if int(ground.get(key)) > 0:
			return true
	return ground.side_benches > 0 or ground.kiosk > 0


## How many people one more tier on this side has room for.
static func tier_seats(side: Stand, tier: int) -> int:
	return blocks(side).size() * (ROWS[tier - 1] as Array).size() * ROW_SEATS


static func bench_seats(step: int) -> int:
	return (BENCHES[step - 1] as Array).size() * BENCH_SEATS


## How many people can watch at this ground.
static func capacity(ground: GroundData) -> int:
	if not is_open(ground):
		return 0
	var count := STANDING
	for step in range(1, ground.side_benches + 1):
		count += bench_seats(step)
	for side: Stand in Stand.values():
		for tier in range(1, tiers(ground, side) + 1):
			count += tier_seats(side, tier)
	return count


## Every place there is to watch from, in the order in which they fill: the
## same way every time, the good ones rather early, here and there a gap.
static func places(ground: GroundData) -> Array[Place]:
	var found: Array[Place] = []
	if not is_open(ground):
		return found
	var rng := RandomNumberGenerator.new()
	rng.seed = ground.details
	var wish: Array[float] = []
	_stand_along(rng, found, wish)
	for step in range(1, ground.side_benches + 1):
		for bench: Array in BENCHES[step - 1]:
			for seat in BENCH_SEATS:
				var along: float = bench[1] + (seat - (BENCH_SEATS - 1) * 0.5) * SEAT_WIDTH
				_add(found, Kind.BENCH, bench[0], 0, Vector3(along, 0.0, BENCH_BACK))
				wish.append(rng.randf() * 0.5)
	for side: Stand in Stand.values():
		for tier in range(1, tiers(ground, side) + 1):
			for block in blocks(side):
				_fill_block(rng, side, tier, block, found, wish)
	var order: Array = range(found.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return wish[a] < wish[b] or (wish[a] == wish[b] and a < b))
	var sorted: Array[Place] = []
	for i: int in order:
		sorted.append(found[i])
	return sorted


## How far along its block a seat of a row is, counted from the left.
static func seat_along(seat: int) -> float:
	var half := AISLE * 0.5 if seat >= ROW_SEATS / 2 else -AISLE * 0.5
	return (seat - (ROW_SEATS - 1) * 0.5) * SEAT_WIDTH + half


## What all this takes up, for the ball to bounce off.
static func walls(ground: GroundData) -> Array[AABB]:
	var found: Array[AABB] = []
	if not is_open(ground):
		return found
	for side: Stand in Stand.values():
		var reached := tiers(ground, side)
		var half := BLOCK_WIDTH * 0.5 * blocks(side).size()
		if reached >= 1:
			found.append(_box(side, -half, half, 0.0, 0.8, 1.5, 3.2))
		if reached >= 2:
			found.append(_box(side, -half, half, 0.0, 1.7, 3.2, 4.9))
		if reached >= 3:
			found.append(_box(side, -half, half, 3.7, 5.0, 3.9, STAND_DEPTH))
			found.append(_box(side, -half, half, 0.0, ROOF, STAND_DEPTH - 0.2, STAND_DEPTH))
	for step in range(1, ground.side_benches + 1):
		for bench: Array in BENCHES[step - 1]:
			found.append(_box(bench[0], bench[1] - BENCH_WIDTH * 0.5, bench[1] + BENCH_WIDTH * 0.5,
					0.0, SEAT_HEIGHT, BENCH_BACK - 0.2, BENCH_BACK + 0.2))
	if ground.kiosk > 0:
		found.append(_box(Stand.NORTH, KIOSK.x - KIOSK_SIZE.x, KIOSK.x + KIOSK_SIZE.x, 0.0,
				KIOSK_SIZE.y, KIOSK.z - KIOSK_SIZE.z * 0.5, KIOSK.z + KIOSK_SIZE.z * 0.5))
	return found


## Those who stand: in small groups along the far side and behind the goals,
## none of them where a bench will be.
static func _stand_along(rng: RandomNumberGenerator, found: Array[Place],
		wish: Array[float]) -> void:
	var groups: Array[Array] = [[Stand.NORTH, -9.6, 3], [Stand.NORTH, 7.4, 2], [Stand.NORTH, 12.6, 1],
			[Stand.EAST, -6.4, 2], [Stand.WEST, 5.2, 3], [Stand.WEST, -8.0, 1]]
	for group: Array in groups:
		for i: int in group[2]:
			var along: float = group[1] + i * 0.74 + rng.randf_range(-0.12, 0.12)
			var place := _add(found, Kind.STANDING, group[0], 0,
					Vector3(along, 0.0, 0.75 + rng.randf_range(0.0, 0.3)))
			place.at = place.at * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)),
					Vector3.ZERO)
			wish.append(-1.0 + rng.randf())


static func _fill_block(rng: RandomNumberGenerator, side: Stand, tier: int, block: float,
		found: Array[Place], wish: Array[float]) -> void:
	for row: Vector2 in ROWS[tier - 1]:
		for seat in ROW_SEATS:
			var along := seat_along(seat)
			_add(found, Kind.SEAT, side, tier, Vector3(block + along, row.y, row.x))
			wish.append(rng.randf() + 0.25 * absf(block + along) / BLOCK_WIDTH)


## `where` is along, up and back.
static func _add(found: Array[Place], kind: Kind, side: Stand, tier: int,
		where: Vector3) -> Place:
	var place := Place.new()
	place.kind = kind
	place.side = side
	place.tier = tier
	place.at = side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(where.x, where.y, -where.z))
	found.append(place)
	return place


static func _box(side: Stand, left: float, right: float, low: float, high: float, near: float,
		far: float) -> AABB:
	var a := point(side, left, low, near)
	return AABB(a, Vector3.ZERO).expand(point(side, right, high, far))
