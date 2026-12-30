# SPDX-License-Identifier: GPL-2.0-or-later
class_name StandsView
extends Node3D
## What has been built for those who watch at an empty lot: benches, a stand
## on each side of the pitch and in its corners, a kiosk and advertising boards. Where everything
## is says Seating; the parts were modelled in Blender (blender/stands/, whose
## plan.py has the same measures).
##
## A stand looks different with every tier: planks on scaffold tubes, then
## steel with plastic seats, then a deck and a roof over that. Each is one mesh
## in the frame of its side, with one more for the seats and one for what one
## sees through.
##
## A corner is made of two arms and a wedge. Where it goes on in the look of the
## stand beside it, that one has no end; where it is lower, the stand keeps it.
## The teams come in through the corner in the north-west, and the kiosk stands
## behind that one.

const MODELS := preload("res://art/models/stands/stands.glb")
const LOOK_TILES := preload("res://art/models/stands/tiles_look.webp")
const SURFACE_TILES := preload("res://art/models/stands/tiles_surface.webp")
const SIGNS := preload("res://art/models/stands/signs.webp")
const SHADER := preload("res://match/shaders/stands.gdshader")
const SEATS_SHADER := preload("res://match/shaders/stands_seats.gdshader")
const VEIL_SHADER := preload("res://match/shaders/stands_veil.gdshader")
const GLOW_SHADER := preload("res://match/shaders/glow.gdshader")

const SOLID := "solid"
const VEIL := "veil"
## How many advertising boards there are to pick from.
const ADVERT_KINDS := 8
## The boards stand this far in front of the enclosure and lean back so much.
const ADVERT_FOOT := 0.14
const ADVERT_LEAN := 8.0
## The lamps under the roof and under the deck: how high, how far back.
const ROOF_LAMP := Vector2(7.42, 4.42)
const DECK_LAMP := Vector2(3.98, 4.7)
## The lamp outside over the door of each block.
const DOOR_LAMP := Vector2(7.1, 6.75)
## The lamps on the back wall of a corner: along each of its arms, from where it
## begins, and in both halves of its wedge, from the corner of the cage: how far
## for an angular one, at which angle for a round one.
const ARM_LAMPS := {"Way": [1.8, 5.34], "Short": [1.65, 1.65]}
const ARM_LAMP := Vector2(4.05, 6.95)
const WEDGE_LAMP := Vector2(2.9, 7.05)
const WEDGE_ALONG := 1.75
const WEDGE_ANGLES: Array[float] = [15.0, 74.0]
## The most lamps that light one material.
const MOST_LAMPS := 8
## The lamps in the way in, for every tier of its corner: how high, how far
## back the first and the last one are, and how strong.
const TUNNEL_LAMPS: Array[Vector4] = [
	Vector4(2.8, 2.0, 3.9, 0.5), Vector4(2.85, 2.1, 4.2, 0.6), Vector4(2.45, 2.3, 6.2, 0.6)]
## How bright they are by day.
const TUNNEL_BY_DAY := 0.75
## The lights on a string over the yard behind the corner, from the kiosk.
const YARD_LAMPS: Array[Array] = [
	[Vector3(-2.3, 2.6, 3.3), Vector3(2.3, 2.6, 3.3), 0.9],
	[Vector3(0.0, 2.7, 2.2), Vector3(0.0, 2.7, 2.2), 0.5]]
## For every kiosk its lamp, from its middle: from one end to the other, how
## strong it is, and the pool of light on the ground: its middle and its size.
const KIOSK_LAMPS: Array[Dictionary] = [
	{"from": Vector3(-0.8, 0.92, 0.2), "to": Vector3(-0.8, 0.92, 0.2), "power": 0.5,
			"pool": Vector3(-0.3, 0.0, 0.6), "size": 4.5},
	{"from": Vector3(-0.15, 1.96, 1.0), "to": Vector3(-0.15, 1.96, 1.0), "power": 1.6,
			"pool": Vector3(-0.15, 0.0, 1.5), "size": 6.5, "inside": Vector3(0.0, 1.95, -0.4)},
	{"from": Vector3(-1.7, 1.98, 1.36), "to": Vector3(0.4, 1.98, 1.36), "power": 1.9,
			"pool": Vector3(-0.2, 0.0, 1.6), "size": 7.0, "inside": Vector3(-0.7, 2.2, -0.3)}]
const LAMP_GLOW := Color(1.0, 0.86, 0.62)
## What a faded seat goes towards.
const BLEACHED := Color(0.86, 0.85, 0.81)

## Banners of the businesses that have a board at the pitch hang outside, on the
## wall of a stand with three tiers: how high, how far back, how large and where
## in a block or on an arm.
const BANNER := Vector2(3.32, 6.64)
const BANNER_SIZE := 0.62
const BANNER_BLOCK := -4.4
const BANNER_WAY := -1.85
## So many blocks in a row have something else at the foot of the wall outside.
const FOOT_KINDS := 4
## What says that a part is turned round, so that its right is its left.
const TURNED := " turned"

## The modelled parts by name, and what was put together from them: the same
## stand is needed again whenever something else at the ground changes.
static var _parts := {}
static var _composed := {}

## Where the seats are that were put up, along positive z looking at the pitch.
var seats: Array[Transform3D] = []

var _materials: Array[ShaderMaterial] = []
var _solid: Array[GeometryInstance3D] = []
## What the camera of a match would look through: the upper tier of the south
## stand, and what closes the corners beside it as long as that is away.
var _over_camera: Array[Node3D] = []
var _cuts: Array[Node3D] = []
var _veil := ShaderMaterial.new()
var _pool: MeshInstance3D
var _pool_material: ShaderMaterial


func _init() -> void:
	_veil.shader = VEIL_SHADER


## Puts up what this ground has. During a match the camera looks over the
## south stand, so that one is drawn without its upper tier then.
func build(ground: GroundData, in_match: bool) -> void:
	for part in get_children():
		remove_child(part)
		part.free()
	seats.clear()
	_materials.clear()
	_solid.clear()
	_over_camera.clear()
	_cuts.clear()
	_pool = null
	if not Seating.is_open(ground):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = ground.details
	var places := Seating.places(ground)
	for side: Seating.Stand in Seating.Stand.values():
		var reached := Seating.tiers(ground, side)
		if reached > 0:
			_build_stand(ground, side, reached, places, rng)
	for corner: Seating.Quarter in Seating.Quarter.values():
		var reached := Seating.corner_tiers(ground, corner)
		if reached > 0:
			_build_corner(ground, corner, reached, places, rng)
	if Seating.corner_tiers(ground, Seating.TUNNEL) > 0:
		_build_tunnel(ground)
	_build_small(ground)
	if ground.kiosk > 0:
		_build_kiosk(ground)
	set_in_match(in_match)
	set_lights(0.0, 0.0)


## Hides what the camera of a match looks over, or shows it again: the deck
## and the roof of the south stand.
func set_in_match(in_match: bool) -> void:
	for part in _over_camera:
		part.visible = not in_match
	for part in _cuts:
		part.visible = in_match


## As StadiumView.set_lights.
func set_lights(lamps: float, flood: float) -> void:
	for material in _materials:
		material.set_shader_parameter("lamps", lamps)
		material.set_shader_parameter("flood", flood)
	# At night the light of the pitch comes from its masts, not from the one
	# direction that stands in for them: a roof would throw a shadow there is none.
	var shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lamps < 0.8 \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in _solid:
		part.cast_shadow = shadows
	if _pool != null:
		_pool.visible = lamps > 0.3
		_pool_material.set_shader_parameter("strength", 0.5 * smoothstep(0.3, 1.0, lamps))


## The advertising boards of a ground, as numbers from 1: always the same ones
## in the same order.
static func adverts(ground: GroundData) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = ground.details * 31 + 7
	var left: Array = range(1, ADVERT_KINDS + 1)
	var picked: Array[int] = []
	for i in mini(ground.adverts, Seating.ADVERTS.size()):
		picked.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return picked


## One of the modelled parts, by its name in the model.
static func model(part: String) -> Mesh:
	if _parts.is_empty():
		var scene := MODELS.instantiate()
		for node in scene.find_children("*", "MeshInstance3D", true, false):
			_parts[str(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	if not _parts.has(part):
		_parts[part] = _turned(_parts[part.trim_suffix(TURNED)])
	return _parts[part]


## The same mesh with its right on its left.
static func _turned(mesh: ArrayMesh) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
			var from: PackedVector3Array = arrays[kind]
			for i in from.size():
				from[i].x = -from[i].x
			arrays[kind] = from
		# What was seen from the front would be seen from behind.
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		order.reverse()
		arrays[Mesh.ARRAY_INDEX] = order
		arrays[Mesh.ARRAY_TANGENT] = null
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(surface, mesh.surface_get_material(surface))
	return made


func _build_stand(ground: GroundData, side: Seating.Stand, reached: int,
		places: Array[Seating.Place], rng: RandomNumberGenerator) -> void:
	var frame := Seating.side_frame(side)
	var decked := reached >= Seating.TIERS
	var south := side == Seating.Stand.SOUTH
	var part: String = Seating.SIDE_KEYS[side]
	var lower := "Planks" if reached == 1 else "Steel"
	var kinds: Array[Array] = [[part, [lower]]]
	if decked and south:
		kinds.append([part + "_upper", ["Upper"]])
	elif decked:
		kinds = [[part, [lower, "Upper"]]]
	for kind: Array in kinds:
		var material := _paint(SHADER, ground)
		if decked:
			_light_stand(material, side)
		var made := _show(kind[0], _stand_mesh(kind[1], ground, side), material, frame)
		if south and (kind[1] as Array).has("Upper"):
			_over_camera.append(made)
	if reached < 2:
		return
	var low: Array[Seating.Place] = []
	var high: Array[Seating.Place] = []
	for place in places:
		if place.kind == Seating.Kind.SEAT and place.side == side and place.corner < 0:
			(high if place.tier == Seating.TIERS else low).append(place)
	if south:
		_show_seats(part, low, ground, decked, rng)
		if decked:
			_over_camera.append(_show_seats(part + "_upper", high, ground, decked, rng))
	else:
		low.append_array(high)
		_show_seats(part, low, ground, decked, rng)


## The blocks of a stand side by side, and what closes it at both ends unless
## it goes on around the corner there.
static func _stand_mesh(looks: Array, ground: GroundData, side: Seating.Stand) -> ArrayMesh:
	var blocks := Seating.blocks(side)
	var beside := {"Left": _corner_looks(ground, (side + 3) % 4 as Seating.Quarter),
			"Right": _corner_looks(ground, side as int as Seating.Quarter)}
	var parts: Array[Array] = []
	var key := " ".join(PackedStringArray(looks)) + " %d" % blocks.size()
	var banners := adverts(ground)
	for look: String in looks:
		for i in blocks.size():
			parts.append([look, _along(blocks[i])])
			if look == "Upper":
				var foot := foot_of(side, i)
				parts.append([foot, _along(blocks[i])])
				key += " " + foot
			if look == "Upper" and not banners.is_empty():
				var kind := banners[(side + i * 2) % banners.size()]
				parts.append(_banner(kind, blocks[i] + BANNER_BLOCK))
				key += " %d" % kind
		for end: String in beside:
			var at := _along(blocks[0] if end == "Left" else blocks[-1])
			var goes_on: PackedStringArray = beside[end]
			if not goes_on.has(look):
				parts.append([look + end, at])
				key += " " + look + end
			if goes_on.is_empty() and look != "Upper":
				parts.append([look + "Beside" + end, at])
				key += " Beside" + end
	return _compose(key, parts)


## What is at the foot of the wall outside, behind a block of a stand: doors,
## posters or bins, and never the same beside each other.
static func foot_of(side: Seating.Stand, block: int) -> String:
	var before := 0
	for i in side:
		before += Seating.blocks(i as Seating.Stand).size()
	return "Foot%d" % (1 + (before + block) % FOOT_KINDS)


## An advertising board on the outside of the wall.
static func _banner(kind: int, along: float) -> Array:
	return ["Advert%d" % kind, Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * BANNER_SIZE),
			Vector3(along, BANNER.x, -BANNER.y))]


## The looks a stand with so many tiers is made of.
static func _looks(reached: int) -> PackedStringArray:
	return PackedStringArray([[], ["Planks"], ["Steel"], ["Steel", "Upper"]][reached])


static func _corner_looks(ground: GroundData, corner: Seating.Quarter) -> PackedStringArray:
	return _looks(Seating.corner_tiers(ground, corner))


static func _along(along: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(along, 0.0, 0.0))


## A corner in the frame of the corner of the cage: its lower rows, and what is
## over them. Of the southern corners the camera of a match looks over all that
## belongs to the south side; what is left of the arm behind the goal is closed
## then.
func _build_corner(ground: GroundData, corner: Seating.Quarter, reached: int,
		places: Array[Seating.Place], rng: RandomNumberGenerator) -> void:
	var frame := Seating.corner_frame(corner)
	var part: String = Seating.CORNER_KEYS[corner]
	var decked := reached >= Seating.TIERS
	var sides := Seating.sides_of(corner)
	var south := decked and Seating.Stand.SOUTH in sides
	var round_one := ground.corner_shape == Seating.Shape.ROUND
	var wedge := "Round" if round_one else "Angular"
	var here: Array[Array] = []
	var over: Array[Array] = []
	var key := "%s %d %s" % [part, reached, wedge]
	var banners := adverts(ground)
	for look in _looks(reached):
		var hidden := south and look == "Upper"
		for i in 2:
			var long := sides[i] == Seating.Stand.NORTH or sides[i] == Seating.Stand.SOUTH
			var arm := look + ("Long" if long else "Short") + ("" if i == 0 else TURNED)
			var at := _arm_place(corner, i)
			var list := over if hidden and long else here
			if Seating.has_tunnel(corner, sides[i]):
				arm = look + "Way"
				if look == "Upper" and not banners.is_empty():
					var banner := _banner(banners[-1], BANNER_WAY)
					list.append([banner[0], at * (banner[1] as Transform3D)])
					key += " %d" % banners[-1]
			list.append([arm, at])
			# The last frame of the stand holds the arm as well, if it has one.
			if i == 0 or not _looks(Seating.tiers(ground, sides[i])).has(look):
				list.append([look + "Post", at])
				key += " Post%d" % i
		(over if hidden else here).append([look + wedge, Transform3D.IDENTITY])
	var material := _paint(SHADER, ground)
	material.set_shader_parameter("round_corners", float(round_one))
	if decked:
		_light_corner(material, corner, round_one)
	_show(part, _compose(key, here), material, frame)
	if south:
		_over_camera.append(_show(part + "_upper", _compose(key + " over", over), material, frame))
		var end := 0 if sides[1] == Seating.Stand.SOUTH else 1
		var cut := "UpperCut" + ("" if end == 0 else TURNED)
		_cuts.append(_show(part + "_cut", _compose(key + " cut", [[cut, _arm_place(corner, end)]]),
				material, frame))
	if reached < 2:
		return
	var low: Array[Seating.Place] = []
	var high: Array[Seating.Place] = []
	for place in places:
		if place.kind == Seating.Kind.SEAT and place.corner == corner:
			(high if south and place.tier == Seating.TIERS and place.side == Seating.Stand.SOUTH
					else low).append(place)
	_show_seats(part, low, ground, decked, rng)
	if south:
		_over_camera.append(_show_seats(part + "_upper", high, ground, decked, rng))


## Where the arm along the first or the second side of a corner begins, in the
## frame of that corner.
static func _arm_place(corner: Seating.Quarter, i: int) -> Transform3D:
	var side := Seating.sides_of(corner)[i]
	return Seating.corner_frame(corner).affine_inverse() * Seating.side_frame(side) \
			* _along(Seating.half_stand(side) * (1.0 if i == 0 else -1.0))


## Every seat in a paint of its own: the lower ones came second hand in two
## paints, those of the upper tier were bought for this ground.
func _show_seats(part: String, places: Array[Seating.Place], ground: GroundData, decked: bool,
		rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	# The Compatibility renderer takes the colours of the mesh for black without
	# colours for its copies.
	copies.use_colors = true
	copies.use_custom_data = true
	copies.mesh = model("Seat")
	copies.instance_count = places.size()
	var bounds := AABB()
	for i in places.size():
		var place := places[i]
		var section := _section(place) + place.tier
		var upper := place.tier == Seating.TIERS
		var paint := ground.accent
		if not upper and (posmod(section, 2) == 0) != (rng.randf() < 0.05):
			paint = ground.board_colour
		paint = paint.lerp(BLEACHED, rng.randf_range(0.0, 0.05) if upper
				else rng.randf_range(0.04, 0.3))
		paint = paint.darkened(rng.randf_range(0.0, 0.08))
		var at := place.at * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.025, 0.025)),
				Vector3.ZERO)
		copies.set_instance_transform(i, at)
		copies.set_instance_color(i, Color.WHITE)
		copies.set_instance_custom_data(i, Color(paint, 1.0))
		seats.append(at)
		bounds = AABB(at.origin, Vector3.ZERO) if i == 0 else bounds.expand(at.origin)
	var node := MultiMeshInstance3D.new()
	node.name = part.to_pascal_case() + "Seats"
	node.multimesh = copies
	node.material_override = _paint(SEATS_SHADER, ground)
	(node.material_override as ShaderMaterial).set_shader_parameter("decked", float(decked))
	if decked and places[0].corner >= 0:
		var round_one := ground.corner_shape == Seating.Shape.ROUND
		(node.material_override as ShaderMaterial).set_shader_parameter(
				"round_corners", float(round_one))
		_light_corner(node.material_override, places[0].corner as Seating.Quarter, round_one)
	elif decked:
		_light_stand(node.material_override, places[0].side)
	# The floor under them has their shade already.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = bounds.grow(0.9)
	add_child(node)
	return node


## Which of the parts of a stand, from left to right, a seat is in: they take
## turns with their paints.
static func _section(place: Seating.Place) -> int:
	var along := (Seating.side_frame(place.side).affine_inverse() * place.at.origin).x
	if place.corner < 0:
		return floori(along / (Seating.BLOCK_WIDTH * 0.5))
	var half := Seating.half_stand(place.side)
	if absf(along) < Seating.half_side(place.side):
		var parts := floori(half / (Seating.BLOCK_WIDTH * 0.5))
		return parts if along > 0.0 else -parts - 1
	var at := Seating.corner_frame(place.corner as Seating.Quarter).affine_inverse() * place.at.origin
	return 1 if -at.z > at.x else 2


## Tells a material of the deck and the roof over it, and of their lamps.
func _light_stand(material: ShaderMaterial, side: Seating.Stand) -> void:
	material.set_shader_parameter("decked", 1.0)
	var frame := Seating.side_frame(side)
	var blocks := Seating.blocks(side)
	var half := Seating.BLOCK_WIDTH * 0.5 * blocks.size() - 1.0
	var lamps: Array = [ROOF_LAMP, DECK_LAMP].map(func(lamp: Vector2) -> Array:
		return [frame * Vector3(-half, lamp.x, -lamp.y), frame * Vector3(half, lamp.x, -lamp.y), 1.1])
	for block in blocks:
		var at := frame * Vector3(block, DOOR_LAMP.x, -DOOR_LAMP.y)
		lamps.append([at, at, 0.35])
	_light(material, lamps)


## The same for a corner: its lamps are in two lines that meet in the wedge.
func _light_corner(material: ShaderMaterial, corner: Seating.Quarter, round_one: bool) -> void:
	material.set_shader_parameter("decked", 1.0)
	var frame := Seating.corner_frame(corner)
	var lamps: Array = []
	for lamp: Vector3 in [Vector3(ROOF_LAMP.x, ROOF_LAMP.y, 1.1),
			Vector3(DECK_LAMP.x, DECK_LAMP.y, 1.1)]:
		var far := lamp.y * (0.8 if round_one else 1.0)
		var middle := frame * Vector3(far, lamp.x, -far)
		for i in 2:
			var side := Seating.sides_of(corner)[i]
			var start := (Seating.half_stand(side) + 1.0) * (1.0 if i == 0 else -1.0)
			lamps.append([Seating.side_frame(side) * Vector3(start, lamp.x, -lamp.y), middle, lamp.z])
	for i in 2:
		var spot := Vector3(WEDGE_ALONG, WEDGE_LAMP.x, -WEDGE_LAMP.y) if i == 0 \
				else Vector3(WEDGE_LAMP.y, WEDGE_LAMP.x, -WEDGE_ALONG)
		if round_one:
			spot = Vector3(0.0, WEDGE_LAMP.x, -WEDGE_LAMP.y).rotated(Vector3.UP,
					-deg_to_rad(WEDGE_ANGLES[i]))
		lamps.append([frame * spot, frame * spot, 1.3])
		var side := Seating.sides_of(corner)[i]
		var arm := "Way" if Seating.has_tunnel(corner, side) else "Short"
		if arm == "Way" or Seating.half_side(side) < 20.0:
			var at := frame * _arm_place(corner, i)
			var ends: Array = ARM_LAMPS[arm].map(func(along: float) -> Vector3:
				return at * Vector3(along * (1.0 if i == 0 else -1.0), ARM_LAMP.x, -ARM_LAMP.y))
			lamps.append([ends[0], ends[1], 0.7])
	_light(material, lamps)


## Gives a material up to MOST_LAMPS lamps: from where, to where, how strong.
func _light(material: ShaderMaterial, lamps: Array) -> void:
	var from := PackedVector4Array()
	var to := PackedVector4Array()
	for i in MOST_LAMPS:
		var lamp: Array = lamps[i] if i < lamps.size() else [Vector3.ZERO, Vector3.ZERO, 0.0]
		var a: Vector3 = lamp[0]
		var b: Vector3 = lamp[1]
		from.append(Vector4(a.x, a.y, a.z, lamp[2]))
		to.append(Vector4(b.x, b.y, b.z, 0.0))
	material.set_shader_parameter("lamp_from", from)
	material.set_shader_parameter("lamp_to", to)


## The way in for the teams, through the corner in the north-west.
func _build_tunnel(ground: GroundData) -> void:
	var reached := Seating.corner_tiers(ground, Seating.TUNNEL)
	var at := Seating.corner_frame(Seating.TUNNEL) * _arm_place(Seating.TUNNEL, 1)
	var part := _looks(reached)[-1] + "Tunnel"
	var material := _paint(SHADER, ground)
	material.set_shader_parameter("own_lamps", TUNNEL_BY_DAY)
	var lamp := TUNNEL_LAMPS[reached - 1]
	var middle := Seating.half_stand(Seating.Stand.NORTH) - Seating.half_side(Seating.Stand.NORTH) \
			+ Seating.TUNNEL_WIDTH * 0.5
	var lamps: Array = []
	for i in 3:
		var spot := at * Vector3(middle, lamp.x, -lerpf(lamp.y, lamp.z, i * 0.5))
		lamps.append([spot, spot, lamp.w])
	if reached == Seating.TIERS:
		var porch := at * Vector3(middle, 2.8, -Seating.STAND_DEPTH - 1.1)
		lamps.append([porch, porch, 0.8])
	_light(material, lamps)
	_show("Tunnel", _compose(part, [[part, Transform3D.IDENTITY]]), material, at)


## The benches and the advertising boards, in one mesh.
func _build_small(ground: GroundData) -> void:
	var parts: Array[Array] = []
	for step in range(1, ground.side_benches + 1):
		var count := 0
		for bench: Array in Seating.benches(ground, step):
			var kind := "Bench3" if step == 3 else "Bench%d" % (1 + (count + step) % 2)
			parts.append([kind, Seating.side_frame(bench[0]) * Transform3D(Basis.IDENTITY,
					Vector3(bench[1], 0.0, -Seating.BENCH_BACK))])
			count += 1
	var north := Seating.side_frame(Seating.Stand.NORTH)
	var picked := adverts(ground)
	for i in picked.size():
		var at := north * Transform3D(Basis.IDENTITY,
				Vector3(Seating.ADVERTS[i], 0.0, Pitch.FENCE_THICKNESS + ADVERT_FOOT))
		parts.append(["Advert%d" % picked[i],
				at * Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(ADVERT_LEAN)), Vector3.ZERO)])
		if ground.enclosure == GroundData.Enclosure.OPEN:
			parts.append(["AdvertFeet", at])
	if parts.is_empty():
		return
	_show("Small", _compose("", parts), _paint(SHADER, ground), Transform3D.IDENTITY)


func _build_kiosk(ground: GroundData) -> void:
	var at := Seating.kiosk_place(ground)
	var behind := Seating.corner_tiers(ground, Seating.TUNNEL) > 0
	var lamp := KIOSK_LAMPS[ground.kiosk - 1]
	var material := _paint(SHADER, ground)
	var lamps: Array = [[at * (lamp["from"] as Vector3), at * (lamp["to"] as Vector3), lamp["power"]]]
	if lamp.has("inside"):
		var inside := at * (lamp["inside"] as Vector3)
		lamps.append([inside, inside, 0.8])
	var kiosk := "Kiosk%d" % ground.kiosk
	var parts: Array[Array] = [[kiosk, Transform3D.IDENTITY]]
	if behind:
		parts.append(["Yard", Transform3D.IDENTITY])
		for line: Array in YARD_LAMPS:
			lamps.append([at * (line[0] as Vector3), at * (line[1] as Vector3), line[2]])
	_light(material, lamps)
	_show("Kiosk", _compose(kiosk + (" behind" if behind else ""), parts), material, at)
	var builder := MeshBuilder.new()
	var middle: Vector3 = at * (lamp["pool"] as Vector3) + Vector3.UP * 0.02
	var half: float = lamp["size"] * (0.7 if behind else 0.5)
	builder.quad(middle + Vector3(-half, 0.0, half), middle + Vector3(half, 0.0, half),
			middle + Vector3(half, 0.0, -half), middle + Vector3(-half, 0.0, -half), LAMP_GLOW,
			Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0))
	_pool_material = ShaderMaterial.new()
	_pool_material.shader = GLOW_SHADER
	_pool = MeshInstance3D.new()
	_pool.name = "KioskLight"
	_pool.mesh = builder.commit()
	_pool.material_override = _pool_material
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool)


## Puts parts (their name and where they go) together into one mesh with the
## surfaces SOLID and, if any part has one, VEIL. What has a `key` is kept.
static func _compose(key: String, parts: Array[Array]) -> ArrayMesh:
	if key != "" and _composed.has(key):
		return _composed[key]
	var tools := {}
	for part in parts:
		var mesh := model(part[0])
		for surface in mesh.get_surface_count():
			var stuff := mesh.surface_get_material(surface).resource_name
			if not tools.has(stuff):
				tools[stuff] = SurfaceTool.new()
			(tools[stuff] as SurfaceTool).append_from(mesh, surface, part[1])
	var made := ArrayMesh.new()
	for stuff: String in [SOLID, VEIL]:
		if tools.has(stuff):
			(tools[stuff] as SurfaceTool).commit(made)
			made.surface_set_name(made.get_surface_count() - 1, stuff)
	if key != "":
		_composed[key] = made
	return made


## A material in the paints of a ground.
func _paint(shader: Shader, ground: GroundData) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("look_tiles", LOOK_TILES)
	material.set_shader_parameter("surface_tiles", SURFACE_TILES)
	material.set_shader_parameter("signs", SIGNS)
	material.set_shader_parameter("board_paint", ground.board_colour)
	material.set_shader_parameter("accent_paint", ground.accent)
	_materials.append(material)
	return material


func _show(part: String, mesh: ArrayMesh, material: ShaderMaterial, at: Transform3D) -> Node3D:
	var node := MeshInstance3D.new()
	node.name = part.to_pascal_case()
	node.mesh = mesh
	node.transform = at
	for surface in mesh.get_surface_count():
		if mesh.surface_get_name(surface) == VEIL:
			node.set_surface_override_material(surface, _veil)
		else:
			node.set_surface_override_material(surface, material)
	add_child(node)
	_solid.append(node)
	return node
