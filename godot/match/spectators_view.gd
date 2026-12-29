# SPDX-License-Identifier: GPL-2.0-or-later
class_name SpectatorsView
extends Node3D
## The people who watch a match: on the places Seating gives them, in the
## order it fills them. They follow the match and are moved by it.
##
## Nobody here has a node or bones of his own. A person is one line in a few
## MultiMeshes (a body, a head, some wear a scarf), and the shader works out
## what everybody is doing from that line, the time and what happened last.
## So a full ground costs the processor no more than an empty one: a handful of
## numbers each frame. Models and movements come from blender/spectators/.

const PEOPLE: PackedScene = preload("res://art/models/spectators/people.glb")
const POSES: Texture2D = preload("res://art/models/spectators/poses.exr")
const CLIPS: JSON = preload("res://art/models/spectators/poses.json")
const SHAPE: Texture2D = preload("res://art/models/spectators/people_shape.webp")
const LOOK: Texture2D = preload("res://art/models/spectators/people_look.webp")
const SHADER := preload("res://match/shaders/spectator.gdshader")
const SHADE_SHADER := preload("res://match/shaders/spectator_shade.gdshader")

## The bodies and heads in the model, by name.
const BODIES: PackedStringArray = ["body_jacket", "body_jumper", "body_puffer", "body_pullover",
	"body_skirt", "body_child"]
const HEADS: PackedStringArray = ["head_short", "head_beard", "head_cap", "head_long",
	"head_curls", "head_woolly"]
const SCARF := "scarf"
const SHADE := "shade"
## Every one of them is in the model twice: as it is, and with this behind its
## name with few triangles, which are enough for the distance of a match.
const FAR := "_far"
## As long as all that is drawn has no more triangles than this, everybody is
## drawn with all of them during a match as well.
const MOST_TRIANGLES := 250_000

## What a person is, as the shader reads it (`CHILD` and so on there).
enum Mark { CHILD = 1, STANDS = 2, AWAY = 4, LEFT = 8, RIGHT = 16, STRIPES = 32 }
## What can move people, in the order the shader knows.
enum Mood { NONE, JOY, DISMAY, SUSPENSE, APPLAUSE }

## The colours people wear. The first two are those of the teams.
const SKINS: Array[Color] = [Color(0.87, 0.68, 0.57), Color(0.90, 0.73, 0.63),
	Color(0.83, 0.62, 0.48), Color(0.78, 0.57, 0.43), Color(0.68, 0.48, 0.35),
	Color(0.55, 0.38, 0.27), Color(0.40, 0.27, 0.19)]
const HAIR: Array[Color] = [Color(0.13, 0.10, 0.08), Color(0.24, 0.16, 0.10),
	Color(0.36, 0.24, 0.13), Color(0.74, 0.58, 0.32), Color(0.52, 0.28, 0.14),
	Color(0.07, 0.07, 0.08), Color(0.62, 0.61, 0.59), Color(0.80, 0.79, 0.76)]
## From here on hair is grey.
const GREY := 6
const CLOTHES: Array[Color] = [Color(0.16, 0.20, 0.29), Color(0.24, 0.30, 0.25),
	Color(0.42, 0.40, 0.37), Color(0.55, 0.47, 0.36), Color(0.30, 0.17, 0.17),
	Color(0.60, 0.58, 0.54), Color(0.20, 0.20, 0.21), Color(0.44, 0.27, 0.18),
	Color(0.29, 0.40, 0.46), Color(0.66, 0.50, 0.25), Color(0.52, 0.31, 0.33),
	Color(0.36, 0.43, 0.32), Color(0.72, 0.68, 0.60), Color(0.35, 0.29, 0.40),
	Color(0.62, 0.36, 0.25), Color(0.40, 0.52, 0.56)]
const TROUSERS: Array[Color] = [Color(0.22, 0.29, 0.40), Color(0.29, 0.38, 0.50),
	Color(0.15, 0.18, 0.25), Color(0.46, 0.41, 0.33), Color(0.22, 0.22, 0.23),
	Color(0.34, 0.32, 0.29), Color(0.38, 0.46, 0.56)]
const SHOES: Array[Color] = [Color(0.12, 0.11, 0.11), Color(0.78, 0.76, 0.72),
	Color(0.30, 0.19, 0.12), Color(0.24, 0.27, 0.33), Color(0.55, 0.52, 0.48)]
## They are a little darker than the players, who are to be seen first.
const TONE := 0.95

## The most scarves, however many people there are.
const SCARVES := 230
## Of so many people one is for the visitors, and no more than so many are.
const VISITORS_SHARE := 0.07
const VISITORS := 34
## Two people closer than this talk to each other.
const NEIGHBOURS := 0.8
## A shot at least this fast that does not go in makes people jump up.
const HARD_SHOT := 14.0
## How long the slow ones are behind the ball, in seconds.
const QUICK := 0.18
const SLOW := 0.9
## How high the light stands and where it shines to, by day, in the evening
## and at night: as MatchLighting sets its key light.
const SUN: Array[Vector2] = [Vector2(40.0, -58.0), Vector2(16.0, -70.0), Vector2(56.0, -32.0)]
const FLOATS := 20

var _clock := 0.0
var _ball := Vector3.ZERO
var _follows_ball := false
var _now := Vector3.ZERO
var _before := Vector3.ZERO
## What moved the home and the away team's people last and before that.
var _moments := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
## Seconds since a shot was taken that may still go in, and by which team.
var _since_shot := INF
var _shot_by := 0
var _shot_speed := 0.0
var _material := ShaderMaterial.new()
var _shade := ShaderMaterial.new()
## How many instances each MultiMesh has with and without the south side.
var _counts: Dictionary[MultiMesh, Vector2i] = {}
## The name of what each of them draws.
var _titles: Dictionary[MultiMesh, String] = {}

static var _meshes: Dictionary[String, Mesh] = {}


func _init() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter(&"poses", POSES)
	_material.set_shader_parameter(&"shape_map", SHAPE)
	_material.set_shader_parameter(&"look_map", LOOK)
	var clips := PackedVector4Array()
	for clip: Dictionary in CLIPS.data["clips"]:
		clips.append(Vector4(clip["start"], clip["attack"], clip["loop"], clip["release"]))
	_material.set_shader_parameter(&"clips", clips)
	var necks: Array = CLIPS.data["necks"]
	_material.set_shader_parameter(&"neck_adult", Vector3(necks[0][0], necks[0][1], necks[0][2]))
	_material.set_shader_parameter(&"neck_child", Vector3(necks[1][0], necks[1][1], necks[1][2]))
	_shade.shader = SHADE_SHADER
	set_lights(0.0, 0.0)


## Seats `crowd` people at this ground, or as many as it has room for if that
## is less than 0. `shirts` are the colours of the home and the away team.
## During a match nobody is drawn on the south side, which the camera looks
## over; see `set_in_match`.
func build(ground: GroundData, crowd: int, shirts: Array[Color], in_match: bool) -> void:
	for part in get_children():
		remove_child(part)
		part.free()
	_counts.clear()
	_titles.clear()
	if not Seating.is_open(ground) or crowd == 0:
		return
	_material.set_shader_parameter(&"palette", _palette(shirts))
	var written := _write_all(ground, crowd)
	var lines: Dictionary[String, PackedFloat32Array] = written[0]
	var counts: Dictionary[String, Vector2i] = written[1]
	for name in lines:
		if name == SHADE:
			var quad := PlaneMesh.new()
			quad.size = Vector2(2.0, 2.0)
			_add(name, quad, _shade, lines[name], counts[name])
		else:
			var many := _add(name, _mesh(name), _material, lines[name], counts[name])
			_titles[many] = name
	set_in_match(in_match)


## For a match it hides the people on the south side, whom its camera cannot
## see, and draws all others with fewer triangles if they are many. For every
## other camera it shows everybody as good as they are. Nothing is built anew.
func set_in_match(in_match: bool) -> void:
	var triangles := 0
	for many in _counts:
		many.visible_instance_count = _counts[many].y if in_match else _counts[many].x
		if _titles.has(many):
			triangles += many.visible_instance_count * _triangles(_mesh(_titles[many]))
	for many in _titles:
		var fewer := in_match and triangles > MOST_TRIANGLES
		many.mesh = _mesh(_titles[many] + (FAR if fewer else ""))


## Lets them take in something that happened on the pitch, as MatchAudio does.
func handle_event(event: Dictionary, sim: MatchSim) -> void:
	match event.get("type", &""):
		&"shot":
			_since_shot = 0.0
			_shot_speed = sim.ball.velocity.length()
			_shot_by = sim.players[event["player"]].team
		&"goal":
			_since_shot = INF
			var team: int = event["team"]
			_move(team, Mood.JOY, 1.0, 5.0)
			_move(1 - team, Mood.DISMAY, 0.85, 4.0)
		&"shootout_kick":
			_since_shot = INF
			var team: int = event["team"]
			var scored: bool = event["scored"]
			_move(team, Mood.JOY if scored else Mood.DISMAY, 0.9, 3.0)
			_move(1 - team, Mood.DISMAY if scored else Mood.JOY, 0.8, 3.0)
		&"parry", &"catch":
			if _is_shot_on_its_way():
				_near_miss()
		&"hit":
			if event.get("tag", &"") in [&"post", &"crossbar", &"bin"] and _is_shot_on_its_way():
				_near_miss()
		&"out":
			if _is_shot_on_its_way() and event["restart"] != MatchSim.Restart.KICK_IN:
				_near_miss()
			_since_shot = INF
		&"half_time", &"extra_time", &"shootout":
			for team in 2:
				_move(team, Mood.APPLAUSE, 0.7, 4.0)
		&"full_time":
			for team in 2:
				var won := sim.winner() == team
				_move(team, Mood.JOY if won else Mood.APPLAUSE, 0.9 if won else 0.6, 7.0)


## Lets them follow the ball. Call it once a frame.
func update(ball: Vector3, _delta: float) -> void:
	if not _follows_ball:
		_now = ball
		_before = ball
		_follows_ball = true
	_ball = ball


func _process(delta: float) -> void:
	if get_child_count() == 0:
		return
	_clock += delta
	_since_shot += delta
	if not _follows_ball:
		# Nothing is played: they look here and there over the pitch.
		_ball = Vector3(9.0 * sin(_clock * 0.23), 0.0, 5.0 * sin(_clock * 0.37))
	_now = _now.lerp(_ball, 1.0 - exp(-delta / QUICK))
	_before = _before.lerp(_ball, 1.0 - exp(-delta / SLOW))
	_material.set_shader_parameter(&"clock", _clock)
	_material.set_shader_parameter(&"ball_now", _now)
	_material.set_shader_parameter(&"ball_before", _before)


## As StadiumView.set_lights.
func set_lights(lamps: float, flood: float) -> void:
	# The floodlights are aimed at the pitch: around it there is less of them.
	var night := lamps > 0.9
	_material.set_shader_parameter(&"reaches", (0.7 + 0.5 * flood) if night else 1.0)
	var sun := SUN[2 if night else 1 if lamps > 0.0 else 0]
	var bearing := deg_to_rad(sun.y)
	_shade.set_shader_parameter(&"away", Vector2(-sin(bearing), -cos(bearing)))
	_shade.set_shader_parameter(&"longer", minf(1.0 / tan(deg_to_rad(sun.x)), 2.2))
	_shade.set_shader_parameter(&"strength", 0.42 if night else 0.55)


## Those who follow `team` feel this now, `share` of them, for some seconds.
func _move(team: int, mood: Mood, share: float, seconds: float) -> void:
	_moments[team * 2 + 1] = _moments[team * 2]
	_moments[team * 2] = Vector4(_clock, mood, share, seconds)
	_material.set_shader_parameter(&"moments", _moments)


func _near_miss() -> void:
	_since_shot = INF
	_move(_shot_by, Mood.SUSPENSE, 0.75, 1.5)
	_move(1 - _shot_by, Mood.SUSPENSE, 0.35, 1.0)


func _is_shot_on_its_way() -> bool:
	return _since_shot < 2.0 and _shot_speed >= HARD_SHOT


# --- who sits where ----------------------------------------------------------

## Everybody who comes, as the lines of the MultiMeshes: for each of them by
## name, and how many there are with and without the south side.
func _write_all(ground: GroundData, crowd: int) -> Array:
	var places := Seating.places(ground)
	if crowd > 0:
		places = places.slice(0, crowd)
	# Those on the south side come last, so that they can be left out.
	var order: Array[Seating.Place] = []
	order.append_array(places.filter(func(p: Seating.Place) -> bool:
		return p.side != Seating.Stand.SOUTH))
	var in_sight := order.size()
	order.append_array(places.filter(func(p: Seating.Place) -> bool:
		return p.side == Seating.Stand.SOUTH))
	var lines: Dictionary[String, PackedFloat32Array] = {}
	var counts: Dictionary[String, Vector2i] = {}
	var guests := _guests(ground, order)
	for i in guests.size():
		var person := _person(guests[i])
		for name: String in person["parts"]:
			if name == SCARF and counts.get(name, Vector2i.ZERO).x >= SCARVES:
				continue
			if not lines.has(name):
				lines[name] = PackedFloat32Array()
				counts[name] = Vector2i.ZERO
			lines[name].append_array(person["place"])
			lines[name].append_array(person["parts"][name])
			lines[name].append_array(person["numbers"])
			counts[name] += Vector2i(1, int(i < in_sight))
		if not lines.has(SHADE):
			lines[SHADE] = PackedFloat32Array()
			counts[SHADE] = Vector2i(guests.size(), in_sight)
		lines[SHADE].append_array(_shade_line(guests[i]))
	return [lines, counts]


## Somebody who has come, before he is drawn.
class Guest:
	extends RefCounted
	var place: Seating.Place
	## Where his place is, seen from its side of the pitch.
	var along := 0.0
	var up := 0.0
	var back := 0.0
	## Mark.LEFT or RIGHT if he has a neighbour to talk to, and the number
	## both of them share.
	var talks := 0
	var pair := 0.0
	var visits := false
	## How much of the sky he sees, from 0 to 1.
	var open := 1.0


func _guests(ground: GroundData, places: Array[Seating.Place]) -> Array[Guest]:
	var frames: Array[Transform3D] = []
	var tiers := PackedInt32Array()
	for side: Seating.Stand in Seating.Stand.values():
		frames.append(Seating.side_frame(side).affine_inverse())
		tiers.append(Seating.tiers(ground, side))
	var found: Array[Guest] = []
	for place in places:
		var guest := Guest.new()
		guest.place = place
		var at := frames[place.side] * place.at.origin
		guest.along = at.x
		guest.up = at.y
		guest.back = -at.z
		guest.pair = _dice(place, 7)
		# A stand with three tiers has a deck over those below, and a roof.
		if place.kind == Seating.Kind.SEAT and tiers[place.side] >= Seating.TIERS:
			var under := smoothstep(2.0, 4.6, guest.back) if place.tier < Seating.TIERS \
					else 0.45 + 0.35 * smoothstep(4.3, 6.2, guest.back)
			guest.open = 1.0 - 0.55 * under
		found.append(guest)
	_find_talkers(found)
	_find_visitors(found)
	return found


## Lets neighbours talk to each other, two by two.
func _find_talkers(guests: Array[Guest]) -> void:
	var by_row: Dictionary[Vector3i, Array] = {}
	for guest in guests:
		var row := Vector3i(guest.place.side, roundi(guest.up * 20.0), roundi(guest.back * 2.0))
		if not by_row.has(row):
			by_row[row] = []
		by_row[row].append(guest)
	for row: Array in by_row.values():
		row.sort_custom(func(a: Guest, b: Guest) -> bool: return a.along < b.along)
		var k := 0
		while k + 1 < row.size():
			var one: Guest = row[k]
			var next: Guest = row[k + 1]
			if next.along - one.along < NEIGHBOURS and _dice(one.place, 8) < 0.7:
				# Who sits further along is on the left of the other.
				one.talks = Mark.LEFT
				next.talks = Mark.RIGHT
				next.pair = one.pair
				k += 1
			k += 1


## The visitors sit together, where the away team's fans always go.
func _find_visitors(guests: Array[Guest]) -> void:
	if guests.size() <= Seating.STANDING:
		return
	var corner := Seating.point(Seating.Stand.NORTH, 11.0, 0.8, 2.6)
	var near: Array[Guest] = []
	for guest in guests:
		if guest.place.side != Seating.Stand.SOUTH \
				and guest.place.kind != Seating.Kind.STANDING:
			near.append(guest)
	near.sort_custom(func(a: Guest, b: Guest) -> bool:
		return a.place.at.origin.distance_squared_to(corner) \
				< b.place.at.origin.distance_squared_to(corner))
	for guest: Guest in near.slice(0, mini(roundi(guests.size() * VISITORS_SHARE), VISITORS)):
		guest.visits = true


## Everything about the person on a place: he is the same every time.
func _person(guest: Guest) -> Dictionary:
	var place := guest.place
	var stands := place.kind == Seating.Kind.STANDING
	var child := _dice(place, 1) < 0.13
	var woman := _dice(place, 2) < 0.46
	var old := not child and _dice(place, 3) < 0.22
	var fan := guest.visits or _dice(place, 4) < 0.46
	var own := int(guest.visits)
	var body := _body(place, child, woman, old)
	var head := _head(place, child, woman, old)
	var skin := 2 + int(pow(_dice(place, 11), 1.5) * SKINS.size())
	var hair := GREY + int(_dice(place, 12) * 2.0) if old else int(_dice(place, 12) * GREY)
	# Fair hair goes with fair skin.
	if skin >= 2 + 4 and not old:
		hair = 0 if _dice(place, 13) < 0.5 else 5
	hair += 2 + SKINS.size()
	var clothes := 2 + SKINS.size() + HAIR.size()
	var top := clothes + int(_dice(place, 14) * CLOTHES.size())
	var hat := clothes + int(_dice(place, 15) * CLOTHES.size())
	if fan and body != "body_skirt" and _dice(place, 16) < (0.6 if body != "body_puffer" else 0.25):
		top = own
	if fan and _dice(place, 17) < 0.7 and head == "head_woolly":
		hat = own
	var trousers := clothes + CLOTHES.size()
	var bottom := trousers + int(_dice(place, 18) * TROUSERS.size())
	if body == "body_skirt":
		bottom = clothes + int(_dice(place, 18) * CLOTHES.size())
	var shoe := trousers + TROUSERS.size() + int(_dice(place, 19) * SHOES.size())
	if body in ["body_skirt", "body_puffer"]:
		shoe = trousers + TROUSERS.size() + (0 if _dice(place, 19) < 0.6 else 2)
	var parts := {
		body: PackedFloat32Array([top, bottom, shoe, skin]),
		head: PackedFloat32Array([hat, hair, shoe, skin])}
	if fan and _dice(place, 20) < 0.62 and head != "head_long":
		parts[SCARF] = PackedFloat32Array([own, hair, shoe, skin])
	var marks := guest.talks
	marks |= Mark.CHILD * int(child) | Mark.STANDS * int(stands) | Mark.AWAY * int(guest.visits)
	if body in ["body_jumper", "body_pullover", "body_child"] and _dice(place, 21) < 0.24:
		marks |= Mark.STRIPES
	return {"parts": parts, "place": _stand_line(guest, child, woman),
			"numbers": PackedFloat32Array([_dice(place, 0), marks, guest.pair, guest.open])}


func _body(place: Seating.Place, child: bool, woman: bool, old: bool) -> String:
	if child:
		return "body_child"
	var pick := _dice(place, 5)
	if woman:
		if pick < (0.62 if old else 0.16):
			return "body_skirt"
		return "body_pullover" if pick < 0.74 else "body_puffer"
	return "body_jacket" if pick < 0.40 else "body_jumper" if pick < 0.78 else "body_puffer"


func _head(place: Seating.Place, child: bool, woman: bool, old: bool) -> String:
	var pick := _dice(place, 6)
	if woman:
		if pick < 0.20:
			return "head_woolly"
		return "head_curls" if pick < (0.85 if old else 0.45) else "head_long"
	if child:
		return "head_short" if pick < 0.65 else "head_woolly"
	if old:
		return "head_cap" if pick < 0.55 else "head_beard" if pick < 0.75 else "head_short"
	return "head_short" if pick < 0.45 else "head_beard" if pick < 0.72 \
			else "head_woolly" if pick < 0.88 else "head_cap" if pick < 0.94 else "head_curls"


## A number from 0 to 1 that belongs to a place and a question.
func _dice(place: Seating.Place, question: int) -> float:
	var at := Vector3i((place.at.origin * 50.0).round())
	return float(hash([at.x, at.y, at.z, question]) % 100003) / 100003.0


## The first twelve numbers of a line: where he sits and how big he is. Big
## and small people sit on the same seat, and everybody is turned a little to
## the middle of the pitch.
func _stand_line(guest: Guest, child: bool, woman: bool) -> PackedFloat32Array:
	var place := guest.place
	var size := lerpf(0.94, 1.03, _dice(place, 22))
	if child:
		size = lerpf(0.86, 1.10, _dice(place, 22))
	elif woman:
		size *= 0.955
	var turn := -clampf(guest.along * 0.012, -0.16, 0.16) + (_dice(place, 23) - 0.5) * 0.14
	var basis := place.at.basis * Basis(Vector3.UP, turn)
	var at := place.at.origin
	if place.kind != Seating.Kind.STANDING:
		at.y += Seating.SEAT_HEIGHT * (1.0 - size)
	return _line(Transform3D(basis.scaled(Vector3.ONE * size), at))


## His shade: how long it may get, for it must not lie across a fence.
func _shade_line(guest: Guest) -> PackedFloat32Array:
	var place := guest.place
	var line := _line(Transform3D(Basis.IDENTITY, place.at.origin + Vector3(0.0, 0.015, 0.0)))
	var forward := place.at.basis.z
	line.append_array([forward.x, forward.z, 0.0, 0.0])
	line.append_array([1.0 if place.kind == Seating.Kind.STANDING else 0.0,
			guest.back, 0.0, 0.0])
	return line


func _line(at: Transform3D) -> PackedFloat32Array:
	var b := at.basis
	return PackedFloat32Array([b.x.x, b.y.x, b.z.x, at.origin.x, b.x.y, b.y.y, b.z.y, at.origin.y,
			b.x.z, b.y.z, b.z.z, at.origin.z])


# --- what is drawn -------------------------------------------------------------

## All colours anybody wears, in the order `_person` counts them.
func _palette(shirts: Array[Color]) -> PackedVector3Array:
	var found := PackedVector3Array()
	var colours: Array[Color] = [shirts[0], shirts[1]]
	for some: Array[Color] in [SKINS, HAIR, CLOTHES, TROUSERS, SHOES]:
		colours.append_array(some)
	for colour in colours:
		# As light, which the shader counts in with either renderer.
		var light := colour.srgb_to_linear() * TONE
		found.append(Vector3(light.r, light.g, light.b))
	while found.size() < 64:
		found.append(Vector3.ONE)
	return found


func _add(title: String, mesh: Mesh, material: Material, lines: PackedFloat32Array,
		count: Vector2i) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count.x
	many.buffer = lines
	_counts[many] = count
	var view := MultiMeshInstance3D.new()
	view.name = title.to_pascal_case()
	view.multimesh = many
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader moves them out of the boxes their meshes would have.
	view.custom_aabb = _reach(lines)
	add_child(view)
	return many


## A box around all these people, whatever they do.
func _reach(lines: PackedFloat32Array) -> AABB:
	var box := AABB(Vector3(lines[3], lines[7], lines[11]), Vector3.ZERO)
	for i in range(0, lines.size(), FLOATS):
		box = box.expand(Vector3(lines[i + 3], lines[i + 7], lines[i + 11]))
	return AABB(box.position - Vector3(1.0, 0.1, 1.0), box.size + Vector3(2.0, 2.6, 2.0))


static func _mesh(title: String) -> Mesh:
	if _meshes.is_empty():
		var scene := PEOPLE.instantiate()
		for part in scene.get_children():
			_meshes[String(part.name)] = (part as MeshInstance3D).mesh
		scene.free()
	return _meshes[title]


static func _triangles(mesh: Mesh) -> int:
	return (mesh as ArrayMesh).surface_get_array_index_len(0) / 3
