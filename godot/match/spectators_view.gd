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
##
## Not all of them came for the match: vendors sell tea and buns from a tray in
## front of the stands, and before a match some people are at the kiosk.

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
## What the parts of those at the kiosk are called before that.
const AT_THE_KIOSK := "kiosk_"
## Every one of them is in the model three times: as it is, and with these
## behind its name with fewer and fewer triangles, which are enough for the
## distance of a match.
const LEVELS: PackedStringArray = ["", "_far", "_least"]
## During a match everybody is drawn with as many triangles as possible, so that
## all of them together have no more than this.
const MOST_TRIANGLES := 256_000
## The same for all other cameras, some of which come close.
const MOST_ELSEWHERE := 1_500_000

## What a person is, as the shader reads it (`CHILD` and so on there). Who is
## ASIDE takes no notice of the match.
enum Mark { CHILD = 1, STANDS = 2, AWAY = 4, LEFT = 8, RIGHT = 16, STRIPES = 32, ASIDE = 64,
	SELLS = 128, DRINKS = 256 }
## What can move people, in the order the shader knows.
enum Mood { NONE, JOY, DISMAY, SUSPENSE, APPLAUSE, WELCOME }
## What somebody does here.
enum Job { WATCHES, SELLS, QUEUES, DRINKS }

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
## The shirt of who sells something.
const SHIRT := Color(0.86, 0.84, 0.78)
## They are a little darker than the players, who are to be seen first.
const TONE := 0.95

## The most scarves that are drawn during a match, however many people there are.
const SCARVES := 230
## Of so many people one is for the visitors, and no more than so many are:
## more of them if they have a corner of their own.
const VISITORS_SHARE := 0.07
const VISITORS := 34
const VISITORS_IN_CORNER := 56
## Who is at the kiosk with each of its steps when it stands behind the stands:
## what they do, where, seen from the kiosk (its hatch along positive z), and
## how far they are turned to the left. Two of them share a table.
const AT_KIOSK: Array[Array] = [
	[[Job.QUEUES, Vector2(-0.35, 1.25), 3.1], [Job.DRINKS, Vector2(0.84, 2.12), 1.25],
			[Job.DRINKS, Vector2(1.62, 2.80), 3.6]],
	[[Job.QUEUES, Vector2(-0.35, 1.25), 3.1], [Job.QUEUES, Vector2(-0.50, 1.98), 3.3],
			[Job.DRINKS, Vector2(0.84, 2.12), 1.25], [Job.DRINKS, Vector2(1.62, 2.80), 3.6],
			[Job.QUEUES, Vector2(-0.78, 2.66), 2.9]],
	[[Job.QUEUES, Vector2(-0.35, 1.25), 3.1], [Job.QUEUES, Vector2(-0.50, 1.98), 3.3],
			[Job.DRINKS, Vector2(0.84, 2.12), 1.25], [Job.DRINKS, Vector2(1.62, 2.80), 3.6],
			[Job.QUEUES, Vector2(-0.78, 2.66), 2.9], [Job.DRINKS, Vector2(1.42, 0.70), 1.1],
			[Job.DRINKS, Vector2(2.15, 1.46), 3.6], [Job.QUEUES, Vector2(-0.95, 3.36), 3.0]]]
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
## How many instances each part has in all, and how many during a match.
var _counts: Dictionary[MultiMeshInstance3D, Vector2i] = {}
## The name of the mesh of each part that has fewer triangles when there are
## many people.
var _titles: Dictionary[MultiMeshInstance3D, String] = {}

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
	_material.set_shader_parameter(&"palette", _palette(shirts, ground.accent))
	_put_up(_write_all(ground, crowd), "")
	# A camera comes close to these before a match, and they are few: they have
	# parts of their own that never lose a triangle, and that a match hides.
	_put_up(_write(_at_kiosk(ground, crowd), 0), AT_THE_KIOSK)
	set_in_match(in_match)


## Makes the parts for what `_write` returned.
func _put_up(written: Array, whose: String) -> void:
	var lines: Dictionary[String, PackedFloat32Array] = written[0]
	var counts: Dictionary[String, Vector2i] = written[1]
	for name in lines:
		if name == SHADE:
			var quad := PlaneMesh.new()
			quad.size = Vector2(2.0, 2.0)
			_add(whose + name, quad, _shade, lines[name], counts[name])
		else:
			var part := _add(whose + name, _mesh(name), _material, lines[name], counts[name])
			if whose.is_empty():
				_titles[part] = name


## For a match it hides the people on the south side, whom its camera cannot
## see, and those at the kiosk, and draws all others with fewer triangles if
## they are many. For every other camera it shows everybody, and most crowds
## as good as they are. Nothing is built anew.
func set_in_match(in_match: bool) -> void:
	for part in _counts:
		var count := _counts[part].y if in_match else _counts[part].x
		part.multimesh.visible_instance_count = count
		part.visible = count > 0
	var level := ""
	for fewer in LEVELS:
		level = fewer
		var triangles := 0
		for part in _titles:
			triangles += part.multimesh.visible_instance_count \
					* _triangles(_mesh(_titles[part] + level))
		if triangles <= (MOST_TRIANGLES if in_match else MOST_ELSEWHERE):
			break
	for part in _titles:
		part.multimesh.mesh = _mesh(_titles[part] + level)


## The teams come out: most people rise, one after the other, and clap for some
## seconds. As long as `update` is told where the teams are, they look at them.
func welcome() -> void:
	for team in 2:
		_move(team, Mood.WELCOME, 0.88, 6.0)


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

## Everybody who watches or sells, as `_write` returns them.
func _write_all(ground: GroundData, crowd: int) -> Array:
	var places := Seating.places(ground)
	if crowd > 0:
		places = places.slice(0, crowd)
	var all := _guests(ground, places)
	# Whom a match leaves out comes last: the south side.
	var guests: Array[Guest] = all.filter(func(g: Guest) -> bool:
		return g.place.side != Seating.Stand.SOUTH)
	guests.append_array(_vendors(ground))
	var in_sight := guests.size()
	guests.append_array(all.filter(func(g: Guest) -> bool:
		return g.place.side == Seating.Stand.SOUTH))
	return _write(guests, in_sight)


## These people as the lines of the MultiMeshes: for each of them by name, and
## how many there are in all and during a match, which are the first `in_sight`.
func _write(guests: Array[Guest], in_sight: int) -> Array:
	var lines: Dictionary[String, PackedFloat32Array] = {}
	var counts: Dictionary[String, Vector2i] = {}
	for i in guests.size():
		var person := _person(guests[i])
		for name: String in person["parts"]:
			if name == SCARF and i < in_sight and counts.get(name, Vector2i.ZERO).x >= SCARVES:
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
	var job := Job.WATCHES
	## Those who do not watch are few and stand together, so that no two of them
	## may look alike: which of them he is.
	var number := 0
	## Mark.LEFT or RIGHT if he has a neighbour to talk to, and the number
	## both of them share.
	var talks := 0
	var pair := 0.0
	var visits := false
	## How much of the sky he sees, from 0 to 1.
	var open := 1.0


func _guests(ground: GroundData, places: Array[Seating.Place]) -> Array[Guest]:
	var tiers := PackedInt32Array()
	for side: Seating.Stand in Seating.Stand.values():
		tiers.append(Seating.tiers(ground, side))
	var corners := PackedInt32Array()
	for corner: Seating.Quarter in Seating.Quarter.values():
		corners.append(Seating.corner_tiers(ground, corner))
	var found: Array[Guest] = []
	for place in places:
		var guest := Guest.new()
		guest.place = place
		guest.pair = _dice(place, 7)
		# A stand with three tiers has a deck over those below, and a roof.
		var reached := corners[place.corner] if place.corner >= 0 else tiers[place.side]
		if place.kind == Seating.Kind.SEAT and reached >= Seating.TIERS:
			var under := smoothstep(2.0, 4.6, place.back) if place.tier < Seating.TIERS \
					else 0.45 + 0.35 * smoothstep(4.3, 6.2, place.back)
			guest.open = 1.0 - 0.55 * under
		found.append(guest)
	_find_talkers(found)
	_find_visitors(found, corners[Seating.Quarter.NORTH_EAST] > 0)
	return found


## Lets neighbours talk to each other, two by two. A row may run around a
## corner, so everybody looks for whoever sits on his left.
func _find_talkers(guests: Array[Guest]) -> void:
	var cells: Dictionary[Vector3i, Array] = {}
	for guest in guests:
		var cell := _cell(guest.place.at.origin)
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(guest)
	var on_left: Dictionary[Guest, Guest] = {}
	var has_right: Dictionary[Guest, bool] = {}
	for guest in guests:
		var other := _on_left(guest, cells)
		if other != null and not has_right.has(other):
			on_left[guest] = other
			has_right[other] = true
	for guest in guests:
		if has_right.has(guest):
			continue
		# From here to the end of the row.
		var one := guest
		while on_left.has(one):
			var next := on_left[one]
			if _dice(one.place, 8) < 0.7:
				one.talks = Mark.LEFT
				next.talks = Mark.RIGHT
				next.pair = one.pair
				if not on_left.has(next):
					break
				next = on_left[next]
			one = next


## Who is next to somebody on his left, or null.
func _on_left(guest: Guest, cells: Dictionary[Vector3i, Array]) -> Guest:
	var at := guest.place.at
	var best: Guest = null
	var nearest := NEIGHBOURS
	var cell := _cell(at.origin)
	for x in range(-1, 2):
		for z in range(-1, 2):
			for other: Guest in cells.get(cell + Vector3i(x, 0, z), []):
				var off := other.place.at.origin - at.origin
				var away := off.length()
				if away < nearest and off.dot(at.basis.x) > 0.8 * away and away > 0.0:
					nearest = away
					best = other
	return best


func _cell(at: Vector3) -> Vector3i:
	return Vector3i(floori(at.x), roundi(at.y * 20.0), floori(at.z))


## The visitors sit together, where the away team's fans always go: in the
## corner on the far side if there is a stand, otherwise as near to it as there
## are places.
func _find_visitors(guests: Array[Guest], in_corner: bool) -> void:
	if guests.size() <= Seating.STANDING:
		return
	var middle := Seating.point(Seating.Stand.NORTH, 11.0, 0.8, 2.6)
	if in_corner:
		middle = Seating.corner_frame(Seating.Quarter.NORTH_EAST) * Vector3(2.0, 0.8, -2.0)
	var near: Array[Guest] = guests.filter(func(g: Guest) -> bool:
		return g.place.side != Seating.Stand.SOUTH and g.place.kind != Seating.Kind.STANDING)
	near.sort_custom(func(a: Guest, b: Guest) -> bool:
		return a.place.at.origin.distance_squared_to(middle) \
				< b.place.at.origin.distance_squared_to(middle))
	var most := VISITORS_IN_CORNER if in_corner else VISITORS
	for guest: Guest in near.slice(0, mini(roundi(guests.size() * VISITORS_SHARE), most)):
		guest.visits = true


## Those who sell from a tray.
func _vendors(ground: GroundData) -> Array[Guest]:
	var found: Array[Guest] = []
	for at in Seating.vendors(ground):
		found.append(_somebody(Job.SELLS, at, found.size()))
		# The fence is behind him.
		found.back().place.back = Seating.VENDOR_BACK
	return found


## Those at the kiosk, if it stands behind the stands: nobody plays in front of
## it there. If only few people have come (`crowd`, less than 0 for all), few of
## them are here.
func _at_kiosk(ground: GroundData, crowd: int) -> Array[Guest]:
	var found: Array[Guest] = []
	if ground.kiosk <= 0 or Seating.corner_tiers(ground, Seating.Quarter.NORTH_WEST) == 0:
		return found
	var kiosk := Seating.kiosk_place(ground)
	var all := AT_KIOSK[mini(ground.kiosk, AT_KIOSK.size()) - 1]
	for one: Array in all.slice(0, ceili(crowd / 12.0) if crowd >= 0 else all.size()):
		var where: Vector2 = one[1]
		found.append(_somebody(one[0], kiosk * Transform3D(Basis(Vector3.UP, one[2]),
				Vector3(where.x, 0.0, where.y)), found.size()))
	return found


func _somebody(job: Job, at: Transform3D, number: int) -> Guest:
	var guest := Guest.new()
	guest.job = job
	guest.number = number
	guest.place = Seating.Place.new()
	guest.place.at = at
	guest.pair = _dice(guest.place, 7)
	return guest


## Everything about the person on a place: he is the same every time.
func _person(guest: Guest) -> Dictionary:
	var place := guest.place
	var stands := place.kind == Seating.Kind.STANDING
	var sells := guest.job == Job.SELLS
	var drinks := guest.job == Job.DRINKS
	var child := _dice(place, 1) < 0.13 and not sells and not drinks
	var woman := _dice(place, 2) < 0.46
	if guest.job != Job.WATCHES:
		woman = guest.number % 2 == 1
	var old := not child and _dice(place, 3) < 0.22
	var fan := guest.visits or _dice(place, 4) < 0.46
	var own := int(guest.visits)
	var body := _body(place, child, woman, old)
	var head := _head(place, child, woman, old)
	if sells:
		# The apron fits these two, and the tray goes with the cap.
		body = "body_pullover" if woman else "body_jacket"
		head = "head_cap"
	var skin := 2 + int(pow(_dice(place, 11), 1.5) * SKINS.size())
	var hair := GREY + int(_dice(place, 12) * 2.0) if old else int(_dice(place, 12) * GREY)
	# Fair hair goes with fair skin.
	if skin >= 2 + 4 and not old:
		hair = 0 if _dice(place, 13) < 0.5 else 5
	hair += 2 + SKINS.size()
	var clothes := 2 + SKINS.size() + HAIR.size()
	var top := clothes + int(_dice(place, 14) * CLOTHES.size())
	var hat := clothes + int(_dice(place, 15) * CLOTHES.size())
	if guest.job != Job.WATCHES:
		top = clothes + (guest.number * 5 + 8) % CLOTHES.size()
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
	if sells:
		hat = trousers + TROUSERS.size() + SHOES.size()
		top = hat + 1
		bottom = trousers + 4
	# The third number of a head or a scarf says if he has what is sold.
	var parts := {
		body: PackedFloat32Array([top, bottom, shoe, skin]),
		head: PackedFloat32Array([hat, hair, int(sells), skin])}
	if drinks or fan and not sells and _dice(place, 20) < 0.62 and head != "head_long":
		parts[SCARF] = PackedFloat32Array([own, hair, int(drinks), skin])
	var marks := guest.talks
	marks |= Mark.ASIDE * int(guest.job != Job.WATCHES)
	marks |= Mark.SELLS * int(sells) | Mark.DRINKS * int(drinks)
	marks |= Mark.CHILD * int(child) | Mark.STANDS * int(stands) | Mark.AWAY * int(guest.visits)
	if body in ["body_jumper", "body_pullover", "body_child"] and _dice(place, 21) < 0.24 \
			and not sells:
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
	var turn := (_dice(place, 23) - 0.5) * 0.14
	if guest.job == Job.WATCHES:
		var middle := place.at.affine_inverse() * Vector3(0.0, place.at.origin.y, 0.0)
		turn += clampf(atan2(middle.x, middle.z) * 0.22, -0.17, 0.17)
	var basis := place.at.basis * Basis(Vector3.UP, turn)
	var at := place.at.origin
	if place.kind != Seating.Kind.STANDING:
		at.y += Seating.SEAT_HEIGHT * (1.0 - size)
	return _line(Transform3D(basis.scaled(Vector3.ONE * size), at))


## His shade: how long it may get, for it must not lie across a fence.
func _shade_line(guest: Guest) -> PackedFloat32Array:
	var place := guest.place
	var line := _line(Transform3D(Basis.IDENTITY, place.at.origin + Vector3(0.0, 0.015, 0.0)))
	var fence := place.at.basis.z * (-1.0 if guest.job == Job.SELLS else 1.0)
	line.append_array([fence.x, fence.z, 0.0, 0.0])
	# At the kiosk the stands keep the sun away.
	var sunny := place.kind == Seating.Kind.STANDING \
			and guest.job in [Job.WATCHES, Job.SELLS]
	line.append_array([float(sunny), place.back, 0.0, 0.0])
	return line


func _line(at: Transform3D) -> PackedFloat32Array:
	var b := at.basis
	return PackedFloat32Array([b.x.x, b.y.x, b.z.x, at.origin.x, b.x.y, b.y.y, b.z.y, at.origin.y,
			b.x.z, b.y.z, b.z.z, at.origin.z])


# --- what is drawn -------------------------------------------------------------

## All colours anybody wears, in the order `_person` counts them. `paint` is
## that of the kiosk.
func _palette(shirts: Array[Color], paint: Color) -> PackedVector3Array:
	var found := PackedVector3Array()
	var colours: Array[Color] = [shirts[0], shirts[1]]
	for some: Array[Color] in [SKINS, HAIR, CLOTHES, TROUSERS, SHOES]:
		colours.append_array(some)
	colours.append_array([paint, SHIRT])
	for colour in colours:
		# As light, which the shader counts in with either renderer.
		var light := colour.srgb_to_linear() * TONE
		found.append(Vector3(light.r, light.g, light.b))
	while found.size() < 64:
		found.append(Vector3.ONE)
	return found


func _add(title: String, mesh: Mesh, material: Material, lines: PackedFloat32Array,
		count: Vector2i) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count.x
	many.buffer = lines
	var view := MultiMeshInstance3D.new()
	view.name = title.to_pascal_case()
	view.multimesh = many
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader moves them out of the boxes their meshes would have.
	view.custom_aabb = _reach(lines)
	add_child(view)
	_counts[view] = count
	return view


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
