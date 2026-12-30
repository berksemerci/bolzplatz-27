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
##
## A corner stand joins the two stands beside it. It has an arm along each of
## its sides, which goes on where the stand there ends, an aisle at the end of
## each arm, and the wedge between them, outside the corner of the cage. Only
## the wedge differs with the shape: its rows run on to a right angle or
## around the corner. Both shapes have the same number of seats.

## The camera of a match looks from the south; east is where x grows.
enum Stand { NORTH, EAST, SOUTH, WEST }
enum Kind { STANDING, BENCH, SEAT }
## The corners. One lies between the side of its number, at the end where
## `along` is greatest, and the side after it, at its other end.
enum Quarter { NORTH_EAST, SOUTH_EAST, SOUTH_WEST, NORTH_WEST }
enum Shape { ANGULAR, ROUND }

const SIDE_KEYS: PackedStringArray = ["stand_north", "stand_east", "stand_south", "stand_west"]
const SIDE_NAMES: PackedStringArray = ["North stand", "East stand", "South stand", "West stand"]
const CORNER_KEYS: PackedStringArray = [
	"corner_north_east", "corner_south_east", "corner_south_west", "corner_north_west"]
const TIERS := 3

## People who come and stand there when nothing has been built.
const STANDING := 12
## In groups: the side, how far along it the first one stands, and how many. A
## stand on that side takes their place too.
const STANDING_GROUPS: Array[Array] = [
	[Stand.NORTH, -9.6, 3], [Stand.NORTH, 7.4, 2], [Stand.NORTH, 12.6, 1],
	[Stand.EAST, -6.4, 2], [Stand.WEST, 5.2, 3], [Stand.WEST, -8.0, 1]]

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

## How many seats a row has on the arm of a corner along a touchline and on
## the one behind a goal. They begin where the stand ends; what is left of the
## arm is the aisle.
const LONG_ARM := 14
const SHORT_ARM := 9
## For every tier how many seats its rows have in the wedge, half of them on
## each side of a right angle.
const WEDGE: Array[Array] = [[4, 6], [8, 10], [10, 12, 14]]
## The teams come in through the north-west corner: how wide the way in is,
## measured from the corner of the cage, and how many seats fewer the rows
## under the upper tier have there.
const TUNNEL := Seating.Quarter.NORTH_WEST
const TUNNEL_WIDTH := 2.8
const TUNNEL_SEATS := 2
## How far its floor reaches from the cage.
const TUNNEL_DEPTH := 8.4

## The benches of each step: the side they stand on and how far along it. A
## bench is gone once a stand is built where it was. The one in the north-west
## leaves the way in free.
## Three to a bench of this kind would be mean: six fit.
const BENCHES: Array[Array] = [
	[[Stand.NORTH, -2.3], [Stand.NORTH, 2.3]],
	[[Stand.SOUTH, -2.3], [Stand.SOUTH, 2.3]],
	[[Stand.NORTH, -15.4], [Stand.NORTH, 20.4], [Stand.SOUTH, -20.4], [Stand.SOUTH, 20.4]]]
const BENCH_BACK := 0.95
const BENCH_SEATS := 6
const BENCH_WIDTH := 3.6

## Where the kiosk stands, its hatch towards the pitch, and the room it has:
## half its width, its depth and its height.
const KIOSK := Vector3(-18.6, 0.0, 4.2)
const KIOSK_SIZE := Vector3(2.4, 2.9, 2.8)
## Once there is a stand in the corner where it was, the kiosk stands behind
## that corner, beside the way in: where, and the turn of its hatch, which looks
## west from there.
const KIOSK_BEHIND := Vector3(-16.6, 0.0, -23.0)
const KIOSK_TURN := -PI / 2.0
## The yard in front of it: how wide it is and how far it reaches.
const YARD := Vector2(5.6, 3.8)
## Where the vendors with their trays stand then, along the north side: as
## many of them as the kiosk has steps. They look at the people.
const VENDORS: Array[float] = [3.4, -16.4, 17.6]
const VENDOR_BACK := 0.62
## How many steps a round wall is made of.
const WEDGE_STEPS := 5
## Where the middles of the advertising boards are. They lean against the
## enclosure on the far side, inside it.
const ADVERTS: Array[float] = [-4.4, 4.4, -13.2, 13.2]
const ADVERT_SIZE := Vector2(6.0, 0.9)
## The corners of the cage in the order in which they get a floodlight. The
## first two stand across from each other, the very first where the camera of a
## match sees it.
const MASTS: Array[Quarter] = [
	Quarter.NORTH_EAST, Quarter.SOUTH_WEST, Quarter.NORTH_WEST, Quarter.SOUTH_EAST]
## How far a mast is from the corner of the cage, along and across, and how
## high the lamps hang at each step of the lights.
const MAST_OUT := 0.7
const LAMP_HEIGHTS: Array[float] = [0.0, 8.6, 8.6, 8.6, 8.6, 10.6, 13.5]
const MAST_WIDTH := 0.35
## The scoreboard is on the north side: how far along, where a post of the cage
## seldom stands before a figure in the picture of a match, and for each of its
## steps how large the board is.
const SCOREBOARD_ALONG := 11.4
const SCOREBOARD_SIZES: Array[Vector2] = [
	Vector2.ZERO, Vector2(1.7, 1.1), Vector2(3.0, 1.3), Vector2(4.4, 1.5)]
## How far back and how high its lower edge is, for each number of tiers of the
## north stand: on legs behind the last row, or on the front of the upper tier.
const SCOREBOARD_PLACES: Array[Vector2] = [
	Vector2(1.6, 2.3), Vector2(3.9, 3.0), Vector2(5.5, 3.6), Vector2(3.55, 3.25)]
## A chalkboard with no stand behind it is low enough to write on.
const CHALKBOARD_PLACE := Vector2(1.25, 0.95)

## Who watches from where: the kind of place, the side it is on, its tier (0
## for a place that is not in a stand) and where, looking along positive z of
## `at`, whose origin is the floor under the feet of who stands and the point
## under the middle of a seat, on its floor.
class Place:
	extends RefCounted
	var kind := Kind.STANDING
	var side := Stand.NORTH
	var tier := 0
	## The Quarter it is in, or -1. The wedge of a corner counts to the north or
	## the south side.
	var corner := -1
	## How far it is from the cage.
	var back := 0.0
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


## The two sides a corner lies between, the one that ends there first.
static func sides_of(corner: Quarter) -> Array[Stand]:
	return [corner as int as Stand, (corner + 1) % 4 as Stand]


## How many tiers the stand in a corner has: never more than those beside it,
## which hold it.
static func corner_tiers(ground: GroundData, corner: Quarter) -> int:
	if not is_open(ground):
		return 0
	var sides := sides_of(corner)
	return mini(int(ground.get(CORNER_KEYS[corner])),
			mini(tiers(ground, sides[0]), tiers(ground, sides[1])))


## Half the length of a side of the cage.
static func half_side(side: Stand) -> float:
	var pitch := Pitch.new()
	return (pitch.half_length if side == Stand.NORTH or side == Stand.SOUTH else pitch.half_width) \
			+ pitch.run_off + Pitch.FENCE_THICKNESS


## Half the length of the stand on a side.
static func half_stand(side: Stand) -> float:
	return BLOCK_WIDTH * 0.5 * blocks(side).size()


## True if a row of this tier makes way for the teams on this arm of a corner.
static func has_tunnel(corner: Quarter, side: Stand) -> bool:
	return corner == TUNNEL and side == Stand.NORTH


## Where the seats of a row are on the arm a corner has along `side`.
static func arm_seats(corner: Quarter, side: Stand, tier: int) -> PackedFloat32Array:
	var count := LONG_ARM if side == Stand.NORTH or side == Stand.SOUTH else SHORT_ARM
	if has_tunnel(corner, side) and tier < TIERS:
		count -= TUNNEL_SEATS
	var end := 1.0 if side == sides_of(corner)[0] else -1.0
	var found := PackedFloat32Array()
	for i in count:
		found.append(end * (half_stand(side) + (i + 0.5) * SEAT_WIDTH))
	return found


## The corner of the cage, in the frame of the first side of a corner: along
## goes on past the end of the side, back away from the pitch.
static func corner_frame(corner: Quarter) -> Transform3D:
	var side := sides_of(corner)[0]
	return side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(half_side(side), 0.0, 0.0))


## Where the seats of a row are in the wedge of a corner, in `corner_frame`.
static func wedge_seats(shape: Shape, tier: int, row: int) -> Array[Transform3D]:
	var count: int = WEDGE[tier - 1][row]
	var line: Vector2 = ROWS[tier - 1][row]
	var found: Array[Transform3D] = []
	for i in count:
		if shape == Shape.ROUND:
			var turn := PI * 0.5 * (i + 0.5) / count
			found.append(Transform3D(Basis(Vector3.UP, -turn),
					Vector3(line.x * sin(turn), line.y, -line.x * cos(turn))))
		elif i < count / 2:
			found.append(Transform3D(Basis.IDENTITY,
					Vector3((i + 0.5) * SEAT_WIDTH, line.y, -line.x)))
		else:
			found.append(Transform3D(Basis(Vector3.UP, -PI * 0.5),
					Vector3(line.x, line.y, -(count - i - 0.5) * SEAT_WIDTH)))
	return found


## The benches of a step that still stand: their sides and how far along.
static func benches(ground: GroundData, step: int) -> Array[Array]:
	var found: Array[Array] = []
	if step > ground.side_benches or not is_open(ground):
		return found
	for bench: Array in BENCHES[step - 1]:
		var side: Stand = bench[0]
		var along: float = bench[1]
		var here := tiers(ground, side)
		if absf(along) > half_stand(side):
			here = corner_tiers(ground, (side if along > 0.0 else (side + 3) % 4) as Quarter)
		if here == 0:
			found.append(bench)
	return found


## True if the stand in the corner has moved the kiosk behind the stands.
static func is_kiosk_behind(ground: GroundData) -> bool:
	return corner_tiers(ground, Quarter.NORTH_WEST) > 0


## Where the kiosk stands, its hatch along positive z.
static func kiosk_place(ground: GroundData) -> Transform3D:
	if is_kiosk_behind(ground):
		return Transform3D(Basis(Vector3.UP, KIOSK_TURN), KIOSK_BEHIND)
	return side_frame(Stand.NORTH) * Transform3D(Basis.IDENTITY, Vector3(KIOSK.x, 0.0, -KIOSK.z))


## The floors laid around the pitch, x and z: that of the way in and the yard
## of the kiosk behind the stands.
static func floors(ground: GroundData) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if corner_tiers(ground, TUNNEL) > 0:
		var pitch_edge := -half_side(Stand.WEST)
		found.append(Rect2(-half_side(Stand.NORTH), pitch_edge - TUNNEL_DEPTH, TUNNEL_WIDTH,
				TUNNEL_DEPTH))
		found.append(Rect2(KIOSK_BEHIND.x - YARD.y, KIOSK_BEHIND.z - YARD.x * 0.5, YARD.y + 1.5,
				YARD.x))
	return found


## Where the floodlight masts stand, looking at the middle of the pitch along
## positive z.
static func masts(ground: GroundData) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	if not is_open(ground):
		return found
	for i in mini(ground.lights, MASTS.size()):
		var foot := corner_frame(MASTS[i]) * Vector3(MAST_OUT, 0.0, -MAST_OUT)
		found.append(Transform3D(Basis.looking_at(foot, Vector3.UP), foot))
	return found


## Where the scoreboard is: the middle of its lower edge, looking along
## positive z.
static func scoreboard_place(ground: GroundData) -> Transform3D:
	var reached := tiers(ground, Stand.NORTH)
	var where := SCOREBOARD_PLACES[reached]
	if ground.scoreboard == 1 and reached == 0:
		where = CHALKBOARD_PLACE
	return side_frame(Stand.NORTH) * Transform3D(Basis.IDENTITY,
			Vector3(SCOREBOARD_ALONG, where.y, -where.x))


## True if the scoreboard stands on legs. It hangs on an upper tier.
static func has_scoreboard_legs(ground: GroundData) -> bool:
	return tiers(ground, Stand.NORTH) < TIERS


## Where the vendors stand, looking along positive z.
static func vendors(ground: GroundData) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	if corner_tiers(ground, Quarter.NORTH_WEST) > 0:
		for i in mini(ground.kiosk, VENDORS.size()):
			found.append(side_frame(Stand.NORTH) * Transform3D(Basis(Vector3.UP, PI),
					Vector3(VENDORS[i], 0.0, -VENDOR_BACK)))
	return found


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
	return ground.side_benches > 0 or ground.kiosk > 0 or ground.lights > 0 \
			or ground.scoreboard > 0


## How many people one more tier on this side has room for.
static func tier_seats(side: Stand, tier: int) -> int:
	return blocks(side).size() * (ROWS[tier - 1] as Array).size() * ROW_SEATS


## The same for a tier in a corner.
static func corner_seats(corner: Quarter, tier: int) -> int:
	var count := 0
	for row in (ROWS[tier - 1] as Array).size():
		for side in sides_of(corner):
			count += arm_seats(corner, side, tier).size()
		count += WEDGE[tier - 1][row] as int
	return count


## How many people can watch at this ground.
static func capacity(ground: GroundData) -> int:
	if not is_open(ground):
		return 0
	var count := 0
	for group in STANDING_GROUPS:
		if tiers(ground, group[0]) == 0:
			count += group[2]
	for step in range(1, ground.side_benches + 1):
		count += benches(ground, step).size() * BENCH_SEATS
	for side: Stand in Stand.values():
		for tier in range(1, tiers(ground, side) + 1):
			count += tier_seats(side, tier)
	for corner: Quarter in Quarter.values():
		for tier in range(1, corner_tiers(ground, corner) + 1):
			count += corner_seats(corner, tier)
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
	_stand_along(ground, rng, found, wish)
	for step in range(1, ground.side_benches + 1):
		for bench: Array in benches(ground, step):
			for seat in BENCH_SEATS:
				var along: float = bench[1] + (seat - (BENCH_SEATS - 1) * 0.5) * SEAT_WIDTH
				_add(found, Kind.BENCH, bench[0], 0, Vector3(along, 0.0, BENCH_BACK))
				wish.append(rng.randf() * 0.5)
	for side: Stand in Stand.values():
		for tier in range(1, tiers(ground, side) + 1):
			for block in blocks(side):
				_fill_block(rng, side, tier, block, found, wish)
	for corner: Quarter in Quarter.values():
		for tier in range(1, corner_tiers(ground, corner) + 1):
			_fill_corner(rng, corner, ground.corner_shape, tier, found, wish)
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
		var half := half_stand(side)
		for body in _bodies(reached):
			found.append(_box(side, -half, half, body.x, body.y, body.z, body.w))
	for corner: Quarter in Quarter.values():
		_wall_corner(corner, ground.corner_shape, corner_tiers(ground, corner), found)
	for step in range(1, ground.side_benches + 1):
		for bench: Array in benches(ground, step):
			found.append(_box(bench[0], bench[1] - BENCH_WIDTH * 0.5, bench[1] + BENCH_WIDTH * 0.5,
					0.0, SEAT_HEIGHT, BENCH_BACK - 0.2, BENCH_BACK + 0.2))
	if ground.kiosk > 0:
		found.append(kiosk_place(ground) * AABB(
				Vector3(-KIOSK_SIZE.x, 0.0, -KIOSK_SIZE.z * 0.5),
				Vector3(KIOSK_SIZE.x * 2.0, KIOSK_SIZE.y, KIOSK_SIZE.z)))
	for mast in masts(ground):
		found.append(AABB(mast.origin - Vector3(MAST_WIDTH * 0.5, 0.0, MAST_WIDTH * 0.5),
				Vector3(MAST_WIDTH, LAMP_HEIGHTS[ground.lights], MAST_WIDTH)))
	if ground.scoreboard > 0:
		var size := SCOREBOARD_SIZES[ground.scoreboard]
		found.append(scoreboard_place(ground) * AABB(Vector3(-size.x * 0.5, 0.0, -0.1),
				Vector3(size.x, size.y, 0.2)))
	return found


## What a stand with so many tiers is to the ball: for each body from which
## height to which, and from how far back to how far.
static func _bodies(reached: int) -> Array[Vector4]:
	var found: Array[Vector4] = []
	if reached >= 1:
		found.append(Vector4(0.0, 0.8, 1.5, 3.2))
	if reached >= 2:
		found.append(Vector4(0.0, 1.7, 3.2, 4.9))
	if reached >= 3:
		found.append(Vector4(3.7, 5.0, 3.9, STAND_DEPTH))
		found.append(Vector4(0.0, ROOF, STAND_DEPTH - 0.2, STAND_DEPTH))
	return found


## The arms of a corner stand and its wedge. There are no round walls, so a
## round wedge is a few steps.
static func _wall_corner(corner: Quarter, shape: Shape, reached: int, found: Array[AABB]) -> void:
	var sides := sides_of(corner)
	var frame := corner_frame(corner)
	for body in _bodies(reached):
		for side in sides:
			var end := 1.0 if side == sides[0] else -1.0
			var far := half_side(side)
			# The way in is open up to the deck.
			if has_tunnel(corner, side) and body.x < 1.0:
				far -= TUNNEL_WIDTH
			var from := end * half_stand(side)
			found.append(_box(side, minf(from, end * far), maxf(from, end * far),
					body.x, body.y, body.z, body.w))
		if shape == Shape.ANGULAR:
			found.append(_wedge_box(frame, 0.0, body.w, body, body.z, body.w))
			found.append(_wedge_box(frame, body.z, body.w, body, 0.0, body.z))
			continue
		var step := body.w / WEDGE_STEPS
		for i in WEDGE_STEPS:
			var near := sqrt(maxf(body.z * body.z - step * step * i * i, 0.0))
			var out := step * (i + 0.5)
			found.append(_wedge_box(frame, step * i, step * (i + 1), body, near,
					sqrt(body.w * body.w - out * out)))


## A box in the wedge of a corner: from and to along, the height of `body`,
## from and to back.
static func _wedge_box(frame: Transform3D, left: float, right: float, body: Vector4,
		near: float, far: float) -> AABB:
	return frame * AABB(Vector3(left, body.x, -far),
			Vector3(right - left, body.y - body.x, far - near))


## Those who stand: in small groups along the far side and behind the goals,
## none of them where a bench will be.
static func _stand_along(ground: GroundData, rng: RandomNumberGenerator, found: Array[Place],
		wish: Array[float]) -> void:
	for group in STANDING_GROUPS:
		if tiers(ground, group[0]) > 0:
			continue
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


## The arms first, then the wedge. The middle of a stand is the better place,
## so that corners fill after it.
static func _fill_corner(rng: RandomNumberGenerator, corner: Quarter, shape: Shape, tier: int,
		found: Array[Place], wish: Array[float]) -> void:
	var frame := corner_frame(corner)
	var sides := sides_of(corner)
	for row in (ROWS[tier - 1] as Array).size():
		var line: Vector2 = ROWS[tier - 1][row]
		for side in sides:
			for along in arm_seats(corner, side, tier):
				_add(found, Kind.SEAT, side, tier, Vector3(along, line.y, line.x)).corner = corner
				wish.append(rng.randf() + 0.3)
		for seat in wedge_seats(shape, tier, row):
			var place := Place.new()
			place.kind = Kind.SEAT
			place.side = sides[0] if sides[0] in [Stand.NORTH, Stand.SOUTH] else sides[1]
			place.tier = tier
			place.corner = corner
			place.back = line.x
			place.at = frame * seat
			found.append(place)
			wish.append(rng.randf() + 0.35)


## `where` is along, up and back.
static func _add(found: Array[Place], kind: Kind, side: Stand, tier: int,
		where: Vector3) -> Place:
	var place := Place.new()
	place.kind = kind
	place.side = side
	place.tier = tier
	place.back = where.z
	place.at = side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(where.x, where.y, -where.z))
	found.append(place)
	return place


static func _box(side: Stand, left: float, right: float, low: float, high: float, near: float,
		far: float) -> AABB:
	var a := point(side, left, low, near)
	return AABB(a, Vector3.ZERO).expand(point(side, right, high, far))
