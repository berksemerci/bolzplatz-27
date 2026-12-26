# SPDX-License-Identifier: GPL-2.0-or-later
class_name Landmarks
extends RefCounted
## The one tall thing a ground can have behind its houses: chimneys, a gas
## holder, a windmill, a crane, a water tower or a clock tower. Each is 20 to
## 40 m tall, takes its brickwork and plaster from the houses of the ground
## and its paint from the ground's paint, and has lamps or lit glass so that
## it is there at night.

## How wide each landmark is where it has all the room it wants, in the order
## of GroundData.Landmark.
const WIDTHS: Array[float] = [0.0, 18.0, 19.0, 18.0, 18.0, 12.6, 8.6]
const BRICK := Color(0.6, 0.35, 0.27)
const SOOT := Color(0.17, 0.16, 0.16)
const STEEL := Color(0.3, 0.33, 0.35)
const CLOTH := Color(0.93, 0.9, 0.82)
const HAZARD := Color(0.92, 0.74, 0.2)


## Builds the landmark of `view.place`, if it has one, with its foot at `at`.
## It may be as wide as `room` metres along x and z.
static func build(view: StadiumView, at: Vector3, room := 18.0) -> void:
	var kind := int(view.place.landmark)
	if kind <= GroundData.Landmark.NONE or kind >= WIDTHS.size():
		return
	var builder := view.house_builder
	var saved := builder.transform
	# With less room than it wants a landmark is as tall, but narrower.
	var squeeze := clampf(room / WIDTHS[kind], 0.3, 1.0)
	var base := Transform3D(Basis.from_scale(Vector3(squeeze, 1.0, squeeze)), at)
	builder.transform = base
	match kind:
		GroundData.Landmark.CHIMNEYS:
			_chimneys(view, base)
		GroundData.Landmark.GAS_HOLDER:
			_gas_holder(view, base)
		GroundData.Landmark.WINDMILL:
			_windmill(view, base)
		GroundData.Landmark.CRANE:
			_crane(view, base)
		GroundData.Landmark.WATER_TOWER:
			_water_tower(view, base)
		GroundData.Landmark.CLOCK_TOWER:
			_clock_tower(view, base)
	builder.transform = saved
	builder.mark = 1.0


# --- chimneys ------------------------------------------------------------------------

## Two or three brick chimneys behind the boiler house they belong to.
static func _chimneys(view: StadiumView, base: Transform3D) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var spots: Array[Vector3] = [Vector3(-5.3, 0.0, -4.2), Vector3(6.0, 0.0, -4.9),
			Vector3(0.9, 0.0, -2.4)]
	var heights: Array[float] = [38.0, 25.0, 31.0]
	var count := 2 if rng.randf() < 0.3 else 3
	for i in count:
		builder.transform = base * Transform3D(Basis.IDENTITY, spots[i])
		_chimney(view, heights[i] * rng.randf_range(0.95, 1.04), _masonry(view, i + 2))
	builder.transform = base

	var wall := _masonry(view, 1)
	var stone := wall.lightened(0.3)
	builder.box_between(Vector3(-8.6, 0.0, 0.9), Vector3(8.6, 6.2, 8.3), wall)
	builder.box_between(Vector3(-8.7, 0.0, 0.8), Vector3(8.7, 0.9, 8.4), wall.darkened(0.25))
	builder.box_between(Vector3(-8.8, 6.2, 0.7), Vector3(8.8, 6.55, 8.5), stone)
	# A pitched roof with a row of lit glass along its ridge.
	var eaves := 6.55
	var ridge := 9.1
	var roof := StadiumView.ROOF
	builder.quad(Vector3(-8.8, eaves, 8.5), Vector3(8.8, eaves, 8.5), Vector3(8.8, ridge, 4.6),
			Vector3(-8.8, ridge, 4.6), roof)
	builder.quad(Vector3(8.8, eaves, 0.7), Vector3(-8.8, eaves, 0.7), Vector3(-8.8, ridge, 4.6),
			Vector3(8.8, ridge, 4.6), roof.darkened(0.12))
	builder.triangle(Vector3(8.8, eaves, 8.5), Vector3(8.8, eaves, 0.7), Vector3(8.8, ridge, 4.6),
			wall)
	builder.triangle(Vector3(-8.8, eaves, 0.7), Vector3(-8.8, eaves, 8.5),
			Vector3(-8.8, ridge, 4.6), wall)
	builder.box_between(Vector3(-6.0, ridge - 0.5, 3.9), Vector3(6.0, ridge + 0.7, 5.3),
			StadiumView.METAL, roof)
	for i in 6:
		var x := -5.0 + i * 2.0
		_pane(view, Vector3(x, ridge + 0.1, 5.32), Vector2(1.5, 0.8), true)
	# Tall windows along the front and a gate in the ground's paint.
	for i in 6:
		var x := -7.1 + i * 2.5
		if i == 4:
			x += 1.2
			builder.box(Vector3(x, 2.1, 8.3), Vector3(4.0, 4.2, 0.3), stone)
			builder.box(Vector3(x, 1.9, 8.36), Vector3(3.4, 3.8, 0.3), view.place.accent)
			_lamp(builder, Vector3(x, 4.7, 8.6))
		elif i < 4:
			_window(view, Vector3(x, 3.3, 8.3), Vector2(1.3, 3.2), stone, rng.randf() < 0.75)
	for turn: float in [PI * 0.5, -PI * 0.5]:
		builder.transform = _turned(base, turn)
		_window(view, Vector3(-4.6 * signf(turn), 3.3, 8.6), Vector2(1.6, 3.2), stone, true)
	builder.transform = base


## One chimney at the transform of the houses: a round shaft on a plinth that
## narrows towards a rim black with soot, with hoops and bands of paint.
static func _chimney(view: StadiumView, height: float, colour: Color) -> void:
	var builder := view.house_builder
	var foot := height * 0.05 + 0.6
	var top := foot * 0.56
	var stone := colour.lightened(0.32)
	var paint := view.place.accent
	var rings: Array[MeshBuilder.Ring] = [
		_ring(0.0, foot + 0.6, colour.darkened(0.25)), _ring(2.5, foot + 0.6, stone),
		_ring(2.9, foot + 0.6, stone), _ring(3.0, foot, colour)]
	for share: float in [0.3, 0.54]:
		var from := height * share
		_band(rings, from, from + 0.5, _taper(from, 3.0, height, foot, top),
				_taper(from + 0.5, 3.0, height, foot, top), 0.1, stone, colour)
	# Bands of paint below the crown.
	var painted := height * 0.74
	var band := (height - 2.4 - painted) / 3.0
	for i in 4:
		var y := painted + band * i
		var shade := colour.darkened(0.15)
		if i < 3:
			shade = paint if i % 2 == 0 else StadiumView.FRAME
		rings.append(_ring(y, _taper(y, 3.0, height, foot, top), shade))
	rings.append(_ring(height - 1.9, _taper(height - 1.9, 3.0, height, foot, top),
			colour.darkened(0.35)))
	rings.append(_ring(height - 0.9, top + 0.4, SOOT))
	rings.append(_ring(height, top + 0.4, SOOT))
	builder.loft(rings, 14)
	var saved := builder.transform
	for i in 4:
		builder.transform = saved * Transform3D(Basis(Vector3.UP, PI * 0.25 + PI * 0.5 * i),
				Vector3.ZERO)
		_lamp(builder, Vector3(0.0, height - 2.7, _taper(height - 2.7, 3.0, height, foot, top)
				+ 0.15), 0.5)
	builder.transform = saved


# --- gas holder ----------------------------------------------------------------------

## A drum of three lifts that has sunk part of the way into its tank, inside
## a ring of lattice columns that girders tie together.
static func _gas_holder(view: StadiumView, base: Transform3D) -> void:
	var builder := view.house_builder
	var paint := view.place.accent.lerp(Color(0.55, 0.57, 0.56), 0.4)
	var iron := paint.darkened(0.45)
	var wall := _masonry(view, 0)
	var outer := 9.3
	var drum := 8.1
	var height := 30.0
	var rings: Array[MeshBuilder.Ring] = [
		_ring(0.0, drum + 0.6, wall.darkened(0.15)), _ring(1.5, drum + 0.6, wall.lightened(0.25)),
		_ring(1.9, drum + 0.6, wall.lightened(0.25))]
	var lift := 5.6
	for i in 3:
		var radius := drum + 0.25 - 0.3 * i
		var from := 1.9 + lift * i
		var shade := paint.darkened(0.07 * (2 - i))
		rings.append(_ring(from, radius, shade))
		_band(rings, from + lift - 0.4, from + lift, radius, radius, 0.14, paint.lightened(0.3),
				shade)
	var crown := 1.9 + lift * 3.0
	rings.append(_ring(crown, drum - 0.35, paint.lightened(0.12)))
	rings.append(_ring(crown + 0.9, drum * 0.8, paint.lightened(0.16)))
	rings.append(_ring(crown + 1.5, drum * 0.45, paint.lightened(0.2)))
	rings.append(_ring(crown + 1.75, 0.0, paint))
	builder.loft(rings, 24)
	builder.bar(Vector3(0.0, crown + 1.7, 0.0), Vector3(0.0, crown + 2.5, 0.0), 0.5, iron, 8)
	_lamp(builder, Vector3(0.0, crown + 2.75, 0.0), 0.6)

	var columns := 12
	var middle := outer - 0.45
	var tiers: Array[float] = [0.0, height * 0.34, height * 0.67, height]
	for k in columns:
		var angle := TAU * (k + 0.5) / columns
		var next := TAU * (k + 1.5) / columns
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var beside := Vector3(cos(next), 0.0, sin(next))
		_beam(builder, out * outer, out * outer + Vector3.UP * height, 0.32, iron)
		_beam(builder, out * (outer - 0.9), out * (outer - 0.9) + Vector3.UP * height, 0.24, iron)
		var steps := 7
		for j in steps:
			var low := out * (outer if j % 2 == 0 else outer - 0.9) + Vector3.UP * height * j / steps
			var high := out * (outer - 0.9 if j % 2 == 0 else outer) \
					+ Vector3.UP * height * (j + 1) / steps
			_beam(builder, low, high, 0.14, iron)
		var finial: Array[MeshBuilder.Ring] = [
			MeshBuilder.Ring.new(height, 0.5, 0.5, iron, Vector2(out.x, out.z) * middle),
			MeshBuilder.Ring.new(height + 1.1, 0.0, 0.0, iron, Vector2(out.x, out.z) * middle)]
		builder.loft(finial, 4, false)
		for t in range(1, tiers.size()):
			var y := Vector3.UP * tiers[t]
			_beam(builder, out * middle + y, beside * middle + y, 0.36, iron)
			if t > 1:
				var below := Vector3.UP * tiers[t - 1]
				_beam(builder, out * middle + below, beside * middle + y, 0.13, iron)
				_beam(builder, beside * middle + below, out * middle + y, 0.13, iron)
		if k % 2 == 0:
			_lamp(builder, (out + beside) * 0.5 * middle + Vector3.UP * (height - 0.55), 0.55)


# --- windmill ------------------------------------------------------------------------

## A tower mill: a round tower that narrows upwards, a gallery around it, a
## cap in the ground's paint that carries four sails and a fantail.
static func _windmill(view: StadiumView, base: Transform3D) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var colours := view.plaster()
	var wall: Color = colours[rng.randi_range(0, colours.size() - 1)]
	var paint := view.place.accent
	var frame := StadiumView.FRAME
	var timber := StadiumView.WOOD.darkened(0.25)
	var foot := 4.3
	var neck := 2.7
	var height := 22.0
	var rings: Array[MeshBuilder.Ring] = [
		_ring(0.0, foot + 0.15, wall.darkened(0.45)),
		_ring(1.4, _taper(1.4, 0.0, height, foot, neck) + 0.15, wall.darkened(0.45)),
		_ring(1.4, _taper(1.4, 0.0, height, foot, neck), wall)]
	_band(rings, height - 0.8, height, _taper(height - 0.8, 0.0, height, foot, neck), neck, 0.2,
			frame, frame)
	builder.loft(rings, 16)

	# The gallery, from which the sails are set.
	var stage := 7.6
	var waist := _taper(stage, 0.0, height, foot, neck)
	var edge := waist + 1.8
	var deck: Array[MeshBuilder.Ring] = [
		_ring(stage - 0.25, waist - 0.2, timber), _ring(stage - 0.25, edge, timber),
		_ring(stage, edge, StadiumView.WOOD), _ring(stage, waist - 0.2, StadiumView.WOOD)]
	builder.loft(deck, 16, false)
	for k in 16:
		var angle := TAU * k / 16.0
		var next := TAU * (k + 1) / 16.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var beside := Vector3(cos(next), 0.0, sin(next))
		var post := out * (edge - 0.08) + Vector3.UP * stage
		_beam(builder, post, post + Vector3.UP * 1.05, 0.1, frame)
		_beam(builder, post + Vector3.UP * 1.05,
				beside * (edge - 0.08) + Vector3.UP * (stage + 1.05), 0.1, frame)
		if k % 2 == 0:
			_beam(builder, out * (_taper(stage - 2.0, 0.0, height, foot, neck) - 0.1)
					+ Vector3.UP * (stage - 2.0), out * (edge - 0.3) + Vector3.UP * (stage - 0.2),
					0.16, timber)
		if k % 4 == 2:
			_lamp(builder, post + Vector3.UP * 1.3, 0.36)

	# Doors, lamps and windows up the tower.
	builder.box(Vector3(0.0, 1.35, foot - 0.05), Vector3(1.9, 2.7, 0.5), frame)
	builder.box(Vector3(0.0, 1.15, foot + 0.02), Vector3(1.4, 2.3, 0.5), paint.darkened(0.2))
	_lamp(builder, Vector3(0.0, 3.0, foot + 0.1), 0.4)
	var windows: Array[Vector2] = [Vector2(0.0, 9.6), Vector2(0.0, 13.6), Vector2(1.9, 3.4),
			Vector2(1.9, 13.0), Vector2(-1.9, 3.2), Vector2(-1.9, 10.2), Vector2(PI, 3.6),
			Vector2(PI, 9.0), Vector2(PI, 13.4)]
	for window in windows:
		builder.transform = _turned(base, window.x)
		_window(view, Vector3(0.0, window.y, _taper(window.y, 0.0, height, foot, neck) - 0.05),
				Vector2(0.75, 1.2), frame, rng.randf() < 0.7)
	for turn: float in [PI * 0.5, -PI * 0.5]:
		builder.transform = _turned(base, turn)
		builder.box(Vector3(0.0, stage + 1.0, waist - 0.08), Vector3(1.1, 2.0, 0.5),
				paint.darkened(0.2))
		_lamp(builder, Vector3(0.0, stage + 2.4, waist), 0.4)
	builder.transform = base

	# The cap, and the shaft that carries the sails.
	var cap := paint.darkened(0.12)
	builder.ellipsoid(Vector3(0.0, height, 0.2), Vector3(neck + 0.5, 3.4, neck + 1.0), 14, 4, cap,
			0.0, PI * 0.5)
	builder.bar(Vector3(0.0, height + 3.3, 0.2), Vector3(0.0, height + 4.3, 0.2), 0.08,
			StadiumView.METAL, 5)
	_lamp(builder, Vector3(0.0, height + 4.4, 0.2), 0.42)
	var hub := Vector3(0.0, height + 1.5, neck + 1.9)
	builder.bar(Vector3(0.0, hub.y, neck + 0.2), hub + Vector3(0.0, 0.0, 0.3), 0.34,
			StadiumView.METAL, 8)
	var reach := 10.0
	for k in 4:
		builder.transform = base * Transform3D(Basis(Vector3.BACK, 0.7 + PI * 0.5 * k), hub)
		_sail(builder, reach, frame)
	# The fantail that turns the cap into the wind.
	builder.transform = base
	var fan := Vector3(0.0, height + 3.4, -neck - 3.3)
	for side: float in [-1.0, 1.0]:
		_beam(builder, Vector3(side * 1.1, height + 0.6, -neck - 0.4), fan + Vector3(side * 0.25,
				0.0, 0.0), 0.16, frame)
		_beam(builder, Vector3(side * 0.6, height + 2.4, -neck + 0.2), fan + Vector3(side * 0.25,
				0.0, 0.0), 0.14, frame)
	for k in 6:
		builder.transform = base * Transform3D(Basis(Vector3.RIGHT, TAU * k / 6.0), fan)
		builder.box(Vector3(0.0, 0.95, 0.0), Vector3(0.07, 1.3, 0.55), paint if k % 2 == 0 else frame)
	builder.transform = base


## One sail at the transform of `builder`, from the shaft along positive x: a
## stock, a frame of laths behind it and cloth spread over the inner part.
static func _sail(builder: MeshBuilder, reach: float, colour: Color) -> void:
	var from := 2.2
	var width := 1.9
	_beam(builder, Vector3(-0.7, 0.0, 0.0), Vector3(reach, 0.0, 0.0), 0.3, colour)
	for y: float in [0.45, -width * 0.5, -width]:
		_beam(builder, Vector3(from, y, 0.0), Vector3(reach, y, 0.0), 0.11, colour)
	var bars := 8
	for i in bars:
		var x := lerpf(from, reach, float(i) / (bars - 1))
		_beam(builder, Vector3(x, 0.45, 0.0), Vector3(x, -width, 0.0), 0.1, colour)
	builder.box_between(Vector3(from + 0.05, -width + 0.05, -0.12),
			Vector3(lerpf(from, reach, 0.72), -0.2, -0.07), CLOTH)


# --- crane ---------------------------------------------------------------------------

## A harbour crane: a portal on rails, a machine house that turns on it, and
## a jib with a beak from which the hook hangs.
static func _crane(view: StadiumView, base: Transform3D) -> void:
	var builder := view.house_builder
	var paint := view.place.accent
	var trim := paint.darkened(0.3)
	var frame := StadiumView.FRAME
	for z: float in [-3.6, 3.6]:
		builder.box_between(Vector3(-9.0, 0.0, z - 0.12), Vector3(9.0, 0.14, z + 0.12), SOOT)
		for x: float in [-7.4, -0.2]:
			builder.box(Vector3(x, 0.6, z), Vector3(2.2, 0.9, 0.9), STEEL)
			var lean := Vector3(0.7 if x < -4.0 else -0.7, 0.0, -signf(z) * 0.8)
			_beam(builder, Vector3(x, 1.0, z), Vector3(x, 10.2, z) + lean, 0.8, paint)
		_beam(builder, Vector3(-7.4, 1.5, z), Vector3(-0.2, 1.5, z), 0.5, paint)
		_beam(builder, Vector3(-7.3, 12.0, z * 0.9), Vector3(-0.3, 12.0, z * 0.9), 0.1, frame)
	for x: float in [-7.4, -0.2]:
		var inward := 0.42 if x < -4.0 else -0.42
		_beam(builder, Vector3(x + inward, 6.5, -3.1), Vector3(x + inward, 6.5, 3.1), 0.45, paint)
		_beam(builder, Vector3(x * 0.96 - 0.15, 12.0, -3.24), Vector3(x * 0.96 - 0.15, 12.0, 3.24),
				0.1, frame)
		for z: float in [-3.24, 3.24]:
			_beam(builder, Vector3(x * 0.96 - 0.15, 10.9, z), Vector3(x * 0.96 - 0.15, 12.0, z),
					0.1, frame)
	builder.box_between(Vector3(-7.4, 10.0, -3.3), Vector3(-0.2, 10.9, 3.3), trim, STEEL)
	for z: float in [-3.4, 3.4]:
		_lamp(builder, Vector3(-3.8, 9.8, z), 0.5)

	# The machine house on its ring, with the driver's cabin at one corner.
	var ring: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(10.9, 2.5, 2.5, STEEL, Vector2(-3.8, 0.0)),
		MeshBuilder.Ring.new(11.7, 2.5, 2.5, STEEL, Vector2(-3.8, 0.0))]
	builder.loft(ring, 12)
	builder.box_between(Vector3(-8.0, 11.7, -2.3), Vector3(-0.8, 16.0, 2.3), paint)
	builder.box_between(Vector3(-8.05, 11.7, -2.35), Vector3(-0.75, 12.3, 2.35), trim)
	builder.box_between(Vector3(-8.25, 16.0, -2.55), Vector3(-0.55, 16.3, 2.55), trim)
	builder.box_between(Vector3(-9.0, 11.9, -2.0), Vector3(-8.0, 14.6, 2.0), STEEL)
	for side: float in [0.0, PI]:
		builder.transform = _turned(base, side)
		for x: float in [-6.6, -4.4, -2.2]:
			_pane(view, Vector3(x * cos(side), 14.2, 2.34), Vector2(1.3, 1.1), x < -5.0)
	builder.transform = base
	builder.box_between(Vector3(-0.8, 11.0, 0.7), Vector3(1.6, 13.5, 3.0), paint.lightened(0.2))
	builder.box_between(Vector3(-0.9, 13.5, 0.6), Vector3(1.75, 13.7, 3.1), trim)
	_pane(view, Vector3(0.4, 12.55, 3.04), Vector2(2.0, 1.3), true, StadiumView.LIT_GLASS_FIRST)
	builder.transform = _turned(base, PI * 0.5)
	_pane(view, Vector3(-1.85, 12.55, 1.64), Vector2(1.9, 1.3), true, StadiumView.LIT_GLASS_FIRST)
	builder.transform = _turned(base, PI)
	_pane(view, Vector3(-0.4, 12.55, -0.66), Vector2(2.0, 1.3), true, StadiumView.LIT_GLASS_FIRST)
	builder.transform = base
	_lamp(builder, Vector3(1.0, 10.85, 1.85), 0.4)

	# The jib: four chords that run together towards its head, laced with
	# diagonals.
	var pivot := Vector3(-0.9, 12.7, 0.0)
	var head := Vector3(5.2, 31.2, 0.0)
	var along := (head - pivot).normalized()
	var deep := Vector3(-along.y, along.x, 0.0)
	for d: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_beam(builder, _on_jib(pivot, head, deep, 0.0, d, z),
					_on_jib(pivot, head, deep, 1.0, d, z), 0.26, paint)
	var bays := 9
	for i in bays:
		var from := float(i) / bays
		var to := float(i + 1) / bays
		var zig := 1.0 if i % 2 == 0 else -1.0
		for side: float in [-1.0, 1.0]:
			_beam(builder, _on_jib(pivot, head, deep, from, zig, side),
					_on_jib(pivot, head, deep, to, -zig, side), 0.15, paint)
			_beam(builder, _on_jib(pivot, head, deep, from, side, zig),
					_on_jib(pivot, head, deep, to, side, -zig), 0.15, paint)
	_lamp(builder, pivot.lerp(head, 0.55) - deep * 1.0, 0.5)

	# The frame behind it, the beak on its head and the rods that hold both.
	var apex := Vector3(-4.4, 24.6, 0.0)
	var back := Vector3(2.0, 33.4, 0.0)
	var tip := Vector3(8.4, 30.8, 0.0)
	for z: float in [-1.0, 1.0]:
		var aside := Vector3(0.0, 0.0, z * 0.4)
		_beam(builder, Vector3(-7.0, 16.3, z * 1.7), apex + aside, 0.42, paint)
		_beam(builder, Vector3(-1.6, 16.3, z * 1.7), apex + aside, 0.42, paint)
		_beam(builder, apex + aside, back + aside, 0.14, STEEL)
		_beam(builder, back + aside, tip + aside, 0.3, paint)
		_beam(builder, head + aside, back + aside, 0.24, paint)
		_beam(builder, head + aside, tip + aside, 0.24, paint)
		_beam(builder, head + aside, back.lerp(tip, 0.5) + aside, 0.2, paint)
	for joint: Vector3 in [apex, back, tip, head]:
		_beam(builder, joint - Vector3(0.0, 0.0, 0.55), joint + Vector3(0.0, 0.0, 0.55), 0.3, trim)
	_beam(builder, Vector3(-1.4, 16.3, 0.0), pivot.lerp(head, 0.36), 0.28, STEEL)
	_lamp(builder, back + Vector3(0.0, 0.5, 0.0), 0.5)

	# The rope, the block and the hook.
	_beam(builder, tip, Vector3(tip.x, 17.2, 0.0), 0.1, SOOT)
	builder.box(Vector3(tip.x, 16.7, 0.0), Vector3(0.9, 1.1, 0.5), HAZARD)
	_beam(builder, Vector3(tip.x, 16.2, 0.0), Vector3(tip.x, 15.5, 0.0), 0.16, STEEL)
	_beam(builder, Vector3(tip.x, 15.5, 0.0), Vector3(tip.x + 0.35, 15.2, 0.0), 0.16, STEEL)
	_beam(builder, Vector3(tip.x + 0.35, 15.2, 0.0), Vector3(tip.x + 0.5, 15.6, 0.0), 0.16, STEEL)


## A corner of the jib's lattice: `share` of the way from its `pivot` to its
## `head`, on the side `d` of its depth and the side `z` of its width.
static func _on_jib(pivot: Vector3, head: Vector3, deep: Vector3, share: float, d: float,
		z: float) -> Vector3:
	return pivot.lerp(head, share) + deep * (lerpf(0.95, 0.3, share) * d) \
			+ Vector3(0.0, 0.0, lerpf(0.95, 0.4, share) * z)


# --- water tower ---------------------------------------------------------------------

## A tank in the ground's paint under a pointed roof, on a round stem that
## widens to carry it.
static func _water_tower(view: StadiumView, base: Transform3D) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var wall := _masonry(view, rng.randi_range(0, 7))
	var stone := wall.lightened(0.25)
	var paint := view.place.accent
	var roof := StadiumView.ROOF.lerp(paint, 0.2).darkened(0.1)
	var foot := 3.75
	var neck := 3.05
	var shoulder := 17.2
	var tank := 5.75
	var rings: Array[MeshBuilder.Ring] = [
		_ring(0.0, foot + 0.4, wall.darkened(0.22)), _ring(1.6, foot + 0.4, stone),
		_ring(2.0, foot, wall)]
	for from: float in [7.0, 12.4]:
		_band(rings, from, from + 0.4, _taper(from, 2.0, shoulder, foot, neck),
				_taper(from + 0.4, 2.0, shoulder, foot, neck), 0.12, stone, wall)
	rings.append(_ring(shoulder, neck, wall.darkened(0.1)))
	rings.append(_ring(19.3, tank - 0.3, stone))
	rings.append(_ring(19.9, tank + 0.15, stone))
	rings.append(_ring(19.9, tank, paint))
	_band(rings, 22.7, 23.3, tank, tank, 0.1, paint.lightened(0.45), paint)
	rings.append(_ring(26.1, tank, stone))
	rings.append(_ring(26.5, tank + 0.4, roof))
	rings.append(_ring(26.5, tank + 0.4, roof))
	rings.append(_ring(31.4, 1.0, roof))
	builder.loft(rings, 18)
	# A lantern on the roof, lit at night.
	builder.mark = StadiumView.LAMP_GLASS
	builder.bar(Vector3(0.0, 31.3, 0.0), Vector3(0.0, 32.5, 0.0), 0.8, Color.WHITE, 10)
	builder.mark = 1.0
	var top: Array[MeshBuilder.Ring] = [_ring(32.5, 1.15, roof), _ring(33.7, 0.0, roof)]
	builder.loft(top, 10)
	builder.bar(Vector3(0.0, 33.6, 0.0), Vector3(0.0, 35.0, 0.0), 0.07, StadiumView.METAL, 5)

	builder.box(Vector3(0.0, 1.3, foot + 0.3), Vector3(2.0, 2.8, 0.5), stone)
	builder.box(Vector3(0.0, 1.2, foot + 0.36), Vector3(1.5, 2.4, 0.5), paint.darkened(0.2))
	_lamp(builder, Vector3(0.0, 3.2, foot + 0.45), 0.4)
	var slits: Array[Vector2] = [Vector2(0.0, 9.6), Vector2(0.0, 14.6), Vector2(2.1, 4.8),
			Vector2(2.1, 10.4), Vector2(-2.1, 5.6), Vector2(-2.1, 14.9), Vector2(PI, 4.4),
			Vector2(PI, 9.8)]
	for slit in slits:
		builder.transform = _turned(base, slit.x)
		_window(view, Vector3(0.0, slit.y, _taper(slit.y, 2.0, shoulder, foot, neck) - 0.08),
				Vector2(0.7, 1.6), stone, rng.randf() < 0.7)
	for k in 12:
		builder.transform = _turned(base, TAU * k / 12.0)
		_window(view, Vector3(0.0, 21.2, tank - 0.1), Vector2(0.95, 0.95), stone,
				rng.randf() < 0.65)
	builder.transform = base


# --- clock tower ---------------------------------------------------------------------

## A square tower with a clock on each side under a pointed roof.
static func _clock_tower(view: StadiumView, base: Transform3D) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var colours := view.plaster()
	var wall: Color = colours[rng.randi_range(0, colours.size() - 1)]
	var stone := wall.lightened(0.28)
	var paint := view.place.accent
	var roof := paint.darkened(0.3)
	var dark := StadiumView.METAL.darkened(0.3)
	builder.box_between(Vector3(-3.4, 0.0, -3.4), Vector3(3.4, 1.6, 3.4),
			wall.darkened(0.2).lerp(StadiumView.STONE, 0.4))
	builder.box_between(Vector3(-3.0, 1.6, -3.0), Vector3(3.0, 21.0, 3.0), wall)
	for x: float in [-2.85, 2.85]:
		for z: float in [-2.85, 2.85]:
			builder.box(Vector3(x, 11.3, z), Vector3(0.75, 19.4, 0.75), stone)
	for y: float in [8.0, 14.6]:
		builder.box(Vector3(0.0, y, 0.0), Vector3(6.3, 0.36, 6.3), stone)
	builder.box(Vector3(0.0, 21.3, 0.0), Vector3(7.2, 0.6, 7.2), stone)
	builder.box_between(Vector3(-3.25, 21.6, -3.25), Vector3(3.25, 27.8, 3.25),
			wall.lightened(0.08))
	builder.box(Vector3(0.0, 28.1, 0.0), Vector3(7.4, 0.6, 7.4), stone)

	# The roof: a spire that flares out over the eaves, with a ball on its tip.
	builder.transform = _turned(base, PI * 0.25)
	var spire: Array[MeshBuilder.Ring] = [
		_ring(28.4, 3.75 * sqrt(2.0), roof), _ring(29.5, 2.75 * sqrt(2.0), roof.lightened(0.06)),
		_ring(37.0, 0.0, roof)]
	builder.loft(spire, 4, false)
	builder.transform = base
	builder.bar(Vector3(0.0, 36.6, 0.0), Vector3(0.0, 38.3, 0.0), 0.08, dark, 5)
	builder.ellipsoid(Vector3(0.0, 38.3, 0.0), Vector3(0.36, 0.36, 0.36), 8, 4, HAZARD)

	var hour := rng.randi_range(1, 12)
	var minute := rng.randi_range(0, 11) * 5
	var minute_turn := TAU * minute / 60.0
	var hour_turn := TAU * (hour + minute / 60.0) / 12.0
	for k in 4:
		var face := _turned(base, PI * 0.5 * k)
		builder.transform = face
		if k == 0:
			builder.box(Vector3(0.0, 1.7, 3.4), Vector3(2.4, 3.4, 0.3), stone)
			builder.box(Vector3(0.0, 1.5, 3.46), Vector3(1.7, 3.0, 0.3), paint.darkened(0.25))
			_lamp(builder, Vector3(0.0, 3.9, 3.6), 0.4)
		else:
			_window(view, Vector3(0.0, 4.8, 3.0), Vector2(0.8, 1.8), stone, rng.randf() < 0.6)
		_window(view, Vector3(0.0, 11.2, 3.0), Vector2(0.8, 1.8), stone, rng.randf() < 0.6)
		# Two openings of the bell chamber, lit from inside.
		for x: float in [-1.0, 1.0]:
			_window(view, Vector3(x, 18.0, 3.0), Vector2(1.0, 3.0), stone, true)
		var centre := Vector3(0.0, 24.7, 3.25)
		builder.bar(centre, centre + Vector3(0.0, 0.0, 0.14), 2.6, dark, 20)
		builder.mark = StadiumView.LIT_GLASS_FIRST
		builder.bar(centre, centre + Vector3(0.0, 0.0, 0.22), 2.35, StadiumView.FRAME, 20)
		builder.mark = 1.0
		for i in 12:
			builder.transform = face * Transform3D(Basis(Vector3.BACK, -TAU * i / 12.0),
					centre + Vector3(0.0, 0.0, 0.25))
			var half := 0.17 if i % 3 == 0 else 0.1
			var from := 1.5 if i % 3 == 0 else 1.7
			builder.quad(Vector3(-half, from, 0.0), Vector3(half, from, 0.0),
					Vector3(half, 2.15, 0.0), Vector3(-half, 2.15, 0.0), dark)
		builder.transform = face * Transform3D(Basis(Vector3.BACK, -hour_turn),
				centre + Vector3(0.0, 0.0, 0.3))
		builder.box(Vector3(0.0, 0.5, 0.0), Vector3(0.32, 1.6, 0.08), dark)
		builder.transform = face * Transform3D(Basis(Vector3.BACK, -minute_turn),
				centre + Vector3(0.0, 0.0, 0.38))
		builder.box(Vector3(0.0, 0.8, 0.0), Vector3(0.2, 2.3, 0.08), dark)
		builder.transform = face
		builder.bar(centre + Vector3(0.0, 0.0, 0.2), centre + Vector3(0.0, 0.0, 0.46), 0.24, dark, 8)
	builder.transform = base


# --- parts ---------------------------------------------------------------------------

## The colour of brickwork at this ground: that of its houses where they are
## of brick or concrete, else brick with a little of their colour.
static func _masonry(view: StadiumView, index: int) -> Color:
	var colours := view.plaster()
	var colour: Color = colours[index % colours.size()]
	if view.place.houses == GroundData.Houses.BRICK \
			or view.place.houses == GroundData.Houses.CONCRETE:
		return colour
	return BRICK.lerp(colour, 0.3)


## `base` turned about the upright axis, so that what faces positive z there
## faces another way.
static func _turned(base: Transform3D, turn: float) -> Transform3D:
	return base * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)


## The radius at `height` of a shaft that narrows evenly from `foot` to `top`.
static func _taper(height: float, from: float, to: float, foot: float, top: float) -> float:
	return lerpf(foot, top, (height - from) / (to - from))


static func _ring(height: float, radius: float, colour: Color) -> MeshBuilder.Ring:
	return MeshBuilder.Ring.new(height, radius, radius, colour)


## Adds a band that stands `out` from a round shaft to the rings of its loft.
## `after` is the colour of the shaft above the band.
static func _band(rings: Array[MeshBuilder.Ring], from: float, to: float, radius_from: float,
		radius_to: float, out: float, colour: Color, after: Color) -> void:
	rings.append(_ring(from, radius_from, colour))
	rings.append(_ring(from, radius_from + out, colour))
	rings.append(_ring(to, radius_to + out, colour))
	rings.append(_ring(to, radius_to, after))


## A straight beam of square section, without ends: lattices are made of
## these.
static func _beam(builder: MeshBuilder, from: Vector3, to: Vector3, width: float,
		colour: Color) -> void:
	if from.distance_squared_to(to) < 1e-8:
		return
	var up := (to - from).normalized()
	var out := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	for i in 4:
		var right := up.cross(out)
		var a := (out - right) * width * 0.5
		var b := (out + right) * width * 0.5
		builder.quad(from + a, from + b, to + b, to + a, colour)
		out = right


## A lamp: a small box of glass that shines at night.
static func _lamp(builder: MeshBuilder, at: Vector3, size := 0.45) -> void:
	builder.mark = StadiumView.LAMP_GLASS
	builder.box(at, Vector3(size, size, size), Color.WHITE)
	builder.mark = 1.0


## A window on a wall that faces positive z at the transform of the houses:
## a frame that stands out of the wall around `centre` and a pane in it.
static func _window(view: StadiumView, centre: Vector3, size: Vector2, frame: Color,
		lit: bool) -> void:
	view.house_builder.box(centre, Vector3(size.x + 0.3, size.y + 0.3, 0.5), frame)
	_pane(view, centre + Vector3(0.0, 0.0, 0.26), size, lit)


## A pane of glass that faces positive z at the transform of the houses. One
## that is `lit` shines at night, from the mark `sooner` on or from a time of
## its own.
static func _pane(view: StadiumView, centre: Vector3, size: Vector2, lit: bool,
		sooner := -1.0) -> void:
	var builder := view.house_builder
	var h := size * 0.5
	builder.mark = StadiumView.DARK_GLASS
	if lit:
		builder.mark = sooner if sooner >= 0.0 else view.rng.randf_range(
				StadiumView.LIT_GLASS_FIRST, StadiumView.LIT_GLASS_LAST)
	builder.quad(centre + Vector3(-h.x, -h.y, 0.0), centre + Vector3(h.x, -h.y, 0.0),
			centre + Vector3(h.x, h.y, 0.0), centre + Vector3(-h.x, h.y, 0.0),
			StadiumView.GLASS.lightened(0.1))
	builder.mark = 1.0
