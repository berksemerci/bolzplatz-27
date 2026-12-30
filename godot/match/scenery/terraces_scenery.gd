# SPDX-License-Identifier: GPL-2.0-or-later
class_name TerracesScenery
extends GroundScenery
## Streets of terraced houses: two storeys under tiled roofs, wall to wall,
## behind small front gardens, with a baker's and a tea room; between them a
## green with lawns, low walls and trees, where the cage stands. All of that
## was made in Blender; TerracesModels puts it up and paints it.
##
## `terrace`, `lantern` and `far_tree` build in code what other places want
## that need a few such houses, lamps or cheap trees.

## The size of one house of a terrace.
const HOUSE_WIDTH := 5.2
const HOUSE_DEPTH := 8.0
const EAVES := 5.4
const RIDGE := 7.8
## How far a front garden reaches from the house to its low wall.
const FRONT_GARDEN := 1.6
const PAVEMENT := 2.2
## How deep a back garden is, and how wide the alley between two rows of them.
const YARD := 8.0
const ALLEY := 3.0

const BRICK := Color(0.6, 0.39, 0.31)
const WHITEWASH := Color(0.9, 0.89, 0.85)
const POT := Color(0.74, 0.45, 0.32)
const APRON := Color(0.6, 0.58, 0.54)
const RED_TILES: Array[Color] = [
	Color(0.66, 0.37, 0.27), Color(0.6, 0.33, 0.25), Color(0.7, 0.42, 0.3)]
const SLATES: Array[Color] = [
	Color(0.36, 0.38, 0.43), Color(0.41, 0.42, 0.46), Color(0.33, 0.35, 0.39)]
const DOOR_PAINTS: Array[Color] = [
	Color(0.2, 0.36, 0.3), Color(0.56, 0.2, 0.18), Color(0.2, 0.28, 0.46),
	Color(0.86, 0.74, 0.3), Color(0.16, 0.16, 0.18), Color(0.5, 0.33, 0.2)]
const WASHING: Array[Color] = [
	Color(0.95, 0.95, 0.93), Color(0.75, 0.3, 0.28), Color(0.35, 0.5, 0.72),
	Color(0.93, 0.82, 0.45), Color(0.9, 0.9, 0.95)]


func build(view: StadiumView) -> void:
	var half := view.cage + Vector2(0.1, 0.1)
	view.painted_ground = Rect2(-half, half * 2.0)
	view.island_floor = StadiumView.Floor.HARD
	view.island_colour = APRON
	view.streets = [false, false, false, false]
	view.add_models(TerracesModels.new())


## The sites that are used at a ground with this `amount` of something: of
## the `usual` ones all from 0.5 on, of `more` none up to 0.5 and all at 1.
static func sites(view: StadiumView, amount: float, usual: Array, more: Array) -> Array:
	return view.some(amount * 2.0, usual) + view.some(amount * 2.0 - 1.0, more)


## What low walls and chimneys are built of where the houses look like this.
static func masonry(view: StadiumView) -> Color:
	match view.place.houses:
		GroundData.Houses.WHITE:
			return WHITEWASH
		GroundData.Houses.CONCRETE:
			return Color(0.68, 0.67, 0.65)
	return BRICK


## The colours of roofs where the houses look like this.
static func tiles(view: StadiumView) -> Array[Color]:
	match view.place.houses:
		GroundData.Houses.WARM, GroundData.Houses.WHITE, GroundData.Houses.PASTEL:
			return RED_TILES
	return SLATES


## A terrace: houses of two storeys wall to wall under one roof. It starts at
## `corner` and runs `length` metres to the right of somebody who stands in
## front of it; `turn` 0 makes it face positive z, and it reaches
## `HOUSE_DEPTH` back. `detail` 0 is for far away (walls, roofs, chimneys), 1
## adds doors, windows and a low wall in front, 2 everything: frames, steps,
## shutters, bay windows and front gardens. `yard` is how deep the walled
## gardens behind the houses are, 0 for none. `shop` makes a corner shop of
## the first (-1) or the last (1) house.
static func terrace(view: StadiumView, corner: Vector3, turn: float, length: float,
		detail: int, yard := 0.0, shop := 0) -> void:
	var rng := view.rng
	var count := maxi(1, roundi(length / HOUSE_WIDTH))
	var width := length / count
	var colours := view.plaster()
	var roofs := tiles(view)
	var row := Transform3D(Basis(Vector3.UP, turn), corner)
	var trees: Array[Vector3] = []
	var last_colour := -1
	for i in count:
		var pick := rng.randi_range(0, colours.size() - 1)
		if pick == last_colour:
			pick = (pick + 1) % colours.size()
		last_colour = pick
		var colour: Color = colours[pick]
		var tile: Color = roofs[rng.randi_range(0, roofs.size() - 1)]
		var at := row * Transform3D(Basis.IDENTITY, Vector3(i * width, 0.0, 0.0))
		view.house_builder.transform = at
		view.prop_builder.transform = at
		view.leaf_builder.transform = at
		var mirrored := i % 2 == 1
		var is_shop := (shop < 0 and i == 0) or (shop > 0 and i == count - 1)
		_shell(view, width, colour, tile.lightened(rng.randf_range(-0.05, 0.06)), detail,
				i == 0, i == count - 1)
		_chimney(view, width, mirrored, detail)
		if detail > 0:
			if is_shop:
				_shop_front(view, width, shop)
			else:
				_front(view, width, colour, mirrored, detail)
				_front_garden(view, width, mirrored, detail, i == count - 1)
			_back(view, width, colour, mirrored)
		if yard > 0.0:
			_yard(view, width, yard, detail, i == count - 1)
			trees.append(at * Vector3(width * rng.randf_range(0.3, 0.7), 0.0,
					-HOUSE_DEPTH - yard * rng.randf_range(0.45, 0.75)))
	# What the whole row shares: the tiles along its ridge and a wall along
	# the alley behind its gardens.
	view.house_builder.transform = row
	view.house_builder.box_between(Vector3(0.0, RIDGE - 0.04, -HOUSE_DEPTH * 0.5 - 0.13),
			Vector3(length, RIDGE + 0.1, -HOUSE_DEPTH * 0.5 + 0.13), roofs[0].darkened(0.2))
	if yard > 0.0:
		view.house_builder.box_between(Vector3(0.0, 0.0, -HOUSE_DEPTH - yard),
				Vector3(length, 1.6, -HOUSE_DEPTH - yard + 0.18), masonry(view).darkened(0.06),
				StadiumView.STONE)
	view.house_builder.transform = Transform3D.IDENTITY
	view.prop_builder.transform = Transform3D.IDENTITY
	view.leaf_builder.transform = Transform3D.IDENTITY
	var share := view.place.trees * (0.7 if detail > 0 else 0.6)
	for foot: Vector3 in view.some(share, trees):
		if detail > 0:
			view.tree(foot, rng.randf_range(3.4, 4.6))
		else:
			far_tree(view, foot, rng.randf_range(3.6, 5.0))


## An old street lantern on a post, with its light on the ground.
static func lantern(view: StadiumView, foot: Vector3) -> void:
	var builder := view.prop_builder
	var metal := StadiumView.METAL
	var top := foot + Vector3.UP * 3.5
	var centre := Vector2(foot.x, foot.z)
	builder.bar(foot, foot + Vector3.UP * 0.9, 0.11, metal, 6, 0.07)
	builder.bar(foot + Vector3.UP * 0.9, top, 0.055, metal, 6)
	builder.bar(top + Vector3(-0.32, -0.3, 0.0), top + Vector3(0.32, -0.3, 0.0), 0.025, metal, 4)
	builder.mark = StadiumView.LAMP_GLASS
	var glass: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(top.y, 0.13, 0.13, Color.WHITE, centre),
		MeshBuilder.Ring.new(top.y + 0.42, 0.23, 0.23, Color.WHITE, centre)]
	builder.loft(glass, 4, false)
	builder.mark = 1.0
	var cap: Array[MeshBuilder.Ring] = [
		MeshBuilder.Ring.new(top.y + 0.42, 0.3, 0.3, metal, centre),
		MeshBuilder.Ring.new(top.y + 0.66, 0.0, 0.0, metal, centre)]
	builder.loft(cap, 4, false)
	view.pool(top, 9.0)


## A tree of the ground's kind with a crown of one piece, for where nobody
## comes close.
static func far_tree(view: StadiumView, foot: Vector3, height: float) -> void:
	var rng := view.rng
	var colours := view.foliage()
	var colour: Color = colours[rng.randi_range(0, colours.size() - 1)]
	var leaves := view.leaf_builder
	view.prop_builder.bar(foot, foot + Vector3.UP * height * 0.45, 0.2, StadiumView.TRUNK, 4,
			0.12)
	leaves.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), foot)
	leaves.mark = 0.5
	if view.place.tree_kind == GroundData.Trees.FIRS:
		var rings: Array[MeshBuilder.Ring] = [
			MeshBuilder.Ring.new(height * 0.25, height * 0.3, height * 0.3, colour),
			MeshBuilder.Ring.new(height * 1.5, 0.0, 0.0, colour)]
		leaves.loft(rings, 6, false)
	else:
		var size := height * rng.randf_range(0.34, 0.42)
		leaves.ellipsoid(Vector3(0.0, height * 0.68, 0.0), Vector3(size, size * 0.85, size), 6, 3,
				colour.lightened(rng.randf_range(-0.05, 0.08)), 0.0, PI, false)
	leaves.mark = 1.0
	leaves.transform = Transform3D.IDENTITY


## A pane of glass on any wall at the transform of `house_builder`, its
## corners counter-clockwise as seen from outside.
static func pane(view: StadiumView, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		lights: bool) -> void:
	var builder := view.house_builder
	builder.mark = view.rng.randf_range(StadiumView.LIT_GLASS_FIRST,
			StadiumView.LIT_GLASS_LAST) if lights else StadiumView.DARK_GLASS
	builder.quad(a, b, c, d, StadiumView.GLASS.lightened(view.rng.randf_range(0.0, 0.16)))
	builder.mark = 1.0


## Walls and roof of one house of a terrace. `first` and `last` close the
## gable at that end of the row.
static func _shell(view: StadiumView, width: float, colour: Color, tile: Color, detail: int,
		first: bool, last: bool) -> void:
	var builder := view.house_builder
	var depth := HOUSE_DEPTH
	var middle := -depth * 0.5
	var rear := colour.darkened(0.07)
	builder.quad(Vector3(0.0, 0.0, 0.0), Vector3(width, 0.0, 0.0), Vector3(width, EAVES, 0.0),
			Vector3(0.0, EAVES, 0.0), colour)
	builder.quad(Vector3(width, 0.0, -depth), Vector3(0.0, 0.0, -depth),
			Vector3(0.0, EAVES, -depth), Vector3(width, EAVES, -depth), rear)
	if first:
		builder.quad(Vector3(0.0, 0.0, -depth), Vector3(0.0, 0.0, 0.0), Vector3(0.0, EAVES, 0.0),
				Vector3(0.0, EAVES, -depth), rear)
		builder.triangle(Vector3(0.0, EAVES, -depth), Vector3(0.0, EAVES, 0.0),
				Vector3(0.0, RIDGE, middle), rear)
	if last:
		builder.quad(Vector3(width, 0.0, 0.0), Vector3(width, 0.0, -depth),
				Vector3(width, EAVES, -depth), Vector3(width, EAVES, 0.0), rear)
		builder.triangle(Vector3(width, EAVES, 0.0), Vector3(width, EAVES, -depth),
				Vector3(width, RIDGE, middle), rear)
	# The roof hangs over the walls a little; in front its tiles show in courses.
	var over := 0.28
	var courses := 4 if detail == 2 else 1
	for i in courses:
		var low := float(i) / courses
		var high := float(i + 1) / courses
		var from := Vector3(0.0, lerpf(EAVES, RIDGE, low), lerpf(over, middle, low))
		var to := Vector3(0.0, lerpf(EAVES, RIDGE, high), lerpf(over, middle, high))
		builder.quad(from, from + Vector3(width, 0.0, 0.0), to + Vector3(width, 0.0, 0.0), to,
				tile.darkened(0.07) if i % 2 == 1 else tile)
	builder.quad(Vector3(width, EAVES, -depth - over), Vector3(0.0, EAVES, -depth - over),
			Vector3(0.0, RIDGE, middle), Vector3(width, RIDGE, middle), tile.darkened(0.04))
	if detail > 0:
		builder.quad(Vector3(0.0, EAVES - 0.17, over), Vector3(width, EAVES - 0.17, over),
				Vector3(width, EAVES, over), Vector3(0.0, EAVES, over), StadiumView.FRAME)
		builder.quad(Vector3(0.0, 0.0, 0.012), Vector3(width, 0.0, 0.012),
				Vector3(width, 0.42, 0.012), Vector3(0.0, 0.42, 0.012),
				colour.darkened(0.2).lerp(StadiumView.STONE, 0.3))


## The stack on the ridge, on the side of the house away from its door, so
## that two neighbours share one.
static func _chimney(view: StadiumView, width: float, mirrored: bool, detail: int) -> void:
	var builder := view.house_builder
	var x := width - 0.42 if mirrored else 0.42
	var z := -HOUSE_DEPTH * 0.5
	builder.box_between(Vector3(x - 0.42, RIDGE - 0.7, z - 0.5),
			Vector3(x + 0.42, RIDGE + 1.0, z + 0.5), masonry(view).darkened(0.05))
	if detail < 2:
		builder.box_between(Vector3(x - 0.2, RIDGE + 1.0, z - 0.34),
				Vector3(x + 0.2, RIDGE + 1.3, z + 0.34), POT)
		return
	builder.box_between(Vector3(x - 0.48, RIDGE + 1.0, z - 0.56),
			Vector3(x + 0.48, RIDGE + 1.1, z + 0.56), StadiumView.STONE)
	for side: float in [-0.25, 0.25]:
		builder.bar(Vector3(x, RIDGE + 1.1, z + side), Vector3(x, RIDGE + 1.52, z + side), 0.12,
				POT, 5, 0.09)


## Door and windows of a house, seen from the street.
static func _front(view: StadiumView, width: float, colour: Color, mirrored: bool,
		detail: int) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var accent := view.place.accent
	var paint: Color = accent if rng.randf() < 0.4 \
			else DOOR_PAINTS[rng.randi_range(0, DOOR_PAINTS.size() - 1)]
	var door := 0.95 if mirrored else width - 0.95
	var room := (width - 1.9) * 0.5 + 0.1
	var window := width - room if mirrored else room
	var upstairs: Array[float] = [width * 0.27, width * 0.73]
	if detail < 2:
		builder.quad(Vector3(door - 0.47, 0.0, 0.03), Vector3(door + 0.47, 0.0, 0.03),
				Vector3(door + 0.47, 2.05, 0.03), Vector3(door - 0.47, 2.05, 0.03), paint)
		view.window(window, 0.95, 1.5, 1.45, false)
		for x in upstairs:
			view.window(x, 3.5, 1.0, 1.35, false)
		return
	builder.box_between(Vector3(door - 0.62, 0.0, 0.0), Vector3(door + 0.62, 2.46, 0.08),
			StadiumView.FRAME)
	builder.box_between(Vector3(door - 0.47, 0.12, 0.05), Vector3(door + 0.47, 2.0, 0.12), paint)
	view.glass(door, 2.06, 0.94, 0.3, 0.1, rng.randf() < 0.6)
	builder.box_between(Vector3(door - 0.72, 0.0, 0.0), Vector3(door + 0.72, 0.12, 0.42),
			StadiumView.STONE)
	var look := rng.randf()
	if look < 0.3:
		# A bay window under a roof of its own.
		builder.box_between(Vector3(window - 0.98, 0.0, 0.0), Vector3(window + 0.98, 2.5, 0.56),
				colour.lightened(0.08))
		builder.box_between(Vector3(window - 0.86, 0.84, 0.5),
				Vector3(window + 0.86, 2.36, 0.575), StadiumView.FRAME)
		view.glass(window, 0.92, 1.56, 1.36, 0.585, rng.randf() < 0.6)
		for side: float in [-1.0, 1.0]:
			var x := window + side * 0.99
			var near := Vector3(x, 0.92, 0.5)
			var far := Vector3(x, 0.92, 0.08)
			if side < 0.0:
				pane(view, far, near, near + Vector3.UP * 1.36, far + Vector3.UP * 1.36, false)
			else:
				pane(view, near, far, far + Vector3.UP * 1.36, near + Vector3.UP * 1.36, false)
		builder.box_between(Vector3(window - 1.08, 2.5, 0.0), Vector3(window + 1.08, 2.64, 0.68),
				tiles(view)[0].darkened(0.1))
	else:
		view.window(window, 0.95, 1.5, 1.45, true)
		builder.box_between(Vector3(window - 0.92, 0.85, 0.0), Vector3(window + 0.92, 0.94, 0.16),
				StadiumView.STONE)
	var shutters := look > 0.55
	for x in upstairs:
		view.window(x, 3.5, 1.0, 1.35, true)
		if shutters:
			for side: float in [-1.0, 1.0]:
				var from := x + side * 0.6
				var to := x + side * 0.98
				builder.quad(Vector3(minf(from, to), 3.44, 0.03), Vector3(maxf(from, to), 3.44, 0.03),
						Vector3(maxf(from, to), 4.91, 0.03), Vector3(minf(from, to), 4.91, 0.03),
						paint)
	if not mirrored:
		builder.bar(Vector3(0.1, 0.0, 0.1), Vector3(0.1, EAVES - 0.1, 0.1), 0.05,
				StadiumView.METAL, 4)


## The strip between a house and the pavement: a low wall with a gap for
## the gate, and behind it a hedge, a few shrubs or nothing but paving.
static func _front_garden(view: StadiumView, width: float, mirrored: bool, detail: int,
		last: bool) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var wall := masonry(view)
	var coping := StadiumView.STONE.lightened(0.15)
	var out := FRONT_GARDEN
	if detail < 2:
		builder.box_between(Vector3(0.0, 0.0, out - 0.2), Vector3(width, 0.6, out), wall, coping)
		return
	var door := 0.95 if mirrored else width - 0.95
	var from := 0.0 if not mirrored else door + 0.55
	var to := door - 0.55 if not mirrored else width
	builder.box_between(Vector3(from, 0.0, out - 0.2), Vector3(to, 0.6, out), wall, coping)
	var stub_from := door + 0.55 if not mirrored else 0.0
	var stub_to := width if not mirrored else door - 0.55
	builder.box_between(Vector3(stub_from, 0.0, out - 0.2), Vector3(stub_to, 0.6, out), wall,
			coping)
	builder.box_between(Vector3(-0.09, 0.0, 0.0), Vector3(0.09, 0.6, out), wall, coping)
	if last:
		builder.box_between(Vector3(width - 0.18, 0.0, 0.0), Vector3(width, 0.6, out), wall,
				coping)
	if rng.randf() < 0.45:
		var paint: Color = view.place.accent if rng.randf() < 0.5 else StadiumView.METAL
		builder.box_between(Vector3(door - 0.52, 0.1, out - 0.13), Vector3(door + 0.52, 0.86,
				out - 0.08), paint)
	var look := rng.randf()
	var leaves := view.leaf_builder
	if look < 0.4:
		leaves.mark = 0.0
		leaves.box_between(Vector3(from + 0.12, 0.0, out - 0.78), Vector3(to - 0.12,
				rng.randf_range(0.85, 1.15), out - 0.24), StadiumView.HEDGE,
				StadiumView.HEDGE.lightened(0.1))
		leaves.mark = 1.0
	elif look < 0.8:
		var colours := view.foliage()
		var shrubs := rng.randi_range(1, 2)
		for i in shrubs:
			var colour: Color = colours[rng.randi_range(0, colours.size() - 1)] \
					if rng.randf() < 0.5 else StadiumView.HEDGE.lightened(rng.randf_range(0.0, 0.15))
			var size := rng.randf_range(0.38, 0.55)
			var x := lerpf(from + 0.6, to - 0.6, (i + 0.5) / shrubs)
			leaves.mark = 0.3
			leaves.ellipsoid(Vector3(x, size * 0.8, out - 0.8), Vector3(size, size * 0.9, size), 5,
					3, colour, 0.0, PI, false)
		leaves.mark = 1.0


## A corner shop: a wide window under a striped awning, a blank board over
## it, and crates on the pavement.
static func _shop_front(view: StadiumView, width: float, shop: int) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var accent := view.place.accent
	var frame := StadiumView.FRAME
	var door := width - 0.85 if shop > 0 else 0.85
	var pane_from := 0.3 if shop > 0 else 1.6
	var pane_to := width - 1.6 if shop > 0 else width - 0.3
	var middle := (pane_from + pane_to) * 0.5
	builder.box_between(Vector3(pane_from, 0.0, 0.0), Vector3(pane_to, 0.55, 0.1),
			accent.darkened(0.3))
	builder.box_between(Vector3(pane_from, 0.55, 0.0), Vector3(pane_to, 2.6, 0.07), frame)
	view.glass(middle, 0.63, pane_to - pane_from - 0.16, 1.89, 0.08, true)
	builder.box_between(Vector3(door - 0.55, 0.0, 0.0), Vector3(door + 0.55, 2.6, 0.07), frame)
	builder.box_between(Vector3(door - 0.45, 0.1, 0.05), Vector3(door + 0.45, 2.1, 0.1),
			accent.darkened(0.3))
	view.glass(door, 0.9, 0.62, 1.1, 0.11, true)
	builder.box_between(Vector3(0.0, 2.68, 0.0), Vector3(width, 3.14, 0.14), accent)
	for x: float in [width * 0.27, width * 0.73]:
		view.window(x, 3.6, 1.0, 1.3, true)
	# The awning, striped in the ground's paint.
	var stripes := 7
	for i in stripes:
		var from := 0.1 + (width - 0.2) * i / stripes
		var to := from + (width - 0.2) / stripes
		var colour := accent if i % 2 == 0 else frame
		builder.quad(Vector3(from, 2.2, 1.5), Vector3(to, 2.2, 1.5), Vector3(to, 2.68, 0.14),
				Vector3(from, 2.68, 0.14), colour)
		builder.quad(Vector3(from, 2.68, 0.14), Vector3(to, 2.68, 0.14), Vector3(to, 2.2, 1.5),
				Vector3(from, 2.2, 1.5), colour.darkened(0.25))
	builder.box_between(Vector3(0.1, 2.06, 1.47), Vector3(width - 0.1, 2.2, 1.5), accent)
	# A window on the street round the corner.
	var side := width + 0.02 if shop > 0 else -0.02
	var a := Vector3(side, 0.63, -0.6)
	var b := Vector3(side, 0.63, -3.4)
	if shop > 0:
		pane(view, a, b, b + Vector3.UP * 1.89, a + Vector3.UP * 1.89, true)
	else:
		pane(view, b, a, a + Vector3.UP * 1.89, b + Vector3.UP * 1.89, true)
	# Crates of fruit and vegetables under the awning.
	var goods: Array[Color] = [Color(0.86, 0.3, 0.2), Color(0.93, 0.62, 0.2), Color(0.45, 0.62, 0.25),
		Color(0.9, 0.82, 0.3)]
	for i in 4:
		var x := pane_from + 0.45 + i * (pane_to - pane_from - 0.9) / 3.0
		view.prop_builder.box_between(Vector3(x - 0.32, 0.0, 0.3), Vector3(x + 0.32,
				0.5 + 0.12 * (i % 2), 0.95), StadiumView.WOOD,
				goods[(i + rng.randi_range(0, 3)) % goods.size()])


## The back of a house: a lean-to and a few windows.
static func _back(view: StadiumView, width: float, colour: Color, mirrored: bool) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var depth := HOUSE_DEPTH
	var rear := colour.darkened(0.07)
	var from := width - 2.9 if mirrored else 0.3
	var to := from + 2.6
	var out := -depth - 2.8
	builder.quad(Vector3(to, 0.0, out), Vector3(from, 0.0, out), Vector3(from, 2.5, out),
			Vector3(to, 2.5, out), rear)
	builder.quad(Vector3(from, 0.0, out), Vector3(from, 0.0, -depth), Vector3(from, 3.3, -depth),
			Vector3(from, 2.5, out), rear)
	builder.quad(Vector3(to, 0.0, -depth), Vector3(to, 0.0, out), Vector3(to, 2.5, out),
			Vector3(to, 3.3, -depth), rear)
	builder.quad(Vector3(to + 0.1, 2.46, out - 0.15), Vector3(from - 0.1, 2.46, out - 0.15),
			Vector3(from - 0.1, 3.34, -depth), Vector3(to + 0.1, 3.34, -depth),
			tiles(view)[0].darkened(0.12))
	var middle := (from + to) * 0.5
	pane(view, Vector3(middle + 0.5, 1.0, out - 0.02), Vector3(middle - 0.5, 1.0, out - 0.02),
			Vector3(middle - 0.5, 2.1, out - 0.02), Vector3(middle + 0.5, 2.1, out - 0.02),
			rng.randf() < 0.5)
	for x: float in [width * 0.27, width * 0.73]:
		pane(view, Vector3(x + 0.5, 3.6, -depth - 0.02), Vector3(x - 0.5, 3.6, -depth - 0.02),
				Vector3(x - 0.5, 4.85, -depth - 0.02), Vector3(x + 0.5, 4.85, -depth - 0.02),
				rng.randf() < 0.4)


## The walled garden behind a house, with a shed or a washing line in some.
static func _yard(view: StadiumView, width: float, yard: float, detail: int,
		last: bool) -> void:
	var builder := view.house_builder
	var rng := view.rng
	var wall := masonry(view).darkened(0.06)
	var back := -HOUSE_DEPTH - yard
	var edges: Array[float] = [0.0]
	if last:
		edges.append(width)
	for x in edges:
		var a := Vector3(x, 0.0, back)
		var b := Vector3(x, 0.0, -HOUSE_DEPTH)
		var up := Vector3.UP * 1.5
		builder.quad(a, b, b + up, a + up, wall)
		builder.quad(b, a, a + up, b + up, wall)
	if detail == 0:
		return
	var look := rng.randf()
	if look < 0.35:
		# A shed in the corner by the alley.
		var paint: Color = view.place.accent if rng.randf() < 0.4 \
				else StadiumView.WOOD.darkened(rng.randf_range(0.0, 0.3))
		var x := 0.3 if rng.randf() < 0.5 else width - 2.1
		builder.box_between(Vector3(x, 0.0, back + 0.3), Vector3(x + 1.8, 1.9, back + 2.0), paint)
		builder.quad(Vector3(x - 0.1, 1.9, back + 2.1), Vector3(x + 1.9, 1.9, back + 2.1),
				Vector3(x + 1.9, 2.2, back + 0.2), Vector3(x - 0.1, 2.2, back + 0.2),
				StadiumView.ROOF)
	elif look < 0.6 and detail == 2:
		# Washing on a line.
		var props := view.prop_builder
		var z := back + yard * 0.45
		props.bar(Vector3(0.6, 0.0, z), Vector3(0.6, 1.9, z), 0.04, StadiumView.METAL, 4)
		props.bar(Vector3(width - 0.6, 0.0, z), Vector3(width - 0.6, 1.9, z), 0.04,
				StadiumView.METAL, 4)
		var pieces := rng.randi_range(2, 4)
		for i in pieces:
			var x := 1.0 + (width - 2.0) * (i + rng.randf_range(0.1, 0.5)) / pieces
			var size := Vector2(rng.randf_range(0.45, 0.8), rng.randf_range(0.6, 1.0))
			var colour: Color = WASHING[rng.randi_range(0, WASHING.size() - 1)]
			var a := Vector3(x, 1.86 - size.y, z)
			var b := Vector3(x + size.x, 1.86 - size.y, z)
			props.quad(a, b, b + Vector3.UP * size.y, a + Vector3.UP * size.y, colour)
			props.quad(b, a, a + Vector3.UP * size.y, b + Vector3.UP * size.y, colour)
