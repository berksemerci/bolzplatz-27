# SPDX-License-Identifier: GPL-2.0-or-later
class_name StadiumView
extends Node3D
## What stands around the cage of a ground. The island the cage stands on,
## the streets, water or gardens past it, houses, trees, lamps and whatever
## else belongs to the place are built once, as a handful of large meshes.
##
## What is built is decided by the ground's surroundings: each kind has a
## GroundScenery (see match/scenery/) that lays the place out. This class
## gives them the builders to draw into, the ground to paint on, and the
## things many places share: houses, trees, hedges, lamps, benches, cars.
##
## Nothing taller than a hedge stands on the side the camera looks from.

## What a piece of ground is made of. The ground shader has the same list.
enum Floor { GRASS, WATER, BEDS, HARD, GRAVEL, SLABS, SETTS, FELT }

const GROUND_SHADER := preload("res://match/shaders/ground.gdshader")
const SCENERY_SHADER := preload("res://match/shaders/scenery.gdshader")
const FOLIAGE_SHADER := preload("res://match/shaders/foliage.gdshader")
const GLOW_SHADER := preload("res://match/shaders/glow.gdshader")

## How far the island reaches beyond the fence.
const FAR_MARGIN := 8.0
const NEAR_MARGIN := 6.0
const END_MARGIN := 8.0
const STREET_WIDTH := 7.0
const PAVEMENT_WIDTH := 2.5
const STOREY := 3.0
const GROUND_FLOOR := 3.6
const MAST_HEIGHT := 7.2
## The most patches of other ground the ground shader paints.
const MAX_PATCHES := 32

## Marks in the alpha of a vertex colour that the scenery shader reads: glass
## that stays dark, the glass of a lamp, and between `LIT_GLASS_FIRST` and
## `LIT_GLASS_LAST` glass that is lit at night, the sooner the lower.
const DARK_GLASS := 0.75
const LAMP_GLASS := 0.0
const LIT_GLASS_FIRST := 0.3
const LIT_GLASS_LAST := 0.65

## The colours of house fronts, for each GroundData.Houses.
const PLASTER: Array[Array] = [
	[Color(0.93, 0.87, 0.75), Color(0.91, 0.78, 0.66), Color(0.78, 0.83, 0.76),
			Color(0.76, 0.81, 0.86), Color(0.86, 0.83, 0.79), Color(0.88, 0.72, 0.6),
			Color(0.9, 0.9, 0.86), Color(0.82, 0.76, 0.68)],
	[Color(0.62, 0.33, 0.26), Color(0.55, 0.3, 0.24), Color(0.68, 0.4, 0.3),
			Color(0.5, 0.28, 0.22), Color(0.72, 0.5, 0.38), Color(0.6, 0.38, 0.3),
			Color(0.58, 0.34, 0.3), Color(0.66, 0.44, 0.34)],
	[Color(0.72, 0.72, 0.7), Color(0.64, 0.65, 0.66), Color(0.78, 0.77, 0.74),
			Color(0.6, 0.62, 0.63), Color(0.7, 0.68, 0.66), Color(0.82, 0.82, 0.8),
			Color(0.66, 0.68, 0.7), Color(0.74, 0.73, 0.72)],
	[Color(0.93, 0.8, 0.52), Color(0.9, 0.68, 0.45), Color(0.86, 0.58, 0.4),
			Color(0.95, 0.87, 0.66), Color(0.82, 0.6, 0.42), Color(0.92, 0.74, 0.5),
			Color(0.88, 0.64, 0.5), Color(0.96, 0.84, 0.6)],
	[Color(0.9, 0.45, 0.4), Color(0.4, 0.62, 0.8), Color(0.95, 0.8, 0.35),
			Color(0.5, 0.75, 0.55), Color(0.85, 0.55, 0.75), Color(0.95, 0.62, 0.35),
			Color(0.45, 0.7, 0.72), Color(0.7, 0.6, 0.85)],
	[Color(0.95, 0.94, 0.9), Color(0.92, 0.9, 0.84), Color(0.9, 0.92, 0.92),
			Color(0.96, 0.93, 0.86), Color(0.88, 0.88, 0.86), Color(0.94, 0.92, 0.9),
			Color(0.9, 0.88, 0.82), Color(0.97, 0.96, 0.93)],
]
const AWNINGS: Array[Color] = [
	Color(0.78, 0.42, 0.3), Color(0.32, 0.5, 0.5), Color(0.86, 0.72, 0.38),
	Color(0.45, 0.52, 0.36), Color(0.62, 0.42, 0.52)]
const CAR_PAINT: Array[Color] = [
	Color(0.88, 0.88, 0.86), Color(0.58, 0.62, 0.66), Color(0.56, 0.64, 0.54),
	Color(0.8, 0.72, 0.56), Color(0.3, 0.33, 0.38), Color(0.72, 0.42, 0.32)]
## The colours of tree crowns, for each GroundData.Trees.
const LEAVES: Array[Array] = [
	[Color(0.28, 0.46, 0.25), Color(0.33, 0.52, 0.26), Color(0.24, 0.41, 0.27),
			Color(0.38, 0.54, 0.27)],
	[Color(0.8, 0.5, 0.18), Color(0.72, 0.32, 0.16), Color(0.85, 0.66, 0.22),
			Color(0.6, 0.47, 0.2)],
	[Color(0.95, 0.72, 0.8), Color(0.97, 0.86, 0.88), Color(0.9, 0.62, 0.74),
			Color(0.98, 0.93, 0.92)],
	[Color(0.16, 0.33, 0.24), Color(0.2, 0.38, 0.26), Color(0.14, 0.3, 0.22),
			Color(0.22, 0.4, 0.28)],
]
const STONE := Color(0.62, 0.6, 0.57)
const ROOF := Color(0.45, 0.4, 0.38)
const GLASS := Color(0.27, 0.36, 0.46)
const FRAME := Color(0.94, 0.93, 0.89)
const DOOR := Color(0.36, 0.25, 0.2)
const METAL := Color(0.22, 0.25, 0.27)
const WOOD := Color(0.63, 0.45, 0.28)
const TRUNK := Color(0.4, 0.31, 0.24)
const HEDGE := Color(0.25, 0.4, 0.24)
const LAMP_GLOW := Color(1.0, 0.86, 0.62)
const PAVING := Color(0.7, 0.68, 0.64)
const LAWN := Color(0.33, 0.5, 0.27)
const WATER := Color(0.2, 0.36, 0.4)
const EARTH := Color(0.42, 0.33, 0.24)
const GRAVEL := Color(0.68, 0.64, 0.56)

## The parts, for whoever wants to look at them or hide one.
var ground: MeshInstance3D
var houses: MeshInstance3D
var props: MeshInstance3D
var leaves: MeshInstance3D
var pools: MeshInstance3D
## The glow of the lamps on the masts of the cage, or null.
var halos: MeshInstance3D
## What was made in Blender, at the places that have it, or null.
var models: BakedPlace

## The ground whose surroundings are built.
var place: GroundData
## What a bridge or a roof of the surroundings keeps dry.
var shelter := AABB()
## Where every choice that is left to chance comes from. It starts from the
## ground's `details`, so a ground looks the same every time.
var rng := RandomNumberGenerator.new()
## What a scenery draws into: houses and other large things that cast no
## shadows on each other, things with shadows, crowns of trees and hedges
## (see the foliage shader for `mark`), and pools of lamp light.
var house_builder: MeshBuilder
var prop_builder: MeshBuilder
var leaf_builder: MeshBuilder
var pool_builder: MeshBuilder
## Half size of the cage with its fence.
var cage := Vector2.ZERO
## Edges of the island: its ends at +-`east`, the far side at `far`
## (negative z), the near side at `near`.
var east := 0.0
var far := 0.0
var near := 0.0
## What the island and the land beyond the streets are made of. Neither can
## be water; water is a patch.
var island_floor := Floor.SLABS
var island_colour := PAVING
var outside_floor := Floor.SLABS
var outside_colour := PAVING
## True draws a kerb around the island where no street runs past it.
var island_kerb := false
## Which streets there are: past the far side, the near side, the left end
## (negative x) and the right end.
var streets: Array[bool] = [true, true, true, true]
## How far below the island the land around it lies: 0 for a cage on the
## ground, some forty metres for one on a roof. The island is then all there
## is at the height of the pitch; streets and land beyond lie that far down.
var ground_drop := 0.0
## The part of the ground that is painted here, for a place whose ground was
## made in Blender: only what lies under the cage. Without a size it is all
## there is.
var painted_ground := Rect2()

var _materials: Array[ShaderMaterial] = []
var _pool_material := ShaderMaterial.new()
var _halo_material := ShaderMaterial.new()
var _patches: Array[Vector4] = []
var _patch_looks: Array[Vector4] = []


## Builds the surroundings of a ground, or of the usual one if none is
## given. Building again replaces what was there.
func build(pitch: Pitch, ground_data: GroundData = null) -> void:
	_clear()
	place = ground_data if ground_data != null else GroundData.new()
	rng.seed = place.details
	cage = Vector2(pitch.half_length + pitch.run_off + Pitch.FENCE_THICKNESS,
			pitch.half_width + pitch.run_off + Pitch.FENCE_THICKNESS)
	east = cage.x + END_MARGIN
	far = -cage.y - FAR_MARGIN
	near = cage.y + NEAR_MARGIN
	house_builder = MeshBuilder.new()
	prop_builder = MeshBuilder.new()
	leaf_builder = MeshBuilder.new()
	pool_builder = MeshBuilder.new()

	if place.masts:
		_build_masts()
	scenery_for(place.setting).build(self)
	for builder: MeshBuilder in [house_builder, prop_builder, leaf_builder, pool_builder]:
		builder.transform = Transform3D.IDENTITY
		builder.mark = 1.0

	_build_ground()
	var scenery := _material(SCENERY_SHADER)
	houses = _show("Houses", house_builder.commit(), scenery, false)
	props = _show("Props", prop_builder.commit(), scenery, true)
	leaves = _show("Leaves", leaf_builder.commit(), _material(FOLIAGE_SHADER), true)
	clear_away(place)
	_pool_material.shader = GLOW_SHADER
	pools = _show("Pools", pool_builder.commit(), _pool_material, false)
	set_lights(0.0, 0.0)


## The scenery that lays out surroundings of this kind (a
## GroundData.Setting).
static func scenery_for(setting: int) -> GroundScenery:
	match setting:
		GroundData.Setting.TERRACES:
			return TerracesScenery.new()
		GroundData.Setting.PARK:
			return ParkScenery.new()
		GroundData.Setting.HARBOUR:
			return HarbourScenery.new()
		GroundData.Setting.CANAL:
			return CanalScenery.new()
		GroundData.Setting.YARD:
			return YardScenery.new()
		GroundData.Setting.DEPOT:
			return DepotScenery.new()
		GroundData.Setting.SCHOOL:
			return SchoolScenery.new()
		GroundData.Setting.GARDENS:
			return GardensScenery.new()
		GroundData.Setting.UNDERPASS:
			return UnderpassScenery.new()
		GroundData.Setting.ROOFTOP:
			return RooftopScenery.new()
		GroundData.Setting.MARKET:
			return MarketScenery.new()
		GroundData.Setting.LOT:
			return LotScenery.new()
	return FlatsScenery.new()


## What falls on the surroundings, for those that have to know before the
## lights are set.
func set_weather(weather: Weather.Kind) -> void:
	for material in _materials:
		material.set_shader_parameter("shelter",
				Vector3(shelter.position.z, shelter.end.z, shelter.end.y))
	if models != null:
		models.set_weather(weather)


## `lamps` is how brightly street lamps and windows shine, `flood` how much
## light spills out of the cage; both run from 0 to 1.
func set_lights(lamps: float, flood: float) -> void:
	for material in _materials:
		material.set_shader_parameter("lamps", lamps)
		material.set_shader_parameter("flood", flood)
	_pool_material.set_shader_parameter("strength", 0.5 * smoothstep(0.3, 1.0, lamps))
	if pools != null:
		pools.visible = lamps > 0.3
	if halos != null:
		# The masts are switched on with the lamps of the street.
		_halo_material.set_shader_parameter("shining", lamps)
		halos.visible = lamps > 0.3
	if models != null:
		models.set_lights(lamps, flood)


## Takes away what lies about and what grows where something has been built
## at this ground, or brings it back.
func clear_away(built: GroundData) -> void:
	if models is LotModels:
		(models as LotModels).clear_away(Seating.is_built_up(built))
		(models as LotModels).lay_floors(Seating.floors(built))


## True if nothing of the surroundings stands at this point of the ground,
## `margin` metres around it.
func is_clear(point: Vector3, margin: float) -> bool:
	for part: MeshInstance3D in [props, houses]:
		if part == null or (part.mesh as ArrayMesh).get_surface_count() == 0:
			continue
		var arrays := (part.mesh as ArrayMesh).surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			if absf(vertex.x - point.x) < margin and absf(vertex.z - point.z) < margin \
					and vertex.y > 0.05:
				return false
	return models == null or models.is_clear(point, margin)


# --- for the sceneries: ground ---------------------------------------------------

## Paints a rectangle of other ground over what is there: lawns, water and
## beds with round corners and a kerb, the others plain. Patches are painted
## in the order they are added; there is room for `MAX_PATCHES`.
func add_patch(centre: Vector2, half_size: Vector2, floor: Floor, colour: Color) -> void:
	if _patches.size() >= MAX_PATCHES:
		return
	_patches.append(Vector4(centre.x, centre.y, half_size.x, half_size.y))
	_patch_looks.append(_look(colour, floor))


## A lawn, as a rectangle on the ground: its centre and half its size.
func add_lawn(centre: Vector2, half_size: Vector2) -> void:
	add_patch(centre, half_size, Floor.GRASS, LAWN)


## How many patches of ground have been added.
func patch_count() -> int:
	return _patches.size()


## Some of `sites`, in their order: all of them for an `amount` of 1, about
## half for 0.5, none for 0, thinned out evenly and the same way every time.
func some(amount: float, sites: Array) -> Array:
	var chosen := []
	for i in sites.size():
		if fposmod(i * 0.618034 + 0.31, 1.0) < amount:
			chosen.append(sites[i])
	return chosen


## The colours of house fronts at this ground.
func plaster() -> Array:
	return PLASTER[clampi(place.houses, 0, PLASTER.size() - 1)]


## The colours of tree crowns at this ground.
func foliage() -> Array:
	return LEAVES[clampi(place.tree_kind, 0, LEAVES.size() - 1)]


# --- for the sceneries: houses ---------------------------------------------------

## A row of houses wall to wall. It starts at `corner` and runs `length`
## metres to the right of somebody who stands in front of it; `turn` 0 makes
## it face positive z.
func row(corner: Vector3, turn: float, length: float, least_storeys: int, most_storeys: int,
		detailed: bool) -> void:
	var builder := house_builder
	var colours := plaster()
	var done := 0.0
	var last_colour := -1
	while done < length - 1.0:
		var width := minf(rng.randf_range(11.0, 17.0), length - done)
		if length - done - width < 8.0:
			width = length - done
		var colour := rng.randi_range(0, colours.size() - 1)
		if colour == last_colour:
			colour = (colour + 1) % colours.size()
		last_colour = colour
		builder.transform = Transform3D(Basis(Vector3.UP, turn), corner) \
				* Transform3D(Basis.IDENTITY, Vector3(done, 0.0, 0.0))
		house(width, rng.randf_range(11.0, 14.0), rng.randi_range(least_storeys, most_storeys),
				colours[colour], detailed)
		done += width
	builder.transform = Transform3D.IDENTITY


## One block of flats, at the transform of `house_builder`. Its front is
## `width` wide, starts at the origin and faces positive z; the house reaches
## `depth` metres back.
func house(width: float, depth: float, storeys: int, colour: Color, detailed: bool) -> void:
	var builder := house_builder
	var height := GROUND_FLOOR + (storeys - 1) * STOREY + 0.5
	builder.box_between(Vector3(0.0, 0.0, -depth), Vector3(width, height, 0.0), colour, ROOF)
	var base := colour.darkened(0.18).lerp(STONE, 0.35)
	builder.box_between(Vector3(-0.03, 0.0, -0.1), Vector3(width + 0.03, GROUND_FLOOR, 0.08), base)
	builder.box_between(Vector3(-0.06, GROUND_FLOOR - 0.1, -0.1),
			Vector3(width + 0.06, GROUND_FLOOR + 0.1, 0.16), FRAME)
	builder.box_between(Vector3(-0.15, height, -depth - 0.15),
			Vector3(width + 0.15, height + 0.45, 0.15), colour.lightened(0.12), ROOF)
	if rng.randf() < 0.7:
		var at := rng.randf_range(2.0, width - 4.0)
		builder.box_between(Vector3(at, height, -depth * 0.7),
				Vector3(at + 2.6, height + 2.3, -depth * 0.35), colour.darkened(0.1), ROOF)

	var bays := maxi(2, floori(width / 3.1))
	var bay := width / bays
	var balconies := rng.randi_range(0, 2) if detailed else 0
	var entrance := rng.randi_range(0, bays - 1)
	var awning: Color = AWNINGS[rng.randi_range(0, AWNINGS.size() - 1)]
	for b in bays:
		var x := (b + 0.5) * bay
		for storey in range(1, storeys):
			var sill := GROUND_FLOOR + (storey - 1) * STOREY + 0.95
			var with_balcony := balconies > 0 and b % (balconies + 1) == 0
			if with_balcony:
				window(x, sill - 0.75, 1.25, 2.25, detailed)
				builder.box_between(Vector3(x - 0.95, sill - 0.85, 0.0),
						Vector3(x + 0.95, sill - 0.73, 0.85), STONE)
				builder.box_between(Vector3(x - 0.95, sill - 0.73, 0.8),
						Vector3(x + 0.95, sill + 0.15, 0.85), METAL)
			else:
				window(x, sill, 1.25, 1.5, detailed)
		if not detailed:
			continue
		if b == entrance:
			builder.box_between(Vector3(x - 0.7, 0.0, 0.0), Vector3(x + 0.7, 2.5, 0.14), FRAME)
			builder.box_between(Vector3(x - 0.55, 0.0, 0.1), Vector3(x + 0.55, 2.2, 0.17), DOOR)
			glass(x, 2.24, 1.1, 0.2, 0.15, false)
		elif rng.randf() < 0.75:
			# A shop front with an awning.
			builder.box_between(Vector3(x - bay * 0.4, 0.45, 0.0),
					Vector3(x + bay * 0.4, 2.75, 0.13), METAL)
			glass(x, 0.55, bay * 0.8 - 0.2, 2.1, 0.14, true)
			if rng.randf() < 0.7:
				var stripes := 6
				for i in stripes:
					var from := x - bay * 0.42 + bay * 0.84 * i / stripes
					var to := from + bay * 0.84 / stripes
					builder.quad(Vector3(from, 2.6, 1.05), Vector3(to, 2.6, 1.05),
							Vector3(to, 3.05, 0.1), Vector3(from, 3.05, 0.1),
							awning if i % 2 == 0 else FRAME)
				builder.box_between(Vector3(x - bay * 0.42, 2.45, 1.02),
						Vector3(x + bay * 0.42, 2.6, 1.06), awning)
		else:
			window(x, 1.1, 1.25, 1.5, true)


## A window with its frame on a wall that faces positive z at the transform
## of `house_builder`, its sill at height `sill`.
func window(x: float, sill: float, width: float, height: float, framed: bool) -> void:
	if framed:
		house_builder.box_between(Vector3(x - width * 0.5 - 0.09, sill - 0.09, 0.0),
				Vector3(x + width * 0.5 + 0.09, sill + height + 0.09, 0.06), FRAME)
	glass(x, sill, width, height, 0.07 if framed else 0.01, rng.randf() < 0.5)


## A pane of glass on such a wall, `out` metres in front of it. A pane that
## `lights` shines at night.
func glass(x: float, bottom: float, width: float, height: float, out: float,
		lights: bool) -> void:
	var builder := house_builder
	builder.mark = rng.randf_range(LIT_GLASS_FIRST, LIT_GLASS_LAST) if lights else DARK_GLASS
	var colour := GLASS.lightened(rng.randf_range(0.0, 0.16))
	builder.quad(Vector3(x - width * 0.5, bottom, out), Vector3(x + width * 0.5, bottom, out),
			Vector3(x + width * 0.5, bottom + height, out),
			Vector3(x - width * 0.5, bottom + height, out), colour)
	builder.mark = 1.0


# --- for the sceneries: lights ---------------------------------------------------

## A lamp on a post whose arm reaches `over` the street.
func street_lamp(foot: Vector3, over: Vector3) -> void:
	var builder := prop_builder
	var top := foot + Vector3.UP * 5.4
	var head := top + over * 1.5 + Vector3.UP * 0.15
	builder.bar(foot, top, 0.085, METAL, 6, 0.06)
	builder.bar(top, head, 0.05, METAL, 6)
	var across := over.cross(Vector3.UP)
	var saved := builder.transform
	builder.transform = Transform3D(Basis(over, Vector3.UP, across), head)
	builder.box(Vector3(0.2, 0.0, 0.0), Vector3(0.75, 0.12, 0.3), METAL)
	builder.mark = LAMP_GLASS
	builder.box(Vector3(0.22, -0.075, 0.0), Vector3(0.6, 0.03, 0.22), Color.WHITE)
	builder.mark = 1.0
	builder.transform = saved
	pool(head + over * 0.2, 11.0)


## A low lamp with a globe, as along a path.
func globe_lamp(foot: Vector3) -> void:
	var builder := prop_builder
	builder.bar(foot, foot + Vector3.UP * 3.0, 0.05, METAL, 6)
	builder.mark = LAMP_GLASS
	builder.ellipsoid(foot + Vector3.UP * 3.2, Vector3(0.24, 0.24, 0.24), 8, 4, Color.WHITE)
	builder.mark = 1.0
	pool(foot, 7.0)


## A pool of light on the ground under `lamp`, `size` metres across.
func pool(lamp: Vector3, size: float) -> void:
	var h := size * 0.5
	var at := Vector3(lamp.x, 0.0, lamp.z)
	pool_builder.quad(at + Vector3(-h, 0.0, h), at + Vector3(h, 0.0, h),
			at + Vector3(h, 0.0, -h), at + Vector3(-h, 0.0, -h), LAMP_GLOW,
			Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0))


# --- for the sceneries: street furniture -------------------------------------------

## A bench with a litter bin beside it. Whoever sits on it looks along
## positive z, turned by `turn`.
func bench(at: Vector3, turn := 0.0) -> void:
	var builder := prop_builder
	builder.transform = Transform3D(Basis(Vector3.UP, turn) if turn != 0.0 else Basis.IDENTITY, at)
	for side: float in [-0.75, 0.75]:
		builder.box(Vector3(side, 0.22, 0.0), Vector3(0.07, 0.44, 0.42), METAL)
		builder.box(Vector3(side, 0.66, -0.2), Vector3(0.07, 0.46, 0.06), METAL)
	for i in 3:
		builder.box(Vector3(0.0, 0.46, -0.13 + i * 0.14), Vector3(1.8, 0.04, 0.12), WOOD)
	for i in 2:
		builder.box(Vector3(0.0, 0.66 + i * 0.16, -0.23), Vector3(1.8, 0.12, 0.04), WOOD)
	builder.bar(Vector3(1.35, 0.0, -0.05), Vector3(1.35, 0.8, -0.05), 0.2, METAL, 8)
	builder.bar(Vector3(1.35, 0.8, -0.05), Vector3(1.35, 0.84, -0.05), 0.22, STONE, 8)
	builder.transform = Transform3D.IDENTITY


## A snack kiosk in the ground's paint, its hatch towards positive z, turned
## by `turn`, with two standing tables in front and its light on the ground.
func kiosk(at: Vector3, turn := 0.0) -> void:
	var builder := prop_builder
	var wall := Color(0.9, 0.86, 0.76)
	var accent := place.accent
	builder.transform = Transform3D(Basis(Vector3.UP, turn) if turn != 0.0 else Basis.IDENTITY, at)
	builder.box_between(Vector3(-2.0, 0.0, -1.4), Vector3(2.0, 0.9, 1.4), accent)
	builder.box_between(Vector3(-2.0, 0.9, -1.4), Vector3(2.0, 2.6, 1.4), wall)
	builder.box_between(Vector3(-2.3, 2.6, -1.7), Vector3(2.3, 2.78, 1.9), accent.darkened(0.2))
	# The hatch, a counter under it and a striped awning over it.
	builder.box_between(Vector3(-1.5, 0.98, 1.4), Vector3(1.5, 2.2, 1.43), METAL)
	builder.mark = 0.3
	builder.quad(Vector3(-1.4, 1.05, 1.44), Vector3(1.4, 1.05, 1.44), Vector3(1.4, 2.12, 1.44),
			Vector3(-1.4, 2.12, 1.44), Color(0.36, 0.3, 0.26))
	builder.mark = 1.0
	builder.box_between(Vector3(-1.6, 0.92, 1.4), Vector3(1.6, 0.99, 1.75), WOOD)
	var stripes := 8
	for i in stripes:
		var from := -1.8 + 3.6 * i / stripes
		var to := from + 3.6 / stripes
		builder.quad(Vector3(from, 2.05, 2.55), Vector3(to, 2.05, 2.55), Vector3(to, 2.55, 1.42),
				Vector3(from, 2.55, 1.42), accent if i % 2 == 0 else FRAME)
		builder.quad(Vector3(from, 2.55, 1.42), Vector3(to, 2.55, 1.42), Vector3(to, 2.05, 2.55),
				Vector3(from, 2.05, 2.55), (accent if i % 2 == 0 else FRAME).darkened(0.25))
	# A door at the side and standing tables in front.
	builder.box_between(Vector3(2.0, 0.0, -0.9), Vector3(2.03, 2.05, -0.05), DOOR)
	for x: float in [-1.2, 3.1]:
		builder.bar(Vector3(x, 0.0, 3.3), Vector3(x, 1.05, 3.3), 0.04, METAL, 6)
		builder.bar(Vector3(x, 1.05, 3.3), Vector3(x, 1.09, 3.3), 0.36, FRAME, 10)
		builder.bar(Vector3(x, 0.0, 3.3), Vector3(x, 0.03, 3.3), 0.24, METAL, 8)
	pool(builder.transform * Vector3(0.0, 0.0, 2.6), 8.0)
	builder.transform = Transform3D.IDENTITY


## One stand of a bicycle rack, to lean a bicycle against.
func bicycle_stand(at: Vector3) -> void:
	prop_builder.bar(at + Vector3(-0.2, 0.0, -0.5), at + Vector3(-0.2, 0.75, -0.5), 0.025,
			METAL, 5)
	prop_builder.bar(at + Vector3(-0.2, 0.75, -0.5), at + Vector3(-0.2, 0.75, 0.1), 0.025,
			METAL, 5)


## A bicycle at the transform of `prop_builder`. It stands at the origin and
## points along positive x.
func bicycle(paint: Color) -> void:
	var builder := prop_builder
	var radius := 0.33
	var rear := Vector3(-0.52, radius, 0.0)
	var front := Vector3(0.52, radius, 0.0)
	var tyre := Color(0.12, 0.12, 0.13)
	for hub: Vector3 in [rear, front]:
		var steps := 12
		for i in steps:
			var a := TAU * i / steps
			var b := TAU * (i + 1) / steps
			builder.bar(hub + Vector3(cos(a), sin(a), 0.0) * radius,
					hub + Vector3(cos(b), sin(b), 0.0) * radius, 0.022, tyre, 4)
		for i in 4:
			var a := PI * i / 4.0
			var spoke := Vector3(cos(a), sin(a), 0.0) * radius
			builder.bar(hub - spoke, hub + spoke, 0.006, STONE, 3)
	var crank := Vector3(-0.08, 0.3, 0.0)
	var seat := Vector3(-0.22, 0.84, 0.0)
	var steer := Vector3(0.36, 0.86, 0.0)
	builder.bar(crank, seat, 0.02, paint, 5)
	builder.bar(crank, steer + Vector3(0.02, -0.14, 0.0), 0.022, paint, 5)
	builder.bar(seat + Vector3(0.03, -0.1, 0.0), steer + Vector3(0.0, -0.06, 0.0), 0.02, paint, 5)
	builder.bar(crank, rear, 0.014, paint, 4)
	builder.bar(seat + Vector3(0.03, -0.1, 0.0), rear, 0.014, paint, 4)
	builder.bar(steer + Vector3(-0.03, 0.08, 0.0), front, 0.018, paint, 5)
	builder.bar(steer + Vector3(-0.03, 0.08, -0.26), steer + Vector3(-0.03, 0.08, 0.26), 0.014,
			METAL, 4)
	builder.box(seat + Vector3(-0.02, 0.05, 0.0), Vector3(0.26, 0.05, 0.13), tyre)


## A small car at the transform of `prop_builder`. It stands at the origin
## and points along positive x.
func car(paint: Color) -> void:
	var builder := prop_builder
	var tyre := Color(0.1, 0.1, 0.11)
	builder.box_between(Vector3(-2.0, 0.3, -0.84), Vector3(2.0, 0.86, 0.84), paint)
	builder.box_between(Vector3(-2.06, 0.3, -0.8), Vector3(2.06, 0.5, 0.8), METAL)
	# The cabin narrows towards its roof.
	var low := Vector3(1.25, 0.86, 0.8)
	var high := Vector3(0.85, 1.42, 0.68)
	var back := -0.25
	var pane := GLASS.darkened(0.25)
	builder.quad(Vector3(back - high.x, high.y, high.z), Vector3(back + high.x, high.y, high.z),
			Vector3(back + high.x, high.y, -high.z), Vector3(back - high.x, high.y, -high.z), paint)
	builder.mark = DARK_GLASS
	for z_sign: float in [-1.0, 1.0]:
		var a := Vector3(back - low.x, low.y, z_sign * low.z)
		var b := Vector3(back + low.x, low.y, z_sign * low.z)
		var c := Vector3(back + high.x, high.y, z_sign * high.z)
		var d := Vector3(back - high.x, high.y, z_sign * high.z)
		if z_sign > 0.0:
			builder.quad(a, b, c, d, pane)
		else:
			builder.quad(b, a, d, c, pane)
	builder.quad(Vector3(back + low.x, low.y, low.z), Vector3(back + low.x, low.y, -low.z),
			Vector3(back + high.x, high.y, -high.z), Vector3(back + high.x, high.y, high.z), pane)
	builder.quad(Vector3(back - low.x, low.y, -low.z), Vector3(back - low.x, low.y, low.z),
			Vector3(back - high.x, high.y, high.z), Vector3(back - high.x, high.y, -high.z), pane)
	builder.mark = 1.0
	for x: float in [-1.25, 1.25]:
		for z_sign: float in [-1.0, 1.0]:
			builder.bar(Vector3(x, 0.32, z_sign * 0.62), Vector3(x, 0.32, z_sign * 0.86), 0.32,
					tyre, 10)
	for z: float in [-0.6, 0.6]:
		builder.box(Vector3(2.0, 0.66, z), Vector3(0.05, 0.12, 0.3), FRAME)
		builder.box(Vector3(-2.0, 0.66, z), Vector3(0.05, 0.12, 0.3), Color(0.7, 0.2, 0.18))


# --- for the sceneries: trees and hedges -------------------------------------------

## A tree of the ground's kind, about `height` metres tall. Firs come out
## half as tall again.
func tree(foot: Vector3, height: float) -> void:
	if place.tree_kind == GroundData.Trees.FIRS:
		_fir(foot, height * 1.5)
		return
	var colours := foliage()
	var fork := height * 0.42
	prop_builder.bar(foot, foot + Vector3.UP * (fork + 0.6), 0.16, TRUNK, 6, 0.08)
	var crown := height - fork
	var colour: Color = colours[rng.randi_range(0, colours.size() - 1)]
	var blobs := 3
	for i in blobs:
		var size := crown * rng.randf_range(0.42, 0.56) * (1.0 if i == 0 else 0.78)
		var centre := foot + Vector3.UP * (fork + crown * 0.5)
		if i > 0:
			var angle := rng.randf() * TAU
			centre += Vector3(cos(angle), rng.randf_range(-0.25, 0.3), sin(angle)) * crown * 0.3
		leaf_builder.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), centre)
		leaf_builder.mark = clampf(0.45 + 0.2 * i, 0.0, 1.0)
		leaf_builder.ellipsoid(Vector3.ZERO, Vector3(size, size * 0.88, size), 7, 4,
				colour.lightened(rng.randf_range(-0.05, 0.08)), 0.0, PI, false)
	leaf_builder.mark = 1.0
	leaf_builder.transform = Transform3D.IDENTITY


## A hedge between two opposite corners.
func hedge(corner_1: Vector3, corner_2: Vector3) -> void:
	leaf_builder.mark = 0.0
	leaf_builder.box_between(corner_1, corner_2, HEDGE, HEDGE.lightened(0.1))
	leaf_builder.mark = 1.0


# --- what every ground has ----------------------------------------------------------

func _fir(foot: Vector3, height: float) -> void:
	var colours := foliage()
	prop_builder.bar(foot, foot + Vector3.UP * height * 0.3, 0.14, TRUNK, 6, 0.09)
	var colour: Color = colours[rng.randi_range(0, colours.size() - 1)]
	leaf_builder.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), foot)
	for tier in 3:
		var radius := height * (0.25 - 0.055 * tier)
		var rings: Array[MeshBuilder.Ring] = [
			MeshBuilder.Ring.new(height * (0.16 + 0.24 * tier), radius, radius,
					colour.lightened(0.05 * tier)),
			MeshBuilder.Ring.new(height * (0.56 + 0.22 * tier), 0.0, 0.0, colour)]
		leaf_builder.mark = 0.2 + 0.3 * tier
		leaf_builder.loft(rings, 7, false)
	leaf_builder.mark = 1.0
	leaf_builder.transform = Transform3D.IDENTITY


## A mast with three floodlights at every corner of the cage.
func _build_masts() -> void:
	var builder := prop_builder
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x_sign: float in [-1.0, 1.0]:
		for z_sign: float in [-1.0, 1.0]:
			var foot := Vector3(x_sign * (cage.x + 0.7), 0.0, z_sign * (cage.y + 0.7))
			var top := foot + Vector3.UP * MAST_HEIGHT
			builder.box(foot + Vector3.UP * 0.2, Vector3(0.5, 0.4, 0.5), STONE)
			builder.bar(foot, top, 0.11, METAL, 8, 0.07)
			# The lights look at the middle of the pitch.
			var aim := Vector3(-foot.x, -MAST_HEIGHT, -foot.z).normalized()
			var across := aim.cross(Vector3.UP).normalized()
			builder.bar(top - across * 0.9, top + across * 0.9, 0.05, METAL, 6)
			var facing := Basis(across, across.cross(aim), aim)
			FloodlightsView.add_halo(glow, Transform3D(facing, top + aim * 0.3), Vector2(5.0, 0.3))
			for i in [-1, 0, 1]:
				var saved := builder.transform
				builder.transform = Transform3D(Basis(across, across.cross(aim), -aim),
						top + across * (i * 0.65) + aim * 0.12 + Vector3.UP * 0.05)
				builder.box(Vector3.ZERO, Vector3(0.5, 0.34, 0.2), METAL)
				builder.mark = LAMP_GLASS
				FloodlightsView.add_halo(glow, Transform3D(facing,
						builder.transform.origin + aim * 0.15), Vector2(1.3, 0.55))
				builder.quad(Vector3(-0.21, -0.13, -0.105), Vector3(-0.21, 0.13, -0.105),
						Vector3(0.21, 0.13, -0.105), Vector3(0.21, -0.13, -0.105), Color.WHITE)
				builder.mark = 1.0
				builder.transform = saved
	_halo_material.shader = FloodlightsView.HALO_SHADER
	_halo_material.set_shader_parameter("shine", MatchLighting.CAGE_LAMP)
	halos = MeshInstance3D.new()
	halos.name = "MastHalos"
	halos.mesh = glow.commit()
	halos.material_override = _halo_material
	halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halos.custom_aabb = halos.mesh.get_aabb().grow(6.0)
	add_child(halos)


## Puts up what was made in Blender for this place.
func add_models(made: BakedPlace) -> void:
	models = made
	add_child(models)
	models.build(self)


func _build_ground() -> void:
	var plane: Mesh = PlaneMesh.new()
	(plane as PlaneMesh).size = Vector2(700.0, 700.0)
	if painted_ground.has_area():
		(plane as PlaneMesh).size = painted_ground.size
	if ground_drop > 0.0:
		# The island up here, and the land around it far below.
		var builder := MeshBuilder.new()
		builder.quad(Vector3(-east, 0.0, near), Vector3(east, 0.0, near),
				Vector3(east, 0.0, far), Vector3(-east, 0.0, far), Color.WHITE)
		builder.quad(Vector3(-350.0, -ground_drop, 350.0), Vector3(350.0, -ground_drop, 350.0),
				Vector3(350.0, -ground_drop, -350.0), Vector3(-350.0, -ground_drop, -350.0),
				Color.WHITE)
		plane = builder.commit()
	var material := _material(GROUND_SHADER)
	var centre := Vector2(0.0, (far + near) * 0.5)
	material.set_shader_parameter("island", Vector4(centre.x, centre.y, east, (near - far) * 0.5))
	material.set_shader_parameter("street_width", STREET_WIDTH)
	material.set_shader_parameter("streets", Vector4(float(streets[0]), float(streets[1]),
			float(streets[2]), float(streets[3])))
	material.set_shader_parameter("island_look", _look(island_colour, island_floor))
	material.set_shader_parameter("outside_look", _look(outside_colour, outside_floor))
	material.set_shader_parameter("island_kerb", 1.0 if island_kerb else 0.0)
	var patches := PackedVector4Array(_patches)
	var looks := PackedVector4Array(_patch_looks)
	patches.resize(MAX_PATCHES)
	looks.resize(MAX_PATCHES)
	material.set_shader_parameter("patches", patches)
	material.set_shader_parameter("patch_look", looks)
	material.set_shader_parameter("patch_count", _patches.size())
	material.set_shader_parameter("noise", PitchView.noise_texture(64, 9))
	ground = _show("Ground", plane, material, false)
	ground.position.y = -0.02
	if painted_ground.has_area():
		var middle := painted_ground.get_center()
		ground.position += Vector3(middle.x, 0.0, middle.y)


## A colour and a kind of ground as the ground shader wants them.
func _look(colour: Color, floor: Floor) -> Vector4:
	var linear := colour.srgb_to_linear()
	return Vector4(linear.r, linear.g, linear.b, float(floor))


func _clear() -> void:
	halos = null
	for part in get_children():
		remove_child(part)
		part.free()
	models = null
	_materials.clear()
	_patches.clear()
	_patch_looks.clear()
	island_floor = Floor.SLABS
	island_colour = PAVING
	outside_floor = Floor.SLABS
	outside_colour = PAVING
	island_kerb = false
	ground_drop = 0.0
	painted_ground = Rect2()
	streets = [true, true, true, true]


func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("flood_reach", cage * 1.75)
	_materials.append(material)
	return material


func _show(part: String, mesh: Mesh, material: Material, shadows: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.layers = MatchLighting.SURROUNDINGS_LAYER
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
